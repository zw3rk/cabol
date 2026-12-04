// Offline unit tests for the M5 map-native capture harness helpers.
//
// Covers only logic that runs without the audit bundle, pinned SDK closure,
// keys or proof server: deadline settlement/cleanup, enrolled call-argument
// derivation against the committed C1 golden, value rendering, the ephemeral
// capture proxy (save-before-forward exact bytes, mode 600, route/body
// bounds, paired /prove response byte-equality/mode 600/status/body-bound
// controls, no payload logging) against a loopback stub upstream, and the
// sanitized error classifier. The gated end-to-end capture still runs only
// through the controller heavy gate; nothing here claims a proof result.
//
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import {
  CALL_KEY_HEX,
  CHECK_BODY_SIZE_LIMIT,
  RESPONSE_BODY_SIZE_LIMIT,
  assertEnrolledC1,
  atomicWrite,
  classifyProxyError,
  deriveCallActuals,
  parseArgs,
  parseCallValue,
  readBoundedUpstreamBody,
  startCaptureProxy,
  valueToString,
  withDeadline,
} from './midnight_map_native_capture.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const c1Exec = JSON.parse(fs.readFileSync(
  path.join(here, '../../test/golden/midnight/map_read_js/contract.midnight-exec.json.golden'), 'utf8'));

test('direct capture invocation refuses an outside symlink into a checkout', () => {
  const build = path.resolve(here, '../../build');
  fs.mkdirSync(build, { recursive: true });
  const target = fs.mkdtempSync(path.join(build, 'map-capture-private-test-'));
  const outside = fs.mkdtempSync(path.join(os.tmpdir(), 'map-capture-link-test-'));
  try {
    const link = path.join(outside, 'private');
    fs.symlinkSync(target, link, 'dir');
    const result = spawnSync(process.execPath, [path.join(here, 'midnight_map_native_capture.mjs'),
      'unused-bundle', 'unused-runtime', link, '--profile', 'unused-profile',
      '--metadata-out', path.join(outside, 'report.json')], { encoding: 'utf8', timeout: 5000 });
    assert.equal(result.status, 2);
    assert.match(result.stderr, /private-dir-inside-checkout/);
    assert.deepEqual(fs.readdirSync(target), []);
  } finally {
    fs.rmSync(outside, { recursive: true, force: true });
    fs.rmSync(target, { recursive: true, force: true });
  }
});

// The managed sandbox denies loopback bind (listen EPERM). Proxy tests skip
// explicitly there — a skipped claim, never a passing one — and execute at
// the controller gate or any checkout where loopback is permitted.
async function bindLoopback(t, server) {
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(0, '127.0.0.1', () => {
        server.off('error', reject);
        resolve();
      });
    });
    return server.address().port;
  } catch (error) {
    if (error?.code === 'EPERM' || error?.code === 'EACCES') {
      t.skip(`loopback bind denied by sandbox (${error.code}); run outside the sandbox`);
      return null;
    }
    throw error;
  }
}

test('withDeadline settles values and clears timers', async () => {
  assert.equal(await withDeadline(Date.now() + 5000, () => 42, 'deadline-kind'), 42);
  await assert.rejects(
    withDeadline(Date.now() + 20, () => new Promise(() => {}), 'deadline-kind'),
    (error) => error.harnessKind === 'deadline-kind' && error.harnessExit === 4);
});

test('deriveCallActuals pins the enrolled C1 call and refuses shape drift', () => {
  const actuals = deriveCallActuals(c1Exec, 'insert_and_read');
  assert.equal(actuals.length, 2);
  assert.equal(actuals[0].input.compactName, 'account_key');
  assert.deepEqual(Buffer.from(actuals[0].value).toString('hex'), CALL_KEY_HEX);
  assert.equal(actuals[1].input.compactName, 'new_balance');
  assert.equal(actuals[1].value, 10n);
  assert.throws(() => deriveCallActuals(c1Exec, 'missing_circuit'),
    (error) => error.harnessKind === 'call-arity-unexpected' && error.harnessExit === 2);
  const drifted = JSON.parse(JSON.stringify(c1Exec));
  drifted.descriptors.find((d) => d.id === 'd1').compactType = 'Uint<32>';
  assert.throws(() => deriveCallActuals(drifted, 'insert_and_read'),
    (error) => error.harnessKind === 'call-arity-unexpected' && error.harnessExit === 2);
  assert.throws(() => assertEnrolledC1(drifted, 'insert_and_read'));
});

