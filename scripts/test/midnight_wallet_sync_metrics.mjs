// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Developer-only, read-only fresh-wallet observation. The controller must apply
// a 210 s outer wall-clock limit. No heap setting is changed here. Startup spans
// overlap and are NOT catch-up completion, apply time, queue depth or ownership.
import { constants, openSync, closeSync, writeSync, lstatSync, realpathSync, fstatSync, ftruncateSync } from 'node:fs';
import { dirname, isAbsolute, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { registerHooks } from 'node:module';
import { getHeapStatistics } from 'node:v8';

const LANES = Object.freeze(['shielded', 'unshielded', 'dust']);
const IMPORTS = Object.freeze({
  '@midnight-ntwrk/ledger-v8': 'ledger', '@midnight-ntwrk/wallet-sdk-facade': 'facade',
  '@midnight-ntwrk/wallet-sdk-shielded': 'shielded', '@midnight-ntwrk/wallet-sdk-unshielded-wallet': 'unshielded',
  '@midnight-ntwrk/wallet-sdk-dust-wallet': 'dust', '@midnight-ntwrk/wallet-sdk-hd': 'hd', rxjs: 'rxjs', ws: 'ws',
});
const PHASES = new Set(['profile.load', 'seed.read', 'imports', 'facade.init', 'facade.start', 'facade.stop', 'context', 'context.afterStart', 'context.close',
  ...Object.values(IMPORTS).map(x => `import.${x}`), ...LANES.flatMap(x => ['factory', 'start', 'stop', 'firstState', 'firstStrict'].map(y => `${x}.${y}`))]);
const failure = () => new Error('Wallet sync measurement failed');
const scalar = value => {
  if (typeof value === 'bigint') return value >= 0n && value <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(value) : null;
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0 ? value : null;
};

/** Exclusive append-only bounded synchronous sink: no queue or sample history.
 * Directory must already be private, owned by this uid and canonical (no links).
 * A partial record on an I/O failure is truncated to the last complete line. */
export function openMetricsSink(file, { maxRecords = 1024, maxBytes = 2 * 1024 * 1024 } = {}) {
  if (!isAbsolute(file ?? '')) throw failure();
  const parent = dirname(file), stat = lstatSync(parent);
  if (!stat.isDirectory() || (stat.mode & 0o077) || stat.uid !== process.getuid() || realpathSync(parent) !== parent) throw failure();
  const fd = openSync(file, constants.O_WRONLY | constants.O_CREAT | constants.O_EXCL | constants.O_NOFOLLOW | constants.O_APPEND, 0o600);
  let count = 0, bytes = 0, closed = false;
  if (!fstatSync(fd).isFile()) { closeSync(fd); throw failure(); }
  return {
    write(record) {
      if (closed) throw failure();
      const line = Buffer.from(JSON.stringify(record) + '\n');
      if (line.length > 8192 || ++count > maxRecords || bytes + line.length > maxBytes) throw failure();
      // The file is private and only this process writes it. Fixed short records
      // are written immediately; no raw argument, state or diagnostic reaches it.
      let offset = 0;
      try {
        while (offset < line.length) { const n = writeSync(fd, line, offset, line.length - offset); if (!n) throw failure(); offset += n; }
      } catch { ftruncateSync(fd, bytes); throw failure(); }
      bytes += line.length;
    },
    close() { if (!closed) { closed = true; closeSync(fd); } },
  };
}

/** Resolve with ESM import conditions from the installed adapter, including
 * import-only exports. Hook scope is only imports originating in this helper. */
export function installedImporter(walletURL) {
  const hook = registerHooks({ resolve(specifier, context, next) {
    if (context.parentURL === import.meta.url && !specifier.startsWith('.') && !specifier.startsWith('/') && !specifier.includes(':'))
      return next(specifier, { ...context, parentURL: walletURL });
    return next(specifier, context);
  } });
  const importer = specifier => import(specifier);
  importer.close = () => hook.deregister();
  return importer;
}

export function createRecorder({ sink, now = () => performance.now(), memory = () => process.memoryUsage(),
  cpu = () => process.cpuUsage(), heapLimit = () => getHeapStatistics().heap_size_limit,
  setInterval: interval = globalThis.setInterval, clearInterval: clear = globalThis.clearInterval, onSample } = {}) {
  const origin = now(), subscriptions = [], components = new Map(), restorations = [];
  let timer, disposed = false, closing = false, failed = false, facade, startedAt, importStart, importCount = 0, importFailed = false, lastSample = origin, lastCpu = cpu();
  let rejectFailure;
  const rejected = new Promise((_, reject) => { rejectFailure = reject; });
  // Failure can occur synchronously during subscription before the runner races it.
  rejected.catch(() => {});
  const laneState = Object.fromEntries(LANES.map(lane => [lane, { emissions: 0, firstStateMs: null, firstStrictMs: null, lastChangeMs: 0, progress: null, previousIndex: null, resetSinceSample: false }]));
  const elapsed = () => now() - origin;
  function fail() { if (!failed) { failed = true; rejectFailure(failure()); } }
  function emit(record) { if (!disposed && !failed) { try { sink.write(record); } catch { fail(); } } }
  function phase(name, start, ok) {
    if (!PHASES.has(name)) { fail(); return; }
    emit({ type: 'phase', phase: name, startMs: start - origin, durationMs: now() - start, ok: ok ? 1 : 0 });
  }
  // Preserve the exact returned promise/value and rejection; only attach a
  // bounded completion observer. No argument/result/error is saved in metrics.
  function wrap(name, fn, completed) {
    if (!PHASES.has(name)) throw failure();
    return function(...args) {
      const start = now(); let value;
      try { value = Reflect.apply(fn, this, args); } catch (error) { phase(name, start, false); throw error; }
      const done = result => { phase(name, start, true); try { completed?.(result); } catch { fail(); } };
      if (value && typeof value.then === 'function') Promise.resolve(value).then(done, () => phase(name, start, false)).catch(fail);
      else done(value);
      return value;
    };
  }
  function decorate(object, name, method, completed) {
    const own = Object.getOwnPropertyDescriptor(object, method);
    const fn = object[method]; if (typeof fn !== 'function') throw failure();
    Object.defineProperty(object, method, { configurable: true, writable: true, value: wrap(`${name}.${method}`, fn, completed) });
    restorations.push(() => { if (own) Object.defineProperty(object, method, own); else delete object[method]; });
  }
  function project(lane, state) {
    // Project immediately. Neither this record nor any closure retains state.
    // Emission counts are not network-event or apply-operation counts.
    const progress = lane === 'unshielded' ? state.progress : state.state.progress;
    const keys = lane === 'unshielded' ? ['appliedId', 'highestTransactionId'] : ['appliedIndex', 'highestRelevantWalletIndex', 'highestIndex', 'highestRelevantIndex'];
    const values = Object.fromEntries(keys.map(key => [key, scalar(progress[key])]));
    values.connected = progress.isConnected === true ? 1 : 0;
    values.strict = progress.isStrictlyComplete() === true ? 1 : 0;
    const s = laneState[lane], time = elapsed(), index = values[keys[0]];
    s.emissions++;
    if (s.firstStateMs === null) { s.firstStateMs = time; phase(`${lane}.firstState`, origin, true); }
    if (values.strict && s.firstStrictMs === null) { s.firstStrictMs = time; phase(`${lane}.firstStrict`, origin, true); }
    if (s.progress && index !== null && s.progress[keys[0]] !== null && index < s.progress[keys[0]]) s.resetSinceSample = true;
    if (!s.progress || Object.keys(values).some(key => values[key] !== s.progress[key])) s.lastChangeMs = time;
    s.progress = values;
  }
  function capture(lane, component) {
    if (closing || disposed) { Promise.resolve(component.stop()).catch(() => {}); return; }
    if (components.has(lane)) throw failure();
    components.set(lane, component);
    decorate(component, lane, 'start'); decorate(component, lane, 'stop');
    const sub = component.state.subscribe({ next(state) { try { project(lane, state); } catch { fail(); } }, error: fail });
    subscriptions.push(sub);
  }
  function sample() {
    try {
      const time = now(), span = time - lastSample, mem = memory(), usage = cpu();
      const laneSamples = LANES.map(lane => {
        const s = laneState[lane], index = s.progress?.[lane === 'unshielded' ? 'appliedId' : 'appliedIndex'] ?? null;
        const reset = s.resetSinceSample || (index !== null && s.previousIndex !== null && index < s.previousIndex);
        const rate = span > 0 && !reset && index !== null && s.previousIndex !== null ? (index - s.previousIndex) * 1000 / span : null;
        s.previousIndex = index; s.resetSinceSample = false;
        const progress = s.progress ?? (lane === 'unshielded'
          ? { appliedId: null, highestTransactionId: null, connected: 0, strict: 0 }
          : { appliedIndex: null, highestRelevantWalletIndex: null, highestIndex: null, highestRelevantIndex: null, connected: 0, strict: 0 });
        return { lane, emissions: s.emissions, firstStateMs: s.firstStateMs, firstStrictMs: s.firstStrictMs,
          sinceProgressMs: time - origin - s.lastChangeMs, ...progress, ratePerSecond: rate, reset: reset ? 1 : 0 };
      });
      emit({ type: 'sample', elapsedMs: time - origin, intervalMs: span, delayMs: Math.max(0, span - 2000),
        rssBytes: scalar(mem.rss), heapUsedBytes: scalar(mem.heapUsed), heapTotalBytes: scalar(mem.heapTotal), externalBytes: scalar(mem.external), arrayBuffersBytes: scalar(mem.arrayBuffers), heapSizeLimitBytes: scalar(heapLimit()),
        cpuUserMicros: scalar(usage.user - lastCpu.user), cpuSystemMicros: scalar(usage.system - lastCpu.system), lanes: laneSamples });
      lastSample = time; lastCpu = usage;
      onSample?.(time - origin);
    } catch { fail(); }
  }
  async function importModule(specifier, importer) {
    if (!Object.hasOwn(IMPORTS, specifier)) throw failure();
    importStart ??= now();
    let mod;
    try { mod = await wrap(`import.${IMPORTS[specifier]}`, importer)(specifier); }
    catch (error) { importFailed = true; throw error; }
    finally { if (++importCount === Object.keys(IMPORTS).length) phase('imports', importStart, !importFailed); }
    if (specifier !== '@midnight-ntwrk/wallet-sdk-facade') return mod;
    // Namespace is never mutated; all other exports retain their descriptors.
    const init = wrap('facade.init', function(params) {
      const copied = { ...params };
      for (const lane of LANES) copied[lane] = wrap(`${lane}.factory`, function(...args) {
        // Preserve the receiver the original init callback would see.
        return Reflect.apply(params[lane], this === copied ? params : this, args);
      }, value => capture(lane, value));
      return Reflect.apply(mod.WalletFacade.init, mod.WalletFacade, [copied]);
    }, value => {
      if (closing || disposed) { Promise.resolve(value.stop()).catch(() => {}); return; }
      facade = value; decorate(value, 'facade', 'start', () => { startedAt = now(); }); decorate(value, 'facade', 'stop');
    });
    const replacement = new Proxy(mod.WalletFacade, { get(target, key, receiver) { return key === 'init' ? init : Reflect.get(target, key, receiver); } });
    const descriptors = Object.getOwnPropertyDescriptors(mod);
    descriptors.WalletFacade = { value: replacement, enumerable: true };
    return Object.create(Object.getPrototypeOf(mod), descriptors);
  }
  let disposal;
  async function dispose({ stop = true, complete = false } = {}) {
    if (disposal) return disposal;
    disposal = (async () => {
      // Stop observations immediately, even if SDK stop subsequently stalls.
      closing = true;
      let error = false;
      try { clear(timer); } catch { error = true; }
      for (const sub of subscriptions.splice(0)) try { sub.unsubscribe(); } catch { error = true; }
      if (stop) {
        const targets = facade ? [facade] : [...components.values()];
        let deadline;
        try { await Promise.race([Promise.all(targets.map(x => Promise.resolve().then(() => x.stop()))), new Promise((_, reject) => { deadline = setTimeout(() => reject(failure()), 2000); })]); }
        catch { error = true; } finally { clearTimeout(deadline); }
      }
      for (const restore of restorations.splice(0).reverse()) try { restore(); } catch { error = true; }
      components.clear(); facade = undefined;
      if (complete && !error) {
        if (failed) error = true;
        else {
          // A stream cannot certify its own close or the other stream's close.
          // Keep partial numeric rows on failure/OOM; only the final CLI
          // diagnostic commits the whole observation after all cleanup.
          sample();
          try { emit({ type: 'terminal', elapsedMs: elapsed(), complete: 0, provisional: 1, completionAuthority: 'cli' }); }
          catch { fail(); }
          if (failed) error = true;
        }
      }
      disposed = true;
      try { sink.close(); } catch { error = true; }
      if (error) throw failure();
    })();
    return disposal;
  }
  emit({ type: 'header', version: 2, completionAuthority: 'cli', samplePeriodMs: 2000, operationCapSeconds: 180 });
  try { timer = interval(sample, 2000); } catch { disposed = true; sink.close(); throw failure(); }
  return { failure: rejected, wrap, importModule, dispose,
    contextFinished(ok) { if (startedAt !== undefined) phase('context.afterStart', startedAt, ok); },
  };
}

/** Runtime dependencies are omitted entirely when metrics are disabled. */
export async function runMeasurement({ runtime, profilePath, durationSeconds, recorder, importModule, signal, pipeline, epoch = Date.now }) {
  let context, cancelled = false, rejectCancel;
  const cancel = new Promise((_, reject) => { rejectCancel = reject; }); cancel.catch(() => {});
  const abort = () => { cancelled = true; rejectCancel(failure()); };
  signal?.addEventListener('abort', abort, { once: true });
  if (signal?.aborted) abort();
  const invoke = (phase, fn) => recorder ? recorder.wrap(phase, fn)() : fn();
  let succeeded = false;
  try {
    if (cancelled) throw failure();
    const deadlineEpochMs = epoch() + Math.min(180, durationSeconds) * 1000;
    const profile = await Promise.race([invoke('profile.load', () => runtime.loadProfile({ profilePath, requireWallet: true })), cancel, ...(recorder ? [recorder.failure] : []), ...(pipeline ? [pipeline.failure] : [])]);
    if (cancelled) throw failure();
    let pending;
    try {
      pending = invoke('context', () => runtime.createWalletContext({ profile, deadlineEpochMs, requiredTokenKinds: [...LANES],
        ...(recorder ? { dependencies: { readSecret: recorder.wrap('seed.read', runtime.readSecret), importModule: s => recorder.importModule(s, importModule) } } : {}) }));
    } catch (error) { recorder?.contextFinished(false); throw error; }
    // Adapter deadlines own SDK cancellation. A late context is still closed.
    // This phase ends at context settlement, independently of later close.
    const owned = Promise.resolve(pending).then(async value => {
      recorder?.contextFinished(true);
      if (cancelled) { await value.close(); throw failure(); }
      context = value; return value;
    }, error => { recorder?.contextFinished(false); throw error; });
    await Promise.race([owned, cancel, ...(recorder ? [recorder.failure] : []), ...(pipeline ? [pipeline.failure] : [])]);
    const closingContext = context; context = undefined;
    await invoke('context.close', () => closingContext.close());
    // Finish the adapter's bounded close even after abort, but never publish
    // an interrupted observation as successful.
    if (cancelled) throw failure();
    pipeline?.assertHealthy();
    succeeded = true;
  } catch { cancelled = true; throw failure(); }
  finally {
    let clean = true;
    if (context) { try { await context.close(); } catch { clean = false; } }
    try { pipeline?.assertHealthy(); } catch { clean = false; }
    try { await recorder?.dispose({ stop: !succeeded, complete: succeeded && clean && !cancelled }); } catch { clean = false; }
    try { pipeline?.dispose({ complete: succeeded && clean && !cancelled }); } catch { clean = false; }
    signal?.removeEventListener('abort', abort);
    if (!clean || cancelled) throw failure();
  }
}

export function parseArguments(args) {
  const [runtimeRoot, profilePath, seconds, flag, metricsPath, pipelineFlag, pipelineMetricsPath, applyFlag, applyMetricsPath, replayFlag, replayMetricsPath, ...rest] = args;
  const duration = Number(seconds);
  if (!isAbsolute(runtimeRoot ?? '') || !isAbsolute(profilePath ?? '') || !Number.isSafeInteger(duration) || duration < 1 || rest.length ||
      (flag !== undefined && (flag !== '--metrics' || !isAbsolute(metricsPath ?? ''))) ||
      (pipelineFlag !== undefined && (pipelineFlag !== '--pipeline-metrics' || !metricsPath || !isAbsolute(pipelineMetricsPath ?? '') || pipelineMetricsPath === metricsPath)) ||
      (applyFlag !== undefined && (applyFlag !== '--apply-metrics' || !metricsPath || !pipelineMetricsPath || !isAbsolute(applyMetricsPath ?? '') ||
        new Set([metricsPath, pipelineMetricsPath, applyMetricsPath].map(p => resolve(p))).size !== 3)) ||
      (replayFlag !== undefined && (replayFlag !== '--replay-metrics' || !metricsPath || !pipelineMetricsPath || !applyMetricsPath || !isAbsolute(replayMetricsPath ?? '') ||
        new Set([metricsPath, pipelineMetricsPath, applyMetricsPath, replayMetricsPath].map(p => resolve(p))).size !== 4))) throw failure();
  return { runtimeRoot, profilePath, durationSeconds: Math.min(duration, 180), metricsPath,
    ...(pipelineMetricsPath ? { pipelineMetricsPath } : {}), ...(applyMetricsPath ? { applyMetricsPath } : {}), ...(replayMetricsPath ? { replayMetricsPath } : {}) };
}

async function main(args) {
  // Isolate raw SDK logging from the fixed public diagnostic. Save only the
  // original writer; no diagnostic strings or wallet state are intercepted.
  const output = process.stdout.write.bind(process.stdout);
  for (const stream of [process.stdout, process.stderr]) stream.write = (_chunk, encoding, callback) => { (typeof encoding === 'function' ? encoding : callback)?.(); return true; };
  for (const key of ['log', 'info', 'warn', 'error', 'debug', 'dir', 'trace']) console[key] = () => {};
  let importer, recorder, pipeline, operationEpoch, pipelineSink, applySink, replaySink; const controller = new AbortController();
  const abort = () => controller.abort(); process.once('SIGTERM', abort); process.once('SIGINT', abort);
  let ok = false;
  try {
    const options = parseArguments(args), base = pathToFileURL(join(options.runtimeRoot, 'share/cabol/midnight/')).href;
    const config = await import(base + 'config.mjs'), loader = await import(base + 'loader.mjs');
    loader.installRuntimeResolver();
    if (options.pipelineMetricsPath) {
      // Preparation import time belongs inside the same 180-second operation.
      operationEpoch = Date.now();
      const { preparePipeline } = await import('./midnight_wallet_pipeline_metrics.mjs');
      if (options.applyMetricsPath) {
        pipelineSink = openMetricsSink(options.pipelineMetricsPath);
        applySink = openMetricsSink(options.applyMetricsPath);
        if (options.replayMetricsPath) replaySink = openMetricsSink(options.replayMetricsPath);
        const owned = { sink: pipelineSink, applySink, ...(replaySink ? { replaySink } : {}) };
        pipelineSink = undefined; applySink = undefined; replaySink = undefined;
        pipeline = await preparePipeline({ runtimeRoot: options.runtimeRoot, ...owned });
      } else pipeline = await preparePipeline({ runtimeRoot: options.runtimeRoot, sink: openMetricsSink(options.pipelineMetricsPath) });
    }
    const adapter = await import(base + 'wallet.mjs');
    if (options.metricsPath) { importer = installedImporter(base + 'wallet.mjs'); recorder = createRecorder({ sink: openMetricsSink(options.metricsPath), ...(pipeline ? { onSample: pipeline.sample } : {}) }); }
    await runMeasurement({ ...options, runtime: { ...config, ...adapter }, recorder, pipeline, importModule: importer, signal: controller.signal, ...(pipeline ? { epoch: () => operationEpoch } : {}) });
    ok = true;
  } catch { /* Fixed diagnostic below; never forward error messages or causes. */ }
  finally {
    try { await recorder?.dispose({ stop: !ok }); } catch { ok = false; }
    try { pipeline?.dispose(); } catch { ok = false; }
    try { replaySink?.close(); } catch { ok = false; }
    try { applySink?.close(); } catch { ok = false; }
    try { pipelineSink?.close(); } catch { ok = false; }
    try { importer?.close(); } catch { ok = false; }
    // Signals during final sink/hook cleanup still invalidate the observation.
    if (controller.signal.aborted) ok = false;
    process.removeListener('SIGTERM', abort); process.removeListener('SIGINT', abort);
  }
  output(JSON.stringify({ format: 'cabol-wallet-sync-observation', version: 1, complete: ok, code: ok ? 'COMPLETE' : 'MEASUREMENT_FAILED' }) + '\n', () => process.exit(ok ? 0 : 1));
}
if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) await main(process.argv.slice(2));
