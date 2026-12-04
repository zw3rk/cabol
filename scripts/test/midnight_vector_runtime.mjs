#!/usr/bin/env node
// Exercise fixed Uint64 pairs through the production proof session. The next
// read is prepared from the session's actual accepted ledger, never rebuilt.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const [bundle, runtimeRoot, privateDir, checkedPath, profilePath] = process.argv.slice(2);
if (!bundle || !runtimeRoot || !privateDir || !checkedPath || !profilePath || process.argv.length !== 7)
  throw new Error('usage: midnight_vector_runtime.mjs BUNDLE RUNTIME PRIVATE CHECKED PROFILE');
const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
let stage = 'load';
try {
  if ((fs.statSync(privateDir).mode & 0o777) !== 0o700) throw new Error('private directory mode');
  const { loadCheckedContract } = await runtime('loader.mjs');
  const { loadProfile, RuntimeError } = await runtime('config.mjs');
  const { checkedCall } = await runtime('call.mjs');
  const { prepareWitnesses } = await runtime('witnesses.mjs');
  const { createSdkProviders } = await runtime('wallet.mjs');
  const { createProofSession } = await runtime('prove.mjs');
  const validatedBundle = JSON.parse(fs.readFileSync(checkedPath, 'utf8'));
  const loaded = await loadCheckedContract({ validatedBundle });
  const profile = await loadProfile({ stateDirectory: privateDir, profilePath, requireWallet: false });
  const entry = (name) => {
    const rows = loaded.abi.entries.filter((item) => item.sourceName === name);
    if (rows.length !== 1) throw new Error('entry mapping');
    return rows[0];
  };
  const first = entry('SET-FIRST'), second = entry('SET-SECOND'), read = entry('READ-COUNTER');
  const directReturn = entry('SET-FIRST-DIRECT-RETURN');
  const ledgerReturn = entry('SET-FIRST-RETURN-LEDGER');
  if (loaded.mapCapability !== null || loaded.abi.witnessCallbacks.length !== 0 ||
      loaded.abi.entries.length !== 5 || read.publicArgs.length !== 0 ||
      [first, second, directReturn, ledgerReturn].some((row) => row.publicArgs.length !== 1 ||
        row.publicArgs[0].compactType !== 'Vector<Uint<64>>' || row.publicArgs[0].occursCount !== 2))
    throw new Error('vector package boundary');
  const uint = (value) => ({ kind: 'uint', decimal: value });
  const pair = (...values) => ({ kind: 'vector', items: values.map(uint) });
  let providersCreated = false;
  const refused = [];
  // These are real production checkedCall failures, before the proving
  // provider exists. Bad values must not reach a witness or SDK transaction.
  for (const [label, value] of [
    ['length-zero', pair()], ['length-one', pair('1')], ['length-three', pair('1', '2', '3')],
    ['negative', pair('-1', '0')], ['overflow', pair('18446744073709551616', '0')],
    ['unsafe-number', { kind: 'vector', items: [uint(9007199254740992), uint('0')] }],
    ['wrong-element', { kind: 'vector', items: [{ kind: 'field', decimal: '1' }, uint('0')] }],
    ['extra-field', { ...pair('1', '2'), ignored: true }],
  ]) {
    let rejected = false;
    try { checkedCall({ loaded, entrypoint: first.sourceName, arguments: [value] }); }
    catch (error) { rejected = error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-INPUT'; }
    if (!rejected || providersCreated) throw new Error(`argument refusal ${label}`);
    refused.push(label);
  }
  stage = 'providers';
  const providers = await createSdkProviders({ profile, bundleRoot: loaded.root,
    zkConfigProvider: loaded.zkConfigProvider, walletContext: { walletProvider: {}, midnightProvider: {} },
    deadlineEpochMs: Date.now() + 180000 });
  providersCreated = true;
  const witnesses = await prepareWitnesses({ abi: loaded.abi, initialPrivateState: {} });
  const session = await createProofSession({ loaded, witnesses: witnesses.witnesses,
    initialPrivateState: witnesses.initialPrivateState, providers, profile });
  const accepted = [], verifications = [];
  const accept = async (selected, values, expected) => {
    stage = `prepare-${selected.sourceName}-${accepted.length}`;
    const invocation = checkedCall({ loaded, entrypoint: selected.sourceName,
      arguments: values === null ? [] : [pair(...values)] });
    const prepared = await session.prepare(invocation);
    if (prepared.private.result !== BigInt(expected)) throw new Error('wrong selected/read value');
    stage = `prove-${selected.sourceName}-${accepted.length}`;
    const transaction = await providers.proofProvider.proveTx(prepared.private.unprovenTx);
    stage = `verify-${selected.sourceName}-${accepted.length}`;
    const verified = await session.accept({ prepared, transaction });
    if (verified.proofVerifying !== true || verified.verifiedContractCalls !== 1)
      throw new Error('native verification missing');
    verifications.push(verified);
    accepted.push({ entry: selected.sourceName, result: String(expected) });
  };
  await accept(read, null, '0');
  await accept(first, ['7', '99'], '7');
  await accept(read, null, '7');
  await accept(second, ['13', '99'], '99');
  await accept(read, null, '99');
  await accept(directReturn, ['23', '91'], '23');
  await accept(read, null, '23');
  await accept(ledgerReturn, ['31', '91'], '31');
  await accept(read, null, '31');
  await accept(first, ['18446744073709551615', '0'], '18446744073709551615');
  await accept(read, null, '18446744073709551615');
  await accept(second, ['18446744073709551615', '0'], '0');
  await accept(read, null, '0');
  const report = { format: 'cabol-midnight-fixed-vector-sdk-cycle', version: 1,
    packageDigest: loaded.packageDigest, vectorType: 'Vector<Uint<64>>', length: 2,
    accepted, proofCount: accepted.length, nativeVerifiedCalls: verifications.length,
    nativeVerifier: verifications[0], argumentRefusals: refused,
    malformedArgumentsRefusedBeforeProviders: true,
    readbackProvenance: 'production proof session accepted ledger; genuine read circuit',
    chainSubmitted: false };
  fs.writeFileSync(path.join(privateDir, 'vector-runtime-result.json'), JSON.stringify(report) + '\n',
    { flag: 'wx', mode: 0o600 });
  process.stdout.write(JSON.stringify(report) + '\n');
} catch (error) {
  fs.writeFileSync(path.join(privateDir, 'vector-runtime-error.json'),
    JSON.stringify({ stage, name: error?.name, code: error?.code,
      message: error?.message, stack: error?.stack }) + '\n', { flag: 'wx', mode: 0o600 });
  process.stderr.write(`midnight_vector_runtime: failed stage=${stage} code=${error?.code ?? error?.name ?? 'unknown'}\n`);
  process.exitCode = 1;
}
