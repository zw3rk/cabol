// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Opt-in developer instrumentation, never imported on the ordinary path.
import { createHash } from 'node:crypto';
import { readFileSync, realpathSync } from 'node:fs';
import { registerHooks } from 'node:module';
import { pathToFileURL } from 'node:url';
import { join } from 'node:path';

export const PINNED_RUNTIME = '/nix/store/vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0';
export const SOURCE_PINS = Object.freeze([
  { path: '@midnight-ntwrk/wallet-sdk-indexer-client/dist/effect/WsSubscriptionClient.js', sha256: '49a9ef852f1714669d18134bcae885526948acf483a8a42268664e5181a94a2c', anchors: ['subscribe(document, variables) {', 'return Stream.async((emit) => {', 'void emit.single(data.data);', 'return Effect.sync(dispose);'] },
  { path: '@midnight-ntwrk/wallet-sdk-shielded/dist/v1/Sync.js', sha256: 'aed823dedc6bc885badfc7c86ae69f87ff5845231d81f868399078097e0fb0ca', anchors: ['return pipe(ZswapEvents.run({ id: Number(appliedIndex) })', 'Schema.decodeUnknownEither(EventsSyncUpdateFromPayload)', 'applyUpdate: (state, wrappedUpdate) => {'] },
  { path: '@midnight-ntwrk/wallet-sdk-dust-wallet/dist/v1/Sync.js', sha256: 'deffa9157d9eb70fc5dd5e86157146f885b5758b604726fe622cb8429dad6ed9', anchors: ['subscribeWallet(state) {', 'Schema.decodeUnknownEither(SyncEventsUpdateSchema)(subscription.dustLedgerEvents)', 'applyUpdate(state, wrappedUpdate) {'] },
].map(pin => Object.freeze({ ...pin, anchors: Object.freeze(pin.anchors) })));
const failure = () => new Error('Wallet pipeline measurement failed');
const hash = text => createHash('sha256').update(text).digest('hex');
const natural = n => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const duration = n => typeof n === 'number' && Number.isFinite(n) && n >= 0;
const once = (source, anchor, replacement) => {
  if (source.split(anchor).length !== 2) throw failure();
  return source.replace(anchor, () => replacement);
};

/** Exact source-only rewrite. No original arguments/results cross the observer
 * boundary. The IIFEs are synchronous lexical scopes: original calls, receiver,
 * promise handling, errors, Effect operators and queue bound are unchanged. */
