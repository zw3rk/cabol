// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Derive the enrolled C1–C5 and guarded C7/C8 map capabilities from checked
// ABI and execution graphs. C1–C4 and C7 bind one cell; C5 and C8 bind two
// ordered cells. Every write and result is checked against its graph lineage.
import { inputError, scalarType, argumentType, encodeValue } from './values.mjs';

const fail = (message) => { throw inputError(message); };

export const MAP_CAPABILITY_ID = 'c1-map-bytes32-uint64-v1';
export const MAP_RMW_CAPABILITY_ID = 'c2-map-rmw-bytes32-uint64-v1';
export const MAP_GUARDED_RMW_CAPABILITY_ID = 'c3-map-guarded-rmw-bytes32-uint64-v1';
export const MAP_TRANSFER_CAPABILITY_ID = 'c4-map-transfer-bytes32-uint64-v1';
export const MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID = 'c5-map-cross-cell-transfer-bytes32-uint64-v1';
export const MAP_GUARDED_TRANSFER_CAPABILITY_ID = 'c7-map-guarded-transfer-bytes32-uint64-v1';
export const MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID = 'c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1';
export const MAP_CELL = 0;
export const MAP_KEY_WIDTH = 32;
export const MAP_VALUE_WIDTH = 8;
export const MAP_KEY_COMPACT = 'Bytes<32>';
export const MAP_VALUE_COMPACT = 'Uint<64>';
export const MAP_COMPACT = 'Map<Bytes<32>, Uint<64>>';
export const MAP_FIELD_CAPABILITY_ID = 'c1-map-bytes32-field-v1';
export const MAP_GUARDED_FIELD_CAPABILITY_ID = 'c3-map-guarded-bytes32-field-v1';
export const MAP_FIELD_VALUE_WIDTH = 32;
export const MAP_FIELD_VALUE_COMPACT = 'Field';
export const MAP_FIELD_COMPACT = 'Map<Bytes<32>, Field>';

/** Only the exact env value '1' admits this capability. Absent, '0' and any
 * malformed setting stay closed. Read before tooling or network work. */
export function mapReadsOptIn({ env = process.env } = {}) {
  try {
    return env?.CABOL_MIDNIGHT_MAP_READS === '1';
  } catch {
    return false;
  }
}

export function isMapCompactType(compactType) {
  return typeof compactType === 'string' && compactType.startsWith('Map<');
}

/** A storage/argument/return row carries map metadata when any map marker is
 * present. Scalar rows carry none of these. */
export function isMapStorageRow(row) {
  if (!row || typeof row !== 'object' || Array.isArray(row)) return false;
  if (row.mapOf != null || row.mapBoundary != null) return true;
  if (row.boundaryKind === 'map') return true;
  return isMapCompactType(row.compactType);
}

function isNullish(value) {
  return value === null || value === undefined;
}

/** Exact MapBytes32Uint64 storage boundary/mapOf/mapBoundary consistency.
 * Only ledger storage admits a map row. Widths, kinds, policies and the
 * BYTESTRING/INTEGER declaration must match exactly; raw DATA is refused.
 * Map<Bytes<32>, Field> rows validate through the field branch below. */
export function checkMapStorageRow(row) {
  if (!row || typeof row !== 'object' || Array.isArray(row)) fail('Unsupported map ledger shape');
  if (row.storage !== 'ledger') fail('Map storage is ledger-only');
  if (row.compactType === MAP_FIELD_COMPACT) return checkFieldMapStorageRow(row);
  if (row.compactType !== MAP_COMPACT) fail('Map shape is outside the enrolled subset');
  if (row.boundaryKind !== 'map') fail('Unsupported map ledger shape');
  for (const key of ['occursCount', 'vectorElementType', 'vectorElementKind']) {
    if (!isNullish(row[key])) fail('Composite boundary unsupported');
  }
  for (const key of ['exactByteLength', 'byteLengthPolicy', 'minimumInteger']) {
    if (!isNullish(row[key])) fail('Map boundary carries scalar width');
  }
  if (row.usage === 'DATA' || row.returnUsage === 'DATA' ||
      row.fieldPayloadKind === 'raw-data' || row.returnFieldPayloadKind === 'raw-data') {
    fail('Raw data map boundaries are unsupported');
  }
  const mapOf = row.mapOf;
  if (!mapOf || typeof mapOf !== 'object' || Array.isArray(mapOf) ||
      mapOf.key_type !== 'BYTESTRING' || mapOf.value_type !== 'INTEGER' ||
      Object.keys(mapOf).length !== 2) {
    fail('Map boundary is missing its map declaration');
  }
  const boundary = row.mapBoundary;
  if (!boundary || typeof boundary !== 'object' || Array.isArray(boundary)) {
    fail('Map boundary is missing its key/value boundary');
  }
  const key = boundary.key;
  if (!key || typeof key !== 'object' || Array.isArray(key) ||
      key.mapType !== 'BYTESTRING' || key.compactType !== MAP_KEY_COMPACT ||
      key.exactByteLength !== MAP_KEY_WIDTH || key.boundaryKind !== 'bytes' ||
      key.byteLengthPolicy !== 'exact') {
    fail('Unsupported map key boundary');
  }
  const value = boundary.value;
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      value.mapType !== 'INTEGER' || value.compactType !== MAP_VALUE_COMPACT ||
      value.boundaryKind !== 'uint' || value.minimumInteger !== 0 ||
      !isNullish(value.exactByteLength) || !isNullish(value.byteLengthPolicy)) {
    fail('Unsupported map value boundary');
  }
  return true;
}

/** Exact Map<Bytes<32>, Field> storage boundary/mapOf/mapBoundary consistency.
 * Only ledger storage admits a map row. Key is the 32-byte Bytes<32>
 * boundary; value is the raw-data Field boundary with
 * fieldPayloadShape non-empty-data-payload and no width/range keys. */
function checkFieldMapStorageRow(row) {
  if (row.boundaryKind !== 'map') fail('Unsupported map ledger shape');
  for (const key of ['occursCount', 'vectorElementType', 'vectorElementKind']) {
    if (!isNullish(row[key])) fail('Composite boundary unsupported');
  }
  for (const key of ['exactByteLength', 'byteLengthPolicy', 'minimumInteger']) {
    if (!isNullish(row[key])) fail('Map boundary carries scalar width');
  }
  const mapOf = row.mapOf;
  if (!mapOf || typeof mapOf !== 'object' || Array.isArray(mapOf) ||
      mapOf.key_type !== 'BYTESTRING' || mapOf.value_type !== 'DATA' ||
      Object.keys(mapOf).length !== 2) {
    fail('Map boundary is missing its map declaration');
  }
  const boundary = row.mapBoundary;
  if (!boundary || typeof boundary !== 'object' || Array.isArray(boundary)) {
    fail('Map boundary is missing its key/value boundary');
  }
  const key = boundary.key;
  if (!key || typeof key !== 'object' || Array.isArray(key) ||
      key.mapType !== 'BYTESTRING' || key.compactType !== MAP_KEY_COMPACT ||
      key.exactByteLength !== MAP_KEY_WIDTH || key.boundaryKind !== 'bytes' ||
      key.byteLengthPolicy !== 'exact') {
    fail('Unsupported map key boundary');
  }
  const value = boundary.value;
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      value.mapType !== 'DATA' || value.compactType !== MAP_FIELD_VALUE_COMPACT ||
      value.boundaryKind !== 'field' || value.fieldPayloadKind !== 'raw-data' ||
      value.fieldPayloadShape !== 'non-empty-data-payload') {
    fail('Unsupported map value boundary');
  }
  for (const k of ['exactByteLength', 'byteLengthPolicy', 'minimumInteger',
    'fieldRangePolicy', 'fieldMinimumInteger', 'fieldMaximumInteger',
    'fieldModulus', 'occursCount', 'mapOf', 'mapBoundary',
    'vectorElementType', 'vectorElementKind']) {
    if (!isNullish(value[k])) fail('Unsupported map value boundary');
  }
  return true;
}

/** Scalar argument/result rows must stay scalar. Maps, wrong widths and any
 * raw DATA refuse here; the existing scalar codec owns the exact widths. */
export function checkScalarWireRow(row) {
  if (isMapStorageRow(row)) fail('Map arguments and results are unsupported');
  if (row?.usage === 'DATA' || row?.returnUsage === 'DATA' ||
      row?.fieldPayloadKind === 'raw-data' || row?.returnFieldPayloadKind === 'raw-data') {
    fail('Raw data boundaries are unsupported');
  }
  scalarType({ type: row });
  return true;
}

function uniqueIds(ids, message) {
  if (ids.length !== new Set(ids).size) fail(message);
}

function descriptorById(descriptors, id) {
  const found = descriptors.find((d) => d?.id === id);
  if (!found) fail('Unknown descriptor');
  return found;
}

/** Narrow descriptor vocabulary for the enrolled C1 shape, as OCaml policy:
 * exactly Bytes<32>, Uint<64>, the single map and the Uint<8> cell index. */
function checkScalarDescriptor(desc, { guarded = false, transfer = false } = {}) {
  if (!desc || typeof desc !== 'object' || Array.isArray(desc)) fail('Unsupported descriptor');
  if (desc.kind === 'map' || isMapCompactType(desc.compactType)) {
    fail('Map shape is outside the enrolled subset');
  }
  const bytes32 = desc.kind === 'bytes' && desc.compactType === MAP_KEY_COMPACT &&
    desc.length === MAP_KEY_WIDTH;
  const uint64 = desc.kind === 'uint' && desc.compactType === MAP_VALUE_COMPACT &&
    desc.bits === 64 && desc.max === '18446744073709551615';
  const uint8cell = desc.kind === 'uint' && desc.compactType === 'Uint<8>' &&
    desc.bits === 8 && desc.max === '255';
  const domain10 = guarded && desc.kind === 'bytes' && desc.compactType === 'Bytes<10>' &&
    desc.length === 10;
  const boolean = (guarded || transfer) && desc.kind === 'boolean' && desc.compactType === 'Boolean';
  if (!bytes32 && !uint64 && !uint8cell && !domain10 && !boolean) {
    fail('Map shape is outside the enrolled subset');
  }
}

/** Validate exec descriptors for the single enrolled map plus its exact
 * key/value refs. Returns { mapId, keyId, valueId }. */
function checkDescriptors(descriptors, { guarded = false, transfer = false } = {}) {
  if (!Array.isArray(descriptors)) fail('Unsupported descriptor');
  uniqueIds(descriptors.map((d) => d?.id), 'Duplicate descriptor');
  for (const desc of descriptors) {
    if (!desc || typeof desc !== 'object' || Array.isArray(desc)) fail('Unsupported descriptor');
    if (desc.kind !== 'map' && !isMapCompactType(desc.compactType)) checkScalarDescriptor(desc, { guarded, transfer });
  }
  const maps = descriptors.filter((d) => d?.kind === 'map' || isMapCompactType(d?.compactType));
  if (maps.length !== 1) fail('Map shape is outside the enrolled subset');
  const map = maps[0];
  if (map.compactType !== MAP_COMPACT || map.kind !== 'map') {
    fail('Map shape is outside the enrolled subset');
  }
  for (const key of ['bits', 'max', 'length']) {
    if (!isNullish(map[key])) fail('Map descriptor carries scalar fields');
  }
  const keyRef = map.key;
  const valueRef = map.value;
  if (!keyRef || typeof keyRef !== 'object' || typeof keyRef.descriptor !== 'string' ||
      keyRef.compactType !== MAP_KEY_COMPACT) {
    fail('Map descriptor is missing its key/value reference');
  }
  if (!valueRef || typeof valueRef !== 'object' || typeof valueRef.descriptor !== 'string' ||
      valueRef.compactType !== MAP_VALUE_COMPACT) {
    fail('Map descriptor is missing its key/value reference');
  }
  const keyDesc = descriptorById(descriptors, keyRef.descriptor);
  const valueDesc = descriptorById(descriptors, valueRef.descriptor);
  if (keyDesc.kind !== 'bytes' || keyDesc.compactType !== MAP_KEY_COMPACT || keyDesc.length !== MAP_KEY_WIDTH) {
    fail('Unsupported map key descriptor');
  }
  if (valueDesc.kind !== 'uint' || valueDesc.compactType !== MAP_VALUE_COMPACT || valueDesc.bits !== 64 ||
      valueDesc.max !== '18446744073709551615') {
    fail('Unsupported map value descriptor');
  }
  for (const desc of descriptors) {
    if (desc === map) continue;
    checkScalarDescriptor(desc, { guarded, transfer });
  }
  return { mapId: map.id, keyId: keyDesc.id, valueId: valueDesc.id };
}

