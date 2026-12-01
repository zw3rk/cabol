// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { randomUUID } from 'node:crypto';
import { join } from 'node:path';
import { resolveEntry } from './abi.mjs';
import { decodeArgument } from './values.mjs';
import { checkedContract } from './describe.mjs';
import { publicContract, checkAddress } from './read.mjs';
import { isMapStorageRow, MAP_CAPABILITY_ID, MAP_RMW_CAPABILITY_ID,
  MAP_GUARDED_RMW_CAPABILITY_ID, MAP_TRANSFER_CAPABILITY_ID,
  MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID, MAP_GUARDED_TRANSFER_CAPABILITY_ID,
  MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID } from './map-capability.mjs';
import { fail, RuntimeError, readSecret, validateProfile, withDeadline } from './config.mjs';
import { resolveDeployment, registerDeployment, cacheBundle } from './registry.mjs';
import { createPrivateStore } from './private-state.mjs';
import { createWalletContext, createSdkProviders } from './wallet.mjs';
import { prepareWitnesses } from './witnesses.mjs';
import { runTransaction, sdkTransactionSteps } from './transactions.mjs';
import { loadOperation, keyOf, withStateLock } from './journal.mjs';
import { operationResult } from './deploy.mjs';

export function checkedCall({ loaded, entrypoint, arguments: supplied = [] }) {
  try {
    const entry = resolveEntry({ abi: loaded.abi, name: entrypoint });
    if (loaded.circuits.find((c) => c.compactName === entry.compactName)?.class !== 'provable') fail('INPUT');
    if (!Array.isArray(supplied) || supplied.length !== entry.publicArgs.length) fail('INPUT');
    return { entry, args: supplied.map((value, i) => decodeArgument({ type: entry.publicArgs[i], value })) };
  } catch (error) {
    if (error instanceof RuntimeError) throw error;
    fail('INPUT');
  }
}

/** Narrow preparation context for an enrolled empty-map lookup failure.
 * `loaded.mapCapability` is derived by the package loader from checked ABI/exec
 * bytes; a manifest claim or caller-supplied boolean cannot establish it. */
