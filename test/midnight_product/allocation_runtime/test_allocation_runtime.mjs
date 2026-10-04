// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Explicit PUBLIC synthetic capability test. Never add to metrics/*.test.mjs.
// Run only on the controller's exact pin, after independent mock ACCEPT and grant.
import test from 'node:test';
import assert from 'node:assert/strict';
import { Session } from 'node:inspector';
import { ALLOCATION_CATEGORIES, reduceAllocationProfile } from
  '../../../scripts/test/midnight_wallet_allocation_metrics.mjs';

const REGISTRY = Object.freeze([]); // All sites unknown; no source/name inspection.
const EXPECTED_NODE = 'v24.1.0'; // Symlink identity only until an authorized run.
const EXPECTED_EXECUTABLE = '/nix/store/2q5an9rpdq4vhc5ag04ajxnzxxqsqchq-nodejs-24.1.0/bin/node';
const SAMPLING = Object.freeze({ samplingInterval: 524288,
  includeObjectsCollectedByMajorGC: false, includeObjectsCollectedByMinorGC: false });
const ROW_KEYS = ['schema', 'row', 'window', 'profileComplete', 'sessionClosed',
  'errorCode', 'startRequestMs', 'startAckMs', 'stopRequestMs', 'stopResponseMs',
  'baseOriginOffsetMs', 'profileNodeCount', 'sampleEntries', 'estimatedLiveBytes',
  'effectiveWeightCount', 'reducerDroppedEntries', 'providerLossKnown',
  'gcAtCollectionPossible', 'reductionMs', 'categories', 'provisional'];
const integer = value => Number.isSafeInteger(value) && value >= 0;
const scalar = value => value === null || typeof value === 'boolean' ||
  (typeof value === 'number' && Number.isFinite(value));
const exact = (value, keys) => value !== null && typeof value === 'object' &&
  !Array.isArray(value) && Reflect.ownKeys(value).length === keys.length &&
  keys.every(key => Object.hasOwn(value, key));
const emptyAck = value => exact(value, []);

// Raw callback arguments never enter a promise, assertion, log or error message.
// Codes: 0 success, 1 native callback error, 2 synchronous throw, 3 timeout,
// 4 projection failure. A timeout closes admission before cleanup/disconnect.
function post(session, method, params, project = emptyAck, waitMs = 5000) {
  return new Promise(resolve => {
    let active = true;
    const finish = value => {
      if (!active) return;
      active = false;
      clearTimeout(timer);
      resolve(value);
    };
    const timer = setTimeout(() => finish({ code: 3, value: null }), waitMs);
    try {
      session.post(method, params, (error, response) => {
        if (!active) { error = null; response = null; return; }
        let result;
        try {
          result = error == null ? { code: 0, value: project(response) } :
            { code: 1, value: response === undefined };
        } catch { result = { code: 4, value: null }; }
        finally { error = null; response = null; }
        finish(result);
      });
    } catch { finish({ code: 2, value: null }); }
  });
}

function numericReduction(response) {
  let reduced;
  try {
    if (!exact(response, ['profile'])) return { compatible: false, sampleEntries: null };
    reduced = reduceAllocationProfile(response.profile, REGISTRY);
    const shape = exact(reduced, ROW_KEYS) && ROW_KEYS.filter(k => k !== 'categories')
      .every(k => scalar(reduced[k])) && exact(reduced.categories, ALLOCATION_CATEGORIES) &&
      ALLOCATION_CATEGORIES.every(k => exact(reduced.categories[k], ['entries', 'estimatedLiveBytes']) &&
        integer(reduced.categories[k].entries) && integer(reduced.categories[k].estimatedLiveBytes));
    const compatible = shape && reduced.schema === 1 && reduced.row === 1 &&
      reduced.profileComplete === 1 && reduced.errorCode === 0 &&
      integer(reduced.profileNodeCount) && reduced.profileNodeCount > 0 &&
      integer(reduced.sampleEntries) && integer(reduced.estimatedLiveBytes) &&
      typeof reduced.effectiveWeightCount === 'number' && reduced.effectiveWeightCount >= 0 &&
      reduced.effectiveWeightCount <= reduced.sampleEntries + 1e-8 &&
      reduced.categories.unknown.entries === reduced.sampleEntries &&
      reduced.categories.unknown.estimatedLiveBytes === reduced.estimatedLiveBytes &&
      ALLOCATION_CATEGORIES.filter(k => k !== 'unknown').every(k =>
        reduced.categories[k].entries === 0 && reduced.categories[k].estimatedLiveBytes === 0) &&
      (reduced.sampleEntries === 0) === (reduced.estimatedLiveBytes === 0) &&
      reduced.providerLossKnown === 0 && reduced.gcAtCollectionPossible === 1 &&
      reduced.provisional === 1;
    return { compatible, sampleEntries: compatible ? reduced.sampleEntries : null };
  } finally { reduced = null; response = null; }
}

