// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { parseArguments } from '../../../scripts/test/midnight_wallet_sync_metrics.mjs';

const moduleURL = new URL('../../../scripts/test/midnight_wallet_pipeline_metrics.mjs', import.meta.url);
const runtimeRoot = '/nix/store/vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0';
const prefix = runtimeRoot + '/share/cabol/midnight/node_modules/';
const SECRET = 'SECRET_private_payload_error_seed';
const api = () => import(moduleURL);
function harness(createPipelineRecorder) {
  const records = []; let time = 0, closed = 0;
  const recorder = createPipelineRecorder({ sink: { write: row => records.push(row), close() { closed++; } }, now: () => time });
  return { recorder, records, time: n => { time = n; }, closed: () => closed };
}

test('pipeline flag is explicit, paired, absolute and rejects unknown/duplicate arguments', () => {
  const base = ['/runtime', '/profile', '180'];
  assert.equal(parseArguments(base).pipelineMetricsPath, undefined);
  assert.equal(parseArguments([...base, '--metrics', '/a', '--pipeline-metrics', '/b']).pipelineMetricsPath, '/b');
  for (const suffix of [['--pipeline-metrics','/b'], ['--metrics','/a','--pipeline-metrics',SECRET], ['--metrics','/a','--pipeline-metrics','/b','--pipeline-metrics','/c'], ['--metrics','/a','--pipeline-unknown','/b']])
    assert.throws(() => parseArguments([...base, ...suffix]), error => !String(error).includes(SECRET));
});

test('all exact pinned sources transform; changed hashes, unknown files and duplicate anchors fail closed', async () => {
  const { SOURCE_PINS, transformSource } = await api();
  assert.equal(SOURCE_PINS.length, 3);
  for (let i = 0; i < SOURCE_PINS.length; i++) {
    const source = readFileSync(prefix + SOURCE_PINS[i].path, 'utf8');
    const transformed = transformSource(i, source);
    assert.ok(transformed.includes('pipelineObserve'));
    assert.throws(() => transformSource(i, source + '\n'), /measurement failed/);
    assert.throws(() => transformSource(i, source + SOURCE_PINS[i].anchors[0]), /measurement failed/);
  }
  assert.throws(() => transformSource(3, SECRET), /measurement failed/);
});

test('first unique epoch counts matching inputs and retry/overlap/closure invalidates occupancy', async () => {
  const { createPipelineRecorder } = await api();
  const h = harness(createPipelineRecorder), p = h.recorder;
  const e = p.observe(0, 0);
  p.observe(1, 0, e); p.observe(1, 0, e); p.observe(2, 0, e);
  p.observe(3, 0); p.observe(4, 0, 1, 3);
  h.time(2000); p.sample();
  const row = h.records.at(-1).lanes[0];
  assert.equal(row.receivedPayloads, 2); assert.equal(row.offeredCalls, 1);
  assert.equal(row.pendingDecodeInputs, 1); assert.equal(row.pendingApplyInputs, 1);
  assert.equal(row.offerPending, null); assert.equal(row.offerSettled, null); assert.equal(row.offerRejected, null);
  p.observe(5, 0, 1); p.observe(6, 0, 1, 7, 1, 2, 1);
  p.observe(7, 0, e); p.observe(0, 0); p.observe(1, 0, e);
  h.time(4000); p.sample();
  assert.equal(h.records.at(-1).lanes[0].pendingDecodeInputs, null);
  assert.equal(h.records.at(-1).lanes[0].pendingApplyInputs, null);
  assert.equal(h.records.at(-1).lanes[0].epochs, 2);
  p.dispose(); assert.equal(h.closed(), 1);
});

