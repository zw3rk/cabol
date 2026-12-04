// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFile, mkdir } from 'node:fs/promises';
import { join, isAbsolute } from 'node:path';
import { randomUUID } from 'node:crypto';
import { checkedContract } from './describe.mjs';
import { checkedCall, compileContract } from './call.mjs';
import { decodeValue } from './values.mjs';
import { fail, RuntimeError, readSecret, withDeadline, sdkNetworkId } from './config.mjs';
import { prepareWitnesses } from './witnesses.mjs';
import { createSdkProviders } from './wallet.mjs';
import { createPrivateStore } from './private-state.mjs';
import { atomicJson } from './journal.mjs';
import { verifyNativeTransaction } from './native-verification.mjs';

/** JSON private material uses the same lossless scalars as public arguments. */
export function decodePrivateState(value, depth = 0) {
  if (depth > 64) fail('INPUT');
  if (value === null) return null;
  if (Array.isArray(value)) return value.map((v) => decodePrivateState(v, depth + 1));
  if (!value || typeof value !== 'object') fail('INPUT');
  if (Object.hasOwn(value, 'kind')) {
    const type = value.kind === 'bytes' ? { kind: 'bytes', length: typeof value.hex === 'string' ? value.hex.length / 2 : -1 } : { kind: value.kind };
    try { return decodeValue({ type, value }); } catch { fail('INPUT'); }
  }
  const result = {};
  for (const [key, v] of Object.entries(value)) {
    if (['__proto__', 'prototype', 'constructor'].includes(key)) fail('INPUT');
    result[key] = decodePrivateState(v, depth + 1);
  }
  return result;
}

export function checkScenarios({ value, loaded }) {
  if (value?.format !== 'cabol-midnight-proof-scenarios' || value.version !== 1 ||
      !Array.isArray(value.scenarios) || !value.scenarios.length) fail('INPUT');
  return value.scenarios.map((scenario) => {
    if (!scenario || !Object.hasOwn(scenario, 'privateState') || !Array.isArray(scenario.calls) || !scenario.calls.length) fail('INPUT');
    return { privateState: decodePrivateState(scenario.privateState),
      calls: scenario.calls.map((call) => checkedCall({ loaded, ...call })) };
  });
}

/** Only a constructor with no proof obligations may seed the dry ledger.
 * Ledger-v8 Transaction.eraseProofs removes binding/proofs. Applying it to a
 * call would bypass the proof gate, so reject every action except one deploy. */
export function assertProofConstructor({ transaction, ContractDeploy }) {
  const intents = [...(transaction.intents?.values() ?? [])];
  if (transaction.guaranteedOffer || transaction.fallibleOffer?.size || transaction.rewards ||
      intents.length !== 1 || intents[0].actions.length !== 1 ||
      !(intents[0].actions[0] instanceof ContractDeploy) ||
      intents[0].guaranteedUnshieldedOffer || intents[0].fallibleUnshieldedOffer || intents[0].dustActions) fail('PACKAGE');
}

/** Real public pinned SDK APIs: isolated constructor and sequential calls.
 * The official native verifier checks call proofs before local ledger apply;
 * this path does no wallet balancing, signing or submission. */
export async function createProofSession({ loaded, witnesses, initialPrivateState, providers, profile,
  importModule = (s) => import(s) }) {
  const networkId = sdkNetworkId({ profile });
  const [sdk, ledger, runtime] = await Promise.all([
    importModule('@midnight-ntwrk/midnight-js-contracts'), importModule('@midnight-ntwrk/ledger-v8'),
    importModule('@midnight-ntwrk/compact-runtime'),
  ]);
  const compiledContract = await compileContract({ loaded, witnesses, importModule });
  const coinPublicKey = '00'.repeat(32), encryptionPublicKey = '00'.repeat(32);
  const deployment = await sdk.createUnprovenDeployTxFromVerifierKeys(providers.zkConfigProvider, coinPublicKey,
    { compiledContract, initialPrivateState }, encryptionPublicKey);
  let chain = ledger.LedgerState.blank(networkId);
  const strictness = new ledger.WellFormedStrictness();
  strictness.enforceBalancing = false;
  strictness.verifySignatures = false;
  // WASM ledger-v8 is built without proof verification. Calls are checked by
  // the official native verifier before reaching this apply path; constructor
  // setup is separately restricted to one proof-free deploy below.
  strictness.verifyContractProofs = false;
  strictness.verifyNativeProofs = true;
  strictness.enforceLimits = true;
  function verifyAndApply(transaction, now = new Date()) {
    const seconds = BigInt(Math.floor(now.getTime() / 1000));
    const verified = transaction.wellFormed(chain, strictness, now);
    const context = new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds,
      secondsSinceEpochErr: 0, parentBlockHash: '00'.repeat(32), lastBlockTime: seconds });
    const [next, result] = chain.apply(verified, context);
    if (result.type !== 'success') fail('REJECT');
    chain = next;
  }
  const constructorTx = deployment.private.unprovenTx;
  assertProofConstructor({ transaction: constructorTx, ContractDeploy: ledger.ContractDeploy });
  // Constructor-only setup has no proof obligations. Erase its absent proofs
  // to install the isolated public state; call proofs are never erased.
  verifyAndApply(constructorTx.eraseProofs());
  let privateState = deployment.private.initialPrivateState;
  const contractAddress = deployment.public.contractAddress;
  return {
    async prepare({ entry, args }) {
      const state = chain.index(contractAddress);
      if (!state) fail('ENVIRONMENT');
      return sdk.createUnprovenCallTxFromInitialStates(providers.zkConfigProvider, {
        compiledContract, contractAddress, coinPublicKey, circuitId: entry.compactName, args,
        initialContractState: runtime.ContractState.deserialize(state.serialize()),
        initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
        ledgerParameters: chain.parameters, initialPrivateState: structuredClone(privateState),
      }, encryptionPublicKey);
    },
    async accept({ prepared, transaction }) {
      const calls = [...(transaction.intents?.values() ?? [])].flatMap((intent) => intent.actions)
        .filter((action) => action instanceof ledger.ContractCall);
      if (!calls.length || calls.some((action) => !(action.proof instanceof ledger.Proof)) ||
          !Buffer.from(transaction.eraseProofs().serialize()).equals(
            Buffer.from(prepared.private.unprovenTx.eraseProofs().serialize()))) fail('REJECT');
      const now = new Date();
      const verification = await verifyNativeTransaction({ profile, transaction, state: chain,
        timestampSeconds: Math.floor(now.getTime() / 1000), deadlineEpochMs: now.getTime() + 30000 });
      verifyAndApply(transaction, now);
      privateState = structuredClone(prepared.private.nextPrivateState);
      return verification;
    },
  };
}

