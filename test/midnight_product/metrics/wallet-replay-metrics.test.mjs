// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, realpathSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';
import { parseArguments, createRecorder, runMeasurement } from '../../../scripts/test/midnight_wallet_sync_metrics.mjs';
import { SOURCE_PINS, PINNED_RUNTIME, preparePipeline, pipelineLoaded, pipelineObserve } from '../../../scripts/test/midnight_wallet_pipeline_metrics.mjs';
const api = () => import('../../../scripts/test/midnight_wallet_replay_metrics.mjs');
const SECRET = 'PRIVATE_wallet_keys_events_error';
const fixed = e => /^Error: Wallet (replay|apply|pipeline|sync) measurement failed$/.test(String(e));
const original = pin => readFileSync(`${PINNED_RUNTIME}/share/cabol/midnight/node_modules/${pin.path}`, 'utf8');
const args = ['/runtime','/profile','180','--metrics','/base','--pipeline-metrics','/pipeline','--apply-metrics','/apply'];

test('replay requires four distinct normalized absolute paths; absent option preserves parsed shapes', () => {
  assert.deepEqual(parseArguments(args),{runtimeRoot:'/runtime',profilePath:'/profile',durationSeconds:180,metricsPath:'/base',pipelineMetricsPath:'/pipeline',applyMetricsPath:'/apply'});
  assert.equal(parseArguments([...args,'--replay-metrics','/replay']).replayMetricsPath,'/replay');
  for(const input of [args.slice(0,3),args.slice(0,5),args.slice(0,7)])
    assert.throws(()=>parseArguments([...input,'--replay-metrics','/replay']),fixed);
  for(const path of ['relative','/base','/x/../pipeline','/apply','/x/../apply'])
    assert.throws(()=>parseArguments([...args,'--replay-metrics',path]),fixed);
  assert.throws(()=>parseArguments([...args,'--replay-metrics','/replay','extra']),fixed);
});

test('both complete original hashes and unique anchors are mandatory; full sources parse without execution', async () => {
  const {REPLAY_SOURCE_PINS,transformReplaySource}=await api();
  for(const [id,pin] of REPLAY_SOURCE_PINS.entries()) {
    const source=original(pin),changed=transformReplaySource(id,source);
    assert.ok(changed.includes('__cabolReplay'));
    for(const bad of [source+'\n',source.replace('wallet.state.replayEvents','missing'),source+source])
      assert.throws(()=>transformReplaySource(id,bad),fixed);
    const result=spawnSync(process.execPath,['--check','--input-type=module'],{input:changed,encoding:'utf8',env:{},timeout:3000});
    assert.equal(result.status,0);assert.equal(result.stderr,'');
    assert.equal(changed.includes('})().processTtls(currentTime)'),id===1);
  }
});

function method(source,id,coinHashes,probe) {
  const start=source.indexOf('    '+(id===0?'replayEvents(wallet, secretKeys, events)':'applyEvents(wallet, secretKey, events, currentTime)')+' {');
  const end=source.indexOf('\n    },',start)+7;
  assert.ok(start>=0&&end>start);
  return new Function('CoinHashesMap','__cabolReplay',`return ({${source.slice(start,end)}}).${id===0?'replayEvents':'applyEvents'};`)(coinHashes,probe);
}