// No assertion runs with a session or fixture alive. Cleanup is attempted even
// after a protocol failure. JS watchdogs cannot interrupt synchronous V8 work;
// the required external 60+10s process bound remains authoritative.
async function withSession(body) {
  let session, result = null, bodyFailed = false, connected = false;
  let disable = null, disconnected = false;
  try {
    session = new Session();
    session.connect();
    connected = true;
    result = await body(session);
  } catch { bodyFailed = true; }
  finally {
    if (connected) {
      try { disable = await post(session, 'HeapProfiler.disable', {}, emptyAck, 1000); }
      catch { disable = { code: 2, value: null }; }
    }
    if (session) {
      try { session.disconnect(); disconnected = true; }
      catch { /* No native error metadata leaves this boundary. */ }
    }
    session = null;
  }
  return { result, bodyFailed, connected, disable, disconnected };
}

function checkCleanup(outcome) {
  assert.equal(outcome.bodyFailed, false);
  assert.equal(outcome.connected, true);
  assert.equal(outcome.disable?.code, 0);
  assert.equal(outcome.disable?.value, true);
  assert.equal(outcome.disconnected, true);
}

test('PUBLIC native sampling callback and numeric reducer compatibility', async t => {
  assert.equal(process.version === EXPECTED_NODE, true);
  assert.equal(process.execPath === EXPECTED_EXECUTABLE, true);
  let outcome = await withSession(async session => {
    let fixture = null;
    const result = { enable: await post(session, 'HeapProfiler.enable', {}),
      start: null, stop: null, fixtureHeld: false };
    try {
      if (result.enable.code !== 0 || result.enable.value !== true) return result;
      result.start = await post(session, 'HeapProfiler.startSampling', SAMPLING);
      if (result.start.code !== 0 || result.start.value !== true) return result;
      // 128 * 16384 public numeric slots: 16 MiB at 8 bytes/slot, plus
      // 128 container references. Engine/container overhead is not a heap cap.
      fixture = Array.from({ length: 128 }, () => new Array(16384).fill(0.5));
      result.stop = await post(session, 'HeapProfiler.stopSampling', {}, numericReduction);
      // This post-collection use keeps all backing arrays reachable through stop.
      result.fixtureHeld = fixture.length === 128 && fixture.every(array =>
        array.length === 16384 && array[0] === 0.5 && array[16383] === 0.5);
      return result;
    } finally { fixture = null; }
  });
  try {
    checkCleanup(outcome);
    assert.equal(outcome.result?.enable.code, 0);
    assert.equal(outcome.result?.enable.value, true);
    assert.equal(outcome.result?.start?.code, 0);
    assert.equal(outcome.result?.start?.value, true);
    assert.equal(outcome.result?.stop?.code, 0);
    assert.equal(outcome.result?.stop?.value?.compatible, true);
    assert.equal(outcome.result?.fixtureHeld, true);
    const entries = outcome.result.stop.value.sampleEntries;
    // Only fixed scalar fields leave the executor. Zero samples is inconclusive
    // for observed nonempty sampling, never a retry or fabricated success.
    t.diagnostic(JSON.stringify({ apiSupported: true, numericSchemaCompatible: true,
      sampleEntries: entries, nonemptySamplingObserved: entries > 0,
      samplingObservationInconclusive: entries === 0, providerLossKnown: false,
      gcAtCollectionPossible: true }));
  } finally { outcome = null; }
});

test('PUBLIC invalid native method errors by callback; valid control still succeeds', async () => {
  assert.equal(process.version === EXPECTED_NODE, true);
  assert.equal(process.execPath === EXPECTED_EXECUTABLE, true);
  let outcome = await withSession(async session => ({
    negative: await post(session, 'HeapProfiler.cabolSyntheticInvalidMethod', {}),
    control: await post(session, 'HeapProfiler.enable', {}),
  }));
  try {
    checkCleanup(outcome);
    assert.equal(outcome.result?.negative.code, 1);
    assert.equal(outcome.result?.negative.value, true);
    assert.equal(outcome.result?.control.code, 0);
    assert.equal(outcome.result?.control.value, true);
  } finally { outcome = null; }
});

// Success establishes API response and numeric shape only. Flags may be ignored;
// implicit collection GC and unknown provider loss remain possible. This is no
// coverage, ownership, 20s lifecycle, overhead, SDK, integration or wallet test.
