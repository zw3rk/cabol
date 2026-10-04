// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { randomUUID } from 'node:crypto';
import { isDeepStrictEqual } from 'node:util';
import { fail, RuntimeError, readSecret, validateProfile, withDeadline, runtimePins } from './config.mjs';
import { cacheBundle, registerDeployment } from './registry.mjs';
import { loadOperation, publicReceipt, publicLocalOutcome } from './journal.mjs';
import { createPrivateStore } from './private-state.mjs';
import { createWalletContext, createSdkProviders } from './wallet.mjs';
import { prepareWitnesses } from './witnesses.mjs';
import { runTransaction, sdkTransactionSteps } from './transactions.mjs';

/** These checks select supported deployment behavior; package acceptance remains
 * the OCaml checker's responsibility. The loader and cache recheck bound bytes. */
function checkCompatibility({ validatedBundle, profile, network }) {
  validateProfile({ profile, network, requireWallet: true });
  const pinned = validatedBundle?.manifest?.profile;
  if (!pinned || pinned.networkId !== profile.networkId || pinned.irMinor !== profile.irMinor)
    fail('PACKAGE');
  for (const key of Object.keys(runtimePins))
    if (pinned.runtime?.[key] !== profile.runtime[key]) fail('PACKAGE');
  for (const key of ['kind', 'format', 'major', 'minor', 'revision'])
    if (pinned.serializer?.[key] !== profile.serializer?.[key]) fail('PACKAGE');
  if (pinned.zkir?.version !== profile.zkir.version) fail('PACKAGE');
  if (profile.zkir.sha256 && pinned.zkir.sha256 !== profile.zkir.sha256) fail('PACKAGE');
  const circuits = validatedBundle.circuits;
  if (!Array.isArray(circuits) || !circuits.some((c) => c.class === 'provable') ||
      circuits.some((c) => !['provable', 'pure', 'witness-runtime'].includes(c.class))) fail('PACKAGE');
}

/** Public pinned SDK preparation only. Unlike deployContract, this does not
 * submit or perform the SDK's too-late post-finalization private-state saves. */
export async function prepareSdkDeployment({
  loaded, witnesses, initialPrivateState, providers,
  importModule = (specifier) => import(specifier),
}) {
  const [{ CompiledContract }, { createUnprovenDeployTx }] = await Promise.all([
    importModule('@midnight-ntwrk/compact-js'),
    importModule('@midnight-ntwrk/midnight-js-contracts'),
  ]);
  const compiledContract = CompiledContract.make(loaded.module.contractName, loaded.module.Contract).pipe(
    CompiledContract.withWitnesses(witnesses),
    CompiledContract.withCompiledFileAssets(loaded.root),
  );
  const data = await createUnprovenDeployTx(providers, { compiledContract, initialPrivateState });
  if (!data?.private?.signingKey || !Object.hasOwn(data.private, 'initialPrivateState')) fail('ENVIRONMENT');
  return {
    transaction: data.private.unprovenTx,
    contractAddress: data.public.contractAddress,
    recovery: { nextPrivateState: data.private.initialPrivateState, maintenanceKey: data.private.signingKey },
  };
}

/** Shared by deploy and observe-only resume. Authority is never overwritten if
 * it disagrees; retries reuse the exact encrypted constructor output. */
export function deploymentSuccess({ stateDirectory, privateStore, dependencies = {} }) {
  return async ({ operation, recovery }) => {
    if (operation.kind !== 'deploy') return;
    if (!recovery?.maintenanceKey || recovery.validatedBundle?.packageDigest !== operation.packageDigest)
      fail('ENVIRONMENT');
    const contractAddress = operation.contractAddress;
    const current = await privateStore.getSigningKey({ contractAddress });
    if (current !== null && current !== undefined) {
      if (!isDeepStrictEqual(current, recovery.maintenanceKey)) fail('ENVIRONMENT');
    } else {
      await privateStore.setSigningKey({ contractAddress, signingKey: recovery.maintenanceKey });
    }
    const bundleRoot = await (dependencies.cacheBundle ?? cacheBundle)({ stateDirectory, validatedBundle: recovery.validatedBundle });
    await (dependencies.registerDeployment ?? registerDeployment)({
      stateDirectory,
      deployment: {
        networkId: operation.networkId, contractAddress, packageDigest: operation.packageDigest,
        bundleRoot, operationId: operation.operationId, privateStateId: operation.privateStateId,
        accountId: operation.accountId, receipt: operation.receipt,
      },
    });
  };
}

/** A safe result for CLI formatting. txId is the SDK submission identifier;
 * receipt.txHash is the separately observed indexer hash, never derived from it.
 * Only a fully reconciled success may be printed as ADDRESS + newline. */
