// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, realpathSync, writeFileSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
import { createRecorder, runMeasurement } from '../../../scripts/test/midnight_wallet_sync_metrics.mjs';
import { createPipelineRecorder, preparePipeline, pipelineLoaded, PINNED_RUNTIME } from '../../../scripts/test/midnight_wallet_pipeline_metrics.mjs';

const SECRET = 'private_fixture_must_not_escape';
const modes = ['success', 'base-sample', 'base-terminal', 'base-close', 'pipeline-sample', 'pipeline-final-sample', 'pipeline-terminal', 'pipeline-close'];
function assertProvisional(rows) {
  assert.equal(rows[0].completionAuthority, 'cli');
  for (const row of rows.filter(r => r.type.endsWith('terminal'))) {
    assert.equal(row.complete, 0); assert.equal(row.provisional, 1); assert.equal(row.completionAuthority, 'cli');
  }
}

test('paired recorder finalization rejects either sink failure; terminals are always provisional', async () => {
  for (const mode of [...modes, 'base-memory', 'pipeline-clock', 'base-timer', 'signal', 'context-close']) {
    const rows = { base: [], pipeline: [] }, closed = { base: 0, pipeline: 0 };
    let timers = 0, contextClosed = 0, ending = false, pipelineSamples = 0;
    const signal = new AbortController();
    const sink = lane => ({ write(row) {
      if (row.type === 'pipeline-sample' && ++pipelineSamples === 2 && mode === 'pipeline-final-sample') throw Error(SECRET);
      if (mode === `${lane}-sample` && row.type.endsWith('sample') || mode === `${lane}-terminal` && row.type.endsWith('terminal')) throw Error(SECRET);
      rows[lane].push(row);
    }, close() { closed[lane]++; if (mode === `${lane}-close`) throw Error(SECRET); if (mode === 'signal') signal.abort(); } });
    const pipeline = createPipelineRecorder({ sink: sink('pipeline'), now() { if (ending && mode === 'pipeline-clock') throw Error(SECRET); return 1; } });
    const recorder = createRecorder({ sink: sink('base'), memory() { if (mode === 'base-memory') throw Error(SECRET); return {}; },
      setInterval() { timers++; return 1; }, clearInterval() { timers--; if (mode === 'base-timer') throw Error(SECRET); }, onSample: pipeline.sample });
    const runtime = { loadProfile: async () => ({}), createWalletContext: async () => ({ close: async () => { contextClosed++; ending = true; if (mode === 'context-close') throw Error(SECRET); } }) };
    const result = runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder, pipeline, signal: signal.signal });
    if (mode === 'success') await result; else await assert.rejects(result, /^Error: Wallet sync measurement failed$/);
    await recorder.dispose().catch(() => {}); try { pipeline.dispose(); } catch {}
    assert.deepEqual(closed, { base: 1, pipeline: 1 }, mode); assert.equal(timers, 0, mode); assert.equal(contextClosed, 1, mode);
    assertProvisional(rows.base); assertProvisional(rows.pipeline);
    assert.ok(!JSON.stringify(rows).includes(SECRET));
    if (mode === 'success') for (const lane of ['base', 'pipeline']) assert.equal(rows[lane].filter(r => r.type.endsWith('terminal')).length, 1);
  }
});

test('hook failure clears the active recorder and source map and permits a fresh preparation', async () => {
  for (const fail of [true, false]) {
    let imports = 0, closes = 0, deregisters = 0, hooks;
    const p = await preparePipeline({ runtimeRoot: PINNED_RUNTIME, sink: { write() {}, close() { closes++; } },
      register(h) { hooks = h; return { deregister() { deregisters++; if (fail) throw Error(SECRET); } }; },
      importModule: async () => pipelineLoaded(imports++) });
    if (fail) assert.throws(() => p.dispose({ complete: true }), /^Error: Wallet pipeline measurement failed$/); else p.dispose({ complete: true });
    p.dispose(); assert.equal(closes, 1); assert.equal(deregisters, 1);
    const url = pathToFileURL(realpathSync(`${PINNED_RUNTIME}/share/cabol/midnight/node_modules/@midnight-ntwrk/wallet-sdk-shielded/dist/v1/Sync.js`)).href;
    assert.equal(hooks.load(url, {}, () => 'released'), 'released');
  }
});

