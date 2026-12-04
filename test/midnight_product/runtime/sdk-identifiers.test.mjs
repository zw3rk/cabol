import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm } from "node:fs/promises";
import { join } from "node:path";
import { tmpdir } from "node:os";
import { pathToFileURL } from "node:url";
import {
  runTransaction,
  sdkTransactionSteps,
} from "../../../runtime/midnight/transactions.mjs";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
import { createOperation } from "../../../runtime/midnight/journal.mjs";
const sdkRoot = process.env.CABOL_TEST_SDK_ROOT;
for (const count of [1, 2])
  test(
    `D-01 actual facade ${count}-identifier acknowledgement reaches normal reconciliation`,
    { skip: !sdkRoot },
    async (t) => {
      await scenario(t, count, false);
    },
  );
test(
  "D-01 unrelated acknowledgement preserves reservations and never commits state",
  { skip: !sdkRoot },
  async (t) => {
    await scenario(t, 2, true);
  },
);
async function scenario(t, count, unrelated) {
  const { WalletFacade } = await import(
    pathToFileURL(
      join(sdkRoot, "@midnight-ntwrk/wallet-sdk-facade/dist/index.js"),
    )
  );
  const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-identifiers-"));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const db = new Map();
  const providerFactory = () => {
    let address;
    return {
      setContractAddress: (a) => {
        address = a;
      },
      get: async (id) => structuredClone(db.get(`${address}:${id}`) ?? null),
      set: async (id, value) =>
        db.set(`${address}:${id}`, structuredClone(value)),
    };
  };
  const operation = {
    kind: "call",
    networkId: "devnet",
    accountId: "account",
    privateStateId: "state",
    contractAddress: "c".repeat(64),
    packageDigest: "d".repeat(64),
    expectedStateRevision: 0,
  };
  const privateStore = await createPrivateStore({
    ...operation,
    stateDirectory,
    passwordProvider: () => "test-only",
    providerFactory,
  });
  const ids = ["a".repeat(64), "b".repeat(64)].slice(0, count);
  let sends = 0,
    watches = 0;
  const transaction = {
    identifiers: () => ids,
    serialize: () => new Uint8Array([1]),
  };
  const receiver = {
    pendingTransactionsService: { addPendingTransaction: async () => {} },
    revert: async () => {},
    submissionService: {
      submitTransaction: async () => {
        sends++;
      },
    },
  };
  const walletContext = {
    balance: async () => ({}),
    sign: async () => transaction,
    submit: async ({ transaction: tx }) => {
      const acknowledged = await WalletFacade.prototype.submitTransaction.call(
        receiver,
        tx,
      );
      return unrelated ? "e".repeat(64) : acknowledged;
    },
  };
  const providers = {
    proofProvider: { proveTx: async (tx) => tx },
    publicDataProvider: {
      watchForTxData: async (txId) => {
        watches++;
        assert.equal(txId, ids.at(-1));
        return { status: "SucceedEntirely", txId };
      },
    },
  };
  const result = await runTransaction({
    stateDirectory,
    operation,
    privateStore,
    deadlineEpochMs: Date.now() + 10000,
    prepare: async () => ({
      transaction,
      recovery: { nextPrivateState: { counter: 1 } },
    }),
    ...sdkTransactionSteps({ providers, walletContext }),
  });
  assert.equal(sends, 1);
  if (unrelated) {
    assert.equal(result.phase, "unknown");
    assert.equal(watches, 0);
    assert.equal((await privateStore.read(operation)).revision, 0);
    await assert.rejects(
      createOperation({ stateDirectory, operation }),
      /reserved/,
    );
  } else {
    assert.equal(result.phase, "reconciled");
    assert.equal(result.txId, ids.at(-1));
    assert.equal(watches, 1);
    assert.equal((await privateStore.read(operation)).revision, 1);
  }
}