/** Narrow descriptor vocabulary for the enrolled C1 field shape:
 * exactly Bytes<32>, Field, the single map and the Uint<8> cell index.
 * Guarded bundles additionally admit Bytes<10> and Boolean. */
function checkFieldScalarDescriptor(desc, { guarded = false } = {}) {
  if (!desc || typeof desc !== 'object' || Array.isArray(desc)) fail('Unsupported descriptor');
  if (desc.kind === 'map' || isMapCompactType(desc.compactType)) {
    fail('Map shape is outside the enrolled subset');
  }
  const bytes32 = desc.kind === 'bytes' && desc.compactType === MAP_KEY_COMPACT &&
    desc.length === MAP_KEY_WIDTH;
  const field = desc.kind === 'field' && desc.compactType === MAP_FIELD_VALUE_COMPACT;
  const uint8cell = desc.kind === 'uint' && desc.compactType === 'Uint<8>' &&
    desc.bits === 8 && desc.max === '255';
  const domain10 = guarded && desc.kind === 'bytes' && desc.compactType === 'Bytes<10>' &&
    desc.length === 10;
  const boolean = guarded && desc.kind === 'boolean' && desc.compactType === 'Boolean';
  if (!bytes32 && !field && !uint8cell && !domain10 && !boolean) {
    fail('Map shape is outside the enrolled subset');
  }
}

/** Validate exec descriptors for the single enrolled Field map plus its exact
 * key/value refs. Returns { mapId, keyId, valueId }. */
function checkFieldDescriptors(descriptors, { guarded = false } = {}) {
  if (!Array.isArray(descriptors)) fail('Unsupported descriptor');
  uniqueIds(descriptors.map((d) => d?.id), 'Duplicate descriptor');
  for (const desc of descriptors) {
    if (!desc || typeof desc !== 'object' || Array.isArray(desc)) fail('Unsupported descriptor');
    if (desc.kind !== 'map' && !isMapCompactType(desc.compactType)) checkFieldScalarDescriptor(desc, { guarded });
  }
  const maps = descriptors.filter((d) => d?.kind === 'map' || isMapCompactType(d?.compactType));
  if (maps.length !== 1) fail('Map shape is outside the enrolled subset');
  const map = maps[0];
  if (map.compactType !== MAP_FIELD_COMPACT || map.kind !== 'map') {
    fail('Map shape is outside the enrolled subset');
  }
  for (const key of ['bits', 'max', 'length']) {
    if (!isNullish(map[key])) fail('Map descriptor carries scalar fields');
  }
  const keyRef = map.key;
  const valueRef = map.value;
  if (!keyRef || typeof keyRef !== 'object' || typeof keyRef.descriptor !== 'string' ||
      keyRef.compactType !== MAP_KEY_COMPACT) {
    fail('Map descriptor is missing its key/value reference');
  }
  if (!valueRef || typeof valueRef !== 'object' || typeof valueRef.descriptor !== 'string' ||
      valueRef.compactType !== MAP_FIELD_VALUE_COMPACT) {
    fail('Map descriptor is missing its key/value reference');
  }
  const keyDesc = descriptorById(descriptors, keyRef.descriptor);
  const valueDesc = descriptorById(descriptors, valueRef.descriptor);
  if (keyDesc.kind !== 'bytes' || keyDesc.compactType !== MAP_KEY_COMPACT || keyDesc.length !== MAP_KEY_WIDTH) {
    fail('Unsupported map key descriptor');
  }
  if (valueDesc.kind !== 'field' || valueDesc.compactType !== MAP_FIELD_VALUE_COMPACT) {
    fail('Unsupported map value descriptor');
  }
  for (const desc of descriptors) {
    if (desc === map) continue;
    checkFieldScalarDescriptor(desc, { guarded });
  }
  return { mapId: map.id, keyId: keyDesc.id, valueId: valueDesc.id };
}

function checkCells(cells, { mapId, count = 1 }) {
  if (!Array.isArray(cells) || cells.length !== count) fail('Map shape is outside the enrolled subset');
  const names = new Set();
  cells.forEach((cell, index) => {
    if (cell?.index !== index || typeof cell.name !== 'string' || names.has(cell.name)) {
      fail('Map cell identity mismatch');
    }
    names.add(cell.name);
    if (cell.descriptor !== mapId) fail('Inconsistent ABI and execution metadata');
    const initial = cell.initial;
    if (!initial || typeof initial !== 'object' || Array.isArray(initial) ||
        initial.kind !== 'map-initial' || Object.keys(initial).length !== 1) {
      fail('Map cells require the empty-map constructor initial');
    }
  });
  return cells;
}

function wireTable(circuit) {
  const wires = circuit?.wires;
  if (!Array.isArray(wires)) fail('Unsupported execution step');
  uniqueIds(wires.map((w) => w?.id), 'Duplicate name');
  return new Map(wires.map((w) => [w.id, w]));
}

function wireTypeOf(wires, id) {
  const wire = wires.get(id);
  if (!wire || typeof wire.type !== 'string') fail('Unknown execution wire');
  return wire.type;
}

/** Standalone disclosed insert returning Unit (MAP-INSERT-ABI): exactly two
 * public inputs (one Bytes<32> key, one Uint<64> value, either order), param
 * reference copies, one query-map-insert (cell 0, disclosure true, operation
 * insert, readModifyWrite false) and a final return with wire null. */
