// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { randomUUID } from 'node:crypto';
import { isAbsolute } from 'node:path';
import { pathToFileURL } from 'node:url';
import { fail, redactError, loadProfile, withDeadline } from './config.mjs';

const MAX_REQUEST_BYTES = 8 * 1024 * 1024;
const required = ['format', 'version', 'operation', 'stateDirectory', 'deadlineEpochMs'];
const optional = ['profilePath', 'network', 'validatedBundle', 'address', 'entrypoint', 'arguments', 'argumentsFile', 'scenariosFile', 'witnessConfigPath', 'operationId'];
const operations = {
  deploy: ['deploy.mjs', 'deploy'], call: ['call.mjs', 'call'], read: ['read.mjs', 'read'],
  describe: ['describe.mjs', 'describe'], prove: ['prove.mjs', 'prove'],
  'transaction-status': ['reconcile.mjs', 'transactionStatus'],
  'transaction-resume': ['reconcile.mjs', 'transactionResume'],
};
/** JSON.parse accepts duplicate keys. Parse the bounded wire grammar explicitly
 * so escaped duplicate keys and duplicates nested in descriptors also fail. */
export function parseRequest(text) {
  if (typeof text !== 'string' || Buffer.byteLength(text) > MAX_REQUEST_BYTES) fail('INPUT');
  let pos = 0;
  const space = () => { while (/[\x20\t\r\n]/.test(text[pos] ?? '') && pos < text.length) pos++; };
  function value(depth = 0) {
    if (depth > 64) fail('INPUT');
    space();
    if (text[pos] === '"') {
      const start = pos++;
      while (pos < text.length) {
        const ch = text[pos++];
        if (ch === '\\') pos++;
        else if (ch === '"') { try { return JSON.parse(text.slice(start, pos)); } catch { fail('INPUT'); } }
      }
      fail('INPUT');
    }
    if (text[pos] === '{' || text[pos] === '[') {
      const object = text[pos++] === '{', close = object ? '}' : ']';
      const out = object ? Object.create(null) : [], keys = new Set();
      space();
      if (text[pos] === close) { pos++; return out; }
      for (;;) {
        if (object) {
          space(); if (text[pos] !== '"') fail('INPUT');
          const key = value(depth + 1); space();
          if (keys.has(key) || text[pos++] !== ':') fail('INPUT');
          keys.add(key); out[key] = value(depth + 1);
        } else out.push(value(depth + 1));
        space();
        if (text[pos] === close) { pos++; return out; }
        if (text[pos++] !== ',') fail('INPUT');
      }
    }
    const match = /^(?:true|false|null|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)/.exec(text.slice(pos));
    if (!match) fail('INPUT');
    pos += match[0].length; return JSON.parse(match[0]);
  }
  const request = value(); space();
  if (pos !== text.length) fail('INPUT');
  return validateRequest(request);
}
export function validateRequest(r) {
  if (!r || typeof r !== 'object' || Array.isArray(r) ||
      required.some((k) => !Object.hasOwn(r, k)) || Object.keys(r).some((k) => ![...required, ...optional].includes(k)) ||
      r.format !== 'cabol-midnight-product-request' || r.version !== 1 ||
      typeof r.operation !== 'string' || !Object.hasOwn(operations, r.operation) ||
      !Number.isSafeInteger(r.deadlineEpochMs) || r.deadlineEpochMs <= 0) fail('INPUT');
  for (const key of ['stateDirectory', 'profilePath', 'argumentsFile', 'scenariosFile', 'witnessConfigPath'])
    if (r[key] !== undefined && (typeof r[key] !== 'string' || !isAbsolute(r[key]) || /[\x00-\x1f]/.test(r[key]))) fail('INPUT');
  for (const key of ['entrypoint', 'address'])
    if (r[key] !== undefined && (typeof r[key] !== 'string' || !r[key] || /[\x00-\x1f]/.test(r[key]))) fail('INPUT');
  if (r.network !== undefined && !['devnet', 'preprod'].includes(r.network)) fail('INPUT');
  if (r.operationId !== undefined && (typeof r.operationId !== 'string' || !/^[A-Za-z0-9-]{1,128}$/.test(r.operationId))) fail('INPUT');
  if (['deploy', 'call', 'transaction-status', 'transaction-resume'].includes(r.operation) && !r.operationId) fail('INPUT');
  if (['deploy', 'call', 'read', 'describe', 'prove'].includes(r.operation) && !r.validatedBundle) fail('INPUT');
  if (r.operation === 'call' && !r.entrypoint) fail('INPUT');
  // The product CLI strictly decodes --args through the OCaml ABI and sends
  // typed arguments. Raw transport files must never be silently ignored.
  if (r.argumentsFile !== undefined) fail('INPUT');
  if (r.arguments !== undefined) {
    if (!Array.isArray(r.arguments) || r.argumentsFile !== undefined) fail('INPUT');
    for (const arg of r.arguments) {
      const fields = {uint:'decimal', field:'decimal', bytes:'hex', boolean:'value'};
      if (!arg || typeof arg !== 'object' || Array.isArray(arg) ||
          typeof arg.kind !== 'string' || !Object.hasOwn(fields, arg.kind)) fail('INPUT');
      const field = fields[arg.kind];
      if (!field || Object.keys(arg).length !== 2 || !Object.hasOwn(arg, field)) fail('INPUT');
      if (field === 'decimal' ? typeof arg[field] !== 'string' || !/^[0-9]+$/.test(arg[field]) :
          field === 'hex' ? typeof arg[field] !== 'string' || !/^(?:[a-fA-F0-9]{2})*$/.test(arg[field]) : typeof arg[field] !== 'boolean') fail('INPUT');
    }
  }
  return r;
}