export function mapAbsencePreparationContext({ loaded, entry }) {
  const capability = loaded?.mapCapability;
  if (!capability || ![MAP_CAPABILITY_ID, MAP_RMW_CAPABILITY_ID,
      MAP_GUARDED_RMW_CAPABILITY_ID, MAP_TRANSFER_CAPABILITY_ID,
      MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID, MAP_GUARDED_TRANSFER_CAPABILITY_ID,
      MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(capability.id) ||
      ([MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
        MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(capability.id)
        ? JSON.stringify(capability.cells) !== '[0,1]' : capability.cell !== 0) ||
      capability.keyWidth !== 32 || capability.valueWidth !== 8 ||
      !Array.isArray(capability.circuits) || capability.circuits.length === 0 ||
      !Array.isArray(loaded?.abi?.entries) || !loaded.abi.entries.includes(entry)) return null;
  const selected = capability.circuits.find((row) => row?.compactName === entry.compactName);
  const admitted = capability.id === MAP_CAPABILITY_ID ? ['present-read']
    : capability.id === MAP_RMW_CAPABILITY_ID
      ? ['present-read', 'credit-present-read', 'debit-present-read']
      : capability.id === MAP_GUARDED_RMW_CAPABILITY_ID
        ? ['present-read', 'guarded-credit-present-read', 'guarded-debit-present-read']
        : capability.id === MAP_TRANSFER_CAPABILITY_ID
          ? ['present-read', 'transfer-present-read']
          : capability.id === MAP_GUARDED_TRANSFER_CAPABILITY_ID
            ? ['present-read', 'guarded-transfer-present-read']
            : [MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
              MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(capability.id)
              ? ['cell0-present-read', 'cell1-present-read', 'cross-cell-transfer-present-read',
                'guarded-cross-cell-transfer-present-read']
              : [];
  if (!admitted.includes(selected?.queryShape)) return null;
  const mapRows = Array.isArray(loaded.abi.storage) ? loaded.abi.storage.filter(isMapStorageRow) : [];
  if (mapRows.length !== ([MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
    MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(capability.id) ? 2 : 1) ||
      mapRows.some((row) => row.storage !== 'ledger' ||
        row.compactType !== 'Map<Bytes<32>, Uint<64>>' ||
        row.mapBoundary?.key?.exactByteLength !== 32 ||
        row.mapBoundary?.value?.compactType !== 'Uint<64>')) return null;
  return Object.freeze({ kind: capability.id === MAP_CAPABILITY_ID
    ? 'c1-map-absence-read' : capability.id === MAP_RMW_CAPABILITY_ID
      ? 'c2-map-absence-read' : capability.id === MAP_GUARDED_RMW_CAPABILITY_ID
        ? 'c3-map-absence-read' : capability.id === MAP_TRANSFER_CAPABILITY_ID
          ? 'c4-map-absence-read' : capability.id === MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID
            ? 'c5-map-absence-read' : capability.id === MAP_GUARDED_TRANSFER_CAPABILITY_ID
              ? 'c7-map-absence-read' : 'c8-map-absence-read', capabilityId: capability.id,
    ...([MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
      MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(capability.id)
      ? ['cross-cell-transfer-present-read', 'guarded-cross-cell-transfer-present-read']
        .includes(selected.queryShape)
        ? { cells: [0, 1] }
        : { cell: selected.queryShape === 'cell0-present-read' ? 0 : 1 }
      : { cell: capability.cell }),
    keyWidth: capability.keyWidth, valueWidth: capability.valueWidth,
    compactName: entry.compactName, queryShape: selected.queryShape });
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

function checkBinding({ deployment, loaded, networkId, contractAddress, accountId }) {
  if (deployment.packageDigest !== loaded.packageDigest || deployment.networkId !== networkId ||
      deployment.contractAddress !== contractAddress) fail('PACKAGE');
  if (accountId !== undefined && deployment.accountId !== accountId) fail('INPUT');
}

/** Attach only an already identity-checked public contract. Serialize first use
 * independently of the store lock, then recheck so racing callers select the
 * same binding. Registration never overwrites another package/account binding. */
async function attach({ options, loaded, accountId }) {
  const { profile, stateDirectory, contractAddress, deadlineEpochMs, dependencies = {} } = options;
  const identity = { stateDirectory, networkId: profile.networkId, contractAddress };
  return withStateLock({ stateDirectory: join(stateDirectory, 'attachments', keyOf(profile.networkId, contractAddress)),
    deadlineEpochMs, action: async () => {
      const existing = await (dependencies.resolveDeployment ?? resolveDeployment)({ ...identity, allowMissing: true });
      if (existing) {
        checkBinding({ deployment: existing, loaded, ...identity, accountId });
        return existing;
      }
      const bundleRoot = await (dependencies.cacheBundle ?? cacheBundle)({ stateDirectory, validatedBundle: options.validatedBundle });
      return (dependencies.registerDeployment ?? registerDeployment)({ stateDirectory, deployment: {
        networkId: profile.networkId, contractAddress, packageDigest: loaded.packageDigest, bundleRoot,
        accountId, privateStateId: `attached-${randomUUID()}`, operationId: `bootstrap-${randomUUID()}`,
        bindingKind: 'attached', receipt: { status: 'unknown' },
      } });
    } });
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
    let deployment = await (dependencies.resolveDeployment ?? resolveDeployment)({ stateDirectory,
      networkId: profile.networkId, contractAddress, allowMissing: true });
    if (deployment) checkBinding({ deployment, loaded, networkId: profile.networkId, contractAddress });
    await publicContract({ ...options, loaded });
    // Explicit witness configuration is the only bootstrap authority. Contracts
    // with no witnesses start from {}; no secret or callback is invented.
    if (!deployment && loaded.abi.witnessCallbacks.length && !witnessConfigPath) fail('WITNESS');
    validateProfile({ profile, network, requireWallet: true });
    walletContext = await (dependencies.createWalletContext ?? createWalletContext)({ profile, deadlineEpochMs,
      requiredTokenKinds: ['shielded', 'unshielded', 'dust'] });
    deployment ??= await attach({ options, loaded, accountId: walletContext.accountId });
    checkBinding({ deployment, loaded, networkId: profile.networkId, contractAddress, accountId: walletContext.accountId });
    const privateStore = await (dependencies.createPrivateStore ?? createPrivateStore)({ stateDirectory,
      networkId: profile.networkId, accountId: walletContext.accountId,
      passwordProvider: () => readSecret({ path: profile.wallet.passwordFile }) });
    const scope = { contractAddress, privateStateId: deployment.privateStateId };
    const current = await privateStore.read(scope);
    let initialPrivateState = current.state;
    if (initialPrivateState === null || initialPrivateState === undefined) {
      if (deployment.bindingKind !== 'attached') fail('ENVIRONMENT');
      const recovery = await privateStore.ensureRecovery({ ...scope, operationId: deployment.operationId,
        initialize: async () => {
          const prepared = await (dependencies.prepareWitnesses ?? prepareWitnesses)({ abi: loaded.abi,
            configPath: witnessConfigPath, initialPrivateState: {} });
          return { nextPrivateState: prepared.initialPrivateState };
        } });
      if (!recovery || !Object.hasOwn(recovery, 'nextPrivateState')) fail('ENVIRONMENT');
      initialPrivateState = recovery.nextPrivateState;
    }
    const preparedWitnesses = await (dependencies.prepareWitnesses ?? prepareWitnesses)({ abi: loaded.abi,
      configPath: witnessConfigPath, initialPrivateState });
    const privateStateProvider = privateStore.sdkProvider(scope);
    // Prepared callbacks see an isolated snapshot. Attached bootstrap recovery
    // is durable, but application state stays null/0 until chain success.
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
    const preparationErrorContext = mapAbsencePreparationContext({ loaded, entry });
    const result = await runTransaction({ stateDirectory, privateStore, deadlineEpochMs,
      preparationErrorContext,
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