test('decode failure and orphan consumers invalidate derived occupancy; sink and bad probes fail fixed', async () => {
  const { createPipelineRecorder } = await api();
  for (const op of ['failure','orphan','overlap']) {
    const h = harness(createPipelineRecorder), p = h.recorder;
    if (op !== 'orphan') p.observe(0, 0);
    if (op === 'overlap') p.observe(0, 0);
    p.observe(3, 0); p.observe(4, 0, 0, 1);
    h.time(2000); p.sample();
    assert.equal(h.records.at(-1).lanes[0].pendingDecodeInputs, null);
    assert.equal(h.records.at(-1).lanes[0].decodeFailed, 1); p.dispose();
  }
  const h = harness(createPipelineRecorder);
  h.recorder.observe(1, SECRET, {});
  await assert.rejects(h.recorder.failure, error => String(error) === 'Error: Wallet pipeline measurement failed');
  assert.throws(() => h.recorder.dispose(), /measurement failed/); assert.ok(!JSON.stringify(h.records).includes(SECRET));
  let closed = 0;
  assert.throws(() => createPipelineRecorder({ sink: { write() { throw Error(SECRET); }, close() { closed++; } } }), /measurement failed/);
  assert.equal(closed, 1);
});

function receiverClass(source, observe) {
  const start = source.indexOf('class WebSocketSubscriptionClientImpl');
  return new Function('Stream', 'Effect', 'pipelineObserve', 'print', 'ClientError', 'ServerError',
    source.slice(start) + '\nreturn WebSocketSubscriptionClientImpl;')(
    { async: register => register }, { sync: fn => fn }, observe, () => 'STATIC_QUERY', Error, Error);
}
function subscription(Class, { single = () => undefined, dispose = () => undefined, documentName = 'ZswapEvents' } = {}) {
  let callbacks, given;
  const client = { subscribe(options, sink) { assert.equal(this, client); given = options; callbacks = sink; return dispose; } };
  const instance = new Class(client);
  const cleanup = instance.subscribe({ definitions: [{ name: { value: documentName } }] }, SECRET)({ single, fail() {}, end() {} });
  return { callbacks, cleanup, given };
}

test('exact receiver preserves receiver, payload, returned promise handling and disposer errors', async () => {
  const { SOURCE_PINS, transformSource, createPipelineRecorder } = await api();
  const source = readFileSync(prefix + SOURCE_PINS[0].path, 'utf8');
  for (const modified of [false,true]) {
    const h = harness(createPipelineRecorder), payload = { secret: SECRET }, error = new Error(SECRET);
    let calls = 0, thenReads = 0;
    const ignoredPromise = { get then() { thenReads++; throw error; } };
    const Class = receiverClass(modified ? transformSource(0,source) : source, h.recorder.observe);
    const s = subscription(Class, { single(value) { assert.equal(value,payload); calls++; return ignoredPromise; }, dispose() { throw error; } });
    assert.equal(s.callbacks.next({ data: payload }), undefined);
    assert.equal(calls,1); assert.equal(thenReads,0); assert.equal(s.given.variables,SECRET);
    assert.throws(s.cleanup, e => e === error);
    h.time(2000); h.recorder.sample();
    assert.equal(h.records.at(-1).lanes[0].receivedPayloads, modified ? 1 : 0);
    assert.equal(h.records.at(-1).lanes[0].closedEpochs, modified ? 1 : 0);
    assert.ok(!JSON.stringify(h.records).includes(SECRET)); h.recorder.dispose();
  }
});

test('receiver sync throw, unclassified subscriptions and independent dust epoch stay honest', async () => {
  const { SOURCE_PINS, transformSource, createPipelineRecorder } = await api();
  const h = harness(createPipelineRecorder), error = new Error(SECRET);
  const Class = receiverClass(transformSource(0, readFileSync(prefix + SOURCE_PINS[0].path,'utf8')), h.recorder.observe);
  const ignored = subscription(Class, { documentName: SECRET }); ignored.callbacks.next({ data: SECRET }); ignored.cleanup();
  const dust = subscription(Class, { documentName: 'DustLedgerEvents', single() { throw error; } });
  assert.throws(() => dust.callbacks.next({ data: SECRET }), e => e === error);
  h.time(2000); h.recorder.sample();
  const lanes = h.records.at(-1).lanes;
  assert.equal(lanes[0].epochs,0); assert.equal(lanes[1].epochs,1);
  assert.equal(lanes[1].offerSynchronousThrows,1); assert.equal(lanes[1].pendingDecodeInputs,null);
  dust.cleanup(); h.recorder.dispose(); assert.ok(!JSON.stringify(h.records).includes(SECRET));
});