function circuitInsertUnitShape({ circuit, cell, mapId, keyId, valueId, args }) {
  const wires = wireTable(circuit);
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT].includes(wire?.type)) {
      fail('Map shape is outside the enrolled subset');
    }
    if (wire?.type === MAP_COMPACT && wire?.constant != null) fail('Map wires carry no constant');
  }
  const ledgerMaps = [...wires.values()].filter((w) => w?.type === MAP_COMPACT && w?.role === 'ledger');
  if (ledgerMaps.length !== 1) fail('Map shape is outside the enrolled subset');
  if (ledgerMaps.some((row) => row.descriptor !== mapId)) fail('Inconsistent ABI and execution metadata');
  const selected = ledgerMaps.filter((row) => row.name === cell.compactName);
  if (selected.length !== 1) fail('Map ledger wire mismatch');
  const ledgerId = selected[0].id;
  const publicInputs = circuit?.publicInputs;
  if (!Array.isArray(publicInputs) || publicInputs.length !== 2) fail('Map shape is outside the enrolled subset');
  if (!Array.isArray(args) || args.length !== 2) fail('Map shape is outside the enrolled subset');
  const sortedArgs = [...args].map((a) => a?.compactType).sort();
  if (sortedArgs[0] !== MAP_KEY_COMPACT || sortedArgs[1] !== MAP_VALUE_COMPACT) {
    fail('Map shape is outside the enrolled subset');
  }
  const publicWires = new Set();
  for (const input of publicInputs) {
    const wire = wires.get(input?.wire);
    if (!wire) fail('Unknown execution wire');
    if (wire.role !== 'public-input') fail('Map shape is outside the enrolled subset');
    if (![MAP_KEY_COMPACT, MAP_VALUE_COMPACT].includes(wireTypeOf(wires, input.wire))) {
      fail('Map shape is outside the enrolled subset');
    }
    publicWires.add(input.wire);
  }
  const keyInput = publicInputs.find((input) => wireTypeOf(wires, input.wire) === MAP_KEY_COMPACT);
  const valueInput = publicInputs.find((input) => wireTypeOf(wires, input.wire) === MAP_VALUE_COMPACT);
  if (!keyInput || !valueInput || keyInput.wire === valueInput.wire) fail('Map shape is outside the enrolled subset');
  if (keyInput.descriptor !== keyId || valueInput.descriptor !== valueId) {
    fail('Inconsistent ABI and execution metadata');
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('Unsupported execution step');
  const inserts = [];
  const returns = [];
  const bound = new Set(publicWires);
  const defined = new Set();
  const copies = new Map();
  for (const wire of wires.values()) {
    if (wire?.role !== 'ledger' && wire?.constant != null && typeof wire?.id === 'string') {
      bound.add(wire.id);
    }
  }
  const requireBound = (id) => {
    if (typeof id !== 'string' || !bound.has(id)) fail('Execution reads an unbound wire');
  };
  const requireFreshOutput = (id) => {
    if (typeof id !== 'string' || !wires.has(id)) fail('Unknown execution wire');
    if (publicWires.has(id) || defined.has(id)) fail('Map shape rebinds an already-defined wire');
    const wire = wires.get(id);
    if (wire?.role === 'ledger' || wire?.constant != null) fail('Map shape rebinds an already-defined wire');
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step?.expr;
        if (!expr || expr.kind !== 'reference' || typeof expr.wire !== 'string' ||
            typeof step.into !== 'string') fail('Map values never flow through scalar operators');
        if (expr.wire !== ledgerId) requireBound(expr.wire);
        requireFreshOutput(step.into);
        if (wireTypeOf(wires, step.into) !== wireTypeOf(wires, expr.wire)) {
          fail('Map shape is outside the enrolled subset');
        }
        copies.set(step.into, expr.wire);
        defined.add(step.into);
        bound.add(step.into);
        break;
      }
      case 'query-map-insert': {
        if (step.cell !== 0 && step.cell !== cell.index) fail('Unknown ledger cell');
        if (step.cell !== cell.index || step.descriptor !== mapId) fail('Unknown ledger cell');
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.valueWire) !== MAP_VALUE_COMPACT) fail('Unsupported map value wire');
        if (step.disclosure !== true) fail('Map insert requires disclosure=true');
        if (step.mapWrite?.operation !== 'insert' || step.mapWrite?.readModifyWrite !== false) {
          fail('Map audit admits insert operations only');
        }
        requireBound(step.keyWire);
        requireBound(step.valueWire);
        inserts.push({ step, index });
        break;
      }
      case 'return': {
        if (step.wire !== null) fail('Map shape is outside the enrolled subset');
        returns.push({ step, index });
        break;
      }
      default:
        fail('Unsupported execution step');
    }
  });
  if (inserts.length !== 1) fail('Map shape is outside the enrolled subset');
  if (returns.length !== 1 || returns[0].index !== body.length - 1) {
    fail('Map circuits return exactly once at the body end');
  }
  const origin = (id) => {
    let current = id;
    while (copies.has(current)) current = copies.get(current);
    return current;
  };
  const [{ step: insert }] = inserts;
  if (origin(insert.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
  if (origin(insert.valueWire) !== valueInput.wire) fail('Map insert value is not the second public input');
  const consumed = new Set([keyInput.wire, valueInput.wire]);
  for (const input of publicInputs) {
    if (!consumed.has(input.wire)) fail('Map circuit leaves a public input unused');
  }
  checkTranscriptOrder({ circuit, body, publicInputs, reads: [], inserts, returns });
  return 'insert-unit';
}

/** Standalone disclosed Field insert returning Unit (MAP-DATA-INSERT):
 * exactly two public inputs (one Bytes<32> key, one Field value, either
 * order), param copies, one query-map-insert and a final null return. */
function circuitFieldInsertUnitShape({ circuit, cell, mapId, keyId, valueId, args }) {
  const wires = wireTable(circuit);
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT, MAP_FIELD_COMPACT].includes(wire?.type)) {
      fail('Map shape is outside the enrolled subset');
    }
    if (wire?.type === MAP_FIELD_COMPACT && wire?.constant != null) fail('Map wires carry no constant');
  }
  const ledgerMaps = [...wires.values()].filter((w) => w?.type === MAP_FIELD_COMPACT && w?.role === 'ledger');
  if (ledgerMaps.length !== 1) fail('Map shape is outside the enrolled subset');
  if (ledgerMaps.some((row) => row.descriptor !== mapId)) fail('Inconsistent ABI and execution metadata');
  const selected = ledgerMaps.filter((row) => row.name === cell.compactName);
  if (selected.length !== 1) fail('Map ledger wire mismatch');
  const ledgerId = selected[0].id;
  const publicInputs = circuit?.publicInputs;
  if (circuit?.returnType !== '[]' || circuit?.returnDescriptor !== null) {
    fail('Map shape is outside the enrolled subset');
  }
  if (!Array.isArray(publicInputs) || publicInputs.length !== 2) fail('Map shape is outside the enrolled subset');
  if (!Array.isArray(args) || args.length !== 2) fail('Map shape is outside the enrolled subset');
  const sortedArgs = [...args].map((a) => a?.compactType).sort();
  if (sortedArgs[0] !== MAP_KEY_COMPACT || sortedArgs[1] !== MAP_FIELD_VALUE_COMPACT) {
    fail('Map shape is outside the enrolled subset');
  }
  const publicWires = new Set();
  for (const input of publicInputs) {
    const wire = wires.get(input?.wire);
    if (!wire) fail('Unknown execution wire');
    if (wire.role !== 'public-input') fail('Map shape is outside the enrolled subset');
    if (![MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT].includes(wireTypeOf(wires, input.wire))) {
      fail('Map shape is outside the enrolled subset');
    }
    publicWires.add(input.wire);
  }
  const keyInput = publicInputs.find((input) => wireTypeOf(wires, input.wire) === MAP_KEY_COMPACT);
  const valueInput = publicInputs.find((input) => wireTypeOf(wires, input.wire) === MAP_FIELD_VALUE_COMPACT);
  if (!keyInput || !valueInput || keyInput.wire === valueInput.wire) fail('Map shape is outside the enrolled subset');
  if (keyInput.descriptor !== keyId || valueInput.descriptor !== valueId) {
    fail('Inconsistent ABI and execution metadata');
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('Unsupported execution step');
  const inserts = [];
  const returns = [];
  const bound = new Set(publicWires);
  const defined = new Set();
  const copies = new Map();
  for (const wire of wires.values()) {
    if (wire?.role !== 'ledger' && wire?.constant != null && typeof wire?.id === 'string') {
      bound.add(wire.id);
    }
  }
  const requireBound = (id) => {
    if (typeof id !== 'string' || !bound.has(id)) fail('Execution reads an unbound wire');
  };
  const requireFreshOutput = (id) => {
    if (typeof id !== 'string' || !wires.has(id)) fail('Unknown execution wire');
    if (publicWires.has(id) || defined.has(id)) fail('Map shape rebinds an already-defined wire');
    const wire = wires.get(id);
    if (wire?.role === 'ledger' || wire?.constant != null) fail('Map shape rebinds an already-defined wire');
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step?.expr;
        if (!expr || expr.kind !== 'reference' || typeof expr.wire !== 'string' ||
            typeof step.into !== 'string') fail('Map values never flow through scalar operators');
        if (expr.wire !== ledgerId) requireBound(expr.wire);
        requireFreshOutput(step.into);
        if (wireTypeOf(wires, step.into) !== wireTypeOf(wires, expr.wire)) {
          fail('Map shape is outside the enrolled subset');
        }
        copies.set(step.into, expr.wire);
        defined.add(step.into);
        bound.add(step.into);
        break;
      }
      case 'query-map-insert': {
        if (step.cell !== cell.index || step.descriptor !== mapId) fail('Unknown ledger cell');
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.valueWire) !== MAP_FIELD_VALUE_COMPACT) fail('Unsupported map value wire');
        if (step.disclosure !== true) fail('Map insert requires disclosure=true');
        if (step.mapWrite?.operation !== 'insert' || step.mapWrite?.readModifyWrite !== false) {
          fail('Map audit admits insert operations only');
        }
        requireBound(step.keyWire);
        requireBound(step.valueWire);
        inserts.push({ step, index });
        break;
      }
      case 'return': {
        if (step.wire !== null) fail('Map shape is outside the enrolled subset');
        returns.push({ step, index });
        break;
      }
      default:
        fail('Unsupported execution step');
    }
  });
  if (inserts.length !== 1) fail('Map shape is outside the enrolled subset');
  if (returns.length !== 1 || returns[0].index !== body.length - 1) {
    fail('Map circuits return exactly once at the body end');
  }
  const origin = (id) => {
    let current = id;
    while (copies.has(current)) current = copies.get(current);
    return current;
  };
  const [{ step: insert }] = inserts;
  if (origin(insert.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
  if (origin(insert.valueWire) !== valueInput.wire) fail('Map insert value is not the second public input');
  const consumed = new Set([keyInput.wire, valueInput.wire]);
  for (const input of publicInputs) {
    if (!consumed.has(input.wire)) fail('Map circuit leaves a public input unused');
  }
  checkTranscriptOrder({ circuit, body, publicInputs, reads: [], inserts, returns });
  return 'insert-unit';
}

/** Admit exactly one Field present read or one disclosed Field insert
 * followed by one Field present read on the single Map<Bytes<32>, Field>
 * cell. Unit circuits delegate to the standalone disclosed Field insert.
 * Key, value and return identity resolve through pure reference-copy aliases
 * to the public input at the actual query position. Required args are exactly
 * [Bytes<32>] for a read and [Bytes<32>, Field] in [key, value] order for an
 * insert-read, with wire roles, descriptors and order verified. No unused
 * inputs, branches, computed keys or mixed queries. */
function circuitFieldQueryShape({ circuit, cell, mapId, keyId, valueId, args }) {
  if (circuit?.returnType === '[]' && circuit?.returnDescriptor === null) {
    return circuitFieldInsertUnitShape({ circuit, cell, mapId, keyId, valueId, args });
  }
  const wires = wireTable(circuit);
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT, MAP_FIELD_COMPACT].includes(wire?.type)) {
      fail('Map shape is outside the enrolled subset');
    }
    if (wire?.type === MAP_FIELD_COMPACT && wire?.constant != null) fail('Map wires carry no constant');
  }
  const ledgerMaps = [...wires.values()].filter((w) => w?.type === MAP_FIELD_COMPACT && w?.role === 'ledger');
  if (ledgerMaps.length !== 1) fail('Map shape is outside the enrolled subset');
  if (ledgerMaps.some((row) => row.descriptor !== mapId)) fail('Inconsistent ABI and execution metadata');
  const selected = ledgerMaps.filter((row) => row.name === cell.compactName);
  if (selected.length !== 1) fail('Map ledger wire mismatch');
  const ledgerId = selected[0].id;
  const publicInputs = circuit?.publicInputs;
  if (!Array.isArray(publicInputs)) fail('Unsupported execution step');
  if (circuit?.returnType !== MAP_FIELD_VALUE_COMPACT) fail('Map shape is outside the enrolled subset');
  if (circuit?.returnDescriptor !== undefined && circuit?.returnDescriptor !== valueId) {
    fail('Inconsistent ABI and execution metadata');
  }
  const publicWires = new Set();
  for (const input of publicInputs) {
    const wire = wires.get(input?.wire);
    if (!wire) fail('Unknown execution wire');
    if (wire.role !== 'public-input') fail('Map shape is outside the enrolled subset');
    if (wireTypeOf(wires, input.wire) === MAP_FIELD_COMPACT || isMapCompactType(input?.descriptor)) {
      fail('Map public inputs are outside the enrolled subset');
    }
    publicWires.add(input.wire);
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('Unsupported execution step');
  const reads = [];
  const inserts = [];
  const returns = [];
  const bound = new Set(publicWires);
  const defined = new Set();
  const copies = new Map();
  for (const wire of wires.values()) {
    if (wire?.role !== 'ledger' && wire?.constant != null && typeof wire?.id === 'string') {
      bound.add(wire.id);
    }
  }
  const requireBound = (id) => {
    if (typeof id !== 'string' || !bound.has(id)) fail('Execution reads an unbound wire');
  };
  const requireFreshOutput = (id) => {
    if (typeof id !== 'string' || !wires.has(id)) fail('Unknown execution wire');
    if (publicWires.has(id) || defined.has(id)) {
      fail('Map shape rebinds an already-defined wire');
    }
    const wire = wires.get(id);
    if (wire?.role === 'ledger' || wire?.constant != null) {
      fail('Map shape rebinds an already-defined wire');
    }
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step?.expr;
        if (!expr || expr.kind !== 'reference' || typeof expr.wire !== 'string' ||
            typeof step.into !== 'string') {
          fail('Map values never flow through scalar operators');
        }
        if (expr.wire !== ledgerId) requireBound(expr.wire);
        requireFreshOutput(step.into);
        if (wireTypeOf(wires, step.into) !== wireTypeOf(wires, expr.wire)) {
          fail('Map shape is outside the enrolled subset');
        }
        copies.set(step.into, expr.wire);
        defined.add(step.into);
        bound.add(step.into);
        break;
      }
      case 'query-map-read': {
        if (step.cell !== cell.index || step.descriptor !== cell.descriptor) {
          fail('Unknown ledger cell');
        }
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.into) !== MAP_FIELD_VALUE_COMPACT) fail('Unsupported map value wire');
        requireBound(step.keyWire);
        requireFreshOutput(step.into);
        defined.add(step.into);
        bound.add(step.into);
        reads.push({ step, index });
        break;
      }
      case 'query-map-insert': {
        if (step.cell !== cell.index || step.descriptor !== cell.descriptor) {
          fail('Unknown ledger cell');
        }
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.valueWire) !== MAP_FIELD_VALUE_COMPACT) fail('Unsupported map value wire');
        if (step.disclosure !== true) fail('Map insert requires disclosure=true');
        if (step.mapWrite?.operation !== 'insert' || step.mapWrite?.readModifyWrite !== false) {
          fail('Map audit admits insert operations only');
        }
        requireBound(step.keyWire);
        requireBound(step.valueWire);
        inserts.push({ step, index });
        break;
      }
      case 'return': {
        if (typeof step.wire !== 'string') fail('Unsupported execution step');
        requireBound(step.wire);
        if (step.returnType !== undefined && step.returnType !== MAP_FIELD_VALUE_COMPACT) {
          fail('Map shape is outside the enrolled subset');
        }
        if (step.returnDescriptor !== undefined && step.returnDescriptor !== valueId) {
          fail('Inconsistent ABI and execution metadata');
        }
        returns.push({ step, index });
        break;
      }
      default:
        fail('Unsupported execution step');
    }
  });
  if (reads.length !== 1 || inserts.length > 1) fail('Map shape is outside the enrolled subset');
  if (returns.length !== 1 || returns[0].index !== body.length - 1) {
    fail('Map circuits return exactly once at the body end');
  }
  const [{ step: read }] = reads;
  const queryShape = inserts.length === 1 ? 'insert-present-read' : 'present-read';
  if (inserts.length === 1 && inserts[0].index > reads[0].index) {
    fail('Map shape is outside the enrolled subset');
  }
  const expectedArgs = queryShape === 'insert-present-read'
    ? [MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT]
    : [MAP_KEY_COMPACT];
  if (!Array.isArray(args) || args.length !== expectedArgs.length ||
      publicInputs.length !== expectedArgs.length) {
    fail('Map shape is outside the enrolled subset');
  }
  args.forEach((arg, order) => {
    if (arg?.compactType !== expectedArgs[order]) fail('Map shape is outside the enrolled subset');
  });
  const keyInput = publicInputs[0];
  if (keyInput?.descriptor !== keyId || wireTypeOf(wires, keyInput.wire) !== MAP_KEY_COMPACT) {
    fail('Inconsistent ABI and execution metadata');
  }
  let valueInput = null;
  if (queryShape === 'insert-present-read') {
    valueInput = publicInputs[1];
    if (valueInput?.descriptor !== valueId || wireTypeOf(wires, valueInput.wire) !== MAP_FIELD_VALUE_COMPACT) {
      fail('Inconsistent ABI and execution metadata');
    }
  }
  const origin = (id) => {
    let current = id;
    while (copies.has(current)) current = copies.get(current);
    return current;
  };
  if (origin(read.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
  const consumed = new Set([keyInput.wire]);
  if (queryShape === 'insert-present-read') {
    const [{ step: insert }] = inserts;
    if (insert.cell !== read.cell) fail('Map shape is outside the enrolled subset');
    if (origin(insert.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
    if (origin(insert.valueWire) !== valueInput.wire) {
      fail('Map insert value is not the second public input');
    }
    consumed.add(valueInput.wire);
  }
  for (const input of publicInputs) {
    if (!consumed.has(input.wire)) fail('Map circuit leaves a public input unused');
  }
  if (origin(returns[0].step.wire) !== read.into) {
    fail('Map shape is outside the enrolled subset');
  }
  checkTranscriptOrder({ circuit, body, publicInputs, reads, inserts, returns });
  return queryShape;
}

/** Admit exactly one present read, one disclosed insert followed by one
 * present read, or (with allowInsertUnit on cell 0) one standalone disclosed
 * insert returning Unit. The narrow OCaml-aligned rule: eval/query-read
 * outputs assign a wire exactly once and never overwrite a public, constant,
 * ledger or already-defined wire; exactly one return closes the body. Key,
 * value and return identity resolve through pure reference-copy aliases to
 * the public input at the actual query position, so alias wire IDs may differ
 * while the public key root stays identical. Required args are exactly
 * [Bytes<32>] for a read, [Bytes<32>, Uint<64>] for an insert-read, and
 * [Bytes<32>, Uint<64>] in either order for a standalone insert-unit, with
 * wire public roles, descriptor/ABI type and order verified. No unused
 * inputs, witness callbacks, branches, computed keys or extra/mixed queries.
 * Graph and operand identity decide; circuit names never do. */
function circuitQueryShape({ circuit, cell, mapId, keyId, valueId, args, allowInsertUnit = false }) {
  if (allowInsertUnit && cell?.index === 0 && circuit?.returnType === '[]' &&
      circuit?.returnDescriptor === null) {
    return circuitInsertUnitShape({ circuit, cell, mapId, keyId, valueId, args });
  }
  const wires = wireTable(circuit);
  for (const wire of wires.values()) {
    if ((wire?.type === MAP_COMPACT || isMapCompactType(wire?.type)) && wire?.constant != null) {
      fail('Map wires carry no constant');
    }
  }
  const ledgerMaps = [...wires.values()].filter((w) => w?.type === MAP_COMPACT && w?.role === 'ledger');
  if (ledgerMaps.length !== 1 && ledgerMaps.length !== 2) fail('Map shape is outside the enrolled subset');
  if (ledgerMaps.some((row) => row.descriptor !== mapId)) fail('Inconsistent ABI and execution metadata');
  const selected = ledgerMaps.filter((row) => row.name === cell.compactName);
  if (selected.length !== 1 || (cell.index === 0 && ledgerMaps.length === 1 &&
      selected[0] !== ledgerMaps[0])) fail('Map ledger wire mismatch');
  const ledgerId = selected[0].id;
  const publicInputs = circuit?.publicInputs;
  if (!Array.isArray(publicInputs)) fail('Unsupported execution step');
  if (circuit?.returnType !== MAP_VALUE_COMPACT) fail('Map shape is outside the enrolled subset');
  const publicWires = new Set();
  for (const input of publicInputs) {
    const wire = wires.get(input?.wire);
    if (!wire) fail('Unknown execution wire');
    if (wire.role !== 'public-input') fail('Map shape is outside the enrolled subset');
    if (wireTypeOf(wires, input.wire) === MAP_COMPACT || isMapCompactType(input?.descriptor)) {
      fail('Map public inputs are outside the enrolled subset');
    }
    publicWires.add(input.wire);
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('Unsupported execution step');
  const reads = [];
  const inserts = [];
  const returns = [];
  const bound = new Set(publicWires);
  const defined = new Set();
  const copies = new Map();
  for (const wire of wires.values()) {
    if (wire?.role !== 'ledger' && wire?.constant != null && typeof wire?.id === 'string') {
      bound.add(wire.id);
    }
  }
  const requireBound = (id) => {
    if (typeof id !== 'string' || !bound.has(id)) fail('Execution reads an unbound wire');
  };
  const requireFreshOutput = (id) => {
    if (typeof id !== 'string' || !wires.has(id)) fail('Unknown execution wire');
    if (publicWires.has(id) || defined.has(id)) {
      fail('Map shape rebinds an already-defined wire');
    }
    const wire = wires.get(id);
    if (wire?.role === 'ledger' || wire?.constant != null) {
      fail('Map shape rebinds an already-defined wire');
    }
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step?.expr;
        if (!expr || expr.kind !== 'reference' || typeof expr.wire !== 'string' ||
            typeof step.into !== 'string') {
          fail('Map values never flow through scalar operators');
        }
        // A reference to the ledger-map wire binds the non-readable cell
        // marker without reading a value; every other eval reads.
        if (expr.wire !== ledgerId) requireBound(expr.wire);
        requireFreshOutput(step.into);
        if (wireTypeOf(wires, step.into) !== wireTypeOf(wires, expr.wire)) {
          fail('Map shape is outside the enrolled subset');
        }
        copies.set(step.into, expr.wire);
        defined.add(step.into);
        bound.add(step.into);
        break;
      }
      case 'query-map-read': {
        if (step.cell !== cell.index || step.descriptor !== cell.descriptor) {
          fail('Unknown ledger cell');
        }
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.into) !== MAP_VALUE_COMPACT) fail('Unsupported map value wire');
        requireBound(step.keyWire);
        requireFreshOutput(step.into);
        defined.add(step.into);
        bound.add(step.into);
        reads.push({ step, index });
        break;
      }
      case 'query-map-insert': {
        if (step.cell !== cell.index || step.descriptor !== cell.descriptor) {
          fail('Unknown ledger cell');
        }
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.valueWire) !== MAP_VALUE_COMPACT) fail('Unsupported map value wire');
        if (step.disclosure !== true) fail('Map insert requires disclosure=true');
        if (step.mapWrite?.operation !== 'insert' || step.mapWrite?.readModifyWrite !== false) {
          fail('Map audit admits insert operations only');
        }
        requireBound(step.keyWire);
        requireBound(step.valueWire);
        inserts.push({ step, index });
        break;
      }
      case 'return': {
        if (typeof step.wire !== 'string') fail('Unsupported execution step');
        requireBound(step.wire);
        if (step.returnType !== undefined && step.returnType !== MAP_VALUE_COMPACT) {
          fail('Map shape is outside the enrolled subset');
        }
        if (step.returnDescriptor !== undefined && step.returnDescriptor !== valueId) {
          fail('Inconsistent ABI and execution metadata');
        }
        returns.push({ step, index });
        break;
      }
      default:
        fail('Unsupported execution step');
    }
  });
  if (reads.length !== 1 || inserts.length > 1) fail('Map shape is outside the enrolled subset');
  if (returns.length !== 1 || returns[0].index !== body.length - 1) {
    fail('Map circuits return exactly once at the body end');
  }
  const [{ step: read }] = reads;
  const queryShape = inserts.length === 1 ? 'insert-present-read' : 'present-read';
  if (inserts.length === 1 && inserts[0].index > reads[0].index) {
    fail('Map shape is outside the enrolled subset');
  }
  const expectedArgs = queryShape === 'insert-present-read'
    ? [MAP_KEY_COMPACT, MAP_VALUE_COMPACT]
    : [MAP_KEY_COMPACT];
  if (!Array.isArray(args) || args.length !== expectedArgs.length ||
      publicInputs.length !== expectedArgs.length) {
    fail('Map shape is outside the enrolled subset');
  }
  args.forEach((arg, order) => {
    if (arg?.compactType !== expectedArgs[order]) fail('Map shape is outside the enrolled subset');
  });
  const keyInput = publicInputs[0];
  if (keyInput?.descriptor !== keyId || wireTypeOf(wires, keyInput.wire) !== MAP_KEY_COMPACT) {
    fail('Inconsistent ABI and execution metadata');
  }
  let valueInput = null;
  if (queryShape === 'insert-present-read') {
    valueInput = publicInputs[1];
    if (valueInput?.descriptor !== valueId || wireTypeOf(wires, valueInput.wire) !== MAP_VALUE_COMPACT) {
      fail('Inconsistent ABI and execution metadata');
    }
  }
  // Reference origin resolves through the pure-copy aliases defined before
  // the actual query position to the public input identity.
  const origin = (id) => {
    let current = id;
    while (copies.has(current)) current = copies.get(current);
    return current;
  };
  if (origin(read.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
  const consumed = new Set([keyInput.wire]);
  if (queryShape === 'insert-present-read') {
    const [{ step: insert }] = inserts;
    if (insert.cell !== read.cell) fail('Map shape is outside the enrolled subset');
    if (origin(insert.keyWire) !== keyInput.wire) fail('Map query key is not the public key input');
    if (origin(insert.valueWire) !== valueInput.wire) {
      fail('Map insert value is not the second public input');
    }
    consumed.add(valueInput.wire);
  }
  for (const input of publicInputs) {
    if (!consumed.has(input.wire)) fail('Map circuit leaves a public input unused');
  }
  if (origin(returns[0].step.wire) !== read.into) {
    fail('Map shape is outside the enrolled subset');
  }
  checkTranscriptOrder({ circuit, body, publicInputs, reads, inserts, returns });
  return queryShape;
}

// Exact C2 read/compute/write/read graph. Keep the C1 classifier untouched.
function circuitRmwShape({ circuit, cell, mapId, keyId, valueId, args }) {
  const wires = wireTable(circuit);
  const type = (id) => wireTypeOf(wires, id);
  const inputs = circuit?.publicInputs;
  if (!Array.isArray(inputs) || ![1, 2].includes(inputs.length) ||
      !Array.isArray(args) || args.length !== inputs.length) fail('RMW arguments are invalid');
  if (circuit?.returnType !== MAP_VALUE_COMPACT || circuit?.returnDescriptor !== valueId) {
    fail('RMW must return Uint64');
  }
  if (args[0]?.compactType !== MAP_KEY_COMPACT ||
      (args.length === 2 && args[1]?.compactType !== MAP_VALUE_COMPACT)) {
    fail('RMW arguments are invalid');
  }
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT].includes(wire?.type)) {
      fail('RMW wire width is unsupported');
    }
    if (wire?.type === MAP_COMPACT && wire?.constant != null) fail('Map wires carry no constant');
  }
  inputs.forEach((input, index) => {
    const want = index === 0 ? keyId : valueId;
    if (input?.descriptor !== want || type(input?.wire) !== (index === 0 ? MAP_KEY_COMPACT : MAP_VALUE_COMPACT) ||
        wires.get(input.wire)?.role !== 'public-input') fail('RMW public input mismatch');
  });
  const keyInput = inputs[0].wire;
  const amountInput = inputs[1]?.wire;
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('RMW body missing');
  const defined = new Set([...wires.values()]
    .filter((wire) => wire?.role === 'public-input' || wire?.role === 'ledger' || wire?.constant != null)
    .map((wire) => wire.id));
  const copies = new Map();
  const origin = (id) => {
    const seen = new Set();
    while (copies.has(id)) {
      if (seen.has(id)) fail('RMW reference cycle');
      seen.add(id); id = copies.get(id);
    }
    return id;
  };
  const fresh = (id) => {
    if (!wires.has(id) || defined.has(id)) fail('RMW rebinds a defined wire');
    defined.add(id);
  };
  const queries = [], binaries = [], literals = new Set(), returns = [];
  const checkKey = (step) => {
    if (step.cell !== MAP_CELL || step.descriptor !== mapId ||
        type(step.keyWire) !== MAP_KEY_COMPACT || origin(step.keyWire) !== keyInput ||
        !defined.has(step.keyWire)) fail('RMW key/cell mismatch');
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step.expr;
        if (expr?.kind === 'reference') {
          if (!defined.has(expr.wire) || type(expr.wire) !== type(step.into)) fail('RMW copy mismatch');
          fresh(step.into); copies.set(step.into, expr.wire);
        } else if (expr?.kind === 'binary-op') {
          const left = expr.left?.wire, right = expr.right?.wire;
          if (!defined.has(left) || !defined.has(right) ||
              type(left) !== MAP_VALUE_COMPACT || type(right) !== MAP_VALUE_COMPACT ||
              type(step.into) !== MAP_VALUE_COMPACT) fail('RMW arithmetic type mismatch');
          const op = expr.operatorKind ?? expr.operator;
          if (!['add', '+', 'subtract', '-'].includes(op)) fail('RMW arithmetic operation unsupported');
          fresh(step.into);
          binaries.push({ output: step.into, left: origin(left), right: origin(right), op });
        } else if (expr?.kind === 'uint-literal') {
          if (type(step.into) !== MAP_VALUE_COMPACT ||
              typeof expr.value !== 'string' ||
              !/^(0|[1-9][0-9]*)$/.test(expr.value) ||
              expr.value.length > 20 ||
              BigInt(expr.value) > 18446744073709551615n) {
            fail('RMW literal must be Uint64');
          }
          fresh(step.into); literals.add(step.into);
        } else fail('RMW admits only copies and checked arithmetic');
        break;
      }
      case 'query-map-read':
        checkKey(step);
        if (type(step.into) !== MAP_VALUE_COMPACT) fail('RMW read type mismatch');
        fresh(step.into); queries.push({ step, index });
        break;
      case 'query-map-insert': {
        checkKey(step);
        if (type(step.valueWire) !== MAP_VALUE_COMPACT || !defined.has(step.valueWire) ||
            step.disclosure !== true) fail('RMW insert value/disclosure mismatch');
        const m = step.mapWrite;
        if (!['add', 'subtract'].includes(m?.operation) ||
            m.sourceOperation !== m.operation || m.operationSemantics !== 'read-modify-write' ||
            m.readModifyWrite !== true ||
            m.readModifyOperator !== (m.operation === 'add' ? '+' : '-')) {
          fail('RMW mapWrite metadata mismatch');
        }
        queries.push({ step, index });
        break;
      }
      case 'return':
        if (!defined.has(step.wire)) fail('RMW return reads an unbound wire');
        returns.push({ step, index }); break;
      default: fail('RMW contains unsupported step');
    }
  });
  if (queries.length !== 3 || queries[0].step.step !== 'query-map-read' ||
      queries[1].step.step !== 'query-map-insert' || queries[2].step.step !== 'query-map-read' ||
      binaries.length !== 1 || returns.length !== 1 || returns[0].index !== body.length - 1) {
    fail('RMW requires read, arithmetic, insert, final read, return');
  }
  const [oldRead, insert, finalRead] = queries.map((q) => q.step);
  const arithmetic = binaries[0];
  if (origin(insert.valueWire) !== arithmetic.output || arithmetic.left !== oldRead.into ||
      !(insert.mapWrite.operation === 'add' ? ['add', '+'] : ['subtract', '-']).includes(arithmetic.op)) {
    fail('RMW insert value is not old-value arithmetic');
  }
  if (amountInput !== undefined) {
    if (arithmetic.right !== amountInput) fail('RMW amount is not its public Uint64 input');
  } else {
    const constant = wires.get(arithmetic.right)?.constant;
    if (!literals.has(arithmetic.right) &&
        (constant?.kind !== 'uint' || typeof constant.value !== 'string' ||
         !/^(0|[1-9][0-9]*)$/.test(constant.value) ||
         constant.value.length > 20 ||
         BigInt(constant.value) > 18446744073709551615n)) {
      fail('RMW amount is not a Uint64 literal');
    }
  }
  if (origin(returns[0].step.wire) !== finalRead.into) fail('RMW returns wrong wire');
  checkTranscriptOrder({ circuit, body, publicInputs: inputs,
    reads: [queries[0], queries[2]], inserts: [queries[1]], returns });
  return insert.mapWrite.operation === 'add' ? 'credit-present-read' : 'debit-present-read';
}

