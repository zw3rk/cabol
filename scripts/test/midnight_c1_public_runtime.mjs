#!/usr/bin/env node
// Authentic ordinary C1 map path: checked bundle -> pinned SDK proofs ->
// strict local ledger -> ordinary runtime read() over its SDK ContractState.
// All SDK output and execution details stay private; stdout is an allowlist.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { isDeepStrictEqual } from 'node:util';

const [bundleArg, runtimeArg, privateArg, checkedArg, profileArg, mode] = process.argv.slice(2);
if (![bundleArg, runtimeArg, privateArg, checkedArg, profileArg].every(Boolean)) {
  process.stderr.write('usage: midnight_c1_public_runtime.mjs BUNDLE RUNTIME PRIVATE-DIR CHECKED-JSON PROFILE\n');
  process.exit(2);
}
// Atomic publication exposes a symlink; the validator binds its physical generation.
const bundle = fs.realpathSync(bundleArg), runtimeRoot = path.resolve(runtimeArg);
const privateDir = path.resolve(privateArg);
const checked = JSON.parse(fs.readFileSync(checkedArg, 'utf8'));
const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
const { loadCheckedContract } = await runtime('loader.mjs');
const { sdkNetworkId, RuntimeError, localTransactionError, loadProfile } = await runtime('config.mjs');

const fail = (kind) => { const e = new Error(kind); e.kind = kind; throw e; };
const safeWrite = (name, data) => {
  const target = path.join(privateDir, name);
  const fd = fs.openSync(target, 'wx', 0o600);
  try { fs.writeFileSync(fd, data); fs.fsyncSync(fd); } finally { fs.closeSync(fd); }
};
function assertInputRefusal(checkedCall, loaded, entrypoint, args) {
  try { checkedCall({ loaded, entrypoint, arguments: args }); }
  catch (error) {
    if (error?.code === 'MIDNIGHT-PRODUCT-INPUT') return;
    fail('control-not-input-refusal');
  }
  fail('control-not-refused');
}

