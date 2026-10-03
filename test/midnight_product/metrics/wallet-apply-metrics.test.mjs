// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, realpathSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';
import { parseArguments, createRecorder, runMeasurement } from '../../../scripts/test/midnight_wallet_sync_metrics.mjs';
import { SOURCE_PINS, PINNED_RUNTIME, transformSource, preparePipeline, pipelineLoaded } from '../../../scripts/test/midnight_wallet_pipeline_metrics.mjs';

const api = () => import('../../../scripts/test/midnight_wallet_apply_metrics.mjs');
const SECRET = 'SECRET_keys_state_events_error';
const original = id => readFileSync(`${PINNED_RUNTIME}/share/cabol/midnight/node_modules/${SOURCE_PINS[id].path}`, 'utf8');
const fixed = error => /^Error: Wallet (apply|pipeline|sync) measurement failed$/.test(String(error));

test('apply flag requires all three distinct absolute sinks and preserves absent option shape', () => {
  const args = ['/runtime', '/profile', '180'];
  assert.deepEqual(parseArguments(args), { runtimeRoot:'/runtime', profilePath:'/profile', durationSeconds:180, metricsPath:undefined });
  const paired = [...args, '--metrics', '/base', '--pipeline-metrics', '/pipeline'];
  assert.deepEqual(parseArguments(paired), { runtimeRoot:'/runtime', profilePath:'/profile', durationSeconds:180, metricsPath:'/base', pipelineMetricsPath:'/pipeline' });
  assert.equal(parseArguments([...paired, '--apply-metrics', '/apply']).applyMetricsPath, '/apply');
  for (const suffix of [['--apply-metrics','/apply'], ['--metrics','/base','--apply-metrics','/apply'],
    ['--metrics','/base','--pipeline-metrics','/pipeline','--apply-metrics','relative'],
    ...['/base','/pipeline'].map(path => ['--metrics','/base','--pipeline-metrics','/pipeline','--apply-metrics',path])])
    assert.throws(() => parseArguments([...args,...suffix]), fixed);
});

test('all source pins compose; changed, missing and duplicate helper expressions fail before hook registration', async () => {
  const { transformApplySource } = await api();
  for (let id=0;id<3;id++) {
    const source=original(id), ordinary=transformSource(id,source);
    assert.equal(transformSource(id,source,{}),ordinary);
    const composed=transformSource(id,source,{transformApply:transformApplySource});
    assert.equal(composed.includes('applyObserve'),id!==0);
    for(const changed of [source+'\n', source.replace('CoreWallet.', 'Changed.'), source+'\nCoreWallet.replayEvents'])
      if(changed!==source) assert.throws(()=>transformSource(id,changed,{transformApply:transformApplySource}),fixed);
    if(id) {
      assert.throws(()=>transformApplySource(id,ordinary.replace(id===1?'CoreWallet.replayEvents':'CoreWallet.applyEvents','missing')),fixed);
      assert.throws(()=>transformApplySource(id,ordinary+ordinary),fixed);
    }
  }
});

function callback(source,id,CoreWallet,observe,clock,pipeline=()=>{}) {
  const name=id===1?'makeEventsSyncCapability':'makeDefaultSyncCapability';
  const start=source.indexOf('export const '+name),end=source.indexOf('export const makeSimulatorSyncService',start);
  return new Function('CoreWallet','applyObserve','pipelineObserve','performance',source.slice(start,end).replace('export const','const')+`\nreturn ${name}().applyUpdate;`)(CoreWallet,observe,pipeline,{now:clock});
}