function circuitTransferShape({ circuit, cell, mapId, keyId, valueId, args }) {
  const wires = wireTable(circuit);
  const type = (id) => wireTypeOf(wires, id);
  const inputs = circuit?.publicInputs;
  if (!Array.isArray(inputs) || inputs.length !== 3 || !Array.isArray(args) || args.length !== 3 ||
      args[0]?.compactType !== MAP_KEY_COMPACT || args[1]?.compactType !== MAP_KEY_COMPACT ||
      args[2]?.compactType !== MAP_VALUE_COMPACT ||
      circuit.returnType !== MAP_VALUE_COMPACT || circuit.returnDescriptor !== valueId) {
    fail('Transfer arguments/return mismatch');
  }
  inputs.forEach((input, index) => {
    const expected = index === 2 ? MAP_VALUE_COMPACT : MAP_KEY_COMPACT;
    if (input?.descriptor !== (index === 2 ? valueId : keyId) ||
        type(input.wire) !== expected || wires.get(input.wire)?.role !== 'public-input') {
      fail('Transfer public input mismatch');
    }
  });
  const [sourceKey, targetKey, amount] = inputs.map((input) => input.wire);
  if (sourceKey === targetKey) fail('Transfer keys must be distinct public inputs');
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT, 'Boolean'].includes(wire?.type) ||
        (wire?.type === MAP_COMPACT && wire.constant != null)) {
      fail('Transfer wire width is outside the enrolled subset');
    }
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || !body.length) fail('Transfer body missing');
  const defined = new Set([...wires.values()]
    .filter((wire) => wire?.role === 'public-input' || wire?.role === 'ledger' || wire?.constant != null)
    .map((wire) => wire.id));
  const aliases = new Map();
  const origin = (id) => {
    const seen = new Set();
    while (aliases.has(id)) {
      if (seen.has(id)) fail('Transfer reference cycle');
      seen.add(id); id = aliases.get(id);
    }
    return id;
  };
  const bound = (id) => {
    if (!wires.has(id) || !defined.has(id)) fail('Transfer reads an unbound wire');
  };
  const fresh = (id) => {
    if (!wires.has(id) || defined.has(id)) fail('Transfer rebinds a defined wire');
    defined.add(id);
  };
  let guard = null;
  const binaries = [], queries = [], returns = [];
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step.expr;
        if (expr?.kind === 'reference') {
          bound(expr.wire);
          if (type(expr.wire) !== type(step.into)) fail('Transfer reference width mismatch');
          fresh(step.into); aliases.set(step.into, expr.wire);
        } else if (expr?.kind === 'binary-op') {
          const left = expr.left?.wire, right = expr.right?.wire;
          bound(left); bound(right);
          const op = expr.operatorKind ?? expr.operator;
          if (['equal', '=='].includes(op)) {
            if (guard || queries.length || type(step.into) !== 'Boolean' ||
                origin(left) !== sourceKey || origin(right) !== targetKey) {
              fail('Transfer guard must compare source and target keys before reads');
            }
            fresh(step.into); guard = { wire: step.into, checked: false };
          } else if (['subtract', '-', 'add', '+'].includes(op)) {
            if (!guard?.checked || queries.length > 2 || type(step.into) !== MAP_VALUE_COMPACT ||
                type(left) !== MAP_VALUE_COMPACT || type(right) !== MAP_VALUE_COMPACT) {
              fail('Transfer arithmetic must precede both writes');
            }
            fresh(step.into);
            binaries.push({ output: step.into, left: origin(left), right: origin(right), op, index });
          } else fail('Transfer expression operator unsupported');
        } else fail('Transfer expression unsupported');
        break;
      }
      case 'assign':
        bound(step.valueWire);
        if (type(step.targetWire) !== type(step.valueWire) ||
            type(step.targetWire) === MAP_COMPACT || step.disclosure !== false) {
          fail('Transfer local assignment mismatch');
        }
        fresh(step.targetWire); aliases.set(step.targetWire, step.valueWire);
        break;
      case 'if':
        bound(step.conditionWire);
        if (!guard || guard.checked || origin(step.conditionWire) !== guard.wire || queries.length ||
            !Array.isArray(step.then) || step.then.length !== 1 ||
            step.then[0]?.step !== 'fail' || typeof step.then[0].code !== 'string' ||
            typeof step.then[0].reason !== 'string' ||
            !Array.isArray(step.else) || step.else.length !== 0) {
          fail('Transfer equal-key guard must reject');
        }
        guard.checked = true;
        break;
      case 'query-map-read':
      case 'query-map-insert': {
        if (!guard?.checked || step.cell !== MAP_CELL || step.descriptor !== mapId) {
          fail('Transfer key guard/cell mismatch');
        }
        bound(step.keyWire);
        if (type(step.keyWire) !== MAP_KEY_COMPACT) fail('Transfer key width mismatch');
        if (step.step === 'query-map-read') {
          if (type(step.into) !== MAP_VALUE_COMPACT) fail('Transfer read width mismatch');
          fresh(step.into);
        } else {
          bound(step.valueWire);
          if (type(step.valueWire) !== MAP_VALUE_COMPACT || step.disclosure !== true) {
            fail('Transfer writes require disclosed Uint64 values');
          }
          const m = step.mapWrite;
          if (!['subtract', 'add'].includes(m?.operation) ||
              m.sourceOperation !== m.operation || m.operationSemantics !== 'read-modify-write' ||
              m.readModifyWrite !== true ||
              m.readModifyOperator !== (m.operation === 'subtract' ? '-' : '+')) {
            fail('Transfer mapWrite metadata mismatch');
          }
        }
        queries.push({ step, index, key: origin(step.keyWire),
          value: step.step === 'query-map-read' ? step.into : origin(step.valueWire) });
        break;
      }
      case 'return':
        bound(step.wire); returns.push({ step, index }); break;
      default: fail('Transfer contains an unsupported execution step');
    }
  });
  if (!guard?.checked || queries.length !== 5 || binaries.length !== 2 || returns.length !== 1 ||
      returns[0].index !== body.length - 1) fail('Transfer graph incomplete');
  const [sourceRead, targetRead, sourceWrite, targetWrite, targetPost] = queries;
  if (sourceRead.step.step !== 'query-map-read' || targetRead.step.step !== 'query-map-read' ||
      sourceWrite.step.step !== 'query-map-insert' || targetWrite.step.step !== 'query-map-insert' ||
      targetPost.step.step !== 'query-map-read' ||
      sourceRead.key !== sourceKey || targetRead.key !== targetKey ||
      sourceWrite.key !== sourceKey || targetWrite.key !== targetKey || targetPost.key !== targetKey ||
      sourceWrite.step.mapWrite.operation !== 'subtract' ||
      targetWrite.step.mapWrite.operation !== 'add') {
    fail('Transfer query order/key mismatch');
  }
  const subtract = binaries.find((row) => ['subtract', '-'].includes(row.op));
  const add = binaries.find((row) => ['add', '+'].includes(row.op));
  if (!subtract || !add || subtract.output !== sourceWrite.value || add.output !== targetWrite.value ||
      subtract.left !== sourceRead.value || add.left !== targetRead.value ||
      subtract.right !== amount || add.right !== amount ||
      subtract.index >= sourceWrite.index || add.index >= sourceWrite.index) {
    fail('Transfer writes must use preflight old-value arithmetic');
  }
  if (origin(returns[0].step.wire) !== targetPost.value) {
    fail('Transfer must return target post-read');
  }
  checkTranscriptOrder({ circuit, body, publicInputs: inputs,
    reads: [sourceRead, targetRead, targetPost], inserts: [sourceWrite, targetWrite], returns });
  return 'transfer-present-read';
}

