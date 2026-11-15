import { readFile } from 'node:fs/promises';
import { inputError, scalarType, argumentType } from './values.mjs';
import { checkMapStorageRow, isMapStorageRow, mapReadsOptIn } from './map-capability.mjs';

const fail = (message) => { throw inputError(message); };
const fold = (name) => name.replace(/[a-z]/g, (ch) => ch.toUpperCase());
const aliases = (row) => [row.sourceName, row.compactName];
const matches = (row, name) => aliases(row).some((alias) => typeof alias === 'string' && fold(alias) === fold(name));
function names(rows, role, allowRepeatedSource = false) {
  const seen = new Map();
  for (const row of rows) {
    if (!row || typeof row.sourceName !== 'string' || !row.sourceName || typeof row.compactName !== 'string' || !/^[A-Za-z_][A-Za-z_0-9]*$/.test(row.compactName)) fail(`Invalid ${role} names`);
    const key = fold(row.compactName);
    if (seen.has(key)) fail(`Ambiguous ${role} runtime name`);
    seen.set(key, row);
  }
  if (!allowRepeatedSource) {
    for (const row of rows) for (const alias of aliases(row)) {
      if (rows.filter((other) => matches(other, alias)).length !== 1) fail(`Ambiguous ${role} alias`);
    }
  }
}
function checkValue(type, allowUnit = false, publicArgument = false) {
  const spec = publicArgument ? argumentType({ type }) : scalarType({ type });
  if (spec.kind === 'unit' && !allowUnit) fail('Unit inputs are unsupported');
}
function freeze(value) {
  if (value && typeof value === 'object') { Object.values(value).forEach(freeze); Object.freeze(value); }
  return value;
}

/** Load schema 3 metadata only. Package trust remains the OCaml validator's job.
 * Maps require the opt-in; two map cells additionally require derived C5/C8
 * admission. Public arguments also admit an explicit two-element Uint64
 * vector. Ledger values, results and witness codecs retain their scalar scope. */
