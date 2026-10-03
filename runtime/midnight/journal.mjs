// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import {
  open,
  mkdir,
  readFile,
  rename,
  rm,
  realpath,
  lstat,
} from "node:fs/promises";
import { constants } from "node:fs";
import { join } from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { fail, identifier, RuntimeError, redactError } from "./config.mjs";
export const keyOf = (...parts) =>
  createHash("sha256").update(JSON.stringify(parts)).digest("hex");

export async function atomicJson({ path, value }) {
  const tmp = `${path}.${randomUUID()}.tmp`;
  let f;
  try {
    f = await open(tmp, "wx", 0o600);
    await f.writeFile(JSON.stringify(value));
    await f.sync();
    await f.close();
    f = null;
    await rename(tmp, path);
    const dir = await open(join(path, ".."), "r");
    try {
      await dir.sync();
    } finally {
      await dir.close();
    }
  } finally {
    if (f) await f.close();
    await rm(tmp, { force: true });
  }
}
/** Kernel-backed advisory lock on a permanent inode. There is no PID/age
 * ownership heuristic: the OS releases the lock when the descriptor/process
 * exits, and PID reuse cannot preserve it. Never unlink this lockfile.
 * The runtime state directory must reside on a local filesystem with flock. */
export async function withStateLock({
  stateDirectory,
  action,
  deadlineEpochMs = Date.now() + 10000,
}) {
  if (!Number.isSafeInteger(deadlineEpochMs)) fail("INPUT");
  let file,
    held = false,
    flock;
  try {
    let path;
    try {
      const { default: fsExt } = await import("fs-ext");
      flock = (fd, mode) =>
        new Promise((resolve, reject) => {
          fsExt.flock(fd, mode, (error) => (error ? reject(error) : resolve()));
        });
      await mkdir(stateDirectory, { recursive: true, mode: 0o700 });
      const canonical = await realpath(stateDirectory);
      const root = join(canonical, "operations");
      await mkdir(root, { recursive: true, mode: 0o700 });
      if (!(await lstat(root)).isDirectory()) fail("ENVIRONMENT");
      path = join(root, ".mutation.lock");
      file = await open(
        path,
        constants.O_CREAT | constants.O_RDWR | constants.O_NOFOLLOW,
        0o600,
      );
      const info = await file.stat();
      if (!info.isFile() || info.nlink !== 1) fail("ENVIRONMENT");
    } catch {
      fail("ENVIRONMENT");
    }
    for (;;) {
      if (Date.now() >= deadlineEpochMs) fail("RESERVED");
      try {
        await flock(file.fd, "exnb");
        held = true;
        break;
      } catch (error) {
        if (!["EAGAIN", "EWOULDBLOCK", "EACCES"].includes(error.code))
          fail("ENVIRONMENT");
        await new Promise((resolve) =>
          setTimeout(
            resolve,
            Math.min(15, Math.max(1, deadlineEpochMs - Date.now())),
          ),
        );
      }
    }
    // Fail closed if an external replacement moved the name while we waited.
    try {
      const current = await lstat(path),
        opened = await file.stat();
      if (
        !current.isFile() ||
        current.dev !== opened.dev ||
        current.ino !== opened.ino ||
        current.nlink !== 1
      )
        fail("ENVIRONMENT");
    } catch {
      fail("ENVIRONMENT");
    }
    return await action();
  } finally {
    if (file) {
      try {
        if (held) await flock(file.fd, "un");
      } finally {
        await file.close();
      }
    }
  }
}
const journalPath = (stateDirectory) =>
  join(stateDirectory, "operations", "journal.json");
