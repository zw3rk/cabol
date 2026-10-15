#!/usr/bin/env node
// Observe actual SDK query programs inside one generated C4 executor call.
// An old runner emits one map insert before target overflow; a preflight
// runner must emit two reads and zero inserts before the assertion.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const [bundle, runtimeRoot] = process.argv.slice(2);
if (!bundle || !runtimeRoot || process.argv.length !== 4) {
  process.stderr.write('usage: midnight_transfer_preflight_probe.mjs BUNDLE RUNTIME-ROOT\n');
  process.exit(2);
}
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-transfer-preflight-'));
try {
  const modules = path.join(fs.realpathSync(runtimeRoot), 'node_modules');
  const RT = createRequire(path.join(modules, 'probe.cjs'))('@midnight-ntwrk/compact-runtime');
  fs.symlinkSync(modules, path.join(temporary, 'node_modules'), 'dir');
  const target = path.join(temporary, 'contract.mjs');
  fs.copyFileSync(path.join(fs.realpathSync(bundle), 'contract/index.js'), target);
  const { Contract, ledger } = await import(pathToFileURL(target).href);
  const contract = new Contract({});
  const initial = contract.initialState({ initialPrivateState: {},
    initialZswapLocalState: RT.emptyZswapLocalState() });
  const coin = new Uint8Array(32);
  let context = RT.createCircuitContext(RT.dummyContractAddress(), coin,
    initial.currentContractState.data, {});
  const source = Uint8Array.from({ length: 32 }, () => 1);
  const targetKey = Uint8Array.from({ length: 32 }, () => 2);
  context = contract.circuits.seed_account(context, source, 10n).context;
  context = contract.circuits.seed_account(context, targetKey, 18446744073709551615n).context;
  const balances = () => [...ledger(context.currentQueryContext.state).balances]
    .map(([key, value]) => [Buffer.from(key).toString('hex'), value.toString()])
    .sort(([a], [b]) => a.localeCompare(b));
  const before = JSON.stringify(balances());
  const prototype = RT.QueryContext?.prototype;
  const original = prototype?.query;
  if (typeof original !== 'function') throw new Error('SDK QueryContext.query unavailable');
  let reads = 0, inserts = 0;
  prototype.query = function(program, ...rest) {
    if (program.some((op) => op && typeof op === 'object' && Object.hasOwn(op, 'ins')))
      inserts += 1;
    else reads += 1;
    return original.call(this, program, ...rest);
  };
  let refused = false;
  try {
    try { contract.circuits.transfer(context, source, targetKey, 1n); }
    catch (error) {
      refused = error instanceof RT.CompactError &&
        error.message.startsWith('failed assert: ');
    }
  } finally { prototype.query = original; }
  const unchanged = JSON.stringify(balances()) === before;
  const preflight = refused && reads === 2 && inserts === 0 && unchanged;
  process.stdout.write(JSON.stringify({ format: 'cabol-midnight-transfer-preflight-probe',
    refused, readQueries: reads, insertQueries: inserts, callerContextUnchanged: unchanged,
    noWriteBeforeRefusal: preflight }) + '\n');
  if (!preflight) process.exitCode = 1;
} finally {
  fs.rmSync(temporary, { recursive: true, force: true });
}
