// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, realpathSync, writeFileSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';
import { createApplyRecorder } from '../../../scripts/test/midnight_wallet_apply_metrics.mjs';
import { PINNED_RUNTIME } from '../../../scripts/test/midnight_wallet_pipeline_metrics.mjs';

const cases = [
  { name: 'zero', expression: '0', value: 0, valid: true },
  { name: 'positive', expression: '2', value: 2, valid: true },
  { name: 'bounded maximum', expression: 'Number.MAX_SAFE_INTEGER', value: Number.MAX_SAFE_INTEGER, valid: true },
  { name: 'NaN', expression: 'NaN', value: NaN },
  { name: 'Infinity', expression: 'Infinity', value: Infinity },
  { name: 'negative', expression: '-1', value: -1 },
  { name: 'unsafe', expression: 'Number.MAX_SAFE_INTEGER + 1', value: Number.MAX_SAFE_INTEGER + 1 },
  { name: 'thrown', expression: '(() => { throw Error("private mock clock"); })()', throws: true },
];
const fixed = /^Error: Wallet apply measurement failed$/;

for (const scenario of cases) test(`final-only ${scenario.name} clock preserves numeric schema and exact-once cleanup`, async () => {
  const rows = [];
  let reads = 0, closes = 0;
  const recorder = createApplyRecorder({ sourceHashes: [], sink: { write: row => rows.push(row), close() { closes++; } },
    now() {
      if (++reads !== 3) return 0;
      if (scenario.throws) throw Error('private mock clock');
      return scenario.value;
    } });
  if (scenario.valid) {
    recorder.dispose({ complete: true }); recorder.assertHealthy();
    assert.deepEqual(rows.at(-1), { type: 'apply-terminal', elapsedMs: scenario.value,
      complete: 0, provisional: 1, completionAuthority: 'cli' });
  } else {
    assert.throws(() => recorder.dispose({ complete: true }), fixed);
    await assert.rejects(recorder.failure, fixed); assert.throws(recorder.assertHealthy, fixed);
    assert.equal(rows.some(row => row.type === 'apply-terminal'), false);
  }
  assert.equal(reads, 3); assert.equal(closes, 1);
  assert.equal(rows.filter(row => row.type === 'apply-sample').length, 1);
  for (const row of rows) if ('elapsedMs' in row)
    assert.ok(Number.isFinite(row.elapsedMs) && row.elapsedMs >= 0 && row.elapsedMs <= Number.MAX_SAFE_INTEGER);
  const count = rows.length;
  recorder.dispose({ complete: true }); recorder.sample(5); recorder.observe(0, 1, 5);
  assert.equal(rows.length, count); assert.equal(closes, 1); assert.equal(reads, 3);
  assert.ok(!JSON.stringify(rows).includes('private mock clock'));
});

test('mock CLI commits only valid final clocks after closing the apply sink exactly once', () => {
  const dir = realpathSync(mkdtempSync(join(tmpdir(), 'apply-terminal-clock-')));
  const helper = new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs', import.meta.url);
  const pipeline = new URL('../../../scripts/test/midnight_wallet_pipeline_metrics.mjs', import.meta.url);
  const apply = new URL('../../../scripts/test/midnight_wallet_apply_metrics.mjs', import.meta.url);
  const base = pathToFileURL(PINNED_RUNTIME + '/share/cabol/midnight/').href;
  const fixtures = {
    [base + 'config.mjs']: 'export async function loadProfile(){return {};}',
    [base + 'loader.mjs']: 'export function installRuntimeResolver(){}',
    [base + 'wallet.mjs']: 'export async function createWalletContext(){return{async close(){}};}',
  };
  try {
    for (const [index, scenario] of cases.entries()) {
      const metrics = join(dir, `${index}-base`), outer = join(dir, `${index}-pipeline`), inner = join(dir, `${index}-apply`);
      const cleanup = join(dir, `${index}-close`), loader = join(dir, `${index}-loader.mjs`);
      writeFileSync(loader, `import {registerHooks} from 'node:module';
        const fixtures=${JSON.stringify(fixtures)};
        registerHooks({load(url,context,next){
          if(url in fixtures)return{format:'module',shortCircuit:true,source:fixtures[url]};
          if(url.includes('/node_modules/'))throw Error('SDK imports prohibited');
          const result=next(url,context);let source=String(result.source);
          if(url===${JSON.stringify(apply.href)}) {
            source=source.replace('now = () => performance.now()', 'now = terminalClock');
            source+=';let clockReads=0;function terminalClock(){return ++clockReads===4?(${scenario.expression}):0;}';
          } else if(url===${JSON.stringify(pipeline.href)}) {
            source=source.replace('register = registerHooks', 'register = () => ({deregister(){}})')
              .replace('importModule = url => import(url)', 'importModule = async () => pipelineLoaded(mockImports++)');
            source+=';let mockImports=0;';
          } else if(url===${JSON.stringify(helper.href)}) {
            source=source.replace('applySink = openMetricsSink(options.applyMetricsPath)', 'applySink = trackClose(openMetricsSink(options.applyMetricsPath))');
            source+=${JSON.stringify(`
              import {appendFileSync} from 'node:fs';
              function trackClose(sink){return{write:row=>sink.write(row),close(){appendFileSync(${JSON.stringify(cleanup)},'close\\n');sink.close();}};}
            `)};
          } else return result;
          return{...result,source};
        }});`);
      const child = spawnSync(process.execPath, ['--import', loader, helper.pathname, PINNED_RUNTIME, '/mock', '180',
        '--metrics', metrics, '--pipeline-metrics', outer, '--apply-metrics', inner], { encoding: 'utf8', timeout: 5000, env: {} });
      assert.equal(child.status, scenario.valid ? 0 : 1, scenario.name);
      assert.equal(child.stderr, '');
      assert.deepEqual(JSON.parse(child.stdout), { format: 'cabol-wallet-sync-observation', version: 1,
        complete: !!scenario.valid, code: scenario.valid ? 'COMPLETE' : 'MEASUREMENT_FAILED' }, scenario.name);
      assert.equal(readFileSync(cleanup, 'utf8'), 'close\n');
      const rows = readFileSync(inner, 'utf8').trim().split('\n').map(JSON.parse);
      assert.equal(rows.filter(row => row.type === 'apply-sample').length, 2, 'both pre-terminal samples stay valid');
      const terminals = rows.filter(row => row.type === 'apply-terminal');
      assert.equal(terminals.length, scenario.valid ? 1 : 0, scenario.name);
      if (scenario.valid) assert.deepEqual(terminals[0], { type: 'apply-terminal', elapsedMs: scenario.value,
        complete: 0, provisional: 1, completionAuthority: 'cli' });
      for (const row of rows) if ('elapsedMs' in row)
        assert.ok(Number.isFinite(row.elapsedMs) && row.elapsedMs >= 0 && row.elapsedMs <= Number.MAX_SAFE_INTEGER);
      assert.ok(!JSON.stringify(rows).includes('private mock clock'));
    }
  } finally { rmSync(dir, { recursive: true, force: true }); }
});
