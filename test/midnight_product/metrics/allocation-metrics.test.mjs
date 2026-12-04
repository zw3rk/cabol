// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { ALLOCATION_CATEGORIES as C, ALLOCATION_LIMITS as L,
  reduceAllocationProfile as reduce, qualifyAllocation as qualify,
  createAllocationObserver as observe } from '../../../scripts/test/midnight_wallet_allocation_metrics.mjs';

const SECRET = 'synthetic-private-sentinel-do-not-export';
const urls = C.slice(0, 6).map((_, i) => `file:///synthetic/module-${i}.mjs`);
const registry = Object.freeze([
  ...C.slice(0, 6).map((category, i) => Object.freeze({ category, url: urls[i], verified: 1 })),
  Object.freeze({ category: 'other', url: 'node:events', verified: 1 }),
]);
function node(id, url = '', children = []) {
  return { id, selfSize: 99999, children, callFrame: {
    functionName: SECRET, scriptId: '1', url, lineNumber: 0, columnNumber: 0,
  } };
}
function profile(distribution = [120, 80, 0, 0, 0, 0, 0, 0]) {
  const children = [...urls, 'node:events', `file:///${SECRET}.mjs`].map((url, i) => node(i + 2, url));
  let ordinal = 1;
  return { head: node(1, '', children), samples: distribution.flatMap((count, i) =>
    Array.from({ length: count }, () => ({ size: 100, nodeId: i + 2, ordinal: (ordinal++) * 3 }))) };
}
function aggregate(distribution) {
  return { ...reduce(profile(distribution), registry), sessionClosed: 1,
    startRequestMs: 10000, startAckMs: 10000, stopRequestMs: 30000,
    stopResponseMs: 30000, baseOriginOffsetMs: 200, reductionMs: 0 };
}
function facts(patch = {}) {
  return { streamPairingValid: 1, operationExitCode: 0, ownedGroupAbsent: 1,
    nativeOom: 0, controllerFailed: 0, timedOut: 0, earlyTermination: 0,
    tailPresent: 1, sinkHealthy: 1, cleanupCertain: 1, ...patch };
}
function rows() {
  return Array.from({ length: 9 }, (_, i) => ({ baseElapsedMs: 9800 + 2500 * i,
    shieldedEpoch: 3, dustEpoch: 5, shieldedCompleted: i, dustCompleted: i * 2, reset: 0, errors: 0 }));
}
const clone = x => structuredClone(x);
const flush = async () => { for (let i = 0; i < 6; i++) await Promise.resolve(); };
function harness(behavior = {}) {
  let time = 0, next = 1;
  const pending = new Map(), scheduled = [], posts = [], writes = [], callbacks = {};
  let connected = 0, disconnected = 0, closed = 0;
  const session = {
    connect() { connected++; time += behavior.connectDelay ?? 0; if (behavior.connectThrow) throw Error(SECRET); },
    post(method, params, callback) {
      posts.push([method, params]); callbacks[method] = callback;
      const command = method.split('.')[1];
      if (behavior[`${command}Throw`]) throw Error(SECRET);
      if (behavior[`${command}Reject`]) return Promise.reject(Error(SECRET));
      if (behavior[`${command}Missing`]) return;
      if (behavior[`${command}Delay`]) time += behavior[`${command}Delay`];
      callback(behavior[`${command}Error`] ? Error(SECRET) : null,
        command === 'stopSampling' ? { profile: behavior.profile ?? profile() } : {});
    },
    disconnect() { disconnected++; if (behavior.disconnectThrow) throw Error(SECRET); },
  };
  const options = { enabled: true, registry, baseOriginOffsetMs: 200,
    sessionFactory() { if (behavior.factoryThrow) throw Error(SECRET); return session; },
    now() { if (behavior.clockThrow) throw Error(SECRET); return time + (behavior.clockOffset ?? 0); },
    setTimeout(fn, delay) { const id = next++; pending.set(id, { fn, at: time + delay }); scheduled.push(delay); return id; },
    clearTimeout(id) { pending.delete(id); },
    sink: { write(value) { if (behavior.writeThrow === writes.length) throw Error(SECRET); writes.push(clone(value)); },
      close() { closed++; if (behavior.closeThrow) throw Error(SECRET); } },
  };
  const observer = observe(options);
  async function advance(target) {
    while (true) {
      const due = [...pending].filter(([, t]) => t.at <= target).sort((a, b) => a[1].at - b[1].at || a[0] - b[0]);
      if (!due.length) break;
      const [id, timer] = due[0]; pending.delete(id); time = Math.max(time, timer.at);
      timer.fn(); await flush();
    }
    time = Math.max(time, target); await flush();
  }
  return { observer, behavior, options, advance, callbacks, writes, posts, scheduled, pending,
    setTime(value) { time = value; }, counts: () => ({ connected, disconnected, closed }) };
}