test('exact receiver keeps originally unhandled rejection behavior without observer promise reactions', async () => {
  const { spawnSync } = await import('node:child_process');
  const { SOURCE_PINS, transformSource } = await api();
  const original = readFileSync(prefix + SOURCE_PINS[0].path,'utf8');
  for (const source of [original, transformSource(0,original)]) {
    const result = spawnSync(process.execPath, ['--input-type=module','-e', `
      const make = ${receiverClass.toString()};
      const error = new Error('private'); let count = 0;
      process.on('unhandledRejection', e => { if (e !== error) process.exit(3); count++; });
      const Class = make(${JSON.stringify(source)}, () => 1);
      let sink; const instance = new Class({ subscribe(_options, callbacks) { sink=callbacks; return () => {}; } });
      instance.subscribe({ definitions: [{name:{value:'ZswapEvents'}}] }, {})({ single() { return Promise.reject(error); } });
      sink.next({ data:{} });
      setTimeout(() => process.exit(count === 1 ? 0 : 2), 20);
    `], { encoding:'utf8', timeout:3000 });
    assert.equal(result.status,0); assert.equal(result.stdout,''); assert.equal(result.stderr,'');
  }
});

function decodedFunction(source, Schema, observe, performance) {
  const start = source.indexOf('(__cabolInput) => {');
  const end = source.indexOf('\n    }', start) + '\n    }'.length;
  return new Function('Schema','EventsSyncUpdateFromPayload','SyncEventsUpdateSchema','Either','pipelineObserve','performance',
    'return (' + source.slice(start,end) + ');')(Schema, {}, {}, { isRight: r => r._tag === 'Right' }, observe, performance);
}
function applyFunction(source, id, CoreWallet, observe, performance) {
  const name = id === 1 ? 'makeEventsSyncCapability' : 'makeDefaultSyncCapability';
  const start = source.indexOf('export const ' + name);
  const end = source.indexOf('export const makeSimulatorSyncService',start);
  return new Function('CoreWallet','pipelineObserve','performance',source.slice(start,end).replace('export const','const') + `\nreturn ${name}();`)(CoreWallet,observe,performance);
}

test('exact decode probes preserve Either identity and thrown identity; timings count schema work only', async () => {
  const { SOURCE_PINS, transformSource, createPipelineRecorder } = await api();
  for (const id of [1,2]) for (const outcome of ['right','left','throw']) {
    const h = harness(createPipelineRecorder), lane = id-1, error = new Error(SECRET);
    const epoch = h.recorder.observe(0,lane); h.recorder.observe(1,lane,epoch);
    let clock=10; const result={ _tag: outcome === 'right' ? 'Right' : 'Left', private: SECRET }, input={ private:SECRET };
    const Schema = { decodeUnknownEither() { return value => { assert.equal(value,input); clock+=7; if (outcome==='throw') throw error; return result; }; } };
    const fn=decodedFunction(transformSource(id,readFileSync(prefix+SOURCE_PINS[id].path,'utf8')),Schema,h.recorder.observe,{now:()=>clock});
    if(outcome==='throw') assert.throws(()=>fn(input),e=>e===error); else assert.equal(fn(input),result);
    h.time(2000);h.recorder.sample(); const row=h.records.at(-1).lanes[lane];
    assert.equal(row.decodeTotalMs,7); assert.equal(row.decodeMaxMs,7);
    assert.equal(row.decodeSucceeded,outcome==='right'?1:0); assert.equal(row.decodeFailed,outcome==='right'?0:1);
    assert.ok(!JSON.stringify(h.records).includes(SECRET));h.recorder.dispose();
  }
});

