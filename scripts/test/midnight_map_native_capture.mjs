#!/usr/bin/env node
// M5 map-native bounded capture+proof harness (test-only audit path).
//
// Runs the enrolled C1 `insert_and_read` call (key 00..1f, value 10 — the
// M1/C1 enrolled capture also exercised by the scoped matrix) through the
// actual pinned SDK serializer and proof provider, intercepts the exact SDK
// `/check` request body without reconstruction, saves those raw bytes ONLY
// into the outside-checkout private directory (atomic write, mode 600), then
// runs the actual `/prove` and a local ledger verification with contract and
// native proofs enforced.
//
// Privacy rules: the `/check` body, witnesses, preimages and credential
// material never enter stdout, the metadata file, logs or Git — only the
// private directory. The public metadata file carries source/artifact
// identities, shape, bounded public initial-state serialization
// (size/digest only) and the observed check/prove/verify outcome. Proof
// server logging is the server's own configuration (INFO, never DEBUG);
// this harness sets no log level.
//
// Bounds: one enrolled circuit, one call, no wallet, no balancing/signing,
// no submission, no chain, no key generation (keys come from the audit
// bundle). Any shape outside the enrolled C1 subset refuses (exit 2):
// requests cannot self-enroll arbitrary circuits, keys, values or metadata.
// Tag/version/content validation of the captured body against the upstream
// VM and the enrolled artifact is the Rust owner's N2 job; this harness
// records size/digest/observation only and never parses the preimage.
//
// Exit codes: 0 captured+proved+verified; 2 invalid input or shape refusal;
// 3 setup incomplete (keys or `/check` missing — not a proof verdict);
// 4 transport/environment failure; 5 proof rejected or local verify failed.
// A `/check` transport failure is never reported as a proof rejection: the
// fetch wrapper records per-endpoint transport errors versus server
// responses, and the outcome maps them separately.
//
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const ENROLLED_MAP = 'Map<Bytes<32>, Uint<64>>';
const ENROLLED_KEY = 'Bytes<32>';
const ENROLLED_VALUE = 'Uint<64>';
const ENROLLED_CIRCUIT = 'insert_and_read';
// Deployment registers every bundle operation, so key material covers both
// code-owned bundle circuits; the proof call itself stays gated to C1.
const ENROLLED_DEPLOY_CIRCUITS = ['insert_and_read', 'read_balance'];
// Fixed enrolled call arguments (M1/C1 capture, scoped matrix keyA/value).
const CALL_KEY_HEX = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const CALL_VALUE = 10n;
const ZERO_COIN_HEX = '00'.repeat(32);
const INITIAL_STATE_SIZE_LIMIT = 1 << 20;
const CHECK_BODY_SIZE_LIMIT = 10 << 20;

function fail(kind, exitCode) {
  const error = new Error(kind);
  error.harnessKind = kind;
  error.harnessExit = exitCode;
  throw error;
}

function usage() {
  return ('usage: midnight_map_native_capture.mjs BUNDLE RUNTIME-ROOT PRIVATE-DIR'
    + ' --profile PROFILE --metadata-out PATH [--timeout-ms N] [--circuit insert_and_read]');
}

function parseArgs(argv) {
  const options = { positionals: [], profile: null, metadataOut: null, timeoutMs: 120000, circuit: ENROLLED_CIRCUIT };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--profile') options.profile = argv[++i] ?? null;
    else if (arg === '--metadata-out') options.metadataOut = argv[++i] ?? null;
    else if (arg === '--timeout-ms') options.timeoutMs = Number(argv[++i]);
    else if (arg === '--circuit') options.circuit = argv[++i] ?? null;
    else if (arg.startsWith('--')) fail('invalid-argument', 2);
    else options.positionals.push(arg);
  }
  return options;
}

function outsideCheckout(dir) {
  let current = path.resolve(dir);
  while (true) {
    if (fs.existsSync(path.join(current, '.git'))) return false;
    const parent = path.dirname(current);
    if (parent === current) return true;
    current = parent;
  }
}

function sha256(bytes) {
  return createHash('sha256').update(bytes).digest('hex');
}

