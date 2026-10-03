// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Loaded only for --replay-metrics. No SDK value crosses this boundary.
import { createHash } from 'node:crypto';
import { SOURCE_PINS } from './midnight_wallet_pipeline_metrics.mjs';

export const REPLAY_SOURCE_PINS = Object.freeze([
  { path: '@midnight-ntwrk/wallet-sdk-shielded/dist/v1/CoreWallet.js', sha256: '326a1b38e94048d8414dd364efe1a5bd2ef75a9c7690a50d69d8deb167646b84', anchor: 'wallet.state.replayEvents(secretKeys, events)' },
  { path: '@midnight-ntwrk/wallet-sdk-dust-wallet/dist/v1/CoreWallet.js', sha256: '93d9dba83755bf1d082d449223a65413bb10cfa99f6a87abb1ba48e169546128', anchor: 'wallet.state.replayEvents(secretKey, events)' },
].map(Object.freeze));
const failure = () => new Error('Wallet replay measurement failed');
const duration = value => typeof value === 'number' && Number.isFinite(value) && value >= 0 && value <= Number.MAX_SAFE_INTEGER;

/** Validate the ORIGINAL full source before rewriting only the replay call.
 * The receiver, property and arguments are evaluated once, in their original
 * order, before either clock. DUST's processTtls getter/call stays outside the
 * IIFE, with its original result receiver and argument. Only scalar values reach
 * the captured recorder; neither results nor thrown values are observed.
 * Elapsed spans include clock/Reflect overhead, not exclusive CPU ownership. */
export function transformReplaySource(id, source) {
  const pin = REPLAY_SOURCE_PINS[id];
  if (!pin || typeof source !== 'string' || createHash('sha256').update(source).digest('hex') !== pin.sha256 ||
      source.split(pin.anchor).length !== 2) throw failure();
  const replacement = `(() => {
            const __cabolReceiver = wallet.state;
            const __cabolMethod = __cabolReceiver.replayEvents;
            const __cabolArguments = [${id === 0 ? 'secretKeys' : 'secretKey'}, events];
            const __cabolStart = __cabolReplay.clock(); let __cabolOk = 0;
            try {
                const __cabolResult = Reflect.apply(__cabolMethod, __cabolReceiver, __cabolArguments);
                __cabolOk = 1; return __cabolResult;
            } finally { __cabolReplay.observe(${id}, __cabolOk, __cabolReplay.clock() - __cabolStart); }
        })()`;
  return `import { replayOwner } from ${JSON.stringify(import.meta.url)};\nconst __cabolReplay = replayOwner(${id});\n` + source.replace(pin.anchor, () => replacement);
}

/** Fixed two-lane scalar totals; no event history, SDK objects or extra timer.
 * Clock faults invalidate the observation without replacing an SDK result or
 * error. Constructors own their sink, including origin/header failure paths. */
export function createReplayRecorder({ sink, now = () => performance.now() }) {
  let origin;
  try {
    origin = now();
    if (!duration(origin)) throw failure();
    sink.write({ type: 'replay-header', version: 1, completionAuthority: 'cli',
      sourceHashes: [...SOURCE_PINS, ...REPLAY_SOURCE_PINS].map(p => p.sha256) });
  } catch { try { sink.close(); } catch { /* Fixed diagnostic only. */ } throw failure(); }
  const lanes = ['shielded', 'dust'].map(lane => ({ lane, replayCalls: 0, replaySucceeded: 0, replayFailed: 0, replayTotalMs: 0, replayMaxMs: 0 }));
  let disposed = false, failed = false, loaded = 0, rejectFailure;
  const rejected = new Promise((_, reject) => { rejectFailure = reject; }); rejected.catch(() => {});
  const fail = () => { if (!failed) { failed = true; rejectFailure(failure()); } };
  const clock = () => {
    if (disposed || failed) return NaN;
    try { const value = now(); if (!duration(value) || value < origin) throw failure(); return value; }
    catch { fail(); return NaN; }
  };
  const write = row => { if (!disposed && !failed) try { sink.write(row); } catch { fail(); } };
  const sample = (baseElapsedMs = null) => {
    if (disposed || failed) return;
    const elapsedMs = clock() - origin;
    if (!duration(elapsedMs) || (baseElapsedMs !== null && !duration(baseElapsedMs))) { fail(); return; }
    write({ type: 'replay-sample', elapsedMs, baseElapsedMs, lanes: lanes.map(lane => ({ ...lane })) });
  };
  return {
    clock, sample, failure: rejected,
    observe(lane, ok, elapsedMs) {
      if (disposed || failed) return;
      if ((lane !== 0 && lane !== 1) || (ok !== 0 && ok !== 1) || !duration(elapsedMs)) { fail(); return; }
      const s = lanes[lane];
      if (s.replayCalls >= 1000000000 || !duration(s.replayTotalMs + elapsedMs)) { fail(); return; }
      s.replayCalls++; if (ok) s.replaySucceeded++; else s.replayFailed++;
      s.replayTotalMs += elapsedMs; s.replayMaxMs = Math.max(s.replayMaxMs, elapsedMs);
    },
    loaded(id) {
      if (disposed || failed) return;
      if ((id !== 0 && id !== 1) || (loaded & (1 << id))) fail(); else loaded |= 1 << id;
    },
    assertLoaded() { if (failed || loaded !== 3) throw failure(); },
    assertHealthy() { if (failed) throw failure(); },
    dispose({ complete = false } = {}) {
      if (disposed) return;
      if (complete && !failed) {
        sample();
        const elapsedMs = clock() - origin;
        if (!duration(elapsedMs)) fail();
        else write({ type: 'replay-terminal', elapsedMs, complete: 0, provisional: 1, completionAuthority: 'cli' });
      }
      disposed = true;
      try { sink.close(); } catch { fail(); }
      if (failed) throw failure();
    },
  };
}

// Capture the owner at module evaluation, never look up the current owner from
// an event callback. A retired module retains only its inert scalar recorder.
let active;
const inactive = Object.freeze({ clock: () => NaN, observe() {} });
export function replayOwner(id) { active?.loaded(id); return active ?? inactive; }
export function activateReplay(recorder) {
  if (active) throw failure();
  active = recorder;
  return () => { if (active === recorder) active = undefined; };
}
