// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Loaded only for --apply-metrics. No SDK objects enter this module.
const failure = () => new Error('Wallet apply measurement failed');
const duration = value => typeof value === 'number' && Number.isFinite(value) && value >= 0 && value <= Number.MAX_SAFE_INTEGER;
const EXPRESSIONS = Object.freeze([
  'CoreWallet.replayEvents(state, wrappedUpdate.secretKeys, wrappedUpdate.updates.map((u) => u.event))',
  'CoreWallet.applyEvents(state, secretKey, events, wrappedUpdate.timestamp)',
]);

/** Called only after the pipeline transformer validates the original full hash.
 * Keep the outer updateProgress property evaluation at its original position.
 * In this local lexical scope, preserve helper receiver/property/arguments order
 * and single evaluation. Argument preparation completes BEFORE the clock starts.
 * Only scalar completion status and elapsed time cross the recorder boundary.
 * These synchronous elapsed spans are nested inside outer apply, not extra CPU
 * ownership. They include clock/Reflect dispatch overhead, not argument work. */
export function transformApplySource(id, source) {
  if (id === 0) return source;
  const expression = EXPRESSIONS[id - 1];
  if (!expression || typeof source !== 'string' || source.split(expression).length !== 2) throw failure();
  const method = id === 1 ? 'replayEvents' : 'applyEvents';
  const args = id === 1 ? 'state, wrappedUpdate.secretKeys, wrappedUpdate.updates.map((u) => u.event)' : 'state, secretKey, events, wrappedUpdate.timestamp';
  const replacement = `(() => {
                const __cabolReceiver = CoreWallet;
                const __cabolHelper = __cabolReceiver.${method};
                const __cabolArguments = [${args}];
                const __cabolHelperStart = performance.now(); let __cabolHelperOk = 0;
                try {
                    const __cabolHelperResult = Reflect.apply(__cabolHelper, __cabolReceiver, __cabolArguments);
                    __cabolHelperOk = 1; return __cabolHelperResult;
                } finally { applyObserve(${id - 1}, __cabolHelperOk, performance.now() - __cabolHelperStart); }
            })()`;
  return `import { applyObserve } from ${JSON.stringify(import.meta.url)};\n` + source.replace(expression, () => replacement);
}

export function createApplyRecorder({ sink, sourceHashes, now = () => performance.now() }) {
  const origin = now(), lanes = ['shielded', 'dust'].map(lane => ({ lane, helperCalls: 0,
    helperSucceeded: 0, helperFailed: 0, helperTotalMs: 0, helperMaxMs: 0 }));
  let disposed = false, failed = false, rejectFailure;
  const rejected = new Promise((_, reject) => { rejectFailure = reject; }); rejected.catch(() => {});
  const fail = () => { if (!failed) { failed = true; rejectFailure(failure()); } };
  const write = row => { if (!disposed && !failed) try { sink.write(row); } catch { fail(); } };
  const sample = (baseElapsedMs = null) => {
    if (disposed || failed) return;
    const elapsedMs = now() - origin;
    if (!duration(elapsedMs) || (baseElapsedMs !== null && !duration(baseElapsedMs))) { fail(); return; }
    write({ type: 'apply-sample', elapsedMs, baseElapsedMs, lanes: lanes.map(lane => ({ ...lane })) });
  };
  try { sink.write({ type: 'apply-header', version: 1, completionAuthority: 'cli', sourceHashes }); }
  catch { try { sink.close(); } catch { /* Fixed diagnostic only. */ } throw failure(); }
  return {
    sample, failure: rejected,
    observe(lane, ok, elapsedMs) {
      if (disposed || failed) return;
      if ((lane !== 0 && lane !== 1) || (ok !== 0 && ok !== 1) || !duration(elapsedMs)) { fail(); return; }
      const s = lanes[lane];
      if (s.helperCalls >= 1000000000 || !duration(s.helperTotalMs + elapsedMs)) { fail(); return; }
      s.helperCalls++; if (ok) s.helperSucceeded++; else s.helperFailed++;
      s.helperTotalMs += elapsedMs; s.helperMaxMs = Math.max(s.helperMaxMs, elapsedMs);
    },
    assertHealthy() { if (failed) throw failure(); },
    dispose({ complete = false } = {}) {
      if (disposed) return;
      try {
        if (complete && !failed) {
          sample();
          const elapsedMs = now() - origin;
          if (!duration(elapsedMs)) throw failure();
          write({ type: 'apply-terminal', elapsedMs, complete: 0, provisional: 1, completionAuthority: 'cli' });
        }
      } catch { fail(); }
      disposed = true;
      try { sink.close(); } catch { fail(); }
      if (failed) throw failure();
    },
  };
}

// One owner, containing only fixed scalar state. Clearing the owner disables
// every injected probe, including callbacks retained after hook deregistration.
let active;
export const applyObserve = (lane, ok, elapsedMs) => active?.observe(lane, ok, elapsedMs);
export function activateApply(recorder) {
  if (active) throw failure();
  active = recorder;
  return () => { if (active === recorder) active = undefined; };
}
