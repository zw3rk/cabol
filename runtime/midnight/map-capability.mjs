// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Private C1 map capability/shape validation for the approved shared manifest
// field. Ordinary scalar paths never carry maps; only the single enrolled
// Map<Bytes<32>, Uint<64>> cell 0 with scalar public key/value inputs admits
// the present-read / insert-present-read query shapes below.
import { inputError, scalarType, encodeValue } from './values.mjs';

const fail = (message) => { throw inputError(message); };

export const MAP_CAPABILITY_ID = 'c1-map-bytes32-uint64-v1';
export const MAP_CELL = 0;
export const MAP_KEY_WIDTH = 32;
export const MAP_VALUE_WIDTH = 8;
export const MAP_KEY_COMPACT = 'Bytes<32>';
export const MAP_VALUE_COMPACT = 'Uint<64>';
export const MAP_COMPACT = 'Map<Bytes<32>, Uint<64>>';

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
 * BYTESTRING/INTEGER declaration must match exactly; raw DATA is refused. */
export function checkMapStorageRow(row) {
  if (!row || typeof row !== 'object' || Array.isArray(row)) fail('Unsupported map ledger shape');
  if (row.storage !== 'ledger') fail('Map storage is ledger-only');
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

/** Scalar argument/result rows must stay scalar. Maps, wrong widths and raw
 * DATA refuse here; the existing scalar codec owns the exact widths. */
export function checkScalarWireRow(row) {
  if (isMapStorageRow(row)) fail('Map arguments and results are unsupported');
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

function checkScalarDescriptor(desc) {
  if (!desc || typeof desc !== 'object') fail('Unsupported descriptor');
  if (desc.kind === 'map' || isMapCompactType(desc.compactType)) {
    fail('Map shape is outside the enrolled subset');
  }
}

/** Validate exec descriptors for the single enrolled map plus its exact
 * key/value refs. Returns { mapId, keyId, valueId }. */
function checkDescriptors(descriptors) {
  if (!Array.isArray(descriptors)) fail('Unsupported descriptor');
  uniqueIds(descriptors.map((d) => d?.id), 'Duplicate descriptor');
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
    checkScalarDescriptor(desc);
  }
  return { mapId: map.id, keyId: keyDesc.id, valueId: valueDesc.id };
}

function checkCells(cells, { mapId }) {
  if (!Array.isArray(cells) || cells.length !== 1) fail('Map shape is outside the enrolled subset');
  const cell = cells[0];
  if (cell?.index !== MAP_CELL) fail('Map shape is outside the enrolled subset');
  if (cell?.descriptor !== mapId) fail('Inconsistent ABI and execution metadata');
  const initial = cell?.initial;
  if (!initial || typeof initial !== 'object' || Array.isArray(initial) ||
      initial.kind !== 'map-initial' || Object.keys(initial).length !== 1) {
    fail('Map cells require the empty-map constructor initial');
  }
  return cell;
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

/** Admit exactly one present read, or one disclosed insert followed by one
 * present read of the same cell and key wire, returning the read result.
 * Only pure reference-copy eval steps are allowed alongside the map queries;
 * computed keys, branches, witnesses, extra or mixed queries refuse. Graph
 * and operand identity decide; circuit names never do. */
function circuitQueryShape({ circuit, cell, mapId }) {
  const wires = wireTable(circuit);
  const ledgerMaps = [...wires.values()].filter((w) => w?.type === MAP_COMPACT && w?.role === 'ledger');
  if (ledgerMaps.length !== 1) fail('Map shape is outside the enrolled subset');
  if (ledgerMaps[0]?.descriptor !== mapId) fail('Inconsistent ABI and execution metadata');
  const publicInputs = circuit?.publicInputs;
  if (!Array.isArray(publicInputs)) fail('Unsupported execution step');
  for (const input of publicInputs) {
    const wire = wires.get(input?.wire);
    if (!wire) fail('Unknown execution wire');
    if (wireTypeOf(wires, input.wire) === MAP_COMPACT || isMapCompactType(input?.descriptor)) {
      fail('Map public inputs are outside the enrolled subset');
    }
  }
  if (circuit?.returnType !== MAP_VALUE_COMPACT) fail('Map shape is outside the enrolled subset');
  const body = circuit?.body;
  if (!Array.isArray(body) || body.length === 0) fail('Unsupported execution step');
  let reads = [];
  let inserts = [];
  const bound = new Set();
  for (const input of publicInputs) bound.add(input.wire);
  bound.add(ledgerMaps[0].id);
  const requireBound = (id) => {
    if (!bound.has(id)) fail('Execution reads an unbound wire');
  };
  for (const step of body) {
    switch (step?.step) {
      case 'eval': {
        const expr = step?.expr;
        if (!expr || expr.kind !== 'reference' || typeof expr.wire !== 'string' ||
            typeof step.into !== 'string') {
          fail('Map values never flow through scalar operators');
        }
        requireBound(expr.wire);
        if (wireTypeOf(wires, step.into) !== wireTypeOf(wires, expr.wire)) {
          fail('Map shape is outside the enrolled subset');
        }
        bound.add(step.into);
        break;
      }
      case 'query-map-read': {
        if (step.cell !== MAP_CELL || step.descriptor !== cell.descriptor) {
          fail('Unknown ledger cell');
        }
        if (wireTypeOf(wires, step.keyWire) !== MAP_KEY_COMPACT) fail('Unsupported map key wire');
        if (wireTypeOf(wires, step.into) !== MAP_VALUE_COMPACT) fail('Unsupported map value wire');
        requireBound(step.keyWire);
        bound.add(step.into);
        reads.push(step);
        break;
      }
      case 'query-map-insert': {
        if (step.cell !== MAP_CELL || step.descriptor !== cell.descriptor) {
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
        inserts.push(step);
        break;
      }
      case 'return': {
        if (typeof step.wire !== 'string') fail('Unsupported execution step');
        requireBound(step.wire);
        break;
      }
      default:
        fail('Unsupported execution step');
    }
  }
  if (reads.length !== 1 || inserts.length > 1) fail('Map shape is outside the enrolled subset');
  const read = reads[0];
  const last = body[body.length - 1];
  if (last?.step !== 'return' || last?.wire !== read.into) {
    fail('Map shape is outside the enrolled subset');
  }
  if (inserts.length === 1) {
    const insert = inserts[0];
    if (body.indexOf(insert) > body.indexOf(read)) fail('Map shape is outside the enrolled subset');
    if (insert.keyWire !== read.keyWire) fail('Map shape is outside the enrolled subset');
    if (insert.cell !== read.cell) fail('Map shape is outside the enrolled subset');
    return 'insert-present-read';
  }
  return 'present-read';
}

/** Reconstruct the exact shared capability from validated ABI+exec. Scalar
 * contracts return null; anything outside the single enrolled cell refuses. */
export function deriveMapCapability({ abi, exec } = {}) {
  const storage = abi?.declarationAbi?.storage;
  const entries = abi?.declarationAbi?.entries;
  if (!Array.isArray(storage) || !Array.isArray(entries)) fail('Missing ABI declarations');
  const descriptors = exec?.descriptors;
  const cells = exec?.cells;
  const circuits = exec?.circuits;
  if (!Array.isArray(descriptors) || !Array.isArray(cells) || !Array.isArray(circuits)) {
    fail('Unsupported descriptor');
  }
  const { mapId } = checkDescriptors(descriptors);
  const cell = checkCells(cells, { mapId });
  const ledgerRows = storage.filter((row) => row?.storage === 'ledger');
  if (ledgerRows.length !== 1) fail('Map shape is outside the enrolled subset');
  const [mapRow] = ledgerRows;
  checkMapStorageRow(mapRow);
  if (mapRow.compactType !== MAP_COMPACT) fail('Inconsistent ABI and execution metadata');
  if (mapRow.compactName !== cell.compactName || mapRow.sourceName !== cell.name) {
    fail('Inconsistent ABI and execution metadata');
  }
  for (const row of storage) {
    if (row === mapRow) continue;
    if (isMapStorageRow(row)) fail('Map shape is outside the enrolled subset');
    checkScalarWireRow(row);
  }
  if (circuits.length === 0) fail('Map shape is outside the enrolled subset');
  const seen = new Set();
  const capabilityCircuits = circuits.map((circuit) => {
    const compactName = circuit?.compactName;
    if (typeof compactName !== 'string' || !compactName || seen.has(compactName)) {
      fail('Map shape is outside the enrolled subset');
    }
    seen.add(compactName);
    const entry = entries.find((row) => row?.compactName === compactName);
    if (!entry) fail('Missing matching ABI row');
    if (entry.returnType !== MAP_VALUE_COMPACT) fail('Map arguments and results are unsupported');
    checkScalarWireRow({ compactType: entry.returnType });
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
    const queryShape = circuitQueryShape({ circuit, cell, mapId });
    return { compactName, queryShape };
  });
  return {
    id: MAP_CAPABILITY_ID,
    cell: MAP_CELL,
    keyWidth: MAP_KEY_WIDTH,
    valueWidth: MAP_VALUE_WIDTH,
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
  const expectedKeys = ['cell', 'circuits', 'id', 'keyWidth', 'valueWidth'].sort();
  if (JSON.stringify(Object.keys(claimed).sort()) !== JSON.stringify(expectedKeys)) {
    fail('Conflicting map capability');
  }
  if (JSON.stringify(stable(claimed)) !== JSON.stringify(stable(capability))) {
    fail('Conflicting map capability');
  }
  return true;
}

/** Deterministic complete public ledger map readback through the real map
 * iterator: exact bytes32 keys and uint64 values, duplicates and malformed
 * rows refuse instead of truncating, entries sort by key hex. */
export function encodeMapEntries({ accessor } = {}) {
  if (!accessor || typeof accessor !== 'object' ||
      typeof accessor[Symbol.iterator] !== 'function') {
    fail('Invalid map iteration');
  }
  const keyType = { compactType: MAP_KEY_COMPACT };
  const valueType = { compactType: MAP_VALUE_COMPACT };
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
