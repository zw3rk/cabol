import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, mkdir, writeFile, rm, cp, symlink, realpath } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { loadCheckedContract } from '../../../runtime/midnight/loader.mjs';
const hash = x=>createHash('sha256').update(x).digest('hex');
async function fixture({ assets = {}, circuits = [] } = {}) {
 const root=await realpath(await mkdtemp(join(tmpdir(),'checked bundle $; ')));
 await mkdir(join(root,'contract'));
 const source='export class Contract { initialState() { return {}; } }; export const ledger=()=>({}), pureCircuits={}, contractReferenceLocations={}, contractName="fixture";';
 const abi={format:'cabol-midnight-abi',version:1,abiSchemaVersion:3,contract:'fixture',declarationAbi:{version:3,entries:[],witnessCallbacks:[],storage:[]}};
 const files=[];
 for(const [path,content] of [['contract/index.js',source],['contract.midnight-abi.json',JSON.stringify(abi)],...Object.entries(assets)]) {await mkdir(dirname(join(root,path)),{recursive:true});await writeFile(join(root,path),content);files.push({path,sha256:hash(content),size:Buffer.byteLength(content)});}
 const manifest={files,circuits},text=JSON.stringify(manifest)+'\n';await writeFile(join(root,'manifest.json'),text);
 return {format:'cabol-midnight-validated-bundle',version:1,root,packageDigest:hash(text),manifest,files,circuits};
}
test('checked snapshot loads outside checkout and supports relocated checked descriptor',async()=>{
 const b=await fixture(), dest=b.root+' relocated';try {const loaded=await loadCheckedContract({validatedBundle:b});assert.equal(loaded.module.contractName,'fixture');assert.equal(typeof loaded.module.Contract.prototype.initialState,'function');await cp(b.root,dest,{recursive:true});assert.equal((await loadCheckedContract({validatedBundle:{...b,root:dest}})).root,dest);}finally{await rm(b.root,{recursive:true,force:true});await rm(dest,{recursive:true,force:true});}
});
test('tamper, descriptor mismatch, traversal and internal symlink fail before import',async()=>{
 const b=await fixture();try {
  for(const changed of [{...b,packageDigest:'0'.repeat(64)},{...b,circuits:[{}]},{...b,manifest:{}},{...b,files:[...b.files,{path:'../bad',size:1,sha256:'0'.repeat(64)}]}]) await assert.rejects(loadCheckedContract({validatedBundle:changed}),{code:'MIDNIGHT-PRODUCT-PACKAGE'});
  await writeFile(join(b.root,'contract/index.js'),'globalThis.H_INSTALLED_UNCHECKED=true;');await assert.rejects(loadCheckedContract({validatedBundle:b}));assert.equal(globalThis.H_INSTALLED_UNCHECKED,undefined);
 }finally{await rm(b.root,{recursive:true,force:true});}
 const s=await fixture();try {await cp(join(s.root,'contract'),join(s.root,'other'),{recursive:true});await rm(join(s.root,'contract'),{recursive:true});await symlink('other',join(s.root,'contract'));await assert.rejects(loadCheckedContract({validatedBundle:s}));}finally{await rm(s.root,{recursive:true,force:true});}
});

test('bound proving assets retain verified bytes after mutation and return isolated copies',async()=>{
 const assets={'keys/go.verifier':Buffer.from([1,2]),'keys/go.prover':Buffer.from([5,6]),'zkir/go.bzkir':Buffer.from([7,8])};
 const b=await fixture({assets,circuits:[{compactName:'go',class:'provable',requiredAssets:Object.keys(assets)}]});
 try {
  const loaded=await loadCheckedContract({validatedBundle:b}), provider=loaded.zkConfigProvider;
  assert.ok(Object.isFrozen(provider));assert.ok(Object.isFrozen(loaded.circuits));
  await writeFile(join(b.root,'keys/go.verifier'),Buffer.from([3,4]));
  assert.deepEqual(await provider.getVerifierKey('go'),new Uint8Array([1,2]));
  assert.notDeepEqual(await provider.getVerifierKey('go'),new Uint8Array([3,4]));
  const exposed=await provider.getVerifierKey('go');exposed[0]=99;
  assert.deepEqual(await provider.getVerifierKey('go'),new Uint8Array([1,2]));
  assert.deepEqual((await provider.get('go')).zkir,new Uint8Array([7,8]));
  assert.deepEqual(await provider.getVerifierKeys(['go']),[['go',new Uint8Array([1,2])]]);
  assert.equal(provider.asKeyMaterialProvider(),provider);
  for(const name of ['unknown','../go','constructor'])await assert.rejects(provider.getVerifierKey(name),{code:'MIDNIGHT-PRODUCT-PACKAGE'});
  await assert.rejects(loadCheckedContract({validatedBundle:b}),{code:'MIDNIGHT-PRODUCT-PACKAGE'});
 } finally {await rm(b.root,{recursive:true,force:true});}
});
