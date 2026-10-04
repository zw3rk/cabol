import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync, spawn } from 'node:child_process';
import { mkdtemp, mkdir, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { parseRequest } from '../../../runtime/midnight/runner.mjs';
const runner = resolve('runtime/midnight/runner.mjs');
const base = {format:'cabol-midnight-product-request',version:1,operation:'describe',stateDirectory:'/tmp/state $; space',deadlineEpochMs:Date.now()+60000,validatedBundle:{}};
const invoke = (input, args=[]) => spawnSync(process.execPath, [runner,...args], {cwd:tmpdir(), input, encoding:'utf8', timeout:3000,env:{PATH:'/usr/bin:/bin'}});
test('strict wire parser accepts scalar types and rejects malformed/duplicate/unknown shapes', () => {
  assert.equal(parseRequest(JSON.stringify(base)).operation,'describe');
  assert.equal(parseRequest(JSON.stringify({...base,arguments:[{kind:'uint',decimal:'00042'}]})).arguments[0].decimal,'00042');
  const bad = [null,[],{...base,version:2},{...base,unknown:true},{...base,operation:'__proto__'},{...base,stateDirectory:'relative'},{...base,arguments:[{kind:'vector',elements:[]}]},{...base,arguments:[{kind:'uint',decimal:18446744073709551615}]},{...base,operation:'deploy'},{...base,argumentsFile:'/tmp/unread-arguments.json'},{...base,arguments:[{kind:'__proto__','[object Object]':true}]}];
  for(const value of bad) assert.throws(()=>parseRequest(JSON.stringify(value)));
  for(const value of ['{"format":1,"for\\u006dat":2}',JSON.stringify(base)+' {}','{"nested":{"x":1,"x":2}}','[1,]','{"x":01}',' '.repeat(8*1024*1024+1)]) assert.throws(()=>parseRequest(value));
});
test('UUID utility works outside checkout without SDK or state/profile', () => {
  const r=invoke('', ['--new-operation-id']);assert.equal(r.status,0);assert.match(r.stdout,/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\n$/);assert.equal(r.stderr,'');
});
test('operation and scalar kind are exact strings before operation-specific checks', () => {
  const deploy={...base,operation:'deploy',operationId:'known-operation'};
  assert.equal(parseRequest(JSON.stringify(deploy)).operation,'deploy');
  assert.throws(()=>parseRequest(JSON.stringify({...base,operation:'deploy'})));
  for(const operation of [['deploy'],['describe'],{toString:'deploy'},null,1])
    assert.throws(()=>parseRequest(JSON.stringify({...base,operation})));
  assert.throws(()=>parseRequest(JSON.stringify({...deploy,operation:['deploy']})));
  assert.throws(()=>parseRequest(JSON.stringify({...base,arguments:[{kind:['uint'],decimal:'42'}]})));
  assert.equal(parseRequest(JSON.stringify({...base,arguments:[{kind:'uint',decimal:'42'}]})).arguments[0].kind,'uint');
});
test('malformed request emits exactly one redacted result',()=>{
  const r=invoke('{"secret":"CANARY","secret":1}');assert.equal(r.status,2);assert.equal(r.stdout.trim().split('\n').length,1);assert.equal(JSON.parse(r.stdout).error.code,'MIDNIGHT-PRODUCT-INPUT');assert.ok(!r.stderr.includes('CANARY'));
});
test('invalid UTF-8 is an input error',()=>{assert.equal(invoke(Buffer.from([0xff])).status,2);});
test('expired deadline runs before providers or imports',()=>{
  const r=invoke(JSON.stringify({...base,deadlineEpochMs:1}));assert.equal(r.status,7);assert.equal(JSON.parse(r.stdout).error.code,'MIDNIGHT-PRODUCT-PENDING');
});
test('one-shot flush exits despite live timer; errors redact arbitrary values',async()=>{
  const dir=await mkdtemp(join(tmpdir(),'cabol runner $; '));
  try {
    const p=join(dir,'stub.mjs');await writeFile(p,`import {runOneShot} from ${JSON.stringify(new URL('../../../runtime/midnight/runner.mjs',import.meta.url).href)}; await runOneShot({execute:async()=>{setInterval(()=>{},100);console.log('SECRET');process.stdout.write('SECRET');process.stderr.write('SECRET');return {value:'public'};}});`);
    const r=spawnSync(process.execPath,[p],{input:JSON.stringify(base),encoding:'utf8',timeout:3000,cwd:dir,env:{PATH:'/usr/bin:/bin'}});
    assert.equal(r.status,0);assert.deepEqual(JSON.parse(r.stdout).result,{value:'public'});assert.equal(r.stderr,'');
    await writeFile(p,`import {runOneShot} from ${JSON.stringify(new URL('../../../runtime/midnight/runner.mjs',import.meta.url).href)}; await runOneShot({execute:async()=>{throw Error('SECRET');}});`);
    const bad=spawnSync(process.execPath,[p],{input:JSON.stringify(base),encoding:'utf8',timeout:3000});assert.equal(bad.status,4);assert.ok(!(bad.stdout+bad.stderr).includes('SECRET'));
  } finally {await rm(dir,{recursive:true,force:true});}
});
test('SIGTERM while input is open terminates only owned child',async()=>{
  const source=`import {runOneShot} from ${JSON.stringify(new URL('../../../runtime/midnight/runner.mjs',import.meta.url).href)}; runOneShot(); process.send('ready');`;
  const p=spawn(process.execPath,['--input-type=module','-e',source],{cwd:tmpdir(),env:{PATH:'/usr/bin:/bin'},stdio:['pipe','pipe','pipe','ipc']});let stdout='';p.stdout.on('data',x=>stdout+=x);
  await new Promise(r=>p.once('message',r));p.kill('SIGTERM');const code=await new Promise(r=>p.on('exit',r));assert.equal(code,7);assert.equal(JSON.parse(stdout).error.code,'MIDNIGHT-PRODUCT-PENDING');
});