export async function prove(options) {
  const { profile, stateDirectory, scenariosFile, deadlineEpochMs, witnessConfigPath, dependencies = {} } = options;
  const loaded = await checkedContract(options);
  if (!isAbsolute(scenariosFile ?? '')) fail('INPUT');
  let raw;
  try { raw = JSON.parse(await readFile(scenariosFile, 'utf8')); } catch { fail('INPUT'); }
  const scenarios = checkScenarios({ value: raw, loaded });
  if (!isAbsolute(profile.wallet?.passwordFile ?? '')) fail('ENVIRONMENT');
  const evidenceRef = randomUUID();
  // Authenticate a separate encrypted evidence database before expensive proving.
  const evidenceStore = await (dependencies.createPrivateStore ?? createPrivateStore)({
    stateDirectory: join(stateDirectory, 'proof-evidence'), networkId: profile.networkId, accountId: 'proof-check',
    passwordProvider: () => readSecret({ path: profile.wallet.passwordFile }),
  });
  const evidenceScope = { contractAddress: loaded.packageDigest, privateStateId: evidenceRef, operationId: evidenceRef };
  await evidenceStore.read(evidenceScope);
  const providers = await (dependencies.createSdkProviders ?? createSdkProviders)({ profile, bundleRoot: loaded.root, zkConfigProvider: loaded.zkConfigProvider,
    walletContext: { walletProvider: {}, midnightProvider: {} }, deadlineEpochMs });
  const proofs = [], executions = [], circuits = new Set(), nativeVerifications = [];
  for (const scenario of scenarios) {
    const { witnesses, initialPrivateState } = await (dependencies.prepareWitnesses ?? prepareWitnesses)({
      abi: loaded.abi, configPath: witnessConfigPath, initialPrivateState: structuredClone(scenario.privateState) });
    const execution = { initialPrivateState: structuredClone(initialPrivateState), calls: [] };
    executions.push(execution);
    const session = await withDeadline({ deadlineEpochMs, action: () =>
      (dependencies.createProofSession ?? createProofSession)({ loaded, witnesses, initialPrivateState, providers, profile }) });
    for (const invocation of scenario.calls) {
      let prepared;
      try { prepared = await withDeadline({ deadlineEpochMs, action: () => session.prepare(invocation) }); }
      catch (error) { throw error instanceof RuntimeError ? error : new RuntimeError('REJECT'); }
      const transaction = await withDeadline({ deadlineEpochMs, action: () => providers.proofProvider.proveTx(prepared.private.unprovenTx) });
      // Proof service success alone is not acceptance. Verify before evidence.
      const verification = await withDeadline({ deadlineEpochMs,
        action: () => session.accept({ prepared, transaction }) });
      nativeVerifications.push(verification);
      proofs.push(new Uint8Array(transaction.serialize()));
      execution.calls.push({ circuitId: invocation.entry.compactName, args: structuredClone(invocation.args),
        nextPrivateState: structuredClone(prepared.private.nextPrivateState),
        input: prepared.private.input, output: prepared.private.output,
        privateTranscriptOutputs: prepared.private.privateTranscriptOutputs });
      circuits.add(invocation.entry.compactName);
    }
  }
  await evidenceStore.stageRecovery({ ...evidenceScope,
    recovery: { nextPrivateState: null, packageDigest: loaded.packageDigest, scenarios: raw, executions, proofs } });
  const attestation = { format: 'cabol-midnight-proof-attestation', version: 1, proofVerified: true,
    packageDigest: loaded.packageDigest, networkId: profile.networkId, evidenceRef,
    circuits: [...circuits], scenarioCount: scenarios.length, proofCount: proofs.length,
    nativeVerifier: { ...nativeVerifications[0], verifiedCallCount: nativeVerifications.length } };
  await mkdir(join(stateDirectory, 'evidence'), { recursive: true, mode: 0o700 });
  await atomicJson({ path: join(stateDirectory, 'evidence', `${evidenceRef}.json`), value: attestation });
  return attestation;
}
