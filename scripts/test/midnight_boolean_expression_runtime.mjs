// Source-produced production executors; no reconstructed execution results.
// Arguments: cases.json runtime-root. Tests both initial states and both inputs.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
const [casesPath, runtimeRoot] = process.argv.slice(2);
if (!casesPath || !runtimeRoot || process.argv.length !== 4) throw new Error('usage: midnight_boolean_expression_runtime.mjs CASES.JSON RUNTIME-ROOT');
const modules = path.join(path.resolve(runtimeRoot), 'node_modules');
const require = createRequire(path.join(modules, 'boolean-probe.cjs'));
assert.equal(JSON.parse(fs.readFileSync(path.join(modules, '@midnight-ntwrk/compact-runtime/package.json'), 'utf8')).version, '0.16.0');
assert.equal(JSON.parse(fs.readFileSync(path.join(modules, '@midnight-ntwrk/ledger-v8/package.json'), 'utf8')).version, '8.1.2');
const RT = require('@midnight-ntwrk/compact-runtime');
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-boolean-expressions-'));
try {
  fs.symlinkSync(modules, path.join(temporary, 'node_modules'), 'dir');
  const outcomes = [];
  for (const row of JSON.parse(fs.readFileSync(casesPath, 'utf8'))) {
    const target = path.join(temporary, `${row.name}.mjs`);
    fs.copyFileSync(row.module, target);
    const { Contract, ledger } = await import(pathToFileURL(target).href);
    for (const proposed of [false, true]) {
      const contract = new Contract({});
      const initial = contract.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
      const context = RT.createCircuitContext(RT.dummyContractAddress(), new Uint8Array(32).fill(7), initial.currentContractState.data, {});
      const state = () => ledger(context.currentQueryContext.state).accepting;
      assert.equal(state(), row.initial);
      const reject = row.kind === 'not-and' ? (!row.initial && proposed)
        : row.kind === 'or' ? (row.initial || proposed)
        : row.kind === 'literal-false' ? !row.initial
        : row.kind === 'literal-true' ? row.initial
        : row.kind === 'repeated' ? (!row.initial && (proposed || row.initial))
        : row.kind === 'repeated-twice' ? !row.initial
        : (row.initial === proposed);
      if (reject) {
        assert.throws(() => contract.circuits.transition(context, proposed), /STATE IS UNCHANGED/);
        assert.equal(state(), row.initial, 'rejected Boolean guard preserves state');
      } else {
        const output = contract.circuits.transition(context, proposed);
        assert.deepEqual(output.result, []);
        assert.equal(state(), proposed);
        assert.equal(output.proofData.publicTranscript.filter(op => op?.push?.storage === true).length, 1);
      }
      outcomes.push({ name: row.name, initial: row.initial, proposed, accepted: !reject, after: state() });
    }
  }
  assert.equal(outcomes.length, 32);
  console.log(JSON.stringify({ outcomes, proofVerified: 'not-requested' }));
} finally { fs.rmSync(temporary, { recursive: true, force: true }); }