test('whole original methods preserve getter, receiver, argument, call, spread, return and throw identity; clocks exclude preparation and TTLs', async () => {
  const {REPLAY_SOURCE_PINS,transformReplaySource}=await api();
  for(const id of [0,1])for(const fault of [null,'state','replay-get','replay-call','ttl-get','ttl-call','utxos','map-get','nonce','pending','filter','coinHashes','pick','update-get','update-call','spread']) {
    const runs=[];
    for(const changed of [false,true]) {
      let time=0;const order=[],observations=[],error=Error(SECRET),key={private:SECRET},events=[{private:SECRET}],stamp={private:SECRET};
      const step=name=>{order.push(name);if(name===fault)throw error;};
      const coinMap={private:SECRET},updatedHashes={private:SECRET};
      const utxos=[{get nonce(){step('nonce');return 1;}}];
      Object.defineProperty(utxos,'map',{get(){step('map-get');return Array.prototype.map;}});
      const pending=[{nonce:1}],stateResult={get utxos(){step('utxos');return utxos;}};
      Object.defineProperty(pending,'filter',{get(){step('filter');return Array.prototype.filter;}});
      const replayResult=id===0?stateResult:{get processTtls(){step('ttl-get');time+=19;return function(t){assert.equal(this,replayResult);assert.equal(t,stamp);time+=23;step('ttl-call');return stateResult;};}};
      const state={get replayEvents(){step('replay-get');time+=13;return function(k,e){assert.equal(this,state);assert.equal(k,key);assert.equal(e,events);time+=7;step('replay-call');return replayResult;};}};
      let stateReads=0;
      const wallet={get state(){step('state');stateReads++;time+=11;return state;},get coinHashes(){step('coinHashes');return coinMap;},get pendingDust(){step('pending');return pending;},get extra(){step('spread');return SECRET;}};
      const coinHashes={get updateWithCoins(){step('update-get');return function(k,c,coins){assert.equal(this,coinHashes);assert.equal(k,key);assert.equal(c,coinMap);assert.equal(coins,stateResult);time+=29;step('update-call');return updatedHashes;};},pickAllCoins(s){assert.equal(s,stateResult);step('pick');return s;}};
      const probe={clock:()=>time,observe:(...v)=>observations.push(v)};
      const fn=method(changed?transformReplaySource(id,original(REPLAY_SOURCE_PINS[id])):original(REPLAY_SOURCE_PINS[id]),id,coinHashes,probe);
      let threw=false;
      try {const value=fn.call({private:SECRET},wallet,key,events,stamp);assert.equal(value.state,stateResult);if(id===0)assert.equal(value.coinHashes,updatedHashes);else assert.deepEqual(value.pendingDust,pending);assert.equal(value.extra,SECRET);}
      catch(e){assert.equal(e,error);threw=true;}
      runs.push({order,threw,stateReads});
      if(changed) {
        assert.deepEqual(observations,order.includes('replay-call')?[[id,fault==='replay-call'?0:1,7]]:[]);
        assert.ok(!JSON.stringify(observations).includes(SECRET));
      }
    }
    assert.deepEqual(runs[1],runs[0],`${id}/${fault}`);
  }
});

test('fixed scalar replay-v1 records pair counts and elapsed with five exact hashes and provisional terminal', async () => {
  const {createReplayRecorder,REPLAY_SOURCE_PINS}=await api();const rows=[];let time=0,closed=0;
  const r=createReplayRecorder({sink:{write:r=>rows.push(r),close(){closed++;}},now:()=>time});
  r.observe(0,1,7);r.observe(0,0,2);r.observe(1,1,5);time=2000;r.sample(1999);
  assert.deepEqual(rows[0],{type:'replay-header',version:1,completionAuthority:'cli',sourceHashes:[...SOURCE_PINS,...REPLAY_SOURCE_PINS].map(p=>p.sha256)});
  assert.deepEqual(rows[1],{type:'replay-sample',elapsedMs:2000,baseElapsedMs:1999,lanes:[
    {lane:'shielded',replayCalls:2,replaySucceeded:1,replayFailed:1,replayTotalMs:9,replayMaxMs:7},
    {lane:'dust',replayCalls:1,replaySucceeded:1,replayFailed:0,replayTotalMs:5,replayMaxMs:5}]});
  for(let n=0;n<20000;n++)r.observe(n%2,1,1);
  assert.equal(rows.length,2);r.dispose({complete:true});assert.equal(rows.at(-1).complete,0);assert.equal(rows.at(-1).provisional,1);
  const count=rows.length;r.observe(0,1,5);r.sample(4);r.clock();r.dispose();assert.equal(rows.length,count);assert.equal(closed,1);
  assert.ok(JSON.stringify(rows).length<8192);
});

