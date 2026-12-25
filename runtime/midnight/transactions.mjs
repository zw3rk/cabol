// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { join } from "node:path";
import { randomUUID } from "node:crypto";
import { fail, RuntimeError, withDeadline, localTransactionError } from "./config.mjs";
import {
  createOperation,
  loadOperation,
  updateOperation,
  releaseOperation,
  publicReceipt,
  withStateLock,
} from "./journal.mjs";

function scope(op) {
  return {
    contractAddress: op.contractAddress ?? `deployment-${op.operationId}`,
    privateStateId: op.privateStateId,
    operationId: op.operationId,
  };
}
function checkStore(store, op) {
  if (store.networkId !== op.networkId || store.accountId !== op.accountId)
    fail("INPUT");
}
/** Each callback is awaited against the same absolute deadline. prepare must run
 * local executor rejection before prove. sign returns {transaction,txId,
 * serializedTransaction:Uint8Array}; official SDK serialization only. */
export async function runTransaction(options) {
  const operation = {
    ...options.operation,
    operationId: options.operation.operationId ?? randomUUID(),
  };
  if (!/^[a-zA-Z0-9-]{1,128}$/.test(operation.operationId)) fail("INPUT");
  return withStateLock({
    stateDirectory: join(
      options.stateDirectory,
      "operations",
      "active",
      operation.operationId,
    ),
    deadlineEpochMs: options.deadlineEpochMs,
    action: () => runLocked({ ...options, operation }),
  });
}
async function runLocked({
  stateDirectory,
  operation,
  privateStore,
  prepare,
  preparationErrorContext,
  prove,
  balance,
  sign,
  submit,
  watch,
  deadlineEpochMs,
  onSuccess,
}) {
  checkStore(privateStore, operation);
  let op = await createOperation({ stateDirectory, operation });
  const update = async (patch) =>
    (op = await updateOperation({
      stateDirectory,
      operationId: op.operationId,
      patch,
    }));
  const step = (action) => withDeadline({ deadlineEpochMs, action });
  let sending = false,
    preparing = true,
    sdkPreparing = false;
  try {
    if (
      (await privateStore.read(scope(op))).revision !== op.expectedStateRevision
    )
      fail("REVISION");
    const prepared = await step((signal) => {
      sdkPreparing = true;
      return prepare({ operation: op, signal });
    });
    sdkPreparing = false;
    if (
      !prepared?.recovery ||
      !Object.hasOwn(prepared.recovery, "nextPrivateState")
    )
      fail("INPUT");
    // The address is fixed by prepare, before recovery scope is selected.
    if (prepared.contractAddress)
      await update({ contractAddress: prepared.contractAddress });
    if (
      (await privateStore.read(scope(op))).revision !== op.expectedStateRevision
    )
      fail("REVISION");
    await privateStore.stageRecovery({
      ...scope(op),
      recovery: prepared.recovery,
    });
    preparing = false;
    const proven = await step((signal) =>
      prove(prepared.transaction, { signal }),
    );
    const balanced = await step((signal) => balance(proven, { signal }));
    const signed = await step((signal) => sign(balanced, { signal }));
    if (
      !(signed.serializedTransaction instanceof Uint8Array) ||
      signed.serializedTransaction.length === 0 ||
      typeof signed.txId !== "string"
    )
      fail("INPUT");
    await privateStore.stageRecovery({
      ...scope(op),
      recovery: {
        ...prepared.recovery,
        serializedTransaction: signed.serializedTransaction,
      },
    });
    await update({
      phase: "signed",
      txId: signed.txId,
      serializedTransactionRef: op.privateRecoveryRef,
    });
    await update({ phase: "submitting" });
    sending = true;
    const acknowledged = await step((signal) =>
      submit(signed.transaction, { signal }),
    );
    // A different acknowledgement cannot replace the pre-send transaction ID.
    if (acknowledged !== op.txId) fail("PENDING");
    await update({ phase: "pending" });
    return await reconcileLocked({
      stateDirectory,
      operationId: op.operationId,
      privateStore,
      watch,
      deadlineEpochMs,
      onSuccess,
    });
  } catch (error) {
    // Once send may have started, every error preserves the durable barrier.
    if (sending) {
      const current = await loadOperation({
        stateDirectory,
        operationId: op.operationId,
      });
      if (["submitting", "pending", "unknown"].includes(current.phase))
        return update({ phase: "unknown" });
      throw error instanceof RuntimeError
        ? error
        : new RuntimeError("ENVIRONMENT");
    }
    const localError = await localTransactionError(error, { preparing,
      preparationErrorContext: sdkPreparing ? preparationErrorContext : null });
    await update({
      phase: "reconciled",
      localOutcome: { kind: "error", code: localError.code },
    });
    await releaseOperation({ stateDirectory, operationId: op.operationId });
    throw localError;
  }
}
/** Observe/reconcile only. This API deliberately has no submission callback. */
export async function reconcileOperation(options) {
  if (!/^[a-zA-Z0-9-]{1,128}$/.test(options.operationId)) fail("INPUT");
  return withStateLock({
    stateDirectory: join(
      options.stateDirectory,
      "operations",
      "active",
      options.operationId,
    ),
    deadlineEpochMs: options.deadlineEpochMs,
    action: () => reconcileLocked(options),
  });
}
async function reconcileLocked({
  stateDirectory,
  operationId,
  privateStore,
  watch,
  deadlineEpochMs,
  onSuccess,
}) {
  let op = await loadOperation({ stateDirectory, operationId });
  checkStore(privateStore, op);
  if (op.phase === "reconciled") {
    await releaseOperation({ stateDirectory, operationId });
    return op;
  }
  const update = async (patch) =>
    (op = await updateOperation({ stateDirectory, operationId, patch }));
  if (["prepared", "signed"].includes(op.phase)) {
    // No submit boundary was crossed. Cancel the unsent attempt on explicit resume.
    await update({ phase: "reconciled", localOutcome: { kind: "cancelled" } });
    await releaseOperation({ stateDirectory, operationId });
    return op;
  }
  if (!["confirmed-success", "confirmed-failure"].includes(op.phase)) {
    let result;
    try {
      result = await withDeadline({
        deadlineEpochMs,
        action: (signal) => watch({ txId: op.txId, operation: op, signal }),
      });
    } catch {
      return update({ phase: "unknown" });
    }
    // Receipt identity is strict on BOTH terminal branches: the observed
    // receipt must name this operation's transaction, either directly
    // (txId) or through a multi-identifier acknowledgement whose
    // identifiers[] contains it. A missing or mismatched identity never
    // commits local state — the operation stays "unknown" for a later
    // reconcile instead of overwriting the receipt with op.txId.
    const identifiers = Array.isArray(result?.identifiers)
      ? result.identifiers
      : [];
    const identityMatched =
      result?.txId === op.txId || identifiers.includes(op.txId);
    const identityPresented =
      result?.txId !== undefined || identifiers.length > 0;
    if (identityPresented && !identityMatched)
      return update({ phase: "unknown" });
    if (
      (result?.status === "success" || result?.status === "failure") &&
      !identityMatched
    )
      return update({ phase: "unknown" });
    if (result?.status === "success")
      await update({
        phase: "confirmed-success",
        receipt: publicReceipt({ ...result, txId: op.txId }),
      });
    else if (result?.status === "failure")
      await update({
        phase: "confirmed-failure",
        receipt: publicReceipt({ ...result, txId: op.txId }),
      });
    else
      return update({
        phase: result?.status === "pending" ? "pending" : "unknown",
        receipt: publicReceipt({
          status:
            result?.status === "partial"
              ? "partial"
              : result?.status === "pending"
                ? "pending"
                : "unknown",
        }),
      });
  }
  if (op.phase === "confirmed-success") {
    const committedRevision = await privateStore.commitOperation({
      ...scope(op),
      expectedStateRevision: op.expectedStateRevision,
    });
    await update({ committedRevision });
    // Consumers register deployment/signing authority here, idempotently. Failure
    // preserves the reservation and confirmed-success journal for the next resume.
    if (onSuccess)
      await onSuccess({
        operation: op,
        recovery: await privateStore.getRecovery(scope(op)),
      });
  }
  await update({ phase: "reconciled" });
  await releaseOperation({ stateDirectory, operationId });
  return op;
}
/** Adapts the pinned SDK's finalized outcome. Segment failure is not rollback. */
export function classifyFinalized({ data }) {
  const status =
    data.status === "SucceedEntirely"
      ? "success"
      : data.status === "FailEntirely"
        ? "failure"
        : data.status === "FailFallible"
          ? "partial"
          : "unknown";
  const receipt = publicReceipt({
    status,
    txId: data.txId,
    txHash: data.txHash,
    blockHash: data.blockHash,
    blockHeight: data.blockHeight,
  });
  // Multi-identifier acknowledgements: carry identifiers[] through for the
  // strict receipt-identity match in reconcile (publicReceipt does not
  // persist it into the stored receipt).
  if (
    Array.isArray(data.identifiers) &&
    data.identifiers.length > 0 &&
    data.identifiers.every((id) => typeof id === "string")
  )
    receipt.identifiers = [...data.identifiers];
  return receipt;
}
export function sdkTransactionSteps({ providers, walletContext }) {
  return {
    prove: (tx) => providers.proofProvider.proveTx(tx),
    balance: (tx) => walletContext.balance({ transaction: tx }),
    sign: async (recipe) => {
      const transaction = await walletContext.sign({ recipe });
      const ids = transaction.identifiers();
      if (!Array.isArray(ids) || !ids.length) fail("ENVIRONMENT");
      return {
        transaction,
        // Facade 3.0.0 acknowledges the last identifier after balancing merges.
        txId: ids.at(-1),
        serializedTransaction: transaction.serialize(),
      };
    },
    submit: (tx) => walletContext.submit({ transaction: tx }),
    watch: async ({ txId }) =>
      classifyFinalized({
        data: await providers.publicDataProvider.watchForTxData(txId),
      }),
  };
}