// Bounded deadline where the timer is always cleared on settlement and
// never holds the event loop open (unref): otherwise the process lingers
// ~timeout after finishing. The success path additionally exits
// explicitly once the proxy is closed and scratch removed.
function withDeadline(deadlineMs, action, kind) {
  const delay = Math.max(1, deadlineMs - Date.now());
  let timer = null;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(Object.assign(new Error(kind),
      { harnessKind: kind, harnessExit: 4 })), delay);
    if (timer.unref) timer.unref();
  });
  return Promise.race([
    Promise.resolve().then(action),
    timeout,
  ]).finally(() => {
    if (timer !== null) clearTimeout(timer);
  });
}

// Read one bounded request body off the wire without logging it.
function readProxyBody(req, limit) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    let failed = false;
    req.on('data', (chunk) => {
      if (failed) return;
      size += chunk.length;
      if (size > limit) {
        failed = true;
        reject(Object.assign(new Error('proxy-body-out-of-bounds'),
          { harnessKind: 'proxy-body-out-of-bounds', harnessExit: 4 }));
        try { req.destroy(); } catch { /* bounded */ }
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => { if (!failed) resolve(Buffer.concat(chunks)); });
    req.on('error', (error) => { if (!failed) { failed = true; reject(error); } });
  });
}

// Bounded ephemeral localhost capture proxy. The pinned provider imports
// cross-fetch/fetch-retry directly, so globalThis.fetch patching cannot see
// its traffic; the SDK is instead pointed at this proxy, which saves the
// raw `/check` body to the private directory (atomic, mode 600) BEFORE
// forwarding the exact unchanged bytes upstream, then relays the upstream
// response bytes untouched. Only POST /check and /prove are served; every
// other route gets 404. Only counts/statuses are recorded — never bodies.
async function startCaptureProxy({ upstream, headerAuth, queryAuth, privateResolved, fileName, sizeLimit }) {
  let checkCount = 0;
  let checkSaved = false;
  const endpointStatus = [];
  const seen = new Set();
  const record = (endpoint, status) => {
    const key = `${endpoint} ${status}`;
    if (!seen.has(key)) {
      seen.add(key);
      endpointStatus.push({ endpoint, status });
    }
  };
  const server = http.createServer((req, res) => {
    (async () => {
      let pathname = '';
      try {
        pathname = new URL(req.url ?? '/', 'http://127.0.0.1').pathname;
      } catch { pathname = ''; }
      if (req.method !== 'POST' || (pathname !== '/check' && pathname !== '/prove')) {
        res.statusCode = 404;
        res.end();
        return;
      }
      let body = null;
      try {
        body = await readProxyBody(req, sizeLimit);
      } catch {
        try { res.statusCode = 413; res.end(); } catch { /* bounded */ }
        return;
      }
      if (pathname === '/check') {
        checkCount += 1;
        if (!checkSaved) {
          try {
            atomicWrite(path.join(privateResolved, fileName), body, 0o600);
          } catch {
            try { res.statusCode = 500; res.end(); } catch { /* bounded */ }
            return;
          }
          checkSaved = true;
        }
      }
      const target = upstream.href.replace(/\/$/, '') + pathname
        + (queryAuth ? `?${queryAuth.name}=${encodeURIComponent(queryAuth.value)}` : '');
      const headers = { 'Content-Type': 'application/octet-stream' };
      if (headerAuth) headers[headerAuth.name] = headerAuth.value;
      // No proxy-side timer: abort the upstream forward when the SDK drops
      // its own request, so nothing lingers after settlement.
      const controller = new AbortController();
      req.on('close', () => { try { controller.abort(); } catch { /* bounded */ } });
      let upstreamRes = null;
      try {
        upstreamRes = await fetch(target, {
          method: 'POST', body, headers, signal: controller.signal,
        });
      } catch {
        record(pathname, 'upstream-transport-error');
        try { res.statusCode = 502; res.end(); } catch { /* bounded */ }
        return;
      }
      const respBytes = Buffer.from(await upstreamRes.arrayBuffer());
      record(pathname, upstreamRes.status);
      res.statusCode = upstreamRes.status;
      res.setHeader('Content-Type', 'application/octet-stream');
      res.end(respBytes);
    })().catch(() => { try { res.statusCode = 500; res.end(); } catch { /* bounded */ } });
  });
  await new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      server.off('error', reject);
      resolve();
    });
  });
  const address = server.address();
  const port = typeof address === 'object' && address !== null ? address.port : 0;
  if (!port) {
    try { server.close(); } catch { /* bounded */ }
    fail('proxy-start-failed', 4);
  }
  return {
    url: `http://127.0.0.1:${port}/`,
    get checkCount() { return checkCount; },
    get checkSaved() { return checkSaved; },
    endpointStatus,
    async close() {
      try { if (server.closeAllConnections) server.closeAllConnections(); } catch { /* bounded */ }
      await new Promise((resolve) => server.close(() => resolve()));
    },
  };
}