test('invalid observations, overflow and sampled/final clocks fail closed with fixed diagnostics', async () => {
  const {createReplayRecorder}=await api();
  for(const mode of ['lane','status','nan','infinite','negative','unsafe','overflow','sample','final','throw']) {
    let calls=0,closed=0;const rows=[];
    const r=createReplayRecorder({sink:{write:row=>rows.push(row),close(){closed++;}},now:()=>{
      calls++;if(mode==='throw'&&calls>1)throw Error(SECRET);return mode==='final'&&calls===3?NaN:0;}});
    const bad={lane:[SECRET,1,1],status:[0,{},1],nan:[0,1,NaN],infinite:[0,1,Infinity],negative:[0,1,-1],unsafe:[0,1,Number.MAX_SAFE_INTEGER+1]};
    if(bad[mode])r.observe(...bad[mode]);
    if(mode==='overflow'){r.observe(0,1,Number.MAX_SAFE_INTEGER);r.observe(0,1,1);}
    if(mode==='sample')r.sample(SECRET);
    assert.throws(()=>r.dispose({complete:true}),fixed);await assert.rejects(r.failure,fixed);assert.equal(closed,1);
    assert.ok(!JSON.stringify(rows).includes(SECRET));assert.ok(!rows.some(row=>row.type==='replay-terminal'));
  }
});

test('constructor origin and header failures close exactly once without exposing errors', async () => {
  const {createReplayRecorder}=await api();
  for(const mode of ['origin-throw','origin-nan','header','close']) {
    let closed=0;
    assert.throws(()=>createReplayRecorder({now:()=>{if(mode==='origin-throw')throw Error(SECRET);return mode==='origin-nan'?NaN:0;},sink:{write(){throw Error(SECRET);},close(){closed++;if(mode==='close')throw Error(SECRET);}}}),fixed);
    assert.equal(closed,1);
  }
});

async function prepared(mode='ok') {
  const {replayOwner}=await api();const rows={pipeline:[],apply:[],replay:[]},closes={pipeline:0,apply:0,replay:0};let imports=0,registered=0,deregistered=0,hooks,failWrite=false;const owners=[];
  const sink=lane=>({write(row){if(mode===lane+'-header'&&row.type.endsWith('header')||failWrite&&lane==='replay')throw Error(SECRET);rows[lane].push(row);},close(){closes[lane]++;if(mode===lane+'-close')throw Error(SECRET);}});
  const pending=preparePipeline({runtimeRoot:PINNED_RUNTIME,sink:sink('pipeline'),applySink:sink('apply'),replaySink:sink('replay'),
    readSource:file=>readFileSync(file,'utf8')+(mode==='hash'||mode==='core-hash'&&file.endsWith('CoreWallet.js')?'\n':''),
    register(h){registered++;hooks=h;if(mode==='register')throw Error(SECRET);return{deregister(){deregistered++;if(mode==='deregister')throw Error(SECRET);}};},
    async importModule(url){const id=imports++;if(mode==='import')throw Error(SECRET);if(mode!=='cached'){if(id<3)pipelineLoaded(id);else owners.push(replayOwner(id-3));}assert.equal(hooks.load(url,{},()=>null).shortCircuit,true);}});
  return{pending,rows,owners,fail(){failWrite=true;},counts:()=>({imports,registered,deregistered,...closes}),hooks:()=>hooks};
}

test('all five sources validate before registration/import; setup failures close all sinks and release owners', async () => {
  for(const mode of ['hash','core-hash','cached','import','register','pipeline-header','apply-header','replay-header']) {
    const h=await prepared(mode);await assert.rejects(h.pending,fixed);
    const c=h.counts();assert.equal(c.pipeline,1);assert.equal(c.apply,1);assert.equal(c.replay,1);
    if(['hash','core-hash','pipeline-header','apply-header','replay-header'].includes(mode)){assert.equal(c.registered,0);assert.equal(c.imports,0);}
    const good=await prepared();(await good.pending).dispose();
  }
});