export function operationResult({ operation }) {
  const receipt = publicReceipt(operation.receipt);
  const identities = publicReceipt({ contractAddress: operation.contractAddress, txId: operation.txId });
  const complete = operation.phase === 'reconciled';
  const status = complete ? receipt.status :
    receipt.status === 'partial' ? 'partial' :
      operation.phase === 'pending' ? 'pending' : 'unknown';
  const localOutcome = operation.localOutcome === undefined ? undefined : publicLocalOutcome(operation.localOutcome);
  const localExit = localOutcome?.kind === 'error'
    ? new RuntimeError(localOutcome.code.slice('MIDNIGHT-PRODUCT-'.length)).exitCode : 4;
  // Legacy local failures used a failure receipt too. Without matching observed
  // identity their provenance cannot be recovered; never invent chain failure.
  const observedFailure = operation.txId !== undefined && receipt.txId === operation.txId;
  return {
    operationId: operation.operationId, phase: operation.phase, status: localOutcome ? 'failure' : status,
    exitCode: complete && localOutcome ? localExit : complete && status === 'success' ? 0 :
      complete && status === 'failure' ? (observedFailure ? 6 : 4) : 7,
    ...(localOutcome ? { localOutcome } : {}),
    ...identities,
    ...(operation.receipt ? { receipt } : {}),
  };
}

/** Generic checked-bundle deployment. All test seams are named dependencies;
 * the installed default path uses the pinned SDK and encrypted Level provider. */
export async function deploy({
  validatedBundle, profile, network, stateDirectory, deadlineEpochMs,
  witnessConfigPath, operationId = randomUUID(), dependencies = {},
}) {
  let walletContext;
  try {
    if (!/^[A-Za-z0-9-]{1,128}$/.test(operationId)) fail('INPUT');
    checkCompatibility({ validatedBundle, profile, network });
    // Keep a bound immutable public copy before creating any private state. This
    // also allows recovery after the user removes the original build directory.
    const root = await (dependencies.cacheBundle ?? cacheBundle)({ stateDirectory, validatedBundle });
    const cachedBundle = { ...validatedBundle, root };
    const load = dependencies.loadCheckedContract ?? (await import('./loader.mjs')).loadCheckedContract;
    const loaded = await load({ validatedBundle: cachedBundle });
    const { witnesses, initialPrivateState } = await (dependencies.prepareWitnesses ?? prepareWitnesses)({
      abi: loaded.abi, configPath: witnessConfigPath,
    });
    walletContext = await (dependencies.createWalletContext ?? createWalletContext)({
      profile, deadlineEpochMs, requiredTokenKinds: ['shielded', 'unshielded', 'dust'],
    });
    const privateStore = await (dependencies.createPrivateStore ?? createPrivateStore)({
      stateDirectory, networkId: profile.networkId, accountId: walletContext.accountId,
      passwordProvider: () => readSecret({ path: profile.wallet.passwordFile }),
    });
    const providers = await withDeadline({ deadlineEpochMs, action: () =>
      (dependencies.createSdkProviders ?? createSdkProviders)({
        profile, bundleRoot: loaded.root, walletContext, deadlineEpochMs,
        zkConfigProvider: loaded.zkConfigProvider,
      }),
    });
    const operation = {
      kind: 'deploy', operationId, networkId: profile.networkId,
      packageDigest: validatedBundle.packageDigest, accountId: walletContext.accountId,
      privateStateId: `private-${operationId}`, expectedStateRevision: 0,
    };
    const result = await runTransaction({
      stateDirectory, operation, privateStore, deadlineEpochMs,
      ...(dependencies.sdkTransactionSteps ?? sdkTransactionSteps)({ providers, walletContext }),
      prepare: async () => {
        const prepared = await (dependencies.prepareSdkDeployment ?? prepareSdkDeployment)({
          loaded, witnesses, initialPrivateState, providers,
        });
        return { ...prepared, recovery: { ...prepared.recovery, validatedBundle: cachedBundle } };
      },
      onSuccess: deploymentSuccess({ stateDirectory, privateStore, dependencies }),
    });
    return operationResult({ operation: result });
  } catch (error) {
    // A failed local finalization after chain confirmation is still recoverable;
    // retain and return the durable ID instead of hiding it in a generic error.
    const operation = await loadOperation({ stateDirectory, operationId }).catch(() => null);
    if (operation && ['submitting', 'pending', 'unknown', 'confirmed-success'].includes(operation.phase))
      return operationResult({ operation });
    throw error instanceof RuntimeError ? error : new RuntimeError('ENVIRONMENT');
  } finally {
    if (walletContext) await walletContext.close().catch(() => {});
  }
}