test('exact apply probes preserve state/result/errors and separate empty, progress and replay inputs', async () => {
  const { SOURCE_PINS, transformSource, createPipelineRecorder } = await api();
  for (const id of [1,2]) for (const mode of ['empty','stale','replay','error']) {
    const h=harness(createPipelineRecorder), lane=id-1; let clock=10, replayed=0;
    const epoch=h.recorder.observe(0,lane); for(let i=0;i<2;i++){h.recorder.observe(1,lane,epoch);h.recorder.observe(3,lane);h.recorder.observe(4,lane,1,0);}
    const state={progress:{appliedIndex:mode==='stale'?100n:0n}}, result={ private:SECRET }, error=new Error(SECRET), owner={};
    const updates=mode==='empty'?[]:[{id:1,maxId:10,event:SECRET,raw:SECRET},{id:2,maxId:10,event:SECRET,raw:SECRET}];
    const wrapped={updates,secretKeys:SECRET,secretKey:SECRET,timestamp:SECRET};
    const CoreWallet={
      updateProgress(s) { assert.equal(this,CoreWallet); assert.equal(s,state); clock+=3; return result; },
      replayEvents(s,keys,events){ assert.equal(this,CoreWallet);assert.equal(keys,SECRET);assert.equal(events.length,2);clock+=4;replayed++;if(mode==='error')throw error;return s; },
      applyEvents(s,keys,events,timestamp){assert.equal(timestamp,SECRET);return this.replayEvents(s,keys,events);},
    };
    const capability=applyFunction(transformSource(id,readFileSync(prefix+SOURCE_PINS[id].path,'utf8')),id,CoreWallet,h.recorder.observe,{now:()=>clock});
    if(mode==='error')assert.throws(()=>capability.applyUpdate.call(owner,state,wrapped),e=>e===error);
    else assert.equal(capability.applyUpdate.call(owner,state,wrapped),mode==='empty'?state:result);
    h.time(2000);h.recorder.sample();const row=h.records.at(-1).lanes[lane];
    assert.equal(row.applyCalls,1);assert.equal(row.applyInputStarted,updates.length);
    assert.equal(row.applySucceeded,mode==='error'?0:1);assert.equal(row.applyFailed,mode==='error'?1:0);
    assert.equal(row.progressOnlyBatches,mode==='stale'?1:0);assert.equal(row.replayBatches,mode==='replay'?1:0);
    assert.equal(row.replayEventInputs,mode==='replay'?2:0);assert.equal(replayed,['replay','error'].includes(mode)?1:0);
    assert.equal(row.applyTotalMs,mode==='empty'?0:mode==='stale'?3:mode==='error'?4:7);
    assert.ok(!JSON.stringify(h.records).includes(SECRET));h.recorder.dispose();
  }
});

test('preparation verifies every source before registration/import and missing cached-module probes fail closed', async () => {
  const { preparePipeline, pipelineLoaded }=await api();
  for(const mode of ['ok','hash','cached','import','register']) {
    let registerCount=0,importCount=0,closed=0,deregistered=0, hooks;
    const records=[];
    const options={runtimeRoot,sink:{write:r=>records.push(r),close(){closed++;}},
      readSource:file=>readFileSync(file,'utf8')+(mode==='hash'?'\n':''),
      register(h){registerCount++;hooks=h;if(mode==='register')throw Error(SECRET);return{deregister(){deregistered++;}};},
      async importModule(url){const id=importCount++;if(mode==='import')throw Error(SECRET);if(mode!=='cached')pipelineLoaded(id);
        const loaded=hooks.load(url,{},()=>{throw Error('must intercept exact URL');});assert.equal(loaded.shortCircuit,true);
      }};
    if(mode==='ok'){
      const p=await preparePipeline(options);assert.equal(registerCount,1);assert.equal(importCount,3);
      const next={};assert.equal(hooks.load('file:///unrelated',{},()=>next),next);
      p.dispose();assert.equal(deregistered,1);
    }else await assert.rejects(preparePipeline(options),e=>String(e)==='Error: Wallet pipeline measurement failed');
    assert.equal(closed,1);if(mode==='hash'){assert.equal(registerCount,0);assert.equal(importCount,0);}
    if(mode==='cached'||mode==='import')assert.equal(deregistered,1);
    assert.ok(!JSON.stringify(records).includes(SECRET));
  }
});

