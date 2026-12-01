#!/usr/bin/env node
// Headless SDK scenario for bytes32/Uint64 map read-modify-write contracts.
// Entry names and values come only from the supplied cases mapping; the
// production loader derives actual compact identities and operation shapes.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { isDeepStrictEqual } from 'node:util';
import { spawnSync } from 'node:child_process';

const [bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg, mode] = process.argv.slice(2);
if (![bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg].every(Boolean)) {
  process.stderr.write('usage: midnight_composition_runtime.mjs BUNDLE RUNTIME PRIVATE-DIR MAPPING CHECKED PROFILE NATIVE-VERIFIER\n');
  process.exit(2);
}
const bundle = fs.realpathSync(bundleArg), runtimeRoot = path.resolve(runtimeArg);
const privateDir = path.resolve(privateArg);
const mapping = JSON.parse(fs.readFileSync(path.resolve(mappingArg), 'utf8'));
const validatedBundle = JSON.parse(fs.readFileSync(path.resolve(checkedArg), 'utf8'));
const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
const { loadCheckedContract } = await runtime('loader.mjs');
const { sdkNetworkId, RuntimeError, localTransactionError, loadProfile,
  endpointUrl, credentialHeaders } = await runtime('config.mjs');
const expectedShapes = { initialize: 'insert-present-read', credit: 'credit-present-read',
  debit: 'debit-present-read', read: 'present-read' };

const fail = (kind) => { const error = new Error(kind); error.kind = kind; throw error; };
const safeWrite = (name, data) => {
  const target = path.join(privateDir, name);
  const fd = fs.openSync(target, 'wx', 0o600);
  try { fs.writeFileSync(fd, data); fs.fsyncSync(fd); } finally { fs.closeSync(fd); }
};
function resolveAbiRowStrict(rows, name, what) {
  const matches = rows.filter((row) => row.sourceName === name);
  if (matches.length !== 1) fail(`mapping-does-not-identify-${what}`);
  return matches[0];
}
function queryShapeOf(capability, entry) {
  const row = capability.circuits.find((item) => item?.compactName === entry.compactName);
  return row?.queryShape;
}
function argsFor(kind, key, amount) {
  const args = [{ kind: 'bytes', hex: key }];
  if (kind !== 'read') args.push({ kind: 'uint', decimal: amount });
  return args;
}