test('default off has zero injected effects, including clocks, sink and session', async () => {
  const bomb = () => { throw Error('off path invoked a dependency'); };
  const off = observe({ sessionFactory: bomb, now: bomb, setTimeout: bomb,
    clearTimeout: bomb, sink: { write: bomb, close: bomb }, get registry() { return bomb(); } });
  off.settle(); off.settle(); assert.equal(await off.done, null);
});

test('exact leaf classification counts all eight categories once; raw metadata never leaves', () => {
  const p = profile([1, 1, 1, 1, 1, 1, 1, 1]);
  p.head.children[0].children.push(node(20, `${urls[0]}?${SECRET}`));
  p.samples.push({ size: 100, nodeId: 20, ordinal: 100 });
  const a = reduce(p, registry);
  assert.equal(a.profileComplete, 1);
  assert.equal(a.sampleEntries, 9); assert.equal(a.estimatedLiveBytes, 900);
  for (const category of C.slice(0, 7)) assert.deepEqual(a.categories[category], { entries: 1, estimatedLiveBytes: 100 });
  assert.equal(a.categories.unknown.entries, 2);
  const text = JSON.stringify(a);
  assert.ok(!text.includes(SECRET)); assert.ok(!text.includes('file:')); assert.ok(!text.includes('functionName'));
  assert.equal(a.providerLossKnown, 0); assert.equal(a.provisional, 1);
});

test('unverified pins, root/native locations and exact URL lookalikes remain unknown', () => {
  for (const url of [`${urls[0]}/extra`, `${urls[0]}?x`, `${urls[0]}#x`, '', 'eval', 'wasm://fake']) {
    const p = profile([1, 0, 0, 0, 0, 0, 0, 0]); p.head.children[0].callFrame.url = url;
    assert.equal(reduce(p, registry).categories.unknown.entries, 1);
  }
  const unverified = Object.freeze(registry.map((r, i) => Object.freeze({ ...r, verified: i ? 1 : 0 })));
  assert.equal(reduce(profile([1, 0, 0, 0, 0, 0, 0, 0]), unverified).categories.unknown.entries, 1);
  for (const field of ['scriptId', 'lineNumber', 'columnNumber']) {
    const p = profile([1, 0, 0, 0, 0, 0, 0, 0]);
    p.head.children[0].callFrame[field] = field === 'scriptId' ? '0' : -1;
    assert.equal(reduce(p, registry).categories.unknown.entries, 1);
  }
  const root = profile([1, 0, 0, 0, 0, 0, 0, 0]); root.head.callFrame.url = urls[0]; root.samples[0].nodeId = 1;
  assert.equal(reduce(root, registry).categories.unknown.entries, 1);
  assert.equal(reduce(profile(), Object.freeze([...registry, registry[0]])).errorCode, 4);
  assert.equal(reduce(profile(), [...registry]).errorCode, 4);
});