test('receiver finalizer preserves the Effect callback receiver and arguments', async () => {
  const { SOURCE_PINS, transformSource }=await api();
  const owner={},argument={private:SECRET},result={};
  const Class=receiverClass(transformSource(0,readFileSync(prefix+SOURCE_PINS[0].path,'utf8')),()=>1);
  const s=subscription(Class,{dispose(arg){assert.equal(this,owner);assert.equal(arg,argument);return result;}});
  assert.equal(s.cleanup.call(owner,argument),result);
});

test('apply numeric projection uses the original length access without extra update/state reads', async () => {
  const { SOURCE_PINS,transformSource}=await api();
  for(const id of [1,2]){
    let reads=0;
    const wrapped={get updates(){if(++reads>1)throw Error(SECRET);return [];},get secretKey(){return SECRET;}};
    const fn=applyFunction(transformSource(id,readFileSync(prefix+SOURCE_PINS[id].path,'utf8')),id,{},()=>{}, {now:()=>1});
    const state={get progress(){throw Error('empty batch must not inspect progress');}};
    assert.equal(fn.applyUpdate(state,wrapped),state);assert.equal(reads,1);
  }
});

test('runner cleans pipeline on success, failure, cancellation and late context without weakening readiness', async () => {
  const {runMeasurement}=await import('../../../scripts/test/midnight_wallet_sync_metrics.mjs');
  const {preparePipeline,pipelineLoaded}=await api();
  for(const mode of ['success','failure','cancel','sink']){
    let imports=0,deregistered=0,closed=0,contextClosed=0,release,failSink=false;
    const rows=[],controller=new AbortController();
    const p=await preparePipeline({runtimeRoot,sink:{write(row){if(failSink)throw Error(SECRET);rows.push(row);},close(){closed++;}},
      register(){return{deregister(){deregistered++;}};},importModule:async()=>pipelineLoaded(imports++)});
    const runtime={loadProfile:async()=>({}),async createWalletContext(options){
      assert.deepEqual(options.requiredTokenKinds,['shielded','unshielded','dust']);assert.equal(options.deadlineEpochMs,180001);
      if(mode==='failure')throw Error(SECRET);
      if(mode==='cancel'||mode==='sink')await new Promise(r=>{release=r;});
      return{async close(){contextClosed++;}};
    }};
    const run=runMeasurement({runtime,profilePath:'/mock',durationSeconds:999,epoch:()=>1,pipeline:p,signal:controller.signal});
    if(mode==='cancel'||mode==='sink'){await new Promise(setImmediate);if(mode==='cancel')controller.abort();else{failSink=true;p.sample();}}
    if(mode==='success')await run;else await assert.rejects(run,/measurement failed/);
    if(release){release();await new Promise(setImmediate);}
    assert.equal(contextClosed,mode==='failure'?0:1);assert.equal(closed,1);assert.equal(deregistered,1);
    p.dispose();assert.equal(deregistered,1);
    assert.equal(rows.filter(r=>r.type==='pipeline-terminal').length,mode==='success'?1:0);
  }
});

