import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, writeFile, rm, readFile, mkdir } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { loadProfile } from "../../../runtime/midnight/config.mjs";
import { createWalletContext } from "../../../runtime/midnight/wallet.mjs";
import {
  registerDeployment,
  resolveDeployment,
  cacheBundle,
} from "../../../runtime/midnight/registry.mjs";
const fixture = JSON.parse(
  await readFile(
    new URL("../fixtures/protocol-v1.json", import.meta.url),
    "utf8",
  ),
);
async function temp(t) {
  const p = await mkdtemp(join(tmpdir(), "cabol-providers-"));
  t.after(() => rm(p, { recursive: true, force: true }));
  return p;
}
test("profile explicit invalid is fatal, network mismatch and unresolved wallet refs rejected", async (t) => {
  const stateDirectory = await temp(t);
  const p = join(stateDirectory, "p.json");
  await writeFile(p, JSON.stringify(fixture.profile));
  assert.equal(
    (await loadProfile({ stateDirectory, profilePath: p })).networkId,
    "preprod",
  );
  await assert.rejects(
    loadProfile({ stateDirectory, profilePath: p, network: "devnet" }),
  );
  await assert.rejects(
    loadProfile({ stateDirectory, profilePath: p, requireWallet: true }),
  );
  await assert.rejects(
    loadProfile({
      stateDirectory,
      profilePath: join(stateDirectory, "missing"),
      env: { CABOL_MIDNIGHT_PROFILE: p },
    }),
  );
});
test("wallet adapter closes after sync timeout and does not expose raw provider errors", async (t) => {
  const profile = structuredClone(fixture.profile);
  profile.wallet = {
    seedFile: "/explicit/seed",
    passwordFile: "/explicit/password",
  };
  let closed = 0;
  await assert.rejects(
    createWalletContext({
      profile,
      deadlineEpochMs: Date.now() + 30,
      dependencies: {
        readSecret: async () => "a".repeat(64),
        buildWallet: async () => ({
          wallet: { stop: async () => closed++ },
          waitForSync: () => new Promise(() => {}),
        }),
      },
    }),
    (e) => !e.message.includes("a".repeat(64)),
  );
  assert.equal(closed, 1);
});
test("registry isolates networks and strips unknown private receipt fields", async (t) => {
  const stateDirectory = await temp(t);
  const deployment = {
    networkId: "preprod",
    contractAddress: "a".repeat(64),
    packageDigest: "b".repeat(64),
    bundleRoot: "/cache/public",
    operationId: "op",
    privateStateId: "private",
    accountId: "account",
    receipt: { status: "success", secretKey: "SENTINEL" },
  };
  await registerDeployment({ stateDirectory, deployment });
  assert.equal(
    (
      await resolveDeployment({
        stateDirectory,
        networkId: "preprod",
        contractAddress: deployment.contractAddress,
      })
    ).receipt.secretKey,
    undefined,
  );
  await assert.rejects(
    resolveDeployment({
      stateDirectory,
      networkId: "devnet",
      contractAddress: deployment.contractAddress,
    }),
  );
  await assert.rejects(
    registerDeployment({
      stateDirectory,
      deployment: { ...deployment, packageDigest: "c".repeat(64) },
    }),
  );
});
test("public reads create no wallet/proof provider and explicit token kinds fail closed", async () => {
  const { createPublicDataProvider } = await import(
    "../../../runtime/midnight/wallet.mjs"
  );
  let imports = [];
  const result = await createPublicDataProvider({
    profile: fixture.profile,
    importModule: async (name) => {
      imports.push(name);
      return name === "ws"
        ? { WebSocket: class {} }
        : { indexerPublicDataProvider: () => ({ read: true }) };
    },
  });
  assert.equal(result.read, true);
  assert.equal(imports.length, 2);
  assert.ok(imports.every((x) => x === "ws" || x.includes("indexer")));
  const profile = structuredClone(fixture.profile);
  profile.wallet = {
    seedFile: "/seed",
    passwordFile: "/password",
    tokenKindsToBalance: ["unshielded", "dust"],
  };
  let reads = 0;
  await assert.rejects(
    createWalletContext({
      profile,
      deadlineEpochMs: Date.now() + 1000,
      requiredTokenKinds: ["shielded"],
      dependencies: {
        readSecret: async () => {
          reads++;
          return "a".repeat(64);
        },
      },
    }),
    /package/,
  );
  assert.equal(reads, 0);
});
test("bundle cache copies exactly validated bytes, detects tampering and rejects path escapes", async (t) => {
  const { createHash } = await import("node:crypto");
  const hash = (b) => createHash("sha256").update(b).digest("hex");
  const stateDirectory = await temp(t),
    root = join(stateDirectory, "source");
  await mkdir(root);
  const manifest = Buffer.from('{"format":"test-authority-descriptor"}'),
    bytes = Buffer.from("globalThis.packageCodeWasExecuted = true;");
  await writeFile(join(root, "manifest.json"), manifest);
  await writeFile(join(root, "executor.js"), bytes);
  const validatedBundle = {
    format: "cabol-midnight-validated-bundle",
    version: 1,
    root,
    packageDigest: hash(manifest),
    files: [{ path: "executor.js", sha256: hash(bytes), size: bytes.length }],
  };
  const cached = await cacheBundle({ stateDirectory, validatedBundle });
  assert.equal(
    await readFile(join(cached, "executor.js"), "utf8"),
    bytes.toString(),
  );
  assert.equal(globalThis.packageCodeWasExecuted, undefined);
  assert.equal(await cacheBundle({ stateDirectory, validatedBundle }), cached);
  await writeFile(join(root, "executor.js"), "altered");
  await assert.rejects(
    cacheBundle({ stateDirectory, validatedBundle }),
    /package/,
  );
  await assert.rejects(
    cacheBundle({
      stateDirectory,
      validatedBundle: {
        ...validatedBundle,
        files: [{ path: "../escape", sha256: "a".repeat(64), size: 1 }],
      },
    }),
    /package/,
  );
});
test("wallet adapter exposes only public account and bounded provider methods", async () => {
  const profile = structuredClone(fixture.profile);
  profile.wallet = { seedFile: "/seed", passwordFile: "/password" };
  let closes = 0;
  const context = await createWalletContext({
    profile,
    deadlineEpochMs: Date.now() + 1000,
    dependencies: {
      readSecret: async () => "a".repeat(64),
      buildWallet: async () => ({
        accountId: "account",
        secret: "PRIVATE",
        wallet: { stop: async () => closes++ },
        waitForSync: async () => {},
        getCoinPublicKey: () => "public",
        getEncryptionPublicKey: () => "enc",
        balance: async ({ transaction }) => transaction + 1,
        sign: async ({ recipe }) => recipe + 1,
        submit: async () => "tx",
      }),
    },
  });
  assert.equal(context.secret, undefined);
  assert.equal(await context.walletProvider.balanceTx(1), 3);
  await context.close();
  assert.equal(closes, 1);
});
test("bundle cache returns a physical root for canonical and symlinked state directories", async (t) => {
  const { createHash } = await import("node:crypto");
  const { realpath, symlink } = await import("node:fs/promises");
  const stateDirectory = await temp(t);
  const alias = stateDirectory + "-alias";
  await symlink(stateDirectory, alias);
  t.after(() => rm(alias, { force: true }));
  const source = join(stateDirectory, "source");
  await mkdir(source);
  const manifest = Buffer.from('{"test":"authoritative descriptor"}');
  await writeFile(join(source, "manifest.json"), manifest);
  const validatedBundle = {
    format: "cabol-midnight-validated-bundle",
    version: 1,
    root: await realpath(source),
    packageDigest: createHash("sha256").update(manifest).digest("hex"),
    files: [],
  };
  for (const stateRoot of [await realpath(stateDirectory), alias]) {
    const cached = await cacheBundle({
      stateDirectory: stateRoot,
      validatedBundle,
    });
    assert.equal(cached, await realpath(cached));
    assert.equal(
      cached,
      join(
        await realpath(stateDirectory),
        "bundles",
        validatedBundle.packageDigest,
      ),
    );
  }
});
test("checked proof providers use immutable supplied assets without importing a path provider", async (t) => {
  const { createSdkProviders } = await import(
    "../../../runtime/midnight/wallet.mjs"
  );
  const root = await temp(t);
  const keyPath = join(root, "verifier.key");
  await writeFile(keyPath, Uint8Array.of(1, 2, 3));
  const bound = Uint8Array.from(await readFile(keyPath));
  const snapshot = Object.freeze({
    getProverKey: async () => bound.slice(),
    getVerifierKey: async () => bound.slice(),
    getZKIR: async () => bound.slice(),
  });
  await writeFile(keyPath, Uint8Array.of(9, 9, 9));
  let proofAssets;
  const imports = [];
  const modules = {
    "@midnight-ntwrk/midnight-js-http-client-proof-provider": {
      httpClientProofProvider: (_url, assets) => {
        proofAssets = assets;
        return {};
      },
    },
    "@midnight-ntwrk/midnight-js-network-id": { setNetworkId() {} },
    "@midnight-ntwrk/midnight-js-indexer-public-data-provider": {
      indexerPublicDataProvider: () => ({}),
    },
    ws: { WebSocket: class {} },
  };
  const providers = await createSdkProviders({
    profile: fixture.profile,
    bundleRoot: root,
    zkConfigProvider: snapshot,
    walletContext: { walletProvider: {}, midnightProvider: {} },
    deadlineEpochMs: Date.now() + 10000,
    importModule: async (name) => {
      imports.push(name);
      assert.ok(modules[name], "must not import path-backed assets");
      return modules[name];
    },
  });
  assert.equal(providers.zkConfigProvider, snapshot);
  assert.equal(proofAssets, snapshot);
  assert.deepEqual(
    await proofAssets.getVerifierKey("entry"),
    Uint8Array.of(1, 2, 3),
  );
  assert.equal(
    imports.some((name) => name.includes("node-zk-config")),
    false,
  );
});
test("explicit malformed proof asset providers fail closed without path fallback", async () => {
  const { createSdkProviders } = await import(
    "../../../runtime/midnight/wallet.mjs"
  );
  for (const zkConfigProvider of [null, {}, { getVerifierKey() {} }]) {
    let imports = 0;
    await assert.rejects(
      createSdkProviders({
        profile: fixture.profile,
        bundleRoot: "/unused",
        zkConfigProvider,
        walletContext: { walletProvider: {}, midnightProvider: {} },
        deadlineEpochMs: Date.now() + 10000,
        importModule: async () => {
          imports++;
          throw Error("must reject before import");
        },
      }),
      (error) => error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
    );
    assert.equal(imports, 0);
  }
});
