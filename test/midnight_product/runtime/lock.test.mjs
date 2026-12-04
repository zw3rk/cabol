import test from "node:test";
import assert from "node:assert/strict";
import {
  mkdtemp,
  mkdir,
  writeFile,
  rm,
  stat,
  symlink,
  utimes,
} from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fork } from "node:child_process";
import { once } from "node:events";
import { withStateLock } from "../../../runtime/midnight/journal.mjs";
async function directory(t) {
  const root = await mkdtemp(join(tmpdir(), "cabol-os-lock-"));
  t.after(() => rm(root, { recursive: true, force: true }));
  return root;
}
function childEnvironment() {
  return {
    PATH: process.env.PATH,
    ...(process.env.CABOL_TEST_LOCK_MODULE
      ? { CABOL_TEST_LOCK_MODULE: process.env.CABOL_TEST_LOCK_MODULE }
      : {}),
  };
}
function firstMessage(child, exited) {
  return Promise.race([
    once(child, "message"),
    exited.then(() => {
      throw Error("Lock test child exited before readiness");
    }),
  ]);
}
test("D-03 stale legacy tickets with reused live PID cannot block kernel lock ownership", async (t) => {
  const stateDirectory = await directory(t);
  const tickets = join(stateDirectory, "operations", ".locks");
  await mkdir(tickets, { recursive: true });
  for (const ticket of [0, 1]) {
    await writeFile(
      join(tickets, "stale.json"),
      JSON.stringify({
        pid: process.pid,
        ticket,
        processStart: "old-incarnation",
        bootId: "old-boot",
      }),
    );
    assert.equal(
      await withStateLock({
        stateDirectory,
        deadlineEpochMs: Date.now() + 10000,
        action: async () => 42,
      }),
      42,
    );
  }
});
test("D-03 a genuine live owner is never stolen, and release preserves the lock inode", async (t) => {
  const stateDirectory = await directory(t);
  const child = fork(
    new URL("./crash-worker.mjs", import.meta.url),
    ["lock", stateDirectory],
    { env: childEnvironment(), stdio: ["ignore", "ignore", "pipe", "ipc"] },
  );
  t.after(() => child.kill("SIGKILL"));
  const timer = setTimeout(() => child.kill("SIGKILL"), 15000);
  t.after(() => clearTimeout(timer));
  const exited = once(child, "exit");
  await firstMessage(child, exited);
  const lockPath = join(stateDirectory, "operations", ".mutation.lock");
  const before = await stat(lockPath);
  await utimes(lockPath, new Date(0), new Date(0));
  await assert.rejects(
    withStateLock({
      stateDirectory,
      deadlineEpochMs: Date.now() + 100,
      action: async () => {
        throw Error("stole live owner");
      },
    }),
    (e) => e.code === "MIDNIGHT-PRODUCT-RESERVED",
  );
  child.kill("SIGKILL");
  await exited;
  assert.equal(
    await withStateLock({ stateDirectory, action: async () => 42 }),
    42,
  );
  const after = await stat(lockPath);
  assert.equal(after.ino, before.ino);
  assert.equal(after.dev, before.dev);
});
test("D-03 canonical aliases contend, callback failure unlocks, and symlink lockfiles reject", async (t) => {
  const stateDirectory = await directory(t),
    alias = stateDirectory + "-alias";
  await symlink(stateDirectory, alias);
  t.after(() => rm(alias, { force: true }));
  await withStateLock({
    stateDirectory,
    action: async () => {
      await assert.rejects(
        withStateLock({
          stateDirectory: alias,
          deadlineEpochMs: Date.now() + 100,
          action: async () => true,
        }),
        (e) => e.code === "MIDNIGHT-PRODUCT-RESERVED",
      );
    },
  });
  await assert.rejects(
    withStateLock({
      stateDirectory,
      action: async () => {
        throw Error("test callback failed");
      },
    }),
    /test callback failed/,
  );
  assert.equal(
    await withStateLock({ stateDirectory: alias, action: async () => 42 }),
    42,
  );
  const other = await directory(t);
  await mkdir(join(other, "operations"));
  await symlink(
    join(stateDirectory, "operations", ".mutation.lock"),
    join(other, "operations", ".mutation.lock"),
  );
  await assert.rejects(
    withStateLock({ stateDirectory: other, action: async () => true }),
    (e) => e.code === "MIDNIGHT-PRODUCT-ENVIRONMENT",
  );
});
test("D-03 four separate processes grant only one durable wallet reservation", async (t) => {
  const stateDirectory = await directory(t);
  const children = Array.from({ length: 4 }, () =>
    fork(
      new URL("./crash-worker.mjs", import.meta.url),
      ["reserve", stateDirectory],
      { env: childEnvironment(), stdio: ["ignore", "ignore", "pipe", "ipc"] },
    ),
  );
  t.after(() => children.forEach((child) => child.kill("SIGKILL")));
  const timer = setTimeout(
    () => children.forEach((child) => child.kill("SIGKILL")),
    15000,
  );
  t.after(() => clearTimeout(timer));
  const results = await Promise.all(
    children.map(async (child) => {
      const exited = once(child, "exit");
      const [{ status }] = await firstMessage(child, exited);
      const [code, signal] = await exited;
      assert.equal(code, 0);
      assert.equal(signal, null);
      return status;
    }),
  );
  assert.equal(results.filter((x) => x === "accepted").length, 1);
  assert.equal(
    results.filter((x) => x === "MIDNIGHT-PRODUCT-RESERVED").length,
    3,
  );
});