async function readJournal(stateDirectory) {
  try {
    const v = JSON.parse(await readFile(journalPath(stateDirectory), "utf8"));
    if (v.format !== "cabol-midnight-journal" || v.version !== 1) fail("INPUT");
    return v;
  } catch (e) {
    if (e.code === "ENOENT")
      return {
        format: "cabol-midnight-journal",
        version: 1,
        operations: {},
        reservations: {},
      };
    throw e;
  }
}
const transitions = {
  prepared: ["signed", "confirmed-failure", "reconciled"],
  signed: ["submitting", "confirmed-failure", "reconciled"],
  submitting: ["pending", "unknown", "confirmed-success", "confirmed-failure"],
  pending: ["pending", "unknown", "confirmed-success", "confirmed-failure"],
  unknown: ["unknown", "pending", "confirmed-success", "confirmed-failure"],
  "confirmed-success": ["reconciled"],
  "confirmed-failure": ["reconciled"],
  reconciled: [],
};
/** Optional journal-v1 provenance. Unknown fields are never persisted or shown. */
export function publicLocalOutcome(value) {
  if (value?.kind === "cancelled") return { kind: "cancelled" };
  if (value?.kind !== "error" || typeof value.code !== "string") fail("INPUT");
  const kind = value.code.replace(/^MIDNIGHT-PRODUCT-/, "");
  const safe = redactError({ error: new RuntimeError(kind) });
  if (safe.code !== value.code || safe.exitCode === 6) fail("INPUT");
  return { kind: "error", code: safe.code };
}
export function publicReceipt(value = {}) {
  const out = {};
  for (const field of ["txId", "txHash", "contractAddress", "blockHash"])
    if (value[field] !== undefined) {
      if (
        typeof value[field] !== "string" ||
        !/^[a-fA-F0-9]{32,256}$/.test(value[field])
      )
        fail("INPUT");
      out[field] = value[field];
    }
  if (value.blockHeight !== undefined) {
    if (!Number.isSafeInteger(value.blockHeight) || value.blockHeight < 0)
      fail("INPUT");
    out.blockHeight = value.blockHeight;
  }
  if (value.status !== undefined) {
    if (
      !["success", "failure", "partial", "pending", "unknown"].includes(
        value.status,
      )
    )
      fail("INPUT");
    out.status = value.status;
  }
  return out;
}
export async function createOperation({ stateDirectory, operation }) {
  return withStateLock({
    stateDirectory,
    action: async () => {
      const j = await readJournal(stateDirectory);
      const {
        kind,
        networkId,
        packageDigest,
        accountId,
        privateStateId,
        contractAddress,
        expectedStateRevision,
      } = operation;
      if (
        !["deploy", "call"].includes(kind) ||
        !/^[a-f0-9]{64}$/.test(packageDigest) ||
        !Number.isSafeInteger(expectedStateRevision) ||
        expectedStateRevision < 0
      )
        fail("INPUT");
      for (const x of [networkId, accountId, privateStateId]) identifier(x);
      if (contractAddress !== undefined) identifier(contractAddress);
      const operationId = operation.operationId ?? randomUUID();
      if (
        !/^[a-zA-Z0-9-]{1,128}$/.test(operationId) ||
        j.operations[operationId]
      )
        fail("INPUT");
      const reservationIds = [
        keyOf("wallet", networkId, accountId),
        keyOf(
          "state",
          networkId,
          accountId,
          contractAddress ?? "deploy",
          privateStateId,
        ),
      ];
      if (contractAddress)
        reservationIds.push(keyOf("contract", networkId, contractAddress));
      for (const id of reservationIds) if (j.reservations[id]) fail("RESERVED");
      const op = {
        format: "cabol-midnight-operation",
        version: 1,
        operationId,
        kind,
        networkId,
        packageDigest,
        accountId,
        privateStateId,
        ...(contractAddress ? { contractAddress } : {}),
        phase: "prepared",
        expectedStateRevision,
        privateRecoveryRef: operationId,
        reservationIds,
        createdAt: new Date().toISOString(),
      };
      j.operations[operationId] = op;
      for (const id of reservationIds) j.reservations[id] = operationId;
      await atomicJson({ path: journalPath(stateDirectory), value: j });
      return structuredClone(op);
    },
  });
}
export async function loadOperation({ stateDirectory, operationId }) {
  identifier(operationId);
  const op = (await readJournal(stateDirectory)).operations[operationId];
  if (!op) fail("INPUT");
  return op;
}
export async function updateOperation({ stateDirectory, operationId, patch }) {
  return withStateLock({
    stateDirectory,
    action: async () => {
      const j = await readJournal(stateDirectory),
        op = j.operations[operationId];
      if (!op) fail("INPUT");
      for (const k of Object.keys(patch))
        if (
          ![
            "phase",
            "contractAddress",
            "txId",
            "serializedTransactionRef",
            "receipt",
            "committedRevision",
            "localOutcome",
          ].includes(k)
        )
          fail("INPUT");
      if (
        patch.phase &&
        patch.phase !== op.phase &&
        !transitions[op.phase].includes(patch.phase)
      )
        fail("INPUT");
      if (
        patch.txId !== undefined &&
        op.txId !== undefined &&
        patch.txId !== op.txId
      )
        fail("INPUT");
      if (
        patch.contractAddress !== undefined &&
        op.contractAddress !== undefined &&
        patch.contractAddress !== op.contractAddress
      )
        fail("INPUT");
      if (
        patch.committedRevision !== undefined &&
        op.committedRevision !== undefined &&
        patch.committedRevision !== op.committedRevision
      )
        fail("REVISION");
      if (patch.localOutcome !== undefined) {
        if (
          !["prepared", "signed"].includes(op.phase) ||
          patch.phase !== "reconciled" || op.receipt || patch.receipt !== undefined ||
          op.localOutcome !== undefined
        ) fail("INPUT");
        patch = { ...patch, localOutcome: publicLocalOutcome(patch.localOutcome) };
      }
      if (
        ["prepared", "signed"].includes(op.phase) && patch.phase === "reconciled" &&
        patch.localOutcome === undefined
      ) fail("INPUT");
      // Terminal local outcomes cannot later acquire a synthetic chain receipt.
      if (
        op.localOutcome !== undefined &&
        (patch.receipt !== undefined || patch.txId !== undefined || patch.committedRevision !== undefined)
      ) fail("INPUT");
      if (patch.txId !== undefined) publicReceipt({ txId: patch.txId });
      if (patch.contractAddress !== undefined)
        publicReceipt({ contractAddress: patch.contractAddress });
      if (patch.receipt !== undefined)
        patch = { ...patch, receipt: publicReceipt(patch.receipt) };
      if (
        patch.serializedTransactionRef !== undefined &&
        patch.serializedTransactionRef !== op.privateRecoveryRef
      )
        fail("INPUT");
      if (
        patch.committedRevision !== undefined &&
        (!Number.isSafeInteger(patch.committedRevision) ||
          patch.committedRevision < 1)
      )
        fail("INPUT");
      if (patch.contractAddress && !op.contractAddress) {
        const id = keyOf("contract", op.networkId, patch.contractAddress);
        if (j.reservations[id] && j.reservations[id] !== operationId)
          fail("RESERVED");
        j.reservations[id] = operationId;
        op.reservationIds.push(id);
      }
      Object.assign(op, patch);
      await atomicJson({ path: journalPath(stateDirectory), value: j });
      return structuredClone(op);
    },
  });
}
export async function reserveOperation({ stateDirectory, operationId }) {
  return withStateLock({
    stateDirectory,
    action: async () => {
      const j = await readJournal(stateDirectory),
        op = j.operations[operationId];
      if (!op || op.phase === "reconciled") fail("INPUT");
      for (const id of op.reservationIds)
        if (j.reservations[id] && j.reservations[id] !== operationId)
          fail("RESERVED");
      for (const id of op.reservationIds) j.reservations[id] = operationId;
      await atomicJson({ path: journalPath(stateDirectory), value: j });
      return op;
    },
  });
}
export async function releaseOperation({ stateDirectory, operationId }) {
  return withStateLock({
    stateDirectory,
    action: async () => {
      const j = await readJournal(stateDirectory),
        op = j.operations[operationId];
      if (!op) fail("INPUT");
      if (op.phase !== "reconciled") fail("PENDING");
      for (const id of op.reservationIds)
        if (j.reservations[id] === operationId) delete j.reservations[id];
      await atomicJson({ path: journalPath(stateDirectory), value: j });
      return op;
    },
  });
}
