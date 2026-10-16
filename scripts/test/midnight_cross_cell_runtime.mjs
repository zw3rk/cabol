#!/usr/bin/env node
// Real SDK and official native-ledger proof scenarios for C5/C8 two-cell transfers.
// Inputs are a production-validated bundle and source-name mapping. Raw proof
// and ledger bytes stay in the caller's mode-0700 private directory.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { isDeepStrictEqual } from 'node:util';

const [bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg] =
  process.argv.slice(2);
if (![bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg].every(Boolean)) {
  process.stderr.write('usage: midnight_cross_cell_runtime.mjs BUNDLE RUNTIME PRIVATE-DIR MAPPING CHECKED PROFILE NATIVE-VERIFIER\n');
  process.exit(2);
}
const bundle = fs.realpathSync(bundleArg), runtimeRoot = path.resolve(runtimeArg);
const privateDir = path.resolve(privateArg);
const mapping = JSON.parse(fs.readFileSync(mappingArg, 'utf8'));
const validatedBundle = JSON.parse(fs.readFileSync(checkedArg, 'utf8'));
const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
const fail = (reason) => { throw new Error(reason); };
const writePrivate = (name, bytes) => {
  const file = path.join(privateDir, name), fd = fs.openSync(file, 'wx', 0o600);
  try { fs.writeFileSync(fd, bytes); fs.fsyncSync(fd); } finally { fs.closeSync(fd); }
  return file;
};
const selectedRow = (rows, name) => {
  const matches = rows.filter((row) => row.sourceName === name);
  if (matches.length !== 1) fail(`mapping row ${name} not unique`);
  return matches[0];
};
const hexArg = (hex) => ({ kind: 'bytes', hex });
const uintArg = (decimal) => ({ kind: 'uint', decimal });
let stage = 'load';
try {
  if ((fs.statSync(privateDir).mode & 0o777) !== 0o700 ||
      validatedBundle?.format !== 'cabol-midnight-validated-bundle' ||
      path.resolve(validatedBundle.root) !== bundle) fail('validated-bundle-or-private-directory');
  const { entries, keys, cells } = mapping;
  const roles = ['initializeSource', 'initializeTarget', 'transfer', 'readSource', 'readTarget'];
  if (!entries || !keys || typeof cells?.source !== 'string' || !cells.source ||
      typeof cells?.target !== 'string' || !cells.target || cells.source === cells.target ||
      !roles.every((role) => typeof entries[role] === 'string') ||
      !['primary', 'absent', 'wide', 'full'].every((role) =>
        typeof keys[role] === 'string' && /^[0-9a-f]{64}$/.test(keys[role])) ||
      new Set(Object.values(keys)).size !== 4) fail('invalid-cross-cell-mapping');
  const { loadCheckedContract } = await runtime('loader.mjs');
  const { loadProfile, sdkNetworkId, endpointUrl, credentialHeaders,
    localTransactionError, RuntimeError } = await runtime('config.mjs');
  const { checkedCall, compileContract, mapAbsencePreparationContext } = await runtime('call.mjs');
  const { prepareWitnesses } = await runtime('witnesses.mjs');
  const { createSdkProviders } = await runtime('wallet.mjs');
  const { read } = await runtime('read.mjs');
  const { assertProofConstructor } = await runtime('prove.mjs');
  const { verifyNativeTransaction } = await runtime('native-verification.mjs');
  const profile = await loadProfile({ stateDirectory: privateDir,
    profilePath: path.resolve(profileArg), requireWallet: false });
  if (fs.realpathSync(profile.nativeVerifier?.path) !== fs.realpathSync(verifierArg))
    fail('native-verifier-profile-identity');
  const loaded = await loadCheckedContract({ validatedBundle });
  const capability = loaded.mapCapability;
  const guarded = capability?.id === 'c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1';
  const shapes = { initializeSource: 'cell0-insert-present-read',
    initializeTarget: 'cell1-insert-present-read', transfer: 'cross-cell-transfer-present-read',
    readSource: 'cell0-present-read', readTarget: 'cell1-present-read' };
  if ((!guarded && capability?.id !== 'c5-map-cross-cell-transfer-bytes32-uint64-v1') ||
      JSON.stringify(capability.cells) !== '[0,1]' ||
      capability.keyWidth !== 32 || capability.valueWidth !== 8 ||
      !isDeepStrictEqual(capability, validatedBundle.manifest?.mapCapability) ||
      capability.circuits?.length !== 5) fail('C5-derived-capability');
  if (guarded) shapes.transfer = 'guarded-cross-cell-transfer-present-read';
  const cellRows = [selectedRow(loaded.abi.storage, cells.source),
    selectedRow(loaded.abi.storage, cells.target)];
  const mappedCells = loaded.abi.storage.filter((row) => row.storage === 'ledger' &&
    row.compactType === 'Map<Bytes<32>, Uint<64>>');
  if (cellRows.some((row) => row.storage !== 'ledger' ||
      row.compactType !== 'Map<Bytes<32>, Uint<64>>') ||
      cellRows[0].compactName === cellRows[1].compactName || mappedCells.length !== 2 ||
      !isDeepStrictEqual(mappedCells.map((row) => row.compactName),
        cellRows.map((row) => row.compactName))) fail('C5-cell-mapping');
  const selected = Object.fromEntries(Object.entries(entries).map(([role, name]) => {
    const row = selectedRow(loaded.abi.entries, name);
    const shape = capability.circuits.find((item) => item.compactName === row.compactName)?.queryShape;
    if (shape !== shapes[role]) fail(`C5-${role}-shape`);
    return [role, row];
  }));
  if (new Set(Object.values(selected).map((row) => row.compactName)).size !== 5)
    fail('C5-entry-identity');
  const absence = Object.fromEntries(['readSource', 'readTarget', 'transfer'].map((role) =>
    [role, mapAbsencePreparationContext({ loaded, entry: selected[role] })]));
  if (!absence.readSource || !absence.readTarget || !absence.transfer)
    fail('C5-loader-derived-absence-context');
  if (!fs.existsSync(path.join(privateDir, 'node_modules')))
    fs.symlinkSync(path.join(runtimeRoot, 'node_modules'), path.join(privateDir, 'node_modules'), 'dir');
  const importer = writePrivate('sdk-importer.mjs', 'export const sdkImport = (specifier) => import(specifier);\n');
  const { sdkImport } = await import(pathToFileURL(importer).href);
  const guardedSecret = Uint8Array.from(Buffer.alloc(32, 0x5a));
  const wrongSecret = Uint8Array.from(Buffer.alloc(32, 0xa5));
  const ownerSecrets = new Map();
  let witnessConfigPath;
  if (guarded) {
    const callback = loaded.abi.witnessCallbacks?.[0];
    if (!callback || callback.arguments?.length !== 0) fail('guarded-witness-callback');
    const modulePath = path.join(privateDir, 'guarded-witness.mjs');
    writePrivate('guarded-witness.mjs', Buffer.from(
      'export const version=1; export function getSecret({privateState}) { return [privateState, privateState.secret]; }\n'));
    witnessConfigPath = path.join(privateDir, 'guarded-witness-config.json');
    writePrivate('guarded-witness-config.json', Buffer.from(JSON.stringify({
      format: 'cabol-midnight-witness-config', version: 1,
      callbacks: { [callback.compactName]: { kind: 'module', version: 1,
        modulePath, exportName: 'getSecret' } },
    })));
    const compactForWitness = await sdkImport('@midnight-ntwrk/compact-runtime');
    const domain = new TextEncoder().encode('bboard:pk:');
    const byte10 = new compactForWitness.CompactTypeBytes(10);
    const byte32 = new compactForWitness.CompactTypeBytes(32);
    const pairType = { alignment: () => [...byte10.alignment(), ...byte32.alignment()],
      toValue: ([left, right]) => [...byte10.toValue(left), ...byte32.toValue(right)],
      fromValue: (value) => [byte10.fromValue(value), byte32.fromValue(value)] };
    const ownerKey = (secret) => Buffer.from(compactForWitness.persistentHash(pairType,
      [domain, secret])).toString('hex');
    for (const [role, byte] of [['primary', 0x5a], ['absent', 0x6b], ['wide', 0x7c], ['full', 0x8d]]) {
      const secret = Uint8Array.from(Buffer.alloc(32, byte));
      const key = ownerKey(secret);
      ownerSecrets.set(key, secret);
      mapping.keys[role] = key;
    }
  }
  const witnessSetup = await prepareWitnesses({ abi: loaded.abi,
    ...(guarded ? { configPath: witnessConfigPath, initialPrivateState: { secret: guardedSecret } }
      : { initialPrivateState: {} }) });
  const compiledContract = await compileContract({ loaded, witnesses: witnessSetup.witnesses });
  const [sdk, ledger, compactRuntime] = await Promise.all([
    sdkImport('@midnight-ntwrk/midnight-js-contracts'), sdkImport('@midnight-ntwrk/ledger-v8'),
    sdkImport('@midnight-ntwrk/compact-runtime')]);
  const networkId = sdkNetworkId({ profile });
  (await sdkImport('@midnight-ntwrk/midnight-js-network-id')).setNetworkId(networkId);
  const proofClient = await sdkImport('@midnight-ntwrk/midnight-js-http-client-proof-provider');
  const provingProvider = proofClient.httpClientProvingProvider(
    await endpointUrl({ profile, endpoint: 'proofServer' }), loaded.zkConfigProvider,
    { timeout: 600000, headers: await credentialHeaders({ profile, endpoint: 'proofServer' }) });
  const providers = await createSdkProviders({ profile, bundleRoot: loaded.root,
    zkConfigProvider: loaded.zkConfigProvider,
    walletContext: { walletProvider: {}, midnightProvider: {} },
    deadlineEpochMs: Date.now() + 1200000 });
  let proofProviderCalls = 0;
  const realProveTx = providers.proofProvider.proveTx.bind(providers.proofProvider);
  providers.proofProvider.proveTx = (...args) => { proofProviderCalls += 1; return realProveTx(...args); };
  const zeroKey = '00'.repeat(32);
  let chain = ledger.LedgerState.blank(networkId), proofCount = 0, nativeCount = 0;
  const strictness = new ledger.WellFormedStrictness();
  strictness.enforceBalancing = false;
  strictness.verifySignatures = false;
  strictness.verifyContractProofs = true;
  strictness.verifyNativeProofs = true;
  strictness.enforceLimits = true;
  const bytes = (value) => Buffer.from(value.serialize());
  const nativeVerify = async (tx, label, expected = 'verified') => {
    try {
      const result = await verifyNativeTransaction({ profile, transaction: tx, state: chain,
        timestampSeconds: Math.floor(Date.now() / 1000), deadlineEpochMs: Date.now() + 60000 });
      if (expected !== 'verified' || result.verifiedContractCalls < 1)
        fail(`${label}-native-proof-status`);
      nativeCount += 1;
    } catch (error) {
      if (expected !== 'rejected' || !(error instanceof RuntimeError) ||
          error.code !== 'MIDNIGHT-PRODUCT-REJECT') throw error;
    }
  };
  const apply = (tx) => {
    const now = new Date(), seconds = BigInt(Math.floor(now.getTime() / 1000));
    const verified = tx.wellFormed(chain, strictness, now);
    const context = new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds,
      secondsSinceEpochErr: 0, parentBlockHash: zeroKey, lastBlockTime: seconds });
    const [next, result] = chain.apply(verified, context);
    if (result.type !== 'success') fail('ledger-apply');
    chain = next;
  };
  const deployment = await sdk.createUnprovenDeployTxFromVerifierKeys(loaded.zkConfigProvider, zeroKey,
    { compiledContract, initialPrivateState: {} }, zeroKey);
  assertProofConstructor({ transaction: deployment.private.unprovenTx, ContractDeploy: ledger.ContractDeploy });
  apply(deployment.private.unprovenTx.eraseProofs());
  const address = deployment.public.contractAddress;
  let state = chain.index(address);
  if (!state) fail('deployed-state-missing');
  const checked = (role, key0, _unused, amount) => checkedCall({ loaded,
    entrypoint: selected[role].sourceName, arguments: role === 'transfer' ||
      role.startsWith('initialize') ? [hexArg(key0), uintArg(amount)] : [hexArg(key0)] });
  const prepare = async (role, key0, key1, amount, witnessValue = ownerSecrets.get(key0) ?? guardedSecret) => {
    const call = checked(role, key0, key1, amount);
    return sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zeroKey,
      circuitId: selected[role].compactName, args: call.args,
      initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters,
      initialPrivateState: guarded ? { secret: witnessValue }
        : structuredClone(witnessSetup.initialPrivateState),
    }, zeroKey);
  };
  const refused = {};
  const refuse = async (label, role, key0, key1, amount, context = null,
                       witnessValue = ownerSecrets.get(key0) ?? guardedSecret) => {
    stage = label;
    const before = bytes(chain), priorProofs = proofCount, priorProviderCalls = proofProviderCalls;
    try { await prepare(role, key0, key1, amount, witnessValue); fail(`${label}-accepted`); }
    catch (error) {
      if (error?.message === `${label}-accepted`) throw error;
      const classified = await localTransactionError(error,
        { preparing: true, preparationErrorContext: context });
      if (!(classified instanceof RuntimeError) || classified.code !== 'MIDNIGHT-PRODUCT-REJECT')
        fail(`${label}-wrong-refusal-class`);
    }
    if (!before.equals(bytes(chain)) || proofCount !== priorProofs ||
        proofProviderCalls !== priorProviderCalls) fail(`${label}-changed-state-or-proved`);
    refused[label] = true;
  };
  const accepted = [];
  const accept = async (role, key0, key1, amount, expected) => {
    stage = `prepare-${role}-${accepted.length}`;
    const prepared = await prepare(role, key0, key1, amount);
    if (prepared.private.result !== BigInt(expected)) fail(`${role}-SDK-result`);
    stage = `prove-${role}-${accepted.length}`;
    const tx = await providers.proofProvider.proveTx(prepared.private.unprovenTx);
    const calls = [...(tx.intents?.values() ?? [])].flatMap((intent) => intent.actions)
      .filter((action) => action instanceof ledger.ContractCall);
    if (!calls.length || calls.some((action) => !(action.proof instanceof ledger.Proof)) ||
        !bytes(tx.eraseProofs()).equals(bytes(prepared.private.unprovenTx.eraseProofs())))
      fail(`${role}-proof-attachment`);
    await nativeVerify(tx, `accepted-${accepted.length}-${role}`);
    apply(tx);
    proofCount += 1;
    accepted.push({ role, sourceName: selected[role].sourceName, result: String(expected) });
    state = chain.index(address);
    if (!state) fail(`${role}-state-missing`);
    return tx;
  };

  // Both map cells must contain the public key, even for a zero transfer.
  await refuse('missing-both', 'transfer', keys.primary, null, '0', absence.transfer);
  if (guarded) {
    await accept('initializeTarget', keys.primary, null, '4', '4');
    await refuse('missing-source', 'transfer', keys.primary, null, '0', absence.transfer);
    await accept('initializeSource', keys.primary, null, '10', '10');
    await refuse('wrong-witness-zero', 'transfer', keys.primary, null, '0', null, wrongSecret);
    await accept('initializeSource', keys.absent, null, '10', '10');
    await refuse('missing-target', 'transfer', keys.absent, null, '0', absence.transfer);
    await accept('initializeTarget', keys.absent, null, '2', '2');
  } else {
    await accept('initializeSource', keys.primary, null, '10', '10');
    await refuse('missing-target', 'transfer', keys.primary, null, '0', absence.transfer);
    await accept('initializeTarget', keys.primary, null, '4', '4');
  }
  if (!guarded) await accept('initializeTarget', keys.absent, null, '2', '2');
  if (!guarded) await refuse('missing-source', 'transfer', keys.absent, null, '0', absence.transfer);
  await refuse('underflow', 'transfer', keys.primary, null, '11');
  const provenTransfer = await accept('transfer', keys.primary, null, '3', '7');
  await accept('readSource', keys.primary, null, null, '7');
  await accept('readTarget', keys.primary, null, null, '7');
  await accept('initializeSource', keys.wide, null, '10', '10');
  await accept('initializeTarget', keys.wide, null, '18446744073709551615',
    '18446744073709551615');
  await refuse('overflow', 'transfer', keys.wide, null, '1');
  // Observe the real SDK query programs, not merely the rolled-back caller
  // context. Target overflow must emit two reads and zero insert programs.
  stage = 'direct-query-context-overflow';
  const directContract = new loaded.module.Contract(guarded ? witnessSetup.witnesses : {});
  const directContext = compactRuntime.createCircuitContext(address,
    new Uint8Array(32), compactRuntime.ContractState.deserialize(state.serialize()).data,
    guarded ? { secret: ownerSecrets.get(keys.wide) } : {});
  const view = () => cellRows.map((row) =>
    [...loaded.module.ledger(directContext.currentQueryContext.state)[row.compactName]]
      .map(([key, value]) => [Buffer.from(key).toString('hex'), value.toString()])
      .sort(([left], [right]) => left.localeCompare(right)));
  const beforeDirect = JSON.stringify(view());
  const queryPrototype = compactRuntime.QueryContext?.prototype;
  const originalQuery = queryPrototype?.query;
  if (typeof originalQuery !== 'function') fail('SDK-query-prototype-unavailable');
  let readQueries = 0, insertQueries = 0;
  queryPrototype.query = function(program, ...rest) {
    if (program?.some((op) => op && typeof op === 'object' && Object.hasOwn(op, 'ins')))
      insertQueries += 1;
    else readQueries += 1;
    return originalQuery.call(this, program, ...rest);
  };
  let directRefused = false;
  try {
    try {
      directContract.circuits[selected.transfer.compactName](directContext,
        Uint8Array.from(Buffer.from(keys.wide, 'hex')), 1n);
    } catch (error) {
      directRefused = error instanceof compactRuntime.CompactError &&
        error.message.startsWith('failed assert: ');
    }
  } finally {
    queryPrototype.query = originalQuery;
  }
  if (!directRefused || readQueries !== 2 || insertQueries !== 0 ||
      JSON.stringify(view()) !== beforeDirect)
    fail('direct-query-context-overflow-wrote-before-refusal');
  await accept('initializeSource', keys.full, null, '18446744073709551615',
    '18446744073709551615');
  await accept('initializeTarget', keys.full, null, '0', '0');
  await accept('transfer', keys.full, null, '18446744073709551615',
    '18446744073709551615');
  await accept('readSource', keys.full, null, null, '0');
  await accept('readTarget', keys.full, null, null, '18446744073709551615');
  await accept('transfer', keys.primary, null, '0', '7');

  // Prove amount 1, then graft those proof bytes onto the distinct amount 2
  // transaction against the same state. The official native verifier must
  // reject it as InvalidProof; neither transaction is applied.
  stage = 'amount-proof-binding';
  const one = await prepare('transfer', keys.primary, null, '1');
  const two = await prepare('transfer', keys.primary, null, '2');
  if (one.private.result !== 8n || two.private.result !== 9n)
    fail('amount-does-not-change-target-result');
  let proofBytes;
  const capture = { check: (...args) => provingProvider.check(...args),
    prove: async (...args) => { proofBytes = await provingProvider.prove(...args); return proofBytes; } };
  const oneTx = await one.private.unprovenTx.prove(capture, ledger.CostModel.initialCostModel());
  await nativeVerify(oneTx, 'amount-one');
  proofCount += 1;
  if (!(proofBytes instanceof Uint8Array) || !proofBytes.length) fail('proof-bytes-not-captured');
  const replay = { check: (...args) => provingProvider.check(...args),
    prove: async () => proofBytes.slice() };
  const replayTx = await two.private.unprovenTx.prove(replay, ledger.CostModel.initialCostModel());
  const beforeSwap = bytes(chain);
  await nativeVerify(replayTx, 'amount-two-swapped', 'rejected');
  if (!beforeSwap.equals(bytes(chain))) fail('swapped-proof-mutated-ledger');

  // A proved transfer cannot apply again after the state has moved forward.
  stage = 'stale-ledger-control';
  const staleBefore = bytes(chain), now = new Date();
  let staleNativeProofStatus;
  try {
    const result = await verifyNativeTransaction({ profile, transaction: provenTransfer, state: chain,
      timestampSeconds: Math.floor(Date.now() / 1000), deadlineEpochMs: Date.now() + 60000 });
    if (result.verifiedContractCalls < 1) fail('stale-native-proof-missing');
    nativeCount += 1;
    staleNativeProofStatus = 'verified';
  } catch (error) {
    if (error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-REJECT')
      staleNativeProofStatus = 'rejected';
    else throw error;
  }
  const staleVerified = provenTransfer.wellFormed(chain, strictness, now);
  const seconds = BigInt(Math.floor(now.getTime() / 1000));
  const staleContext = new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds,
    secondsSinceEpochErr: 0, parentBlockHash: zeroKey, lastBlockTime: seconds });
  const [staleNext, staleResult] = chain.apply(staleVerified, staleContext);
  if (staleResult.type !== 'failure' || !staleBefore.equals(bytes(staleNext)) ||
      !staleBefore.equals(bytes(chain))) fail('stale-transfer-applied');

  stage = 'public-ledger-readback';
  const readback = await read({ validatedBundle, profile, contractAddress: address,
    deadlineEpochMs: Date.now() + 60000, dependencies: {
      createPublicDataProvider: async () => ({ queryContractState: async () =>
        compactRuntime.ContractState.deserialize(state.serialize()) }),
    } });
  const entriesRead = Object.fromEntries(cellRows.map((cell) => {
    const row = readback.ledger.find((item) => item.sourceName === cell.sourceName);
    if (!row || row.value?.kind !== 'map') fail('readback-cell-missing');
    return [cell.sourceName, Object.fromEntries(row.value.entries.map((entry) =>
      [entry.key.hex, entry.value.decimal]))];
  }));
  if (entriesRead[cells.source][keys.primary] !== '7' ||
      entriesRead[cells.target][keys.primary] !== '7' ||
      entriesRead[cells.target][keys.absent] !== '2' ||
      entriesRead[cells.source][keys.wide] !== '10' ||
      entriesRead[cells.target][keys.wide] !== '18446744073709551615' ||
      entriesRead[cells.source][keys.full] !== '0' ||
      entriesRead[cells.target][keys.full] !== '18446744073709551615') fail('readback-values');
  const report = { format: `cabol-midnight-${guarded ? 'c8-guarded-cross-cell-transfer' : 'c5-cross-cell'}-runtime`, version: 1,
    packageDigest: loaded.packageDigest, derivedCapability: capability,
    selectedEntries: Object.fromEntries(Object.entries(selected).map(([role, row]) =>
      [role, { sourceName: row.sourceName, compactName: row.compactName,
        queryShape: shapes[role] }])), accepted, acceptedProofCount: accepted.length,
    totalProofCount: proofCount, nativeVerifiedTransactions: nativeCount,
    proofProviderCalls,
    swappedAmountProofRejected: true, swappedAmountProofNativeRejected: true,
    staleStateApplyRejected: true, staleNativeProofStatus,
    directQueryContextOverflowRefusedUnchanged: true,
    overflowPreflightReadQueries: readQueries, overflowPreflightInsertQueries: insertQueries,
    preflightNoWritesBeforeRefusal: true,
    refusals: refused, allRefusalsBeforeProofAndStateUnchanged: true,
    readbackEntries: entriesRead, chainSubmitted: false };
  writePrivate('cross-cell-runtime-result.json', JSON.stringify(report) + '\n');
  process.stdout.write(JSON.stringify(report) + '\n');
} catch (error) {
  process.stderr.write(`midnight_cross_cell_runtime: failed stage=${stage} reason=${error?.message ?? 'unknown'}\n`);
  process.exitCode = 1;
}