test('malformed profile pairs reject without forged zero totals or diagnostics', () => {
  const mutations = [
    p => { p.payload = SECRET; }, p => { p.head.children[0].id = 1; },
    p => { p.head.children.push(p.head); }, p => { p.samples[0].nodeId = 999; },
    p => { p.samples[1].ordinal = p.samples[0].ordinal; }, p => { p.samples[0].ordinal = 0; },
    p => { p.samples[0].size = 0; }, p => { p.samples[0].size = NaN; },
    p => { p.samples[0].size = Infinity; }, p => { p.samples[0].size = true; },
    p => { p.samples[0].size = Number.MAX_SAFE_INTEGER + 1; },
    p => { p.samples[0].size = Number.MAX_SAFE_INTEGER; },
    p => { p.head.callFrame.url = {}; }, p => { p.head.callFrame.lineNumber = -2; },
    p => { p.samples[0].extra = SECRET; }, p => { p.head.selfSize = -1; },
    p => { delete p.samples[0]; },
    p => { Object.defineProperty(p.head.callFrame, 'url', { get() { throw Error(SECRET); } }); },
  ];
  for (const mutate of mutations) {
    const p = profile(); mutate(p);
    const a = reduce(p, registry);
    assert.equal(a.errorCode, 4); assert.equal(a.profileComplete, 0);
    assert.equal(a.estimatedLiveBytes, null);
    for (const c of Object.values(a.categories)) assert.deepEqual(c, { entries: null, estimatedLiveBytes: null });
    assert.ok(!JSON.stringify(a).includes(SECRET));
  }
  assert.equal(reduce(profile(), registry).profileComplete, 1);
});

test('admission limits invalidate, never truncate or claim a provider memory cap', () => {
  const cases = [
    p => { p.samples = Array.from({ length: L.maxSampleEntries + 1 }, (_, i) => ({ size: 1, nodeId: 2, ordinal: i + 1 })); },
    p => { p.head.children = Array.from({ length: L.maxNodes }, (_, i) => node(i + 2)); },
    p => { p.head.callFrame.functionName = 'x'.repeat(L.maxMetadataStringCodeUnits + 1); },
    p => { let n = p.head; for (let i = 0; i <= L.maxTreeDepth; i++) { const child = node(100 + i); n.children = [child]; n = child; } },
    p => { p.head.children = Array.from({ length: 300 }, (_, i) => { const n = node(i + 2); n.callFrame.functionName = 'x'.repeat(4096); return n; }); },
  ];
  for (const mutate of cases) { const p = profile(); mutate(p); assert.equal(reduce(p, registry).errorCode, 5); }
  const p = profile(); p.head.callFrame.functionName = 'x'.repeat(4096);
  assert.equal(reduce(p, registry).profileComplete, 1);
});

test('registered coverage qualifies only the sampled live-JS question; GC ordinal gaps are valid', () => {
  const a = aggregate(); const q = qualify(a, facts(), rows());
  assert.equal(a.effectiveWeightCount, 200); assert.equal(a.providerLossKnown, 0);
  assert.equal(q.qualified, 1); assert.equal(q.verdictCode, 1); assert.equal(q.candidateShare, 0.6);
  assert.deepEqual(Object.keys(q), ['schema', 'qualified', 'verdictCode', 'coverageQualified',
    'disturbed', 'streamPairingValid', 'operationExitCode', 'ownedGroupAbsent', 'candidateShare', 'upperCandidateShare']);
});

test('strict threshold, unknown upper bound and full denominator', () => {
  const cases = [
    [[100, 100, 0, 0, 0, 0, 0, 0], 2, 0.5],
    [[101, 99, 0, 0, 0, 0, 0, 0], 1, 0.505],
    [[100, 94, 0, 0, 0, 0, 0, 6], 0, null],
    [[96, 96, 0, 0, 0, 0, 0, 8], 0, null],
    [[92, 92, 0, 0, 0, 8, 0, 8], 2, 0.46],
    [[10, 10, 0, 0, 0, 180, 0, 0], 2, 0.05],
    [[10, 10, 0, 0, 0, 0, 180, 0], 2, 0.05],
  ];
  for (const [distribution, verdict, share] of cases) {
    const q = qualify(aggregate(distribution), facts(), rows());
    assert.equal(q.verdictCode, verdict); assert.equal(q.candidateShare, share);
    assert.equal(q.qualified, Number(verdict !== 0));
  }
});

