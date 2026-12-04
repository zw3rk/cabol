// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { SOURCE_PINS, PINNED_RUNTIME, transformSource } from '../../../scripts/test/midnight_wallet_pipeline_metrics.mjs';

// Execute the entire original mapEffect callback, including all argument
// evaluation, with controlled dependencies. Never import an SDK module.
for (const id of [1, 2]) test(`lane ${id}: whole callback retains factory/getter/conversion order and identity`, () => {
  const original = readFileSync(`${PINNED_RUNTIME}/share/cabol/midnight/node_modules/${SOURCE_PINS[id].path}`, 'utf8');
  const schema = {}, payload = {}, value = { _tag: 'Right' };
  const errors = Object.fromEntries(['factory-getter', 'factory', 'getter', 'decode', 'mapLeft', 'conversion-getter', 'conversion'].map(k => [k, new Error(k)]));
  for (const faults of [[], ['factory-getter'], ['factory'], ['getter'], ['decode'], ['mapLeft'], ['conversion-getter'], ['conversion'], ['factory-getter', 'getter'], ['factory', 'getter'], ['factory', 'mapLeft'], ['decode', 'mapLeft'], ['decode', 'conversion-getter']]) {
    const outcomes = [];
    for (const source of [original, transformSource(id, original)]) {
      const trace = [], receivers = [], probes = []; let clock = 0;
      const step = name => { trace.push(name); clock += name === 'factory' ? 11 : name === 'decode' ? 7 : 0; if (faults.includes(name)) throw errors[name]; };
      const Schema = { get decodeUnknownEither() { step('factory-getter'); return function(arg) {
        assert.equal(this, Schema); assert.equal(arguments.length, 1); assert.equal(arg, schema); step('factory');
        return function(input) { 'use strict'; receivers.push(this); assert.equal(arguments.length, 1); assert.equal(input, payload); step('decode'); return value; };
      }; } };
      const Either = { isRight: result => { assert.equal(result, value); return true; },
        mapLeft() { assert.equal(this, Either); step('mapLeft'); return result => { assert.equal(result, value); trace.push('mapLeft.apply'); return result; }; } };
      const EitherOps = { get toEffect() { step('conversion-getter'); return result => { assert.equal(result, value); step('conversion'); return result; }; } };
      const start = source.indexOf('(subscription) => pipe(');
      const end = source.indexOf('EitherOps.toEffect)', start) + 'EitherOps.toEffect)'.length;
      assert.ok(start > 0 && end > start);
      const callback = new Function('Schema', 'Either', 'EventsSyncUpdateFromPayload', 'SyncEventsUpdateSchema', 'EitherOps', 'SyncWalletError', 'pipe', 'pipelineObserve', 'performance',
        '"use strict"; return ' + source.slice(start, end))(
        Schema, Either, schema, schema, EitherOps, Error, (input, ...fns) => fns.reduce((v, fn) => fn(v), input), (...args) => probes.push(args), { now: () => clock });
      const subscription = { get zswapLedgerEvents() { step('getter'); return payload; }, get dustLedgerEvents() { step('getter'); return payload; } };
      let result, error;
      try { result = callback(subscription); } catch (e) { error = e; }
      outcomes.push({ trace, receivers, result, error });
      if (source !== original && trace.includes('decode')) {
        const finished = probes.filter(([op]) => op === 4);
        assert.equal(finished.length, 1); assert.equal(finished[0][3], 7, 'factory setup must be outside decode timing');
      }
    }
    assert.deepEqual(outcomes[1].trace, outcomes[0].trace, JSON.stringify(faults));
    assert.deepEqual(outcomes[1].receivers, outcomes[0].receivers);
    assert.ok(outcomes[1].receivers.every(receiver => receiver === undefined));
    assert.equal(outcomes[1].result, outcomes[0].result);
    assert.equal(outcomes[1].error, outcomes[0].error);
    if (!faults.length) assert.equal(outcomes[1].result, value);
  }
});