function circuitCrossCellTransferShape({ circuit, mapId, keyId, valueId, args }) {
  const wires = wireTable(circuit);
  const type = (id) => wireTypeOf(wires, id);
  const inputs = circuit?.publicInputs;
  if (!Array.isArray(inputs) || inputs.length !== 2 || !Array.isArray(args) || args.length !== 2 ||
      args[0]?.compactType !== MAP_KEY_COMPACT || args[1]?.compactType !== MAP_VALUE_COMPACT ||
      circuit.returnType !== MAP_VALUE_COMPACT || circuit.returnDescriptor !== valueId) {
    fail('Cross-cell transfer arguments/return mismatch');
  }
  inputs.forEach((input, index) => {
    const expected = index === 0 ? MAP_KEY_COMPACT : MAP_VALUE_COMPACT;
    if (input?.descriptor !== (index === 0 ? keyId : valueId) || type(input.wire) !== expected ||
        wires.get(input.wire)?.role !== 'public-input') fail('Cross-cell public input mismatch');
  });
  const [key, amount] = inputs.map((input) => input.wire);
  for (const wire of wires.values()) {
    if (![MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT].includes(wire?.type) ||
        (wire?.type === MAP_COMPACT && wire.constant != null)) {
      fail('Cross-cell transfer wire width mismatch');
    }
  }
  const body = circuit?.body;
  if (!Array.isArray(body) || !body.length) fail('Cross-cell transfer body missing');
  const defined = new Set([...wires.values()]
    .filter((wire) => wire?.role === 'public-input' || wire?.role === 'ledger' || wire?.constant != null)
    .map((wire) => wire.id));
  const aliases = new Map(), binaries = [], queries = [], returns = [];
  const origin = (id) => {
    const seen = new Set();
    while (aliases.has(id)) {
      if (seen.has(id)) fail('Cross-cell alias cycle');
      seen.add(id); id = aliases.get(id);
    }
    return id;
  };
  const bound = (id) => {
    if (!wires.has(id) || !defined.has(id)) fail('Cross-cell transfer reads an unbound wire');
  };
  const fresh = (id) => {
    if (!wires.has(id) || defined.has(id)) fail('Cross-cell transfer rebinds a wire');
    defined.add(id);
  };
  body.forEach((step, index) => {
    switch (step?.step) {
      case 'eval': {
        const expr = step.expr;
        if (expr?.kind === 'reference') {
          bound(expr.wire);
          if (type(expr.wire) !== type(step.into)) fail('Cross-cell reference width mismatch');
          fresh(step.into); aliases.set(step.into, expr.wire);
        } else if (expr?.kind === 'binary-op') {
          const left = expr.left?.wire, right = expr.right?.wire;
          bound(left); bound(right);
          const op = expr.operatorKind ?? expr.operator;
          if (!['subtract', '-', 'add', '+'].includes(op) || queries.length > 2 ||
              type(step.into) !== MAP_VALUE_COMPACT || type(left) !== MAP_VALUE_COMPACT ||
              type(right) !== MAP_VALUE_COMPACT) fail('Cross-cell arithmetic must precede writes');
          fresh(step.into);
          binaries.push({ output: step.into, left: origin(left), right: origin(right), op, index });
        } else fail('Cross-cell transfer expression unsupported');
        break;
      }
      case 'assign':
        bound(step.valueWire);
        if (type(step.targetWire) !== type(step.valueWire) ||
            type(step.targetWire) === MAP_COMPACT || step.disclosure !== false) {
          fail('Cross-cell local assignment mismatch');
        }
        fresh(step.targetWire); aliases.set(step.targetWire, step.valueWire); break;
      case 'query-map-read':
      case 'query-map-insert': {
        if (![0, 1].includes(step.cell) || step.descriptor !== mapId) {
          fail('Cross-cell query cell/descriptor mismatch');
        }
        bound(step.keyWire);
        if (type(step.keyWire) !== MAP_KEY_COMPACT || origin(step.keyWire) !== key) {
          fail('Cross-cell query key must be the public key');
        }
        if (step.step === 'query-map-read') {
          if (type(step.into) !== MAP_VALUE_COMPACT) fail('Cross-cell read width mismatch');
          fresh(step.into);
        } else {
          bound(step.valueWire);
          if (type(step.valueWire) !== MAP_VALUE_COMPACT || step.disclosure !== true) {
            fail('Cross-cell writes require disclosed Uint64 values');
          }
          const operation = step.cell === 0 ? 'subtract' : 'add';
          const m = step.mapWrite;
          if (m?.operation !== operation || m.sourceOperation !== operation ||
              m.operationSemantics !== 'read-modify-write' || m.readModifyWrite !== true ||
              m.readModifyOperator !== (step.cell === 0 ? '-' : '+')) {
            fail('Cross-cell mapWrite metadata mismatch');
          }
        }
        queries.push({ step, index, value: step.step === 'query-map-read' ? step.into : origin(step.valueWire) });
        break;
      }
      case 'return':
        bound(step.wire); returns.push({ step, index }); break;
      default: fail('Cross-cell transfer contains an unsupported execution step');
    }
  });
  if (queries.length !== 5 || binaries.length !== 2 || returns.length !== 1 ||
      returns[0].index !== body.length - 1) fail('Cross-cell graph incomplete');
  const [old0, old1, write0, write1, post1] = queries;
  if (old0.step.step !== 'query-map-read' || old0.step.cell !== 0 ||
      old1.step.step !== 'query-map-read' || old1.step.cell !== 1 ||
      write0.step.step !== 'query-map-insert' || write0.step.cell !== 0 ||
      write1.step.step !== 'query-map-insert' || write1.step.cell !== 1 ||
      post1.step.step !== 'query-map-read' || post1.step.cell !== 1) {
    fail('Cross-cell query order mismatch');
  }
  const subtract = binaries.find((row) => ['subtract', '-'].includes(row.op));
  const add = binaries.find((row) => ['add', '+'].includes(row.op));
  if (!subtract || !add || subtract.output !== write0.value || add.output !== write1.value ||
      subtract.left !== old0.value || add.left !== old1.value ||
      subtract.right !== amount || add.right !== amount ||
      subtract.index >= write0.index || add.index >= write0.index ||
      origin(returns[0].step.wire) !== post1.value) {
    fail('Cross-cell writes require preflight old-value arithmetic and target post-read');
  }
  checkTranscriptOrder({ circuit, body, publicInputs: inputs,
    reads: [old0, old1, post1], inserts: [write0, write1], returns });
  return 'cross-cell-transfer-present-read';
}