export function transformSource(id, source, { transformApply } = {}) {
  const pin = SOURCE_PINS[id];
  if (!pin || typeof source !== 'string' || hash(source) !== pin.sha256) throw failure();
  for (const anchor of pin.anchors) if (source.split(anchor).length !== 2) throw failure();
  if (id === 0) {
    source = once(source, 'return Stream.async((emit) => {', `return Stream.async((emit) => {
            // Only the static GraphQL operation name is inspected locally.
            const __cabolName = document.definitions?.[0]?.name?.value;
            const __cabolLane = __cabolName === 'ZswapEvents' ? 0 : __cabolName === 'DustLedgerEvents' ? 1 : -1;
            const __cabolEpoch = __cabolLane < 0 ? 0 : pipelineObserve(0, __cabolLane);
            let __cabolClosed = false;`);
    source = once(source, 'void emit.single(data.data);', `if (__cabolLane >= 0) pipelineObserve(1, __cabolLane, __cabolEpoch);
                    if (__cabolLane >= 0) pipelineObserve(2, __cabolLane, __cabolEpoch);
                    // Do NOT attach a reaction to this originally unhandled promise.
                    try { void emit.single(data.data); }
                    catch (__cabolError) { if (__cabolLane >= 0) pipelineObserve(8, __cabolLane, __cabolEpoch); throw __cabolError; }`);
    source = once(source, 'return Effect.sync(dispose);', `return Effect.sync(function () {
                try { return Reflect.apply(dispose, this, arguments); }
                finally { if (__cabolLane >= 0 && !__cabolClosed) { __cabolClosed = true; pipelineObserve(7, __cabolLane, __cabolEpoch); } }
            });`);
  } else {
    const lane = id - 1;
    const schema = id === 1 ? 'EventsSyncUpdateFromPayload' : 'SyncEventsUpdateSchema';
    const decoder = `(__cabolInput) => {
      const __cabolStart = performance.now(); let __cabolOk = 0;
      pipelineObserve(3, ${lane});
      try { const __cabolResult = Schema.decodeUnknownEither(${schema})(__cabolInput);
        __cabolOk = Either.isRight(__cabolResult) ? 1 : 0; return __cabolResult;
      } finally { pipelineObserve(4, ${lane}, __cabolOk, performance.now() - __cabolStart); }
    }`;
    // Evaluate the original factory at exactly its original expression point.
    // The local Schema adapter only returns that decoder; it never changes the
    // SDK object. It also keeps the inner probe independently executable.
    // Timing covers decode + probes/adapter lookup, NOT factory/wrapper setup.
    const wrappedDecoder = `((__cabolDecoder) => ((Schema) => (${decoder}))({
      decodeUnknownEither: () => __cabolDecoder
    }))(Schema.decodeUnknownEither(${schema}))`;
    source = once(source, `Schema.decodeUnknownEither(${schema})`, wrappedDecoder);
    const start = pin.anchors.at(-1), end = '\n        },\n    };\n};\nexport const makeSimulatorSyncService';
    const startAt = source.indexOf(start) + start.length, endAt = source.indexOf(end, startAt);
    if (endAt < startAt) throw failure();
    let body = source.slice(startAt, endAt);
    const length = id === 1 ? 'wrappedUpdate.updates.length' : 'updates.length';
    body = once(body, `if (${length} === 0) {`, `__cabolCount = ${length};
            pipelineObserve(5, ${lane}, __cabolCount);
            if (__cabolCount === 0) {`);
    body = once(body, 'if (nextIndex <= state.progress.appliedIndex) {', 'if (nextIndex <= state.progress.appliedIndex) {\n                __cabolMode = 1;');
    const replay = id === 1 ? 'return CoreWallet.updateProgress(CoreWallet.replayEvents' : 'return CoreWallet.updateProgress(CoreWallet.applyEvents';
    body = once(body, replay, `__cabolMode = 2; __cabolEvents = ${id === 1 ? '__cabolCount' : 'events.length'};\n            ${replay}`);
    source = source.slice(0, startAt) + `
            const __cabolStart = performance.now();
            let __cabolCount = 0, __cabolOk = 0, __cabolMode = 0, __cabolEvents = 0;
            try { const __cabolResult = (() => {${body}
            })(); __cabolOk = 1; return __cabolResult; }
            finally { pipelineObserve(6, ${lane}, __cabolOk, performance.now() - __cabolStart, __cabolCount, __cabolMode, __cabolEvents); }` + source.slice(endAt);
  }
  if (transformApply) source = transformApply(id, source);
  return `import { pipelineObserve, pipelineLoaded } from ${JSON.stringify(import.meta.url)};\npipelineLoaded(${id});\n` + source;
}

const emptyLane = lane => ({ lane, epochs: 0, activeEpochs: 0, latestEpoch: 0, closedEpochs: 0, lateCallbacks: 0,
  associationValid: 1, receivedPayloads: 0, offeredCalls: 0, offerSynchronousThrows: 0,
  decodeStarted: 0, decodeSucceeded: 0, decodeFailed: 0, decodeTotalMs: 0, decodeMaxMs: 0,
  applyCalls: 0, applyInputStarted: 0, applySucceeded: 0, applyFailed: 0, applyInputCompleted: 0,
  emptyBatches: 0, progressOnlyBatches: 0, replayBatches: 0, replayEventInputs: 0, applyTotalMs: 0, applyMaxMs: 0 });

/** Fixed two-lane scalar storage; no payloads, promises, per-event rows or epoch
 * history. Consumer association is useful ONLY in the first unique active epoch.
 * On close, retry, overlap, failure or orphan input it is permanently unknown. */