test('real file sinks retain partial rows while CLI alone commits success after all cleanup', () => {
  const dir = realpathSync(mkdtempSync(join(tmpdir(), 'pipeline-finalize-')));
  const helper = new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs', import.meta.url);
  const pipelineURL = new URL('../../../scripts/test/midnight_wallet_pipeline_metrics.mjs', import.meta.url);
  const base = pathToFileURL(`${PINNED_RUNTIME}/share/cabol/midnight/`).href;
  try {
    for (const mode of [...modes, 'hook', 'importer', 'signal', 'context', 'interrupted']) {
      const metrics = join(dir, `${mode}-base`), pipeline = join(dir, `${mode}-pipeline`), cleanup = join(dir, `${mode}-cleanup`);
      const fixture = {
        [base + 'config.mjs']: 'export async function loadProfile(){return {};}',
        [base + 'loader.mjs']: 'export function installRuntimeResolver(){}',
        [base + 'wallet.mjs']: `export async function createWalletContext(){
          ${mode === 'context' ? `throw Error('${SECRET}');` : ''}
          ${mode === 'interrupted' ? 'await new Promise(r=>setTimeout(r,2100));process.kill(process.pid,"SIGKILL");await new Promise(()=>{});' : ''}
          return{async close(){}};}`,
      };
      // Only mocked runtime modules are loaded. The real preparation/source
      // guards run with public source reads and mocked load probes and hook.
      const code = `import {registerHooks} from 'node:module';import {appendFileSync} from 'node:fs';
        const fixture=${JSON.stringify(fixture)}, mode=${JSON.stringify(mode)};
        registerHooks({load(url,context,next){
          if(url in fixture)return{format:'module',shortCircuit:true,source:fixture[url]};
          if(url.includes('/node_modules/'))throw Error('SDK imports prohibited');
          const result=next(url,context);
          if(url===${JSON.stringify(helper.href)}) {
            let source=String(result.source);
            source=source.replace('sink: openMetricsSink(options.pipelineMetricsPath)',"sink: faultSink(openMetricsSink(options.pipelineMetricsPath), 'pipeline'), register: mockRegister, importModule: async () => pipelineLoaded(mockImports++)");
            source=source.replace('sink: openMetricsSink(options.metricsPath)',"sink: faultSink(openMetricsSink(options.metricsPath), 'base')");
            source=source.replace("importer.close = () => hook.deregister();", "importer.close = () => { hook.deregister(); if (mode === 'importer') throw Error('private'); };");
            source += ${JSON.stringify(`
              import {pipelineLoaded} from '${pipelineURL.href}';
              import {appendFileSync} from 'node:fs';
              const mode=${JSON.stringify(mode)}; let mockImports=0, pipelineSamples=0;
              function mockRegister(){return{deregister(){appendFileSync(${JSON.stringify(cleanup)},'hook\\n');if(mode==='hook')throw Error('${SECRET}');}};}
              function faultSink(sink,lane){return{write(row){
                if(row.type==='pipeline-sample'&&++pipelineSamples===2&&mode==='pipeline-final-sample')throw Error('${SECRET}');
                if(mode===lane+'-sample'&&row.type.endsWith('sample')||mode===lane+'-terminal'&&row.type.endsWith('terminal'))throw Error('${SECRET}');sink.write(row);
              },close(){sink.close();appendFileSync(${JSON.stringify(cleanup)},lane+'\\n');if(mode===lane+'-close')throw Error('${SECRET}');if(mode==='signal')process.emit('SIGTERM');}};}
            `)};
            // Declarations must initialize before the helper's top-level main.
            const marker="if (process.argv[1]";const at=source.indexOf(marker),end=source.indexOf('\\n',at);
            const call=source.slice(at,end); source=source.slice(0,at)+source.slice(end)+'\\n'+call;
            return {...result,source};
          }
          return result;
        }});`;
      const loader = join(dir, `${mode}-loader.mjs`); writeFileSync(loader, code);
      const result = spawnSync(process.execPath, ['--import', loader, helper.pathname, PINNED_RUNTIME, '/mock', '180', '--metrics', metrics, '--pipeline-metrics', pipeline], { encoding: 'utf8', timeout: 5000, env: {} });
      const rows = file => readFileSync(file, 'utf8').trim().split('\n').map(JSON.parse);
      if (mode === 'interrupted') {
        assert.equal(result.signal, 'SIGKILL'); assert.equal(result.stdout, '');
        assert.ok(rows(metrics).some(r => r.type === 'sample')); assert.ok(rows(pipeline).some(r => r.type === 'pipeline-sample'));
      } else {
        assert.equal(result.status, mode === 'success' ? 0 : 1, mode + result.stderr);
        assert.deepEqual(JSON.parse(result.stdout), { format: 'cabol-wallet-sync-observation', version: 1, complete: mode === 'success', code: mode === 'success' ? 'COMPLETE' : 'MEASUREMENT_FAILED' }, mode);
        assert.equal(result.stderr, '');
        const counts = readFileSync(cleanup, 'utf8').trim().split('\n').sort(); assert.deepEqual(counts, ['base', 'hook', 'pipeline'], mode);
      }
      assertProvisional(rows(metrics)); assertProvisional(rows(pipeline));
      assert.ok(![result.stdout, JSON.stringify(rows(metrics)), JSON.stringify(rows(pipeline))].join('').includes(SECRET));
    }
  } finally { rmSync(dir, { recursive: true, force: true }); }
});