// Classify an SDK-phase error without dumping its message/stack (which may
// carry private material): upstream-transport versus server verdicts stay
// distinct, and a `/check` failure is never reported as a proof rejection.
function classifyProxyError(error, proxy, phase) {
  if (error?.harnessKind) return error;
  const checkPath = phase === 'check';
  const endpoint = checkPath ? '/check' : '/prove';
  const statuses = proxy.endpointStatus
    .filter((entry) => entry.endpoint === endpoint).map((entry) => entry.status);
  const transportKind = `${phase}-transport-failure`;
  if (statuses.includes('upstream-transport-error') || error instanceof TypeError) {
    return Object.assign(new Error(transportKind),
      { harnessKind: transportKind, harnessExit: 4 });
  }
  if (statuses.some((status) => typeof status === 'number' && (status < 200 || status >= 300))) {
    const rejected = checkPath ? 'check-rejected' : 'proof-server-rejected';
    return Object.assign(new Error(rejected), { harnessKind: rejected, harnessExit: 5 });
  }
  const unknown = checkPath ? 'check-failed' : 'prove-failed';
  return Object.assign(new Error(unknown), { harnessKind: unknown, harnessExit: 4 });
}

// Structural enrolled-C1 gate only (shape, not artifact enrollment).
// Mirrors Direct_executor_template.validate_map_audit; the OCaml validator
// and the Rust enrollment own qualification.
function assertEnrolledC1(execIr, circuit) {
  if (circuit !== ENROLLED_CIRCUIT) fail('circuit-outside-enrolled-subset', 2);
  const byId = new Map((execIr.descriptors ?? []).map((d) => [d.id, d]));
  const dcell = byId.get('dcell');
  if (!dcell || dcell.compactType !== 'Uint<8>') fail('enrolled-shape-refused', 2);
  const key = [...byId.values()].find((d) => d.compactType === ENROLLED_KEY);
  const value = [...byId.values()].find((d) => d.compactType === ENROLLED_VALUE);
  if (!key || key.kind !== 'bytes' || key.length !== 32) fail('enrolled-shape-refused', 2);
  if (!value || value.kind !== 'uint' || value.bits !== 64) fail('enrolled-shape-refused', 2);
  const map = [...byId.values()].find((d) => d.kind === 'map');
  if (!map || map.compactType !== ENROLLED_MAP) fail('enrolled-shape-refused', 2);
  if (map.key?.compactType !== ENROLLED_KEY || map.value?.compactType !== ENROLLED_VALUE) {
    fail('enrolled-shape-refused', 2);
  }
  const target = (id, expected) => byId.get(map[id]?.descriptor)?.compactType === expected;
  if (!target('key', ENROLLED_KEY) || !target('value', ENROLLED_VALUE)) fail('enrolled-shape-refused', 2);
  if ((execIr.cells ?? []).length !== 1) fail('enrolled-shape-refused', 2);
  const cell = execIr.cells[0];
  if (cell.descriptor !== map.id || JSON.stringify(cell.initial) !== JSON.stringify({ kind: 'map-initial' })) {
    fail('enrolled-shape-refused', 2);
  }
  const entry = (execIr.circuits ?? []).find((c) => c.compactName === circuit);
  if (!entry || entry.status !== 'ready') fail('enrolled-shape-refused', 2);
  const insert = entry.body.find((s) => s.step === 'query-map-insert');
  if (!insert || insert.disclosure !== true) fail('enrolled-shape-refused', 2);
  return { mapId: map.id, cellIndex: cell.index };
}

function atomicWrite(file, bytes, mode) {
  const tmp = `${file}.tmp.${process.pid}`;
  fs.writeFileSync(tmp, bytes, { mode });
  if (mode === 0o600) fs.chmodSync(tmp, 0o600);
  fs.renameSync(tmp, file);
}

