import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, readFile, writeFile, mkdir } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
import { RuntimeError } from "../../../runtime/midnight/config.mjs";
import { keyOf } from "../../../runtime/midnight/journal.mjs";
import {
  registerDeployment,
  resolveDeployment,
} from "../../../runtime/midnight/registry.mjs";
const scope = {
  contractAddress: "a".repeat(64),
  privateStateId: "state",
  operationId: "bootstrap-1",
};
async function directory(t) {
  const dir = await mkdtemp(join(tmpdir(), "cabol-bootstrap-"));
  t.after(() => rm(dir, { recursive: true, force: true }));
  return dir;
}
async function fixture(t) {
  const stateDirectory = await directory(t),
    db = new Map();
  let rejectAuthentication = false;
  const providerFactory = () => {
    let address;
    return {
      setContractAddress(a) {
        address = a;
      },
      async get(id) {
        if (rejectAuthentication) throw Error("PRIVATE diagnostic");
        return structuredClone(db.get(`${address}:${id}`) ?? null);
      },
      async set(id, value) {
        db.set(`${address}:${id}`, structuredClone(value));
      },
    };
  };
  const options = {
    stateDirectory,
    networkId: "devnet",
    accountId: "account",
    passwordProvider: () => "synthetic",
    providerFactory,
  };
  return {
    options,
    db,
    store: await createPrivateStore(options),
    rejectAuth: () => {
      rejectAuthentication = true;
    },
  };
}
test("bootstrap initializes once under concurrent access, clones recovery, and leaves application state uncommitted", async (t) => {
  const { options, store } = await fixture(t);
  const second = await createPrivateStore(options);
  let calls = 0;
  const initial = { nextPrivateState: { secret: "SYNTHETIC", counter: 0n } };
  const initialize = async () => {
    calls++;
    await new Promise((resolve) => setTimeout(resolve, 20));
    return initial;
  };
  const results = await Promise.all(
    [store, second, store, second].map((s) =>
      s.ensureRecovery({ ...scope, initialize }),
    ),
  );
  assert.equal(calls, 1);
  for (const r of results) assert.deepEqual(r, initial);
  results[0].nextPrivateState.secret = "changed";
  initial.nextPrivateState.secret = "also changed";
  assert.equal(
    (await store.getRecovery(scope)).nextPrivateState.secret,
    "SYNTHETIC",
  );
  assert.deepEqual(await store.read(scope), { state: null, revision: 0 });
  assert.equal(
    await store.commitOperation({ ...scope, expectedStateRevision: 0 }),
    1,
  );
  assert.equal((await store.read(scope)).revision, 1);
});
test("bootstrap authentication and initializer failures do not persist recovery or change revision", async (t) => {
  const { store, rejectAuth } = await fixture(t);
  const witness = new RuntimeError("WITNESS");
  await assert.rejects(
    store.ensureRecovery({
      ...scope,
      initialize: async () => {
        throw witness;
      },
    }),
    (error) => error === witness,
  );
  await assert.rejects(
    store.ensureRecovery({
      ...scope,
      initialize: async () => {
        throw Error("PRIVATE diagnostic");
      },
    }),
    (error) =>
      error.code === "MIDNIGHT-PRODUCT-ENVIRONMENT" &&
      !error.message.includes("PRIVATE"),
  );
  for (const result of [null, {}, []])
    await assert.rejects(
      store.ensureRecovery({ ...scope, initialize: async () => result }),
      /unavailable/,
    );
  await assert.rejects(store.getRecovery(scope), /unavailable/);
  assert.deepEqual(await store.read(scope), { state: null, revision: 0 });
  rejectAuth();
  let calls = 0;
  await assert.rejects(
    store.ensureRecovery({
      ...scope,
      initialize: async () => {
        calls++;
        return { nextPrivateState: {} };
      },
    }),
    /unavailable/,
  );
  assert.equal(calls, 0);
});
const deployment = {
  networkId: "devnet",
  contractAddress: scope.contractAddress,
  packageDigest: "b".repeat(64),
  bundleRoot: "/checked/cache",
  operationId: scope.operationId,
  privateStateId: scope.privateStateId,
  accountId: "account",
  receipt: { status: "unknown" },
};
const registryFile = (stateDirectory) =>
  join(
    stateDirectory,
    "deployments",
    `${keyOf(deployment.networkId, deployment.contractAddress)}.json`,
  );