export function createPipelineRecorder({ sink, now = () => performance.now() }) {
  const lanes = [emptyLane('shielded'), emptyLane('dust')], origin = now();
  let lastSample = origin, observerTotalMs = 0, observerCalls = 0, nextEpoch = 0, disposed = false, failed = false, loaded = 0;
  let rejectFailure;
  const rejected = new Promise((_, reject) => { rejectFailure = reject; }); rejected.catch(() => {});
  const fail = () => { if (!failed) { failed = true; rejectFailure(failure()); } };
  function write(row) { if (!disposed && !failed) try { sink.write(row); } catch { fail(); } }
  function observe(op, lane, a = 0, b = 0, c = 0, d = 0, e = 0) {
    if (disposed || failed) return 0;
    const start = now();
    try {
      if (observerCalls >= 1000000000 || !natural(op) || op > 8 || (lane !== 0 && lane !== 1) || !natural(a) || !duration(b) || !natural(c) || !natural(d) || !natural(e)) throw failure();
      const s = lanes[lane];
      if (op === 0) {
        if (++nextEpoch > 1000000) throw failure();
        s.epochs++; s.activeEpochs++;
        if (s.epochs !== 1 || s.activeEpochs !== 1) s.associationValid = 0;
        s.latestEpoch = nextEpoch; return nextEpoch;
      }
      if ((op === 1 || op === 2 || op === 7 || op === 8) && (a !== s.latestEpoch || s.activeEpochs !== 1)) { s.associationValid = 0; s.lateCallbacks++; }
      if (op >= 3 && op <= 6 && (s.epochs !== 1 || s.activeEpochs !== 1)) s.associationValid = 0;
      if (op === 1) s.receivedPayloads++;
      if (op === 2) s.offeredCalls++;
      if (op === 8) { s.offerSynchronousThrows++; s.associationValid = 0; }
      if (op === 3) { s.decodeStarted++; if (s.decodeStarted > s.receivedPayloads) s.associationValid = 0; }
      if (op === 4) {
        if (a > 1) throw failure();
        if (a) s.decodeSucceeded++; else { s.decodeFailed++; s.associationValid = 0; }
        s.decodeTotalMs += b; s.decodeMaxMs = Math.max(s.decodeMaxMs, b);
      }
      if (op === 5) { s.applyCalls++; s.applyInputStarted += a; if (s.applyInputStarted > s.decodeSucceeded) s.associationValid = 0; }
      if (op === 6) {
        if (a > 1 || d > 2 || e > c) throw failure();
        if (a) {
          s.applySucceeded++; s.applyInputCompleted += c;
          if (d === 0) s.emptyBatches++; else if (d === 1) s.progressOnlyBatches++; else { s.replayBatches++; s.replayEventInputs += e; }
        } else { s.applyFailed++; s.associationValid = 0; }
        s.applyTotalMs += b; s.applyMaxMs = Math.max(s.applyMaxMs, b);
      }
      if (op === 7) { s.closedEpochs++; s.activeEpochs = Math.max(0, s.activeEpochs - 1); s.associationValid = 0; }
    } catch { fail(); }
    finally { observerCalls++; observerTotalMs += now() - start; }
    return 0;
  }
  function sample(baseElapsedMs = null) {
    if (disposed || failed) return;
    if (baseElapsedMs !== null && !duration(baseElapsedMs)) { fail(); return; }
    const time = now();
    for (const s of lanes) for (const value of Object.values(s))
      if (typeof value === 'number' && (!Number.isFinite(value) || value < 0 || value > Number.MAX_SAFE_INTEGER)) fail();
    write({ type: 'pipeline-sample', elapsedMs: time - origin, baseElapsedMs, intervalMs: time - lastSample, observerCalls, observerTotalMs,
      lanes: lanes.map(s => ({ ...s, occupancyAvailable: s.associationValid && s.epochs === 1 && s.activeEpochs === 1 ? 1 : 0,
        pendingDecodeInputs: s.associationValid && s.epochs === 1 && s.activeEpochs === 1 ? s.receivedPayloads - s.decodeStarted : null,
        pendingApplyInputs: s.associationValid && s.epochs === 1 && s.activeEpochs === 1 ? s.decodeSucceeded - s.applyInputStarted : null,
        offerPending: null, offerSettled: null, offerRejected: null })) });
    lastSample = time;
  }
  try {
    sink.write({ type: 'pipeline-header', version: 2, completionAuthority: 'cli', samplePeriodMs: 2000, operationCapSeconds: 180,
      sourceHashes: SOURCE_PINS.map(p => p.sha256), offerSettlementAvailable: 0, queueOccupancyAvailable: 0,
      rawByteCountsAvailable: 0, allocationOwnershipAvailable: 0, unshieldedPipelineAvailable: 0 });
  } catch { sink.close(); throw failure(); }
  return { observe, sample, failure: rejected,
    assertHealthy() { if (failed) throw failure(); },
    loaded(id) { if (disposed || failed) return; if (!natural(id) || id > 2 || (loaded & (1 << id))) fail(); else loaded |= 1 << id; },
    assertLoaded() { if (failed || loaded !== 7) throw failure(); },
    prepared(durationMs) { if (disposed) return; if (!duration(durationMs)) fail(); else write({ type: 'pipeline-prepared', durationMs }); if (failed) throw failure(); },
    dispose({ complete = false } = {}) {
      if (disposed) return;
      // Streams are partial evidence, even when this local finalization ends.
      // Only the CLI diagnostic after BOTH sinks and hooks close may commit.
      try {
        if (complete && !failed) { sample(); write({ type: 'pipeline-terminal', elapsedMs: now() - origin,
          complete: 0, provisional: 1, completionAuthority: 'cli' }); }
      } catch { fail(); }
      disposed = true;
      try { sink.close(); } catch { fail(); }
      if (failed) throw failure();
    },
  };
}

// The exact three injected modules must share one observer. This single-use
// session slot contains only the numeric recorder, never SDK objects. No global
// prototype or SDK namespace is patched. Disposed probes become no-ops.
let active;
export const pipelineObserve = (op, lane, a, b, c, d, e) => active?.observe(op, lane, a, b, c, d, e) ?? 0;
export const pipelineLoaded = id => active?.loaded(id);

