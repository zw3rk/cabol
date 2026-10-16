import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { mkdtemp, readFile, rm, writeFile, symlink } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { validateProfile, RuntimeError } from "../../../runtime/midnight/config.mjs";
import { createWalletContext } from "../../../runtime/midnight/wallet.mjs";
import { loadGenesisParameters } from "../../../runtime/midnight/genesis-parameters.mjs";

const sdkRoot = process.env.CABOL_TEST_SDK_ROOT;
const wsSdk = sdkRoot
  ? (await import(pathToFileURL(join(sdkRoot, "ws/index.js")))).default
  : null;
const baseProfile = JSON.parse(await readFile(
  new URL("../fixtures/protocol-v1.json", import.meta.url), "utf8",
)).profile;

async function fixture(t, { bytes = Buffer.from("public generated genesis"), hash = "a".repeat(64) } = {}) {
  const directory = await mkdtemp(join(tmpdir(), "cabol-genesis-"));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const path = join(directory, "ledger-state.bin");
  await writeFile(path, bytes);
  const profile = structuredClone(baseProfile);
  profile.networkId = "devnet";
  profile.endpoints.rpc = "http://127.0.0.1:0";
  profile.wallet = {
    seedFile: join(directory, "seed-unused"),
    passwordFile: join(directory, "password-unused"),
    genesisState: {
      path,
      sha256: createHash("sha256").update(bytes).digest("hex"),
      genesisHash: hash,
    },
  };
  return { directory, path, profile };
}

function errorOf(kind) {
  return (error) => error instanceof RuntimeError && error.code === `MIDNIGHT-PRODUCT-${kind}`;
}

test("genesis profile binding accepts only well-formed local devnet bindings", async (t) => {
  const { profile } = await fixture(t);
  assert.equal(validateProfile({ profile, requireWallet: true }).wallet.genesisState.path,
    profile.wallet.genesisState.path);
  for (const mutate of [
    (p) => { p.wallet.genesisState.sha256 = "A".repeat(64); },
    (p) => { p.wallet.genesisState.genesisHash = "0x" + "a".repeat(64); },
    (p) => { p.wallet.genesisState.path = "relative-state"; },
    (p) => { p.wallet.genesisState.path = 42; },
    (p) => { p.wallet.genesisState.path = null; },
  ]) {
    const bad = structuredClone(profile); mutate(bad);
    assert.throws(() => validateProfile({ profile: bad }), errorOf("INPUT"));
  }
  const remote = structuredClone(profile); remote.endpoints.rpc = "https://rpc.example";
  assert.throws(() => validateProfile({ profile: remote }), errorOf("ENVIRONMENT"));
  const preprod = structuredClone(profile); preprod.networkId = "preprod";
  assert.throws(() => validateProfile({ profile: preprod }), errorOf("ENVIRONMENT"));
});

test("malformed genesis path types fail as sanitized input before reading the seed", async (t) => {
  const { profile } = await fixture(t);
  profile.wallet.genesisState.path = 42;
  let secretReads = 0;
  await assert.rejects(createWalletContext({
    profile,
    deadlineEpochMs: Date.now() + 10000,
    dependencies: { readSecret: async () => { secretReads++; return "a".repeat(64); } },
  }), errorOf("INPUT"));
  assert.equal(secretReads, 0);
});

test("legacy profile keeps the original expired-deadline pending result", async (t) => {
  const { profile } = await fixture(t);
  delete profile.wallet.genesisState;
  let secretReads = 0;
  await assert.rejects(createWalletContext({
    profile,
    deadlineEpochMs: Date.now() - 1,
    dependencies: {
      readSecret: async () => { secretReads++; return "a".repeat(64); },
      buildWallet: async () => { throw new Error("expired wallet must not start"); },
    },
  }), errorOf("PENDING"));
  assert.equal(secretReads, 1);
});