function circuitGuardedShape({ circuit, cell, mapId, keyId, valueId, args, descriptors,
  crossCell, transfer }) {
  const body = circuit?.body;
  if (!Array.isArray(body)) fail('Guarded map body missing');
  const firstRead = body.findIndex((step) => step?.step === 'query-map-read');
  if (firstRead < 0) fail('Guarded RMW needs a map read');
  const guardIndex = body.findIndex((step) => step?.step === 'if');
  if (guardIndex < 0 || guardIndex >= firstRead) fail('Guarded RMW guard must precede map read');
  const suffixStart = guardIndex + 1;
  const prefix = body.slice(0, suffixStart), suffix = body.slice(suffixStart);
  const wires = wireTable(circuit), type = (id) => wireTypeOf(wires, id);
  const keyInput = circuit?.publicInputs?.[0]?.wire;
  if (type(keyInput) !== MAP_KEY_COMPACT) fail('Guarded RMW public key mismatch');
  const defined = new Set([...wires.values()]
    .filter((wire) => wire?.role === 'public-input' || wire?.role === 'ledger' || wire?.constant != null)
    .map((wire) => wire.id));
  const aliases = new Map();
  const origin = (id) => {
    const seen = new Set();
    while (aliases.has(id)) {
      if (seen.has(id)) fail('Guarded RMW alias cycle');
      seen.add(id); id = aliases.get(id);
    }
    return id;
  };
  const fresh = (id) => {
    if (!wires.has(id) || defined.has(id)) fail('Guarded RMW rebinds a wire');
    defined.add(id);
  };
  const bound = (id) => { if (!defined.has(id)) fail('Guarded RMW reads an unbound wire'); };
  let witness = null, hash = null, mismatch = null, guarded = false;
  prefix.forEach((step, index) => {
    if (guarded) fail('Guarded RMW has work between guard and map read');
    switch (step?.step) {
      case 'witness': {
        if (witness || step.target !== 'GET-LOCAL-WITNESS' ||
            step.compactTarget !== 'get_local_witness' ||
            !Array.isArray(step.args) || step.args.length !== 0 ||
            step.returnType !== MAP_KEY_COMPACT || step.returnDescriptor !== keyId ||
            type(step.into) !== MAP_KEY_COMPACT) {
          fail('Guarded RMW witness mismatch');
        }
        fresh(step.into); witness = { wire: step.into, index };
        break;
      }
      case 'eval': {
        const expr = step.expr;
        if (expr?.kind === 'reference') {
          bound(expr.wire);
          if (type(expr.wire) !== type(step.into)) fail('Guarded RMW reference type mismatch');
          fresh(step.into); aliases.set(step.into, expr.wire);
        } else if (expr?.kind === 'persistent-hash') {
          if (hash || type(step.into) !== MAP_KEY_COMPACT ||
              !Array.isArray(expr.inputs) || expr.inputs.length !== 2 || !witness) {
            fail('Guarded RMW hash mismatch');
          }
          const [domain, secret] = expr.inputs;
          bound(domain?.wire); bound(secret?.wire);
          const domainRoot = wires.get(origin(domain.wire));
          const domainDescriptor = descriptorById(descriptors, domain.descriptor);
          if (type(domain.wire) !== 'Bytes<10>' || domainDescriptor.kind !== 'bytes' ||
              domainDescriptor.compactType !== 'Bytes<10>' || domainDescriptor.length !== 10 ||
              secret.descriptor !== keyId || type(secret.wire) !== MAP_KEY_COMPACT ||
              origin(secret.wire) !== witness.wire ||
              domainRoot?.constant?.kind !== 'bytes' ||
              domainRoot.constant.hex !== '62626f6172643a706b3a') {
            fail('Guarded RMW hash inputs mismatch');
          }
          fresh(step.into); hash = step.into;
        } else if (expr?.kind === 'binary-op') {
          if (mismatch || type(step.into) !== 'Boolean') fail('Guarded RMW comparison mismatch');
          const left = expr.left?.wire, right = expr.right?.wire;
          bound(left); bound(right);
          if (!['not-equal', '!='].includes(expr.operatorKind ?? expr.operator) ||
              origin(left) !== hash || origin(right) !== keyInput) {
            fail('Guarded RMW comparison must bind hash to public key');
          }
          fresh(step.into); mismatch = step.into;
        } else fail('Guarded RMW prelude expression unsupported');
        break;
      }
      case 'assign': {
        const target = step.targetWire, value = step.valueWire;
        bound(value);
        if (type(target) !== MAP_KEY_COMPACT || type(value) !== MAP_KEY_COMPACT ||
            step.disclosure !== false || origin(value) !== hash) {
          fail('Guarded RMW derived-key assignment mismatch');
        }
        fresh(target); aliases.set(target, value);
        break;
      }
      case 'if': {
        bound(step.conditionWire);
        if (origin(step.conditionWire) !== mismatch ||
            !Array.isArray(step.then) || step.then.length !== 1 ||
            step.then[0]?.step !== 'fail' || typeof step.then[0]?.code !== 'string' ||
            typeof step.then[0]?.reason !== 'string' ||
            !Array.isArray(step.else) || step.else.length !== 0) {
          fail('Guarded RMW guard must reject a mismatched key');
        }
        guarded = true;
        break;
      }
      default: fail('Guarded RMW prelude step unsupported');
    }
  });
  if (!witness || !hash || !mismatch || !guarded) fail('Guarded RMW prelude incomplete');
  for (const step of suffix) {
    if (['eval', 'query-map-read'].includes(step?.step) && defined.has(step.into)) {
      fail('Guarded RMW suffix rebinds a pre-guard wire');
    }
  }
  const transcript = circuit?.transcriptOrder;
  if (!Array.isArray(transcript)) fail('Guarded RMW transcript missing');
  transcript.forEach((row, seq) => {
    if (row?.seq !== seq) fail('Guarded RMW transcript sequence mismatch');
  });
  const witnessEvents = transcript.filter((row) => row?.kind === 'witness');
  if (witnessEvents.length !== 1 || witnessEvents[0].compactTarget !== 'get_local_witness' ||
      witnessEvents[0].stepIndex !== `body[${witness.index}]` ||
      witnessEvents[0].seq !== circuit.publicInputs.length) {
    fail('Guarded RMW witness transcript mismatch');
  }
  const projectedTranscript = transcript.filter((row) => row?.kind !== 'witness').map((row, seq) => {
    if (row.stepIndex === undefined) return { ...row, seq };
    const match = /^body\[([0-9]+)\]$/.exec(row.stepIndex);
    if (!match || Number(match[1]) < suffixStart) fail('Guarded RMW unexpected prefix transcript');
    return { ...row, seq, stepIndex: `body[${Number(match[1]) - suffixStart}]` };
  });
  const projected = { ...circuit, body: suffix,
    wires: circuit.wires.filter((wire) =>
      [MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT,
        ...(transfer && !crossCell ? ['Boolean'] : [])].includes(wire?.type)),
    transcriptOrder: projectedTranscript };
  const shape = crossCell
    ? circuitCrossCellTransferShape({ circuit: projected, mapId, keyId, valueId, args })
    : transfer
      ? circuitTransferShape({ circuit: projected, cell, mapId, keyId, valueId, args })
      : circuitRmwShape({ circuit: projected, cell, mapId, keyId, valueId, args });
  return `guarded-${shape}`;
}

/** The emitted transcript order restates the actual body: public inputs in
 * order, then each map query and the single return at its body index. */
function checkTranscriptOrder({ circuit, body, publicInputs, reads, inserts, returns }) {
  const expected = publicInputs.map((input, seq) => ({
    seq, kind: 'input', wire: input.wire, descriptor: input.descriptor,
  }));
  const queries = new Map([...reads, ...inserts].map(({ step, index }) => [index, step]));
  body.forEach((step, index) => {
    if (queries.has(index)) {
      expected.push({ seq: expected.length, kind: step.step, cell: step.cell,
        stepIndex: `body[${index}]` });
    } else if (index === returns[0].index) {
      expected.push({ seq: expected.length, kind: 'return', stepIndex: `body[${index}]` });
    }
  });
  const actual = circuit?.transcriptOrder;
  if (!Array.isArray(actual) || actual.length !== expected.length) {
    fail('Inconsistent execution transcript');
  }
  actual.forEach((entry, index) => {
    const want = expected[index];
    if (!entry || typeof entry !== 'object' || Array.isArray(entry)) {
      fail('Inconsistent execution transcript');
    }
    if (JSON.stringify(Object.keys(entry).sort()) !== JSON.stringify(Object.keys(want).sort())) {
      fail('Inconsistent execution transcript');
    }
    for (const key of Object.keys(want)) {
      if (entry[key] !== want[key]) fail('Inconsistent execution transcript');
    }
  });
  return true;
}

