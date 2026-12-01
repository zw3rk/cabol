#!/usr/bin/env node
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Inspect only fresh qualification evidence, never replace the public prover.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { registerHooks } from 'node:module';
import { pathToFileURL } from 'node:url';

const [operation, runtimeRoot, privateDir, profilePath] = process.argv.slice(2);
assert(['prepare', 'inspect'].includes(operation));
const anchor = pathToFileURL(path.join(runtimeRoot, 'node_modules/offline-probe.mjs')).href;
const hook = registerHooks({ resolve(specifier, context, next) {
  if (specifier === '@midnight-ntwrk/compact-runtime' ||
      (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
    return next(specifier, { ...context, parentURL: anchor });
  return next(specifier, context);
} });
try {
  const compact = await import('@midnight-ntwrk/compact-runtime');
  const file = (name) => path.join(privateDir, name);
  if (operation === 'prepare') {
    const { owner } = JSON.parse(fs.readFileSync(file('secrets.json'), 'utf8'));
    const byte10 = new compact.CompactTypeBytes(10), byte32 = new compact.CompactTypeBytes(32);
    const pair = {
      alignment: () => [...byte10.alignment(), ...byte32.alignment()],
      toValue: ([a, b]) => [...byte10.toValue(a), ...byte32.toValue(b)],
      fromValue: (value) => [byte10.fromValue(value), byte32.fromValue(value)],
    };
    const key = compact.persistentHash(pair, [new TextEncoder().encode('bboard:pk:'),
      Uint8Array.from(Buffer.from(owner, 'hex'))]);
    // The derived owner key is public. The witness remains in the private file.
    process.stdout.write(JSON.stringify({ key: Buffer.from(key).toString('hex') }) + '\n');
  } else {
    const load = (name) => JSON.parse(fs.readFileSync(file(name), 'utf8'));
    const attestation = load('prove.stdout.log');
    const expected = load('expected.json'), scenarios = load('scenarios.json');
    const manifest = JSON.parse(fs.readFileSync(file('bundle/manifest.json'), 'utf8'));
    const abi = JSON.parse(fs.readFileSync(file('bundle/contract.midnight-abi.json'), 'utf8')).declarationAbi;
    assert.equal(attestation?.format, 'cabol-midnight-proof-attestation');
    assert.equal(attestation.proofVerified, true);
    assert.equal(attestation.scenarioCount, 1);
    assert.equal(attestation.proofCount, expected.calls.length);
    assert.equal(attestation.nativeVerifier?.proofVerifying, true);
    assert.equal(attestation.nativeVerifier?.verifiedCallCount, expected.calls.length);
    const { createHash } = await import('node:crypto');
    const packageDigest = createHash('sha256').update(fs.readFileSync(file('bundle/manifest.json'))).digest('hex');
    assert.equal(attestation.packageDigest, packageDigest);
    assert.equal(manifest.mapCapability?.id ?? null, expected.capability);
    const runtime = (name) => import(pathToFileURL(path.join(runtimeRoot, name)).href);
    const { createPrivateStore } = await runtime('private-state.mjs');
    const { readSecret } = await runtime('config.mjs');
    const profile = JSON.parse(fs.readFileSync(profilePath, 'utf8'));
    const store = await createPrivateStore({ stateDirectory: file('state/proof-evidence'),
      networkId: profile.networkId, accountId: 'proof-check',
      passwordProvider: () => readSecret({ path: profile.wallet.passwordFile }) });
    const evidence = await store.getRecovery({ contractAddress: packageDigest,
      privateStateId: attestation.evidenceRef, operationId: attestation.evidenceRef });
    assert.equal(evidence.packageDigest, packageDigest);
    assert.deepEqual(evidence.scenarios, scenarios);
    assert.equal(evidence.proofs.length, expected.calls.length);
    assert.equal(evidence.executions.length, 1);
    const calls = evidence.executions[0].calls;
    assert.equal(calls.length, expected.calls.length);
    const uint64 = new compact.CompactTypeUnsignedInteger((1n << 64n) - 1n, 8);
    let readbacks = 0;
    for (const [index, wanted] of expected.calls.entries()) {
      const entry = abi.entries.filter((row) => row.sourceName === wanted.entrypoint);
      assert.equal(entry.length, 1);
      assert.equal(calls[index].circuitId, entry[0].compactName);
      assert.equal(entry[0].returnType, 'Uint<64>');
      const output = structuredClone(calls[index].output.value);
      assert.equal(uint64.fromValue(output).toString(), wanted.result);
      assert.equal(output.length, 0, 'decode the complete scalar result');
      assert(evidence.proofs[index] instanceof Uint8Array && evidence.proofs[index].length > 0);
      if (wanted.readback) readbacks++;
    }
    assert(readbacks > 0, 'every installed scenario must include an actual ledger read circuit');
    // No arguments, result values, witnesses or proof bytes leave encrypted evidence.
    process.stdout.write(JSON.stringify({ format: 'cabol-midnight-installed-evidence', version: 1,
      packageDigest, nativeVerifiedCalls: calls.length, checkedResults: calls.length,
      ledgerReadbackCalls: readbacks, encryptedEvidence: true }) + '\n');
  }
} finally { hook.deregister(); }