test('enrolled gate admits read_balance read-only and parameterized exact-u64 values', () => {
  assert.doesNotThrow(() => assertEnrolledC1(c1Exec, 'insert_and_read'));
  assert.doesNotThrow(() => assertEnrolledC1(c1Exec, 'read_balance'));
  assert.throws(() => assertEnrolledC1(c1Exec, 'missing_circuit'),
    (error) => error.harnessKind === 'circuit-outside-enrolled-subset' && error.harnessExit === 2);
  const withInsert = JSON.parse(JSON.stringify(c1Exec));
  const read = withInsert.circuits.find((c) => c.compactName === 'read_balance');
  read.body.push({ step: 'query-map-insert', cell: 0, descriptor: 'd2' });
  assert.throws(() => assertEnrolledC1(withInsert, 'read_balance'));
  const readActuals = deriveCallActuals(c1Exec, 'read_balance');
  assert.equal(readActuals.length, 1);
  assert.equal(readActuals[0].input.compactName, 'account_key');
  const wide = deriveCallActuals(c1Exec, 'insert_and_read', 171205n);
  assert.equal(wide[1].value, 171205n);
  const max = deriveCallActuals(c1Exec, 'insert_and_read', 18446744073709551615n);
  assert.equal(max[1].value, 18446744073709551615n);
  assert.throws(() => deriveCallActuals(c1Exec, 'insert_and_read', -1n));
  assert.throws(() => deriveCallActuals(c1Exec, 'insert_and_read', 18446744073709551616n));
});

test('parseCallValue defaults exact-u64 and refuses out-of-range', () => {
  assert.equal(parseCallValue(null), 10n);
  assert.equal(parseCallValue(undefined), 10n);
  assert.equal(parseCallValue('171205'), 171205n);
  assert.equal(parseCallValue('18446744073709551615'), 18446744073709551615n);
  assert.throws(() => parseCallValue('18446744073709551616'));
  assert.throws(() => parseCallValue('-1'));
  assert.throws(() => parseCallValue('10.5'));
  const parsed = parseArgs(['b', 'r', 'p', '--profile', 'x', '--metadata-out', 'y',
    '--circuit', 'read_balance', '--call-value', '171205']);
  assert.equal(parsed.circuit, 'read_balance');
  assert.equal(parsed.callValue, 171205n);
});

test('valueToString renders public call strings without payloads', () => {
  assert.equal(valueToString(new Uint8Array([0, 255])), '00ff');
  assert.equal(valueToString(10n), '10');
});

test('capture proxy saves exact /check bytes mode 600 before forwarding', async (t) => {
  const upstreamReceived = [];
  const upstream = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      upstreamReceived.push({ url: req.url, body: Buffer.concat(chunks) });
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/octet-stream');
      res.end(Buffer.from([9, 9, 9]));
    });
  });
  const upstreamPort = await bindLoopback(t, upstream);
  if (upstreamPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${upstreamPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-insert_and_read.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
  });
  t.after(() => proxy.close());
  const sent = Buffer.from([1, 2, 3, 4]);
  const checkRes = await fetch(`${proxy.url}check`, {
    method: 'POST', body: sent, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(checkRes.status, 200);
  assert.deepEqual(Buffer.from(await checkRes.arrayBuffer()), Buffer.from([9, 9, 9]));
  assert.equal(proxy.checkCount, 1);
  assert.equal(proxy.checkSaved, true);
  const saved = path.join(privateDir, 'check-insert_and_read.bin');
  assert.deepEqual(fs.readFileSync(saved), sent);
  assert.equal(fs.statSync(saved).mode & 0o777, 0o600);
  assert.equal(upstreamReceived.length, 1);
  assert.deepEqual(upstreamReceived[0].body, sent);
  assert.deepEqual(proxy.endpointStatus, [{ endpoint: '/check', status: 200 }]);
  const missing = await fetch(`${proxy.url}status`, { method: 'GET' });
  assert.equal(missing.status, 404);
  await missing.arrayBuffer();
});

