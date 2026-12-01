// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Focused C1 map capability/shape controls: opt-in, ABI storage, exec query
// shapes, manifest agreement and loader gating. No SDK, network or witnesses.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, mkdir, writeFile, rm, realpath } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { loadAbi } from '../../../runtime/midnight/abi.mjs';
import { loadCheckedContract } from '../../../runtime/midnight/loader.mjs';
import {
  MAP_CAPABILITY_ID,
  MAP_RMW_CAPABILITY_ID,
  MAP_GUARDED_RMW_CAPABILITY_ID,
  MAP_GUARDED_TRANSFER_CAPABILITY_ID,
  MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID,
  assertManifestCapability,
  deriveMapCapability,
  mapReadsOptIn,
} from '../../../runtime/midnight/map-capability.mjs';

const ON = { CABOL_MIDNIGHT_MAP_READS: '1' };
const OFF = {};

const keyArg = () => ({ sourceName: 'ACCOUNT-KEY', compactName: 'account_key',
  storage: 'linkage', groupPath: [], compactType: 'Bytes<32>', picture: 'X(32)',
  usage: 'OCTET-VECTOR', exactByteLength: 32, boundaryKind: 'bytes',
  byteLengthPolicy: 'exact', minimumInteger: null, fieldPayloadRequired: false,
  vectorElementType: null, vectorElementKind: null, mapOf: null, mapBoundary: null });
const valArg = () => ({ sourceName: 'NEW-BALANCE', compactName: 'new_balance',
  storage: 'linkage', groupPath: [], compactType: 'Uint<64>', picture: '9',
  usage: null, exactByteLength: null, boundaryKind: 'uint', byteLengthPolicy: null,
  minimumInteger: 0, fieldPayloadRequired: false, vectorElementType: null,
  vectorElementKind: null, mapOf: null, mapBoundary: null });
const mapRow = () => ({ sourceName: 'BALANCES', compactName: 'balances',
  storage: 'ledger', groupPath: [], compactType: 'Map<Bytes<32>, Uint<64>>',
  picture: null, usage: null, exactByteLength: null, boundaryKind: 'map',
  byteLengthPolicy: null, minimumInteger: null, fieldPayloadRequired: false,
  vectorElementType: null, vectorElementKind: null,
  mapOf: { key_type: 'BYTESTRING', value_type: 'INTEGER' },
  mapBoundary: {
    key: { mapType: 'BYTESTRING', compactType: 'Bytes<32>', exactByteLength: 32,
      boundaryKind: 'bytes', byteLengthPolicy: 'exact', minimumInteger: null,
      fieldPayloadRequired: false, vectorElementType: null, vectorElementKind: null },
    value: { mapType: 'INTEGER', compactType: 'Uint<64>', exactByteLength: null,
      boundaryKind: 'uint', byteLengthPolicy: null, minimumInteger: 0,
      fieldPayloadRequired: false, vectorElementType: null, vectorElementKind: null },
  } });
const abiDoc = ({ storage, entries }) => ({ format: 'cabol-midnight-abi',
  version: 1, abiSchemaVersion: 3, contract: 'FIX',
  declarationAbi: { version: 3, entries, witnessCallbacks: [], storage } });

const DESCRIPTORS = [
  { id: 'd0', kind: 'bytes', compactType: 'Bytes<32>', length: 32 },
  { id: 'd1', kind: 'uint', compactType: 'Uint<64>', bits: 64, max: '18446744073709551615' },
  { id: 'd2', kind: 'map', compactType: 'Map<Bytes<32>, Uint<64>>',
    key: { descriptor: 'd0', compactType: 'Bytes<32>' },
    value: { descriptor: 'd1', compactType: 'Uint<64>' } },
  { id: 'dcell', kind: 'uint', compactType: 'Uint<8>', bits: 8, max: '255',
    synthetic: true, note: 'cell-index encoding (compactc _descriptor_9)' },
];
const CELLS = [{ index: 0, name: 'BALANCES', compactName: 'balances',
  descriptor: 'd2', initial: { kind: 'map-initial' } }];