export async function loadAbi({ abi, path, env = process.env, mapCapability } = {}) {
  if ((abi === undefined) === (path === undefined)) fail('Supply one ABI object or file');
  if (path !== undefined) {
    try { abi = JSON.parse(await readFile(path, 'utf8')); }
    catch { fail('Cannot read ABI JSON'); }
  }
  // Snapshot caller-owned objects so later mutation cannot retarget a resolved name.
  try { abi = structuredClone(abi); } catch { fail('Invalid ABI object'); }
  if (abi?.format !== 'cabol-midnight-abi' || abi.version !== 1 || abi.abiSchemaVersion !== 3 || abi.declarationAbi?.version !== 3) fail('Unsupported ABI schema');
  const { entries, witnessCallbacks, storage } = abi.declarationAbi;
  if (![entries, witnessCallbacks, storage].every(Array.isArray)) fail('Missing ABI declarations');
  names(entries, 'entrypoint'); names(witnessCallbacks, 'witness'); names(storage, 'storage', true);
  for (const entry of entries) {
    if (!Array.isArray(entry.publicArgs)) fail('Missing public argument declarations');
    names(entry.publicArgs, 'argument', true);
    entry.publicArgs.forEach((type) => checkValue(type, false, true));
    if (entry.publicArgs.some((type) => type.compactType === 'Vector<Uint<64>>') &&
        entry.publicArgs.length !== 1) fail('A fixed vector must be the sole public argument');
    checkValue(entry, true);
  }
  for (const callback of witnessCallbacks) {
    if (!Array.isArray(callback.arguments)) fail('Missing witness argument declarations');
    callback.arguments.forEach((type) => checkValue(type));
    checkValue(callback, true);
  }
  const mapRows = storage.filter((row) => isMapStorageRow(row));
  if (mapRows.length > 1) {
    const c5 = ['c5-map-cross-cell-transfer-bytes32-uint64-v1',
      'c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1'].includes(mapCapability?.id) &&
      Array.isArray(mapCapability.cells) && mapCapability.cells.length === 2 &&
      mapCapability.cells[0] === 0 && mapCapability.cells[1] === 1 &&
      mapCapability.keyWidth === 32 && mapCapability.valueWidth === 8 &&
      Array.isArray(mapCapability.circuits) && mapCapability.circuits.length > 0 &&
      mapCapability.circuits.every((row) => row?.queryShape === 'cross-cell-transfer-present-read' ||
        row?.queryShape === 'guarded-cross-cell-transfer-present-read' ||
        row?.queryShape === 'cell0-insert-present-read' || row?.queryShape === 'cell1-insert-present-read' ||
        row?.queryShape === 'cell0-present-read' || row?.queryShape === 'cell1-present-read');
    if (!c5 || mapRows.length !== 2) {
      fail('Map shape is outside the enrolled subset');
    }
  }
  for (const row of storage) {
    if (isMapStorageRow(row)) {
      if (!mapReadsOptIn({ env })) fail('Map ledger storage requires CABOL_MIDNIGHT_MAP_READS=1');
      checkMapStorageRow(row);
    } else {
      checkValue(row, false, row.storage === 'linkage');
    }
  }
  const hasFieldMap = mapRows.length === 1 && mapRows[0]?.compactType === 'Map<Bytes<32>, Field>';
  if (hasFieldMap && mapCapability !== undefined && mapCapability !== null) {
    if (mapCapability.id === 'c1-map-bytes32-field-v1') {
      if (witnessCallbacks.length !== 0 ||
          !Array.isArray(mapCapability.circuits) || mapCapability.circuits.length === 0 ||
          !mapCapability.circuits.every((c) => ['insert-unit', 'present-read', 'insert-present-read'].includes(c?.queryShape))) {
        fail('Map shape is outside the enrolled subset');
      }
    } else if (mapCapability.id === 'c3-map-guarded-bytes32-field-v1') {
      const [guardCallback] = witnessCallbacks;
      if (witnessCallbacks.length !== 1 || guardCallback?.sourceName !== 'GET-LOCAL-WITNESS' ||
          guardCallback?.compactName !== 'get_local_witness' ||
          guardCallback?.returnType !== 'Bytes<32>' || !Array.isArray(guardCallback?.arguments) ||
          guardCallback.arguments.length !== 0 ||
          mapCapability.cell !== 0 || mapCapability.keyWidth !== 32 || mapCapability.valueWidth !== 32 ||
          !Array.isArray(mapCapability.circuits) || mapCapability.circuits.length === 0 ||
          !mapCapability.circuits.every((c) => ['guarded-insert-unit', 'guarded-present-read',
            'guarded-insert-present-read', 'insert-unit', 'present-read',
            'insert-present-read'].includes(c?.queryShape)) ||
          !mapCapability.circuits.some((c) => c?.queryShape?.startsWith('guarded-'))) {
        fail('Map shape is outside the enrolled subset');
      }
    } else {
      fail('Map shape is outside the enrolled subset');
    }
  }
  if (!hasFieldMap && mapRows.length === 1 && mapCapability !== undefined && mapCapability !== null) {
    const singleCellUint64Ids = [
      'c1-map-bytes32-uint64-v1',
      'c2-map-accounting-bytes32-uint64-v1',
      'c3-map-private-accounting-bytes32-uint64-v1',
      'c4-map-transfer-bytes32-uint64-v1',
      'c7-map-guarded-transfer-bytes32-uint64-v1',
    ];
    if (!singleCellUint64Ids.includes(mapCapability.id) ||
        !Array.isArray(mapCapability.circuits) || mapCapability.circuits.length === 0) {
      fail('Map shape is outside the enrolled subset');
    }
  }
  const isRawDataField = (row) => row?.compactType === 'Field' &&
    (row.fieldPayloadKind === 'raw-data' || row.usage === 'DATA');
  if (storage.some((row) => row?.storage !== 'linkage' && !isMapStorageRow(row) && isRawDataField(row))) {
    fail('Raw data fields are unsupported');
  }
  if (!hasFieldMap) {
    if (storage.some((row) => !isMapStorageRow(row) && isRawDataField(row))) {
      fail('Raw data fields are unsupported');
    }
    for (const entry of entries) {
      if (entry.publicArgs.some((arg) => isRawDataField(arg))) {
        fail('Raw data fields are unsupported');
      }
    }
  }
  const vectors = storage.filter((row) => row.compactType === 'Vector<Uint<64>>');
  if (vectors.length > 1) fail('Only one fixed vector declaration is supported');
  for (const entry of entries) for (const arg of entry.publicArgs) {
    if (arg.compactType === 'Vector<Uint<64>>' &&
        (vectors.length !== 1 || vectors[0].compactName !== arg.compactName))
      fail('Fixed vector argument must bind the declared linkage vector');
  }
  return freeze({ raw: abi, entries, witnessCallbacks, storage });
}

/** Case-insensitive match of emitted aliases only; never reconstruct runtime names. */
export function resolveEntry({ abi, name }) {
  if (typeof name !== 'string' || !name || !Array.isArray(abi?.entries)) fail('Missing entrypoint');
  const candidates = abi.entries.filter((entry) => matches(entry, name));
  if (candidates.length !== 1) fail(candidates.length ? 'Ambiguous entrypoint name' : 'Unknown entrypoint name');
  return candidates[0];
}

/** Public metadata. No wallet, witnesses, or proof services are initialized. */
export function describeAbi({ abi }) {
  if (!Array.isArray(abi?.entries)) fail('Missing ABI');
  const surfaces = abi.raw.inputAdapterContract?.circuits ?? [];
  return {
    contract: abi.raw.contract,
    abiSchemaVersion: 3,
    entries: abi.entries.map((entry) => ({
      ...entry,
      proofSurface: surfaces.find((row) => row.compactName === entry.compactName)?.proofSurface ?? null,
    })),
    witnessCallbacks: abi.witnessCallbacks,
    storage: abi.storage,
  };
}