test('missing, short, skewed, unknown, malformed and dropped profile coverage fails closed', () => {
  const mutations = [
    a => { a.startRequestMs = 9999; }, a => { a.startAckMs = 10251; },
    a => { a.stopRequestMs = 30251; }, a => { a.stopResponseMs = 31001; },
    a => { a.startAckMs = a.startRequestMs - 1; }, a => { a.stopResponseMs = 29999; },
    a => { a.startRequestMs = null; }, a => { a.baseOriginOffsetMs = null; },
    a => { a.reductionMs = null; }, a => { a.reducerDroppedEntries = 1; },
    a => { a.sessionClosed = 0; }, a => { a.errorCode = 8; },
    a => { a.categories.indexer_site.estimatedLiveBytes++; },
    a => { a.effectiveWeightCount = NaN; }, a => { a.providerLossKnown = 1; },
    a => { a.extra = SECRET; }, a => { a.categories.extra = {}; },
  ];
  for (const mutate of mutations) {
    const a = aggregate(); mutate(a); const q = qualify(a, facts(), rows());
    assert.equal(q.qualified, 0); assert.equal(q.candidateShare, null);
  }
  assert.equal(qualify(aggregate([119, 80, 0, 0, 0, 0, 0, 0]), facts(), rows()).qualified, 0);
  assert.equal(qualify(aggregate([120, 69, 0, 0, 0, 0, 0, 11]), facts(), rows()).qualified, 0);
  const p = profile(); p.samples[0].size = 1e9;
  const skewed = { ...aggregate(), ...reduce(p, registry), sessionClosed: 1 };
  assert.ok(skewed.effectiveWeightCount < 100);
  assert.equal(qualify(skewed, facts(), rows()).qualified, 0);
  assert.equal(qualify(aggregate([0, 0, 0, 0, 0, 0, 0, 0]), facts(), rows()).qualified, 0);
});

test('four-stream scalar seam requires clock join, endpoints, gaps, stable epochs and lane progress', () => {
  const mutations = [
    r => r.splice(0, 2), r => r.splice(-2), r => r.splice(4, 1),
    r => { r[4].baseElapsedMs = r[3].baseElapsedMs; },
    r => { r[4].shieldedEpoch++; }, r => { r[4].dustEpoch++; },
    r => { r[4].reset = 1; }, r => { r[4].errors = 1; },
    r => { for (const x of r) x.shieldedCompleted = 0; },
    r => { for (const x of r) x.dustCompleted = 0; },
    r => { r[4].dustCompleted = 0; }, r => { r[4].extra = SECRET; },
  ];
  for (const mutate of mutations) { const r = rows(); mutate(r); assert.equal(qualify(aggregate(), facts(), r).qualified, 0); }
  assert.equal(qualify(aggregate(), facts(), rows()).qualified, 1);
  assert.equal(qualify({ ...aggregate(), baseOriginOffsetMs: -5000 }, facts(), rows()).qualified, 0);
  assert.equal(qualify(aggregate(), facts({ streamPairingValid: 0 }), rows()).qualified, 0);
});

test('late whole-run OOM and every disturbance invalidate a surviving early aggregate', () => {
  const a = aggregate(); assert.equal(qualify(a, facts(), rows()).qualified, 1);
  for (const patch of [{ nativeOom: 1 }, { controllerFailed: 1 }, { timedOut: 1 },
    { earlyTermination: 1 }, { tailPresent: 0 }, { sinkHealthy: 0 }, { cleanupCertain: 0 },
    { ownedGroupAbsent: 0 }, { operationExitCode: 2 }]) {
    const q = qualify(a, facts(patch), rows());
    assert.equal(q.disturbed, 1); assert.equal(q.qualified, 0); assert.equal(q.candidateShare, null);
  }
  assert.equal(qualify(a, facts({ nativeOom: false }), rows()).qualified, 0);
  assert.equal(qualify(a, facts({ arbitraryDiagnostic: SECRET }), rows()).qualified, 0);
});

