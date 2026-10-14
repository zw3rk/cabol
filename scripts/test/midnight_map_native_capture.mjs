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
import os from 'node:os';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const ENROLLED_MAP = 'Map<Bytes<32>, Uint<64>>';
const ENROLLED_KEY = 'Bytes<32>';
const ENROLLED_VALUE = 'Uint<64>';
const ENROLLED_CIRCUIT = 'insert_and_read';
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

function withDeadline(deadlineMs, action, kind) {
  return Promise.race([
    Promise.resolve().then(action),
    new Promise((_, reject) => setTimeout(() => reject(Object.assign(new Error(kind),
      { harnessKind: kind, harnessExit: 4 })), Math.max(1, deadlineMs - Date.now()))),
  ]);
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

async function extractBody(input, init) {
  try {
    if (typeof input !== 'string' && input && typeof input.clone === 'function') {
      return Buffer.from(await input.clone().arrayBuffer());
    }
    const body = init?.body;
    if (body == null) return null;
    if (Buffer.isBuffer(body)) return Buffer.from(body);
    if (body instanceof Uint8Array) return Buffer.from(body);
    if (body instanceof ArrayBuffer) return Buffer.from(body);
    if (typeof body === 'string') return Buffer.from(body);
    return null;
  } catch {
    return null;
  }
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  const [bundleRoot, runtimeRoot, privateDir] = options.positionals;
  const metadata = {
    format: 'cabol-midnight-map-native-capture', version: 1, enrolled: ENROLLED_MAP,
    circuit: options.circuit, checkObserved: false, proveOk: false, verifyOk: false,
    outcome: 'not-run',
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
    const bzkirPath = path.join(bundle, 'zkir', `${options.circuit}.bzkir`);
    const proverPath = path.join(bundle, 'keys', `${options.circuit}.prover`);
    const verifierPath = path.join(bundle, 'keys', `${options.circuit}.verifier`);
    for (const needed of [path.join(bundle, 'contract/index.js'), bzkirPath, proverPath, verifierPath]) {
      if (!fs.statSync(needed).isFile()) fail('audit-keys-missing', 3);
    }
    metadata.bundleExecSha256 = sha256(execBytes);
    metadata.bzkir = { size: fs.statSync(bzkirPath).size, sha256: sha256(fs.readFileSync(bzkirPath)) };
    metadata.keySizes = { prover: fs.statSync(proverPath).size, verifier: fs.statSync(verifierPath).size };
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
        "export * as ledger from '@midnight-ntwrk/ledger-v8';",
        "export * as runtime from '@midnight-ntwrk/compact-runtime';",
        '',
      ].join('\n'));
      const sdk = await withDeadline(deadlineMs, () => import(pathToFileURL(path.join(temporary, 'sdk-loader.mjs')).href), 'sdk-load-timeout');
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
      const initialBytes = Buffer.from(initial.currentContractState.data.serialize());
      if (initialBytes.length === 0 || initialBytes.length > INITIAL_STATE_SIZE_LIMIT) {
        fail('initial-state-out-of-bounds', 2);
      }
      metadata.initialState = { size: initialBytes.length, sha256: sha256(initialBytes) };
      metadata.call = { circuitId: options.circuit, argKinds: ['bytes32', 'uint64'], keyWidth: 32, valueBits: 64 };
      const assets = {
        zkir: fs.readFileSync(bzkirPath), prover: fs.readFileSync(proverPath), verifier: fs.readFileSync(verifierPath),
      };
      const allowed = new Set([options.circuit]);
      const copy = (kind) => {
        const value = assets[kind];
        if (!value) fail('audit-keys-missing', 3);
        return new Uint8Array(value);
      };
      const zkConfigProvider = Object.freeze({
        async getProverKey(id) { if (!allowed.has(id)) fail('circuit-outside-enrolled-subset', 2); return copy('prover'); },
        async getVerifierKey(id) { if (!allowed.has(id)) fail('circuit-outside-enrolled-subset', 2); return copy('verifier'); },
        async getZKIR(id) { if (!allowed.has(id)) fail('circuit-outside-enrolled-subset', 2); return copy('zkir'); },
      });
      const compiled = sdk.compactJs.CompiledContract.make(
        module.contractName, module.Contract).pipe(
        sdk.compactJs.CompiledContract.withWitnesses({}),
        sdk.compactJs.CompiledContract.withCompiledFileAssets(bundle));
      // Intercept the actual SDK fetch: capture the raw `/check` request
      // body without reconstruction, record per-endpoint transport versus
      // server outcomes, and forward everything untouched.
      const realFetch = globalThis.fetch;
      const endpointStatus = new Map();
      let checkBody = null;
      let checkCount = 0;
      globalThis.fetch = async (input, init) => {
        let pathname = '';
        try {
          const url = typeof input === 'string' ? input : input.url;
          pathname = new URL(String(url)).pathname;
        } catch { pathname = ''; }
        const isCheck = pathname === '/check' || pathname.endsWith('/check');
        if (isCheck) {
          checkCount += 1;
          if (checkBody === null) checkBody = await extractBody(input, init);
        }
        try {
          const response = await realFetch(input, init);
          if (!endpointStatus.has(pathname)) endpointStatus.set(pathname, response.status);
          return response;
        } catch (error) {
          if (!endpointStatus.has(pathname)) endpointStatus.set(pathname, 'transport-error');
          throw error;
        }
      };
      try {
        const timeout = Math.max(1, deadlineMs - Date.now());
        const headers = {};
        const credential = profile.credentials?.proofServer;
        if (credential?.header) {
          headers[credential.header] = fs.readFileSync(credential.tokenFile, 'utf8').trim();
        }
        let proofServerUrl = proofUrl.href;
        if (credential?.queryParameter) {
          const withToken = new URL(proofUrl.href);
          withToken.searchParams.set(credential.queryParameter,
            fs.readFileSync(credential.tokenFile, 'utf8').trim());
          proofServerUrl = withToken.href;
        }
        const proofProvider = sdk.proofHttp.httpClientProofProvider(
          proofServerUrl, zkConfigProvider, { timeout, headers });
        const coinPublicKey = ZERO_COIN_HEX;
        const encryptionPublicKey = ZERO_COIN_HEX;
        const deployment = await withDeadline(deadlineMs, () => sdk.contracts
          .createUnprovenDeployTxFromVerifierKeys(zkConfigProvider, coinPublicKey,
            { compiledContract: compiled, initialPrivateState: {} }, encryptionPublicKey),
        'deploy-prepare-timeout');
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
        const keyBytes = new Uint8Array(Buffer.from(CALL_KEY_HEX, 'hex'));
        const prepared = await withDeadline(deadlineMs, () => sdk.contracts
          .createUnprovenCallTxFromInitialStates(zkConfigProvider, {
            compiledContract: compiled, contractAddress, coinPublicKey,
            circuitId: options.circuit, args: [keyBytes, CALL_VALUE],
            initialContractState: runtime.ContractState.deserialize(state.serialize()),
            initialZswapChainState: ledger.ZswapChainState.deserializeFromLedgerState(chain.serialize()),
            ledgerParameters: chain.parameters, initialPrivateState: structuredClone({}),
          }, encryptionPublicKey), 'call-prepare-timeout');
        let transaction = null;
        let proveTransportError = false;
        try {
          transaction = await withDeadline(deadlineMs,
            () => proofProvider.proveTx(prepared.private.unprovenTx), 'prove-timeout');
        } catch (error) {
          if (error?.harnessKind) throw error;
          proveTransportError = [...endpointStatus.values()].includes('transport-error')
            || error instanceof TypeError;
          if (proveTransportError) fail('prove-transport-failure', 4);
          fail('proof-server-rejected', 5);
        }
        if (checkBody === null || checkBody.length === 0) fail('check-body-missing', 3);
        if (checkBody.length > CHECK_BODY_SIZE_LIMIT) fail('check-body-out-of-bounds', 3);
        metadata.checkObserved = true;
        metadata.checkCount = checkCount;
        const fileName = `check-${options.circuit}.bin`;
        atomicWrite(path.join(privateResolved, fileName), checkBody, 0o600);
        metadata.check = { file: fileName, size: checkBody.length, sha256: sha256(checkBody) };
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
        metadata.outcome = 'captured-proved-verified';
        metadata.proofServerHost = proofUrl.host;
        metadata.endpoints = [...endpointStatus.entries()].map(([endpoint, status]) => ({ endpoint, status }));
      } finally {
        globalThis.fetch = realFetch;
      }
    } finally {
      try { fs.rmSync(temporary, { recursive: true, force: true }); } catch { /* scratch only */ }
    }
    writeMetadata();
  } catch (error) {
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
    process.stderr.write(`midnight_map_native_capture: FAIL ${error?.harnessKind ?? 'failed'}\n`);
    process.exit(exit);
  }
}

main();