test("genesis file rejects a symlink and a digest mismatch before reading the wallet seed", async (t) => {
  const { directory, path, profile } = await fixture(t);
  const target = join(directory, "target.bin");
  await writeFile(target, "public generated genesis");
  await rm(path);
  await symlink(target, path);
  let secretReads = 0;
  await assert.rejects(createWalletContext({
    profile, deadlineEpochMs: Date.now() + 10000,
    dependencies: { readSecret: async () => { secretReads++; return "a".repeat(64); } },
  }), errorOf("ENVIRONMENT"));
  assert.equal(secretReads, 0);

  await rm(path);
  await writeFile(path, "changed genesis");
  await assert.rejects(createWalletContext({
    profile, deadlineEpochMs: Date.now() + 10000,
    dependencies: { readSecret: async () => { secretReads++; return "a".repeat(64); } },
  }), errorOf("ENVIRONMENT"));
  assert.equal(secretReads, 0);
});

test("oversized genesis state is rejected before reading the wallet seed", async (t) => {
  const { profile } = await fixture(t, { bytes: Buffer.alloc(64 * 1024 * 1024 + 1) });
  let secretReads = 0;
  await assert.rejects(createWalletContext({
    profile, deadlineEpochMs: Date.now() + 10000,
    dependencies: { readSecret: async () => { secretReads++; return "a".repeat(64); } },
  }), errorOf("ENVIRONMENT"));
  assert.equal(secretReads, 0);
});

test("pinned ledger-v8 round-trips a generated genesis state canonically", {
  skip: !sdkRoot,
}, async (t) => {
  const ledger = await import(pathToFileURL(join(
    sdkRoot, "@midnight-ntwrk/ledger-v8/midnight_ledger_wasm_fs.js",
  )));
  const generated = ledger.LedgerState.blank("undeployed");
  const bytes = Buffer.from(generated.serialize());
  const { profile } = await fixture(t, { bytes });
  const parsed = ledger.LedgerState.deserialize(bytes);
  assert.deepEqual(Buffer.from(parsed.serialize()), bytes);
  assert.deepEqual(parsed.parameters.serialize(), generated.parameters.serialize());
  assert.ok(parsed.parameters.dust);
  const params = await loadGenesisParameters({
    profile,
    importModule: async (name) => name === "@midnight-ntwrk/ledger-v8"
      ? ledger
      : { WebSocket: class {} },
    connectGenesisHash: async () => profile.wallet.genesisState.genesisHash,
  });
  assert.deepEqual(params.ledgerParameters.serialize(), parsed.parameters.serialize());
  assert.deepEqual(params.dustParameters.serialize(), parsed.parameters.dust.serialize());
});

