// Focused lifecycle controls for scripts/test/midnight_devnet_wallet_ready.mjs.
// No SDK, wallet, proof, balance, sign, submit, sync, network, or secret is
// touched here: these are real hanging-dependency, signal, readiness, and
// report-serialization controls against the helper's exported pure seams.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  applyReportWriteFailure,
  assertNotAborted,
  computeOverallMs,
  isReady,
  withTimeout,
} from './midnight_devnet_wallet_ready.mjs';

test('withTimeout resolves a fast dependency', async () => {
  assert.equal(await withTimeout(Promise.resolve(7), 1000, 'pending'), 7);
});

test('withTimeout bounds a real hanging dependency', async () => {
  const hanging = new Promise(() => {});
  const start = Date.now();
  await assert.rejects(() => withTimeout(hanging, 50, 'pending'), /pending/);
  assert.ok(Date.now() - start < 2000, 'hanging dependency must reject near the deadline');
});

test('withTimeout preserves the caller safe class', async () => {
  const hanging = new Promise(() => {});
  await assert.rejects(() => withTimeout(hanging, 20, 'environment'), /environment/);
  await assert.rejects(() => withTimeout(hanging, 20, 'aborted'), /aborted/);
});

test('assertNotAborted blocks transaction initiation after a signal', () => {
  assert.doesNotThrow(() => assertNotAborted({ signalAborted: false, signal: { aborted: false } }));
  assert.throws(() => assertNotAborted({ signalAborted: true, signal: { aborted: false } }), /aborted/);
  assert.throws(() => assertNotAborted({ signalAborted: false, signal: { aborted: true } }), /aborted/);
  // Register gate shape: the abort check runs before any signing/submission.
  let initiated = false;
  const registerIfAllowed = (flags) => {
    assertNotAborted(flags);
    initiated = true;
  };
  assert.throws(() => registerIfAllowed({ signalAborted: true, signal: { aborted: false } }), /aborted/);
  assert.equal(initiated, false);
});

test('isReady requires positive spendable dustBalance as well as coins', () => {
  const positive = {
    synced: true,
    nightUnshielded: '250000000000000',
    nightShielded: '250000000000000',
    dustCoins: 5,
    dustBalance: '1250000000000000000000000',
    signalAborted: false,
  };
  assert.equal(isReady(positive), true);
  assert.equal(isReady({ ...positive, dustCoins: 0 }), false);
  assert.equal(isReady({ ...positive, dustBalance: '0' }), false);
  assert.equal(isReady({ ...positive, dustBalance: null }), false);
  assert.equal(isReady({ ...positive, synced: false }), false);
  assert.equal(isReady({ ...positive, signalAborted: true }), false);
});

test('report write failure is applied before stdout serialization', () => {
  const report = { ok: true, code: 'READY' };
  const exitCode = applyReportWriteFailure(report);
  assert.equal(exitCode, 1);
  const line = JSON.stringify(report);
  assert.match(line, /"ok":false/);
  assert.match(line, /MIDNIGHT-PRODUCT-ENVIRONMENT/);
  assert.doesNotMatch(line, /"ok":true/);
});

test('report write failure preserves INPUT class', () => {
  const report = { ok: false, code: 'MIDNIGHT-PRODUCT-INPUT' };
  assert.equal(applyReportWriteFailure(report), 2);
  assert.equal(report.code, 'MIDNIGHT-PRODUCT-INPUT');
});

test('computeOverallMs bounds standalone lifetime', () => {
  assert.equal(computeOverallMs({ syncSeconds: 600, dustSeconds: 180 }), 960000);
  assert.ok(computeOverallMs({ syncSeconds: 1800, dustSeconds: 1800 }) <= 2147483647);
});
