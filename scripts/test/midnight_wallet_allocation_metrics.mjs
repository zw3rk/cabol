// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Synthetic-only seams. No live adapter, imports, SDK hooks or runtime defaults.
// Bounds apply after profile materialization, not to V8 or collection GC.
export const ALLOCATION_CATEGORIES = Object.freeze([
  'indexer_site', 'shielded_sync_site', 'dust_sync_site', 'shielded_core_site',
  'dust_core_site', 'observer_site', 'other', 'unknown',
]);
export const ALLOCATION_LIMITS = Object.freeze({
  maxNodes: 4096, maxSampleEntries: 32768, maxTreeDepth: 129,
  maxMetadataStringCodeUnits: 4096, maxTotalMetadataCodeUnits: 1048576,
});
const HEADER = Object.freeze({ schema: 1, row: 0, window: 1,
  startOffsetMs: 10000, stopOffsetMs: 30000, samplingIntervalBytes: 524288,
  includeCollectedMajor: 0, includeCollectedMinor: 0, threshold: 0.5 });
const OTHER = Object.freeze(['node:internal/timers', 'node:internal/process/task_queues',
  'node:events', 'node:buffer']);
const integer = n => Number.isSafeInteger(n) && n >= 0;
const positive = n => integer(n) && n > 0;
const finite = n => typeof n === 'number' && Number.isFinite(n);
const duration = n => finite(n) && n >= 0 && n <= Number.MAX_SAFE_INTEGER;
const bit = n => n === 0 || n === 1;
// Data descriptors only: invalid input must not invoke a metadata getter.
function exact(value, keys) {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return false;
  const actual = Reflect.ownKeys(value);
  return actual.length === keys.length && actual.every(k => keys.includes(k) &&
    Object.hasOwn(Object.getOwnPropertyDescriptor(value, k), 'value'));
}
function array(value, limit) {
  if (!Array.isArray(value) || value.length > limit) return false;
  const keys = Reflect.ownKeys(value);
  return keys.length === value.length + 1 && keys.every(k => k === 'length' ||
    (/^(0|[1-9][0-9]*)$/.test(k) && Number(k) < value.length &&
      Object.hasOwn(Object.getOwnPropertyDescriptor(value, k), 'value')));
}
const categories = value => Object.fromEntries(ALLOCATION_CATEGORIES.map(k =>
  [k, { entries: value, estimatedLiveBytes: value }]));