test('two-second base pulse drives pipeline without another timer; burst storage and record schema stay fixed', async () => {
  const {createRecorder}=await import('../../../scripts/test/midnight_wallet_sync_metrics.mjs');
  const {createPipelineRecorder}=await api();
  const h=harness(createPipelineRecorder);let callback,timers=0;
  const base=createRecorder({sink:{write(){},close(){}},setInterval(fn,ms){assert.equal(ms,2000);callback=fn;timers++;return 1;},clearInterval(){timers--;},onSample:h.recorder.sample});
  const e=h.recorder.observe(0,0);
  for(let i=0;i<20000;i++){h.recorder.observe(1,0,e);h.recorder.observe(2,0,e);}
  assert.equal(h.records.length,1);h.time(2000);callback();assert.equal(h.records.length,2);
  const row=h.records.at(-1).lanes[0];assert.equal(row.pendingDecodeInputs,20000);assert.equal(row.offeredCalls,20000);
  assert.deepEqual(Object.keys(h.records.at(-1)),['type','elapsedMs','baseElapsedMs','intervalMs','observerCalls','observerTotalMs','lanes']);
  assert.ok(JSON.stringify(h.records.at(-1)).length<8192);assert.equal(row.offerPending,null);
  for(let i=0;i<20000;i++){h.recorder.observe(3,0);h.recorder.observe(4,0,1,1);}
  h.recorder.observe(5,0,20000);h.recorder.observe(6,0,1,1,20000,2,20000);
  h.time(4000);callback();assert.equal(h.records.at(-1).lanes[0].pendingDecodeInputs,0);assert.equal(h.records.at(-1).lanes[0].pendingApplyInputs,0);
  await base.dispose();h.recorder.dispose();assert.equal(timers,0);
});

test('CLI default-off does not import pipeline; enabled wrong-runtime fails before profile/wallet access', async () => {
  const {mkdtempSync,mkdirSync,writeFileSync,realpathSync,rmSync,existsSync}=await import('node:fs');
  const {tmpdir}=await import('node:os');const {join}=await import('node:path');const {spawnSync}=await import('node:child_process');
  const dir=realpathSync(mkdtempSync(join(tmpdir(),'pipeline-cli-')));
  try{
    const base=join(dir,'share/cabol/midnight');mkdirSync(base,{recursive:true});
    const touched=join(dir,'touched');
    writeFileSync(join(base,'config.mjs'),`import {writeFileSync} from 'node:fs';export async function loadProfile(){writeFileSync(${JSON.stringify(touched)},'yes');return {};}`);
    writeFileSync(join(base,'loader.mjs'),'export function installRuntimeResolver(){}');
    writeFileSync(join(base,'wallet.mjs'),'export async function createWalletContext(){return{async close(){}};}');
    const deny='data:text/javascript,'+encodeURIComponent(`import {registerHooks} from 'node:module';registerHooks({load(url,context,next){if(url.endsWith('/midnight_wallet_pipeline_metrics.mjs'))throw Error('unexpected pipeline import');return next(url,context);}});`);
    const entry=new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs',import.meta.url).pathname;
    const off=spawnSync(process.execPath,['--import',deny,entry,dir,'/mock','1'],{encoding:'utf8',timeout:3000});
    assert.equal(off.status,0);assert.equal(JSON.parse(off.stdout).complete,true);assert.equal(off.stderr,'');
    rmSync(touched);
    const on=spawnSync(process.execPath,[entry,dir,'/mock','1','--metrics',join(dir,'base'),'--pipeline-metrics',join(dir,'pipeline')],{encoding:'utf8',timeout:3000});
    assert.equal(on.status,1);assert.equal(JSON.parse(on.stdout).complete,false);assert.equal(on.stderr,'');assert.equal(existsSync(touched),false);
  }finally{rmSync(dir,{recursive:true,force:true});}
});

test('pipeline failure during normal close prevents a base completion record', async () => {
  const {runMeasurement,createRecorder}=await import('../../../scripts/test/midnight_wallet_sync_metrics.mjs');
  const {preparePipeline,pipelineLoaded,pipelineObserve}=await api();
  let imports=0;const rows=[];
  const pipeline=await preparePipeline({runtimeRoot,sink:{write(){},close(){}},register(){return{deregister(){}};},importModule:async()=>pipelineLoaded(imports++)});
  const recorder=createRecorder({sink:{write:r=>rows.push(r),close(){}},setInterval(){return 1;},clearInterval(){}});
  const runtime={loadProfile:async()=>({}),createWalletContext:async()=>({close:async()=>{pipelineObserve(999,0);}})};
  await assert.rejects(runMeasurement({runtime,profilePath:'/mock',durationSeconds:1,recorder,pipeline}),/measurement failed/);
  assert.equal(rows.some(r=>r.type==='terminal'),false);
});