/** Reconstruct the exact shared capability from validated ABI+exec. Scalar
 * contracts return null; anything outside the single enrolled cell refuses. */
export function deriveMapCapability({ abi, exec } = {}) {
  const decl = abi?.declarationAbi;
  const storage = decl?.storage;
  const entries = decl?.entries;
  if (!Array.isArray(storage) || !Array.isArray(entries)) fail('Missing ABI declarations');
  const descriptors = exec?.descriptors;
  const cells = exec?.cells;
  const circuits = exec?.circuits;
  if (!Array.isArray(descriptors) || !Array.isArray(cells) || !Array.isArray(circuits)) {
    fail('Unsupported descriptor');
  }
  const mapRows = storage.filter((row) => isMapStorageRow(row));
  if (mapRows.length === 1 && mapRows[0]?.compactType === MAP_FIELD_COMPACT) {
    return deriveFieldMapCapability({ abi, exec });
  }
  const hasGuard = circuits.some((circuit) => circuit?.body?.some((step) => step?.step === 'witness'));
  if (!Array.isArray(decl?.witnessCallbacks)) fail('Missing witness callbacks');
  if (hasGuard) {
    const [callback] = decl.witnessCallbacks;
    if (decl.witnessCallbacks.length !== 1 || callback?.sourceName !== 'GET-LOCAL-WITNESS' ||
        callback?.compactName !== 'get_local_witness' || callback?.returnType !== MAP_KEY_COMPACT ||
        !Array.isArray(callback?.arguments) || callback.arguments.length !== 0) {
      fail('Guarded map requires the enrolled Bytes32 witness callback');
    }
  } else if (decl.witnessCallbacks.length !== 0) {
    fail('Witness callbacks are outside the enrolled subset');
  }
  const hasTransfer = circuits.some((circuit) =>
    circuit?.body?.filter((step) => step?.step === 'query-map-insert').length === 2);
  const hasRmwBundle = circuits.some((circuit) =>
    circuit?.body?.some((step) =>
      step?.step === 'query-map-insert' && step?.mapWrite?.readModifyWrite === true));
  const { mapId, keyId, valueId } = checkDescriptors(descriptors,
    { guarded: hasGuard, transfer: hasTransfer });
  const dcell = descriptors.find((d) => d?.id === 'dcell');
  if (!dcell || dcell.kind !== 'uint' || dcell.compactType !== 'Uint<8>' ||
      dcell.bits !== 8 || dcell.max !== '255') {
    fail('Map shape is outside the enrolled subset');
  }
  const crossCell = cells.length === 2;
  if (crossCell && !hasTransfer) fail('Cross-cell transfer bundle mismatch');
  const checkedCells = checkCells(cells, { mapId, count: crossCell ? 2 : 1 });
  const ledgerRows = storage.filter((row) => row?.storage === 'ledger');
  if (ledgerRows.length !== checkedCells.length) fail('Map shape is outside the enrolled subset');
  ledgerRows.forEach((row, index) => {
    checkMapStorageRow(row);
    if (row.compactType !== MAP_COMPACT || row.compactName !== checkedCells[index].compactName ||
        row.sourceName !== checkedCells[index].name) {
      fail('Inconsistent ABI and execution metadata');
    }
  });
  for (const row of storage) {
    if (ledgerRows.includes(row)) continue;
    if (isMapStorageRow(row)) fail('Map shape is outside the enrolled subset');
    checkScalarWireRow(row);
  }
  if (circuits.length === 0) fail('Map shape is outside the enrolled subset');
  const seen = new Set();
  let hasRmw = false;
  const capabilityCircuits = circuits.map((circuit) => {
    const compactName = circuit?.compactName;
    if (typeof compactName !== 'string' || !compactName || seen.has(compactName)) {
      fail('Map shape is outside the enrolled subset');
    }
    seen.add(compactName);
    const entry = entries.find((row) => row?.compactName === compactName);
    if (!entry) fail('Missing matching ABI row');
    if (entry.returnType !== MAP_VALUE_COMPACT && entry.returnType !== '[]') {
      fail('Map arguments and results are unsupported');
    }
    checkScalarWireRow(entry);
    const args = entry.publicArgs;
    if (!Array.isArray(args)) fail('Missing public argument declarations');
    for (const arg of args) checkScalarWireRow(arg);
    const inputs = circuit.publicInputs ?? [];
    if (inputs.length !== args.length) fail('Inconsistent ABI and execution metadata');
    inputs.forEach((input, order) => {
      if (input?.order !== order) fail('Inconsistent ABI and execution metadata');
      const arg = args[order];
      if (input?.compactName !== arg.compactName || input?.name !== arg.sourceName) {
        fail('Inconsistent ABI and execution metadata');
      }
    });
    const guarded = circuit?.body?.some((step) => step?.step === 'witness');
    const rmw = circuit?.body?.some((step) =>
      step?.step === 'query-map-insert' && step?.mapWrite?.readModifyWrite === true);
    const transfer = circuit?.body?.filter((step) => step?.step === 'query-map-insert').length === 2;
    if (hasTransfer && guarded && !transfer) {
      fail('Every guarded circuit in a transfer bundle must be the checked two-write transfer');
    }
    const helperCell = crossCell ? checkedCells[circuit?.body?.find((step) =>
      step?.step === 'query-map-read' || step?.step === 'query-map-insert')?.cell] : checkedCells[0];
    if (!helperCell) fail('Map query cell is outside the enrolled subset');
    const queryShape = guarded
      ? circuitGuardedShape({ circuit, cell: helperCell, mapId, keyId, valueId, args,
          descriptors, crossCell, transfer })
      : crossCell && transfer
      ? circuitCrossCellTransferShape({ circuit, mapId, keyId, valueId, args })
      : transfer ? circuitTransferShape({ circuit, cell: helperCell, mapId, keyId, valueId, args })
      : rmw
        ? (hasGuard || hasTransfer ? fail('Mixed RMW bundle is outside the enrolled subset') :
          circuitRmwShape({ circuit, cell: helperCell, mapId, keyId, valueId, args }))
        : (() => {
          const shape = circuitQueryShape({ circuit: hasGuard ? { ...circuit, wires: circuit.wires.filter((wire) =>
              [MAP_KEY_COMPACT, MAP_VALUE_COMPACT, MAP_COMPACT].includes(wire?.type)) } : circuit,
            cell: helperCell, mapId, keyId, valueId, args,
            allowInsertUnit: !hasGuard && !hasTransfer && !crossCell && !hasRmwBundle && !transfer && !rmw && !guarded });
          if (shape === 'insert-unit' && (hasGuard || hasTransfer || crossCell || hasRmwBundle || transfer || rmw || guarded)) {
            fail('Map shape is outside the enrolled subset');
          }
          if (shape === 'insert-unit' && entry.returnType !== '[]') {
            fail('Map arguments and results are unsupported');
          }
          if (shape !== 'insert-unit' && entry.returnType !== MAP_VALUE_COMPACT) {
            fail('Map arguments and results are unsupported');
          }
          return shape;
        })();
    hasRmw ||= rmw;
    return { compactName, queryShape: crossCell && !transfer
      ? `cell${helperCell.index}-${queryShape}` : queryShape };
  });
  return {
    id: crossCell ? (hasGuard ? MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID : MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID) :
      hasGuard ? (hasTransfer ? MAP_GUARDED_TRANSFER_CAPABILITY_ID : MAP_GUARDED_RMW_CAPABILITY_ID) :
      hasTransfer ? MAP_TRANSFER_CAPABILITY_ID :
      hasRmw ? MAP_RMW_CAPABILITY_ID : MAP_CAPABILITY_ID,
    ...(crossCell ? { cells: [0, 1] } : { cell: MAP_CELL }),
    keyWidth: MAP_KEY_WIDTH,
    valueWidth: MAP_VALUE_WIDTH,
    circuits: capabilityCircuits,
  };
}

/** Guarded C3 Field prelude plus suffix. The prefix binds the enrolled
 * witness, hashes it with the fixed Bytes<10> domain, compares against the
 * public Bytes<32> key and fails on mismatch; the suffix is a standalone
 * Field query shape checked without guard wires. */
function circuitGuardedFieldShape({ circuit, cell, mapId, keyId, valueId, args, descriptors, entry }) {
  const body = circuit?.body;
  if (!Array.isArray(body)) fail('Guarded field map body missing');
  const firstQuery = body.findIndex((step) => step?.step === 'query-map-insert' || step?.step === 'query-map-read');
  if (firstQuery < 0) fail('Guarded field map needs a map query');
  const guardIndex = body.findIndex((step) => step?.step === 'if');
  if (guardIndex < 0 || guardIndex >= firstQuery) fail('Guarded field map guard must precede map access');
  const suffixStart = guardIndex + 1;
  const prefix = body.slice(0, suffixStart);
  const suffix = body.slice(suffixStart);
  const wires = wireTable(circuit);
  const type = (id) => wireTypeOf(wires, id);
  const keyInput = circuit?.publicInputs?.[0]?.wire;
  if (typeof keyInput !== 'string' || type(keyInput) !== MAP_KEY_COMPACT) {
    fail('Guarded field map public key mismatch');
  }
  if (!Array.isArray(args) || args[0]?.compactType !== MAP_KEY_COMPACT) {
    fail('Map shape is outside the enrolled subset');
  }
  const defined = new Set([...wires.values()]
    .filter((wire) => wire?.role === 'public-input' || wire?.role === 'ledger' || wire?.constant != null)
    .map((wire) => wire.id));
  const aliases = new Map();
  const origin = (id) => {
    const seen = new Set();
    while (aliases.has(id)) {
      if (seen.has(id)) fail('Guarded field map alias cycle');
      seen.add(id); id = aliases.get(id);
    }
    return id;
  };
  const fresh = (id) => {
    if (!wires.has(id) || defined.has(id)) fail('Guarded field map rebinds a wire');
    defined.add(id);
  };
  const bound = (id) => {
    if (!defined.has(id)) fail('Guarded field map reads an unbound wire');
  };
  let witness = null;
  let hash = null;
  let mismatch = null;
  let guarded = false;
  prefix.forEach((step, prefixIndex) => {
    if (guarded) fail('Guarded field map has work between guard and map read');
    switch (step?.step) {
      case 'witness': {
        if (witness || step.target !== 'GET-LOCAL-WITNESS' ||
            step.compactTarget !== 'get_local_witness' ||
            !Array.isArray(step.args) || step.args.length !== 0 ||
            step.returnType !== MAP_KEY_COMPACT || step.returnDescriptor !== keyId ||
            type(step.into) !== MAP_KEY_COMPACT) {
          fail('Guarded field map witness mismatch');
        }
        fresh(step.into); witness = { wire: step.into, index: prefixIndex };
        break;
      }
      case 'eval': {
        const expr = step.expr;
        if (expr?.kind === 'reference') {
          bound(expr.wire);
          if (type(expr.wire) !== type(step.into)) fail('Guarded field map reference type mismatch');
          fresh(step.into); aliases.set(step.into, expr.wire);
        } else if (expr?.kind === 'persistent-hash') {
          if (hash || type(step.into) !== MAP_KEY_COMPACT ||
              !Array.isArray(expr.inputs) || expr.inputs.length !== 2 || !witness) {
            fail('Guarded field map hash mismatch');
          }
          const [domain, secret] = expr.inputs;
          bound(domain?.wire); bound(secret?.wire);
          const domainRoot = wires.get(origin(domain.wire));
          const domainDescriptor = descriptorById(descriptors, domain.descriptor);
          if (type(domain.wire) !== 'Bytes<10>' || domainDescriptor.kind !== 'bytes' ||
              domainDescriptor.compactType !== 'Bytes<10>' || domainDescriptor.length !== 10 ||
              secret.descriptor !== keyId || type(secret.wire) !== MAP_KEY_COMPACT ||
              origin(secret.wire) !== witness.wire ||
              domainRoot?.constant?.kind !== 'bytes' ||
              domainRoot.constant.hex !== '62626f6172643a706b3a') {
            fail('Guarded field map hash inputs mismatch');
          }
          fresh(step.into); hash = step.into;
        } else if (expr?.kind === 'binary-op') {
          if (mismatch || type(step.into) !== 'Boolean') fail('Guarded field map comparison mismatch');
          const left = expr.left?.wire;
          const right = expr.right?.wire;
          bound(left); bound(right);
          if (!['not-equal', '!='].includes(expr.operatorKind ?? expr.operator) ||
              origin(left) !== hash || origin(right) !== keyInput) {
            fail('Guarded field map comparison must bind hash to public key');
          }
          fresh(step.into); mismatch = step.into;
        } else fail('Guarded field map prelude expression unsupported');
        break;
      }
      case 'assign': {
        const target = step.targetWire;
        const value = step.valueWire;
        bound(value);
        if (type(target) !== MAP_KEY_COMPACT || type(value) !== MAP_KEY_COMPACT ||
            step.disclosure !== false || origin(value) !== hash) {
          fail('Guarded field map derived-key assignment mismatch');
        }
        fresh(target); aliases.set(target, value);
        break;
      }
      case 'if': {
        bound(step.conditionWire);
        if (origin(step.conditionWire) !== mismatch ||
            !Array.isArray(step.then) || step.then.length !== 1 ||
            step.then[0]?.step !== 'fail' || typeof step.then[0]?.code !== 'string' ||
            typeof step.then[0]?.reason !== 'string' ||
            !Array.isArray(step.else) || step.else.length !== 0) {
          fail('Guarded field map guard must reject a mismatched key');
        }
        guarded = true;
        break;
      }
      default: fail('Guarded field map prelude step unsupported');
    }
  });
  if (!witness || !hash || !mismatch || !guarded) fail('Guarded field map prelude incomplete');
  for (const step of suffix) {
    if (['eval', 'query-map-read'].includes(step?.step) && defined.has(step.into)) {
      fail('Guarded field map suffix rebinds a pre-guard wire');
    }
  }
  const transcript = circuit?.transcriptOrder;
  if (!Array.isArray(transcript)) fail('Guarded field map transcript missing');
  transcript.forEach((row, seq) => {
    if (row?.seq !== seq) fail('Guarded field map transcript sequence mismatch');
  });
  const witnessEvents = transcript.filter((row) => row?.kind === 'witness');
  if (witnessEvents.length !== 1 || witnessEvents[0].compactTarget !== 'get_local_witness' ||
      witnessEvents[0].stepIndex !== `body[${witness.index}]` ||
      witnessEvents[0].seq !== circuit.publicInputs.length) {
    fail('Guarded field map witness transcript mismatch');
  }
  const projectedTranscript = transcript.filter((row) => row?.kind !== 'witness').map((row, seq) => {
    if (row.stepIndex === undefined) return { ...row, seq };
    const match = /^body\[([0-9]+)\]$/.exec(row.stepIndex);
    if (!match || Number(match[1]) < suffixStart) fail('Guarded field map unexpected prefix transcript');
    return { ...row, seq, stepIndex: `body[${Number(match[1]) - suffixStart}]` };
  });
  const rewriteSuffixValue = (value) => {
    if (Array.isArray(value)) return value.map(rewriteSuffixValue);
    if (value && typeof value === 'object') {
      const out = {};
      for (const [k, v] of Object.entries(value)) {
        if (k === 'into' || k === 'targetWire') {
          out[k] = v;
        } else if (['wire', 'keyWire', 'valueWire', 'conditionWire'].includes(k) && typeof v === 'string') {
          out[k] = origin(v);
        } else {
          out[k] = rewriteSuffixValue(v);
        }
      }
      return out;
    }
    return value;
  };
  const projected = { ...circuit, body: suffix.map(rewriteSuffixValue),
    wires: circuit.wires.filter((wire) =>
      [MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT, MAP_FIELD_COMPACT].includes(wire?.type)),
    transcriptOrder: projectedTranscript };
  const suffixShape = circuitFieldQueryShape({ circuit: projected, cell, mapId, keyId, valueId, args });
  if (suffixShape === 'insert-unit' && entry?.returnType !== '[]') {
    fail('Map arguments and results are unsupported');
  }
  if (suffixShape !== 'insert-unit' && entry?.returnType !== MAP_FIELD_VALUE_COMPACT) {
    fail('Map arguments and results are unsupported');
  }
  return `guarded-${suffixShape}`;
}