test('whole callback preserves every original getter/argument/receiver/return/throw step and excludes argument work', async () => {
  const {transformApplySource}=await api();
  for(const id of [1,2]) for(const fault of [null,'updates','at','id','maxId','progress','outer-get','helper-get','key','map','event','timestamp','helper-call','outer-call']) {
    const runs=[];
    for(const modified of [false,true]) {
      const order=[],probes=[],error=new Error(SECRET),result={private:SECRET},state={},events=[{private:SECRET}];let time=0;
      const step=name=>{order.push(name);if(name===fault)throw error;};
      Object.defineProperty(state,'progress',{get(){step('progress');return {appliedIndex:0n};}});
      const item={get id(){step('id');return 1;},get maxId(){step('maxId');return 2;},get event(){step('event');time+=13;return events[0];},get raw(){step('event');time+=13;return events[0];}};
      const updates=[item];
      Object.defineProperty(updates,'at',{get(){step('at');return function(n){assert.equal(this,updates);return Array.prototype.at.call(this,n);};}});
      Object.defineProperty(updates,'map',{get(){step('map');time+=11;return Array.prototype.map;}});
      const wrapped={get updates(){step('updates');return updates;},get secretKeys(){step('key');time+=5;return SECRET;},get secretKey(){step('key');time+=5;return SECRET;},get timestamp(){step('timestamp');time+=17;return SECRET;}};
      const CoreWallet={get updateProgress(){step('outer-get');return function(s){step('outer-call');assert.equal(this,CoreWallet);assert.equal(s,state);time+=3;return result;};}};
      Object.defineProperty(CoreWallet,id===1?'replayEvents':'applyEvents',{get(){step('helper-get');return function(s,key,ev,stamp){assert.equal(this,CoreWallet);assert.equal(s,state);assert.equal(key,SECRET);assert.deepEqual(ev,events);if(id===2)assert.equal(stamp,SECRET);time+=7;step('helper-call');return state;};}});
      const source=modified?transformSource(id,original(id),{transformApply:transformApplySource}):original(id);
      const fn=callback(source,id,CoreWallet,(...values)=>probes.push(values),()=>time);
      let thrown=false;
      try { assert.equal(fn.call({private:SECRET},state,wrapped),result); } catch(e) {assert.equal(e,error);thrown=true;}
      runs.push({order,thrown});
      if(modified) {
        assert.deepEqual(probes,order.includes('helper-call')?[[id-1,fault==='helper-call'?0:1,7]]:[]);
        assert.ok(!JSON.stringify(probes).includes(SECRET));
      }
    }
    assert.deepEqual(runs[1],runs[0],`${id}/${fault}`);
  }
});

test('fixed scalar recorder has paired samples, bounded counters and only provisional completion', async () => {
  const {createApplyRecorder}=await api();const rows=[];let time=0,closed=0;
  const r=createApplyRecorder({sink:{write:row=>rows.push(row),close(){closed++;}},sourceHashes:SOURCE_PINS.map(p=>p.sha256),now:()=>time});
  r.observe(0,1,7);r.observe(0,0,2);r.observe(1,1,4);time=2000;r.sample(1500);
  assert.deepEqual(rows[0],{type:'apply-header',version:1,completionAuthority:'cli',sourceHashes:SOURCE_PINS.map(p=>p.sha256)});
  assert.deepEqual(rows[1],{type:'apply-sample',elapsedMs:2000,baseElapsedMs:1500,lanes:[
    {lane:'shielded',helperCalls:2,helperSucceeded:1,helperFailed:1,helperTotalMs:9,helperMaxMs:7},
    {lane:'dust',helperCalls:1,helperSucceeded:1,helperFailed:0,helperTotalMs:4,helperMaxMs:4}]});
  r.dispose({complete:true});assert.equal(rows.at(-1).complete,0);assert.equal(rows.at(-1).provisional,1);
  const length=rows.length;r.observe(0,1,1);r.sample(9000);r.dispose();assert.equal(rows.length,length);assert.equal(closed,1);
  for(const bad of [[SECRET,1,1],[0,{},1],[0,1,Infinity],[0,1,-1]]) {
    const out=[];const broken=createApplyRecorder({sink:{write:row=>out.push(row),close(){}},sourceHashes:[],now:()=>0});
    broken.observe(...bad);await assert.rejects(broken.failure,fixed);assert.throws(()=>broken.dispose(),fixed);assert.ok(!JSON.stringify(out).includes(SECRET));
  }
});

async function prepared(mode='ok') {
  const rows=[],applyRows=[];let imports=0,registered=0,deregistered=0,closed=0,applyClosed=0,failWrite=false,hooks;
  const pending=preparePipeline({runtimeRoot:PINNED_RUNTIME,sink:{write:r=>rows.push(r),close(){closed++;}},
    applySink:{write(row){if(failWrite||mode==='header')throw Error(SECRET);applyRows.push(row);},close(){applyClosed++;if(mode==='close')throw Error(SECRET);}},
    readSource:file=>readFileSync(file,'utf8')+(mode==='hash'?'\n':''),
    register(h){registered++;hooks=h;if(mode==='register')throw Error(SECRET);return{deregister(){deregistered++;if(mode==='deregister')throw Error(SECRET);}};},
    async importModule(url){const id=imports++;if(mode==='import')throw Error(SECRET);if(mode!=='cached')pipelineLoaded(id);assert.equal(hooks.load(url,{},()=>null).shortCircuit,true);}});
  return {pending,rows,applyRows,fail(){failWrite=true;},counts:()=>({imports,registered,deregistered,closed,applyClosed}),hooks:()=>hooks};
}