test("loopback node genesis RPC binds the profile hash and closes on success and timeout", {
  skip: !wsSdk,
}, async (t) => {
  const server = new wsSdk.WebSocketServer({ host: "127.0.0.1", port: 0 });
  await new Promise((resolve) => server.once("listening", resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const { profile } = await fixture(t);
  profile.endpoints.rpc = `http://127.0.0.1:${server.address().port}`;
  const hash = profile.wallet.genesisState.genesisHash;
  let closed = 0;
  server.on("connection", (socket) => {
    socket.once("message", (raw) => {
      const request = JSON.parse(raw.toString());
      assert.equal(request.method, "chain_getBlockHash");
      assert.deepEqual(request.params, [0]);
      socket.send(JSON.stringify({ jsonrpc: "2.0", id: request.id, result: hash }));
    });
    socket.once("close", () => { closed++; });
  });
  const params = await loadGenesisParameters({
    profile,
    importModule: async (name) => name === "@midnight-ntwrk/ledger-v8"
      ? { LedgerState: { deserialize: () => ({ serialize: () => Buffer.from("public generated genesis"), parameters: { dust: {} } }) } }
      : { WebSocket: wsSdk.WebSocket },
  });
  assert.deepEqual(params, { ledgerParameters: params.ledgerParameters, dustParameters: params.dustParameters });
  await new Promise((resolve) => setTimeout(resolve, 25));
  assert.equal(closed, 1);

  const timeoutServer = new wsSdk.WebSocketServer({ host: "127.0.0.1", port: 0 });
  await new Promise((resolve) => timeoutServer.once("listening", resolve));
  t.after(() => new Promise((resolve) => timeoutServer.close(resolve)));
  const timeoutProfile = structuredClone(profile);
  timeoutProfile.endpoints.rpc = `http://127.0.0.1:${timeoutServer.address().port}`;
  let timeoutClosed = false;
  timeoutServer.on("connection", (socket) => socket.once("close", () => { timeoutClosed = true; }));
  const start = Date.now();
  await assert.rejects(loadGenesisParameters({
    profile: timeoutProfile,
    importModule: async (name) => name === "@midnight-ntwrk/ledger-v8"
      ? { LedgerState: { deserialize: () => ({ serialize: () => Buffer.from("public generated genesis"), parameters: { dust: {} } }) } }
      : { WebSocket: wsSdk.WebSocket },
  }), errorOf("ENVIRONMENT"));
  assert.ok(Date.now() - start < 6500);
  await new Promise((resolve) => setTimeout(resolve, 25));
  assert.equal(timeoutClosed, true);
});

test("pending WebSocket handshake timeout and abort keep error handlers through teardown", {
  skip: !wsSdk,
}, async (t) => {
  const server = createServer();
  const openSockets = new Set();
  server.on("upgrade", (_request, socket) => {
    openSockets.add(socket);
    socket.once("close", () => openSockets.delete(socket));
    socket.resume();
  });
  server.listen(0, "127.0.0.1");
  await new Promise((resolve) => server.once("listening", resolve));
  const clients = [];
  class CapturedWebSocket extends wsSdk.WebSocket {
    constructor(...args) {
      super(...args);
      clients.push(this);
    }
  }
  t.after(() => {
    for (const socket of openSockets) socket.destroy();
    return new Promise((resolve) => server.close(resolve));
  });
  const bytes = Buffer.from("public generated genesis");
  const { profile } = await fixture(t, { bytes });
  profile.endpoints.rpc = `http://127.0.0.1:${server.address().port}`;
  const importModule = async (name) => name === "@midnight-ntwrk/ledger-v8"
    ? { LedgerState: { deserialize: () => ({ serialize: () => bytes, parameters: { dust: {} } }) } }
    : { WebSocket: CapturedWebSocket };

  const abortedHandshake = new Promise((resolve) => server.once("upgrade", resolve));
  const controller = new AbortController();
  const aborted = loadGenesisParameters({ profile, signal: controller.signal, importModule });
  await abortedHandshake;
  const abortedTransport = clients[0]._req.socket;
  const abortedTransportClosed = new Promise((resolve) => abortedTransport.once("close", resolve));
  controller.abort();
  await assert.rejects(aborted, errorOf("ENVIRONMENT"));
  await abortedTransportClosed;
  assert.equal(clients[0].readyState, wsSdk.WebSocket.CLOSED);
  assert.equal(abortedTransport.destroyed, true);

  const timedOutHandshake = new Promise((resolve) => server.once("upgrade", resolve));
  const start = Date.now();
  const timedOut = loadGenesisParameters({ profile, importModule });
  await timedOutHandshake;
  const timedOutTransport = clients[1]._req.socket;
  const timedOutTransportClosed = new Promise((resolve) => timedOutTransport.once("close", resolve));
  await assert.rejects(timedOut, errorOf("ENVIRONMENT"));
  assert.ok(Date.now() - start < 6000);
  await timedOutTransportClosed;
  assert.equal(clients[1].readyState, wsSdk.WebSocket.CLOSED);
  assert.equal(timedOutTransport.destroyed, true);
});

test("wallet setup forwards genesis ledger and DUST parameters without loading defaults", async (t) => {
  const bytes = Buffer.from("generated genesis for wallet");
  const { profile, path } = await fixture(t, { bytes });
  const dustParameters = { marker: "exact-dust-parameters" };
  const ledgerParameters = { marker: "exact-ledger-parameters", dust: dustParameters };
  const events = [];
  let defaultParameterReads = 0;
  const wallet = {
    start: async () => events.push("wallet-start"),
    stop: async () => events.push("wallet-stop"),
    state: () => ({ pipe: () => ({}) }),
    balanceUnboundTransaction: async () => ({}),
    signRecipe: async (recipe) => recipe,
    finalizeRecipe: async (recipe) => recipe,
    submitTransaction: async () => "submitted",
  };
  const sdk = {
    "@midnight-ntwrk/ledger-v8": {
      LedgerState: { deserialize: (actual) => {
        assert.deepEqual(Buffer.from(actual), bytes);
        return { serialize: () => bytes, parameters: ledgerParameters };
      } },
      LedgerParameters: { initialParameters: () => { defaultParameterReads++; throw Error("default params forbidden"); } },
      ZswapSecretKeys: { fromSeed: () => ({ coinPublicKey: new Uint8Array([1]), encryptionPublicKey: new Uint8Array([2]) }) },
      DustSecretKey: { fromSeed: () => ({}) },
    },
    "@midnight-ntwrk/wallet-sdk-hd": { Roles: { Zswap: 1, NightExternal: 2, Dust: 3 }, HDWallet: { fromSeed: () => ({
      type: "seedOk",
      hdWallet: {
        selectAccount: () => ({ selectRole: () => ({ deriveKeyAt: () => ({ type: "keyDerived", key: new Uint8Array(32) }) }) }),
        clear: () => events.push("hd-clear"),
      },
    }) } },
    "@midnight-ntwrk/wallet-sdk-facade": { WalletFacade: { init: async (options) => {
      assert.equal(options.configuration.networkId, "undeployed");
      options.shielded(); options.unshielded(); options.dust();
      return wallet;
    } } },
    "@midnight-ntwrk/wallet-sdk-shielded": { ShieldedWallet: () => ({ startWithSeed: () => ({}) }) },
    "@midnight-ntwrk/wallet-sdk-unshielded-wallet": {
      InMemoryTransactionHistoryStorage: class {},
      PublicKey: { fromKeyStore: () => ({}) },
      createKeystore: () => ({ signData: () => new Uint8Array([3]) }),
      UnshieldedWallet: () => ({ startWithPublicKey: () => ({}) }),
    },
    "@midnight-ntwrk/wallet-sdk-dust-wallet": { DustWallet: (configuration) => {
      assert.equal(configuration.costParameters.ledgerParams, ledgerParameters);
      return { startWithSeed: (_seed, params) => {
        assert.equal(params, dustParameters);
        return {};
      } };
    } },
    rxjs: { filter: (predicate) => predicate, timeout: () => ({}), firstValueFrom: async () => ({}) },
    ws: { WebSocket: class {} },
  };
  sdk["@midnight-ntwrk/ledger-v8"].LedgerState.deserialize = (actual) => {
    assert.deepEqual(Buffer.from(actual), bytes);
    return { serialize: () => bytes, parameters: ledgerParameters };
  };
  profile.wallet.genesisState.path = path;
  let seedReads = 0;
  const context = await createWalletContext({
    profile,
    deadlineEpochMs: Date.now() + 10000,
    dependencies: {
      readSecret: async () => { seedReads++; return "a".repeat(64); },
      importModule: async (name) => name === "ws" ? sdk.ws : sdk[name],
      connectGenesisHash: async ({ url }) => {
        assert.equal(url.hostname, "127.0.0.1");
        return profile.wallet.genesisState.genesisHash;
      },
    },
  });
  assert.equal(seedReads, 1);
  assert.equal(defaultParameterReads, 0);
  assert.deepEqual(events, ["hd-clear", "wallet-start"]);
  await context.close();
});

test("wrong genesis hash and SDK decoder failures refuse before reading the wallet seed", async (t) => {
  const { profile } = await fixture(t);
  let secretReads = 0;
  const dependencies = {
    readSecret: async () => { secretReads++; return "a".repeat(64); },
    importModule: async (name) => name === "@midnight-ntwrk/ledger-v8"
      ? { LedgerState: { deserialize: () => { throw new Error("private SDK diagnostic"); } } }
      : { WebSocket: class {} },
  };
  await assert.rejects(createWalletContext({ profile, deadlineEpochMs: Date.now() + 10000, dependencies }), errorOf("ENVIRONMENT"));
  assert.equal(secretReads, 0);

  dependencies.importModule = async (name) => name === "@midnight-ntwrk/ledger-v8"
    ? { LedgerState: { deserialize: () => ({ serialize: () => Buffer.from("public generated genesis"), parameters: { dust: {} } }) } }
    : { WebSocket: class {} };
  dependencies.connectGenesisHash = async () => "b".repeat(64);
  await assert.rejects(createWalletContext({ profile, deadlineEpochMs: Date.now() + 10000, dependencies }), errorOf("ENVIRONMENT"));
  assert.equal(secretReads, 0);
});