/** Validate ALL hashes/anchors before registering the hook or importing SDKs.
 * Preload only these public modules, without constructing a wallet or network.
 * Their load probes detect an already-cached uninstrumented module before the
 * caller may createWalletContext. This moves SDK import cost to preparation. */
export async function preparePipeline({ runtimeRoot, sink, applySink, replaySink, register = registerHooks, importModule = url => import(url), readSource = file => readFileSync(file, 'utf8') }) {
  let recorder, hook, applyRecorder, deactivateApply, applySinkOwned = false, sinkOwned = false;
  let replayRecorder, deactivateReplay, replaySinkOwned = false;
  const sources = new Map();
  try {
    if (runtimeRoot !== PINNED_RUNTIME || active || (replaySink && !applySink)) throw failure();
    const apply = applySink ? await import('./midnight_wallet_apply_metrics.mjs') : undefined;
    const replay = replaySink ? await import('./midnight_wallet_replay_metrics.mjs') : undefined;
    // Another preparation can claim ownership while the optional import awaits.
    if (active) throw failure();
    const root = join(runtimeRoot, 'share/cabol/midnight/node_modules');
    const entries = SOURCE_PINS.map((pin, id) => {
      const file = realpathSync(join(root, pin.path));
      return [pathToFileURL(file).href, transformSource(id, readSource(file), apply ? { transformApply: apply.transformApplySource } : {})];
    });
    if (replay) for (const [id, pin] of replay.REPLAY_SOURCE_PINS.entries()) {
      const file = realpathSync(join(root, pin.path));
      entries.push([pathToFileURL(file).href, replay.transformReplaySource(id, readSource(file))]);
    }
    sinkOwned = true;
    recorder = createPipelineRecorder({ sink }); active = recorder;
    if (apply) {
      // The constructor owns header-failure cleanup once entered.
      applySinkOwned = true;
      applyRecorder = apply.createApplyRecorder({ sink: applySink, sourceHashes: SOURCE_PINS.map(p => p.sha256) });
      deactivateApply = apply.activateApply(applyRecorder);
    }
    if (replay) {
      replaySinkOwned = true;
      replayRecorder = replay.createReplayRecorder({ sink: replaySink });
      deactivateReplay = replay.activateReplay(replayRecorder);
    }
    for (const [url, source] of entries) sources.set(url, source);
    hook = register({ load(url, context, next) {
      if (sources.has(url)) return { format: 'module', source: sources.get(url), shortCircuit: true };
      return next(url, context);
    } });
    const start = performance.now();
    for (const [url] of entries) await importModule(url);
    recorder.assertLoaded(); replayRecorder?.assertLoaded(); recorder.prepared(performance.now() - start);
    let disposed = false;
    const rejected = applyRecorder ? Promise.race([recorder.failure, applyRecorder.failure, ...(replayRecorder ? [replayRecorder.failure] : [])]) : recorder.failure;
    // Failure may occur during disposal before the caller attaches its race.
    rejected.catch(() => {});
    return { sample: applyRecorder ? elapsed => { recorder.sample(elapsed); applyRecorder.sample(elapsed); replayRecorder?.sample(elapsed); } : recorder.sample,
      failure: rejected,
      assertHealthy() { recorder.assertHealthy(); applyRecorder?.assertHealthy(); replayRecorder?.assertHealthy(); },
      dispose(options) {
        if (disposed) return;
        disposed = true;
        let failed = false;
        try { recorder.dispose(options); } catch { failed = true; }
        try { applyRecorder?.dispose(options); } catch { failed = true; }
        try { replayRecorder?.dispose(options); } catch { failed = true; }
        try { hook.deregister(); } catch { failed = true; }
        finally { if (active === recorder) active = undefined; deactivateApply?.(); deactivateReplay?.(); sources.clear(); }
        if (failed) throw failure();
      },
    };
  } catch {
    try { hook?.deregister(); } catch { /* Preserve fixed failure. */ }
    if (active === recorder) active = undefined;
    deactivateApply?.(); deactivateReplay?.(); sources.clear();
    try { if (replayRecorder) replayRecorder.dispose(); else if (replaySink && !replaySinkOwned) replaySink.close(); } catch { /* Preserve fixed failure. */ }
    try { if (applyRecorder) applyRecorder.dispose(); else if (applySink && !applySinkOwned) applySink.close(); } catch { /* Preserve fixed failure. */ }
    try { if (recorder) recorder.dispose(); else if (!sinkOwned) sink.close(); } catch { /* Preserve fixed failure. */ }
    throw failure();
  }
}