test('composed preparation fails closed on source, cache, import, registration and header failures and releases ownership', async () => {
  for(const mode of ['hash','cached','import','register','header']) {
    const h=await prepared(mode);await assert.rejects(h.pending,fixed);
    assert.equal(h.counts().closed,1);assert.equal(h.counts().applyClosed,1);
    if(['hash','header'].includes(mode))assert.equal(h.counts().registered,0);
    const good=await prepared();(await good.pending).dispose();
  }
});

test('one base pulse pairs all streams; cleanup and late hooks are inert', async () => {
  const {applyObserve}=await api();const h=await prepared(),p=await h.pending;let pulse,timers=0;
  const baseRows=[],base=createRecorder({sink:{write:r=>baseRows.push(r),close(){}},setInterval(fn){pulse=fn;timers++;return 1;},clearInterval(){timers--;},onSample:p.sample});
  applyObserve(0,1,7);pulse();
  const b=baseRows.find(r=>r.type==='sample'),outer=h.rows.find(r=>r.type==='pipeline-sample'),inner=h.applyRows.find(r=>r.type==='apply-sample');
  assert.equal(inner.baseElapsedMs,b.elapsedMs);assert.equal(outer.baseElapsedMs,b.elapsedMs);assert.equal(timers,1);
  await base.dispose();p.dispose();const count=h.applyRows.length;applyObserve(0,1,99);p.sample(9000);p.dispose();
  assert.equal(h.applyRows.length,count);assert.equal(timers,0);
  assert.equal(h.hooks().load('file:///unrelated',{},()=>42),42);
});

test('sink/close/deregister failure and abort invalidate run; late contexts are closed', async () => {
  for(const mode of ['ok','sink','close','deregister','abort']) {
    const h=await prepared(mode),p=await h.pending,controller=new AbortController();let release,closes=0;
    const runtime={loadProfile:async()=>({}),async createWalletContext(options){assert.deepEqual(options.requiredTokenKinds,['shielded','unshielded','dust']);if(mode==='abort')await new Promise(r=>{release=r;});return{async close(){closes++;if(mode==='sink'){h.fail();p.sample();}}};}};
    const run=runMeasurement({runtime,profilePath:'/mock',durationSeconds:180,pipeline:p,signal:controller.signal});
    if(mode==='abort'){await new Promise(setImmediate);controller.abort();}
    if(mode==='ok')await run;else await assert.rejects(run,fixed);
    if(release){release();await new Promise(setImmediate);}assert.equal(closes,1);
    assert.equal(h.counts().closed,1);assert.equal(h.counts().applyClosed,1);assert.equal(h.counts().deregistered,1);
    const row=h.applyRows.find(r=>r.type==='apply-terminal');if(row)assert.equal(row.complete,0);
  }
});

test('concurrent preparation cannot replace a live owner and pipeline header failure closes each sink once', async () => {
  for(const mode of ['concurrent','pipeline-header']) {
    let imports=0,registered=0,closed=0,applyClosed=0;
    const options={runtimeRoot:PINNED_RUNTIME,sink:{write(){if(mode==='pipeline-header')throw Error(SECRET);},close(){closed++;}},
      applySink:{write(){},close(){applyClosed++;}},register(){registered++;return{deregister(){}};},
      async importModule(){pipelineLoaded(imports++);}};
    if(mode==='pipeline-header')await assert.rejects(preparePipeline(options),fixed);
    else {
      const attempts=await Promise.allSettled([preparePipeline(options),preparePipeline(options)]);
      const owners=attempts.filter(r=>r.status==='fulfilled');
      for(const r of owners)r.value.dispose();
      assert.equal(owners.length,1);assert.equal(registered,1);
    }
    assert.equal(closed,mode==='concurrent'?2:1);assert.equal(applyClosed,mode==='concurrent'?2:1);
  }
});

test('inner timer is nested in outer apply; empty and progress-only batches never invoke it', async () => {
  const {transformApplySource}=await api();
  for(const id of [1,2])for(const mode of ['empty','stale','replay']) {
    let time=0;const inner=[],outer=[],state={progress:{appliedIndex:mode==='stale'?2n:0n}};
    const updates=mode==='empty'?[]:[{id:1,maxId:3,get event(){time+=10;return SECRET;},get raw(){time+=10;return SECRET;}}];
    const core={updateProgress(s){time+=3;return s;},replayEvents(s){time+=7;return s;},applyEvents(s){time+=7;return s;}};
    const fn=callback(transformSource(id,original(id),{transformApply:transformApplySource}),id,core,(...args)=>inner.push(args),()=>time,(...args)=>outer.push(args));
    assert.equal(fn(state,{updates,secretKeys:SECRET,secretKey:SECRET,timestamp:SECRET}),state);
    assert.deepEqual(inner,mode==='replay'?[[id-1,1,7]]:[]);
    const elapsed=outer.find(args=>args[0]===6)[3];
    assert.equal(elapsed,mode==='replay'?20:mode==='stale'?3:0);
    if(mode==='replay')assert.equal(elapsed-inner[0][2],13);
  }
});

