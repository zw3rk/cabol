import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { createWalletContext } from "../../../runtime/midnight/wallet.mjs";
import { validateProfile } from "../../../runtime/midnight/config.mjs";
const base = JSON.parse(
  await readFile(
    new URL("../fixtures/protocol-v1.json", import.meta.url),
    "utf8",
  ),
).profile;
function profile() {
  const p = structuredClone(base);
  p.wallet = {
    seedFile: "/test-only/seed",
    passwordFile: "/test-only/password",
  };
  return p;
}
function walletModules({
  onBalance = () => {},
  onStop = () => {},
  sync = async () => ({}),
} = {}) {
  const wallet = {
    start: async () => {},
    stop: async () => onStop(),
    state: () => ({ pipe: () => ({}) }),
    balanceUnboundTransaction: async (_tx, _keys, opts) => onBalance(opts),
    signRecipe: async () => {},
    finalizeRecipe: async () => {},
    submitTransaction: async () => {},
  };
  return {
    "@midnight-ntwrk/ledger-v8": {
      LedgerParameters: { initialParameters: () => ({ dust: {} }) },
      ZswapSecretKeys: {
        fromSeed: () => ({
          coinPublicKey: "a".repeat(64),
          encryptionPublicKey: "b".repeat(64),
        }),
      },
      DustSecretKey: { fromSeed: () => ({}) },
    },
    "@midnight-ntwrk/wallet-sdk-facade": {
      WalletFacade: { init: async () => wallet },
    },
    "@midnight-ntwrk/wallet-sdk-shielded": {},
    "@midnight-ntwrk/wallet-sdk-dust-wallet": {},
    "@midnight-ntwrk/wallet-sdk-unshielded-wallet": {
      InMemoryTransactionHistoryStorage: class {},
      createKeystore: () => ({}),
    },
    "@midnight-ntwrk/wallet-sdk-hd": {
      Roles: { Zswap: 1, NightExternal: 2, Dust: 3 },
      HDWallet: {
        fromSeed: () => ({
          type: "seedOk",
          hdWallet: {
            clear() {},
            selectAccount: () => ({
              selectRole: () => ({
                deriveKeyAt: () => ({
                  type: "keyDerived",
                  key: new Uint8Array(32),
                }),
              }),
            }),
          },
        }),
      },
    },
    rxjs: { firstValueFrom: sync, filter: () => {}, timeout: () => {} },
    ws: { WebSocket: class {} },
  };
}
test("D-02 unsupported wallet proof transport fails before seed, credentials, or SDK access", async () => {
  const cases = [
    (p) => {
      p.credentials.proofServer = {
        tokenFile: "/test-only/token",
        header: "Authorization",
      };
    },
    (p) => {
      p.credentials.proofServer = {
        tokenFile: "/test-only/token",
        queryParameter: "access_token",
      };
    },
    (p) => {
      p.endpoints.proofServer = "http://127.0.0.1:6300/prefix";
    },
    (p) => {
      p.endpoints.proofServer = "http://127.0.0.1:6300/?token=SYNTHETIC_TOKEN";
    },
    (p) => {
      p.endpoints.proofServer = "http://user:SYNTHETIC_TOKEN@127.0.0.1:6300";
    },
    (p) => {
      p.endpoints.proofServer = "http://127.0.0.1:6300/#SYNTHETIC_TOKEN";
    },
    (p) => {
      p.endpoints.proofServer = "ws://127.0.0.1:6300/";
    },
  ];
  for (const change of cases) {
    const p = profile();
    change(p);
    let reads = 0,
      imports = 0;
    await assert.rejects(
      createWalletContext({
        profile: p,
        deadlineEpochMs: Date.now() + 1000,
        dependencies: {
          readSecret: async () => {
            reads++;
            return "a".repeat(64);
          },
          importModule: async () => {
            imports++;
            throw Error("must not import");
          },
        },
      }),
      (e) =>
        e.code === "MIDNIGHT-PRODUCT-ENVIRONMENT" &&
        !e.message.includes("SYNTHETIC_TOKEN"),
    );
    assert.equal(reads, 0);
    assert.equal(imports, 0);
  }
});
test("D-04 fast sync does not shorten the transaction TTL, even after sync budget passes", async (t) => {
  const now = Date.now();
  t.mock.timers.enable({ apis: ["Date"], now });
  for (const seconds of [1, 120]) {
    const p = profile();
    p.timeouts.walletSyncSeconds = seconds;
    let ttl;
    const deadlineEpochMs = Date.now() + 60000;
    const modules = walletModules({
      onBalance: (opts) => {
        ttl = opts.ttl.getTime();
      },
    });
    const context = await createWalletContext({
      profile: p,
      deadlineEpochMs,
      dependencies: {
        readSecret: async () => "a".repeat(64),
        importModule: async (name) => modules[name],
      },
    });
    t.mock.timers.tick(1500);
    await context.balance({ transaction: {} });
    await context.close();
    assert.equal(ttl, deadlineEpochMs);
    assert.ok(ttl > Date.now());
  }
});
test("D-04 wallet sync timeout still closes the wallet within the shorter sync budget", async () => {
  const p = profile();
  p.timeouts.walletSyncSeconds = 1;
  let stopped = 0;
  const modules = walletModules({
    onStop: () => stopped++,
    sync: () => new Promise(() => {}),
  });
  await assert.rejects(
    createWalletContext({
      profile: p,
      deadlineEpochMs: Date.now() + 60000,
      dependencies: {
        readSecret: async () => "a".repeat(64),
        importModule: async (name) => modules[name],
      },
    }),
    (e) => e.code === "MIDNIGHT-PRODUCT-PENDING",
  );
  assert.equal(stopped, 1);
});
test("D-05 exact serializer format is part of profile validation", () => {
  assert.equal(
    validateProfile({ profile: base }).serializer.format,
    "ir-source-v2",
  );
  for (const format of ["not-ir-source-v2", undefined]) {
    const p = profile();
    p.serializer.format = format;
    assert.throws(
      () => validateProfile({ profile: p }),
      (e) => e.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
    );
  }
});
test("D-02 proof-only providers retain supported credentials without initializing a wallet", async (t) => {
  const { mkdtemp, writeFile, rm } = await import("node:fs/promises");
  const { join } = await import("node:path");
  const { tmpdir } = await import("node:os");
  const { createSdkProviders } = await import(
    "../../../runtime/midnight/wallet.mjs"
  );
  const root = await mkdtemp(join(tmpdir(), "cabol-proof-reference-"));
  t.after(() => rm(root, { recursive: true, force: true }));
  const tokenFile = join(root, "test-token");
  const token = "SYNTHETIC_TOKEN";
  await writeFile(tokenFile, token);
  for (const credential of [
    { tokenFile, header: "Authorization" },
    { tokenFile, queryParameter: "access_token" },
  ]) {
    const p = profile();
    p.endpoints.proofServer = "http://127.0.0.1:6300/prefix";
    p.credentials.proofServer = credential;
    let seen;
    const modules = {
      "@midnight-ntwrk/midnight-js-node-zk-config-provider": {
        NodeZkConfigProvider: class {},
      },
      "@midnight-ntwrk/midnight-js-http-client-proof-provider": {
        httpClientProofProvider: (url, _zk, options) => {
          seen = { url: new URL(url), headers: options.headers };
          return { proofOnly: true };
        },
      },
      "@midnight-ntwrk/midnight-js-network-id": { setNetworkId() {} },
      "@midnight-ntwrk/midnight-js-indexer-public-data-provider": {
        indexerPublicDataProvider: () => ({}),
      },
      ws: { WebSocket: class {} },
    };
    const providers = await createSdkProviders({
      profile: p,
      bundleRoot: root,
      walletContext: { walletProvider: {}, midnightProvider: {} },
      deadlineEpochMs: Date.now() + 10000,
      importModule: async (name) => {
        assert.ok(modules[name]);
        return modules[name];
      },
    });
    assert.equal(providers.proofProvider.proofOnly, true);
    assert.equal(seen.url.pathname, "/prefix");
    if (credential.header) assert.equal(seen.headers.Authorization, token);
    else assert.equal(seen.url.searchParams.get("access_token"), token);
  }
});
test("profile serializer revision defaults to the released pin and rejects explicit contradictions", () => {
  const revision = "b3551952593f44e82308ca4802bfb849453ea199";
  const missing = profile();
  delete missing.serializer.revision;
  assert.equal(
    validateProfile({ profile: missing }).serializer.revision,
    revision,
  );
  assert.equal(missing.serializer.revision, undefined);
  const explicit = profile();
  explicit.serializer.revision = revision;
  assert.equal(
    validateProfile({ profile: explicit }).serializer.revision,
    revision,
  );
  for (const wrong of ["different-revision", null]) {
    explicit.serializer.revision = wrong;
    assert.throws(
      () => validateProfile({ profile: explicit }),
      (error) => error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
    );
  }
});
test("profile environment precedence preserves canonical and legacy overrides before installed default", async (t) => {
  const { mkdtemp, writeFile, rm } = await import("node:fs/promises");
  const { join } = await import("node:path");
  const { tmpdir } = await import("node:os");
  const { loadProfile } = await import("../../../runtime/midnight/config.mjs");
  const stateDirectory = await mkdtemp(
    join(tmpdir(), "cabol-profile-precedence-"),
  );
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const paths = {};
  for (const name of ["canonical", "legacy", "installed"]) {
    const p = profile();
    p.name = name;
    paths[name] = join(stateDirectory, name + ".json");
    await writeFile(paths[name], JSON.stringify(p));
  }
  const env = {
    CABOL_MIDNIGHT_PROFILE: paths.canonical,
    CABOL_MIDNIGHT_OFFICIAL_PROFILE: paths.legacy,
    CABOL_MIDNIGHT_DEFAULT_PROFILE: paths.installed,
  };
  assert.equal((await loadProfile({ stateDirectory, env })).name, "canonical");
  delete env.CABOL_MIDNIGHT_PROFILE;
  assert.equal((await loadProfile({ stateDirectory, env })).name, "legacy");
  delete env.CABOL_MIDNIGHT_OFFICIAL_PROFILE;
  assert.equal((await loadProfile({ stateDirectory, env })).name, "installed");
  await assert.rejects(
    loadProfile({
      stateDirectory,
      profilePath: join(stateDirectory, "missing.json"),
      env,
    }),
    (error) => error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
  );
  await assert.rejects(
    loadProfile({ stateDirectory, env: {} }),
    (error) => error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
  );
});