/** Validate the single-cell c1/c3 Map<Bytes<32>, Field> capability:
 * one Map<Bytes<32>, Field> ledger cell, every circuit a standalone disclosed
 * insert returning Unit, a present read returning Field, or a disclosed insert
 * followed by a same-key present read returning Field. Guarded bundles bind
 * the enrolled witness prelude per guarded circuit. */
function deriveFieldMapCapability({ abi, exec } = {}) {
  const decl = abi?.declarationAbi;
  const storage = decl?.storage;
  const entries = decl?.entries;
  const descriptors = exec?.descriptors;
  const cells = exec?.cells;
  const circuits = exec?.circuits;
  if (!Array.isArray(decl?.witnessCallbacks)) fail('Missing witness callbacks');
  const hasGuard = Array.isArray(circuits) && circuits.some((circuit) =>
    circuit?.body?.some((step) => step?.step === 'witness'));
  if (hasGuard) {
    const [callback] = decl.witnessCallbacks;
    if (decl.witnessCallbacks.length !== 1 || callback?.sourceName !== 'GET-LOCAL-WITNESS' ||
        callback?.compactName !== 'get_local_witness' || callback?.returnType !== MAP_KEY_COMPACT ||
        !Array.isArray(callback?.arguments) || callback.arguments.length !== 0) {
      fail('Guarded map requires the enrolled Bytes32 witness callback');
    }
  } else if (decl.witnessCallbacks.length !== 0) {
    fail('Witness callbacks are outside the enrolled subset');
  }
  const { mapId, keyId, valueId } = checkFieldDescriptors(descriptors, { guarded: hasGuard });
  const dcell = descriptors.find((d) => d?.id === 'dcell');
  if (!dcell || dcell.kind !== 'uint' || dcell.compactType !== 'Uint<8>' ||
      dcell.bits !== 8 || dcell.max !== '255') {
    fail('Map shape is outside the enrolled subset');
  }
  if (!Array.isArray(cells) || cells.length !== 1) fail('Map shape is outside the enrolled subset');
  const checkedCells = checkCells(cells, { mapId, count: 1 });
  const ledgerRows = storage.filter((row) => row?.storage === 'ledger');
  if (ledgerRows.length !== 1) fail('Map shape is outside the enrolled subset');
  for (const row of ledgerRows) {
    checkFieldMapStorageRow(row);
    if (row.compactType !== MAP_FIELD_COMPACT || row.compactName !== checkedCells[0].compactName ||
        row.sourceName !== checkedCells[0].name) {
      fail('Inconsistent ABI and execution metadata');
    }
  }
  for (const row of storage) {
    if (ledgerRows.includes(row)) continue;
    if (isMapStorageRow(row)) fail('Map shape is outside the enrolled subset');
    if (row?.compactType === MAP_FIELD_VALUE_COMPACT) {
      argumentType({ type: row });
    } else {
      checkScalarWireRow(row);
    }
  }
  if (!Array.isArray(circuits) || circuits.length === 0) fail('Map shape is outside the enrolled subset');
  const seen = new Set();
  const capabilityCircuits = circuits.map((circuit) => {
    const compactName = circuit?.compactName;
    if (typeof compactName !== 'string' || !compactName || seen.has(compactName)) {
      fail('Map shape is outside the enrolled subset');
    }
    seen.add(compactName);
    const entry = entries.find((row) => row?.compactName === compactName);
    if (!entry) fail('Missing matching ABI row');
    if (entry.returnType !== '[]' && entry.returnType !== MAP_FIELD_VALUE_COMPACT) {
      fail('Map arguments and results are unsupported');
    }
    checkScalarWireRow(entry);
    const args = entry.publicArgs;
    if (!Array.isArray(args) || (args.length !== 1 && args.length !== 2)) {
      fail('Missing public argument declarations');
    }
    for (const arg of args) {
      if (arg?.compactType === MAP_FIELD_VALUE_COMPACT) {
        argumentType({ type: arg });
      } else {
        checkScalarWireRow(arg);
      }
    }
    const inputs = circuit.publicInputs ?? [];
    if (inputs.length !== args.length) fail('Inconsistent ABI and execution metadata');
    inputs.forEach((input, order) => {
      if (input?.order !== order) fail('Inconsistent ABI and execution metadata');
      const arg = args[order];
      if (input?.compactName !== arg.compactName || input?.name !== arg.sourceName) {
        fail('Inconsistent ABI and execution metadata');
      }
    });
    const guarded = circuit?.body?.some((step) => step?.step === 'witness');
    if (guarded) {
      const queryShape = circuitGuardedFieldShape({ circuit, cell: checkedCells[0],
        mapId, keyId, valueId, args, descriptors, entry });
      return { compactName, queryShape };
    }
    const projectedCircuit = hasGuard
      ? { ...circuit, wires: circuit.wires.filter((wire) =>
        [MAP_KEY_COMPACT, MAP_FIELD_VALUE_COMPACT, MAP_FIELD_COMPACT].includes(wire?.type)) }
      : circuit;
    const queryShape = circuitFieldQueryShape({ circuit: projectedCircuit,
      cell: checkedCells[0], mapId, keyId, valueId, args });
    if (queryShape === 'insert-unit' && entry.returnType !== '[]') {
      fail('Map arguments and results are unsupported');
    }
    if (queryShape !== 'insert-unit' && entry.returnType !== MAP_FIELD_VALUE_COMPACT) {
      fail('Map arguments and results are unsupported');
    }
    return { compactName, queryShape };
  });
  return {
    id: hasGuard ? MAP_GUARDED_FIELD_CAPABILITY_ID : MAP_FIELD_CAPABILITY_ID,
    cell: MAP_CELL,
    keyWidth: MAP_KEY_WIDTH,
    valueWidth: MAP_FIELD_VALUE_WIDTH,
    circuits: capabilityCircuits,
  };
}

function stable(value) {
  if (Array.isArray(value)) return value.map(stable);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.keys(value).sort().map((k) => [k, stable(value[k])]));
  }
  return value;
}

/** Exact manifest match over the derived capability, with circuit rows in
 * exec order. No audit-only bundle becomes product-valid. */
export function assertManifestCapability({ manifest, capability }) {
  const claimed = manifest?.mapCapability;
  if (capability === null || capability === undefined) {
    if (claimed !== undefined) fail('Conflicting map capability');
    return true;
  }
  if (!claimed || typeof claimed !== 'object' || Array.isArray(claimed)) {
    fail('Conflicting map capability');
  }
  const isCrossCell = capability.id === MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID ||
    capability.id === MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID;
  const expectedKeys = [isCrossCell ? 'cells' : 'cell',
    'circuits', 'id', 'keyWidth', 'valueWidth'].sort();
  if (JSON.stringify(Object.keys(claimed).sort()) !== JSON.stringify(expectedKeys)) {
    fail('Conflicting map capability');
  }
  if (JSON.stringify(stable(claimed)) !== JSON.stringify(stable(capability))) {
    fail('Conflicting map capability');
  }
  return true;
}

/** Deterministic complete public ledger map readback through the real map
 * iterator: exact bytes32 keys and uint64 or Field values, duplicates and
 * malformed rows refuse instead of truncating, entries sort by key hex.
 * Pass valueCompactType 'Field' for Map<Bytes<32>, Field> cells. */
export function encodeMapEntries({ accessor, valueCompactType } = {}) {
  if (!accessor || typeof accessor !== 'object' ||
      typeof accessor[Symbol.iterator] !== 'function') {
    fail('Invalid map iteration');
  }
  const keyType = { compactType: MAP_KEY_COMPACT };
  const isField = valueCompactType === MAP_FIELD_VALUE_COMPACT || valueCompactType === 'Field';
  const valueType = isField ? { compactType: MAP_FIELD_VALUE_COMPACT } : { compactType: MAP_VALUE_COMPACT };
  const seen = new Set();
  const entries = [];
  for (const row of accessor) {
    if (!Array.isArray(row) || row.length !== 2) fail('Invalid map iteration');
    const [rawKey, rawValue] = row;
    const key = encodeValue({ type: keyType, value: rawKey });
    const value = encodeValue({ type: valueType, value: rawValue });
    if (seen.has(key.hex)) fail('Duplicate map key');
    seen.add(key.hex);
    entries.push({ key, value });
  }
  entries.sort((a, b) => (a.key.hex < b.key.hex ? -1 : a.key.hex > b.key.hex ? 1 : 0));
  return { kind: 'map', entries };
}