// Derive the fixed enrolled call actuals positionally from the enrolled
// circuit's declared public inputs: the single Bytes<32> input takes the
// fixed key, every Uint<64> input takes the fixed value. Anything else
// (unknown descriptor, wrong arity) refuses: requests cannot self-enroll
// new call shapes.
function deriveCallActuals(execIr, circuit) {
  const entry = (execIr.circuits ?? []).find((c) => c.compactName === circuit);
  const inputs = [...(entry?.publicInputs ?? [])].sort((a, b) => (a.order ?? 0) - (b.order ?? 0));
  const byId = new Map((execIr.descriptors ?? []).map((d) => [d.id, d]));
  if (inputs.length < 1 || inputs.length > 4) fail('call-arity-unexpected', 2);
  const keyBytes = new Uint8Array(Buffer.from(CALL_KEY_HEX, 'hex'));
  return inputs.map((input) => {
    const descriptor = byId.get(input.descriptor);
    if (descriptor?.compactType === ENROLLED_KEY) return { input, value: keyBytes };
    if (descriptor?.compactType === ENROLLED_VALUE) return { input, value: CALL_VALUE };
    fail('call-arity-unexpected', 2);
  });
}

function valueToString(value) {
  if (value instanceof Uint8Array) return Buffer.from(value).toString('hex');
  if (typeof value === 'bigint') return value.toString(10);
  return String(value);
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  const [bundleRoot, runtimeRoot, privateDir] = options.positionals;
  const metadata = {
    format: 'cabol-midnight-map-native-capture', version: 1, enrolled: ENROLLED_MAP,
    circuit: options.circuit, checkObserved: false, proveOk: false, verifyOk: false,
    outcome: 'not-run', stage: 'argument-validation',
  };
  const writeMetadata = () => {
    if (options.metadataOut) {
      atomicWrite(path.resolve(options.metadataOut),
        Buffer.from(JSON.stringify(metadata, null, 2) + '\n'));
    }
  };
  try {
    if (!bundleRoot || !runtimeRoot || !privateDir || !options.profile || !options.metadataOut) {
      fail('invalid-argument', 2);
    }
    if (!Number.isSafeInteger(options.timeoutMs) || options.timeoutMs < 1000 || options.timeoutMs > 300000) {
      fail('invalid-argument', 2);
    }
    const deadlineMs = Date.now() + options.timeoutMs;
    const bundle = path.resolve(bundleRoot);
    const nodeModules = path.join(path.resolve(runtimeRoot), 'node_modules');
    const privateResolved = path.resolve(privateDir);
    if (!fs.statSync(privateResolved).isDirectory()) fail('invalid-argument', 2);
    if (!outsideCheckout(privateResolved)) fail('private-dir-inside-checkout', 2);
    const profile = JSON.parse(fs.readFileSync(path.resolve(options.profile), 'utf8'));
    if (profile?.format !== 'cabol-midnight-profile' || profile.version !== 1) fail('invalid-profile', 2);
    metadata.stage = 'profile-loaded';
    const proofUrl = new URL(profile.endpoints?.proofServer);
    if (!['http:', 'https:'].includes(proofUrl.protocol) || proofUrl.pathname !== '/'
      || proofUrl.search || proofUrl.hash || proofUrl.username || proofUrl.password) {
      fail('invalid-profile', 2);
    }
    if (!['devnet', 'preprod'].includes(profile.networkId)) fail('invalid-profile', 2);
    const networkId = profile.networkId === 'devnet' ? 'undeployed' : 'preprod';
    for (const [name, version] of [['compact-runtime', '0.16.0'], ['ledger-v8', '8.1.2']]) {
      const observed = JSON.parse(fs.readFileSync(
        path.join(nodeModules, '@midnight-ntwrk', name, 'package.json'), 'utf8')).version;
      if (observed !== version) fail('sdk-pin-mismatch', 2);
    }
    const execPath = path.join(bundle, 'contract.midnight-exec.json');
    const execBytes = fs.readFileSync(execPath);
    const execIr = JSON.parse(execBytes.toString('utf8'));
    const gate = assertEnrolledC1(execIr, options.circuit);
    void gate;
    metadata.stage = 'bundle-shape-gated';
    // Both code-owned bundle circuits carry compiled keys: deployment
    // registers every operation, while only C1 is ever proved.
    const needed = [path.join(bundle, 'contract/index.js')];
    for (const name of ENROLLED_DEPLOY_CIRCUITS) {
      needed.push(path.join(bundle, 'zkir', `${name}.bzkir`));
      needed.push(path.join(bundle, 'keys', `${name}.prover`));
      needed.push(path.join(bundle, 'keys', `${name}.verifier`));
    }
    for (const file of needed) {
      if (!fs.statSync(file).isFile()) fail('audit-keys-missing', 3);
    }
    const bzkirPath = path.join(bundle, 'zkir', `${options.circuit}.bzkir`);
    const proverPath = path.join(bundle, 'keys', `${options.circuit}.prover`);
    const verifierPath = path.join(bundle, 'keys', `${options.circuit}.verifier`);
    const proverBytes = fs.readFileSync(proverPath);
    const verifierBytes = fs.readFileSync(verifierPath);
    const zkirBytes = fs.readFileSync(bzkirPath);
    metadata.bundleExecSha256 = sha256(execBytes);
    metadata.bzkir = { size: zkirBytes.length, sha256: sha256(zkirBytes) };
    metadata.keySizes = { prover: proverBytes.length, verifier: verifierBytes.length };
    metadata.keyHashes = { prover: sha256(proverBytes), verifier: sha256(verifierBytes) };
    metadata.bundleCircuits = (execIr.circuits ?? []).slice(0, 16)
      .map((c) => ({ compactName: c.compactName, status: c.status }));
    const mapDescriptor = (execIr.descriptors ?? []).find((d) => d.id === gate.mapId);
    metadata.ledgerLayout = {
      cells: (execIr.cells ?? []).map((c) => ({ index: c.index, descriptor: c.descriptor, initial: c.initial })),
      mapDescriptor: mapDescriptor
        ? { id: mapDescriptor.id, compactType: mapDescriptor.compactType }
        : null,
    };
    const sources = fs.readdirSync(bundle).filter((n) => n.endsWith('.cabol')).sort();
    if (sources.length === 1) {
      metadata.sourceSha256 = sha256(fs.readFileSync(path.join(bundle, sources[0])));
    }
    // Pinned SDK resolution only: a scratch dir links the closure's
    // node_modules, so every bare SDK import below resolves to pinned bytes.
    const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-capture-'));
    try {
      fs.symlinkSync(nodeModules, path.join(temporary, 'node_modules'), 'dir');
      fs.copyFileSync(path.join(bundle, 'contract/index.js'), path.join(temporary, 'contract.mjs'));
      fs.writeFileSync(path.join(temporary, 'sdk-loader.mjs'), [
        "export * as compactJs from '@midnight-ntwrk/compact-js';",
        "export * as contracts from '@midnight-ntwrk/midnight-js-contracts';",
        "export * as proofHttp from '@midnight-ntwrk/midnight-js-http-client-proof-provider';",
        "export * as types from '@midnight-ntwrk/midnight-js-types';",
        "export * as network from '@midnight-ntwrk/midnight-js-network-id';",
        "export * as ledger from '@midnight-ntwrk/ledger-v8';",
        "export * as runtime from '@midnight-ntwrk/compact-runtime';",
        '',
      ].join('\n'));
      const sdk = await withDeadline(deadlineMs, () => import(pathToFileURL(path.join(temporary, 'sdk-loader.mjs')).href), 'sdk-load-timeout');
      metadata.stage = 'sdk-loaded';
      sdk.network.setNetworkId(networkId);
      const probe = createRequire(path.join(nodeModules, 'runtime-probe.cjs'));
      const RT = probe('@midnight-ntwrk/compact-runtime');
      const module = await withDeadline(deadlineMs,
        () => import(pathToFileURL(path.join(temporary, 'contract.mjs')).href), 'bundle-load-timeout');
      if (typeof module.Contract !== 'function' || typeof module.ledger !== 'function') {
        fail('enrolled-shape-refused', 2);
      }
      const contract = new module.Contract({});
      const initial = contract.initialState({
        initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
      metadata.stage = 'initial-state';
      // ContractState.serialize() is the real bounded digest source:
      // ChargedState/StateValue expose encode(), never serialize().
      const fullBytes = Buffer.from(initial.currentContractState.serialize());
      if (fullBytes.length === 0 || fullBytes.length > INITIAL_STATE_SIZE_LIMIT) {
        fail('initial-state-out-of-bounds', 2);
      }
      metadata.initialState = { size: fullBytes.length, sha256: sha256(fullBytes) };
      const stateValueType = initial.currentContractState.data?.state?.type?.() ?? 'unknown';
      if (stateValueType !== 'array') fail('initial-state-unexpected', 2);
      metadata.stateValueType = stateValueType;
      let bundleOperations = [];
      try {
        bundleOperations = initial.currentContractState.operations().map(String).sort().slice(0, 16);
      } catch {
        fail('initial-state-unexpected', 2);
      }
      metadata.bundleOperations = bundleOperations;
      // Public initial-state entries via the bundle's own ledger view over
      // the actual initial ChargedState (M1 schema publicInitialState with
      // an entries array; the first C1 state carries no entries).
      try {
        const balances = module.ledger(initial.currentContractState.data).balances;
        const entries = [];
        let count = 0;
        for (const [entryKey, entryValue] of balances) {
          if (count >= 1024) fail('initial-state-out-of-bounds', 2);
          if (entries.length < 64) {
            entries.push({
              key: Buffer.from(entryKey).toString('hex'),
              value: String(entryValue),
            });
          }
          count += 1;
        }
        metadata.publicInitialState = { entries, count };
      } catch (error) {
        if (error?.harnessKind) throw error;
        fail('initial-state-unexpected', 2);
      }
      metadata.stage = 'initial-state-recorded';
      // Fixed enrolled call actuals, derived from the enrolled circuit's
      // declared inputs (account_key/new_balance for the C1 bundle).
      const actuals = deriveCallActuals(execIr, options.circuit);
      const args = actuals.map((actual) => actual.value);
      metadata.call = { circuitId: options.circuit, argKinds: ['bytes32', 'uint64'], keyWidth: 32, valueBits: 64 };
      metadata.callArguments = {};
      metadata.callInputs = [];
      for (const { input, value } of actuals) {
        const rendered = valueToString(value);
        metadata.callArguments[input.compactName ?? input.name] = rendered;
        metadata.callInputs.push({
          name: input.name ?? null, compactName: input.compactName ?? null, value: rendered,
        });
      }
      // Canonical M1 aliases: the C1 insert-then-present-read claims the
      // inserted value back, so claimedValue equals newBalance here.
      if (metadata.callArguments.account_key !== undefined) {
        metadata.callArguments.accountKey = metadata.callArguments.account_key;
      }
      if (metadata.callArguments.new_balance !== undefined) {
        metadata.callArguments.newBalance = metadata.callArguments.new_balance;
        metadata.callArguments.claimedValue = metadata.callArguments.new_balance;
      }
      // Real SDK key provider: the pinned getKeyMaterial calls .get, which
      // the SDK base class derives from the three branded artifact methods.
      const allowedNames = new Set(ENROLLED_DEPLOY_CIRCUITS);
      const assets = { zkir: zkirBytes, prover: proverBytes, verifier: verifierBytes };
      const readBalanceAssets = {
        zkir: fs.readFileSync(path.join(bundle, 'zkir', 'read_balance.bzkir')),
        prover: fs.readFileSync(path.join(bundle, 'keys', 'read_balance.prover')),
        verifier: fs.readFileSync(path.join(bundle, 'keys', 'read_balance.verifier')),
      };
      class AuditZkConfigProvider extends sdk.types.ZKConfigProvider {
        async bytesFor(kind, id) {
          if (!allowedNames.has(id)) fail('circuit-outside-enrolled-subset', 2);
          const store = id === ENROLLED_CIRCUIT ? assets : readBalanceAssets;
          const value = store[kind];
          if (!value) fail('audit-keys-missing', 3);
          return new Uint8Array(Buffer.from(value));
        }
        async getProverKey(id) { return sdk.types.createProverKey(await this.bytesFor('prover', id)); }
        async getVerifierKey(id) { return sdk.types.createVerifierKey(await this.bytesFor('verifier', id)); }
        async getZKIR(id) { return sdk.types.createZKIR(await this.bytesFor('zkir', id)); }
      }
      const zkConfigProvider = new AuditZkConfigProvider();
      const compiled = sdk.compactJs.CompiledContract.make(
        module.contractName, module.Contract).pipe(
        sdk.compactJs.CompiledContract.withWitnesses({}),
        sdk.compactJs.CompiledContract.withCompiledFileAssets(bundle));
      metadata.stage = 'contract-compiled';
      // Credential material is read once here and only ever sent upstream
      // by the proxy; it never enters metadata, logs or stdout.
      let headerAuth = null;
      let queryAuth = null;
      try {
        const credential = profile.credentials?.proofServer;
        if (credential?.header) {
          headerAuth = {
            name: credential.header,
            value: fs.readFileSync(credential.tokenFile, 'utf8').trim(),
          };
        }
        if (credential?.queryParameter) {
          queryAuth = {
            name: credential.queryParameter,
            value: fs.readFileSync(credential.tokenFile, 'utf8').trim(),
          };
        }
      } catch {
        fail('invalid-profile', 2);
      }
      const fileName = `check-${options.circuit}.bin`;
      const proxy = await startCaptureProxy({
        upstream: proofUrl, headerAuth, queryAuth,
        privateResolved, fileName, sizeLimit: CHECK_BODY_SIZE_LIMIT,
      });
      metadata.stage = 'proxy-ready';
      try {
        const timeout = Math.max(1, deadlineMs - Date.now());
        // The SDK base proving provider carries the actual createCheckPayload
        // / createProvingPayload serializers; the proxy URL keeps every byte
        // on the real path while exposing the raw `/check` body.
        const baseProvingProvider = sdk.proofHttp.httpClientProvingProvider(
          proxy.url, zkConfigProvider, { timeout, headers: {} });
        const coinPublicKey = ZERO_COIN_HEX;
        const encryptionPublicKey = ZERO_COIN_HEX;
        const deployment = await withDeadline(deadlineMs, () => sdk.contracts
          .createUnprovenDeployTxFromVerifierKeys(zkConfigProvider, coinPublicKey,
            { compiledContract: compiled, initialPrivateState: {} }, encryptionPublicKey),
        'deploy-prepare-timeout');
        metadata.stage = 'deploy-prepared';
        const ledger = sdk.ledger;
        const runtime = sdk.runtime;
        let chain = ledger.LedgerState.blank(networkId);
        const strictness = new ledger.WellFormedStrictness();
        strictness.enforceBalancing = false;
        strictness.verifySignatures = false;
        strictness.verifyContractProofs = true;
        strictness.verifyNativeProofs = true;
        strictness.enforceLimits = true;
        const verifyAndApply = (transaction) => {
          const now = new Date();
          const seconds = BigInt(Math.floor(now.getTime() / 1000));
          const verified = transaction.wellFormed(chain, strictness, now);
          const context = new ledger.TransactionContext(chain, {
            secondsSinceEpoch: seconds, secondsSinceEpochErr: 0,
            parentBlockHash: ZERO_COIN_HEX, lastBlockTime: seconds });
          const [next, result] = chain.apply(verified, context);
          if (result.type !== 'success') fail('ledger-apply-not-success', 5);
          chain = next;
        };
        const constructorTx = deployment.private.unprovenTx;
        verifyAndApply(constructorTx.eraseProofs());
        const contractAddress = deployment.public.contractAddress;
        const state = chain.index(contractAddress);
        if (!state) fail('deploy-state-missing', 4);
        metadata.stage = 'ledger-setup';
        const prepared = await withDeadline(deadlineMs, () => sdk.contracts
          .createUnprovenCallTxFromInitialStates(zkConfigProvider, {
            compiledContract: compiled, contractAddress, coinPublicKey,
            circuitId: options.circuit, args,
            initialContractState: runtime.ContractState.deserialize(state.serialize()),
            initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
            ledgerParameters: chain.parameters, initialPrivateState: structuredClone({}),
          }, encryptionPublicKey), 'call-prepare-timeout');
        metadata.stage = 'call-prepared';
        // unprovenTx.prove only calls the base provider's prove, never its
        // check. The wrapper runs the actual SDK check with the EXACT same
        // preimage bytes the SDK produced for prove (same opening and
        // binding inputs, nothing handcrafted), then delegates to prove.
        const wrappedBaseProvingProvider = {
          check: (...checkArgs) => baseProvingProvider.check(...checkArgs),
          async prove(serializedPreimage, keyLocation, overwriteBindingInput) {
            try {
              await withDeadline(deadlineMs,
                () => baseProvingProvider.check(serializedPreimage, keyLocation), 'check-timeout');
            } catch (error) {
              throw classifyProxyError(error, proxy, 'check');
            }
            try {
              return await withDeadline(deadlineMs,
                () => baseProvingProvider.prove(serializedPreimage, keyLocation, overwriteBindingInput),
                'prove-timeout');
            } catch (error) {
              throw classifyProxyError(error, proxy, 'prove');
            }
          },
        };
        let transaction = null;
        try {
          transaction = await withDeadline(deadlineMs,
            () => prepared.private.unprovenTx.prove(
              wrappedBaseProvingProvider, ledger.CostModel.initialCostModel()),
            'prove-timeout');
        } catch (error) {
          throw classifyProxyError(error, proxy, 'prove');
        }
        metadata.stage = 'proved';
        if (!proxy.checkSaved) fail('check-body-missing', 3);
        const savedStat = fs.statSync(path.join(privateResolved, fileName));
        if (savedStat.size === 0 || savedStat.size > CHECK_BODY_SIZE_LIMIT) {
          fail('check-body-out-of-bounds', 3);
        }
        const savedBytes = fs.readFileSync(path.join(privateResolved, fileName));
        metadata.checkObserved = true;
        metadata.checkCount = proxy.checkCount;
        metadata.check = { file: fileName, size: savedStat.size, sha256: sha256(savedBytes) };
        metadata.proveOk = true;
        const calls = [...(transaction.intents?.values() ?? [])].flatMap((intent) => intent.actions)
          .filter((action) => action instanceof ledger.ContractCall);
        if (!calls.length || calls.some((action) => !(action.proof instanceof ledger.Proof))) {
          fail('proof-attachment-missing', 5);
        }
        if (!Buffer.from(transaction.eraseProofs().serialize()).equals(
          Buffer.from(prepared.private.unprovenTx.eraseProofs().serialize()))) {
          fail('proof-binding-mismatch', 5);
        }
        verifyAndApply(transaction);
        metadata.verifyOk = true;
        metadata.stage = 'done';
        metadata.outcome = 'captured-proved-verified';
        metadata.proofServerHost = proofUrl.host;
        metadata.endpoints = proxy.endpointStatus.map(({ endpoint, status }) => ({ endpoint, status }));
      } finally {
        try { await proxy.close(); } catch { /* bounded cleanup */ }
      }
    } finally {
      try { fs.rmSync(temporary, { recursive: true, force: true }); } catch { /* scratch only */ }
    }
    writeMetadata();
    // Explicit exit: SDK-side timers (retry/backoff) may otherwise keep the
    // loop alive ~timeout after a finished run. The proxy is closed and
    // scratch removed above; sync metadata is already on disk.
    process.exit(0);
  } catch (error) {
    // Report code locations only: error messages may contain private inputs.
    metadata.errorLocations = String(error?.stack ?? '').split('\n')
      .filter((line) => /^\s+at\s/.test(line))
      .flatMap((line) => {
        const location = line.match(/\/([A-Za-z0-9_.-]+\.m?js):(\d+):(\d+)/);
        return location ? [{ file: location[1], line: Number(location[2]),
          column: Number(location[3]) }] : [];
      }).slice(0, 4);
    if (options.metadataOut && error?.harnessExit !== 2) {
      try {
        metadata.outcome = error?.harnessKind ?? 'environment-failure';
        writeMetadata();
      } catch { /* public metadata is best-effort on failure */ }
    } else if (options.metadataOut && !fs.existsSync(path.resolve(options.metadataOut))) {
      try {
        metadata.outcome = error?.harnessKind ?? 'input-refused';
        writeMetadata();
      } catch { /* public metadata is best-effort on failure */ }
    }
    const exit = error?.harnessExit ?? 1;
    // Sanitized: kind and stage only — never messages, stacks or payloads.
    process.stderr.write(
      `midnight_map_native_capture: FAIL ${error?.harnessKind ?? 'failed'} stage=${metadata.stage ?? 'unknown'}\n`);
    process.exit(exit);
  }
}

export {
  ENROLLED_MAP, ENROLLED_KEY, ENROLLED_VALUE, ENROLLED_CIRCUIT, ENROLLED_DEPLOY_CIRCUITS,
  CALL_KEY_HEX, CALL_VALUE, CHECK_BODY_SIZE_LIMIT, INITIAL_STATE_SIZE_LIMIT,
  fail, parseArgs, outsideCheckout, sha256, withDeadline, assertEnrolledC1,
  atomicWrite, deriveCallActuals, valueToString, readProxyBody, startCaptureProxy,
  classifyProxyError,
};

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
