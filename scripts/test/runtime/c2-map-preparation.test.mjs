// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { mapAbsencePreparationContext } from '../../../runtime/midnight/call.mjs';
import { MAP_CAPABILITY_ID, MAP_RMW_CAPABILITY_ID,
  MAP_GUARDED_RMW_CAPABILITY_ID, MAP_GUARDED_TRANSFER_CAPABILITY_ID,
  MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID } from '../../../runtime/midnight/map-capability.mjs';

const entry = { compactName: 'credit' };
const ledger = { storage: 'ledger', compactType: 'Map<Bytes<32>, Uint<64>>',
  mapBoundary: { key: { exactByteLength: 32 }, value: { compactType: 'Uint<64>' } } };
const loaded = (id, queryShape) => ({ mapCapability: {
  id, cell: 0, keyWidth: 32, valueWidth: 8,
  circuits: [{ compactName: 'credit', queryShape }],
}, abi: { entries: [entry], storage: [ledger] } });

test('C2 prepares missing-key rejection context only for selected read/credit/debit', () => {
  for (const shape of ['present-read', 'credit-present-read', 'debit-present-read']) {
    assert.deepEqual(mapAbsencePreparationContext({ loaded: loaded(MAP_RMW_CAPABILITY_ID, shape), entry }), {
      kind: 'c2-map-absence-read', capabilityId: MAP_RMW_CAPABILITY_ID,
      cell: 0, keyWidth: 32, valueWidth: 8, compactName: 'credit', queryShape: shape,
    });
  }
  for (const shape of ['insert-present-read', 'unknown']) {
    assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_RMW_CAPABILITY_ID, shape), entry }), null);
  }
  assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_CAPABILITY_ID, 'credit-present-read'), entry }), null);
  assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_RMW_CAPABILITY_ID, 'credit-present-read'),
    entry: { compactName: 'credit' } }), null);
});

test('C1 missing-key preparation context stays exact', () => {
  assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_CAPABILITY_ID, 'present-read'), entry })?.kind,
    'c1-map-absence-read');
  assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_CAPABILITY_ID, 'insert-present-read'), entry }), null);
});

test('C3 preparation context binds only a selected guarded update or read', () => {
  for (const shape of ['present-read', 'guarded-credit-present-read',
      'guarded-debit-present-read']) {
    assert.deepEqual(mapAbsencePreparationContext({ loaded: loaded(MAP_GUARDED_RMW_CAPABILITY_ID, shape), entry }), {
      kind: 'c3-map-absence-read', capabilityId: MAP_GUARDED_RMW_CAPABILITY_ID,
      cell: 0, keyWidth: 32, valueWidth: 8, compactName: 'credit', queryShape: shape,
    });
  }
  for (const shape of ['insert-present-read', 'credit-present-read', 'unknown']) {
    assert.equal(mapAbsencePreparationContext({ loaded: loaded(MAP_GUARDED_RMW_CAPABILITY_ID, shape), entry }), null);
  }
});

test('guarded C4 and C5 preparation contexts preserve their transfer identities', () => {
  const c7 = loaded(MAP_GUARDED_TRANSFER_CAPABILITY_ID, 'guarded-transfer-present-read');
  assert.deepEqual(mapAbsencePreparationContext({ loaded: c7, entry }), {
    kind: 'c7-map-absence-read', capabilityId: MAP_GUARDED_TRANSFER_CAPABILITY_ID,
    cell: 0, keyWidth: 32, valueWidth: 8, compactName: 'credit',
    queryShape: 'guarded-transfer-present-read',
  });
  assert.equal(mapAbsencePreparationContext({
    loaded: loaded(MAP_GUARDED_TRANSFER_CAPABILITY_ID, 'debit-present-read'), entry,
  }), null);

  const secondLedger = { ...ledger, sourceName: 'RESERVES', compactName: 'reserves' };
  const c8 = { mapCapability: {
    id: MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID, cells: [0, 1],
    keyWidth: 32, valueWidth: 8,
    circuits: [{ compactName: 'credit', queryShape: 'guarded-cross-cell-transfer-present-read' }],
  }, abi: { entries: [entry], storage: [ledger, secondLedger] } };
  assert.deepEqual(mapAbsencePreparationContext({ loaded: c8, entry }), {
    kind: 'c8-map-absence-read', capabilityId: MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID,
    cells: [0, 1], keyWidth: 32, valueWidth: 8, compactName: 'credit',
    queryShape: 'guarded-cross-cell-transfer-present-read',
  });
  for (const queryShape of ['cell0-present-read', 'cell1-present-read']) {
    c8.mapCapability.circuits = [{ compactName: 'credit', queryShape }];
    assert.deepEqual(mapAbsencePreparationContext({ loaded: c8, entry }), {
      kind: 'c8-map-absence-read', capabilityId: MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID,
      cell: queryShape === 'cell0-present-read' ? 0 : 1,
      keyWidth: 32, valueWidth: 8, compactName: 'credit', queryShape,
    });
  }
  c8.mapCapability.cells = [0, 2];
  assert.equal(mapAbsencePreparationContext({ loaded: c8, entry }), null);
});
