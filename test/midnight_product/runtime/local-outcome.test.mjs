// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { RuntimeError } from '../../../runtime/midnight/config.mjs';
import { createOperation, loadOperation, updateOperation } from '../../../runtime/midnight/journal.mjs';
import { runTransaction, reconcileOperation } from '../../../runtime/midnight/transactions.mjs';
import { operationResult } from '../../../runtime/midnight/deploy.mjs';

const meta = { kind: 'call', operationId: 'local-test', networkId: 'preprod', accountId: 'test-account',
  contractAddress: 'a'.repeat(64), packageDigest: 'b'.repeat(64), privateStateId: 'state', expectedStateRevision: 0 };
const txId = 'c'.repeat(64);
async function fixture(t) {
  const stateDirectory = await mkdtemp(join(tmpdir(), 'cabol-local-outcome-'));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const counts = { proofs: 0, sends: 0, watches: 0, commits: 0 };
  const privateStore = { networkId: meta.networkId, accountId: meta.accountId,
    read: async () => ({ revision: 0 }), stageRecovery: async () => {},
    commitOperation: async () => { counts.commits++; return 1; } };
  const callbacks = {
    prepare: async () => ({ transaction: {}, recovery: { nextPrivateState: {} } }),
    prove: async (tx) => { counts.proofs++; return tx; }, balance: async (tx) => tx,
    sign: async (transaction) => ({ transaction, txId, serializedTransaction: Uint8Array.of(1) }),
    submit: async () => { counts.sends++; return txId; },
    watch: async () => { counts.watches++; return { status: 'success', txId }; },
  };
  return { stateDirectory, privateStore, counts, ...callbacks, operation: meta, deadlineEpochMs: Date.now() + 30000 };
}
async function laterProcess(stateDirectory) {
  const { stdout } = await promisify(execFile)(process.execPath,
    ['--import', './test/midnight_product/runtime/test-lock-loader.mjs', '--input-type=module', '-e', `
      import { readFile } from 'node:fs/promises';
      import { transactionStatus, transactionResume } from './runtime/midnight/reconcile.mjs';
      const profile = JSON.parse(await readFile('./test/midnight_product/fixtures/profile-preprod-v1.json'));
      const forbidden = () => { throw Error('provider access on terminal local outcome'); };
      const options = { stateDirectory: process.argv[1], operationId: 'local-test', profile,
        deadlineEpochMs: Date.now()+10000, dependencies: { createPrivateStore: forbidden, createPublicDataProvider: forbidden } };
      const results = [];
      for (let i=0;i<2;i++) results.push(await transactionStatus(options), await transactionResume(options));
      process.stdout.write(JSON.stringify(results));`, stateDirectory],
    { timeout: 20000, env: { CABOL_TEST_LOCK_MODULE: process.env.CABOL_TEST_LOCK_MODULE } });
  return JSON.parse(stdout);
}
for (const [name, error, exitCode] of [
  ['contract rejection', new RuntimeError('REJECT'), 5],
  ['environment failure', new RuntimeError('ENVIRONMENT'), 4],
  ['transport failure', Object.assign(Error('PRIVATE_URL_TOKEN'), { code: 'ECONNRESET' }), 4],
  ['unknown error', Error('PRIVATE_URL_TOKEN'), 4],
  ['local chain-shaped error', new RuntimeError('CHAIN'), 4],
]) test(`${name} remains local across later-process status and repeated resume`, async (t) => {
  const f = await fixture(t);
  await assert.rejects(runTransaction({ ...f, prepare: async () => { throw error; } }), { exitCode });
  const op = await loadOperation({ ...f, operationId: meta.operationId });
  assert.equal(op.phase, 'reconciled'); assert.equal(op.txId, undefined); assert.equal(op.receipt, undefined);
  assert.deepEqual(op.localOutcome, { kind: 'error', code: exitCode === 5 ? 'MIDNIGHT-PRODUCT-REJECT' : 'MIDNIGHT-PRODUCT-ENVIRONMENT' });
  const expected = operationResult({ operation: op });
  assert.equal(expected.exitCode, exitCode);
  for (const result of await laterProcess(f.stateDirectory)) assert.deepEqual(result, expected);
  assert.deepEqual(f.counts, { proofs: 0, sends: 0, watches: 0, commits: 0 });
  assert(!(await readFile(join(f.stateDirectory, 'operations/journal.json'), 'utf8')).includes('PRIVATE_URL_TOKEN'));
  await createOperation({ ...f, operation: { ...meta, operationId: 'retry' } });
});
for (const phase of ['prepared', 'signed']) test(`resume cancels unsent ${phase} idempotently without a chain receipt`, async (t) => {
  const f = await fixture(t);
  await createOperation(f);
  if (phase === 'signed') await updateOperation({ ...f, operationId: meta.operationId, patch: { phase, txId } });
  const op = await reconcileOperation({ ...f, operationId: meta.operationId });
  assert.equal(op.phase, 'reconciled'); assert.equal(op.receipt, undefined);
  assert.deepEqual(op.localOutcome, { kind: 'cancelled' });
  assert.equal(operationResult({ operation: op }).exitCode, 4);
  for (const result of await laterProcess(f.stateDirectory)) assert.deepEqual(result, operationResult({ operation: op }));
  assert.deepEqual(f.counts, { proofs: 0, sends: 0, watches: 0, commits: 0 });
  await createOperation({ ...f, operation: { ...meta, operationId: 'retry' } });
});
for (const status of ['failure', 'success']) test(`observed chain ${status} retains definitive outcome`, async (t) => {
  const f = await fixture(t);
  const op = await runTransaction({ ...f, watch: async () => { f.counts.watches++; return { status, txId }; } });
  assert.equal(op.localOutcome, undefined); assert.equal(op.receipt.txId, txId);
  const result = operationResult({ operation: op });
  assert.equal(result.exitCode, status === 'failure' ? 6 : 0);
  for (const later of await laterProcess(f.stateDirectory)) assert.deepEqual(later, result);
  assert.deepEqual(f.counts, { proofs: 1, sends: 1, watches: 1, commits: status === 'success' ? 1 : 0 });
});
test('legacy failure without observed transaction identity is not asserted to be on-chain', () => {
  for (const opId of [undefined, txId]) {
    const op = { ...meta, phase: 'reconciled', txId: opId, receipt: { status: 'failure' } };
    assert.equal(operationResult({ operation: op }).exitCode, 4);
  }
  assert.equal(operationResult({ operation: { ...meta, phase: 'reconciled', txId,
    receipt: { status: 'failure', txId } } }).exitCode, 6);
});
test('pre-send balance failure releases staged operation and does not commit or send', async (t) => {
  const f = await fixture(t);
  await assert.rejects(runTransaction({ ...f, balance: async () => { throw Error('PRIVATE_BALANCE'); } }), { exitCode: 4 });
  const op = await loadOperation({ ...f, operationId: meta.operationId });
  assert.equal(op.receipt, undefined); assert.equal(operationResult({ operation: op }).exitCode, 4);
  assert.deepEqual(f.counts, { proofs: 1, sends: 0, watches: 0, commits: 0 });
  await createOperation({ ...f, operation: { ...meta, operationId: 'retry' } });
});
test('revision conflict remains revision conflict across resume without submission', async (t) => {
  const f = await fixture(t); f.privateStore.read = async () => ({ revision: 1 });
  await assert.rejects(runTransaction(f), { code: 'MIDNIGHT-PRODUCT-REVISION', exitCode: 7 });
  const op = await loadOperation({ ...f, operationId: meta.operationId });
  assert.equal(op.localOutcome.code, 'MIDNIGHT-PRODUCT-REVISION');
  for (const result of await laterProcess(f.stateDirectory)) {
    assert.equal(result.exitCode, 7); assert.equal(result.localOutcome.code, 'MIDNIGHT-PRODUCT-REVISION');
  }
  assert.deepEqual(f.counts, { proofs: 0, sends: 0, watches: 0, commits: 0 });
});
test('local provenance is allowlisted and cannot mutate into chain failure', async (t) => {
  const f = await fixture(t); await createOperation(f);
  const patch = (value) => updateOperation({ ...f, operationId: meta.operationId, patch: value });
  await assert.rejects(patch({ phase: 'reconciled' }), { exitCode: 2 });
  for (const localOutcome of [{ kind: 'error', code: 'MIDNIGHT-PRODUCT-CHAIN' },
    { kind: 'error', code: 'PRIVATE' }, { kind: 'PRIVATE' }])
    await assert.rejects(patch({ phase: 'reconciled', localOutcome }), { exitCode: 2 });
  const op = await patch({ phase: 'reconciled', localOutcome: { kind: 'error', code: 'MIDNIGHT-PRODUCT-REJECT', message: 'PRIVATE' } });
  assert.deepEqual(op.localOutcome, { kind: 'error', code: 'MIDNIGHT-PRODUCT-REJECT' });
  await assert.rejects(patch({ receipt: { status: 'failure', txId } }), { exitCode: 2 });
  await assert.rejects(patch({ localOutcome: { kind: 'cancelled' } }), { exitCode: 2 });
});
test('post-send uncertainty cannot be replaced with a local outcome or resubmitted', async (t) => {
  const f = await fixture(t);
  const op = await runTransaction({ ...f, submit: async () => { f.counts.sends++; throw Error('PRIVATE_LOST_ACK'); } });
  assert.equal(op.phase, 'unknown'); assert.equal(op.localOutcome, undefined);
  await assert.rejects(updateOperation({ ...f, operationId: meta.operationId,
    patch: { phase: 'reconciled', localOutcome: { kind: 'cancelled' } } }), { exitCode: 2 });
  await assert.rejects(createOperation({ ...f, operation: { ...meta, operationId: 'retry' } }), { exitCode: 7 });
  for (let i = 0; i < 2; i++) {
    const observed = await reconcileOperation({ ...f, operationId: meta.operationId,
      watch: async () => ({ status: 'partial', txId }) });
    assert.equal(observed.phase, 'unknown'); assert.equal(operationResult({ operation: observed }).exitCode, 7);
  }
  assert.equal(f.counts.sends, 1); assert.equal(f.counts.commits, 0);
});
