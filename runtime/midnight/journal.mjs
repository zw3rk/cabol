// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { open, mkdir, readFile, rename, rm, readdir } from "node:fs/promises";
import { join } from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { fail, identifier } from "./config.mjs";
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
/** Filesystem Lamport bakery lock. Each invocation owns a unique record, so
 * crash cleanup never unlinks a successor's lock. Atomic rename publishes each
 * ticket; dead PIDs are ignored, while a live owner is never timed out/stolen. */
export async function withStateLock({
  stateDirectory,
  action,
  deadlineEpochMs = Date.now() + 10000,
}) {
  const root = join(stateDirectory, "operations", ".locks");
  await mkdir(root, { recursive: true, mode: 0o700 });
  const id = randomUUID(),
    mine = join(root, `${id}.json`);
  const live = (pid) => {
    try {
      process.kill(pid, 0);
      return true;
    } catch (e) {
      return e.code !== "ESRCH";
    }
  };
  const readTickets = async () => {
    const out = [];
    for (const name of await readdir(root)) {
      if (!name.endsWith(".json")) continue;
      try {
        const x = JSON.parse(await readFile(join(root, name), "utf8"));
        if (
          !Number.isSafeInteger(x.pid) ||
          x.pid < 1 ||
          !Number.isSafeInteger(x.ticket) ||
          x.ticket < 0
        )
          fail("ENVIRONMENT");
        if (live(x.pid)) out.push({ ...x, id: name.slice(0, -5) });
        else await rm(join(root, name), { force: true });
      } catch (e) {
        if (e.code !== "ENOENT") throw e;
      }
    }
    return out;
  };
  try {
    await atomicJson({ path: mine, value: { pid: process.pid, ticket: 0 } });
    const ticket =
      Math.max(0, ...(await readTickets()).map((x) => x.ticket)) + 1;
    if (!Number.isSafeInteger(ticket)) fail("ENVIRONMENT");
    await atomicJson({ path: mine, value: { pid: process.pid, ticket } });
    for (;;) {
      const peers = (await readTickets()).filter((x) => x.id !== id);
      if (
        !peers.some(
          (x) =>
            x.ticket === 0 ||
            x.ticket < ticket ||
            (x.ticket === ticket && x.id < id),
        )
      )
        break;
      if (Date.now() >= deadlineEpochMs) fail("RESERVED");
      await new Promise((r) => setTimeout(r, 15));
    }
    return await action();
  } finally {
    await rm(mine, { force: true });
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
  prepared: ["signed", "confirmed-failure"],
  signed: ["submitting", "confirmed-failure"],
  submitting: ["pending", "unknown", "confirmed-success", "confirmed-failure"],
  pending: ["pending", "unknown", "confirmed-success", "confirmed-failure"],
  unknown: ["unknown", "pending", "confirmed-success", "confirmed-failure"],
  "confirmed-success": ["reconciled"],
  "confirmed-failure": ["reconciled"],
  reconciled: [],
};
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