test('direct disposal failure has no unhandled rejection and retired callbacks cannot poison the next owner', async () => {
  const {applyObserve}=await api();
  const bad=await prepared('close'),p=await bad.pending;
  assert.throws(()=>p.dispose({complete:true}),fixed);
  await new Promise(setImmediate);
  const good=await prepared(),next=await good.pending;
  p.sample(SECRET);p.dispose();applyObserve(1,1,7);next.sample(2000);next.assertHealthy();
  assert.equal(good.applyRows.at(-1).lanes[1].helperTotalMs,7);next.dispose();
});

test('burst probes keep fixed storage; unsafe cumulative timing and final clock failures invalidate the stream', async () => {
  const {createApplyRecorder}=await api();
  for(const mode of ['burst','overflow','clock']) {
    const rows=[];let failClock=false,closed=0;
    const p=createApplyRecorder({sink:{write:r=>rows.push(r),close(){closed++;}},sourceHashes:SOURCE_PINS.map(p=>p.sha256),now:()=>{if(failClock)throw Error(SECRET);return 0;}});
    if(mode==='burst') {
      for(let n=0;n<20000;n++)p.observe(n%2,1,2);
      assert.equal(rows.length,1);p.sample(2000);assert.equal(rows[1].lanes[0].helperCalls,10000);assert.ok(JSON.stringify(rows[1]).length<8192);p.dispose();
    } else {
      if(mode==='overflow'){p.observe(0,1,Number.MAX_SAFE_INTEGER);p.observe(0,1,1);}else failClock=true;
      assert.throws(()=>p.dispose({complete:true}),fixed);await assert.rejects(p.failure,fixed);
    }
    assert.equal(closed,1);assert.ok(!JSON.stringify(rows).includes(SECRET));
  }
});

test('full composed sources parse and keep batching and scheduling unchanged', async () => {
  const {transformApplySource}=await api();
  for(let id=0;id<3;id++) {
    const source=original(id),composed=transformSource(id,source,{transformApply:transformApplySource});
    const child=spawnSync(process.execPath,['--check','--input-type=module'],{input:composed,encoding:'utf8',timeout:3000,env:{}});
    assert.equal(child.status,0);assert.equal(child.stderr,'');
    for(const pattern of [/Stream\.groupedWithin\([^;]*?\)/g,/Stream\.schedule\(Schedule\.spaced\(Duration\.millis\(4\)\)\)/g])
      assert.deepEqual(composed.match(pattern),source.match(pattern));
  }
});