let stage = 'load';
try {
  if ((fs.statSync(privateDir).mode & 0o777) !== 0o700) fail('private-mode');
  const validatedBundle = checked;
  if (validatedBundle?.format !== 'cabol-midnight-validated-bundle' ||
      path.resolve(validatedBundle.root) !== bundle) fail('missing-validated-package');
  if (mode === '--runtime-flag-off') {
    if (process.env.CABOL_MIDNIGHT_MAP_READS === '1') fail('runtime-flag-control-enabled');
    try { await loadCheckedContract({ validatedBundle }); }
    catch (error) {
      if (error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-INPUT') {
        process.stdout.write(JSON.stringify({ format: 'cabol-midnight-c1-runtime-gate',
          refused: true, errorCode: error.code, sdkProviderInitialized: false,
          sdkImportStarted: false }) + '\n');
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
  const sdkImporterPath = path.join(privateDir, 'sdk-importer.mjs');
  if (!fs.existsSync(path.join(privateDir, 'node_modules')))
    fs.symlinkSync(path.join(runtimeRoot, 'node_modules'), path.join(privateDir, 'node_modules'), 'dir');
  fs.writeFileSync(sdkImporterPath, 'export const sdkImport = (specifier) => import(specifier);\n', { flag: 'wx', mode: 0o600 });
  const { sdkImport } = await import(pathToFileURL(sdkImporterPath).href);
  const { checkedCall, compileContract, mapAbsencePreparationContext } = await runtime('call.mjs');
  const { prepareWitnesses } = await runtime('witnesses.mjs');
  const { createSdkProviders } = await runtime('wallet.mjs');
  const { read } = await runtime('read.mjs');
  const { assertProofConstructor } = await runtime('prove.mjs');
  const capability = validatedBundle.manifest?.mapCapability;
  const expected = { id: 'c1-map-bytes32-uint64-v1', cell: 0, keyWidth: 32, valueWidth: 8,
    circuits: [{ compactName: 'insert_and_read', queryShape: 'insert-present-read' },
      { compactName: 'read_balance', queryShape: 'present-read' }] };
  if (!isDeepStrictEqual(capability, expected)) fail('map-capability-mismatch');
  const abi = loaded.abi;
  const insertRows = abi.entries.filter((row) => row.compactName === 'insert_and_read');
  const readRows = abi.entries.filter((row) => row.compactName === 'read_balance');
  const mapCells = abi.storage.filter((row) => row.storage === 'ledger' && row.boundaryKind === 'map');
  if (insertRows.length !== 1 || readRows.length !== 1 || mapCells.length !== 1 ||
      insertRows[0].sourceName !== 'INSERT-AND-READ' || readRows[0].sourceName !== 'READ-BALANCE' ||
      mapCells[0].compactType !== 'Map<Bytes<32>, Uint<64>>') fail('c1-abi-mapping-mismatch');
  const [insertEntry, readEntry] = [insertRows[0], readRows[0]];
  const absenceContext = mapAbsencePreparationContext({ loaded, entry: readEntry });
  if (!absenceContext) fail('missing-loader-derived-absence-context');
  const mapCell = mapCells[0];
  const circuitNames = loaded.circuits.filter((row) => row.class === 'provable').map((row) => row.compactName);
  if (!expected.circuits.every((row) => circuitNames.includes(row.compactName))) fail('missing-enrolled-circuit');

  const keyHex = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
  const keyValue = { kind: 'bytes', hex: keyHex };
  const balanceValue = { kind: 'uint', decimal: '171205' };
  const insert = checkedCall({ loaded, entrypoint: insertEntry.sourceName, arguments: [keyValue, balanceValue] });
  const readCall = checkedCall({ loaded, entrypoint: readEntry.sourceName, arguments: [keyValue] });
  assertInputRefusal(checkedCall, loaded, insertEntry.sourceName, [{ kind: 'bytes', hex: '00' }, balanceValue]);
  assertInputRefusal(checkedCall, loaded, insertEntry.sourceName, [keyValue,
    { kind: 'uint', decimal: '18446744073709551616' }]);

  const witnessSetup = await prepareWitnesses({ abi, initialPrivateState: {} });
  const compiledContract = await compileContract({ loaded, witnesses: witnessSetup.witnesses });
  const [sdk, ledger, compactRuntime] = await Promise.all([
  sdkImport('@midnight-ntwrk/midnight-js-contracts'), sdkImport('@midnight-ntwrk/ledger-v8'),
    sdkImport('@midnight-ntwrk/compact-runtime'),
  ]);
  const networkId = sdkNetworkId({ profile });
  const network = await sdkImport('@midnight-ntwrk/midnight-js-network-id');
  network.setNetworkId(networkId);
  const zeroKey = '00'.repeat(32);
  let chain = ledger.LedgerState.blank(networkId);
  const strictness = new ledger.WellFormedStrictness();
  strictness.enforceBalancing = false;
  strictness.verifySignatures = false;
  strictness.verifyContractProofs = true;
  strictness.verifyNativeProofs = true;
  strictness.enforceLimits = true;
  const verifyAndApply = (tx) => {
    const now = new Date(), seconds = BigInt(Math.floor(now.getTime() / 1000));
    const verified = tx.wellFormed(chain, strictness, now);
    const context = new ledger.TransactionContext(chain, { secondsSinceEpoch: seconds,
      secondsSinceEpochErr: 0, parentBlockHash: zeroKey, lastBlockTime: seconds });
    const [next, result] = chain.apply(verified, context);
    if (result.type !== 'success') fail('ledger-apply-failed');
    chain = next;
  };
  stage = 'constructor';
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
  stage = 'empty-read';
  const empty = await readCurrent(compactRuntime.ContractState.deserialize(state.serialize()));
  if (!Array.isArray(empty.ledger) || empty.ledger.length !== 1 ||
      empty.ledger[0].sourceName !== mapCell.sourceName || empty.ledger[0].value?.kind !== 'map' ||
      !Array.isArray(empty.ledger[0].value.entries) || empty.ledger[0].value.entries.length !== 0)
    fail('initial-map-not-exactly-empty');

  const beforeAbsentRead = Buffer.from(chain.serialize());
  stage = 'absent-read-control';
  try {
    await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zeroKey,
      circuitId: readCall.entry.compactName, args: readCall.args,
      initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
    }, zeroKey);
    fail('absent-read-not-refused');
  } catch (error) {
    if (error?.kind === 'absent-read-not-refused') throw error;
    const classified = await localTransactionError(error, { preparing: true,
      preparationErrorContext: absenceContext });
    if (!(classified instanceof RuntimeError) || classified.code !== 'MIDNIGHT-PRODUCT-REJECT')
      fail('absent-read-not-compact-rejection');
  }
  if (!beforeAbsentRead.equals(Buffer.from(chain.serialize()))) fail('absent-read-mutated-state');

  const providers = await createSdkProviders({ profile, bundleRoot: loaded.root,
    zkConfigProvider: loaded.zkConfigProvider,
    walletContext: { walletProvider: {}, midnightProvider: {} }, deadlineEpochMs: Date.now() + 600000 });

  const accepted = [];
  for (const invocation of [insert, readCall]) {
    stage = `prepare-${invocation.entry.compactName}`;
    const prepared = await sdk.createUnprovenCallTxFromInitialStates(loaded.zkConfigProvider, {
      compiledContract, contractAddress: address, coinPublicKey: zeroKey,
      circuitId: invocation.entry.compactName, args: invocation.args,
      initialContractState: compactRuntime.ContractState.deserialize(state.serialize()),
      initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
      ledgerParameters: chain.parameters, initialPrivateState: structuredClone(witnessSetup.initialPrivateState),
    }, zeroKey);
    if (typeof prepared.private.result !== 'bigint' || prepared.private.result !== 171205n)
      fail(`unexpected-sdk-result-${invocation.entry.compactName}`);
    stage = `prove-${invocation.entry.compactName}`;
    const tx = await providers.proofProvider.proveTx(prepared.private.unprovenTx);
    const calls = [...(tx.intents?.values() ?? [])].flatMap((intent) => intent.actions)
      .filter((action) => action instanceof ledger.ContractCall);
    if (!calls.length || calls.some((action) => !(action.proof instanceof ledger.Proof)) ||
        !Buffer.from(tx.eraseProofs().serialize()).equals(Buffer.from(prepared.private.unprovenTx.eraseProofs().serialize())))
      fail('proof-attachment-or-binding-failed');
    stage = `verify-${invocation.entry.compactName}`;
    verifyAndApply(tx);
    accepted.push(invocation.entry.compactName);
    state = chain.index(address);
    if (!state) fail('accepted-state-missing');
  }
  stage = 'public-readback';
  const final = await readCurrent(compactRuntime.ContractState.deserialize(state.serialize()));
  const finalCells = final.ledger;
  if (!Array.isArray(finalCells) || finalCells.length !== 1 || finalCells[0].sourceName !== mapCell.sourceName)
    fail('unexpected-public-ledger-shape');
  const publicMap = finalCells[0].value;
  const entryCount = Array.isArray(publicMap?.entries) ? publicMap.entries.length : null;
  if (entryCount !== 1 || !publicMap.entries.some((row) => row.key?.hex === keyHex && row.value?.decimal === '171205'))
    fail('public-readback-mismatch');
  const report = { format: 'cabol-midnight-c1-public-runtime', version: 1,
    packageDigest: loaded.packageDigest, networkId, acceptedCalls: accepted,
    proofCount: accepted.length, localLedgerVerified: true, emptyStateRead: true,
    publicReadback: true, publicCellCount: finalCells.length, publicMapEntryCount: entryCount,
    readbackProvenance: 'strict-local-sdk-ledger-state', chainSubmitted: false };
  safeWrite('runtime-result.json', JSON.stringify(report) + '\n');
  process.stdout.write(JSON.stringify(report) + '\n');
} catch (error) {
  // Code locations identify an API/setup boundary without exposing SDK messages.
  const locations = String(error?.stack ?? '').split('\n')
    .filter((line) => /^\s+at\s/.test(line))
    .flatMap((line) => {
      const match = line.match(/\/([A-Za-z0-9_.-]+\.m?js):(\d+):(\d+)/);
      return match ? [{ file: match[1], line: Number(match[2]), column: Number(match[3]) }] : [];
    }).slice(0, 5);
  safeWrite('runtime-error-locations.json', JSON.stringify({ stage, locations }) + '\n');
  process.stderr.write(`midnight_c1_public_runtime: failed stage=${stage} kind=${error?.kind ?? error?.code ?? 'unknown'}\n`);
  process.exitCode = 1;
}
