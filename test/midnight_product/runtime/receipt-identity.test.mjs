// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// 0.9.2 R2 receipt identity (runtime/midnight/transactions.mjs): a terminal
// receipt must name this operation's transaction — directly via txId or
// through a multi-identifier acknowledgement whose identifiers[] contains
// it — on BOTH the success and failure branches. A missing or mismatched
// identity never commits local state; the operation stays "unknown".
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { runTransaction, classifyFinalized } from '../../../runtime/midnight/transactions.mjs';

const meta = { kind: 'call', operationId: 'receipt-identity', networkId: 'preprod', accountId: 'test-account',
  contractAddress: 'a'.repeat(64), packageDigest: 'b'.repeat(64), privateStateId: 'state', expectedStateRevision: 0 };
const txId = 'c'.repeat(64);
const otherId = 'e'.repeat(64);
async function fixture(t) {
  const stateDirectory = await mkdtemp(join(tmpdir(), 'cabol-receipt-identity-'));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const counts = { commits: 0 };
  const privateStore = { networkId: meta.networkId, accountId: meta.accountId,
    read: async () => ({ revision: 0 }), stageRecovery: async () => {},
    commitOperation: async () => { counts.commits++; return 1; } };
  return { stateDirectory, privateStore, counts, operation: meta,
    deadlineEpochMs: Date.now() + 30000,
    prepare: async () => ({ transaction: {}, recovery: { nextPrivateState: {} } }),
    prove: async (tx) => tx, balance: async (tx) => tx,
    sign: async (transaction) => ({ transaction, txId, serializedTransaction: Uint8Array.of(1) }),
    submit: async () => txId };
}
for (const status of ['success', 'failure'])
  test(`mismatched receipt txId on ${status} branch stays unknown and never commits`, async (t) => {
    const f = await fixture(t);
    const op = await runTransaction({ ...f, watch: async () => ({ status, txId: otherId }) });
    assert.equal(op.phase, 'unknown');
    assert.equal(op.txId, txId);
    assert.equal(f.counts.commits, 0);
  });
for (const status of ['success', 'failure'])
  test(`missing receipt identity on ${status} branch stays unknown and never commits`, async (t) => {
    const f = await fixture(t);
    const op = await runTransaction({ ...f, watch: async () => ({ status }) });
    assert.equal(op.phase, 'unknown');
    assert.equal(f.counts.commits, 0);
  });
test('identifiers[] containing the operation txId matches on the success branch and commits', async (t) => {
  const f = await fixture(t);
  const op = await runTransaction({ ...f,
    watch: async () => ({ status: 'success', identifiers: [otherId, txId] }) });
  assert.equal(op.phase, 'reconciled');
  assert.equal(op.receipt.txId, txId);
  assert.equal(f.counts.commits, 1);
});
test('identifiers[] containing the operation txId matches on the failure branch without committing', async (t) => {
  const f = await fixture(t);
  const op = await runTransaction({ ...f,
    watch: async () => ({ status: 'failure', identifiers: [txId, otherId] }) });
  assert.equal(op.phase, 'reconciled');
  assert.equal(op.receipt.txId, txId);
  assert.equal(f.counts.commits, 0);
});
test('identifiers[] without the operation txId stays unknown on both branches', async (t) => {
  for (const status of ['success', 'failure']) {
    const f = await fixture(t);
    const op = await runTransaction({ ...f,
      watch: async () => ({ status, identifiers: [otherId] }) });
    assert.equal(op.phase, 'unknown');
    assert.equal(f.counts.commits, 0);
  }
});
test('exact txId matches on the success branch and commits', async (t) => {
  const f = await fixture(t);
  const op = await runTransaction({ ...f, watch: async () => ({ status: 'success', txId }) });
  assert.equal(op.phase, 'reconciled');
  assert.equal(op.receipt.txId, txId);
  assert.equal(f.counts.commits, 1);
});
test('classifyFinalized carries string identifiers[] through for the identity match', () => {
  const receipt = classifyFinalized({ data: { status: 'SucceedEntirely', txId: otherId,
    identifiers: [otherId, txId] } });
  assert.deepEqual(receipt.identifiers, [otherId, txId]);
  const dropped = classifyFinalized({ data: { status: 'SucceedEntirely', txId,
    identifiers: [txId, 7] } });
  assert.equal(dropped.identifiers, undefined);
});
