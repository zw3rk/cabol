// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, chmodSync, statSync, symlinkSync, rmSync, realpathSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { createRecorder, runMeasurement, openMetricsSink, installedImporter, parseArguments } from '../../../scripts/test/midnight_wallet_sync_metrics.mjs';

const SECRET = 'SECRET_address_https://token@private.invalid_seed';
const lanes = ['shielded', 'unshielded', 'dust'];
function harness(write) {
  let now = 0, callback, active = 0;
  const records = [], observers = {}, stopped = [], unsubscribeFailures = new Set();
  const recorder = createRecorder({
    sink: { write: write ?? (r => records.push(r)), close() {} },
    now: () => now, memory: () => ({ rss: 100, heapUsed: 50, heapTotal: 80, external: 20, arrayBuffers: 10 }),
    heapLimit: () => 500, cpu: () => ({ user: now * 2, system: now }),
    setInterval: fn => { active++; callback = fn; return 1; },
    clearInterval: () => { active--; },
  });
  const components = Object.fromEntries(lanes.map(lane => [lane, {
    state: { subscribe(observer) { observers[lane] = observer; return { unsubscribe() { delete observers[lane]; if (unsubscribeFailures.has(lane)) throw new Error(SECRET); } }; } },
    start(...args) { assert.equal(this, components[lane]); return Promise.resolve(args[0]); },
    stop() { assert.equal(this, components[lane]); stopped.push(lane); return Promise.resolve(); },
  }]));
  const facade = {
    async start(...args) { assert.equal(this, facade); await Promise.all(lanes.map(l => components[l].start(...args))); },
    async stop() { assert.equal(this, facade); await Promise.all(lanes.map(l => components[l].stop())); },
  };
  const namespace = Object.freeze({ marker: SECRET, WalletFacade: class {
    static async init(params) { assert.equal(this, namespace.WalletFacade); for (const l of lanes) assert.equal(await params[l].call(params, SECRET), components[l]); return facade; }
  } });
  const initialize = async () => {
    const ns = await recorder.importModule('@midnight-ntwrk/wallet-sdk-facade', async () => namespace);
    assert.equal(ns.marker, SECRET);
    assert.equal(namespace.WalletFacade.init.name, 'init');
    const params = Object.fromEntries(lanes.map(l => [l, function(arg) { assert.equal(arg, SECRET); assert.equal(this, params); return Promise.resolve(components[l]); }]));
    // The wrapper preserves the original callbacks' receiver, namely the copied init object.
    for (const l of lanes) params[l] = function(arg) { assert.equal(arg, SECRET); assert.equal(this.configuration, SECRET); return Promise.resolve(components[l]); };
    params.configuration = SECRET;
    assert.equal(await ns.WalletFacade.init(params), facade);
    return facade;
  };
  function emit(lane, index, strict = false) {
    const progress = { appliedIndex: index, highestRelevantWalletIndex: 20, highestIndex: 30, highestRelevantIndex: 25, appliedId: index, highestTransactionId: 40, isConnected: true, isStrictlyComplete: () => strict, secret: SECRET };
    observers[lane].next(lane === 'unshielded' ? { progress, address: SECRET } : { state: { progress, secret: SECRET } });
  }
  return { recorder, records, observers, components, initialize, emit, stopped, unsubscribeFailures, pulse(t) { now = t; callback(); }, time(t) { now = t; }, active: () => active };
}

test('default-off has no sink, instrumentation dependencies, observer or timer', async () => {
  let closed = 0, options;
  const runtime = { loadProfile: async () => ({ secret: SECRET }), createWalletContext: async o => { options = o; return { close: async () => closed++ }; } };
  await runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 900, epoch: () => 100 });
  assert.equal(Object.hasOwn(options, 'dependencies'), false);
  assert.deepEqual(options.requiredTokenKinds, lanes);
  assert.equal(options.deadlineEpochMs, 180100);
  assert.equal(closed, 1);
});