let stage = 'load';
try {
  if ((fs.statSync(privateDir).mode & 0o777) !== 0o700) fail('private-mode');
  if (validatedBundle?.format !== 'cabol-midnight-validated-bundle' ||
      path.resolve(validatedBundle.root) !== bundle) fail('missing-validated-package');
  const entries = mapping?.entries;
  if (!entries || !['initialize', 'credit', 'debit', 'read'].every((k) => typeof entries[k] === 'string' && entries[k]))
    fail('mapping-entries-missing');
  if (!mapping?.keys || !['primary', 'absent', 'zero', 'maximum'].every((k) =>
      typeof mapping.keys[k] === 'string' && /^[0-9a-f]{64}$/.test(mapping.keys[k])))
    fail('mapping-keys-invalid');
  if (new Set(Object.values(mapping.keys)).size !== 4) fail('mapping-keys-not-distinct');
  if (!mapping?.values || mapping.values.initial !== '171205' || mapping.values.credit !== '7' ||
      mapping.values.debit !== '5' || mapping.values.final !== '171207') fail('mapping-cycle-values-invalid');
  if (mode === '--runtime-flag-off') {
    if (process.env.CABOL_MIDNIGHT_MAP_READS === '1') fail('runtime-flag-control-enabled');
    try { await loadCheckedContract({ validatedBundle }); }
    catch (error) {
      if (error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-INPUT') {
        process.stdout.write(JSON.stringify({ format: 'cabol-midnight-composition-runtime-gate',
          refused: true, errorCode: error.code, sdkProviderInitialized: false, sdkImportStarted: false }) + '\n');
        process.exit(0);
      }
      fail('runtime-flag-control-wrong-refusal');
    }
    fail('runtime-flag-control-not-refused');
  }
  if (mode !== undefined) fail('unknown-mode');
  const profile = await loadProfile({ stateDirectory: privateDir,
    profilePath: path.resolve(profileArg), requireWallet: false });
  const loaded = await loadCheckedContract({ validatedBundle });
  const importerPath = path.join(privateDir, 'sdk-importer.mjs');
  if (!fs.existsSync(path.join(privateDir, 'node_modules')))
    fs.symlinkSync(path.join(runtimeRoot, 'node_modules'), path.join(privateDir, 'node_modules'), 'dir');
  fs.writeFileSync(importerPath, 'export const sdkImport = (specifier) => import(specifier);\n',
    { flag: 'wx', mode: 0o600 });
  const { sdkImport } = await import(pathToFileURL(importerPath).href);
  const { checkedCall, compileContract, mapAbsencePreparationContext } = await runtime('call.mjs');
  const { prepareWitnesses } = await runtime('witnesses.mjs');
  const { createSdkProviders } = await runtime('wallet.mjs');
  const { read } = await runtime('read.mjs');
  const { assertProofConstructor } = await runtime('prove.mjs');

  const capability = loaded.mapCapability;
  if (!capability || capability.id !== 'c2-map-rmw-bytes32-uint64-v1' || capability.cell !== 0 ||
      capability.keyWidth !== 32 || capability.valueWidth !== 8 || !Array.isArray(capability.circuits))
    fail('c2-capability-header-mismatch');
  const expectedShapeSet = new Set(Object.values(expectedShapes));
  if (capability.circuits.length !== 4) fail('c2-capability-circuit-count-mismatch');
  const actualShapes = new Set();
  for (const row of capability.circuits) {
    if (typeof row?.compactName !== 'string' || !row.compactName || !expectedShapeSet.has(row.queryShape))
      fail('c2-capability-row-mismatch');
    actualShapes.add(row.queryShape);
  }
  if (!isDeepStrictEqual(validatedBundle.manifest?.mapCapability, capability) ||
      [...expectedShapeSet].some((shape) => !actualShapes.has(shape))) fail('c2-capability-manifest-mismatch');
  const abi = loaded.abi;
  const mapCells = abi.storage.filter((row) => row.storage === 'ledger' && row.boundaryKind === 'map');
  if (mapCells.length !== 1 || mapCells[0].compactType !== 'Map<Bytes<32>, Uint<64>>') fail('c2-map-cell-mismatch');
  const cell = resolveAbiRowStrict(abi.storage, mapping.cell, 'map-cell');
  if (cell !== mapCells[0]) fail('mapping-cell-not-the-map-cell');
  const selected = {};
  for (const role of ['initialize', 'credit', 'debit', 'read']) {
    selected[role] = resolveAbiRowStrict(abi.entries, entries[role], `${role}-entry`);
    if (queryShapeOf(capability, selected[role]) !== expectedShapes[role])
      fail(`${role}-query-shape-mismatch`);
  }
  if (new Set(Object.values(selected).map((row) => row.compactName)).size !== 4) fail('selected-circuits-not-distinct');
  if (new Set(capability.circuits.map((row) => row.compactName)).size !== 4 ||
      capability.circuits.some((row) => !Object.values(selected).some((entry) => entry.compactName === row.compactName)))
    fail('c2-capability-does-not-match-selected-circuits');
  const provable = new Set(loaded.circuits.filter((row) => row.class === 'provable').map((row) => row.compactName));
  if (Object.values(selected).some((row) => !provable.has(row.compactName))) fail('selected-circuit-not-provable');
  const absenceContexts = Object.fromEntries(['read', 'credit', 'debit'].map((role) =>
    [role, mapAbsencePreparationContext({ loaded, entry: selected[role] })]));
  if (Object.values(absenceContexts).some((context) => !context))
    fail('missing-loader-derived-absence-context');

  const witnessSetup = await prepareWitnesses({ abi, initialPrivateState: {} });
  const compiledContract = await compileContract({ loaded, witnesses: witnessSetup.witnesses });
  const [sdk, ledger, compactRuntime] = await Promise.all([
    sdkImport('@midnight-ntwrk/midnight-js-contracts'), sdkImport('@midnight-ntwrk/ledger-v8'),
    sdkImport('@midnight-ntwrk/compact-runtime'),
  ]);
  const networkId = sdkNetworkId({ profile });
  const network = await sdkImport('@midnight-ntwrk/midnight-js-network-id');
  network.setNetworkId(networkId);
  const proofProviderModule = await sdkImport('@midnight-ntwrk/midnight-js-http-client-proof-provider');
  const provingProvider = proofProviderModule.httpClientProvingProvider(
    await endpointUrl({ profile, endpoint: 'proofServer' }), loaded.zkConfigProvider,
    { timeout: 600000, headers: await credentialHeaders({ profile, endpoint: 'proofServer' }) });
  const zeroKey = '00'.repeat(32);
  let chain = ledger.LedgerState.blank(networkId);
  const strictness = new ledger.WellFormedStrictness();
  strictness.enforceBalancing = false;
  strictness.verifySignatures = false;
  strictness.verifyContractProofs = true;
  strictness.verifyNativeProofs = true;
  strictness.enforceLimits = true;
  const serializeChain = (value) => Buffer.from(value.serialize());
  // The pinned ledger WASM disables contract proof verification at build time.
  // Verify with the feature-enabled official native ledger before using the
  // WASM ledger for execution/readback. Its statement comes from these exact
  // serialized transaction and state bytes, never reconstructed public inputs.
  let nativeVerificationCount = 0;
  const nativeVerify = (tx, label, expected = 'verified') => {
    const stateName = `${label}.ledger.bin`, txName = `${label}.transaction.bin`;
    safeWrite(stateName, serializeChain(chain));
    safeWrite(txName, serializeChain(tx.eraseSignatures().bind()));
    const outcome = spawnSync(fs.realpathSync(verifierArg),
      [path.join(privateDir, stateName), path.join(privateDir, txName),
        String(Math.floor(Date.now() / 1000))],
      { timeout: 60000, maxBuffer: 16384, encoding: 'utf8' });
    let result;
    try { result = JSON.parse(outcome.stdout); } catch { fail(`${label}-native-verifier-output`); }
    if (outcome.error || outcome.signal || result?.format !== 'cabol-midnight-native-verification' ||
        result.version !== 1 || result.sourceRevision !== '615be91b079ed8df4026c1fd75352ea6d49de1a4' ||
        result.status !== expected ||
        (expected === 'verified' && (outcome.status !== 0 ||
          !Number.isSafeInteger(result.contractProofsVerified) || result.contractProofsVerified < 1)) ||
        (expected === 'rejected' && (outcome.status !== 1 || result.reason !== 'invalid-proof')))
      fail(`${label}-native-verification-failed`);
    if (expected === 'verified') nativeVerificationCount += 1;
    return result;
  };
  const verifyAndApply = (tx) => {
    const now = new Date(), seconds = BigInt(Math.floor(now.getTime() / 1000));
    const verified = tx.wellFormed(chain, strictness, now);
    const context = new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds,
      secondsSinceEpochErr: 0, parentBlockHash: zeroKey, lastBlockTime: seconds });
    const [next, result] = chain.apply(verified, context);
    if (result.type !== 'success') fail('ledger-apply-failed');
    chain = next;
  };
  const deployment = await sdk.createUnprovenDeployTxFromVerifierKeys(loaded.zkConfigProvider, zeroKey,
    { compiledContract, initialPrivateState: {} }, zeroKey);
  assertProofConstructor({ transaction: deployment.private.unprovenTx, ContractDeploy: ledger.ContractDeploy });
  verifyAndApply(deployment.private.unprovenTx.eraseProofs());
  const address = deployment.public.contractAddress;
  let state = chain.index(address);
  if (!state) fail('constructor-state-missing');
  const readCurrent = async (contractState) => read({ validatedBundle, profile, contractAddress: address,
    deadlineEpochMs: Date.now() + 60000, dependencies: {
      createPublicDataProvider: async () => ({ queryContractState: async () => contractState }),
    } });
  const absentCall = checkedCall({ loaded, entrypoint: selected.read.sourceName,
    arguments: argsFor('read', mapping.keys.absent) });
  const [empty, providers] = await Promise.all([
    readCurrent(compactRuntime.ContractState.deserialize(state.serialize())),
    createSdkProviders({ profile, bundleRoot: loaded.root, zkConfigProvider: loaded.zkConfigProvider,
      walletContext: { walletProvider: {}, midnightProvider: {} }, deadlineEpochMs: Date.now() + 600000 }),
  ]);
  if (!Array.isArray(empty.ledger) || empty.ledger.length !== 1 || empty.ledger[0].sourceName !== cell.sourceName ||
      empty.ledger[0].value?.kind !== 'map' || empty.ledger[0].value.entries.length !== 0)
    fail('initial-map-not-empty');

  let proofCount = 0;
  const refuseBeforeProof = async (label, entry, args, context = null) => {
    stage = label;
    const before = serializeChain(chain);
    const proofsBefore = proofCount;
    try {
      await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
        compiledContract, contractAddress: address, coinPublicKey: zeroKey,
        circuitId: entry.compactName, args,
        initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
        initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
        ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
      }, zeroKey);
      fail(`${label}-not-refused`);
    } catch (error) {
      if (error?.kind === `${label}-not-refused`) throw error;
      const classified = await localTransactionError(error, { preparing: true, preparationErrorContext: context });
      if (!(classified instanceof RuntimeError) || classified.code !== 'MIDNIGHT-PRODUCT-REJECT')
        fail(`${label}-wrong-refusal-class`);
    }
    if (!before.equals(serializeChain(chain))) fail(`${label}-changed-ledger-state`);
    if (proofCount !== proofsBefore) fail(`${label}-proof-count-changed`);
  };
  const accepted = [], acceptedRows = [];
  const absentCreditCall = checkedCall({ loaded, entrypoint: selected.credit.sourceName,
    arguments: argsFor('credit', mapping.keys.absent, '1') });
  const absentDebitCall = checkedCall({ loaded, entrypoint: selected.debit.sourceName,
    arguments: argsFor('debit', mapping.keys.absent, '1') });
  const absentCreditZeroCall = checkedCall({ loaded, entrypoint: selected.credit.sourceName,
    arguments: argsFor('credit', mapping.keys.absent, '0') });
  const absentDebitZeroCall = checkedCall({ loaded, entrypoint: selected.debit.sourceName,
    arguments: argsFor('debit', mapping.keys.absent, '0') });
  await refuseBeforeProof('absent-read-before-seed', selected.read, absentCall.args, absenceContexts.read);
  await refuseBeforeProof('absent-credit-before-seed', selected.credit, absentCreditCall.args, absenceContexts.credit);
  await refuseBeforeProof('absent-debit-before-seed', selected.debit, absentDebitCall.args, absenceContexts.debit);
  await refuseBeforeProof('absent-credit-zero-before-seed', selected.credit, absentCreditZeroCall.args, absenceContexts.credit);
  await refuseBeforeProof('absent-debit-zero-before-seed', selected.debit, absentDebitZeroCall.args, absenceContexts.debit);
  const proveAndApply = async (role, key, amount, expected) => {
    const entry = selected[role];
    const checked = checkedCall({ loaded, entrypoint: entry.sourceName, arguments: argsFor(role, key, amount) });
    stage = `prepare-${role}`;
    const prepared = await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zeroKey,
      circuitId: entry.compactName, args: checked.args,
      initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
    }, zeroKey);
    if (typeof prepared.private.result !== 'bigint' || prepared.private.result !== BigInt(expected))
      fail(`${role}-sdk-result-mismatch`);
    stage = `prove-${role}`;
    const tx = await providers.proofProvider.proveTx(prepared.private.unprovenTx);
    const calls = [...(tx.intents?.values() ?? [])].flatMap((intent) => intent.actions)
      .filter((action) => action instanceof ledger.ContractCall);
    if (!calls.length || calls.some((action) => !(action.proof instanceof ledger.Proof)) ||
        !serializeChain(tx.eraseProofs()).equals(serializeChain(prepared.private.unprovenTx.eraseProofs())))
      fail(`${role}-proof-attachment-or-binding-failed`);
    stage = `verify-${role}`;
    nativeVerify(tx, `accepted-${accepted.length}-${role}`);
    verifyAndApply(tx);
    proofCount += 1;
    accepted.push(entry.sourceName);
    acceptedRows.push({ role, sourceName: entry.sourceName, compactName: entry.compactName,
      queryShape: queryShapeOf(capability, entry) });
    state = chain.index(address);
    if (!state) fail(`${role}-accepted-state-missing`);
    return tx;
  };

  await proveAndApply('initialize', mapping.keys.primary, mapping.values.initial, 171205n);
  await refuseBeforeProof('absent-read-after-seed', selected.read, absentCall.args, absenceContexts.read);
  await refuseBeforeProof('absent-credit-after-seed', selected.credit, absentCreditCall.args, absenceContexts.credit);
  await refuseBeforeProof('absent-debit-after-seed', selected.debit, absentDebitCall.args, absenceContexts.debit);
  await refuseBeforeProof('absent-credit-zero-after-seed', selected.credit, absentCreditZeroCall.args, absenceContexts.credit);
  await refuseBeforeProof('absent-debit-zero-after-seed', selected.debit, absentDebitZeroCall.args, absenceContexts.debit);
  // Prove an alternate amount against the same pre-credit state, then verify
  // it without applying it. This exercises the actual prover and demonstrates
  // that the amount argument changes the circuit result (171213 vs 171212).
  stage = 'alternate-amount-binding-control';
  const alternateCall = checkedCall({ loaded, entrypoint: selected.credit.sourceName,
    arguments: argsFor('credit', mapping.keys.primary, '8') });
  const alternatePrepared = await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
    compiledContract, contractAddress: address, coinPublicKey: zeroKey,
    circuitId: selected.credit.compactName, args: alternateCall.args,
    initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
    initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
    ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
  }, zeroKey);
  if (alternatePrepared.private.result !== 171213n) fail('alternate-amount-not-bound-to-result');
  const targetPrepared = await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
    compiledContract, contractAddress: address, coinPublicKey: zeroKey,
    circuitId: selected.credit.compactName,
    args: checkedCall({ loaded, entrypoint: selected.credit.sourceName,
      arguments: argsFor('credit', mapping.keys.primary, '7') }).args,
    initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
    initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
    ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
  }, zeroKey);
  if (targetPrepared.private.result !== 171212n) fail('cross-amount-target-result-mismatch');
  let alternateProofBytes;
  const captureAlternateProvider = {
    check: (preimage, keyLocation) => provingProvider.check(preimage, keyLocation),
    prove: async (preimage, keyLocation, overwriteBindingInput) => {
      const proof = await provingProvider.prove(preimage, keyLocation, overwriteBindingInput);
      alternateProofBytes = proof.slice();
      return proof;
    },
  };
  const alternateTx = await alternatePrepared.private.unprovenTx.prove(
    captureAlternateProvider, ledger.CostModel.initialCostModel());
  if (!serializeChain(alternateTx.eraseProofs()).equals(serializeChain(alternatePrepared.private.unprovenTx.eraseProofs())))
    fail('alternate-amount-proof-not-bound');
  nativeVerify(alternateTx, 'alternate-amount');
  alternateTx.wellFormed(chain, strictness, new Date());
  if (!(alternateProofBytes instanceof Uint8Array) || alternateProofBytes.length === 0)
    fail('alternate-proof-bytes-not-captured');
  proofCount += 1;
  const alternateAmountProofStrictlyVerified = true;
  const replayProvider = {
    check: (preimage, keyLocation) => provingProvider.check(preimage, keyLocation),
    prove: async () => alternateProofBytes.slice(),
  };
  const replayTx = await targetPrepared.private.unprovenTx.prove(
    replayProvider, ledger.CostModel.initialCostModel());
  if (!serializeChain(replayTx.eraseProofs()).equals(serializeChain(targetPrepared.private.unprovenTx.eraseProofs())))
    fail('cross-amount-replay-not-bound-to-target');
  const beforeCrossAmountReplay = serializeChain(chain);
  nativeVerify(replayTx, 'cross-amount-replay', 'rejected');
  const crossAmountProofRejected = true;
  if (!beforeCrossAmountReplay.equals(serializeChain(chain))) fail('cross-amount-replay-mutated-ledger');
  const credit = await proveAndApply('credit', mapping.keys.primary, mapping.values.credit, 171212n);
  await proveAndApply('debit', mapping.keys.primary, mapping.values.debit, 171207n);
  await proveAndApply('read', mapping.keys.primary, null, 171207n);

  // Boundary states are real SDK transactions. Each failure happens while
  // preparing an unproven call; the ledger snapshot and proof counter must
  // remain byte-for-byte unchanged.
  await proveAndApply('initialize', mapping.keys.zero, '0', 0n);
  // Exercise full-width operands through the actual credit/debit circuits:
  // 0 + MAX, MAX - MAX, MAX + 0, and 0 - 0.
  await proveAndApply('credit', mapping.keys.zero, '18446744073709551615', 18446744073709551615n);
  await proveAndApply('debit', mapping.keys.zero, '18446744073709551615', 0n);
  await proveAndApply('debit', mapping.keys.zero, '0', 0n);
  await refuseBeforeProof('underflow-zero-minus-one', selected.debit,
    checkedCall({ loaded, entrypoint: selected.debit.sourceName,
      arguments: argsFor('debit', mapping.keys.zero, '1') }).args);
  await proveAndApply('initialize', mapping.keys.maximum, '18446744073709551615', 18446744073709551615n);
  await proveAndApply('credit', mapping.keys.maximum, '0', 18446744073709551615n);
  await proveAndApply('debit', mapping.keys.maximum, '18446744073709551615', 0n);
  await proveAndApply('credit', mapping.keys.maximum, '18446744073709551615', 18446744073709551615n);
  await refuseBeforeProof('overflow-maximum-plus-one', selected.credit,
    checkedCall({ loaded, entrypoint: selected.credit.sourceName,
      arguments: argsFor('credit', mapping.keys.maximum, '1') }).args);

  // Replay a genuinely proved credit against the later ledger state. The
  // proof is bound to its original state/input and must fail strict ledger
  // verification when that state has advanced.
  stage = 'old-state-proof-control';
  const beforeStaleReplay = serializeChain(chain);
  const staleVerified = credit.wellFormed(chain, strictness, new Date());
  const staleNow = new Date(), staleSeconds = BigInt(Math.floor(staleNow.getTime() / 1000));
  const staleContext = new ledger.TransactionContext(chain, { secondsSinceEpoch: staleSeconds,
    secondsSinceEpochErr: 0, parentBlockHash: zeroKey, lastBlockTime: staleSeconds });
  const [staleNext, staleResult] = chain.apply(staleVerified, staleContext);
  if (staleResult.type !== 'failure') fail('old-state-transaction-not-rejected-by-ledger-apply');
  if (!beforeStaleReplay.equals(serializeChain(chain)) ||
      !beforeStaleReplay.equals(serializeChain(staleNext))) fail('old-state-control-mutated-ledger');
  const final = await readCurrent(compactRuntime.ContractState.deserialize(state.serialize()));
  const rows = final.ledger?.length === 1 && Array.isArray(final.ledger[0].value?.entries)
    ? final.ledger[0].value.entries : null;
  if (!rows) fail('public-readback-malformed');
  const readbackEntries = Object.fromEntries(rows.map((row) => [row.key?.hex, row.value?.decimal]));
  if (readbackEntries[mapping.keys.primary] !== '171207' || readbackEntries[mapping.keys.zero] !== '0' ||
      readbackEntries[mapping.keys.maximum] !== '18446744073709551615' || rows.length !== 3)
    fail('public-readback-boundary-mismatch');
  const selectedEntries = Object.fromEntries(Object.entries(selected).map(([role, row]) => [role,
    { sourceName: row.sourceName, compactName: row.compactName, queryShape: queryShapeOf(capability, row) }]));
  const report = { format: 'cabol-midnight-composition-runtime', version: 1,
    packageDigest: loaded.packageDigest, networkId, selectedEntries, derivedCapability: capability,
    acceptedCalls: accepted, acceptedCircuits: acceptedRows, proofCount,
    acceptedProofCount: accepted.length,
    localLedgerVerified: true, strictNativeProofVerification: strictness.verifyNativeProofs === true,
    nativeContractProofVerification: { backend: 'official-native-ledger-8.0.3',
      verifiedTransactions: nativeVerificationCount, swappedAmountProofRejected: crossAmountProofRejected },
    refusals: { absentReadBeforeSeed: true, absentCreditBeforeSeed: true, absentDebitBeforeSeed: true,
      absentReadAfterSeed: true, absentCreditAfterSeed: true, absentDebitAfterSeed: true,
      absentCreditZeroBeforeSeed: true, absentDebitZeroBeforeSeed: true,
      absentCreditZeroAfterSeed: true, absentDebitZeroAfterSeed: true,
      underflowZeroMinusOne: true, overflowMaximumPlusOne: true,
      allRejectedBeforeProof: true, allStateUnchanged: true },
    adversarialControls: { staleStateTransactionApplyRejected: true,
      crossAmountProofRejected,
      absentKeyReadRejected: true, alternateAmountResult: '171213',
      alternateAmountProofStrictlyVerified, fullWidthZeroPlusMaximum: true,
      fullWidthMaximumMinusMaximum: true, fullWidthMaximumPlusZero: true,
      fullWidthZeroMinusZero: true },
    readbackEntries, publicReadbackProvenance: 'strict-local-sdk-ledger-state', chainSubmitted: false,
    auditRegistryEnrollment: false };
  safeWrite('runtime-result.json', JSON.stringify(report) + '\n');
  process.stdout.write(JSON.stringify(report) + '\n');
} catch (error) {
  const locations = String(error?.stack ?? '').split('\n')
    .filter((line) => /^\s+at\s/.test(line))
    .flatMap((line) => {
      const match = line.match(/\/([A-Za-z0-9_.-]+\.m?js):(\d+):(\d+)/);
      return match ? [{ file: match[1], line: Number(match[2]), column: Number(match[3]) }] : [];
    }).slice(0, 5);
  safeWrite('runtime-error-locations.json', JSON.stringify({ stage, locations }) + '\n');
  process.stderr.write(`midnight_composition_runtime: failed stage=${stage} kind=${error?.kind ?? error?.code ?? 'unknown'}\n`);
  process.exitCode = 1;
}