test('one base pulse pairs four streams and first-epoch counts; retired owners cannot poison successors', async () => {
  const {applyObserve}=await import('../../../scripts/test/midnight_wallet_apply_metrics.mjs');
  const h=await prepared(),p=await h.pending;let pulse,timers=0;const rows=[];
  const base=createRecorder({sink:{write:r=>rows.push(r),close(){}},setInterval(fn){timers++;pulse=fn;return 1;},clearInterval(){timers--;},onSample:p.sample});
  for(const lane of [0,1]){const epoch=pipelineObserve(0,lane);pipelineObserve(1,lane,epoch);pipelineObserve(2,lane,epoch);pipelineObserve(3,lane);pipelineObserve(4,lane,1,1);pipelineObserve(5,lane,1);h.owners[lane].observe(lane,1,7);applyObserve(lane,1,9);pipelineObserve(6,lane,1,11,1,2,1);}
  pulse();assert.equal(timers,1);const elapsed=rows.find(r=>r.type==='sample').elapsedMs;
  for(const lane of ['pipeline','apply','replay'])assert.equal(h.rows[lane].find(r=>r.type===lane+'-sample').baseElapsedMs,elapsed);
  assert.equal(h.rows.pipeline.at(-1).lanes[0].activeEpochs,1);assert.equal(h.rows.replay.at(-1).lanes[0].replayCalls,h.rows.apply.at(-1).lanes[0].helperCalls);
  await base.dispose();p.dispose();assert.equal(timers,0);
  const next=await prepared(),n=await next.pending;
  h.owners[0].observe(SECRET,{},NaN);h.owners[0].clock();p.sample(SECRET);p.dispose();n.sample(2000);n.assertHealthy();
  assert.equal(next.rows.replay.at(-1).lanes[0].replayCalls,0);assert.equal(h.hooks().load('file:///retired',{},()=>42),42);n.dispose();
});

test('sink, close, deregister and abort failures invalidate run and preserve exactly-once cleanup', async () => {
  for(const mode of ['ok','write','replay-close','deregister','abort']) {
    const h=await prepared(mode),p=await h.pending,controller=new AbortController();let release,closed=0;
    const runtime={loadProfile:async()=>({}),async createWalletContext(){if(mode==='abort')await new Promise(r=>{release=r;});return{async close(){closed++;if(mode==='write'){h.fail();p.sample();}}};}};
    const run=runMeasurement({runtime,profilePath:'/mock',durationSeconds:180,pipeline:p,signal:controller.signal});
    if(mode==='abort'){await new Promise(setImmediate);controller.abort();}
    if(mode==='ok')await run;else await assert.rejects(run,fixed);
    if(release){release();await new Promise(setImmediate);}assert.equal(closed,1);
    for(const lane of ['pipeline','apply','replay'])assert.equal(h.counts()[lane],1);
    assert.equal(h.counts().deregistered,1);p.dispose();await new Promise(setImmediate);
  }
});

test('clock faults preserve exact original result/error; owner registration and duplicate loads fail closed', async () => {
  const {createReplayRecorder,activateReplay,replayOwner,REPLAY_SOURCE_PINS,transformReplaySource}=await api();
  for(const id of [0,1])for(const throws of [false,true])for(const point of [2,3]) {
    let reads=0,closed=0;const error=Error(SECRET),rows=[],result=id===0?{}:{utxos:[]};
    const r=createReplayRecorder({now:()=>{if(++reads===point)throw Error(SECRET);return 0;},sink:{write:row=>rows.push(row),close(){closed++;}}});
    const fn=method(transformReplaySource(id,original(REPLAY_SOURCE_PINS[id])),id,{pickAllCoins:x=>x,updateWithCoins:()=>({})},r);
    const wallet={pendingDust:[],state:{replayEvents(){if(throws)throw error;return id===0?result:{processTtls:()=>result};}}};
    if(throws)assert.throws(()=>fn(wallet,{},[]),e=>e===error);else assert.equal(fn(wallet,{},[]).state,result);
    await assert.rejects(r.failure,fixed);assert.throws(()=>r.dispose(),fixed);assert.equal(closed,1);assert.ok(!JSON.stringify(rows).includes(SECRET));
  }
  for(const id of [-1,2,SECRET]) {
    const r=createReplayRecorder({sink:{write(){},close(){}},now:()=>0});const deactivate=activateReplay(r);
    assert.throws(()=>activateReplay(r),fixed);replayOwner(id);await assert.rejects(r.failure,fixed);deactivate();assert.throws(()=>r.dispose(),fixed);
  }
  const r=createReplayRecorder({sink:{write(){},close(){}},now:()=>0});const deactivate=activateReplay(r);
  replayOwner(0);replayOwner(1);r.assertLoaded();replayOwner(1);assert.throws(r.assertLoaded,fixed);deactivate();assert.throws(()=>r.dispose(),fixed);
});