test('enabled lifecycle, immediate scalar projection, first strict, marginal rates and reset', async () => {
  const h = harness(); const facade = await h.initialize();
  await facade.start(SECRET);
  for (const l of lanes) h.emit(l, 2);
  h.pulse(2000);
  h.time(2500); for (const l of lanes) h.emit(l, 8, true);
  h.pulse(4000);
  h.time(4500); for (const l of lanes) h.emit(l, 1);
  h.pulse(6000);
  await facade.stop(); await h.recorder.dispose();
  const samples = h.records.filter(r => r.type === 'sample');
  assert.equal(samples[1].lanes[0].ratePerSecond, 3);
  assert.equal(samples[1].lanes[1].appliedId, 8);
  assert.equal(samples[1].lanes[0].firstStrictMs, 2500);
  assert.equal(samples[2].lanes[0].reset, 1);
  assert.equal(samples[2].lanes[0].ratePerSecond, null);
  assert.equal(samples[0].cpuUserMicros, 4000);
  assert.equal(samples[0].intervalMs, 2000);
  assert.equal(samples[0].delayMs, 0);
  for (const phase of ['import.facade', 'facade.init', 'shielded.factory', 'unshielded.factory', 'dust.factory', 'facade.start', 'facade.stop', 'shielded.start', 'shielded.stop']) assert.ok(h.records.some(r => r.phase === phase), phase);
  assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
  assert.ok(!JSON.stringify(h.records).includes(SECRET));
});

test('timed calls retain receiver, arguments, return identity and original rejection', async () => {
  const h = harness(); const value = Promise.resolve(SECRET); const owner = {};
  const call = h.recorder.wrap('seed.read', function(arg) { assert.equal(this, owner); assert.equal(arg, SECRET); return value; });
  assert.equal(call.call(owner, SECRET), value); await value;
  const error = new Error(SECRET);
  assert.throws(() => h.recorder.wrap('seed.read', () => { throw error; })(), e => e === error);
  await assert.rejects(h.recorder.wrap('seed.read', () => Promise.reject(error))(), e => e === error);
  await h.recorder.dispose(); assert.ok(!JSON.stringify(h.records).includes(SECRET));
});

test('observer error and sink failure reject and dispose all subscriptions and timer', async () => {
  for (const mode of ['observer', 'sink']) {
    let fail = false; const h = harness(() => { if (fail) throw new Error(SECRET); });
    await h.initialize(); const rejected = assert.rejects(h.recorder.failure, /measurement failed/);
    if (mode === 'observer') h.observers.dust.error(new Error(SECRET)); else { fail = true; h.pulse(2000); }
    await rejected; await h.recorder.dispose();
    assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
    assert.deepEqual(new Set(h.stopped), new Set(lanes));
  }
});

test('success closes context; failure, cancellation and late context are cleaned without terminal', async () => {
  for (const mode of ['success', 'error', 'cancel']) {
    const h = harness(); let closed = 0, release; const signal = new AbortController();
    const runtime = { loadProfile: async () => ({}), readSecret() {}, createWalletContext: async () => {
      if (mode === 'error') throw new Error(SECRET);
      if (mode === 'cancel') await new Promise(r => { release = r; });
      return { close: async () => closed++ };
    } };
    const run = runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder: h.recorder, importModule() {}, signal: signal.signal });
    if (mode === 'cancel') { await new Promise(setImmediate); signal.abort(); }
    if (mode === 'success') await run; else await assert.rejects(run, /measurement failed/);
    if (release) { release(); await new Promise(setImmediate); }
    assert.equal(closed, mode === 'error' ? 0 : 1);
    assert.equal(h.records.some(r => r.type === 'terminal'), mode === 'success');
    assert.equal(h.active(), 0);
  }
});

