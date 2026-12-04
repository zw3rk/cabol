// Focused lifecycle controls for scripts/test/midnight_devnet_wallet_ready.mjs.
// No SDK, wallet, proof, balance, sign, submit, sync, network, or secret is
// touched here: these are real hanging-dependency, signal, readiness, and
// report-serialization controls against the helper's exported pure seams.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  applyReportWriteFailure,
  assertNotAborted,
  computeOverallMs,
  decodeBech32Address,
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

test('decodeBech32Address reads the pinned SDK MidnightBech32m shape', () => {
  // Pinned wallet-sdk-unshielded-wallet 2.1.0 returns an object with
  // .asString(), never a bare string (dist/KeyStore.js, G4/R7 harnesses).
  const address = 'bech32-test-address-0001';
  assert.equal(decodeBech32Address({ asString: () => address }), address);
  assert.equal(decodeBech32Address(address), address);
});

test('decodeBech32Address rejects non-address shapes', () => {
  assert.throws(() => decodeBech32Address(null), /environment/);
  assert.throws(() => decodeBech32Address(undefined), /environment/);
  assert.throws(() => decodeBech32Address(42), /environment/);
  assert.throws(() => decodeBech32Address({}), /environment/);
  assert.throws(() => decodeBech32Address({ asString: 'not-a-function' }), /environment/);
  assert.throws(() => decodeBech32Address({ asString: () => '' }), /environment/);
  assert.throws(() => decodeBech32Address({ asString: () => 7 }), /environment/);
  assert.throws(() => decodeBech32Address(''), /environment/);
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

// Refusal controls below spawn the helper with invalid placement only. Each
// case refuses (exit 2, INPUT) before any seed read, wallet start, sync, or
// network use. They assert the refusal neither creates files in a rejected
// checkout nor truncates pre-existing user files.
const HELPER_PATH = join(dirname(fileURLToPath(import.meta.url)), 'midnight_devnet_wallet_ready.mjs');
const CHECKOUT_ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

function runHelper(args) {
  return new Promise((resolve) => {
    execFile(process.execPath, [HELPER_PATH, ...args],
      { env: { PATH: '/usr/bin:/bin' }, timeout: 60000 },
      (error, stdout, stderr) => resolve({ error, stdout, stderr }));
  });
}

const helperArgs = (privateDir, reportPath) => [
  '--runtime-root', '/nonexistent-rt',
  '--profile', '/nonexistent.json',
  '--private-dir', privateDir,
  '--report', reportPath,
];

function assertInputRefusal({ error, stdout }) {
  assert.equal(error?.code, 2);
  const report = JSON.parse(stdout.trim());
  assert.equal(report.ok, false);
  assert.equal(report.code, 'MIDNIGHT-PRODUCT-INPUT');
  assert.equal(report.nightUnshielded, null);
  assert.equal(report.dustBalance, null);
}

test('refusal creates no file in a rejected checkout', async () => {
  const privateDir = join(CHECKOUT_ROOT, 'build', `refused-${process.pid}`);
  const reportPath = join(privateDir, 'readiness.json');
  assert.equal(existsSync(privateDir), false);
  assertInputRefusal(await runHelper(helperArgs(privateDir, reportPath)));
  assert.equal(existsSync(privateDir), false);
  assert.equal(existsSync(reportPath), false);
});

test('refusal never truncates pre-existing user files', async () => {
  const privateDir = mkdtempSync(join(tmpdir(), 'cabol-readiness-refuse-'));
  const reportPath = join(privateDir, 'readiness.json');
  const profilePath = join(privateDir, 'profile.json');
  writeFileSync(reportPath, 'SENTINEL-DO-NOT-TOUCH-v1', { mode: 0o600 });
  writeFileSync(profilePath, '{"networkId":"devnet"}', { mode: 0o600 });
  assertInputRefusal(await runHelper(helperArgs(privateDir, reportPath)));
  assert.equal(readFileSync(reportPath, 'utf8'), 'SENTINEL-DO-NOT-TOUCH-v1');
  assert.equal(readFileSync(profilePath, 'utf8'), '{"networkId":"devnet"}');
  assert.deepEqual(readdirSync(privateDir).sort(), ['profile.json', 'readiness.json']);
  rmSync(privateDir, { recursive: true, force: true });
});

test('report path outside the private dir refuses without writing', async () => {
  const privateDir = mkdtempSync(join(tmpdir(), 'cabol-readiness-refuse-'));
  const reportPath = join(tmpdir(), `cabol-readiness-outside-${process.pid}-${Date.now()}.json`);
  assert.equal(existsSync(reportPath), false);
  assertInputRefusal(await runHelper(helperArgs(privateDir, reportPath)));
  assert.equal(existsSync(reportPath), false);
  rmSync(privateDir, { recursive: true, force: true });
});