test('concurrent preparation admits one owner; replay cannot run without apply; every sink closes once', async () => {
  const attempts=await Promise.all([prepared(),prepared()]);const results=await Promise.allSettled(attempts.map(x=>x.pending));
  assert.equal(results.filter(x=>x.status==='fulfilled').length,1);
  for(const result of results)if(result.status==='fulfilled')result.value.dispose();
  for(const h of attempts)for(const lane of ['pipeline','apply','replay'])assert.equal(h.counts()[lane],1);
  let closed=0,registered=0;
  await assert.rejects(preparePipeline({runtimeRoot:PINNED_RUNTIME,sink:{close(){closed++;}},replaySink:{close(){closed++;}},register(){registered++;}}),fixed);
  assert.equal(closed,2);assert.equal(registered,0);
});

test('CLI four-stream success, all final failures and cancellation have one authority; disabled replay never imports; actual SDK imports denied', () => {
  const dir=realpathSync(mkdtempSync(join(tmpdir(),'replay-cli-')));
  const helper=new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs',import.meta.url);
  const pipeline=new URL('../../../scripts/test/midnight_wallet_pipeline_metrics.mjs',import.meta.url);
  const replay=new URL('../../../scripts/test/midnight_wallet_replay_metrics.mjs',import.meta.url);
  const base=pathToFileURL(PINNED_RUNTIME+'/share/cabol/midnight/').href;
  const modes=['success','off','replay-open','base-sample','base-terminal','base-close','pipeline-sample','pipeline-terminal','pipeline-close',
    'apply-header','apply-sample','apply-terminal','apply-close','replay-header','replay-sample','replay-final-sample','replay-terminal','replay-close',
    'hook','signal','context','cached','final-nan','final-infinite','final-negative','final-unsafe','final-throw'];
  try {
    for(const mode of modes) {
      const paths=Object.fromEntries(['base','pipeline','apply','replay'].map(lane=>[lane,join(dir,mode+'-'+lane)]));
      const cleanup=join(dir,mode+'-cleanup');if(mode==='replay-open')writeFileSync(paths.replay,'reserved');
      const fixtures={
        [base+'config.mjs']:'export async function loadProfile(){return {};}',
        [base+'loader.mjs']:'export function installRuntimeResolver(){}',
        [base+'wallet.mjs']:`export async function createWalletContext(options){if(options.requiredTokenKinds.join(',')!=='shielded,unshielded,dust')throw Error('readiness changed');${mode==='context'?`throw Error('${SECRET}');`:''}return{async close(){}};}`,
      };
      const loader=join(dir,mode+'-loader.mjs');
      writeFileSync(loader,`import {registerHooks} from 'node:module';
        const fixtures=${JSON.stringify(fixtures)},mode=${JSON.stringify(mode)};
        registerHooks({load(url,context,next){
          if(url in fixtures)return{format:'module',shortCircuit:true,source:fixtures[url]};
          if(url.includes('/node_modules/'))throw Error('SDK imports prohibited');
          if(mode==='off'&&url===${JSON.stringify(replay.href)})throw Error('replay must stay default off');
          const result=next(url,context);let source=String(result.source);
          if(url===${JSON.stringify(pipeline.href)}) {
            source=source.replace('register = registerHooks','register = mockRegister')
              .replace('importModule = url => import(url)',"importModule = async () => { const id=mockImports++;if (mode !== 'cached') {if(id<3)pipelineLoaded(id);else (await import('./midnight_wallet_replay_metrics.mjs')).replayOwner(id-3);} }");
            source+=${JSON.stringify(`
              import {appendFileSync} from 'node:fs';
              const mode=${JSON.stringify(mode)};let mockImports=0;
              function mockRegister(){return{deregister(){appendFileSync(${JSON.stringify(cleanup)},'hook\\n');if(mode==='hook')throw Error('${SECRET}');}};}
            `)};
          } else if(url===${JSON.stringify(replay.href)}&&mode.startsWith('final-')) {
            const value={'final-nan':'NaN','final-infinite':'Infinity','final-negative':'-1','final-unsafe':'Number.MAX_SAFE_INTEGER+1','final-throw':"(()=>{throw Error('${SECRET}');})()"}[mode];
            source=source.replace('now = () => performance.now()','now = finalClock');
            source+=';let clockReads=0;function finalClock(){return ++clockReads===4?('+value+'):0;}';
          } else if(url===${JSON.stringify(helper.href)}) {
            source=source.replace('pipelineSink = openMetricsSink(options.pipelineMetricsPath)',"pipelineSink = faultSink(openMetricsSink(options.pipelineMetricsPath),'pipeline')")
              .replace('applySink = openMetricsSink(options.applyMetricsPath)',"applySink = faultSink(openMetricsSink(options.applyMetricsPath),'apply')")
              .replace('replaySink = openMetricsSink(options.replayMetricsPath)',"replaySink = faultSink(openMetricsSink(options.replayMetricsPath),'replay')")
              .replace('sink: openMetricsSink(options.metricsPath)',"sink: faultSink(openMetricsSink(options.metricsPath),'base')");
            source+=${JSON.stringify(`
              import {appendFileSync} from 'node:fs';
              const mode=${JSON.stringify(mode)};let replaySamples=0;
              function faultSink(sink,lane){return{
                write(row){
                  if(row.type==='replay-sample'&&++replaySamples===2&&mode==='replay-final-sample')throw Error('${SECRET}');
                  if(mode===lane+'-header'&&row.type.endsWith('header')||mode===lane+'-sample'&&row.type.endsWith('sample')||mode===lane+'-terminal'&&row.type.endsWith('terminal'))throw Error('${SECRET}');sink.write(row);
                },close(){sink.close();appendFileSync(${JSON.stringify(cleanup)},lane+'\\n');if(mode===lane+'-close')throw Error('${SECRET}');if(mode==='signal'&&lane==='replay')process.emit('SIGTERM');}
              };}
            `)};
            const at=source.indexOf('if (process.argv[1]'),end=source.indexOf('\\n',at),call=source.slice(at,end);
            source=source.slice(0,at)+source.slice(end)+'\\n'+call;
          } else return result;
          return{...result,source};
        }});`);
      const cli=['--import',loader,helper.pathname,PINNED_RUNTIME,'/mock','180','--metrics',paths.base,'--pipeline-metrics',paths.pipeline,'--apply-metrics',paths.apply];
      if(mode!=='off')cli.push('--replay-metrics',paths.replay);
      const child=spawnSync(process.execPath,cli,{encoding:'utf8',timeout:5000,env:{}}),ok=['success','off'].includes(mode);
      assert.equal(child.status,ok?0:1,mode+child.stderr);
      assert.deepEqual(JSON.parse(child.stdout),{format:'cabol-wallet-sync-observation',version:1,complete:ok,code:ok?'COMPLETE':'MEASUREMENT_FAILED'},mode);assert.equal(child.stderr,'');
      if(mode==='off')assert.equal(existsSync(paths.replay),false);
      const counts=readFileSync(cleanup,'utf8').trim().split('\n').sort();
      const expected=mode==='replay-open'?['apply','pipeline']:['apply-header','replay-header'].includes(mode)?['apply','pipeline','replay']:mode==='cached'?['apply','hook','pipeline','replay']:mode==='off'?['apply','base','hook','pipeline']:['apply','base','hook','pipeline','replay'];
      assert.deepEqual(counts,expected,mode);
      for(const lane of ['base','pipeline','apply','replay']) {
        if(!existsSync(paths[lane])||mode==='replay-open')continue;
        const contents=readFileSync(paths[lane],'utf8').trim();assert.ok(!contents.includes(SECRET));
        for(const row of contents?contents.split('\n').map(JSON.parse):[])if(row.type.endsWith('terminal')) {
          assert.equal(row.complete,0);assert.equal(row.provisional,1);assert.equal(row.completionAuthority,'cli');
        }
      }
      if(mode.startsWith('final-'))assert.ok(!readFileSync(paths.replay,'utf8').includes('replay-terminal'));
    }
  } finally {rmSync(dir,{recursive:true,force:true});}
});