test('sink exclusively creates private bounded files; rejects symlinks, existing files and public dirs', () => {
  const dir = realpathSync(mkdtempSync(join(tmpdir(), 'wallet-metrics-'))); chmodSync(dir, 0o700);
  try {
    const file = join(dir, 'metrics.jsonl'); const sink = openMetricsSink(file, { maxRecords: 2 });
    sink.write({ type: 'header', version: 1 }); sink.write({ type: 'terminal', elapsedMs: 1 });
    assert.throws(() => sink.write({ type: 'terminal', elapsedMs: 2 })); sink.close();
    assert.equal(statSync(file).mode & 0o777, 0o600);
    readFileSync(file, 'utf8').trim().split('\n').forEach(line => JSON.parse(line));
    assert.throws(() => openMetricsSink(file)); symlinkSync(file, join(dir, 'link'));
    assert.throws(() => openMetricsSink(join(dir, 'link')));
    assert.throws(() => openMetricsSink('relative.jsonl'));
    chmodSync(dir, 0o755); assert.throws(() => openMetricsSink(join(dir, 'public')));
  } finally { rmSync(dir, { recursive: true, force: true }); }
});

test('installed ESM importer uses import-only package exports relative to wallet.mjs', async () => {
  const dir = mkdtempSync(join(tmpdir(), 'wallet-esm-'));
  try {
    const pkg = join(dir, 'node_modules', 'import-only'); mkdirSync(pkg, { recursive: true });
    writeFileSync(join(dir, 'wallet.mjs'), '');
    writeFileSync(join(pkg, 'package.json'), JSON.stringify({ type: 'module', exports: { import: './entry.mjs' } }));
    writeFileSync(join(pkg, 'entry.mjs'), 'export const answer = 42; export default 7;');
    const importer = installedImporter(pathToFileURL(join(dir, 'wallet.mjs')).href);
    const ns = await importer('import-only'); importer.close();
    assert.equal(ns.answer, 42); assert.equal(ns.default, 7); assert.equal(Object.prototype.toString.call(ns), '[object Module]');
  } finally { rmSync(dir, { recursive: true, force: true }); }
});

test('CLI validates duration and absolute metrics path without disclosing arguments', () => {
  const p = parseArguments(['/runtime', '/profile', '999', '--metrics', '/private/new.jsonl']);
  assert.equal(p.durationSeconds, 180);
  for (const args of [[SECRET], ['/r', '/p', 'NaN'], ['/r', '/p', '1', '--metrics', SECRET], ['/r', '/p', '0']]) assert.throws(() => parseArguments(args), e => !String(e).includes(SECRET));
});


test('closed schema rejects unsafe progress values and detects an intra-interval reset', async () => {
  const h = harness(); await h.initialize();
  h.emit('shielded', 10n); h.pulse(2000);
  h.emit('shielded', 2n); h.emit('shielded', 12n); h.pulse(5000);
  let inspected = false;
  h.emit('dust', { toJSON() { inspected = true; return SECRET; } });
  h.emit('unshielded', BigInt(Number.MAX_SAFE_INTEGER) + 1n); h.pulse(7000);
  const samples = h.records.filter(r => r.type === 'sample');
  assert.equal(samples[1].lanes[0].ratePerSecond, null);
  assert.equal(samples[1].lanes[0].reset, 1); assert.equal(samples[1].delayMs, 1000);
  assert.equal(samples[2].lanes[1].appliedId, null); assert.equal(samples[2].lanes[2].appliedIndex, null);
  assert.equal(inspected, false);
  assert.deepEqual(Object.keys(samples[0]).sort(), ['type','elapsedMs','intervalMs','delayMs','rssBytes','heapUsedBytes','heapTotalBytes','externalBytes','arrayBuffersBytes','heapSizeLimitBytes','cpuUserMicros','cpuSystemMicros','lanes'].sort());
  const common = ['lane','emissions','firstStateMs','firstStrictMs','sinceProgressMs','connected','strict','ratePerSecond','reset'];
  for (const row of samples[2].lanes) assert.deepEqual(Object.keys(row).sort(), [...common, ...(row.lane === 'unshielded' ? ['appliedId','highestTransactionId'] : ['appliedIndex','highestRelevantWalletIndex','highestIndex','highestRelevantIndex'])].sort());
  await h.recorder.dispose();
});

