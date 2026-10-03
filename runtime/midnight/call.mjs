// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { randomUUID } from 'node:crypto';
import { resolveEntry } from './abi.mjs';
import { decodeValue } from './values.mjs';
import { checkedContract } from './describe.mjs';
import { publicContract, checkAddress } from './read.mjs';
import { fail, RuntimeError, readSecret, validateProfile, withDeadline } from './config.mjs';
import { resolveDeployment } from './registry.mjs';
import { createPrivateStore } from './private-state.mjs';
import { createWalletContext, createSdkProviders } from './wallet.mjs';
import { prepareWitnesses } from './witnesses.mjs';
import { runTransaction, sdkTransactionSteps } from './transactions.mjs';
import { loadOperation } from './journal.mjs';
import { operationResult } from './deploy.mjs';

export function checkedCall({ loaded, entrypoint, arguments: supplied = [] }) {
  try {
    const entry = resolveEntry({ abi: loaded.abi, name: entrypoint });
    if (loaded.circuits.find((c) => c.compactName === entry.compactName)?.class !== 'provable') fail('INPUT');
    if (!Array.isArray(supplied) || supplied.length !== entry.publicArgs.length) fail('INPUT');
    return { entry, args: supplied.map((value, i) => decodeValue({ type: entry.publicArgs[i], value })) };
  } catch (error) {
    if (error instanceof RuntimeError) throw error;
    fail('INPUT');
  }
}

export async function compileContract({ loaded, witnesses, importModule = (s) => import(s) }) {
  const { CompiledContract } = await importModule('@midnight-ntwrk/compact-js');
  return CompiledContract.make(loaded.module.contractName, loaded.module.Contract).pipe(
    CompiledContract.withWitnesses(witnesses), CompiledContract.withCompiledFileAssets(loaded.root),
  );
}

/** Use the public SDK preparation API, never its submit-and-save helper. */
export async function prepareSdkCall({ loaded, witnesses, providers, contractAddress, privateStateId,
  entry, args, importModule = (s) => import(s) }) {
  const compiledContract = await compileContract({ loaded, witnesses, importModule });
  const { createUnprovenCallTx } = await importModule('@midnight-ntwrk/midnight-js-contracts');
  const data = await createUnprovenCallTx(providers, {
    compiledContract, contractAddress, privateStateId, circuitId: entry.compactName, args,
  });
  if (!data?.private || !Object.hasOwn(data.private, 'nextPrivateState')) fail('ENVIRONMENT');
  return { transaction: data.private.unprovenTx, contractAddress,
    recovery: { nextPrivateState: data.private.nextPrivateState } };
}

export async function call(options) {
  const { profile, network, stateDirectory, deadlineEpochMs, contractAddress, witnessConfigPath,
    operationId = randomUUID(), dependencies = {} } = options;
  let walletContext;
  try {
    if (!/^[A-Za-z0-9-]{1,128}$/.test(operationId)) fail('INPUT');
    checkAddress(contractAddress);
    const loaded = await checkedContract(options);
    const { entry, args } = checkedCall({ ...options, loaded });
    // No implicit private state for an unregistered address. A public --package
    // read is allowed, but writes need the saved network/account/state binding.
    const deployment = await (dependencies.resolveDeployment ?? resolveDeployment)({ stateDirectory,
      networkId: profile.networkId, contractAddress });
    if (deployment.packageDigest !== loaded.packageDigest || deployment.networkId !== profile.networkId ||
        deployment.contractAddress !== contractAddress) fail('PACKAGE');
    await publicContract({ ...options, loaded });
    validateProfile({ profile, network, requireWallet: true });
    walletContext = await (dependencies.createWalletContext ?? createWalletContext)({ profile, deadlineEpochMs,
      requiredTokenKinds: ['shielded', 'unshielded', 'dust'] });
    if (walletContext.accountId !== deployment.accountId) fail('INPUT');
    const privateStore = await (dependencies.createPrivateStore ?? createPrivateStore)({ stateDirectory,
      networkId: profile.networkId, accountId: walletContext.accountId,
      passwordProvider: () => readSecret({ path: profile.wallet.passwordFile }) });
    const scope = { contractAddress, privateStateId: deployment.privateStateId };
    const current = await privateStore.read(scope);
    if (current.state === null || current.state === undefined) fail('ENVIRONMENT');
    const preparedWitnesses = await (dependencies.prepareWitnesses ?? prepareWitnesses)({ abi: loaded.abi,
      configPath: witnessConfigPath, initialPrivateState: current.state });
    const privateStateProvider = privateStore.sdkProvider(scope);
    // Witness initialization belongs to the isolated attempt, not persisted state.
    privateStateProvider.get = async (id) => {
      if (id !== scope.privateStateId) fail('INPUT');
      return structuredClone(preparedWitnesses.initialPrivateState);
    };
    const providers = await withDeadline({ deadlineEpochMs, action: () =>
      (dependencies.createSdkProviders ?? createSdkProviders)({ profile, bundleRoot: loaded.root, zkConfigProvider: loaded.zkConfigProvider,
        walletContext, privateStateProvider, deadlineEpochMs }) });
    // The SDK fetches a fresh public state during preparation. Check it too, to
    // prevent a key rotation between the public preflight and local execution.
    const originalQuery = providers.publicDataProvider.queryZSwapAndContractState.bind(providers.publicDataProvider);
    providers.publicDataProvider.queryZSwapAndContractState = async (...args) => {
      const result = await originalQuery(...args);
      const verify = dependencies.verifyDeployedIdentity ?? (await import('./read.mjs')).verifyDeployedIdentity;
      await verify({ loaded, contractState: result?.[1] });
      return result;
    };
    const result = await runTransaction({ stateDirectory, privateStore, deadlineEpochMs,
      operation: { kind: 'call', operationId, networkId: profile.networkId, contractAddress,
        packageDigest: loaded.packageDigest, accountId: walletContext.accountId,
        privateStateId: scope.privateStateId, expectedStateRevision: current.revision },
      ...(dependencies.sdkTransactionSteps ?? sdkTransactionSteps)({ providers, walletContext }),
      prepare: () => (dependencies.prepareSdkCall ?? prepareSdkCall)({ loaded, providers,
        witnesses: preparedWitnesses.witnesses, contractAddress, privateStateId: scope.privateStateId, entry, args }),
    });
    return operationResult({ operation: result });
  } catch (error) {
    const operation = await loadOperation({ stateDirectory, operationId }).catch(() => null);
    if (operation && ['submitting', 'pending', 'unknown', 'confirmed-success'].includes(operation.phase))
      return operationResult({ operation });
    throw error instanceof RuntimeError ? error : new RuntimeError('ENVIRONMENT');
  } finally { if (walletContext) await walletContext.close().catch(() => {}); }
}
