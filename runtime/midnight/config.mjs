// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFile } from 'node:fs/promises';
import { resolve, isAbsolute } from 'node:path';

const messages = Object.freeze({INPUT:['Invalid runtime input',2],ENVIRONMENT:['Runtime environment unavailable',4],PACKAGE:['Invalid contract package',3],REJECT:['Contract execution rejected',5],PENDING:['Transaction outcome unresolved',7],CHAIN:['Transaction failed on chain',6],INTERNAL:['Runtime operation failed',1],RESERVED:['Dependent state is reserved by an unresolved operation',7],REVISION:['Private state revision conflict',7],WITNESS:['Invalid witness callback or value',2]});
export class RuntimeError extends Error {
 constructor(kind='INTERNAL') {const [message,exitCode]=messages[kind]??messages.INTERNAL;super(message);this.code=`MIDNIGHT-PRODUCT-${kind}`;this.exitCode=exitCode;}
}
// Never copy SDK messages, stack traces, URLs, causes, or arbitrary error fields.
export function redactError({error}) {return error instanceof RuntimeError?{code:error.code,message:error.message,exitCode:error.exitCode}:{code:'MIDNIGHT-PRODUCT-ENVIRONMENT',message:messages.ENVIRONMENT[0],exitCode:4};}
export function fail(kind) {throw new RuntimeError(kind);}
export function identifier(value) {if(typeof value!=='string'||!value.length||value.length>512||/[\x00-\x1f]/.test(value))fail('INPUT');return value;}
export async function readSecret({path}) {try {if(!isAbsolute(path))fail('INPUT');const value=(await readFile(path,'utf8')).trim();if(!value)fail('ENVIRONMENT');return value;}catch{fail('ENVIRONMENT');}}
export const runtimePins=Object.freeze({nodeMajor:24,compactRuntime:'0.16.0',compactJs:'2.5.0',midnightJs:'4.0.4',walletFacade:'3.0.0',proofServer:'8.0.3'});
export function validateProfile({profile,network,requireWallet=false}) {
 if(!profile||profile.format!=='cabol-midnight-profile'||profile.version!==1)fail('INPUT');
 identifier(profile.networkId);identifier(profile.name);
 if(network!==undefined&&profile.networkId!==network)fail('INPUT');
 if(!['devnet','preprod'].includes(profile.networkId))fail('ENVIRONMENT');
 for(const [key,value] of Object.entries(runtimePins))if(profile.runtime?.[key]!==value)fail('ENVIRONMENT');
 if(profile.zkir?.version!=='2.1.0'||profile.serializer?.kind!=='cabol-ocaml'||profile.serializer?.major!==2||profile.serializer?.minor!==profile.irMinor||![0,1].includes(profile.irMinor))fail('ENVIRONMENT');
 for(const key of ['rpc','indexer','indexerWS','proofServer']) {try {const u=new URL(profile.endpoints?.[key]);if(!(key==='indexerWS'?['ws:','wss:']:['http:','https:','ws:','wss:']).includes(u.protocol))fail('INPUT');}catch{fail('INPUT');}}
 for(const key of ['toolSeconds','walletSyncSeconds','transactionSeconds'])if(!Number.isSafeInteger(profile.timeouts?.[key])||profile.timeouts[key]<1)fail('INPUT');
 for(const ref of Object.values(profile.credentials??{}))if(!ref||typeof ref!=='object'||!isAbsolute(ref.tokenFile??'')||typeof ref.header!=='string'||!/^[-A-Za-z0-9]+$/.test(ref.header))fail('INPUT');
 if(requireWallet)for(const key of ['seedFile','passwordFile'])if(!isAbsolute(profile.wallet?.[key]??''))fail('ENVIRONMENT');
 return structuredClone(profile);
}
/** Explicit path > active profile > canonical environment > legacy environment. */
export async function loadProfile({stateDirectory,profilePath,network,env=process.env,requireWallet=false}) {
 try {
 let selected=profilePath;
 if(!selected&&network)selected=resolve(stateDirectory,'profiles',`${identifier(network)}.json`);
 if(!selected) {try {const active=JSON.parse(await readFile(resolve(stateDirectory,'profiles','active.json'),'utf8'));selected=active.profilePath;if(!isAbsolute(selected??''))fail('INPUT');}catch(e){if(e.code!=='ENOENT')throw e;}}
 selected??=env.CABOL_MIDNIGHT_PROFILE??env.CABOL_MIDNIGHT_OFFICIAL_PROFILE;
 if(!selected)fail('ENVIRONMENT');
 return validateProfile({profile:JSON.parse(await readFile(selected,'utf8')),network,requireWallet});
 }catch(e){if(e instanceof RuntimeError)throw e;fail('ENVIRONMENT');}
}
/** Explicit credential file references are resolved only at provider startup. */
export async function credentialHeaders({profile,endpoint}) {const ref=profile.credentials?.[endpoint];return ref?{[ref.header]:await readSecret({path:ref.tokenFile})}:{};}
export async function withDeadline({deadlineEpochMs,action}) {
 const remaining=deadlineEpochMs-Date.now();if(!Number.isSafeInteger(deadlineEpochMs)||remaining<=0)fail('PENDING');
 const controller=new AbortController();let timer;
 try{return await Promise.race([Promise.resolve().then(()=>action(controller.signal)),new Promise((_,reject)=>{timer=setTimeout(()=>{controller.abort();reject(new RuntimeError('PENDING'));},Math.min(remaining,2147483647));})]);}finally{clearTimeout(timer);}
}