test('all import intervals close on rejection without changing the original namespace or error', async () => {
  const h = harness(), error = new Error(SECRET), unchanged = Object.freeze({ secret: SECRET });
  const packages = ['@midnight-ntwrk/ledger-v8', '@midnight-ntwrk/wallet-sdk-facade', '@midnight-ntwrk/wallet-sdk-shielded', '@midnight-ntwrk/wallet-sdk-unshielded-wallet', '@midnight-ntwrk/wallet-sdk-dust-wallet', '@midnight-ntwrk/wallet-sdk-hd', 'rxjs', 'ws'];
  for (const name of packages) {
    if (name.endsWith('facade')) await assert.rejects(h.recorder.importModule(name, () => Promise.reject(error)), e => e === error);
    else assert.equal(await h.recorder.importModule(name, async () => unchanged), unchanged);
  }
  assert.equal(h.records.find(r => r.phase === 'imports').ok, 0);
  assert.equal(h.records.filter(r => r.phase?.startsWith('import.')).length, 8);
  assert.ok(!JSON.stringify(h.records).includes(SECRET)); await h.recorder.dispose();
});

test('deadline rejection, unsubscribe and close failures cannot report success', async () => {
  for (const mode of ['timeout', 'unsubscribe', 'stop']) {
    const h = harness(); await h.initialize();
    if (mode === 'unsubscribe') h.unsubscribeFailures.add('dust');
    let closed = 0;
    const runtime = { loadProfile: async () => ({}), createWalletContext: async () => {
      if (mode === 'timeout') { await new Promise(r => setTimeout(r, 5)); throw new Error('MIDNIGHT-PRODUCT-PENDING'); }
      return { async close() { closed++; if (mode === 'stop') throw new Error(SECRET); } };
    } };
    await assert.rejects(runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder: h.recorder }), /measurement failed/);
    assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
    assert.equal(h.records.some(r => r.type === 'terminal'), false);
  }
});

test('CLI mock success and errors suppress sentinel SDK stdout/stderr and emit one fixed result', () => {
  const dir = realpathSync(mkdtempSync(join(tmpdir(), 'wallet-cli-')));
  const entry = new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs', import.meta.url);
  try {
    const base = join(dir, 'share/cabol/midnight'); mkdirSync(base, { recursive: true });
    writeFileSync(join(base, 'config.mjs'), `export async function loadProfile() { return {}; }`);
    writeFileSync(join(base, 'loader.mjs'), `export function installRuntimeResolver() {}`);
    for (const mode of ['success', 'error']) {
      writeFileSync(join(base, 'wallet.mjs'), `export async function createWalletContext(options) {
        if ('dependencies' in options) throw Error('unexpected instrumentation');
        if (options.requiredTokenKinds.join(',') !== 'shielded,unshielded,dust') throw Error('wrong readiness');
        console.error(${JSON.stringify(SECRET)}); process.stdout.write(${JSON.stringify(SECRET)}); process.stderr.write(${JSON.stringify(SECRET)});
        ${mode === 'error' ? `throw Error(${JSON.stringify(SECRET)});` : 'return { async close() {} };'}
      }`);
      const result = spawnSync(process.execPath, [entry.pathname, dir, '/mock-profile', '180'], { encoding: 'utf8', timeout: 5000 });
      assert.equal(result.status, mode === 'success' ? 0 : 1); assert.equal(result.stderr, '');
      const record = JSON.parse(result.stdout); assert.deepEqual(Object.keys(record), ['format','version','complete','code']);
      assert.equal(record.complete, mode === 'success'); assert.ok(!result.stdout.includes(SECRET));
    }
  } finally { rmSync(dir, { recursive: true, force: true }); }
});


