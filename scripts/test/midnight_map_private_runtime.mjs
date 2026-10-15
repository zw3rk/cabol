#!/usr/bin/env node
// Authentic C3 private-key guarded map scenario. Secrets and serialized SDK
// transactions stay in the caller's private 0700 directory.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { registerHooks } from 'node:module';
import { spawnSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
import { assertProofConstructor } from '../../runtime/midnight/prove.mjs';

const [bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg] = process.argv.slice(2);
if (![bundleArg, runtimeArg, privateArg, mappingArg, checkedArg, profileArg, verifierArg].every(Boolean)) {
  process.stderr.write('usage: midnight_map_private_runtime.mjs BUNDLE RUNTIME PRIVATE-DIR MAPPING CHECKED PROFILE NATIVE-VERIFIER\n');
  process.exit(2);
}
const bundle = fs.realpathSync(bundleArg), runtimeRoot = path.resolve(runtimeArg);
const privateDir = path.resolve(privateArg), mapping = JSON.parse(fs.readFileSync(mappingArg, 'utf8'));
const checked = JSON.parse(fs.readFileSync(checkedArg, 'utf8'));
const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
const anchor = pathToFileURL(path.join(runtimeRoot, 'node_modules', 'offline-probe.mjs')).href;
const hook = registerHooks({ resolve(specifier, context, next) {
  if (specifier === '@midnight-ntwrk/compact-runtime' ||
      (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
    return next(specifier, { ...context, parentURL: anchor });
  return next(specifier, context);
} });
const fail = (code) => { const error = new Error(code); error.code = code; throw error; };
const write = (name, bytes) => { const fd = fs.openSync(path.join(privateDir, name), 'wx', 0o600); try { fs.writeFileSync(fd, bytes); fs.fsyncSync(fd); } finally { fs.closeSync(fd); } };
const b = (hex) => ({ kind: 'bytes', hex });
const u = (decimal) => ({ kind: 'uint', decimal: String(decimal) });
let stage = 'load';
try {
  assert.equal(fs.statSync(privateDir).mode & 0o777, 0o700, 'private directory mode');
  assert.equal(checked.format, 'cabol-midnight-validated-bundle');
  assert.equal(path.resolve(checked.root), bundle);
  const { loadCheckedContract } = await runtime('loader.mjs');
  const { checkedCall, compileContract } = await runtime('call.mjs');
  const { prepareWitnesses } = await runtime('witnesses.mjs');
  const { createSdkProviders } = await runtime('wallet.mjs');
  const { loadProfile, sdkNetworkId } = await runtime('config.mjs');
  const verifierIdentity = spawnSync(verifierArg, ['--version'], { encoding: 'utf8', timeout: 5000,
    env: { PATH: process.env.PATH ?? '' } });
  assert.equal(verifierIdentity.status, 0, 'native verifier identity probe');
  const verifierVersion = JSON.parse(verifierIdentity.stdout);
  assert.equal(verifierVersion.format, 'cabol-midnight-native-verification');
  assert.equal(verifierVersion.ledgerVersion, '8.0.3');
  assert.equal(verifierVersion.proofVerifying, true);
  const loaded = await loadCheckedContract({ validatedBundle: checked });
  assert.equal(loaded.packageDigest, checked.packageDigest);
  const cap = loaded.mapCapability;
  assert.equal(cap?.id, 'c3-map-guarded-rmw-bytes32-uint64-v1');
  assert.equal(cap.cell, 0); assert.equal(cap.keyWidth, 32); assert.equal(cap.valueWidth, 8);
  assert.deepEqual(checked.manifest.mapCapability, cap);
  const abi = loaded.abi;
  const rows = abi.storage.filter((x) => x.storage === 'ledger' && x.boundaryKind === 'map');
  assert.equal(rows.length, 1); const cell = rows[0];
  assert.equal(cell.compactType, 'Map<Bytes<32>, Uint<64>>');
  const entry = (sourceName) => {
    const found = abi.entries.filter((x) => x.sourceName === sourceName);
    assert.equal(found.length, 1, `mapped entry ${sourceName}`); return found[0];
  };
  const init = entry(mapping.entries.initialize), debit = entry(mapping.entries.debit), read = entry(mapping.entries.read);
  const shape = (e) => cap.circuits.find((x) => x.compactName === e.compactName)?.queryShape;
  assert.equal(shape(init), 'insert-present-read');
  assert.equal(shape(debit), 'guarded-debit-present-read');
  assert.equal(shape(read), 'present-read');
  assert.equal(abi.declarationAbi.witnessCallbacks.length, 1);
  const callback = abi.declarationAbi.witnessCallbacks[0];
  assert.equal(callback.arguments.length, 0);
  const profile = await loadProfile({ stateDirectory: privateDir, profilePath: path.resolve(profileArg), requireWallet: false });
  const loadedAgain = await loadCheckedContract({ validatedBundle: checked });
  const secrets = JSON.parse(fs.readFileSync(path.join(privateDir, 'secrets.json'), 'utf8'));
  const secret = Uint8Array.from(Buffer.from(secrets.owner, 'hex'));
  const wrong = Uint8Array.from(Buffer.from(secrets.wrong, 'hex'));
  assert.equal(secret.length, 32); assert.equal(wrong.length, 32); assert.notDeepEqual(secret, wrong);
  const [sdk, ledger, compact] = await Promise.all([
    import('@midnight-ntwrk/midnight-js-contracts'), import('@midnight-ntwrk/ledger-v8'),
    import('@midnight-ntwrk/compact-runtime'),
  ]);
  const sdkVersions = Object.fromEntries([
    ['compact-runtime', '0.16.0'], ['compact-js', '2.5.0'],
    ['midnight-js-contracts', '4.0.4'], ['midnight-js-network-id', '4.0.4'],
    ['ledger-v8', '8.1.2'],
  ].map(([name, expected]) => {
    const metadata = JSON.parse(fs.readFileSync(path.join(runtimeRoot, 'node_modules',
      '@midnight-ntwrk', name, 'package.json'), 'utf8'));
    assert.equal(metadata.version, expected, `pinned SDK version ${name}`);
    return [name, metadata.version];
  }));
  const { CompactError } = compact;
  const domain = new TextEncoder().encode('bboard:pk:');
  const byte10 = new compact.CompactTypeBytes(10), byte32 = new compact.CompactTypeBytes(32);
  const pairType = {
    alignment: () => [...byte10.alignment(), ...byte32.alignment()],
    toValue: ([left, right]) => [...byte10.toValue(left), ...byte32.toValue(right)],
    fromValue: (value) => [byte10.fromValue(value), byte32.fromValue(value)],
  };
  const key = compact.persistentHash(pairType, [domain, secret]);
  const wrongKey = compact.persistentHash(pairType, [domain, wrong]);
  assert.equal(key.length, 32);
  const preparedWitnesses = await prepareWitnesses({ abi,
    configPath: path.join(privateDir, 'witness-config.json'), initialPrivateState: { secret } });
  const compiledContract = await compileContract({ loaded, witnesses: preparedWitnesses.witnesses });
  const zero = '00'.repeat(32);
  const network = await import('@midnight-ntwrk/midnight-js-network-id');
  network.setNetworkId(sdkNetworkId({ profile }));
  let chain = ledger.LedgerState.blank(sdkNetworkId({ profile }));
  const strictness = new ledger.WellFormedStrictness();
  strictness.enforceBalancing = false; strictness.verifySignatures = false;
  strictness.verifyContractProofs = false; strictness.verifyNativeProofs = true; strictness.enforceLimits = true;
  const deploy = await sdk.createUnprovenDeployTxFromVerifierKeys(loaded.zkConfigProvider, zero,
    { compiledContract, initialPrivateState: preparedWitnesses.initialPrivateState }, zero);
  assertProofConstructor({ transaction: deploy.private.unprovenTx, ContractDeploy: ledger.ContractDeploy });
  const now = new Date(), seconds = BigInt(Math.floor(now.getTime() / 1000));
  const applyUnprovenDeploy = deploy.private.unprovenTx.eraseProofs().wellFormed(chain, strictness, now);
  const [afterDeploy, deployResult] = chain.apply(applyUnprovenDeploy,
    new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds, secondsSinceEpochErr: 0,
      parentBlockHash: zero, lastBlockTime: seconds }));
  assert.equal(deployResult.type, 'success'); chain = afterDeploy;
  const address = deploy.public.contractAddress;
  let state = chain.index(address); assert(state);
  const providers = await createSdkProviders({ profile, bundleRoot: loaded.root,
    zkConfigProvider: loaded.zkConfigProvider,
    walletContext: { walletProvider: {}, midnightProvider: {} }, deadlineEpochMs: Date.now() + 600000 });
  let proofProviderCalls = 0;
  const realProveTx = providers.proofProvider.proveTx.bind(providers.proofProvider);
  providers.proofProvider.proveTx = (...args) => { proofProviderCalls++; return realProveTx(...args); };
  const { ContractRuntimeError } = await import('@midnight-ntwrk/compact-js/effect/ContractRuntimeError');
  const keyArg = { kind: 'bytes', hex: Buffer.from(key).toString('hex') };
  const wrongKeyArg = { kind: 'bytes', hex: Buffer.from(wrongKey).toString('hex') };
  const makeCall = (e, amount, witness) => checkedCall({ loaded, entrypoint: e.sourceName,
    arguments: amount === undefined ? [keyArg] : [keyArg, u(amount)] });
  const snapshot = () => Buffer.from(chain.serialize());
  const refusal = async (label, operation, before) => {
    const proofCallsBefore = proofProviderCalls;
    let rejection;
    try { await operation(); } catch (error) { rejection = error; }
    const compactFailure = rejection instanceof CompactError ? rejection :
      rejection instanceof Error && rejection.cause instanceof ContractRuntimeError ? rejection.cause.cause : null;
    assert(compactFailure instanceof CompactError && compactFailure.message.startsWith('failed assert: '),
      `${label} must be a genuine SDK contract assertion during preparation`);
    assert.equal(proofProviderCalls, proofCallsBefore, `${label} must refuse before invoking the proof provider`);
    assert(snapshot().equals(before), `${label} must preserve complete ledger bytes`);
  };
  const proveApply = async (invocation, witness, expected) => {
    stage = `prepare-${invocation.entry.compactName}`;
    const inputs = { compiledContract, contractAddress: address, coinPublicKey: zero,
      circuitId: invocation.entry.compactName, args: invocation.args,
      initialContractState: compact.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: { secret: witness } };
    const pre = await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, inputs, zero);
    assert.equal(pre.private.result, expected);
    const tx = await providers.proofProvider.proveTx(pre.private.unprovenTx);
    const statePath = path.join(privateDir, `${stage}.state`), txPath = path.join(privateDir, `${stage}.tx`);
    write(path.basename(statePath), chain.serialize());
    write(path.basename(txPath), tx.eraseSignatures().bind().serialize());
    stage = `native-verify-${invocation.entry.compactName}`;
    const result = spawnSync(verifierArg, [statePath, txPath, String(Math.floor(Date.now() / 1000))],
      { encoding: 'utf8', timeout: 120000, env: { PATH: process.env.PATH ?? '' } });
    if (result.error || result.status !== 0) fail('native-verifier-refused-accepted-call');
    const verified = JSON.parse(result.stdout);
    assert.equal(verified.format, 'cabol-midnight-native-verification');
    assert.equal(verified.sourceRevision, verifierVersion.sourceRevision);
    assert.equal(verified.status, 'verified');
    assert(Number.isInteger(verified.contractProofsVerified) && verified.contractProofsVerified >= 1);
    const verifiedTx = tx.wellFormed(chain, strictness, new Date());
    const t = BigInt(Math.floor(Date.now() / 1000));
    const [next, applied] = chain.apply(verifiedTx, new ledger.TransactionContext(chain,
      { secondsSinceEpoch: t, secondsSinceEpochErr: 0, parentBlockHash: zero, lastBlockTime: t }));
    assert.equal(applied.type, 'success'); chain = next; state = chain.index(address);
  };
  stage = 'initialize';
  const absentBeforeSeed = checkedCall({ loaded, entrypoint: debit.sourceName,
    arguments: [keyArg, u('0')] });
  const emptyLedger = snapshot();
  await refusal('missing-key-before-seed', async () => {
    await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zero, circuitId: absentBeforeSeed.entry.compactName,
      args: absentBeforeSeed.args, initialContractState: compact.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: { secret } }, zero);
  }, emptyLedger);
  await proveApply(makeCall(init, mapping.values.initial), secret, BigInt(mapping.values.initial));
  const presentRead = makeCall(read);
  const absentDebit = checkedCall({ loaded, entrypoint: debit.sourceName, arguments: [wrongKeyArg, u('0')] });
  const absentState = snapshot();
  await refusal('missing-authorized-key', async () => {
    await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zero, circuitId: absentDebit.entry.compactName,
      args: absentDebit.args, initialContractState: compact.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: { secret: wrong } }, zero);
  }, absentState);
  const underflow = checkedCall({ loaded, entrypoint: debit.sourceName, arguments: [keyArg, u((BigInt(mapping.values.initial) + 1n).toString())] });
  const underflowState = snapshot();
  await refusal('underflow', async () => {
    await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zero, circuitId: underflow.entry.compactName,
      args: underflow.args, initialContractState: compact.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: { secret } }, zero);
  }, underflowState);
  const wrongState = snapshot();
  await refusal('wrong-witness', async () => {
    await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zero, circuitId: debit.compactName,
      args: checkedCall({ loaded, entrypoint: debit.sourceName, arguments: [keyArg, u('1')] }).args,
      initialContractState: compact.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: { secret: wrong } }, zero);
  }, wrongState);
  stage = 'authorized-debit';
  await proveApply(checkedCall({ loaded, entrypoint: debit.sourceName, arguments: [keyArg, u('5')] }), secret, 171200n);
  stage = 'readback';
  await proveApply(presentRead, secret, 171200n);
  process.stdout.write(JSON.stringify({ format: 'cabol-midnight-map-private-sdk-cycle', version: 1,
    capability: cap.id, selectedEntries: [init.sourceName, debit.sourceName, read.sourceName],
    packageDigest: loaded.packageDigest,
    acceptedCalls: 3, nativeStrictVerifications: 3,
    nativeVerifier: { ledgerVersion: verifierVersion.ledgerVersion, sourceRevision: verifierVersion.sourceRevision },
    sdkVersions,
    refusals: { wrongWitness: true, missingAuthorizedKeyBeforeSeed: true,
      missingAuthorizedKeyAfterSeed: true, underflow: true },
    finalBalance: '171200', proofVerified: true, chainSubmitted: false }) + '\n');
  secret.fill(0); wrong.fill(0);
  hook.deregister();
} catch (error) {
  const code = typeof error?.code === 'string' && /^[a-z][a-z0-9-]{0,80}$/.test(error.code) ? error.code : 'scenario-failed';
  process.stderr.write(JSON.stringify({ format: 'cabol-midnight-map-private-sdk-cycle-error', stage, code }) + '\n');
  process.exitCode = 1;
  hook.deregister();
}
