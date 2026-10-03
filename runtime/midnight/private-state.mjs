// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { mkdir } from 'node:fs/promises';
import { join } from 'node:path';
import { fail, identifier, RuntimeError } from './config.mjs';
import { keyOf, withStateLock } from './journal.mjs';

/** SDK encrypted Level storage is the only production storage implementation.
 * One encrypted envelope atomically holds state, revision, recovery and commit
 * markers. A journal retry therefore cannot apply a private-state update twice. */
export async function createPrivateStore({stateDirectory,networkId,accountId,passwordProvider,providerFactory}) {
 identifier(networkId);identifier(accountId);if(typeof passwordProvider!=='function')fail('ENVIRONMENT');
 const root=join(stateDirectory,'private',keyOf(networkId,accountId));await mkdir(root,{recursive:true,mode:0o700});
 if(!providerFactory){try{({levelPrivateStateProvider:providerFactory}=await import('@midnight-ntwrk/midnight-js-level-private-state-provider'));}catch{fail('ENVIRONMENT');}}
 const provider=providerFactory({midnightDbName:join(root,'encrypted'),accountId,privateStateStoreName:'runtime-v1',signingKeyStoreName:'maintenance-v1',privateStoragePasswordProvider:passwordProvider});
 const access=({contractAddress,privateStateId},fn)=>withStateLock({stateDirectory,action:async()=>{
  identifier(contractAddress);identifier(privateStateId);provider.setContractAddress(contractAddress);
  try{const current=await provider.get(privateStateId)??{version:1,revision:0,state:null,recovery:{},commits:{}};if(current.version!==1||!Number.isSafeInteger(current.revision))fail('ENVIRONMENT');return await fn(current,()=>provider.set(privateStateId,current));}catch(e){if(e instanceof RuntimeError)throw e;fail('ENVIRONMENT');}
 }});
 return {
  networkId,accountId,
  read:scope=>access(scope,async c=>({revision:c.revision,state:structuredClone(c.state)})),
  stageRecovery:options=>access(options,async(c,save)=>{identifier(options.operationId);if(c.commits[options.operationId]!==undefined)fail('REVISION');c.recovery[options.operationId]=structuredClone(options.recovery);await save();}),
  getRecovery:options=>access(options,async c=>{const r=c.recovery[options.operationId];if(!r)fail('ENVIRONMENT');return structuredClone(r);}),
  commitOperation:options=>access(options,async(c,save)=>{
   if(c.commits[options.operationId]!==undefined)return c.commits[options.operationId];
   if(c.revision!==options.expectedStateRevision)fail('REVISION');
   const recovery=c.recovery[options.operationId];if(!recovery||!Object.hasOwn(recovery,'nextPrivateState'))fail('ENVIRONMENT');
   c.state=structuredClone(recovery.nextPrivateState);c.revision++;c.commits[options.operationId]=c.revision;
   // Keep encrypted maintenance material available after commit and retry.
   await save();return c.revision;
  }),
  getSigningKey:async({contractAddress})=>withStateLock({stateDirectory,action:async()=>{try{return await provider.getSigningKey(contractAddress);}catch{fail('ENVIRONMENT');}}}),
  setSigningKey:async({contractAddress,signingKey})=>withStateLock({stateDirectory,action:async()=>{try{await provider.setSigningKey(contractAddress,signingKey);}catch{fail('ENVIRONMENT');}}}),
 };
}