test('observer projection failure discards secret state and stops measurements', async () => {
  const h = harness(); await h.initialize();
  const rejected = assert.rejects(h.recorder.failure, /measurement failed/);
  h.observers.dust.next({ get state() { throw new Error(SECRET); } });
  await rejected; await h.recorder.dispose();
  assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
  assert.ok(!JSON.stringify(h.records).includes(SECRET));
});

test('sink close failure remains a fixed failure even after operation completion', async () => {
  let active = 0;
  const recorder = createRecorder({ sink: { write() {}, close() { throw new Error(SECRET); } },
    setInterval() { active++; return 1; }, clearInterval() { active--; } });
  const runtime = { loadProfile: async () => ({}), createWalletContext: async () => ({ close: async () => {} }) };
  await assert.rejects(runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder }), e => String(e) === 'Error: Wallet sync measurement failed');
  assert.equal(active, 0);
});

// Revision regressions: preserve the original fourteen tests above unchanged.
for (const enabled of [false, true]) {
  for (const cancelDuringClose of [false, true]) {
    test(`close settlement ${enabled ? 'metrics' : 'default-off'} ${cancelDuringClose ? 'cancelled' : 'normal'}`, async () => {
      const h = enabled ? harness() : undefined;
      const originalStart = h?.components.shielded.start;
      const facade = h ? await h.initialize() : undefined;
      const controller = new AbortController();
      let enteredClose, releaseClose, closed = 0;
      const entered = new Promise(resolve => { enteredClose = resolve; });
      const runtime = { loadProfile: async () => ({}), async createWalletContext(options) {
        assert.equal(Object.hasOwn(options, 'dependencies'), enabled);
        await facade?.start();
        return { async close() {
          enteredClose(); await new Promise(resolve => { releaseClose = resolve; });
          await facade?.stop(); closed++;
        } };
      } };
      const run = runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder: h?.recorder, signal: controller.signal });
      const outcome = run.then(() => 'RESOLVED', () => 'REJECTED');
      await entered;
      if (cancelDuringClose) controller.abort();
      releaseClose();
      assert.equal(await outcome, cancelDuringClose ? 'REJECTED' : 'RESOLVED');
      assert.equal(closed, 1);
      if (h) {
        assert.equal(h.records.filter(r => r.type === 'terminal').length, cancelDuringClose ? 0 : 1);
        assert.deepEqual(h.records.filter(r => r.phase === 'context.afterStart').map(r => r.ok), [1]);
        assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
        assert.equal(h.components.shielded.start, originalStart);
      }
    });
  }
}

for (const outcome of ['normal', 'close-rejected', 'context-rejected']) {
  test(`context phase settles once independently of cleanup: ${outcome}`, async () => {
    const h = harness(), facade = await h.initialize();
    let closes = 0;
    const runtime = { loadProfile: async () => ({}), async createWalletContext() {
      await facade.start(); h.time(100);
      if (outcome === 'context-rejected') throw new Error(SECRET);
      return { async close() {
        closes++; h.time(500); await facade.stop();
        if (outcome === 'close-rejected') throw new Error(SECRET);
      } };
    } };
    const run = runMeasurement({ runtime, profilePath: '/mock', durationSeconds: 1, recorder: h.recorder });
    if (outcome === 'normal') await run; else await assert.rejects(run, /measurement failed/);
    const phases = h.records.filter(r => r.phase === 'context.afterStart');
    assert.deepEqual(phases.map(r => r.ok), [outcome === 'context-rejected' ? 0 : 1]);
    assert.equal(phases[0].durationMs, 100);
    assert.deepEqual(h.records.filter(r => r.phase === 'context.close').map(r => r.ok), outcome === 'context-rejected' ? [] : [outcome === 'normal' ? 1 : 0]);
    assert.equal(h.records.filter(r => r.type === 'terminal').length, outcome === 'normal' ? 1 : 0);
    assert.equal(closes > 0, outcome !== 'context-rejected');
    assert.equal(h.active(), 0); assert.deepEqual(Object.keys(h.observers), []);
    assert.ok(!JSON.stringify(h.records).includes(SECRET));
  });
}