test('CLI triple-stream success and all final sink/hook/SIGTERM failures have one fixed authority; SDK imports denied', () => {
  const dir=realpathSync(mkdtempSync(join(tmpdir(),'apply-cli-')));
  const helper=new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs',import.meta.url);
  const pipeline=new URL('../../../scripts/test/midnight_wallet_pipeline_metrics.mjs',import.meta.url);
  const base=pathToFileURL(PINNED_RUNTIME+'/share/cabol/midnight/').href;
  const modes=['success','off','apply-open','base-sample','base-terminal','base-close','pipeline-sample','pipeline-terminal','pipeline-close',
    'apply-header','apply-sample','apply-final-sample','apply-terminal','apply-close','hook','signal','context','cached'];
  try {
    for(const mode of modes) {
      const paths=Object.fromEntries(['base','pipeline','apply'].map(lane=>[lane,join(dir,mode+'-'+lane)]));
      const cleanup=join(dir,mode+'-cleanup');
      if(mode==='apply-open')writeFileSync(paths.apply,'reserved');
      const fixture={
        [base+'config.mjs']:'export async function loadProfile(){return {};}',
        [base+'loader.mjs']:'export function installRuntimeResolver(){}',
        [base+'wallet.mjs']:`export async function createWalletContext(options){if(options.requiredTokenKinds.join(',')!=='shielded,unshielded,dust')throw Error('readiness changed');${mode==='context'?`throw Error('${SECRET}');`:''}return{async close(){}};}`,
      };
      const loader=join(dir,mode+'-loader.mjs');
      writeFileSync(loader,`import {registerHooks} from 'node:module';
        const fixture=${JSON.stringify(fixture)},mode=${JSON.stringify(mode)};
        registerHooks({load(url,context,next){
          if(url in fixture)return{format:'module',shortCircuit:true,source:fixture[url]};
          if(url.includes('/node_modules/'))throw Error('SDK imports prohibited');
          if(mode==='off'&&url.endsWith('/midnight_wallet_apply_metrics.mjs'))throw Error('apply must stay default off');
          const result=next(url,context);
          if(url===${JSON.stringify(pipeline.href)}) {
            let source=String(result.source).replace('register = registerHooks','register = mockRegister')
              .replace('importModule = url => import(url)',"importModule = async () => { if (mode !== 'cached') pipelineLoaded(mockImports++); }");
            source+=${JSON.stringify(`
              import {appendFileSync} from 'node:fs';
              const mode=${JSON.stringify(mode)};let mockImports=0;
              function mockRegister(){return{deregister(){appendFileSync(${JSON.stringify(cleanup)},'hook\\n');if(mode==='hook')throw Error('${SECRET}');}};}
            `)};return{...result,source};
          }
          if(url===${JSON.stringify(helper.href)}) {
            let source=String(result.source)
              .replace('pipelineSink = openMetricsSink(options.pipelineMetricsPath)',"pipelineSink = faultSink(openMetricsSink(options.pipelineMetricsPath),'pipeline')")
              .replace('applySink = openMetricsSink(options.applyMetricsPath)',"applySink = faultSink(openMetricsSink(options.applyMetricsPath),'apply')")
              .replace('sink: openMetricsSink(options.metricsPath)',"sink: faultSink(openMetricsSink(options.metricsPath),'base')");
            source+=${JSON.stringify(`
              import {appendFileSync} from 'node:fs';
              const mode=${JSON.stringify(mode)};let applySamples=0;
              function faultSink(sink,lane){let closed=false;return{
                write(row){
                  if(row.type==='apply-sample'&&++applySamples===2&&mode==='apply-final-sample')throw Error('${SECRET}');
                  if(mode===lane+'-header'&&row.type.endsWith('header')||mode===lane+'-sample'&&row.type.endsWith('sample')||mode===lane+'-terminal'&&row.type.endsWith('terminal'))throw Error('${SECRET}');sink.write(row);
                },close(){if(closed)return;closed=true;sink.close();appendFileSync(${JSON.stringify(cleanup)},lane+'\\n');if(mode===lane+'-close')throw Error('${SECRET}');if(mode==='signal'&&lane==='apply')process.emit('SIGTERM');}
              };}
            `)};
            const at=source.indexOf('if (process.argv[1]'),end=source.indexOf('\\n',at),call=source.slice(at,end);
            source=source.slice(0,at)+source.slice(end)+'\\n'+call;return{...result,source};
          }
          return result;
        }});`);
      const args=['--import',loader,helper.pathname,PINNED_RUNTIME,'/mock','180','--metrics',paths.base,'--pipeline-metrics',paths.pipeline];
      if(mode!=='off')args.push('--apply-metrics',paths.apply);
      const child=spawnSync(process.execPath,args,{encoding:'utf8',timeout:5000,env:{}}),ok=['success','off'].includes(mode);
      assert.equal(child.status,ok?0:1,mode+child.stderr);
      assert.deepEqual(JSON.parse(child.stdout),{format:'cabol-wallet-sync-observation',version:1,complete:ok,code:ok?'COMPLETE':'MEASUREMENT_FAILED'},mode);
      assert.equal(child.stderr,'');
      if(mode==='off'){assert.equal(existsSync(paths.apply),false);continue;}
      const counts=readFileSync(cleanup,'utf8').trim().split('\n').sort();
      const expected=mode==='apply-open'?['pipeline']:mode==='apply-header'?['apply','pipeline']:mode==='cached'?['apply','hook','pipeline']:['apply','base','hook','pipeline'];
      assert.deepEqual(counts,expected,mode);
      for(const lane of ['base','pipeline','apply']) {
        if(!existsSync(paths[lane])||mode==='apply-open')continue;
        const contents=readFileSync(paths[lane],'utf8').trim();assert.ok(!contents.includes(SECRET));
        for(const row of contents?contents.split('\n').map(JSON.parse):[])if(row.type.endsWith('terminal')) {
          assert.equal(row.complete,0);assert.equal(row.provisional,1);assert.equal(row.completionAuthority,'cli');
        }
      }
    }
  } finally {rmSync(dir,{recursive:true,force:true});}
});