test('capture proxy saves exact /prove bytes mode 600 separately before forwarding', async (t) => {
  const upstreamReceived = [];
  const upstream = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      upstreamReceived.push({ url: req.url, body: Buffer.concat(chunks) });
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/octet-stream');
      res.end(Buffer.from([7, 7]));
    });
  });
  const upstreamPort = await bindLoopback(t, upstream);
  if (upstreamPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${upstreamPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-read_balance.bin',
    proveFileName: 'prove-read_balance.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
  });
  t.after(() => proxy.close());
  const sentCheck = Buffer.from([5, 6]);
  const sentProve = Buffer.from([8, 9, 10]);
  const checkRes = await fetch(`${proxy.url}check`, {
    method: 'POST', body: sentCheck, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(checkRes.status, 200);
  await checkRes.arrayBuffer();
  const proveRes = await fetch(`${proxy.url}prove`, {
    method: 'POST', body: sentProve, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(proveRes.status, 200);
  await proveRes.arrayBuffer();
  assert.equal(proxy.checkSaved, true);
  assert.equal(proxy.proveSaved, true);
  assert.equal(proxy.proveCount, 1);
  assert.deepEqual(fs.readFileSync(path.join(privateDir, 'check-read_balance.bin')), sentCheck);
  assert.deepEqual(fs.readFileSync(path.join(privateDir, 'prove-read_balance.bin')), sentProve);
  assert.equal(fs.statSync(path.join(privateDir, 'prove-read_balance.bin')).mode & 0o777, 0o600);
  assert.deepEqual(upstreamReceived[1].body, sentProve);
});

test('capture proxy bounds bodies and routes', async (t) => {
  const upstream = http.createServer((req, res) => {
    req.resume();
    req.on('end', () => { res.statusCode = 200; res.end(Buffer.from([0])); });
  });
  const boundPort = await bindLoopback(t, upstream);
  if (boundPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${boundPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-insert_and_read.bin',
    sizeLimit: 4,
  });
  t.after(() => proxy.close());
  const oversize = await fetch(`${proxy.url}check`, {
    method: 'POST', body: Buffer.from([1, 2, 3, 4, 5]),
    headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(oversize.status, 413);
  await oversize.arrayBuffer();
  assert.equal(proxy.checkSaved, false);
});

test('classifyProxyError keeps transport, verdicts and unknowns distinct', () => {
  const transport = { endpointStatus: [{ endpoint: '/check', status: 'upstream-transport-error' }] };
  const rejected = { endpointStatus: [{ endpoint: '/check', status: 500 }] };
  const quiet = { endpointStatus: [] };
  assert.equal(classifyProxyError(new TypeError('fetch failed'), quiet, 'check').harnessKind,
    'check-transport-failure');
  assert.equal(classifyProxyError(new TypeError('fetch failed'), quiet, 'check').harnessExit, 4);
  assert.equal(classifyProxyError(new Error('boom'), transport, 'check').harnessKind,
    'check-transport-failure');
  assert.equal(classifyProxyError(new Error('boom'), rejected, 'check').harnessKind, 'check-rejected');
  assert.equal(classifyProxyError(new Error('boom'), rejected, 'check').harnessExit, 5);
  assert.equal(classifyProxyError(new Error('boom'), quiet, 'check').harnessKind, 'check-failed');
  assert.equal(classifyProxyError(new Error('boom'), quiet, 'prove').harnessKind, 'prove-failed');
  const through = Object.assign(new Error('x'), { harnessKind: 'kept', harnessExit: 2 });
  assert.equal(classifyProxyError(through, quiet, 'prove'), through);
});

test('atomicWrite lands mode 600', (t) => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-atomic-test-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const file = path.join(dir, 'check.bin');
  atomicWrite(file, Buffer.from([7]), 0o600);
  assert.deepEqual(fs.readFileSync(file), Buffer.from([7]));
  assert.equal(fs.statSync(file).mode & 0o777, 0o600);
});

test('capture proxy saves paired /prove response bytes mode 600 before forwarding', async (t) => {
  // Offline stub only: a fixed upstream response stands in for the proof
  // server; nothing here proves, verifies, or claims a real proof result.
  const responseBody = Buffer.from([21, 22, 23, 24]);
  const upstreamReceived = [];
  const upstream = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      upstreamReceived.push({ url: req.url, body: Buffer.concat(chunks) });
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/octet-stream');
      res.end(responseBody);
    });
  });
  const upstreamPort = await bindLoopback(t, upstream);
  if (upstreamPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${upstreamPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-read_balance.bin',
    proveFileName: 'prove-read_balance.bin',
    responseFileName: 'response-read_balance.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
    responseSizeLimit: RESPONSE_BODY_SIZE_LIMIT,
  });
  t.after(() => proxy.close());
  const sentProve = Buffer.from([8, 9, 10]);
  const proveRes = await fetch(`${proxy.url}prove`, {
    method: 'POST', body: sentProve, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(proveRes.status, 200);
  assert.deepEqual(Buffer.from(await proveRes.arrayBuffer()), responseBody);
  assert.equal(proxy.proveSaved, true);
  assert.equal(proxy.proveRetryMismatch, false);
  assert.equal(proxy.responseSaved, true);
  assert.equal(proxy.responseCount, 1);
  const savedResponse = path.join(privateDir, 'response-read_balance.bin');
  assert.deepEqual(fs.readFileSync(savedResponse), responseBody);
  assert.equal(fs.statSync(savedResponse).mode & 0o777, 0o600);
  assert.deepEqual(fs.readFileSync(path.join(privateDir, 'prove-read_balance.bin')), sentProve);
  assert.deepEqual(upstreamReceived[0].body, sentProve);
});

test('capture proxy never fulfills a mismatched prove retry response', async (t) => {
  // Offline stub only: a retried /prove body differing from the saved first
  // request must mark proveRetryMismatch and must not overwrite either the
  // saved request or any paired response. No proof claim is made here.
  const upstream = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      req.resume?.();
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/octet-stream');
      res.end(Buffer.from([31, 32]));
    });
  });
  const upstreamPort = await bindLoopback(t, upstream);
  if (upstreamPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${upstreamPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-insert_and_read.bin',
    proveFileName: 'prove-insert_and_read.bin',
    responseFileName: 'response-insert_and_read.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
    responseSizeLimit: RESPONSE_BODY_SIZE_LIMIT,
  });
  t.after(() => proxy.close());
  const first = Buffer.from([1, 1, 1]);
  const retry = Buffer.from([2, 2, 2]);
  const firstRes = await fetch(`${proxy.url}prove`, {
    method: 'POST', body: first, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(firstRes.status, 200);
  await firstRes.arrayBuffer();
  assert.equal(proxy.responseSaved, true);
  const savedResponse = fs.readFileSync(path.join(privateDir, 'response-insert_and_read.bin'));
  const secondRes = await fetch(`${proxy.url}prove`, {
    method: 'POST', body: retry, headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(secondRes.status, 200);
  await secondRes.arrayBuffer();
  assert.equal(proxy.proveRetryMismatch, true);
  assert.deepEqual(fs.readFileSync(path.join(privateDir, 'prove-insert_and_read.bin')), first);
  assert.deepEqual(fs.readFileSync(path.join(privateDir, 'response-insert_and_read.bin')), savedResponse);
});

test('capture proxy refuses non-200 and oversize prove responses without saving', async (t) => {
  // Offline stubs only: non-200 responses are relayed with status intact
  // but never saved, and oversize 200 bodies fail closed with 502 under
  // the generous C1 response cap. No proof claim is made here.
  const failing = http.createServer((req, res) => {
    req.resume();
    req.on('end', () => { res.statusCode = 500; res.end(Buffer.from([0])); });
  });
  const failingPort = await bindLoopback(t, failing);
  if (failingPort === null) return;
  t.after(() => new Promise((resolve) => failing.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const rejected = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${failingPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-insert_and_read.bin',
    proveFileName: 'prove-insert_and_read.bin',
    responseFileName: 'response-insert_and_read.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
    responseSizeLimit: RESPONSE_BODY_SIZE_LIMIT,
  });
  t.after(() => rejected.close());
  const refused = await fetch(`${rejected.url}prove`, {
    method: 'POST', body: Buffer.from([4, 5]), headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(refused.status, 500);
  await refused.arrayBuffer();
  assert.equal(rejected.proveSaved, true);
  assert.equal(rejected.responseSaved, false);
  assert.equal(fs.existsSync(path.join(privateDir, 'response-insert_and_read.bin')), false);

  const big = http.createServer((req, res) => {
    req.resume();
    req.on('end', () => { res.statusCode = 200; res.end(Buffer.from([1, 2, 3, 4])); });
  });
  const bigPort = await bindLoopback(t, big);
  if (bigPort === null) return;
  t.after(() => new Promise((resolve) => big.close(() => resolve())));
  const privateDir2 = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir2, { recursive: true, force: true }));
  const bounded = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${bigPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir2,
    fileName: 'check-insert_and_read.bin',
    proveFileName: 'prove-insert_and_read.bin',
    responseFileName: 'response-insert_and_read.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
    responseSizeLimit: 2,
  });
  t.after(() => bounded.close());
  const oversize = await fetch(`${bounded.url}prove`, {
    method: 'POST', body: Buffer.from([6]), headers: { 'Content-Type': 'application/octet-stream' },
  });
  assert.equal(oversize.status, 502);
  await oversize.arrayBuffer();
  assert.equal(bounded.responseSaved, false);
  assert.equal(fs.existsSync(path.join(privateDir2, 'response-insert_and_read.bin')), false);
});

test('bounded upstream reader cancels early without consuming all chunks', async (t) => {
  // Offline synthetic Response only (no network, no proof claim): the
  // streamed reader must cancel as soon as the cap is exceeded, so only a
  // strict prefix of chunks is pulled; a post-hoc arrayBuffer-then-length
  // check would pull every chunk first.
  const TOTAL_CHUNKS = 16;
  let pulls = 0;
  let cancelled = false;
  const stream = new ReadableStream({
    pull(controller) {
      pulls += 1;
      if (pulls <= TOTAL_CHUNKS) controller.enqueue(new Uint8Array([1, 2, 3, 4]));
      else controller.close();
    },
    cancel() { cancelled = true; },
  });
  const oversize = new Response(stream, { status: 200 });
  await assert.rejects(readBoundedUpstreamBody(oversize, 2),
    (error) => error?.harnessKind === 'response-body-out-of-bounds');
  assert.ok(pulls < TOTAL_CHUNKS, `expected early cancel after ${pulls}/${TOTAL_CHUNKS} pulls`);
  assert.equal(cancelled, true);
  // Valid byte-equal control still passes through the same streamed path.
  const valid = new Response(Buffer.from([21, 22, 23, 24]), { status: 200 });
  assert.deepEqual(await readBoundedUpstreamBody(valid, RESPONSE_BODY_SIZE_LIMIT),
    Buffer.from([21, 22, 23, 24]));
});

test('capture proxy cancels streamed oversize responses early without reading all chunks', async (t) => {
  // Offline stub only: the upstream streams many delayed chunks. A bounded
  // streamed reader cancels as soon as the small cap is exceeded, so the
  // proxy answers 502 after the first over-cap chunk while the upstream has
  // only written a prefix; a post-hoc arrayBuffer-then-byteLength reader
  // would instead consume every chunk first. No proof claim is made here.
  const TOTAL_CHUNKS = 40;
  const CHUNK = Buffer.alloc(16, 7);
  let chunksWritten = 0;
  let upstreamSawCloseBeforeEnd = false;
  let upstreamEnded = false;
  const upstream = http.createServer((req, res) => {
    req.resume();
    req.on('end', async () => {
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/octet-stream');
      let ended = false;
      res.on('close', () => { if (!ended) upstreamSawCloseBeforeEnd = true; });
      for (let i = 0; i < TOTAL_CHUNKS; i++) {
        if (res.destroyed || res.writableEnded) break;
        try {
          res.write(CHUNK);
        } catch { break; }
        chunksWritten += 1;
        await new Promise((resolve) => setTimeout(resolve, 10));
      }
      if (!res.destroyed && !res.writableEnded) {
        try { res.end(); } catch { /* bounded */ }
        ended = true;
        upstreamEnded = true;
      }
    });
  });
  const upstreamPort = await bindLoopback(t, upstream);
  if (upstreamPort === null) return;
  t.after(() => new Promise((resolve) => upstream.close(() => resolve())));
  const privateDir = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-proxy-test-'));
  t.after(() => fs.rmSync(privateDir, { recursive: true, force: true }));
  const proxy = await startCaptureProxy({
    upstream: new URL(`http://127.0.0.1:${upstreamPort}/`),
    headerAuth: null,
    queryAuth: null,
    privateResolved: privateDir,
    fileName: 'check-insert_and_read.bin',
    proveFileName: 'prove-insert_and_read.bin',
    responseFileName: 'response-insert_and_read.bin',
    sizeLimit: CHECK_BODY_SIZE_LIMIT,
    responseSizeLimit: 2,
  });
  t.after(() => proxy.close());
  const oversize = await fetch(`${proxy.url}prove`, {
    method: 'POST', body: Buffer.from([6]), headers: { 'Content-Type': 'application/octet-stream' },
  });
  const chunksAtResponse = chunksWritten;
  assert.equal(oversize.status, 502);
  await oversize.arrayBuffer();
  assert.equal(proxy.responseSaved, false);
  assert.equal(fs.existsSync(path.join(privateDir, 'response-insert_and_read.bin')), false);
  // Early cancellation: only a strict prefix of the slow stream was read.
  assert.ok(chunksAtResponse < TOTAL_CHUNKS,
    `expected early cancel after ${chunksAtResponse}/${TOTAL_CHUNKS} chunks`);
  assert.equal(upstreamEnded, false);
  for (let i = 0; i < 100 && !upstreamSawCloseBeforeEnd; i++) {
    await new Promise((resolve) => setTimeout(resolve, 10));
  }
  assert.equal(upstreamSawCloseBeforeEnd, true);
});
