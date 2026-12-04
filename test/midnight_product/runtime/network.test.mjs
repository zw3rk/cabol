import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import * as config from "../../../runtime/midnight/config.mjs";
import { createSdkProviders } from "../../../runtime/midnight/wallet.mjs";
import {
  registerDeployment,
  resolveDeployment,
} from "../../../runtime/midnight/registry.mjs";
const base = JSON.parse(
  await readFile(
    new URL("../fixtures/protocol-v1.json", import.meta.url),
    "utf8",
  ),
).profile;
test("SDK network mapping is closed and preserves public profile identity", () => {
  for (const [networkId, sdkId] of [
    ["devnet", "undeployed"],
    ["preprod", "preprod"],
  ]) {
    const profile = { ...structuredClone(base), networkId };
    const before = structuredClone(profile);
    assert.equal(config.sdkNetworkId({ profile }), sdkId);
    assert.deepEqual(profile, before);
    assert.equal(config.validateProfile({ profile }).networkId, networkId);
  }
  for (const networkId of [
    "undeployed",
    "mainnet",
    "custom",
    "DEVNET",
    undefined,
    null,
  ]) {
    assert.throws(
      () => config.sdkNetworkId({ profile: { networkId } }),
      (error) => error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
    );
  }
});
test("SDK provider network selection uses ledger identity without changing profile or registry labels", async (t) => {
  const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-network-"));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  for (const [networkId, sdkId] of [
    ["devnet", "undeployed"],
    ["preprod", "preprod"],
  ]) {
    const profile = { ...structuredClone(base), networkId };
    let selected;
    const modules = {
      "@midnight-ntwrk/midnight-js-network-id": {
        setNetworkId: (id) => {
          selected = id;
        },
      },
      "@midnight-ntwrk/midnight-js-http-client-proof-provider": {
        httpClientProofProvider: () => ({}),
      },
      "@midnight-ntwrk/midnight-js-indexer-public-data-provider": {
        indexerPublicDataProvider: () => ({}),
      },
      ws: { WebSocket: class {} },
    };
    await createSdkProviders({
      profile,
      zkConfigProvider: {
        getProverKey() {},
        getVerifierKey() {},
        getZKIR() {},
      },
      walletContext: { walletProvider: {}, midnightProvider: {} },
      deadlineEpochMs: Date.now() + 10000,
      importModule: async (name) => modules[name],
    });
    assert.equal(selected, sdkId);
    assert.equal(profile.networkId, networkId);
    const deployment = {
      networkId: profile.networkId,
      contractAddress: "a".repeat(64),
      packageDigest: "b".repeat(64),
      bundleRoot: "/checked/cache",
      operationId: "op",
      privateStateId: "state",
      accountId: "account",
      receipt: { status: "success" },
    };
    await registerDeployment({ stateDirectory, deployment });
    assert.equal(
      (await resolveDeployment({ stateDirectory, ...deployment })).networkId,
      networkId,
    );
    if (networkId === "devnet")
      assert.equal(
        await resolveDeployment({
          stateDirectory,
          ...deployment,
          networkId: "undeployed",
          allowMissing: true,
        }),
        null,
      );
  }
});
test(
  "real pinned ledger accepts mapped local network and rejects the public devnet label against local state",
  { skip: !process.env.CABOL_TEST_SDK_ROOT },
  async () => {
    const ledger = await import(
      pathToFileURL(
        join(
          process.env.CABOL_TEST_SDK_ROOT,
          "@midnight-ntwrk/ledger-v8/midnight_ledger_wasm_fs.js",
        ),
      )
    );
    const now = new Date(),
      ttl = new Date(now.getTime() + 60000);
    const strictness = new ledger.WellFormedStrictness();
    for (const flag of [
      "enforceBalancing",
      "verifyNativeProofs",
      "verifyContractProofs",
      "enforceLimits",
      "verifySignatures",
    ])
      strictness[flag] = false;
    const transaction = (networkId) =>
      ledger.Transaction.fromParts(
        networkId,
        undefined,
        undefined,
        ledger.Intent.new(ttl),
      ).eraseProofs();
    for (const networkId of ["devnet", "undeployed", "preprod"]) {
      assert.doesNotThrow(() =>
        transaction(networkId).wellFormed(
          ledger.LedgerState.blank(networkId),
          strictness,
          now,
        ),
      );
    }
    assert.throws(
      () =>
        transaction("devnet").wellFormed(
          ledger.LedgerState.blank("undeployed"),
          strictness,
          now,
        ),
      /network/i,
    );
    for (const [networkId, expectedLedgerId] of [
      ["devnet", "undeployed"],
      ["preprod", "preprod"],
    ]) {
      const mapped = config.sdkNetworkId({ profile: { networkId } });
      assert.doesNotThrow(() =>
        transaction(mapped).wellFormed(
          ledger.LedgerState.blank(expectedLedgerId),
          strictness,
          now,
        ),
      );
      assert.throws(
        () =>
          transaction(mapped).wellFormed(
            ledger.LedgerState.blank(
              expectedLedgerId === "preprod" ? "undeployed" : "preprod",
            ),
            strictness,
            now,
          ),
        /network/i,
      );
    }
  },
);