test('owned lifecycle has two fixed window timers, one profile, fixed rows and idempotent cleanup', async () => {
  const h = harness(); assert.deepEqual(h.scheduled.slice(0, 2), [10000, 30000]);
  await h.advance(30000); const a = await h.observer.done;
  assert.equal(a.profileComplete, 1); assert.equal(a.sessionClosed, 1); assert.equal(a.errorCode, 0);
  assert.equal(qualify(a, facts(), rows()).qualified, 1);
  assert.deepEqual(h.posts.map(p => p[0]), ['HeapProfiler.enable', 'HeapProfiler.startSampling', 'HeapProfiler.stopSampling', 'HeapProfiler.disable']);
  assert.deepEqual(h.posts[1][1], { samplingInterval: 524288, includeObjectsCollectedByMajorGC: false, includeObjectsCollectedByMinorGC: false });
  assert.deepEqual(h.counts(), { connected: 1, disconnected: 1, closed: 1 });
  assert.equal(h.pending.size, 0); assert.equal(h.writes.length, 2);
  assert.deepEqual(h.writes[0], { schema: 1, row: 0, window: 1, startOffsetMs: 10000,
    stopOffsetMs: 30000, samplingIntervalBytes: 524288, includeCollectedMajor: 0, includeCollectedMinor: 0, threshold: 0.5 });
  for (const row of h.writes) { assert.ok(JSON.stringify(row).length < 8192); assert.ok(!JSON.stringify(row).includes(SECRET)); }
  h.observer.settle(); h.observer.settle(); assert.equal(h.counts().closed, 1);
  a.categories.indexer_site.entries = -1; assert.equal(h.writes[1].categories.indexer_site.entries, 120);
});

test('observer faults are bounded, numeric, isolated from application return/error identity', async () => {
  const cases = [
    { factoryThrow: true }, { connectThrow: true }, { enableThrow: true }, { enableError: true },
    { startSamplingThrow: true }, { startSamplingReject: true }, { startSamplingError: true },
    { startSamplingMissing: true }, { stopSamplingThrow: true }, { stopSamplingReject: true },
    { stopSamplingError: true }, { stopSamplingMissing: true }, { disableMissing: true },
    { disableThrow: true }, { disableReject: true }, { disableError: true },
    { disconnectThrow: true }, { writeThrow: 0 }, { writeThrow: 1 }, { closeThrow: true },
    { startSamplingDelay: 251 }, { stopSamplingDelay: 1001 }, { disableDelay: 1001 },
    { profile: { head: null, samples: [] } },
  ];
  for (const behavior of cases) {
    const h = harness(behavior);
    // There is no SDK wrapper or argument/result input in this observer seam.
    const value = {}, rejection = Error(SECRET), promise = Promise.resolve(value);
    const receiver = { call(a) { assert.equal(this, receiver); return a; } };
    assert.equal(receiver.call(value), value); assert.equal(receiver.call(promise), promise);
    assert.throws(() => { throw rejection; }, error => error === rejection);
    await h.advance(33000);
    const a = await h.observer.done;
    assert.notEqual(a.errorCode, 0, JSON.stringify(behavior));
    assert.equal(qualify(a, facts(), rows()).qualified, 0);
    assert.equal(h.counts().closed, 1); assert.ok(h.counts().disconnected <= 1);
    assert.equal(h.pending.size, 0); assert.ok(!JSON.stringify(h.writes).includes(SECRET));
  }
});

test('early settlement and late raw callbacks cannot restart or republish the observer', async () => {
  const h = harness({ stopSamplingMissing: true });
  await h.advance(30000); h.observer.settle(); const a = await h.observer.done;
  assert.equal(a.errorCode, 7);
  h.callbacks['HeapProfiler.stopSampling'](null, { profile: profile() });
  await flush(); assert.equal(h.writes.length, 2); assert.equal(h.counts().disconnected, 1);
  const early = harness(); early.observer.settle(); await early.observer.done;
  await early.advance(40000); assert.equal(early.posts.filter(([name]) => name === 'HeapProfiler.startSampling').length, 0);
});

test('clock failures/backward jumps and late scheduling never shift or retry the window', async () => {
  const h = harness(); h.behavior.clockThrow = true;
  await h.advance(10000); assert.notEqual((await h.observer.done).errorCode, 0);
  const back = harness(); await back.advance(10000); back.behavior.clockOffset = -25000;
  await back.advance(30000); assert.notEqual((await back.observer.done).errorCode, 0);
  const late = harness(); late.setTime(10500); await late.advance(10500);
  assert.equal((await late.observer.done).errorCode, 2);
  assert.equal(late.posts.filter(([name]) => name === 'HeapProfiler.startSampling').length, 0);
  assert.deepEqual(late.scheduled.slice(0, 2), [10000, 30000]);
});


