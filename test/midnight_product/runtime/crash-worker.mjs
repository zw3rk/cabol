// Test-only plaintext persistence. Production always uses the encrypted SDK provider.
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import {
  createOperation,
  updateOperation,
  atomicJson,
  keyOf,
  withStateLock,
} from "../../../runtime/midnight/journal.mjs";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
export const fileProviderFactory = (stateDirectory) => () => {
  let address;
  return {
    setContractAddress(a) {
      address = a;
    },
    async get(id) {
      try {
        return JSON.parse(
          await readFile(
            join(stateDirectory, `test-private-${keyOf(address, id)}.json`),
            "utf8",
          ),
        );
      } catch (e) {
        if (e.code === "ENOENT") return null;
        throw e;
      }
    },
    async set(id, value) {
      await atomicJson({
        path: join(stateDirectory, `test-private-${keyOf(address, id)}.json`),
        value,
      });
    },
  };
};
if (process.argv[2] === "worker") {
  const [stateDirectory, phase] = process.argv.slice(3);
  const metadata = {
    kind: "call",
    networkId: "devnet",
    accountId: "account",
    privateStateId: "state",
    contractAddress: "b".repeat(64),
    packageDigest: "a".repeat(64),
    expectedStateRevision: 0,
  };
  const store = await createPrivateStore({
    ...metadata,
    stateDirectory,
    passwordProvider: () => "test-only",
    providerFactory: fileProviderFactory(stateDirectory),
  });
  let op = await createOperation({ stateDirectory, operation: metadata });
  await store.stageRecovery({
    ...metadata,
    operationId: op.operationId,
    recovery: {
      nextPrivateState: { counter: "1" },
      serializedTransaction: new Uint8Array([1]),
    },
  });
  const sequence = [
    "signed",
    "submitting",
    ...(phase === "unknown" ? ["unknown"] : ["pending"]),
    ...(phase === "confirmed-failure"
      ? ["confirmed-failure"]
      : ["confirmed-success"]),
    "reconciled",
  ];
  if (phase !== "prepared")
    for (const next of sequence) {
      op = await updateOperation({
        stateDirectory,
        operationId: op.operationId,
        patch: {
          phase: next,
          ...(next === "signed"
            ? {
                txId: "d".repeat(64),
                serializedTransactionRef: op.privateRecoveryRef,
              }
            : {}),
        },
      });
      if (next === phase) break;
    }
  process.send({ operationId: op.operationId });
  setInterval(() => {}, 1000);
}

if (process.argv[2] === "lock") {
  await withStateLock({
    stateDirectory: process.argv[3],
    action: async () => {
      process.send({ ready: true });
      await new Promise(() => {
        setInterval(() => {}, 1000);
      });
    },
  });
}

if (process.argv[2] === "reserve") {
  const stateDirectory = process.argv[3];
  try {
    await createOperation({
      stateDirectory,
      operation: {
        kind: "call",
        networkId: "devnet",
        accountId: "account",
        privateStateId: "state",
        contractAddress: "b".repeat(64),
        packageDigest: "a".repeat(64),
        expectedStateRevision: 0,
      },
    });
    process.send({ status: "accepted" }, () => process.disconnect());
  } catch (error) {
    process.send({ status: error.code }, () => process.disconnect());
  }
}
