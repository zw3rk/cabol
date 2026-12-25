import test from "node:test";
import assert from "node:assert/strict";
import { fork } from "node:child_process";
import { once } from "node:events";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileProviderFactory } from "./crash-worker.mjs";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
import {
  createOperation,
  loadOperation,
  withStateLock,
} from "../../../runtime/midnight/journal.mjs";
import { reconcileOperation } from "../../../runtime/midnight/transactions.mjs";
const metadata = {
  kind: "call",
  networkId: "devnet",
  accountId: "account",
  privateStateId: "state",
  contractAddress: "b".repeat(64),
  packageDigest: "a".repeat(64),
  expectedStateRevision: 0,
};
for (const phase of [
  "prepared",
  "signed",
  "submitting",
  "pending",
  "unknown",
  "confirmed-success",
  "confirmed-failure",
  "reconciled",
])
  test(`SIGKILL at ${phase} preserves the operation and safe resume`, async (t) => {
    const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-crash-"));
    t.after(() => rm(stateDirectory, { recursive: true, force: true }));
    const child = fork(
      new URL("./crash-worker.mjs", import.meta.url),
      ["worker", stateDirectory, phase],
      {
        env: {
          PATH: process.env.PATH,
          ...(process.env.CABOL_TEST_LOCK_MODULE
            ? { CABOL_TEST_LOCK_MODULE: process.env.CABOL_TEST_LOCK_MODULE }
            : {}),
        },
        stdio: ["ignore", "ignore", "pipe", "ipc"],
      },
    );
    t.after(() => child.kill("SIGKILL"));
    const timer = setTimeout(() => child.kill("SIGKILL"), 15000);
    t.after(() => clearTimeout(timer));
    const [{ operationId }] = await once(child, "message");
    const exited = once(child, "exit");
    child.kill("SIGKILL");
    await exited;
    const op = await loadOperation({ stateDirectory, operationId });
    assert.equal(op.phase, phase);
    if (phase !== "reconciled")
      await assert.rejects(
        createOperation({ stateDirectory, operation: metadata }),
        /reserved/,
      );
    const privateStore = await createPrivateStore({
      ...metadata,
      stateDirectory,
      passwordProvider: () => "test-only",
      providerFactory: fileProviderFactory(stateDirectory),
    });
    const done = await reconcileOperation({
      stateDirectory,
      operationId,
      privateStore,
      deadlineEpochMs: Date.now() + 10000,
      watch: async () => ({ status: "success", txId: "d".repeat(64) }),
    });
    assert.equal(done.phase, "reconciled");
    assert.deepEqual(
      await reconcileOperation({
        stateDirectory,
        operationId,
        privateStore,
        deadlineEpochMs: Date.now() + 10000,
      }),
      done,
    );
    await createOperation({
      stateDirectory,
      operation: {
        ...metadata,
        expectedStateRevision: done.committedRevision ?? 0,
      },
    });
  });
test("dead process lock owner cannot leave a permanent write lock", async (t) => {
  const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-lock-crash-"));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const child = fork(
    new URL("./crash-worker.mjs", import.meta.url),
    ["lock", stateDirectory],
    {
      env: {
        PATH: process.env.PATH,
        ...(process.env.CABOL_TEST_LOCK_MODULE
          ? { CABOL_TEST_LOCK_MODULE: process.env.CABOL_TEST_LOCK_MODULE }
          : {}),
      },
      stdio: ["ignore", "ignore", "pipe", "ipc"],
    },
  );
  t.after(() => child.kill("SIGKILL"));
  const timer = setTimeout(() => child.kill("SIGKILL"), 15000);
  t.after(() => clearTimeout(timer));
  await once(child, "message");
  const exited = once(child, "exit");
  child.kill("SIGKILL");
  await exited;
  assert.equal(
    await withStateLock({ stateDirectory, action: async () => 42 }),
    42,
  );
});