function empty() {
  return { schema: 1, row: 1, window: 1, profileComplete: 0, sessionClosed: 0,
    errorCode: 0, startRequestMs: null, startAckMs: null, stopRequestMs: null,
    stopResponseMs: null, baseOriginOffsetMs: null, profileNodeCount: null,
    sampleEntries: null, estimatedLiveBytes: null, effectiveWeightCount: null,
    reducerDroppedEntries: 0, providerLossKnown: 0, gcAtCollectionPossible: 1,
    reductionMs: null, categories: categories(null), provisional: 1 };
}
const aggregateKeys = Object.keys(empty());
function registryMap(registry) {
  if (!array(registry, 64) || !Object.isFrozen(registry)) throw 4;
  const map = new Map();
  for (const item of registry) {
    if (!exact(item, ['url', 'category', 'verified']) || !Object.isFrozen(item) ||
        typeof item.url !== 'string' || !item.url || item.url.length > 4096 ||
        !ALLOCATION_CATEGORIES.slice(0, 7).includes(item.category) || !bit(item.verified) ||
        map.has(item.url)) throw 4;
    if (item.category === 'other' && !OTHER.includes(item.url)) throw 4;
    // Only frozen, externally validated canonical module URLs can name a site.
    // No prefix, ancestor, function-name or source-content inference is used.
    if (item.category !== 'other' && (!item.url.startsWith('file:///') ||
        /[?#]/.test(item.url))) throw 4;
    map.set(item.url, item.verified === 1 ? item.category : 'unknown');
  }
  return map;
}
/** Reduce one already-materialized synthetic response. No raw object is returned.
 * selfSize is validated but never added to sample weights. Ordinal gaps are valid.
 * Registry verification is an injected trust assertion, not source-pin checking. */
export function reduceAllocationProfile(profile, registry) {
  let nodes = new Map(), seen = new Set(), ordinals = new Set(), stack = [];
  let locations;
  const result = empty();
  try {
    locations = registryMap(registry);
    if (!exact(profile, ['head', 'samples'])) throw 4;
    if (!Array.isArray(profile.samples)) throw 4;
    if (profile.samples.length > ALLOCATION_LIMITS.maxSampleEntries) throw 5;
    if (!array(profile.samples, ALLOCATION_LIMITS.maxSampleEntries)) throw 4;
    stack.push([profile.head, 0]);
    let metadata = 0;
    while (stack.length) {
      const [node, depth] = stack.pop();
      if (depth > ALLOCATION_LIMITS.maxTreeDepth || nodes.size >= ALLOCATION_LIMITS.maxNodes) throw 5;
      if (!exact(node, ['callFrame', 'selfSize', 'id', 'children']) || seen.has(node) ||
          !positive(node.id) || nodes.has(node.id) || !integer(node.selfSize)) throw 4;
      const frame = node.callFrame;
      if (!exact(frame, ['functionName', 'scriptId', 'url', 'lineNumber', 'columnNumber']) ||
          !Number.isSafeInteger(frame.lineNumber) || frame.lineNumber < -1 ||
          !Number.isSafeInteger(frame.columnNumber) || frame.columnNumber < -1) throw 4;
      for (const key of ['functionName', 'scriptId', 'url']) {
        if (typeof frame[key] !== 'string') throw 4;
        if (frame[key].length > ALLOCATION_LIMITS.maxMetadataStringCodeUnits) throw 5;
        metadata += frame[key].length;
        if (metadata > ALLOCATION_LIMITS.maxTotalMetadataCodeUnits) throw 5;
      }
      if (!Array.isArray(node.children)) throw 4;
      if (node.children.length > ALLOCATION_LIMITS.maxNodes) throw 5;
      if (!array(node.children, ALLOCATION_LIMITS.maxNodes)) throw 4;
      // Root/native/eval metadata cannot be admitted by a convenient ancestor.
      const located = depth > 0 && frame.scriptId !== '' && frame.scriptId !== '0' &&
        frame.lineNumber >= 0 && frame.columnNumber >= 0;
      nodes.set(node.id, located ? (locations.get(frame.url) ?? 'unknown') : 'unknown');
      seen.add(node);
      if (stack.length + node.children.length > ALLOCATION_LIMITS.maxNodes) throw 5;
      for (const child of node.children) stack.push([child, depth + 1]);
    }
    const totals = categories(0);
    let total = 0, maximum = 0;
    for (const sample of profile.samples) {
      if (!exact(sample, ['size', 'nodeId', 'ordinal']) || !positive(sample.size) ||
          !positive(sample.nodeId) || !nodes.has(sample.nodeId) ||
          !positive(sample.ordinal) || ordinals.has(sample.ordinal)) throw 4;
      ordinals.add(sample.ordinal);
      total += sample.size;
      if (!integer(total)) throw 4;
      maximum = Math.max(maximum, sample.size);
      const category = totals[nodes.get(sample.nodeId)];
      category.entries++;
      category.estimatedLiveBytes += sample.size;
    }
    let normalizedSum = 0, normalizedSquares = 0;
    for (const sample of profile.samples) {
      const weight = sample.size / maximum;
      normalizedSum += weight;
      normalizedSquares += weight * weight;
    }
    result.profileComplete = 1;
    result.profileNodeCount = nodes.size;
    result.sampleEntries = profile.samples.length;
    result.estimatedLiveBytes = total;
    result.effectiveWeightCount = maximum === 0 ? 0 :
      normalizedSum * normalizedSum / normalizedSquares;
    result.categories = totals;
  } catch (code) {
    result.errorCode = code === 5 ? 5 : 4;
  } finally {
    // References owned by this reducer are gone before its caller can export.
    profile = null; registry = null;
    nodes.clear(); seen.clear(); ordinals.clear(); stack.length = 0;
    locations?.clear(); locations = null;
  }
  return result;
}
function validAggregate(a) {
  if (!exact(a, aggregateKeys) || a.schema !== 1 || a.row !== 1 || a.window !== 1 ||
      !bit(a.profileComplete) || !bit(a.sessionClosed) || !integer(a.errorCode) || a.errorCode > 8 ||
      a.providerLossKnown !== 0 || a.gcAtCollectionPossible !== 1 || a.provisional !== 1 ||
      !integer(a.reducerDroppedEntries) ||
      !exact(a.categories, ALLOCATION_CATEGORIES)) return false;
  for (const k of ['startRequestMs', 'startAckMs', 'stopRequestMs', 'stopResponseMs', 'reductionMs']) {
    if (a[k] !== null && !duration(a[k])) return false;
  }
  if (a.baseOriginOffsetMs !== null && !finite(a.baseOriginOffsetMs)) return false;
  let count = 0, bytes = 0;
  for (const k of ALLOCATION_CATEGORIES) {
    const c = a.categories[k];
    if (!exact(c, ['entries', 'estimatedLiveBytes'])) return false;
    if (a.profileComplete === 0) {
      if (c.entries !== null || c.estimatedLiveBytes !== null) return false;
    } else {
      if (!integer(c.entries) || !integer(c.estimatedLiveBytes) ||
          (c.entries === 0) !== (c.estimatedLiveBytes === 0) || c.estimatedLiveBytes < c.entries) return false;
      count += c.entries; bytes += c.estimatedLiveBytes;
    }
  }
  if (a.profileComplete === 0) return ['profileNodeCount', 'sampleEntries',
    'estimatedLiveBytes', 'effectiveWeightCount'].every(k => a[k] === null);
  return positive(a.profileNodeCount) && a.profileNodeCount <= 4096 &&
    integer(a.sampleEntries) && a.sampleEntries <= 32768 && integer(a.estimatedLiveBytes) &&
    integer(count) && integer(bytes) && count === a.sampleEntries && bytes === a.estimatedLiveBytes &&
    duration(a.effectiveWeightCount) && a.effectiveWeightCount <= a.sampleEntries + 1e-8;
}
const factKeys = ['streamPairingValid', 'operationExitCode', 'ownedGroupAbsent', 'nativeOom',
  'controllerFailed', 'timedOut', 'earlyTermination', 'tailPresent', 'sinkHealthy', 'cleanupCertain'];
function validFacts(facts) {
  return exact(facts, factKeys) && Number.isSafeInteger(facts.operationExitCode) &&
    facts.operationExitCode >= 0 && factKeys.filter(k => k !== 'operationExitCode').every(k => bit(facts[k]));
}
const coverageKeys = ['baseElapsedMs', 'shieldedEpoch', 'dustEpoch', 'shieldedCompleted',
  'dustCompleted', 'reset', 'errors'];
function covered(rows, offset) {
  if (!finite(offset) || !array(rows, 32768) || rows.length < 8) return false;
  let previous, first, last, shieldedDelta = 0, dustDelta = 0;
  for (const row of rows) {
    if (!exact(row, coverageKeys) || !duration(row.baseElapsedMs) ||
        !coverageKeys.slice(1).every(k => integer(row[k])) || row.reset !== 0 || row.errors !== 0 ||
        row.shieldedEpoch === 0 || row.dustEpoch === 0) return false;
    const time = row.baseElapsedMs + offset;
    if (time < 10000 || time > 30000) return false;
    if (previous) {
      const gap = time - last;
      if (gap <= 0 || gap > 3000 || row.shieldedEpoch !== previous.shieldedEpoch ||
          row.dustEpoch !== previous.dustEpoch || row.shieldedCompleted < previous.shieldedCompleted ||
          row.dustCompleted < previous.dustCompleted) return false;
      shieldedDelta += row.shieldedCompleted - previous.shieldedCompleted;
      dustDelta += row.dustCompleted - previous.dustCompleted;
    } else first = time;
    previous = row; last = time;
  }
  return first - 10000 <= 3000 && 30000 - last <= 3000 && shieldedDelta >= 1 && dustDelta >= 1;
}
function timed(a) {
  const { startRequestMs: sr, startAckMs: sa, stopRequestMs: er, stopResponseMs: ea } = a;
  return [sr, sa, er, ea].every(duration) && sr >= 10000 && sr <= 10250 &&
    sa >= sr && sa <= 10250 && er >= 30000 && er <= 30250 && ea >= er && ea <= 31000 &&
    er - sa >= 19500;
}
/** Numeric mock transport only. The caller must independently validate common
 * four-stream keys, operation exit and whole owned-group facts. This helper does
 * not manufacture that authority, wallet readiness or a population confidence. */
export function qualifyAllocation(aggregate, facts, matchedRows) {
  const result = { schema: 1, qualified: 0, verdictCode: 0, coverageQualified: 0,
    disturbed: 1, streamPairingValid: 0, operationExitCode: null, ownedGroupAbsent: 0,
    candidateShare: null, upperCandidateShare: null };
  try {
    if (!validFacts(facts)) return result;
    result.streamPairingValid = facts.streamPairingValid;
    result.operationExitCode = facts.operationExitCode;
    result.ownedGroupAbsent = facts.ownedGroupAbsent;
    result.disturbed = Number(facts.nativeOom !== 0 || facts.controllerFailed !== 0 ||
      facts.timedOut !== 0 || facts.earlyTermination !== 0 || facts.tailPresent !== 1 ||
      facts.sinkHealthy !== 1 || facts.cleanupCertain !== 1 || facts.ownedGroupAbsent !== 1 ||
      facts.operationExitCode !== 0);
    if (!validAggregate(aggregate)) return result;
    const a = aggregate;
    const coverage = a.profileComplete === 1 && a.sessionClosed === 1 && a.errorCode === 0 &&
      a.reducerDroppedEntries === 0 && timed(a) && a.reductionMs !== null &&
      a.sampleEntries >= 200 && a.effectiveWeightCount >= 100 && a.estimatedLiveBytes > 0 &&
      a.categories.unknown.estimatedLiveBytes / a.estimatedLiveBytes <= 0.05 &&
      facts.streamPairingValid === 1 && covered(matchedRows, a.baseOriginOffsetMs);
    result.coverageQualified = Number(coverage);
    if (!coverage || result.disturbed) return result;
    const maximum = Math.max(...ALLOCATION_CATEGORIES.slice(0, 5).map(k => a.categories[k].estimatedLiveBytes));
    const share = maximum / a.estimatedLiveBytes;
    const upper = (maximum + a.categories.unknown.estimatedLiveBytes) / a.estimatedLiveBytes;
    if (share <= 0.5 && upper > 0.5) return result;
    result.qualified = 1;
    result.verdictCode = share > 0.5 ? 1 : 2;
    result.candidateShare = share;
    result.upperCandidateShare = upper;
  } catch { /* Malformed synthetic inputs produce only a fixed projection. */ }
  return result;
}

/** Injected observer only. It never receives or wraps an SDK operation/result.
 * settle() is a scalar notification from a future outer owner. All failures stay
 * on done, whose promise always resolves; they cannot replace an SDK exception.
 * Injected timer/session/sink methods must be synchronous and nonblocking, like
 * the intended Node interfaces. JS watchdogs cannot interrupt synchronous work. */
export function createAllocationObserver(options = {}) {
  if (options.enabled !== true) return Object.freeze({ settle() {}, done: Promise.resolve(null) });
  const { sessionFactory, now, setTimeout: schedule, clearTimeout: cancel,
    sink, registry, baseOriginOffsetMs } = options;
  let session, origin, last, startTimer, stopTimer, cleanupTimer;
  let closing = false, finished = false, started = false, stopRequested = false;
  let headerWritten = false, cleanupStart;
  let pending = new Set(), timers = new Set(), row = empty(), resolveDone;
  const done = new Promise(resolve => { resolveDone = resolve; });
  const fault = code => { if (row.errorCode === 0) row.errorCode = code; };
  function clear(id) {
    if (id === undefined || !timers.has(id)) return;
    // A throwing cancel leaves ownership uncertain. Keep the ID for bounded
    // cleanup retry or its eventual one-shot callback; never erase the fault.
    try { cancel(id); timers.delete(id); } catch { fault(8); }
  }
  function timer(callback, delay) {
    const id = schedule(() => { timers.delete(id); callback(); }, delay);
    timers.add(id); return id;
  }
  function clock() {
    const value = now();
    if (!duration(value) || (last !== undefined && value < last)) throw 2;
    last = value; return value - origin;
  }
  function publish() {
    if (finished) return;
    finished = true;
    for (const token of pending) token.active = false;
    pending.clear();
    for (const id of [...timers]) clear(id);
    try { session?.disconnect(); row.sessionClosed = session ? 1 : 0; }
    catch { fault(8); row.sessionClosed = 0; }
    session = null;
    if (headerWritten) try { sink.write(copyAggregate(row)); } catch { fault(6); }
    try { sink.close(); } catch { fault(6); }
    // The sink receives its own numeric projection, never the returned object.
    resolveDone(copyAggregate(row));
  }
  function close(code = 0) {
    if (code) fault(code);
    if (closing) return;
    closing = true;
    clear(startTimer); clear(stopTimer);
    for (const token of pending) token.active = false;
    pending.clear();
    for (const id of [...timers]) clear(id);
    // Cleanup/export runs after every response callback has released its raw
    // argument, including malformed-profile and observer-failure branches.
    Promise.resolve().then(() => {
      if (!session) { publish(); return; }
      try {
        cleanupStart = clock();
        cleanupTimer = timer(() => { fault(8); publish(); }, 1000);
        const returned = session.post('HeapProfiler.disable', {}, error => {
          if (finished) return;
          clear(cleanupTimer);
          if (error) fault(8);
          try { if (clock() - cleanupStart > 1000) fault(8); } catch { fault(8); }
          publish();
        });
        if (returned && typeof returned.then === 'function') returned.catch(() => {
          if (!finished) { fault(8); publish(); }
        });
      } catch { fault(8); publish(); }
    });
  }

  function post(method, params, wait, callback) {
    const token = { active: true };
    pending.add(token);
    let watchdog;
    const receive = (error, response) => {
      if (!token.active || closing) { response = null; return; }
      token.active = false; pending.delete(token); clear(watchdog);
      try { callback(error, response); }
      catch { close(3); }
      finally { response = null; }
    };
    try {
      watchdog = timer(() => receive(1, null), wait);
      const returned = session.post(method, params, receive);
      // Synthetic rejection seam; real callback Session.post returns undefined.
      if (returned && typeof returned.then === 'function') returned.catch(() => receive(1, null));
    } catch { receive(1, null); }
  }
  function start() {
    if (closing) return;
    try { row.startRequestMs = clock(); } catch { close(2); return; }
    if (row.startRequestMs < 10000 || row.startRequestMs > 10250) { close(2); return; }
    post('HeapProfiler.startSampling', { samplingInterval: 524288,
      includeObjectsCollectedByMajorGC: false, includeObjectsCollectedByMinorGC: false }, 250,
    error => {
      if (error) { close(3); return; }
      try { row.startAckMs = clock(); } catch { close(2); return; }
      if (row.startAckMs > 10250) { close(2); return; }
      started = true;
    });
  }
  function stop() {
    if (closing || stopRequested) return;
    stopRequested = true;
    if (!started) { close(3); return; }
    try { row.stopRequestMs = clock(); } catch { close(2); return; }
    if (row.stopRequestMs < 30000 || row.stopRequestMs > 30250) { close(2); return; }
    post('HeapProfiler.stopSampling', {}, 1000, (error, response) => {
      if (error) { close(3); return; }
      try {
        row.stopResponseMs = clock();
        if (row.stopResponseMs > 31000) { close(2); return; }
        if (!exact(response, ['profile'])) { close(4); return; }
        let reduced = reduceAllocationProfile(response.profile, registry);
        response = null;
        const reductionEnd = clock();
        const timing = { startRequestMs: row.startRequestMs, startAckMs: row.startAckMs,
          stopRequestMs: row.stopRequestMs, stopResponseMs: row.stopResponseMs,
          baseOriginOffsetMs: row.baseOriginOffsetMs, reductionMs: reductionEnd - row.stopResponseMs };
        // Reduction replaces numeric profile fields, never an earlier observer
        // fault (for example, a watchdog cancellation that threw).
        row = { ...reduced, ...timing, errorCode: row.errorCode || reduced.errorCode };
        reduced = null;
        // Leave the response callback stack before any numeric sink write.
        Promise.resolve().then(() => close());
      } catch { response = null; close(2); }
    });
  }
  try {
    // Admission performs no file access or URL discovery. A later integration
    // must validate five sink paths, source pins and ambient process options.
    registryMap(registry).clear();
    if (!finite(baseOriginOffsetMs)) throw 1;
    row.baseOriginOffsetMs = baseOriginOffsetMs;
    origin = now(); last = origin;
    if (!duration(origin)) throw 2;
    try { sink.write({ ...HEADER }); headerWritten = true; } catch { fault(6); throw 1; }
    session = sessionFactory();
    session.connect();
    startTimer = timer(start, Math.max(0, 10000 - clock()));
    stopTimer = timer(stop, Math.max(0, 30000 - clock()));
    post('HeapProfiler.enable', {}, 1000, error => { if (error) close(1); });
  } catch (code) { close(code === 2 ? 2 : 1); }
  return Object.freeze({
    settle() { if (!finished && !closing) close(row.profileComplete === 1 ? 0 : 7); },
    done,
  });
}
function copyAggregate(row) {
  return { ...row, categories: Object.fromEntries(ALLOCATION_CATEGORIES.map(k =>
    [k, { entries: row.categories[k].entries, estimatedLiveBytes: row.categories[k].estimatedLiveBytes }])) };
}
