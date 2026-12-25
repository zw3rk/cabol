import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import {
  createOperation,
  loadOperation,
  updateOperation,
  releaseOperation,
} from "../../../runtime/midnight/journal.mjs";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
import {
  runTransaction,
  reconcileOperation,
} from "../../../runtime/midnight/transactions.mjs";
import { redactError, fail } from "../../../runtime/midnight/config.mjs";

const meta = {
  kind: "call",
  networkId: "devnet",
  packageDigest: "a".repeat(64),
  accountId: "account",
  privateStateId: "state",
  contractAddress: "b".repeat(64),
  expectedStateRevision: 0,
};
async function fixture(t) {
  const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-runtime-"));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const db = new Map();
  const providerFactory = () => {
    let address;
    return {
      setContractAddress(a) {
        address = a;
      },
      async get(k) {
        return structuredClone(db.get(`${address}:${k}`) ?? null);
      },
      async set(k, v) {
        db.set(`${address}:${k}`, structuredClone(v));
      },
    };
  };
  const privateStore = await createPrivateStore({
    stateDirectory,
    networkId: meta.networkId,
    accountId: meta.accountId,
    passwordProvider: () => "test-password-123456",
    providerFactory,
  });
  return { stateDirectory, privateStore, db };
}
test("durable reservation blocks another process-shaped invocation and pending release", async (t) => {
  const { stateDirectory } = await fixture(t);
  const op = await createOperation({ stateDirectory, operation: meta });
  await assert.rejects(
    createOperation({ stateDirectory, operation: meta }),
    /reserved/,
  );
  await updateOperation({
    stateDirectory,
    operationId: op.operationId,
    patch: { phase: "signed" },
  });
  await updateOperation({
    stateDirectory,
    operationId: op.operationId,
    patch: { phase: "submitting" },
  });
  await updateOperation({
    stateDirectory,
    operationId: op.operationId,
    patch: { phase: "unknown" },
  });
  await assert.rejects(
    releaseOperation({ stateDirectory, operationId: op.operationId }),
    /unresolved/,
  );
  assert.equal(
    (await loadOperation({ stateDirectory, operationId: op.operationId }))
      .phase,
    "unknown",
  );
});
test("private state CAS is atomic and operation application is idempotent", async (t) => {
  const { privateStore } = await fixture(t);
  const scope = {
    contractAddress: meta.contractAddress,
    privateStateId: "state",
  };
  await privateStore.stageRecovery({
    ...scope,
    operationId: "op-1",
    recovery: {
      nextPrivateState: { secret: "SENTINEL" },
      maintenanceKey: "KEY",
    },
  });
  assert.equal((await privateStore.read(scope)).revision, 0);
  assert.equal(
    await privateStore.commitOperation({
      ...scope,
      operationId: "op-1",
      expectedStateRevision: 0,
    }),
    1,
  );
  assert.equal(
    await privateStore.commitOperation({
      ...scope,
      operationId: "op-1",
      expectedStateRevision: 0,
    }),
    1,
  );
  await privateStore.stageRecovery({
    ...scope,
    operationId: "op-2",
    recovery: { nextPrivateState: { secret: "NEW" } },
  });
  await assert.rejects(
    privateStore.commitOperation({
      ...scope,
      operationId: "op-2",
      expectedStateRevision: 0,
    }),
    /revision/,
  );
  assert.equal((await privateStore.read(scope)).state.secret, "SENTINEL");
  assert.equal(
    (await privateStore.read({ ...scope, contractAddress: "c".repeat(64) }))
      .revision,
    0,
  );
});
test("send timeout retains barrier, restart reconciliation commits once and never sends", async (t) => {
  const f = await fixture(t);
  let sends = 0;
  const outcome = await runTransaction({
    ...f,
    operation: meta,
    deadlineEpochMs: Date.now() + 10000,
    prepare: async () => ({
      transaction: "unproven",
      recovery: { nextPrivateState: { secret: "SENTINEL" } },
    }),
    prove: async (x) => x,
    balance: async (x) => x,
    sign: async () => ({
      transaction: "signed",
      serializedTransaction: new Uint8Array([1, 2]),
      txId: "d".repeat(64),
    }),
    submit: async () => {
      sends++;
      throw Error("SENTINEL password URL token");
    },
    watch: async () => {
      throw Error("not called");
    },
  });
  assert.equal(outcome.phase, "unknown");
  assert.equal(sends, 1);
  await assert.rejects(
    createOperation({ stateDirectory: f.stateDirectory, operation: meta }),
    /reserved/,
  );
  const args = {
    ...f,
    operationId: outcome.operationId,
    deadlineEpochMs: Date.now() + 10000,
    watch: async () => ({ status: "success", txId: "d".repeat(64) }),
  };
  const done = await reconcileOperation(args);
  assert.equal(done.phase, "reconciled");
  assert.equal(done.committedRevision, 1);
  assert.deepEqual(await reconcileOperation(args), done);
  assert.equal(sends, 1);
  const publicJournal = await readFile(
    join(f.stateDirectory, "operations", "journal.json"),
    "utf8",
  );
  assert.ok(!publicJournal.includes("SENTINEL"));
  await createOperation({
    stateDirectory: f.stateDirectory,
    operation: { ...meta, expectedStateRevision: 1 },
  });
});
test("local rejection contacts no prover, and partial success retains reservations", async (t) => {
  const f = await fixture(t);
  let proofs = 0;
  await assert.rejects(
    runTransaction({
      ...f,
      operation: meta,
      deadlineEpochMs: Date.now() + 10000,
      prepare: async () => {
        fail("REJECT");
      },
      prove: async () => {
        proofs++;
      },
    }),
    /rejected/,
  );
  assert.equal(proofs, 0);
  const out = await runTransaction({
    ...f,
    operation: meta,
    deadlineEpochMs: Date.now() + 10000,
    prepare: async () => ({
      transaction: 1,
      recovery: { nextPrivateState: {} },
    }),
    prove: async (x) => x,
    balance: async (x) => x,
    sign: async () => ({
      transaction: 1,
      serializedTransaction: new Uint8Array([1]),
      txId: "d".repeat(64),
    }),
    submit: async () => "d".repeat(64),
    watch: async () => ({ status: "partial" }),
  });
  assert.equal(out.phase, "unknown");
  await assert.rejects(
    createOperation({ stateDirectory: f.stateDirectory, operation: meta }),
    /reserved/,
  );
});
test("redaction never forwards arbitrary provider diagnostics", () => {
  const e = redactError({
    error: Error("https://user:SECRET@example/a?token=SECRET password SECRET"),
  });
  assert.ok(!JSON.stringify(e).includes("SECRET"));
});
test("parallel reservations allow exactly one writer", async (t) => {
  const { stateDirectory } = await fixture(t);
  const results = await Promise.allSettled(
    Array.from({ length: 8 }, () =>
      createOperation({ stateDirectory, operation: meta }),
    ),
  );
  assert.equal(results.filter((x) => x.status === "fulfilled").length, 1);
  assert.equal(results.filter((x) => x.status === "rejected").length, 7);
});
test("success-save interruption remains reserved and repeated resume repairs the hook", async (t) => {
  const f = await fixture(t);
  let sends = 0,
    hooks = 0;
  const callbacks = {
    prepare: async () => ({
      transaction: 1,
      recovery: { nextPrivateState: { secret: "PRIVATE" } },
    }),
    prove: async (x) => x,
    balance: async (x) => x,
    sign: async () => ({
      transaction: 1,
      serializedTransaction: new Uint8Array([1]),
      txId: "d".repeat(64),
    }),
    submit: async () => {
      sends++;
      return "d".repeat(64);
    },
    watch: async () => ({ status: "success", txId: "d".repeat(64) }),
  };
  const operation = { ...meta, operationId: "crash-after-confirmation" };
  await assert.rejects(
    runTransaction({
      ...f,
      operation,
      ...callbacks,
      deadlineEpochMs: Date.now() + 10000,
      onSuccess: async () => {
        throw Error("save interrupted");
      },
    }),
  );
  assert.equal(
    (
      await loadOperation({
        stateDirectory: f.stateDirectory,
        operationId: operation.operationId,
      })
    ).phase,
    "confirmed-success",
  );
  await assert.rejects(
    createOperation({ stateDirectory: f.stateDirectory, operation: meta }),
    /reserved/,
  );
  const result = await reconcileOperation({
    ...f,
    operationId: operation.operationId,
    deadlineEpochMs: Date.now() + 10000,
    watch: async () => {
      throw Error("already confirmed");
    },
    onSuccess: async () => {
      hooks++;
    },
  });
  assert.equal(result.committedRevision, 1);
  assert.equal(result.phase, "reconciled");
  assert.equal(hooks, 1);
  assert.equal(sends, 1);
});
test("mismatched chain identity never commits private state", async (t) => {
  const f = await fixture(t);
  const op = await createOperation({
    stateDirectory: f.stateDirectory,
    operation: meta,
  });
  await updateOperation({
    stateDirectory: f.stateDirectory,
    operationId: op.operationId,
    patch: { phase: "signed", txId: "d".repeat(64) },
  });
  await updateOperation({
    stateDirectory: f.stateDirectory,
    operationId: op.operationId,
    patch: { phase: "submitting" },
  });
  const out = await reconcileOperation({
    ...f,
    operationId: op.operationId,
    deadlineEpochMs: Date.now() + 10000,
    watch: async () => ({ status: "success", txId: "e".repeat(64) }),
  });
  assert.equal(out.phase, "unknown");
  assert.equal(
    (
      await f.privateStore.read({
        contractAddress: meta.contractAddress,
        privateStateId: "state",
      })
    ).revision,
    0,
  );
});
