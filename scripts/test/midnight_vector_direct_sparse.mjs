#!/usr/bin/env node
// Check the generated Contract's direct SDK argument gate, outside product checkedCall.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const [bundle, runtimeRoot, sourceName = 'SET-FIRST'] = process.argv.slice(2);
if (!bundle || !runtimeRoot || ![4, 5].includes(process.argv.length))
  throw new Error('usage: midnight_vector_direct_sparse.mjs BUNDLE RUNTIME-ROOT [SOURCE-ENTRY]');
const abi = JSON.parse(fs.readFileSync(path.join(bundle, 'contract.midnight-abi.json'), 'utf8'));
const entries = abi.declarationAbi.entries.filter((entry) => entry.sourceName === sourceName);
if (entries.length !== 1) throw new Error('vector entry must resolve exactly once in actual ABI');
const circuit = entries[0].compactName;
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-vector-direct-'));
try {
  const modules = path.join(fs.realpathSync(runtimeRoot), 'node_modules');
  const RT = createRequire(path.join(modules, 'probe.cjs'))('@midnight-ntwrk/compact-runtime');
  fs.symlinkSync(modules, path.join(temporary, 'node_modules'), 'dir');
  const target = path.join(temporary, 'contract.mjs');
  fs.copyFileSync(path.join(fs.realpathSync(bundle), 'contract/index.js'), target);
  const { Contract } = await import(pathToFileURL(target).href);
  const contract = new Contract({});
  const initial = contract.initialState({ initialPrivateState: {},
    initialZswapLocalState: RT.emptyZswapLocalState() });
  const context = RT.createCircuitContext(RT.dummyContractAddress(), new Uint8Array(32),
    initial.currentContractState.data, {});
  const malformed = [
    ['first-hole', Object.assign(new Array(2), { 1: 2n })],
    ['second-hole', Object.assign(new Array(2), { 0: 1n })],
    ['explicit-undefined', [1n, undefined]],
  ];
  // Keep the original sparse-array report stable for existing replay users;
  // the broader type/cardinality controls are reported separately.
  const boundary = [
    ['length-zero', []], ['length-one', [1n]], ['length-three', [1n, 2n, 3n]],
    ['negative', [-1n, 0n]], ['overflow', [1n << 64n, 0n]],
    ['number', [9007199254740992, 0n]], ['wrong-element', ['1', 0n]],
  ];
  const refused = [];
  const boundaryRefusals = [];
  for (const [label, value] of [...malformed, ...boundary]) {
    let typeRefusal = false;
    try { contract.circuits[circuit](context, value); }
    catch (error) {
      typeRefusal = error instanceof RT.CompactError &&
        error.message.startsWith(`type error: ${circuit} argument 1 `);
    }
    if (!typeRefusal) throw new Error(`direct generated SDK argument ${label} escaped type gate`);
    (malformed.some(([name]) => name === label) ? refused : boundaryRefusals).push(label);
  }
  const accepted = contract.circuits[circuit](context, [7n, 99n]);
  if (accepted.result !== 7n) throw new Error('valid pair returned wrong selected value');
  process.stdout.write(JSON.stringify({ format: 'cabol-midnight-vector-direct-sparse-probe',
    refusedAtTypeGate: refused, boundaryRefusals,
    validPairResult: String(accepted.result) }) + '\n');
} finally {
  fs.rmSync(temporary, { recursive: true, force: true });
}