const presentRead = (compactName) => ({
  sourceName: 'READ', compactName, returnType: 'Uint<64>', returnDescriptor: 'd1',
  publicInputs: [{ name: 'ACCOUNT-KEY', compactName: 'account_key',
    descriptor: 'd0', wire: 'wire-0001', order: 0 }],
  wires: [
    { id: 'wire-0001', type: 'Bytes<32>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'account_key', descriptor: 'd0' },
    { id: 'wire-0002', type: 'Map<Bytes<32>, Uint<64>>', role: 'ledger',
      storage: 'ledger', constant: null, name: 'balances', descriptor: 'd2' },
    { id: 'wire-0003', type: 'Bytes<32>', role: null, storage: null,
      constant: null, descriptor: 'd0' },
    { id: 'wire-0004', type: 'Uint<64>', role: null, storage: null,
      constant: null, descriptor: 'd1' },
    { id: 'wire-0005', type: 'Map<Bytes<32>, Uint<64>>', role: null,
      storage: null, constant: null, descriptor: 'd2' },
  ],
  body: [
    { step: 'eval', into: 'wire-0005', expr: { kind: 'reference', wire: 'wire-0002' } },
    { step: 'eval', into: 'wire-0003', expr: { kind: 'reference', wire: 'wire-0001' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0003', into: 'wire-0004' },
    { step: 'return', wire: 'wire-0004', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ],
  transcriptOrder: [
    { seq: 0, kind: 'input', wire: 'wire-0001', descriptor: 'd0' },
    { seq: 1, kind: 'query-map-read', cell: 0, stepIndex: 'body[2]' },
    { seq: 2, kind: 'return', stepIndex: 'body[3]' },
  ],
  status: 'ready', unavailable: null,
});

const insertPresentRead = (compactName) => ({
  sourceName: 'WRITE', compactName, returnType: 'Uint<64>', returnDescriptor: 'd1',
  publicInputs: [
    { name: 'ACCOUNT-KEY', compactName: 'account_key', descriptor: 'd0', wire: 'wire-0001', order: 0 },
    { name: 'NEW-BALANCE', compactName: 'new_balance', descriptor: 'd1', wire: 'wire-0002', order: 1 },
  ],
  wires: [
    { id: 'wire-0001', type: 'Bytes<32>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'account_key', descriptor: 'd0' },
    { id: 'wire-0002', type: 'Uint<64>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'new_balance', descriptor: 'd1' },
    { id: 'wire-0003', type: 'Map<Bytes<32>, Uint<64>>', role: 'ledger',
      storage: 'ledger', constant: null, name: 'balances', descriptor: 'd2' },
    { id: 'wire-0004', type: 'Bytes<32>', role: null, storage: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0005', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0006', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0007', type: 'Map<Bytes<32>, Uint<64>>', role: null, storage: null,
      constant: null, descriptor: 'd2' },
  ],
  body: [
    { step: 'eval', into: 'wire-0004', expr: { kind: 'reference', wire: 'wire-0001' } },
    { step: 'eval', into: 'wire-0005', expr: { kind: 'reference', wire: 'wire-0002' } },
    { step: 'query-map-insert', cell: 0, descriptor: 'd2', keyWire: 'wire-0004',
      valueWire: 'wire-0005', mapWrite: { operation: 'insert', readModifyWrite: false }, disclosure: true },
    { step: 'eval', into: 'wire-0007', expr: { kind: 'reference', wire: 'wire-0003' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0004', into: 'wire-0006' },
    { step: 'return', wire: 'wire-0006', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ],
  transcriptOrder: [
    { seq: 0, kind: 'input', wire: 'wire-0001', descriptor: 'd0' },
    { seq: 1, kind: 'input', wire: 'wire-0002', descriptor: 'd1' },
    { seq: 2, kind: 'query-map-insert', cell: 0, stepIndex: 'body[2]' },
    { seq: 3, kind: 'query-map-read', cell: 0, stepIndex: 'body[4]' },
    { seq: 4, kind: 'return', stepIndex: 'body[5]' },
  ],
  status: 'ready', unavailable: null,
});

// Generic emitted names prove graph identity decides, never fixture names.
const validAbi = () => abiDoc({ storage: [mapRow(), keyArg(), valArg()], entries: [
  { sourceName: 'WRITE', compactName: 'alpha_write', returnType: 'Uint<64>', publicArgs: [keyArg(), valArg()] },
  { sourceName: 'READ', compactName: 'beta_read', returnType: 'Uint<64>', publicArgs: [keyArg()] },
] });
const validExec = () => ({ format: 'cabol-midnight-exec-ir', execIrVersion: 1,
  target: 'MIDNIGHT-ZKIR-V1', contract: 'FIX', compactContract: 'fix', status: 'ready',
  descriptors: structuredClone(DESCRIPTORS), cells: structuredClone(CELLS),
  circuits: [insertPresentRead('alpha_write'), presentRead('beta_read')] });

const rmwCircuit = (operation = 'add') => {
  const circuit = insertPresentRead('alpha_write');
  circuit.wires.push(
    { id: 'wire-0008', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0009', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' });
  circuit.body = [
    { step: 'eval', into: 'wire-0004', expr: { kind: 'reference', wire: 'wire-0001' } },
    { step: 'eval', into: 'wire-0005', expr: { kind: 'reference', wire: 'wire-0002' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0004', into: 'wire-0008' },
    { step: 'eval', into: 'wire-0009', expr: { kind: 'binary-op', operatorKind: operation,
      left: { wire: 'wire-0008' }, right: { wire: 'wire-0005' } } },
    { step: 'query-map-insert', cell: 0, descriptor: 'd2', keyWire: 'wire-0004',
      valueWire: 'wire-0009', mapWrite: { operation, sourceOperation: operation,
        operationSemantics: 'read-modify-write', readModifyWrite: true,
        readModifyOperator: operation === 'add' ? '+' : '-' }, disclosure: true },
    { step: 'eval', into: 'wire-0007', expr: { kind: 'reference', wire: 'wire-0003' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0004', into: 'wire-0006' },
    { step: 'return', wire: 'wire-0006', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ];
  circuit.transcriptOrder = [
    { seq: 0, kind: 'input', wire: 'wire-0001', descriptor: 'd0' },
    { seq: 1, kind: 'input', wire: 'wire-0002', descriptor: 'd1' },
    { seq: 2, kind: 'query-map-read', cell: 0, stepIndex: 'body[2]' },
    { seq: 3, kind: 'query-map-insert', cell: 0, stepIndex: 'body[4]' },
    { seq: 4, kind: 'query-map-read', cell: 0, stepIndex: 'body[6]' },
    { seq: 5, kind: 'return', stepIndex: 'body[7]' },
  ];
  return circuit;
};

const guardedTransferFixture = () => {
  const abi = validAbi();
  const source = { ...keyArg(), sourceName: 'SOURCE-KEY', compactName: 'source_key' };
  const target = { ...keyArg(), sourceName: 'TARGET-KEY', compactName: 'target_key' };
  const amount = { ...valArg(), sourceName: 'TRANSFER-AMOUNT', compactName: 'transfer_amount' };
  abi.declarationAbi.entries.push({ sourceName: 'TRANSFER', compactName: 'gamma_transfer',
    returnType: 'Uint<64>', publicArgs: [source, target, amount] });
  abi.declarationAbi.witnessCallbacks = [{ sourceName: 'GET-LOCAL-WITNESS',
    compactName: 'get_local_witness', arguments: [], returnType: 'Bytes<32>' }];
  const exec = validExec();
  exec.descriptors.splice(3, 0,
    { id: 'd3', kind: 'bytes', compactType: 'Bytes<10>', length: 10 },
    { id: 'd4', kind: 'boolean', compactType: 'Boolean' });
  const wires = [
    { id: 'wire-0001', type: 'Bytes<32>', role: 'public-input', constant: null, descriptor: 'd0' },
    { id: 'wire-0002', type: 'Bytes<32>', role: 'public-input', constant: null, descriptor: 'd0' },
    { id: 'wire-0003', type: 'Uint<64>', role: 'public-input', constant: null, descriptor: 'd1' },
    { id: 'wire-0004', type: 'Map<Bytes<32>, Uint<64>>', role: 'ledger', constant: null, descriptor: 'd2' },
    { id: 'wire-0005', type: 'Boolean', role: null, constant: null, descriptor: 'd4' },
    { id: 'wire-0006', type: 'Map<Bytes<32>, Uint<64>>', role: null, constant: null, descriptor: 'd2' },
    { id: 'wire-0007', type: 'Uint<64>', role: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0008', type: 'Map<Bytes<32>, Uint<64>>', role: null, constant: null, descriptor: 'd2' },
    { id: 'wire-0009', type: 'Uint<64>', role: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0010', type: 'Uint<64>', role: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0011', type: 'Uint<64>', role: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0012', type: 'Map<Bytes<32>, Uint<64>>', role: null, constant: null, descriptor: 'd2' },
    { id: 'wire-0013', type: 'Map<Bytes<32>, Uint<64>>', role: null, constant: null, descriptor: 'd2' },
    { id: 'wire-0014', type: 'Uint<64>', role: null, constant: null, descriptor: 'd1' },
    { id: 'wire-0015', type: 'Bytes<10>', role: 'constant', constant: { kind: 'bytes', hex: '62626f6172643a706b3a' }, descriptor: 'd3' },
    { id: 'wire-0016', type: 'Bytes<32>', role: 'witness', constant: null, descriptor: 'd0' },
    { id: 'wire-0017', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0018', type: 'Bytes<10>', role: null, constant: null, descriptor: 'd3' },
    { id: 'wire-0019', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0020', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0021', type: 'Boolean', role: null, constant: null, descriptor: 'd4' },
    { id: 'wire-0022', type: 'Boolean', role: null, constant: null, descriptor: 'd4' },
    { id: 'wire-0019-copy', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0020-copy', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
    { id: 'wire-0012-post', type: 'Map<Bytes<32>, Uint<64>>', role: null, constant: null, descriptor: 'd2' },
  ];
  const prefix = [
    { step: 'witness', target: 'GET-LOCAL-WITNESS', compactTarget: 'get_local_witness',
      args: [], into: 'wire-0016', returnType: 'Bytes<32>', returnDescriptor: 'd0' },
    { step: 'eval', into: 'wire-0017', expr: { kind: 'reference', wire: 'wire-0016' } },
    { step: 'eval', into: 'wire-0018', expr: { kind: 'reference', wire: 'wire-0015' } },
    { step: 'eval', into: 'wire-0019', expr: { kind: 'persistent-hash', inputs: [
      { wire: 'wire-0018', descriptor: 'd3' }, { wire: 'wire-0017', descriptor: 'd0' }] } },
    { step: 'assign', target: 'derived_key', targetWire: 'wire-0020',
      valueWire: 'wire-0019', disclosure: false },
    { step: 'eval', into: 'wire-0019-copy', expr: { kind: 'reference', wire: 'wire-0020' } },
    { step: 'eval', into: 'wire-0020-copy', expr: { kind: 'reference', wire: 'wire-0001' } },
    { step: 'eval', into: 'wire-0021', expr: { kind: 'binary-op', operatorKind: 'not-equal',
      operator: '!=', left: { wire: 'wire-0019-copy' }, right: { wire: 'wire-0020-copy' } } },
    { step: 'if', conditionWire: 'wire-0021', then: [
      { step: 'fail', code: 'AUTH', reason: 'unauthorized' }], else: [] },
  ];
  // The transfer suffix keeps the second (equal-key) guard inside the same
  // circuit, after ownership validation and before any map query.
  const suffix = [
    { step: 'eval', into: 'wire-0005', expr: { kind: 'binary-op', operatorKind: 'equal',
      operator: '==', left: { wire: 'wire-0001' }, right: { wire: 'wire-0002' } } },
    { step: 'if', conditionWire: 'wire-0005', then: [
      { step: 'fail', code: 'SAME', reason: 'keys must differ' }], else: [] },
    { step: 'eval', into: 'wire-0006', expr: { kind: 'reference', wire: 'wire-0004' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0001', into: 'wire-0007' },
    { step: 'eval', into: 'wire-0008', expr: { kind: 'reference', wire: 'wire-0006' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0002', into: 'wire-0009' },
    { step: 'eval', into: 'wire-0010', expr: { kind: 'binary-op', operatorKind: 'subtract',
      operator: '-', left: { wire: 'wire-0007' }, right: { wire: 'wire-0003' } } },
    { step: 'eval', into: 'wire-0011', expr: { kind: 'binary-op', operatorKind: 'add',
      operator: '+', left: { wire: 'wire-0009' }, right: { wire: 'wire-0003' } } },
    { step: 'eval', into: 'wire-0012', expr: { kind: 'reference', wire: 'wire-0008' } },
    { step: 'query-map-insert', cell: 0, descriptor: 'd2', keyWire: 'wire-0001',
      valueWire: 'wire-0010', mapWrite: { operation: 'subtract', sourceOperation: 'subtract',
        operationSemantics: 'read-modify-write', readModifyWrite: true, readModifyOperator: '-' }, disclosure: true },
    { step: 'eval', into: 'wire-0013', expr: { kind: 'reference', wire: 'wire-0012' } },
    { step: 'query-map-insert', cell: 0, descriptor: 'd2', keyWire: 'wire-0002',
      valueWire: 'wire-0011', mapWrite: { operation: 'add', sourceOperation: 'add',
        operationSemantics: 'read-modify-write', readModifyWrite: true, readModifyOperator: '+' }, disclosure: true },
    { step: 'eval', into: 'wire-0012-post', expr: { kind: 'reference', wire: 'wire-0013' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'wire-0002', into: 'wire-0014' },
    { step: 'return', wire: 'wire-0014', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ];
  const body = [...prefix, ...suffix];
  const queries = [
    ['query-map-read', 0, 12], ['query-map-read', 0, 14],
    ['query-map-insert', 0, 18], ['query-map-insert', 0, 20],
    ['query-map-read', 0, 22],
  ];
  const transcriptOrder = [
    ...[source, target, amount].map((arg, seq) => ({ seq, kind: 'input',
      wire: ['wire-0001', 'wire-0002', 'wire-0003'][seq], descriptor: seq === 2 ? 'd1' : 'd0' })),
    { seq: 3, kind: 'witness', compactTarget: 'get_local_witness', stepIndex: 'body[0]' },
    ...queries.map(([kind, cell, index], offset) => ({ seq: 4 + offset, kind, cell,
      stepIndex: `body[${index}]` })),
    { seq: 9, kind: 'return', stepIndex: `body[${body.length - 1}]` },
  ];
  exec.circuits.push({ sourceName: 'TRANSFER', compactName: 'gamma_transfer',
    returnType: 'Uint<64>', returnDescriptor: 'd1',
    publicInputs: [
      { name: source.sourceName, compactName: source.compactName, descriptor: 'd0', wire: 'wire-0001', order: 0 },
      { name: target.sourceName, compactName: target.compactName, descriptor: 'd0', wire: 'wire-0002', order: 1 },
      { name: amount.sourceName, compactName: amount.compactName, descriptor: 'd1', wire: 'wire-0003', order: 2 },
    ], wires, body, transcriptOrder, status: 'ready', unavailable: null });
  return { abi: { declarationAbi: abi.declarationAbi }, exec };
};

test('C7 derives guarded same-cell atomic transfer and binds the equal-key guard', () => {
  const fixture = guardedTransferFixture();
  assert.deepEqual(deriveMapCapability(fixture), {
    id: MAP_GUARDED_TRANSFER_CAPABILITY_ID, cell: 0, keyWidth: 32, valueWidth: 8,
    circuits: [
      { compactName: 'alpha_write', queryShape: 'insert-present-read' },
      { compactName: 'beta_read', queryShape: 'present-read' },
      { compactName: 'gamma_transfer', queryShape: 'guarded-transfer-present-read' },
    ],
  });

  const changed = guardedTransferFixture();
  const transfer = changed.exec.circuits.find((circuit) => circuit.compactName === 'gamma_transfer');
  transfer.body[9].expr.right.wire = 'wire-0001';
  assert.throws(() => deriveMapCapability(changed), /guard|transfer|subset/i);
});

test('C2 derives only an actual checked read/compute/write/read graph', () => {
  for (const operation of ['add', 'subtract']) {
    const exec = validExec();
    exec.circuits[0] = rmwCircuit(operation);
    assert.deepEqual(deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec }), {
      id: MAP_RMW_CAPABILITY_ID, cell: 0, keyWidth: 32, valueWidth: 8,
      circuits: [
        { compactName: 'alpha_write', queryShape: operation === 'add' ? 'credit-present-read' : 'debit-present-read' },
        { compactName: 'beta_read', queryShape: 'present-read' },
      ],
    });
    const capability = deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec });
    assert.throws(() => assertManifestCapability({ manifest: {
      mapCapability: { ...capability, id: MAP_CAPABILITY_ID },
    }, capability }), /Conflicting map capability/);
  }
});

test('C2 refuses metadata-only and misbound RMW graphs', () => {
  const mutate = [
    (c) => { c.body[3].expr.left.wire = 'wire-0005'; },
    (c) => { c.body[3].expr.left.wire = 'wire-0002'; c.body[3].expr.right.wire = 'wire-0008'; },
    (c) => { c.body[4].valueWire = 'wire-0005'; },
    (c) => { c.body[7].wire = 'wire-0008'; },
    (c) => { c.body[4].keyWire = 'wire-0005'; },
    (c) => { c.body[4].mapWrite.operation = 'insert'; },
    (c) => { c.body[4].mapWrite.readModifyWrite = false; },
    (c) => { c.body[3].expr.operatorKind = 'subtract'; },
    (c) => { c.body[3].into = 'wire-0008'; },
    (c) => { c.body.push({ step: 'fail', code: 'X', reason: 'Y' }); },
  ];
  for (const change of mutate) {
    const exec = validExec();
    const circuit = rmwCircuit(); change(circuit); exec.circuits[0] = circuit;
    assert.throws(() => deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec }));
  }
});

test('C3 binds enrolled witness, fixed domain, public key guard, and C2 update', () => {
  const make = () => {
    const abi = validAbi();
    abi.declarationAbi.witnessCallbacks = [{ sourceName: 'GET-LOCAL-WITNESS',
      compactName: 'get_local_witness', arguments: [], returnType: 'Bytes<32>' }];
    const exec = validExec();
    exec.descriptors.splice(3, 0,
      { id: 'd3', kind: 'bytes', compactType: 'Bytes<10>', length: 10 },
      { id: 'd4', kind: 'boolean', compactType: 'Boolean' });
    const c = rmwCircuit();
    c.wires.push(
      { id: 'wire-0010', type: 'Bytes<10>', role: 'constant', constant: { kind: 'bytes', hex: '62626f6172643a706b3a' }, descriptor: 'd3' },
      { id: 'wire-0011', type: 'Bytes<32>', role: 'witness', constant: null, descriptor: 'd0' },
      { id: 'wire-0012', type: 'Bytes<32>', role: 'witness', constant: null, descriptor: 'd0' },
      { id: 'wire-0013', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
      { id: 'wire-0014', type: 'Bytes<10>', role: null, constant: null, descriptor: 'd3' },
      { id: 'wire-0015', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
      { id: 'wire-0016', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
      { id: 'wire-0017', type: 'Bytes<32>', role: null, constant: null, descriptor: 'd0' },
      { id: 'wire-0018', type: 'Boolean', role: null, constant: null, descriptor: 'd4' });
    const prefix = [
      { step: 'witness', target: 'GET-LOCAL-WITNESS', compactTarget: 'get_local_witness',
        args: [], into: 'wire-0011', returnType: 'Bytes<32>', returnDescriptor: 'd0' },
      { step: 'eval', into: 'wire-0013', expr: { kind: 'reference', wire: 'wire-0011' } },
      { step: 'eval', into: 'wire-0014', expr: { kind: 'reference', wire: 'wire-0010' } },
      { step: 'eval', into: 'wire-0015', expr: { kind: 'persistent-hash', inputs: [
        { wire: 'wire-0014', descriptor: 'd3' }, { wire: 'wire-0013', descriptor: 'd0' }] } },
      { step: 'assign', target: 'derived_key', targetWire: 'wire-0012',
        valueWire: 'wire-0015', disclosure: false },
      { step: 'eval', into: 'wire-0016', expr: { kind: 'reference', wire: 'wire-0012' } },
      { step: 'eval', into: 'wire-0017', expr: { kind: 'reference', wire: 'wire-0001' } },
      { step: 'eval', into: 'wire-0018', expr: { kind: 'binary-op', operatorKind: 'not-equal',
        operator: '!=', left: { wire: 'wire-0016' }, right: { wire: 'wire-0017' } } },
      { step: 'if', conditionWire: 'wire-0018', then: [{ step: 'fail', code: 'AUTH', reason: 'unauthorized' }], else: [] },
    ];
    c.body = [...prefix, ...c.body];
    c.transcriptOrder = c.transcriptOrder.map((row) => ({ ...row,
      seq: row.seq >= 2 ? row.seq + 1 : row.seq,
      ...(row.stepIndex ? { stepIndex: `body[${Number(/^body\[([0-9]+)\]$/.exec(row.stepIndex)[1]) + prefix.length}]` } : {}) }));
    c.transcriptOrder.splice(2, 0, { seq: 2, kind: 'witness',
      compactTarget: 'get_local_witness', stepIndex: 'body[0]' });
    exec.circuits[0] = c;
    return { abi, exec };
  };
  const { abi, exec } = make();
  assert.deepEqual(deriveMapCapability({ abi, exec }), {
    id: MAP_GUARDED_RMW_CAPABILITY_ID, cell: 0, keyWidth: 32, valueWidth: 8,
    circuits: [
      { compactName: 'alpha_write', queryShape: 'guarded-credit-present-read' },
      { compactName: 'beta_read', queryShape: 'present-read' },
    ],
  });
  for (const mutate of [
    (c) => { c.wires.find((w) => w.id === 'wire-0010').constant.hex = '00000000000000000000'; },
    (c) => { c.body[7].expr.right.wire = 'wire-0013'; },
    (c) => { c.body[8].conditionWire = 'wire-0001'; },
    (c) => { c.body[9].step = 'query-map-insert'; },
  ]) {
    const changed = make(); mutate(changed.exec.circuits[0]);
    assert.throws(() => deriveMapCapability(changed));
  }
});

test('only the exact env value 1 opts in', () => {
  assert.equal(mapReadsOptIn({ env: ON }), true);
  for (const env of [OFF, {}, { CABOL_MIDNIGHT_MAP_READS: '0' },
      { CABOL_MIDNIGHT_MAP_READS: 'true' }, { CABOL_MIDNIGHT_MAP_READS: '' },
      { CABOL_MIDNIGHT_MAP_READS: '2' }, { CABOL_MIDNIGHT_MAP_READS: ' 1' },
      { CABOL_MIDNIGHT_MAP_READS: 1 }, { CABOL_MIDNIGHT_MAP_READS: null }]) {
    assert.equal(mapReadsOptIn({ env }), false);
  }
});

test('loadAbi keeps scalar compatibility and gates map storage on the opt-in', async () => {
  const scalar = abiDoc({ storage: [keyArg()], entries: [] });
  assert.equal((await loadAbi({ abi: scalar, env: OFF })).storage.length, 1);
  assert.equal((await loadAbi({ abi: scalar, env: ON })).storage.length, 1);
  await assert.rejects(loadAbi({ abi: validAbi(), env: OFF }), /CABOL_MIDNIGHT_MAP_READS/);
  await assert.rejects(loadAbi({ abi: validAbi(), env: {} }), /CABOL_MIDNIGHT_MAP_READS/);
  assert.equal((await loadAbi({ abi: validAbi(), env: ON })).storage.length, 3);
});

test('loadAbi refuses map widths, raw DATA, non-ledger and repeated maps', async () => {
  const narrow = mapRow(); narrow.mapBoundary.key.exactByteLength = 16;
  narrow.mapBoundary.key.compactType = 'Bytes<16>';
  const raw = mapRow(); raw.usage = 'DATA';
  const linkage = mapRow(); linkage.storage = 'linkage';
  for (const storage of [[mapRow(), mapRow()], [narrow], [raw], [linkage]]) {
    await assert.rejects(loadAbi({ abi: abiDoc({ storage, entries: [] }), env: ON }));
  }
});

test('loadAbi keeps map argument/result codecs refused', async () => {
  const mapArg = { ...keyArg(), compactType: 'Map<Bytes<32>, Uint<64>>',
    mapOf: { key_type: 'BYTESTRING', value_type: 'INTEGER' }, mapBoundary: {} };
  const entry = { sourceName: 'E', compactName: 'e', returnType: 'Uint<64>', publicArgs: [mapArg] };
  await assert.rejects(loadAbi({ abi: abiDoc({ storage: [], entries: [entry] }), env: ON }));
  const mapReturn = { sourceName: 'E', compactName: 'e', returnType: 'Map<Bytes<32>, Uint<64>>', publicArgs: [] };
  await assert.rejects(loadAbi({ abi: abiDoc({ storage: [], entries: [mapReturn] }), env: ON }));
  const narrowArg = { ...keyArg(), compactType: 'Uint<7>' };
  const narrowEntry = { sourceName: 'E', compactName: 'e', returnType: 'Uint<64>', publicArgs: [narrowArg] };
  await assert.rejects(loadAbi({ abi: abiDoc({ storage: [], entries: [narrowEntry] }), env: ON }));
});

test('deriveMapCapability reconstructs the exact shared object in exec order', () => {
  assert.deepEqual(deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec: validExec() }), {
    id: MAP_CAPABILITY_ID, cell: 0, keyWidth: 32, valueWidth: 8,
    circuits: [
      { compactName: 'alpha_write', queryShape: 'insert-present-read' },
      { compactName: 'beta_read', queryShape: 'present-read' },
    ],
  });
});

test('deriveMapCapability rejects multiple cells, wrong cells and bad initials', () => {
  for (const cells of [
    [{ ...CELLS[0] }, { ...CELLS[0], index: 1 }],
    [{ ...CELLS[0], index: 1 }],
    [{ ...CELLS[0], initial: { kind: 'uint', value: '1' } }],
  ]) {
    const exec = validExec(); exec.cells = cells;
    assert.throws(() => deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec }));
  }
});

test('deriveMapCapability rejects computed keys, branches, witnesses and extra queries', () => {
  const cases = [];
  const computed = validExec();
  computed.circuits[1].body[1] = { step: 'eval', into: 'wire-0003',
    expr: { kind: 'uint-literal', value: '1' } };
  cases.push(computed);
  const branch = validExec();
  branch.circuits[1].body.splice(2, 0, { step: 'if', conditionWire: 'wire-0001', then: [], else: [] });
  cases.push(branch);
  const witness = validExec();
  witness.circuits[1].body.splice(2, 0, { step: 'witness', compactTarget: 'cb',
    returnType: 'Uint<64>', returnDescriptor: 'd1', into: 'wire-0004', args: [] });
  cases.push(witness);
  const twice = validExec();
  twice.circuits[1].body.splice(3, 0, { step: 'query-map-read', cell: 0,
    descriptor: 'd2', keyWire: 'wire-0003', into: 'wire-0004' });
  cases.push(twice);
  const mixed = validExec();
  mixed.circuits[1].body.splice(2, 0, { step: 'query-read', cell: 0, descriptor: 'd1', into: 'wire-0004' });
  cases.push(mixed);
  const silent = validExec();
  silent.circuits[0].body[2].disclosure = false;
  cases.push(silent);
  // Reading through the public wire directly (wire-0001 instead of its
  // wire-0004 alias) stays admitted: identity is the public key root, not
  // the alias wire string. Constant-rooted keys refuse (covered below).
  for (const exec of cases) {
    assert.throws(() => deriveMapCapability(
      { abi: { declarationAbi: validAbi().declarationAbi }, exec }));
  }
});

test('manifest agreement is exact; scalar manifests omit the field', () => {
  const capability = deriveMapCapability(
    { abi: { declarationAbi: validAbi().declarationAbi }, exec: validExec() });
  assert.doesNotThrow(() => assertManifestCapability(
    { manifest: { mapCapability: structuredClone(capability) }, capability }));
  assert.throws(() => assertManifestCapability({ manifest: {}, capability }));
  assert.throws(() => assertManifestCapability({ manifest: {
    mapCapability: { ...structuredClone(capability),
      circuits: [...capability.circuits].reverse() } }, capability }));
  assert.throws(() => assertManifestCapability({ manifest: {
    mapCapability: { ...structuredClone(capability), extra: 1 } }, capability }));
  assert.throws(() => assertManifestCapability(
    { manifest: { mapCapability: structuredClone(capability) }, capability: null }));
  const guardedCrossCell = { id: MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID,
    cells: [0, 1], keyWidth: 32, valueWidth: 8, circuits: [] };
  assert.doesNotThrow(() => assertManifestCapability({
    manifest: { mapCapability: structuredClone(guardedCrossCell) }, capability: guardedCrossCell }));
  assert.throws(() => assertManifestCapability({ manifest: { mapCapability: {
    ...structuredClone(guardedCrossCell), cell: 0 } }, capability: guardedCrossCell }));
  assert.doesNotThrow(() => assertManifestCapability({ manifest: {}, capability: null }));
});

const hash = (x) => createHash('sha256').update(x).digest('hex');
async function bundleFixture({ abi, exec, capability }) {
  const root = await realpath(await mkdtemp(join(tmpdir(), 'cabol-map-bundle-')));
  await mkdir(join(root, 'contract'), { recursive: true });
  const source = 'export class Contract {}; export const ledger = () => ({}); export const pureCircuits = {}; export const contractReferenceLocations = {}; export const contractName = "fix";';
  const files = [];
  const entries = [
    ['contract/index.js', source],
    ['contract.midnight-abi.json', JSON.stringify(abi)],
    ['contract.midnight-exec.json', JSON.stringify(exec)],
  ];
  for (const [path, content] of entries) {
    await mkdir(dirname(join(root, path)), { recursive: true });
    await writeFile(join(root, path), content);
    files.push({ path, sha256: hash(content), size: Buffer.byteLength(content) });
  }
  const manifest = capability === undefined ? { files, circuits: [] } : { files, circuits: [], mapCapability: capability };
  const text = `${JSON.stringify(manifest)}\n`;
  await writeFile(join(root, 'manifest.json'), text);
  return { format: 'cabol-midnight-validated-bundle', version: 1, root,
    packageDigest: hash(text), manifest, files, circuits: [] };
}

test('loader refuses maps with the flag off and loads the exact capability with it on', async (t) => {
  const abi = validAbi();
  const exec = validExec();
  const capability = deriveMapCapability({ abi: { declarationAbi: abi.declarationAbi }, exec });
  const good = await bundleFixture({ abi, exec, capability });
  t.after(() => rm(good.root, { recursive: true, force: true }));
  await assert.rejects(loadCheckedContract({ validatedBundle: good, env: OFF }),
    { code: 'MIDNIGHT-PRODUCT-INPUT' });
  const loaded = await loadCheckedContract({ validatedBundle: good, env: ON });
  assert.deepEqual(loaded.mapCapability, capability);
  t.after(() => rm(good.root, { recursive: true, force: true }).catch(() => {}));
});

// Fully renamed operand graph: alias wire IDs differ from the source shape,
// the insert key travels a two-hop copy chain, the read uses the public key
// wire directly, and the return flows through a copy alias. Identity is the
// public input root, so the same capability derives.
const aliasInsertRead = (compactName) => ({
  sourceName: 'WRITE', compactName, returnType: 'Uint<64>', returnDescriptor: 'd1',
  publicInputs: [
    { name: 'ACCOUNT-KEY', compactName: 'account_key', descriptor: 'd0', wire: 'k0', order: 0 },
    { name: 'NEW-BALANCE', compactName: 'new_balance', descriptor: 'd1', wire: 'v0', order: 1 },
  ],
  wires: [
    { id: 'k0', type: 'Bytes<32>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'account_key', descriptor: 'd0' },
    { id: 'v0', type: 'Uint<64>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'new_balance', descriptor: 'd1' },
    { id: 'm0', type: 'Map<Bytes<32>, Uint<64>>', role: 'ledger',
      storage: 'ledger', constant: null, name: 'balances', descriptor: 'd2' },
    { id: 'ka', type: 'Bytes<32>', role: null, storage: null, constant: null, descriptor: 'd0' },
    { id: 'kb', type: 'Bytes<32>', role: null, storage: null, constant: null, descriptor: 'd0' },
    { id: 'va', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'r0', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'mm', type: 'Map<Bytes<32>, Uint<64>>', role: null,
      storage: null, constant: null, descriptor: 'd2' },
  ],
  body: [
    { step: 'eval', into: 'ka', expr: { kind: 'reference', wire: 'k0' } },
    { step: 'eval', into: 'kb', expr: { kind: 'reference', wire: 'ka' } },
    { step: 'eval', into: 'va', expr: { kind: 'reference', wire: 'v0' } },
    { step: 'query-map-insert', cell: 0, descriptor: 'd2', keyWire: 'kb',
      valueWire: 'va', mapWrite: { operation: 'insert', readModifyWrite: false }, disclosure: true },
    { step: 'eval', into: 'mm', expr: { kind: 'reference', wire: 'm0' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'k0', into: 'r0' },
    { step: 'return', wire: 'r0', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ],
  transcriptOrder: [
    { seq: 0, kind: 'input', wire: 'k0', descriptor: 'd0' },
    { seq: 1, kind: 'input', wire: 'v0', descriptor: 'd1' },
    { seq: 2, kind: 'query-map-insert', cell: 0, stepIndex: 'body[3]' },
    { seq: 3, kind: 'query-map-read', cell: 0, stepIndex: 'body[5]' },
    { seq: 4, kind: 'return', stepIndex: 'body[6]' },
  ],
  status: 'ready', unavailable: null,
});

const aliasPresentRead = (compactName) => ({
  sourceName: 'READ', compactName, returnType: 'Uint<64>', returnDescriptor: 'd1',
  publicInputs: [{ name: 'ACCOUNT-KEY', compactName: 'account_key',
    descriptor: 'd0', wire: 'k0', order: 0 }],
  wires: [
    { id: 'k0', type: 'Bytes<32>', role: 'public-input', storage: 'linkage',
      constant: null, name: 'account_key', descriptor: 'd0' },
    { id: 'm0', type: 'Map<Bytes<32>, Uint<64>>', role: 'ledger',
      storage: 'ledger', constant: null, name: 'balances', descriptor: 'd2' },
    { id: 'ka', type: 'Bytes<32>', role: null, storage: null, constant: null, descriptor: 'd0' },
    { id: 'r0', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'ra', type: 'Uint<64>', role: null, storage: null, constant: null, descriptor: 'd1' },
    { id: 'mm', type: 'Map<Bytes<32>, Uint<64>>', role: null,
      storage: null, constant: null, descriptor: 'd2' },
  ],
  body: [
    { step: 'eval', into: 'mm', expr: { kind: 'reference', wire: 'm0' } },
    { step: 'eval', into: 'ka', expr: { kind: 'reference', wire: 'k0' } },
    { step: 'query-map-read', cell: 0, descriptor: 'd2', keyWire: 'ka', into: 'r0' },
    { step: 'eval', into: 'ra', expr: { kind: 'reference', wire: 'r0' } },
    { step: 'return', wire: 'ra', returnType: 'Uint<64>', returnDescriptor: 'd1' },
  ],
  transcriptOrder: [
    { seq: 0, kind: 'input', wire: 'k0', descriptor: 'd0' },
    { seq: 1, kind: 'query-map-read', cell: 0, stepIndex: 'body[2]' },
    { seq: 2, kind: 'return', stepIndex: 'body[4]' },
  ],
  status: 'ready', unavailable: null,
});

test('renamed alias-copy operands derive the identical capability', () => {
  const exec = validExec();
  exec.circuits = [aliasInsertRead('alpha_write'), aliasPresentRead('beta_read')];
  assert.deepEqual(deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec }), {
    id: MAP_CAPABILITY_ID, cell: 0, keyWidth: 32, valueWidth: 8,
    circuits: [
      { compactName: 'alpha_write', queryShape: 'insert-present-read' },
      { compactName: 'beta_read', queryShape: 'present-read' },
    ],
  });
});

test('single assignment refuses rebinding public, ledger and defined wires', () => {
  const intoDefined = validExec();
  intoDefined.circuits[1].body[1].into = 'wire-0005';
  const intoPublic = validExec();
  intoPublic.circuits[1].body[1].into = 'wire-0001';
  const intoLedger = validExec();
  intoLedger.circuits[1].body[0].into = 'wire-0002';
  for (const exec of [intoDefined, intoPublic, intoLedger]) {
    assert.throws(() => deriveMapCapability(
      { abi: { declarationAbi: validAbi().declarationAbi }, exec }), /already-defined/);
  }
});

test('early returns and dead queries refuse: exactly one return at the end', () => {
  const early = validExec();
  early.circuits[1].body.splice(2, 0,
    { step: 'return', wire: 'wire-0003', returnType: 'Uint<64>', returnDescriptor: 'd1' });
  const trailing = validExec();
  trailing.circuits[1].body = [trailing.circuits[1].body[0], trailing.circuits[1].body[1],
    trailing.circuits[1].body[3], trailing.circuits[1].body[2]];
  assert.throws(() => deriveMapCapability(
    { abi: { declarationAbi: validAbi().declarationAbi }, exec: early }), /exactly once/);
  // The dead query after the early return never produces the returned wire.
  assert.throws(() => deriveMapCapability(
    { abi: { declarationAbi: validAbi().declarationAbi }, exec: trailing }), /unbound wire/);
});

test('constant-rooted keys refuse: the key must be the public key input', () => {
  const direct = validExec();
  direct.circuits[1].wires.push({ id: 'ck', type: 'Bytes<32>', role: null,
    storage: null, constant: { kind: 'bytes', hex: '00'.repeat(32) }, descriptor: 'd0' });
  direct.circuits[1].body[2].keyWire = 'ck';
  const alias = validExec();
  alias.circuits[1].wires.push({ id: 'ck', type: 'Bytes<32>', role: null,
    storage: null, constant: { kind: 'bytes', hex: '00'.repeat(32) }, descriptor: 'd0' });
  alias.circuits[1].body[1].expr.wire = 'ck';
  for (const exec of [direct, alias]) {
    assert.throws(() => deriveMapCapability(
      { abi: { declarationAbi: validAbi().declarationAbi }, exec }), /not the public key input/);
  }
});

test('required args are exactly [Bytes32] and [Bytes32, Uint64]', () => {
  const readAbi = validAbi();
  readAbi.declarationAbi.entries[1].publicArgs = [keyArg(), valArg()];
  const readExec = validExec();
  readExec.circuits[1].wires.push({ id: 'wx', type: 'Uint<64>', role: 'public-input',
    storage: 'linkage', constant: null, name: 'new_balance', descriptor: 'd1' });
  readExec.circuits[1].publicInputs.push({ name: 'NEW-BALANCE',
    compactName: 'new_balance', descriptor: 'd1', wire: 'wx', order: 1 });
  assert.throws(() => deriveMapCapability(
    { abi: { declarationAbi: readAbi.declarationAbi }, exec: readExec }),
  /outside the enrolled subset/);
  const writeAbi = validAbi();
  writeAbi.declarationAbi.entries[0].publicArgs = [keyArg(), valArg(), { ...keyArg(),
    sourceName: 'ACCOUNT-KEY-2', compactName: 'account_key_2' }];
  const writeExec = validExec();
  writeExec.circuits[0].wires.push({ id: 'wx', type: 'Bytes<32>', role: 'public-input',
    storage: 'linkage', constant: null, name: 'account_key_2', descriptor: 'd0' });
  writeExec.circuits[0].publicInputs.push({ name: 'ACCOUNT-KEY-2',
    compactName: 'account_key_2', descriptor: 'd0', wire: 'wx', order: 2 });
  assert.throws(() => deriveMapCapability(
    { abi: { declarationAbi: writeAbi.declarationAbi }, exec: writeExec }),
  /outside the enrolled subset/);
});

test('witness callbacks refuse globally', () => {
  const abi = validAbi();
  abi.declarationAbi.witnessCallbacks = [{ sourceName: 'CB', compactName: 'cb',
    returnType: 'Uint<64>', arguments: [] }];
  assert.throws(() => deriveMapCapability(
    { abi: { declarationAbi: abi.declarationAbi }, exec: validExec() }),
  /Witness callbacks/);
});

test('changed transcripts refuse: inputs, indexes, kinds and return', () => {
  const cases = [];
  const missing = validExec();
  delete missing.circuits[1].transcriptOrder;
  cases.push(missing);
  const index = validExec();
  index.circuits[1].transcriptOrder[1].stepIndex = 'body[9]';
  cases.push(index);
  const swapped = validExec();
  swapped.circuits[1].transcriptOrder = [swapped.circuits[1].transcriptOrder[0],
    swapped.circuits[1].transcriptOrder[2], swapped.circuits[1].transcriptOrder[1]];
  cases.push(swapped);
  const dropped = validExec();
  dropped.circuits[0].transcriptOrder = dropped.circuits[0].transcriptOrder.slice(0, 4);
  cases.push(dropped);
  const kind = validExec();
  kind.circuits[1].transcriptOrder[1].kind = 'query-read';
  cases.push(kind);
  for (const exec of cases) {
    assert.throws(() => deriveMapCapability(
      { abi: { declarationAbi: validAbi().declarationAbi }, exec }), /transcript/);
  }
});

test('loader refuses maps with raw DATA returns before importing', async (t) => {
  const abi = validAbi();
  abi.declarationAbi.entries[1] = { ...abi.declarationAbi.entries[1],
    returnUsage: 'DATA', returnFieldPayloadKind: 'raw-data' };
  const exec = validExec();
  const capability = deriveMapCapability({ abi: { declarationAbi: validAbi().declarationAbi }, exec });
  const roots = [];
  t.after(() => Promise.all(roots.map((r) => rm(r, { recursive: true, force: true }))));
  const raw = await bundleFixture({ abi, exec, capability });
  roots.push(raw.root);
  await assert.rejects(loadCheckedContract({ validatedBundle: raw, env: ON }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});

test('loader refuses absent and conflicting capabilities', async (t) => {
  const abi = validAbi();
  const exec = validExec();
  const capability = deriveMapCapability({ abi: { declarationAbi: abi.declarationAbi }, exec });
  const roots = [];
  t.after(() => Promise.all(roots.map((r) => rm(r, { recursive: true, force: true }))));
  const missing = await bundleFixture({ abi, exec, capability: undefined });
  roots.push(missing.root);
  await assert.rejects(loadCheckedContract({ validatedBundle: missing, env: ON }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  const conflicted = await bundleFixture({ abi, exec,
    capability: { ...structuredClone(capability), cell: 1 } });
  roots.push(conflicted.root);
  await assert.rejects(loadCheckedContract({ validatedBundle: conflicted, env: ON }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  const scalarAbi = abiDoc({ storage: [keyArg()], entries: [] });
  const scalarExec = { ...structuredClone(exec), descriptors: DESCRIPTORS.filter((d) => d.id !== 'd2'),
    cells: [], circuits: [] };
  const claimed = await bundleFixture({ abi: scalarAbi, exec: scalarExec, capability });
  roots.push(claimed.root);
  await assert.rejects(loadCheckedContract({ validatedBundle: claimed, env: ON }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});