export async function dispatch(request) {
  validateRequest(request);
  return withDeadline({ deadlineEpochMs: request.deadlineEpochMs, action: async () => {
    // Offline description does not resolve credentials or even require a profile.
    const profile = request.operation === 'describe' ? undefined : await loadProfile({ ...request, requireWallet: request.operation === 'deploy' || request.operation === 'call' });
    const { installRuntimeResolver } = await import('./loader.mjs');
    installRuntimeResolver();
    const [file, name] = operations[request.operation];
    const module = await import(new URL(file, import.meta.url));
    return module[name]({ ...request, profile, contractAddress: request.address });
  } });
}

/** A single flush callback owns exit. SDK HTTP polling/subscriptions cannot
 * keep this process alive after the public response or deadline. */
export async function runOneShot({ input = process.stdin, output = process.stdout, diagnostics = process.stderr, argv = process.argv.slice(2), execute = dispatch, exit = (code) => process.exit(code) } = {}) {
  const writeOutput = output.write.bind(output), writeDiagnostic = diagnostics.write.bind(diagnostics);
  let completed = false;
  const finish = (text, code) => {
    if (completed) return;
    completed = true;
    clearTimeout(inputTimer);
    process.off('SIGTERM', signal); process.off('SIGINT', signal);
    writeOutput(text, () => exit(code));
  };
  const errorResult = (error) => {
    const safe = redactError({ error });
    writeDiagnostic(`${safe.code}: ${safe.message}\n`);
    finish(`${JSON.stringify({ format: 'cabol-midnight-product-result', version: 1, ok: false, error: safe })}\n`, safe.exitCode);
  };
  const signal = () => { try { fail('PENDING'); } catch (e) { errorResult(e); } };
  const inputTimer = setTimeout(signal, 30000);
  process.once('SIGTERM', signal); process.once('SIGINT', signal);
  try {
    if (argv.length === 1 && argv[0] === '--new-operation-id') { finish(`${randomUUID()}\n`, 0); return; }
    if (argv.length) fail('INPUT');
    const chunks = []; let size = 0;
    for await (const chunk of input) {
      size += Buffer.byteLength(chunk);
      if (size > MAX_REQUEST_BYTES) fail('INPUT');
      chunks.push(Buffer.from(chunk));
    }
    clearTimeout(inputTimer);
    if (completed) return;
    let text;
    try { text = new TextDecoder('utf-8', { fatal: true }).decode(Buffer.concat(chunks)); } catch { fail('INPUT'); }
    const request = parseRequest(text);
    // SDK console diagnostics must not reach protocol stdout or leak raw values.
    const discard = (_chunk, encoding, callback) => { if (typeof encoding === 'function') encoding(); else callback?.(); return true; };
    if (output === process.stdout) process.stdout.write = discard;
    if (diagnostics === process.stderr) process.stderr.write = discard;
    for (const key of ['log', 'info', 'warn', 'error', 'debug', 'dir', 'trace']) console[key] = () => {};
    const result = await withDeadline({ deadlineEpochMs: request.deadlineEpochMs, action: () => execute(request) });
    if (!result || typeof result !== 'object' || Array.isArray(result)) fail('INTERNAL');
    const code = result.exitCode ?? 0;
    if (![0, 5, 6, 7].includes(code)) fail('INTERNAL');
    finish(`${JSON.stringify({ format: 'cabol-midnight-product-result', version: 1, ok: true, operation: request.operation, result })}\n`, code);
  } catch (error) { errorResult(error); }
}
if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) await runOneShot();
