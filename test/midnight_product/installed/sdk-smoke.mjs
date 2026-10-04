// Run with the installed Nix runtime root, never the prepared spike tree.
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { spawn } from 'node:child_process';
import { readFile, mkdtemp, mkdir, writeFile, rm, realpath } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { tmpdir } from 'node:os';
import { createHash } from 'node:crypto';
const root=await realpath(resolve(process.argv[2]));
const uri=name=>pathToFileURL(join(root,name)).href;
const lock=JSON.parse(await readFile(join(root,'package-lock.json')));
const copies=Object.entries(lock.packages).filter(([name])=>name.endsWith('/compact-runtime'));
assert.deepEqual(copies.map(([name,p])=>[name,p.version]),[['node_modules/@midnight-ntwrk/compact-runtime','0.16.0']]);
const {installRuntimeResolver,loadCheckedContract}=await import(uri('loader.mjs'));
installRuntimeResolver();
const runtime=await import(uri('node_modules/@midnight-ntwrk/compact-runtime/dist/index.js'));
const temp=await realpath(await mkdtemp(join(tmpdir(),'cabol installed SDK $; ')));
const hash=x=>createHash('sha256').update(x).digest('hex');
try {
  await mkdir(join(temp,'contract'));
  const source=`import * as runtime from '@midnight-ntwrk/compact-runtime'; export {runtime}; export class Contract { initialState(){return {}} }`;
  const abi={format:'cabol-midnight-abi',version:1,abiSchemaVersion:3,declarationAbi:{version:3,entries:[],witnessCallbacks:[],storage:[]}};
  const files=[];
  for(const [path,content] of [['contract/index.js',source],['contract.midnight-abi.json',JSON.stringify(abi)]]) {await writeFile(join(temp,path),content);files.push({path,size:Buffer.byteLength(content),sha256:hash(content)});}
  const manifest={files,circuits:[]},text=JSON.stringify(manifest)+'\n';await writeFile(join(temp,'manifest.json'),text);
  const loaded=await loadCheckedContract({validatedBundle:{format:'cabol-midnight-validated-bundle',version:1,root:temp,packageDigest:hash(text),manifest,files,circuits:[]}});
  assert.equal(loaded.module.runtime,runtime);
  // Resolve a runtime import whose parent is compact-js, which upstream declares
  // 0.15.0. Both bare imports must return exactly the same module namespace.
  const {registerHooks}=await import('node:module');
  const probe=uri('node_modules/@midnight-ntwrk/compact-js/runtime-probe.mjs');
  const hook=registerHooks({resolve(specifier,context,next){if(specifier===probe)return {url:probe,shortCircuit:true};return next(specifier,context);},load(url,context,next){if(url===probe)return {format:'module',source:"export * as runtime from '@midnight-ntwrk/compact-runtime'",shortCircuit:true};return next(url,context);}});
  try {assert.equal((await import(probe)).runtime,runtime);} finally {hook.deregister();}
  for(const p of ['compact-js','midnight-js-contracts','wallet-sdk-facade','ledger-v8']) {
    const pkg=JSON.parse(await readFile(join(root,'node_modules/@midnight-ntwrk',p,'package.json')));
    assert.equal(pkg.version,lock.packages[`node_modules/@midnight-ntwrk/${p}`].version);
  }
  const profile=JSON.parse(await readFile(new URL('../fixtures/protocol-v1.json',import.meta.url))).profile;
  let requests=0;
  const server=createServer((req,res)=>{requests++;req.resume();res.setHeader('content-type','application/json');res.end(JSON.stringify({data:{transactions:[]}}));});
  await new Promise(r=>server.listen(0,'127.0.0.1',r));
  const port=server.address().port;
  profile.endpoints.indexer=`http://127.0.0.1:${port}/graphql`;profile.endpoints.indexerWS=`ws://127.0.0.1:${port}/ws`;
  async function run(mode) {
    const before=requests;
    const source=`import {runOneShot} from ${JSON.stringify(uri('runner.mjs'))}; import {createPublicDataProvider} from ${JSON.stringify(uri('wallet.mjs'))}; const p=await createPublicDataProvider({profile:${JSON.stringify(profile)}}); const done=runOneShot({execute:async()=>{const pending=p.watchForTxData('0'.repeat(64));pending.catch(()=>{});if(${JSON.stringify(mode)}==='deadline')return pending;await new Promise(r=>setTimeout(r,1400));return {public:true};}}); process.send('ready'); await done;`;
    const child=spawn(process.execPath,['--input-type=module','-e',source],{cwd:temp,env:{PATH:'/usr/bin:/bin'},stdio:['pipe','pipe','pipe','ipc']});
    let stdout='',stderr='';child.stdout.on('data',d=>stdout+=d);child.stderr.on('data',d=>stderr+=d);
    let timer=setTimeout(()=>child.kill('SIGKILL'),30000);
    const exitPromise=new Promise(r=>child.once('exit',(...x)=>r(x)));
    await Promise.race([new Promise(r=>child.once('message',r)),exitPromise.then(()=>{throw Error('SDK fixture failed before readiness');})]);
    clearTimeout(timer);timer=setTimeout(()=>child.kill('SIGKILL'),7000);
    child.stdin.end(JSON.stringify({format:'cabol-midnight-product-request',version:1,operation:'describe',stateDirectory:temp,deadlineEpochMs:Date.now()+3500,validatedBundle:{}}));
    const [code,signal]=await exitPromise;clearTimeout(timer);
    assert.equal(signal,null);assert.equal(code,mode==='deadline'?7:0,stderr);
    assert.ok(requests-before>=2,'real SDK must have polled localhost at least twice');
    const message=JSON.parse(stdout);assert.equal(message.ok,mode!=='deadline');
    const stopped=requests;await new Promise(r=>setTimeout(r,1200));assert.equal(requests,stopped,'polling must stop at child exit');
  }
  try {await run('return');await run('deadline');}finally{server.closeAllConnections();await new Promise(r=>server.close(r));}
  console.log('Installed singleton runtime and pinned SDK HTTP polling cleanup: PASS');
} finally {await rm(temp,{recursive:true,force:true});}
