// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { fail, RuntimeError, validateProfile, readSecret } from './config.mjs';
import { loadOperation, releaseOperation } from './journal.mjs';
import { createPrivateStore } from './private-state.mjs';
import { createPublicDataProvider } from './wallet.mjs';
import { reconcileOperation, classifyFinalized } from './transactions.mjs';
import { deploymentSuccess, operationResult } from './deploy.mjs';

async function checkedOperation({ stateDirectory, operationId, profile, network }) {
  if (typeof operationId !== 'string' || !/^[A-Za-z0-9-]{1,128}$/.test(operationId)) fail('INPUT');
  validateProfile({ profile, network });
  const operation = await loadOperation({ stateDirectory, operationId });
  if (operation.networkId !== profile.networkId) fail('INPUT');
  return operation;
}

/** Inspect the durable last-known outcome without opening a wallet, private
 * store, prover, or indexer. Use resume to refresh an unresolved observation. */
export async function transactionStatus(options) {
  try {
    return operationResult({ operation: await checkedOperation(options) });
  } catch (error) {
    throw error instanceof RuntimeError ? error : new RuntimeError('ENVIRONMENT');
  }
}

/** Observe/reconcile exactly the recorded transaction. No submission, signing,
 * initializer or witness API is reachable here. Unknown/expired/indexer-missing
 * transactions retain reservations until a definitive chain outcome is known. */
export async function transactionResume(options) {
  const { stateDirectory, operationId, profile, deadlineEpochMs, dependencies = {} } = options;
  const operation = await checkedOperation(options);
  if (operation.phase === 'reconciled') {
    // A crash can occur after marking reconciled but before releasing the
    // reservations. Complete that public, idempotent cleanup without secrets.
    await releaseOperation({ stateDirectory, operationId });
    return operationResult({ operation });
  }
  try {
    const privateStore = await (dependencies.createPrivateStore ?? createPrivateStore)({
      stateDirectory, networkId: operation.networkId, accountId: operation.accountId,
      passwordProvider: () => readSecret({ path: profile.wallet?.passwordFile }),
    });
    // Lazy public provider: confirmed journals can finish entirely offline.
    let provider;
    const result = await reconcileOperation({
      stateDirectory, operationId, privateStore, deadlineEpochMs,
      watch: async ({ txId }) => {
        provider ??= await (dependencies.createPublicDataProvider ?? createPublicDataProvider)({ profile });
        return classifyFinalized({ data: await provider.watchForTxData(txId) });
      },
      onSuccess: deploymentSuccess({ stateDirectory, privateStore, dependencies }),
    });
    return operationResult({ operation: result });
  } catch (error) {
    const current = await loadOperation({ stateDirectory, operationId });
    if (['submitting', 'pending', 'unknown', 'confirmed-success'].includes(current.phase))
      return operationResult({ operation: current });
    throw error instanceof RuntimeError ? error : new RuntimeError('ENVIRONMENT');
  }
}