for (const enabled of [false, true]) {
  for (const sendSignal of [false, true]) {
    test(`CLI controlled close ${enabled ? 'metrics' : 'default-off'} ${sendSignal ? 'SIGTERM' : 'normal'}`, async t => {
      const { spawn } = await import('node:child_process');
      const { existsSync } = await import('node:fs');
      const dir = realpathSync(mkdtempSync(join(tmpdir(), 'wallet-close-regression-')));
      let child, killTimer, closed;
      try {
        const base = join(dir, 'share/cabol/midnight'); mkdirSync(base, { recursive: true });
        const cleaned = join(dir, 'cleaned'), metrics = join(dir, 'metrics.jsonl');
        writeFileSync(join(base, 'config.mjs'), 'export async function loadProfile() { return {}; }');
        writeFileSync(join(base, 'loader.mjs'), 'export function installRuntimeResolver() {}');
        writeFileSync(join(base, 'wallet.mjs'), `import { writeFileSync } from 'node:fs';
          export async function createWalletContext(options) {
            if (('dependencies' in options) !== ${enabled}) throw Error('instrumentation mismatch');
            return { async close() {
              process.once('SIGTERM', () => process.send('signal-observed'));
              process.send('close-entered');
              await new Promise(resolve => { process.once('message', resolve); });
              writeFileSync(${JSON.stringify(cleaned)}, 'mock-cleaned');
            } };
          }`);
        const entry = new URL('../../../scripts/test/midnight_wallet_sync_metrics.mjs', import.meta.url).pathname;
        child = spawn(process.execPath, [entry, dir, '/mock-profile', '1', ...(enabled ? ['--metrics', metrics] : [])], { stdio: ['ignore', 'pipe', 'pipe', 'ipc'] });
        killTimer = setTimeout(() => child.kill('SIGKILL'), 5000);
        let stdout = '', stderr = '';
        child.stdout.on('data', chunk => { stdout += chunk; }); child.stderr.on('data', chunk => { stderr += chunk; });
        closed = new Promise(resolve => child.once('close', (code, signal) => resolve({ code, signal })));
        const entered = new Promise((resolve, reject) => {
          child.once('message', message => message === 'close-entered' ? resolve() : reject(Error('unexpected mock rendezvous')));
          child.once('error', reject); child.once('exit', () => reject(Error('mock exited before rendezvous')));
        });
        await entered;
        if (sendSignal) {
          const observed = new Promise((resolve, reject) => {
            child.once('message', message => message === 'signal-observed' ? resolve() : reject(Error('unexpected signal rendezvous')));
            child.once('exit', () => reject(Error('mock exited before signal observation')));
          });
          assert.equal(child.kill('SIGTERM'), true); await observed;
        }
        child.send('release-close');
        const result = await closed, diagnostic = JSON.parse(stdout);
        const terminals = enabled ? readFileSync(metrics, 'utf8').trim().split('\n').map(JSON.parse).filter(r => r.type === 'terminal').length : 0;
        t.diagnostic(JSON.stringify({ enabled, sendSignal, code: result.code, complete: diagnostic.complete, terminals, cleaned: existsSync(cleaned) }));
        assert.equal(result.signal, null); assert.equal(result.code, sendSignal ? 1 : 0);
        assert.deepEqual(diagnostic, { format: 'cabol-wallet-sync-observation', version: 1, complete: !sendSignal, code: sendSignal ? 'MEASUREMENT_FAILED' : 'COMPLETE' });
        assert.equal(terminals, enabled && !sendSignal ? 1 : 0);
        assert.equal(existsSync(cleaned), true); assert.equal(stderr, '');
      } finally {
        clearTimeout(killTimer);
        if (child && child.exitCode === null && child.signalCode === null) child.kill('SIGKILL');
        await closed; rmSync(dir, { recursive: true, force: true });
      }
    });
  }
}
