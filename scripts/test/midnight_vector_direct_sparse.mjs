#!/usr/bin/env node
// Check the generated Contract's direct SDK argument gate, outside product checkedCall.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const [bundle, runtimeRoot] = process.argv.slice(2);
if (!bundle || !runtimeRoot || process.argv.length !== 4)
  throw new Error('usage: midnight_vector_direct_sparse.mjs BUNDLE RUNTIME-ROOT');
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
  const refused = [];
  for (const [label, value] of malformed) {
    let typeRefusal = false;
    try { contract.circuits.set_first(context, value); }
    catch (error) {
      typeRefusal = error instanceof RT.CompactError &&
        error.message.startsWith('type error: set_first argument 1 ');
    }
    if (!typeRefusal) throw new Error(`direct generated SDK argument ${label} escaped type gate`);
    refused.push(label);
  }
  const accepted = contract.circuits.set_first(context, [7n, 99n]);
  if (accepted.result !== 7n) throw new Error('valid pair returned wrong selected value');
  process.stdout.write(JSON.stringify({ format: 'cabol-midnight-vector-direct-sparse-probe',
    refusedAtTypeGate: refused, validPairResult: String(accepted.result) }) + '\n');
} finally {
  fs.rmSync(temporary, { recursive: true, force: true });
}