test("optional registry lookup distinguishes absent records from corrupt schema and IO failures", async (t) => {
  const stateDirectory = await directory(t),
    args = { stateDirectory, ...deployment };
  assert.equal(await resolveDeployment({ ...args, allowMissing: true }), null);
  await assert.rejects(
    resolveDeployment(args),
    (e) => e.code === "MIDNIGHT-PRODUCT-PACKAGE",
  );
  const record = await registerDeployment({ stateDirectory, deployment });
  assert.deepEqual(
    await resolveDeployment({ ...args, allowMissing: true }),
    record,
  );
  for (const content of [
    "{",
    JSON.stringify({ ...record, accountId: undefined }),
    JSON.stringify({ ...record, bindingKind: "different" }),
    JSON.stringify({ ...record, version: 2 }),
  ]) {
    await writeFile(registryFile(stateDirectory), content);
    await assert.rejects(
      resolveDeployment({ ...args, allowMissing: true }),
      (e) => e.code === "MIDNIGHT-PRODUCT-PACKAGE",
    );
  }
  await rm(registryFile(stateDirectory));
  await mkdir(registryFile(stateDirectory));
  await assert.rejects(
    resolveDeployment({ ...args, allowMissing: true }),
    (e) => e.code === "MIDNIGHT-PRODUCT-PACKAGE",
  );
});
test("attached registry bindings are immutable across account and binding changes; deployed bytes stay unchanged", async (t) => {
  const stateDirectory = await directory(t);
  const attached = { ...deployment, bindingKind: "attached" };
  const record = await registerDeployment({
    stateDirectory,
    deployment: attached,
  });
  assert.equal(record.bindingKind, "attached");
  const before = await readFile(registryFile(stateDirectory));
  await registerDeployment({ stateDirectory, deployment: attached });
  assert.deepEqual(await readFile(registryFile(stateDirectory)), before);
  for (const changed of [
    { ...attached, accountId: "other-account" },
    deployment,
  ]) {
    await assert.rejects(
      registerDeployment({ stateDirectory, deployment: changed }),
      (e) => e.code === "MIDNIGHT-PRODUCT-PACKAGE",
    );
    assert.deepEqual(await readFile(registryFile(stateDirectory)), before);
  }
  await assert.rejects(
    registerDeployment({
      stateDirectory,
      deployment: { ...attached, bindingKind: "invalid" },
    }),
    (e) => e.code === "MIDNIGHT-PRODUCT-INPUT",
  );
  const legacyRoot = await directory(t);
  const legacy = await registerDeployment({
    stateDirectory: legacyRoot,
    deployment,
  });
  assert.equal(Object.hasOwn(legacy, "bindingKind"), false);
  assert.equal(
    await readFile(registryFile(legacyRoot), "utf8"),
    JSON.stringify({
      format: "cabol-midnight-deployment",
      version: 1,
      ...deployment,
    }),
  );
});
test(
  "encrypted bootstrap survives process death and wrong-password retry cannot overwrite it",
  { skip: !process.env.CABOL_TEST_SDK_ROOT },
  async (t) => {
    const { fork } = await import("node:child_process");
    const { once } = await import("node:events");
    const { pathToFileURL } = await import("node:url");
    const { readdir } = await import("node:fs/promises");
    const stateDirectory = await directory(t);
    const child = fork(
      new URL("./bootstrap-worker.mjs", import.meta.url),
      [stateDirectory],
      {
        env: {
          PATH: process.env.PATH,
          CABOL_TEST_SDK_ROOT: process.env.CABOL_TEST_SDK_ROOT,
          ...(process.env.CABOL_TEST_LOCK_MODULE
            ? { CABOL_TEST_LOCK_MODULE: process.env.CABOL_TEST_LOCK_MODULE }
            : {}),
        },
        stdio: ["ignore", "ignore", "pipe", "ipc"],
      },
    );
    const timer = setTimeout(() => child.kill("SIGKILL"), 15000);
    t.after(() => {
      clearTimeout(timer);
      child.kill("SIGKILL");
    });
    const exited = once(child, "exit");
    await Promise.race([
      once(child, "message"),
      exited.then(() => {
        throw Error("Bootstrap child exited before persisted recovery");
      }),
    ]);
    child.kill("SIGKILL");
    await exited;
    const { levelPrivateStateProvider } = await import(
      pathToFileURL(
        join(
          process.env.CABOL_TEST_SDK_ROOT,
          "@midnight-ntwrk/midnight-js-level-private-state-provider/dist/index.mjs",
        ),
      )
    );
    const options = {
      stateDirectory,
      networkId: "devnet",
      accountId: "account",
      providerFactory: levelPrivateStateProvider,
    };
    const reopened = await createPrivateStore({
      ...options,
      passwordProvider: () => "Test-Phrase-9!k7Qz4",
    });
    let calls = 0;
    const initialize = async () => {
      calls++;
      return { nextPrivateState: { changed: true } };
    };
    const recovered = await reopened.ensureRecovery({ ...scope, initialize });
    assert.equal(calls, 0);
    assert.equal(
      recovered.nextPrivateState.secret,
      "BOOTSTRAP-PRIVATE-SENTINEL",
    );
    assert.deepEqual(await reopened.read(scope), { state: null, revision: 0 });
    const wrong = await createPrivateStore({
      ...options,
      passwordProvider: () => "Wrong-Phrase-7!j5Xs2",
    });
    await assert.rejects(
      wrong.ensureRecovery({ ...scope, initialize }),
      (e) => e.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
    );
    assert.equal(calls, 0);
    assert.deepEqual(await reopened.getRecovery(scope), recovered);
    async function inspect(path) {
      for (const entry of await readdir(path, { withFileTypes: true })) {
        const filename = join(path, entry.name);
        if (entry.isDirectory()) await inspect(filename);
        else
          assert.equal(
            (await readFile(filename)).includes(
              Buffer.from("BOOTSTRAP-PRIVATE-SENTINEL"),
            ),
            false,
          );
      }
    }
    await inspect(stateDirectory);
  },
);