test('setup latency consumes the fixed origin window instead of shifting it', async () => {
  const h = harness({ connectDelay: 5000 });
  assert.deepEqual(h.scheduled.slice(0, 2), [5000, 25000]);
  await h.advance(30000);
  const a = await h.observer.done;
  assert.equal(a.startRequestMs, 10000); assert.equal(a.stopRequestMs, 30000);
  assert.equal(qualify(a, facts(), rows()).qualified, 1);
});

// Separate cancellation harness leaves the original fifteen tests unchanged.
// Failed cancellation can either remove its timer before throwing, or leave it
// pending. Both outcomes must retain the observer fault; the latter must retain
// ownership until a later successful cancellation or the bounded timer fires.
function cancellationHarness(failPhase = null, removeBeforeThrow = false) {
  let time = 0, next = 1, activePhase = null, injected = false;
  let disconnected = 0, closed = 0, failedId;
  const pending = new Map(), cancellations = new Map(), callbacks = {}, writes = [];
  const observer = observe({ enabled: true, registry, baseOriginOffsetMs: 200,
    now: () => time,
    setTimeout(fn, delay) { const id = next++; pending.set(id, { fn, at: time + delay }); return id; },
    clearTimeout(id) {
      cancellations.set(id, (cancellations.get(id) ?? 0) + 1);
      if (!injected && activePhase === failPhase && failPhase !== null) {
        injected = true; failedId = id;
        if (removeBeforeThrow) pending.delete(id);
        throw Error(SECRET);
      }
      pending.delete(id);
    },
    sessionFactory: () => ({ connect() {}, disconnect() { disconnected++; },
      post(method, params, callback) {
        const phase = method.split('.')[1]; callbacks[phase] = callback;
        activePhase = phase;
        callback(null, phase === 'stopSampling' ? { profile: profile() } : {});
        activePhase = null;
      },
    }),
    sink: { write(value) { writes.push(clone(value)); }, close() { closed++; } },
  });
  async function advance(target) {
    while (true) {
      const due = [...pending].filter(([, t]) => t.at <= target).sort((a, b) => a[1].at - b[1].at || a[0] - b[0]);
      if (!due.length) break;
      const [id, timer] = due[0]; pending.delete(id); time = timer.at;
      timer.fn(); await flush();
    }
    time = target; await flush();
  }
  return { observer, advance, callbacks, writes, pending,
    counts: () => ({ disconnected, closed }),
    cancellationAttempts: () => cancellations.get(failedId) ?? 0,
  };
}

test('successful watchdog cancellation remains a qualified, bounded control', async () => {
  const h = cancellationHarness(); await h.advance(30000);
  const a = await h.observer.done;
  assert.equal(a.errorCode, 0); assert.equal(a.profileComplete, 1);
  assert.equal(qualify(a, facts(), rows()).qualified, 1);
  assert.equal(h.pending.size, 0);
  h.observer.settle(); h.observer.settle();
  assert.deepEqual(h.counts(), { disconnected: 1, closed: 1 });
  assert.equal(h.writes.length, 2);
});

for (const phase of ['enable', 'startSampling', 'stopSampling']) {
  test(`${phase} cancellation fault survives successful reduction and later cleanup`, async () => {
    for (const removeBeforeThrow of [false, true]) {
      const h = cancellationHarness(phase, removeBeforeThrow);
      await h.advance(30000);
      const a = await h.observer.done;
      assert.equal(a.profileComplete, 1);
      assert.equal(a.sessionClosed, 1);
      assert.equal(a.errorCode, 8);
      assert.equal(h.writes[1].errorCode, 8);
      assert.equal(qualify(a, facts(), rows()).qualified, 0);
      assert.equal(h.pending.size, 0);
      // Stop's failed watchdog is still pending at close, so the owner must
      // retain its ID and retry, even when cancellation threw after removal.
      if (phase === 'stopSampling') assert.ok(h.cancellationAttempts() >= 2);
      h.observer.settle(); h.observer.settle();
      const lateResponse = new Proxy({}, { ownKeys() { throw Error(SECRET); } });
      h.callbacks[phase](null, lateResponse);
      await h.advance(40000);
      assert.deepEqual(h.counts(), { disconnected: 1, closed: 1 });
      assert.equal(h.writes.length, 2);
      assert.equal(h.pending.size, 0);
      assert.ok(!JSON.stringify(h.writes).includes(SECRET));
    }
  });
}
