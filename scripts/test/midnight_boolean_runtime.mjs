// Exercise the produced executor with the pinned real SDK, without wallet,
// proof-server or chain activity. Arguments: bundle-or-module runtime-root.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const [input, runtimeRoot, rejectMessage = 'STATE IS UNCHANGED'] = process.argv.slice(2);
if (!input || !runtimeRoot || process.argv.length < 4 || process.argv.length > 5) {
  throw new Error('usage: midnight_boolean_runtime.mjs BUNDLE-OR-MODULE RUNTIME-ROOT [REJECT-MESSAGE]');
}
const nodeModules = path.join(path.resolve(runtimeRoot), 'node_modules');
const require = createRequire(path.join(nodeModules, 'runtime-probe.cjs'));
const runtimePackage = JSON.parse(fs.readFileSync(path.join(nodeModules, '@midnight-ntwrk/compact-runtime/package.json'), 'utf8'));
const ledgerPackage = JSON.parse(fs.readFileSync(path.join(nodeModules, '@midnight-ntwrk/ledger-v8/package.json'), 'utf8'));
assert.equal(runtimePackage.version, '0.16.0');
assert.equal(ledgerPackage.version, '8.1.2');
const RT = require('@midnight-ntwrk/compact-runtime');
const modulePath = fs.statSync(input).isDirectory() ? path.join(input, 'contract/index.js') : input;
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-boolean-runtime-'));
try {
  fs.symlinkSync(nodeModules, path.join(temporary, 'node_modules'), 'dir');
  const target = path.join(temporary, 'contract.mjs');
  fs.copyFileSync(modulePath, target);
  const { Contract, ledger } = await import(pathToFileURL(target).href);
  const contract = new Contract({});
  const initial = contract.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
  const coin = new Uint8Array(32).fill(7);
  let context = RT.createCircuitContext(RT.dummyContractAddress(), coin, initial.currentContractState.data, {});
  const read = () => ledger(context.currentQueryContext.state).accepting;
  assert.equal(read(), false);
  const outcomes = [];
  for (const proposed of [false, true, true, false]) {
    const before = read();
    if (before === proposed) {
      assert.throws(() => contract.circuits.transition(context, proposed), error =>
        error instanceof RT.CompactError && error.message.includes(rejectMessage));
      assert.equal(read(), before, 'rejected call must leave ledger state unchanged');
      outcomes.push({ before, proposed, accepted: false, after: read() });
    } else {
      const output = contract.circuits.transition(context, proposed);
      assert.deepEqual(output.result, [], 'accepted transition returns unit');
      context = output.context;
      assert.equal(read(), proposed, 'accepted transition writes proposed state');
      const writes = output.proofData.publicTranscript.filter(op => op?.push?.storage === true);
      assert.equal(writes.length, 1, 'accepted transition publishes one Cell write');
      outcomes.push({ before, proposed, accepted: true, after: read(), publicWrites: writes.length });
    }
  }
  console.log(JSON.stringify({ runtime: runtimePackage.version, ledger: ledgerPackage.version, outcomes, proofVerified: 'not-requested' }));
} finally {
  fs.rmSync(temporary, { recursive: true, force: true });
}