test('full transformed sources parse and retain original batching/scheduling/GraphQL behavior', async () => {
  const {SOURCE_PINS,transformSource}=await api();const {spawnSync}=await import('node:child_process');
  for(let id=0;id<3;id++){
    const original=readFileSync(prefix+SOURCE_PINS[id].path,'utf8'),source=transformSource(id,original);
    const result=spawnSync(process.execPath,['--check','--input-type=module'],{input:source,encoding:'utf8',timeout:3000});
    assert.equal(result.status,0);assert.equal(result.stderr,'');
    for(const pattern of [/Stream\.groupedWithin\([^;]*?\)/g,/Stream\.schedule\(Schedule\.spaced\(Duration\.millis\(4\)\)\)/g,/void emit\.fail\([^;]+;/g,/complete: \(\) => void emit\.end\(\)/g])
      assert.deepEqual(source.match(pattern),original.match(pattern));
  }
});


test('pipeline operation clock starts before preparation and pulse records align to base elapsed time', async () => {
  const helper=readFileSync(new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs',import.meta.url),'utf8');
  assert.ok(helper.indexOf('operationEpoch = Date.now();') < helper.indexOf('pipeline = await preparePipeline'));
  assert.ok(helper.includes('epoch: () => operationEpoch'));
  const {createPipelineRecorder}=await api();const h=harness(createPipelineRecorder);
  h.time(10000);h.recorder.sample(2000);
  assert.equal(h.records.at(-1).baseElapsedMs,2000);assert.equal(h.records.at(-1).elapsedMs,10000);h.recorder.dispose();
});

test('CLI mocked preparation duration consumes the 180-second deadline budget', async () => {
  const {mkdtempSync,realpathSync,rmSync,writeFileSync}=await import('node:fs');const {tmpdir}=await import('node:os');
  const {join}=await import('node:path');const {pathToFileURL}=await import('node:url');const {spawnSync}=await import('node:child_process');
  const dir=realpathSync(mkdtempSync(join(tmpdir(),'pipeline-deadline-')));
  try{
    const base=pathToFileURL(runtimeRoot+'/share/cabol/midnight/').href;
    const fixture={
      [base+'config.mjs']:'export async function loadProfile(){return {};}',
      [base+'loader.mjs']:'export function installRuntimeResolver(){}',
      [base+'wallet.mjs']:`export async function createWalletContext(options){
        const remaining=options.deadlineEpochMs-Date.now();
        if(remaining>179970||remaining<175000)throw Error('preparation did not consume deadline budget');
        return{async close(){}};
      }`,
      [moduleURL.href]:`export async function preparePipeline({sink}){
        await new Promise(resolve=>setTimeout(resolve,80));
        return {sample(){},assertHealthy(){},failure:new Promise(()=>{}),dispose(){sink.close();}};
      }`,
    };
    const loader=join(dir,'mock-loader.mjs');
    writeFileSync(loader,`import {registerHooks} from 'node:module';
      const fixture=${JSON.stringify(fixture)};
      registerHooks({load(url,context,next){if(url in fixture)return{format:'module',shortCircuit:true,source:fixture[url]};if(url.includes('/node_modules/'))throw Error('SDK imports prohibited');return next(url,context);}});`);
    const entry=new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs',import.meta.url).pathname;
    const result=spawnSync(process.execPath,['--import',loader,entry,runtimeRoot,'/mock','180','--metrics',join(dir,'base'),'--pipeline-metrics',join(dir,'pipeline')],{encoding:'utf8',timeout:3000});
    assert.equal(result.status,0);assert.equal(JSON.parse(result.stdout).complete,true);assert.equal(result.stderr,'');
  }finally{rmSync(dir,{recursive:true,force:true});}
});
