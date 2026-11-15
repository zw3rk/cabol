import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { loadAbi, resolveEntry, describeAbi } from '../../../runtime/midnight/abi.mjs';
import { checkedCall } from '../../../runtime/midnight/call.mjs';
import { read } from '../../../runtime/midnight/read.mjs';
import { deriveMapCapability, assertManifestCapability, encodeMapEntries,
  MAP_FIELD_CAPABILITY_ID, MAP_CAPABILITY_ID, MAP_FIELD_VALUE_COMPACT } from '../../../runtime/midnight/map-capability.mjs';
import { encodeValue } from '../../../runtime/midnight/values.mjs';
const entry = (sourceName='POST-MESSAGE',compactName='post_message') => ({sourceName,compactName,returnType:'[]',publicArgs:[]});
const fixture = (entries=[entry()]) => ({format:'cabol-midnight-abi',version:1,abiSchemaVersion:3,contract:'BOARD',declarationAbi:{version:3,entries,witnessCallbacks:[],storage:[]}});
test('source, runtime, and mixed-case aliases bind the emitted property exactly', async () => {
  const raw = fixture();
  const abi = await loadAbi({abi:raw});
  for (const name of ['POST-MESSAGE','post-message','post_message','PoSt_MeSsAgE']) assert.equal(resolveEntry({abi,name}).compactName,'post_message');
  raw.declarationAbi.entries[0].compactName='changed';
  assert.equal(resolveEntry({abi,name:'POST-MESSAGE'}).compactName,'post_message');
  for (const name of ['POST MESSAGE','postmessage','missing','']) assert.throws(() => resolveEntry({abi,name}));
  assert.equal(describeAbi({abi}).contract,'BOARD');
});
test('old schema, malformed declarations, composite inputs fail before runtime use', async () => {
  for (const raw of [{...fixture(),abiSchemaVersion:2}, {...fixture(),version:2}, fixture([{...entry(),publicArgs:[{sourceName:'A',compactName:'a',compactType:'Vector<Uint<64>>'}]}])]) await assert.rejects(loadAbi({abi:raw}));
});
test('hyphen, punctuation, keyword, and group-flattening collisions are refused', async () => {
  for (const entries of [
    [entry('A-B','a_b'),entry('A_B','a_b')],
    [entry('A!','a'),entry('A','a')],
    [entry('IF','if_'),entry('IF_','if_')],
    [entry('LEFT-VALUE','left_value'),entry('VALUE','left_value')],
    [entry('A','b'),entry('B','c')],
  ]) await assert.rejects(loadAbi({abi:fixture(entries)}), /Ambiguous/);
  const abi = await loadAbi({abi:fixture([entry('IF','if_'),entry('9-CALL','x_9_call')])});
  assert.equal(resolveEntry({abi,name:'IF'}).compactName,'if_');
});
test('grouped fields preserve distinct runtime aliases', async () => {
  const raw = fixture();
  raw.declarationAbi.storage = ['left_value','right_value'].map(compactName=>({sourceName:'VALUE',compactName,compactType:'Uint<64>',groupPath:[compactName.split('_')[0]]}));
  assert.equal((await loadAbi({abi:raw})).storage.length,2);
});

test('two map rows require the exact derived C5 two-cell capability', async () => {
  const raw = fixture();
  raw.declarationAbi.storage = ['balances', 'reserves'].map((compactName) => ({
    sourceName: compactName.toUpperCase(), compactName, compactType: 'Map<Bytes<32>, Uint<64>>',
    storage: 'ledger', boundaryKind: 'map', mapOf: { key_type: 'BYTESTRING', value_type: 'INTEGER' },
    mapBoundary: {
      key: { mapType: 'BYTESTRING', compactType: 'Bytes<32>', exactByteLength: 32, boundaryKind: 'bytes', byteLengthPolicy: 'exact' },
      value: { mapType: 'INTEGER', compactType: 'Uint<64>', boundaryKind: 'uint', minimumInteger: 0 },
    },
  }));
  await assert.rejects(loadAbi({ abi: raw }), /Map shape/);
  const env = { CABOL_MIDNIGHT_MAP_READS: '1' };
  const mapCapability = {
    id: 'c5-map-cross-cell-transfer-bytes32-uint64-v1', cells: [0, 1], keyWidth: 32, valueWidth: 8,
    circuits: [{ compactName: 'transfer', queryShape: 'cross-cell-transfer-present-read' }],
  };
  assert.equal((await loadAbi({ abi: raw, mapCapability, env })).storage.length, 2);
  for (const bad of [
    { ...mapCapability, id: 'c4-map-transfer-bytes32-uint64-v1' },
    { ...mapCapability, cells: [1, 0] },
    { ...mapCapability, valueWidth: 4 },
    { ...mapCapability, circuits: [{ compactName: 'transfer', queryShape: 'present-read' }] },
  ]) await assert.rejects(loadAbi({ abi: raw, mapCapability: bad, env }), /Map shape/);
});
test('resolveEntry never chooses first of ambiguous caller-supplied rows', () => {
  assert.throws(() => resolveEntry({abi:{entries:[entry('A','a'),entry('a','b')]},name:'a'}), /Ambiguous/);
});

test('ABI integer arguments must use executor-supported byte widths', async () => {
  const withWidth = (bits) => fixture([{
    ...entry(),
    publicArgs: [{ sourceName: 'ARG', compactName: 'arg', compactType: `Uint<${bits}>` }],
  }]);
  assert.equal((await loadAbi({ abi: withWidth(8) })).entries[0].publicArgs[0].compactType, 'Uint<8>');
  await assert.rejects(loadAbi({ abi: withWidth(7) }), /Unsupported integer width/);
});

const mapEnv = { CABOL_MIDNIGHT_MAP_READS: '1' };
async function mapBundle(dir) {
  const abiJson = JSON.parse(await readFile(
    new URL(`../../../test/golden/midnight/${dir}/contract.midnight-abi.json.golden`, import.meta.url), 'utf8'));
  const execJson = JSON.parse(await readFile(
    new URL(`../../../test/golden/midnight/${dir}/contract.midnight-exec.json.golden`, import.meta.url), 'utf8'));
  return { abiJson, execJson };
}
async function mapProfile() {
  return JSON.parse(await readFile(
    new URL('../fixtures/profile-preprod-v1.json', import.meta.url), 'utf8'));
}

test('c1-map-bytes32-field-v1 update_registry admits Field args, calls and reads field entries', async (t) => {
  const { abiJson, execJson } = await mapBundle('map_data_insert');
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_FIELD_CAPABILITY_ID);
  assert.deepEqual(capability.circuits, [{ compactName: 'update_registry', queryShape: 'insert-unit' }]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'UPDATE-REGISTRY' }).compactName, 'update_registry');
  assert.equal(describeAbi({ abi }).entries[0].compactName, 'update_registry');
  const loaded = { abi, circuits: [{ compactName: 'update_registry', class: 'provable' }] };
  const keyHex = '00'.repeat(32);
  const { entry: updateEntry, args } = checkedCall({ loaded, entrypoint: 'update_registry',
    arguments: [{ kind: 'field', decimal: '42' }, { kind: 'bytes', hex: keyHex }] });
  assert.equal(updateEntry.compactName, 'update_registry');
  assert.deepEqual(args, [42n, Uint8Array.from(Buffer.from(keyHex, 'hex'))]);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const ledgerValue = encodeMapEntries({ accessor: [[keyBytes, 42n]], valueCompactType: 'Field' });
  assert.deepEqual(ledgerValue, { kind: 'map',
    entries: [{ key: { kind: 'bytes', hex: keyHex }, value: { kind: 'field', decimal: '42' } }] });
  const profile = await mapProfile();
  const validatedBundle = { manifest: { profile }, packageDigest: '0'.repeat(64) };
  const result = await read({
    validatedBundle, profile, contractAddress: 'a'.repeat(64), deadlineEpochMs: Date.now() + 10000,
    dependencies: {
      loadCheckedContract: async () => ({ ...loaded, mapCapability: capability, packageDigest: '0'.repeat(64),
        module: { ledger: () => ({ registry: [[keyBytes, 42n]] }) },
        zkConfigProvider: { getVerifierKey: async () => new Uint8Array([1]) } }),
      createPublicDataProvider: async () => ({ queryContractState: async () => ({ data: {} }) }),
      verifyDeployedIdentity: async () => {},
    },
    env: mapEnv,
  });
  assert.equal(result.ledger[0].compactName, 'registry');
  assert.deepEqual(result.ledger[0].value, ledgerValue);
  const rangedFieldAbi = structuredClone(abiJson);
  rangedFieldAbi.declarationAbi.storage
    .find((row) => row.compactType === 'Map<Bytes<32>, Field>')
    .mapBoundary.value.fieldRangePolicy = 'range';
  await assert.rejects(loadAbi({ abi: rangedFieldAbi, env: mapEnv, mapCapability: capability }),
    /Unsupported map value boundary/);
  const mismatchedCapability = { ...capability, id: 'c1-map-bytes32-uint64-v1' };
  await assert.rejects(loadAbi({ abi: abiJson, env: mapEnv, mapCapability: mismatchedCapability }),
    /Map shape is outside the enrolled subset/);
  const standaloneRawFieldAbi = fixture([{
    sourceName: 'POST-RAW',
    compactName: 'post_raw',
    returnType: '[]',
    publicArgs: [{
      sourceName: 'PAYLOAD',
      compactName: 'payload',
      compactType: 'Field',
      boundaryKind: 'field',
      storage: 'linkage',
      fieldPayloadKind: 'raw-data',
      fieldPayloadShape: 'non-empty-data-payload',
    }],
  }]);
  await assert.rejects(loadAbi({ abi: standaloneRawFieldAbi, env: mapEnv }), /Raw data fields are unsupported/);
});

test('c1-map-bytes32-uint64-v1 insert-unit update_balance calls unit and reads uint entries', async () => {
  const { abiJson, execJson } = await mapBundle('map_insert_abi');
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_CAPABILITY_ID);
  assert.deepEqual(capability.circuits, [{ compactName: 'update_balance', queryShape: 'insert-unit' }]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'UPDATE-BALANCE' }).compactName, 'update_balance');
  assert.equal(describeAbi({ abi }).entries[0].returnType, '[]');
  const loaded = { abi, circuits: [{ compactName: 'update_balance', class: 'provable' }] };
  const keyHex = 'ab'.repeat(32);
  const { entry: updateEntry, args } = checkedCall({ loaded, entrypoint: 'update_balance',
    arguments: [{ kind: 'bytes', hex: keyHex }, { kind: 'uint', decimal: '17' }] });
  assert.equal(updateEntry.compactName, 'update_balance');
  assert.deepEqual(args, [Uint8Array.from(Buffer.from(keyHex, 'hex')), 17n]);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const ledgerValue = encodeMapEntries({ accessor: [[keyBytes, 17n]] });
  assert.deepEqual(ledgerValue, { kind: 'map',
    entries: [{ key: { kind: 'bytes', hex: keyHex }, value: { kind: 'uint', decimal: '17' } }] });
  const profile = await mapProfile();
  const validatedBundle = { manifest: { profile }, packageDigest: '0'.repeat(64) };
  const result = await read({
    validatedBundle, profile, contractAddress: 'b'.repeat(64), deadlineEpochMs: Date.now() + 10000,
    dependencies: {
      loadCheckedContract: async () => ({ ...loaded, mapCapability: capability, packageDigest: '0'.repeat(64),
        module: { ledger: () => ({ balances: [[keyBytes, 17n]] }) },
        zkConfigProvider: { getVerifierKey: async () => new Uint8Array([1]) } }),
      createPublicDataProvider: async () => ({ queryContractState: async () => ({ data: {} }) }),
      verifyDeployedIdentity: async () => {},
    },
    env: mapEnv,
  });
  assert.equal(result.ledger[0].compactName, 'balances');
  assert.deepEqual(result.ledger[0].value, ledgerValue);
});

test('c1-map-bytes32-uint64-v1 multi-entry admits insert-unit, insert-present-read and present-read on one cell', async () => {
  const { abiJson: insertAbi, execJson: insertExec } = await mapBundle('map_insert_abi');
  const readExec = JSON.parse(await readFile(
    new URL(`../../../test/golden/midnight/map_read_js/contract.midnight-exec.json.golden`, import.meta.url), 'utf8'));
  const abiJson = structuredClone(insertAbi);
  const [keyArg, valueArg] = abiJson.declarationAbi.entries[0].publicArgs;
  const uintReturn = {
    returnExactByteLength: null, returnBoundaryKind: 'uint', returnByteLengthPolicy: null,
    returnMinimumInteger: 0, returnFieldPayloadRequired: false,
    returnVectorElementType: null, returnVectorElementKind: null,
  };
  abiJson.declarationAbi.entries.push(
    { sourceName: 'INSERT-AND-READ', compactName: 'insert_and_read', returnType: 'Uint<64>',
      ...uintReturn, publicArgs: [structuredClone(keyArg), structuredClone(valueArg)] },
    { sourceName: 'READ-BALANCE', compactName: 'read_balance', returnType: 'Uint<64>',
      ...uintReturn, publicArgs: [structuredClone(keyArg)] },
  );
  const execJson = structuredClone(insertExec);
  execJson.circuits.push(...structuredClone(readExec.circuits));
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_CAPABILITY_ID);
  assert.deepEqual(capability.circuits, [
    { compactName: 'update_balance', queryShape: 'insert-unit' },
    { compactName: 'insert_and_read', queryShape: 'insert-present-read' },
    { compactName: 'read_balance', queryShape: 'present-read' },
  ]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'UPDATE-BALANCE' }).compactName, 'update_balance');
  assert.equal(resolveEntry({ abi, name: 'INSERT-AND-READ' }).compactName, 'insert_and_read');
  assert.equal(resolveEntry({ abi, name: 'READ-BALANCE' }).compactName, 'read_balance');
  const loaded = { abi, circuits: [
    { compactName: 'update_balance', class: 'provable' },
    { compactName: 'insert_and_read', class: 'provable' },
    { compactName: 'read_balance', class: 'provable' },
  ] };
  const keyHex = 'cd'.repeat(32);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const update = checkedCall({ loaded, entrypoint: 'update_balance',
    arguments: [{ kind: 'bytes', hex: keyHex }, { kind: 'uint', decimal: '17' }] });
  assert.equal(update.entry.compactName, 'update_balance');
  assert.deepEqual(update.args, [keyBytes, 17n]);
  const insertAndRead = checkedCall({ loaded, entrypoint: 'insert_and_read',
    arguments: [{ kind: 'bytes', hex: keyHex }, { kind: 'uint', decimal: '18' }] });
  assert.equal(insertAndRead.entry.compactName, 'insert_and_read');
  assert.deepEqual(insertAndRead.args, [keyBytes, 18n]);
  const readBalance = checkedCall({ loaded, entrypoint: 'read_balance',
    arguments: [{ kind: 'bytes', hex: keyHex }] });
  assert.equal(readBalance.entry.compactName, 'read_balance');
  assert.deepEqual(readBalance.args, [keyBytes]);
});

const fieldReturn = {
  returnExactByteLength: null, returnBoundaryKind: 'field', returnByteLengthPolicy: null,
  returnMinimumInteger: null, returnFieldPayloadRequired: false,
  returnVectorElementType: null, returnVectorElementKind: null,
  returnFieldPayloadKind: 'canonical-field',
};
function toFieldCircuit(circuit) {
  const out = JSON.parse(JSON.stringify(circuit)
    .replaceAll('Uint<64>', 'Field')
    .replaceAll('Map<Bytes<32>, Uint<64>>', 'Map<Bytes<32>, Field>'));
  for (const wire of out.wires) {
    if (wire.name === 'balances') wire.name = 'registry';
  }
  return out;
}
async function fieldBundle() {
  const { abiJson, execJson } = await mapBundle('map_data_insert');
  const readExec = JSON.parse(await readFile(
    new URL(`../../../test/golden/midnight/map_read_js/contract.midnight-exec.json.golden`, import.meta.url), 'utf8'));
  return { abiJson, execJson, readExec };
}

test('c1-map-bytes32-field-v1 single-entry present-read returns Field on one Bytes32 arg', async () => {
  const { abiJson: baseAbi, execJson: baseExec, readExec } = await fieldBundle();
  const keyArg = structuredClone(baseAbi.declarationAbi.entries[0].publicArgs[1]);
  const abiJson = structuredClone(baseAbi);
  abiJson.declarationAbi.entries = [{
    sourceName: 'READ-REGISTRY', compactName: 'read_registry',
    returnType: 'Field', ...fieldReturn, publicArgs: [keyArg],
  }];
  const readCircuit = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'read_balance'));
  readCircuit.sourceName = 'READ-REGISTRY';
  readCircuit.compactName = 'read_registry';
  const execJson = structuredClone(baseExec);
  execJson.circuits = [readCircuit];
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_FIELD_CAPABILITY_ID);
  assert.deepEqual(capability.circuits, [{ compactName: 'read_registry', queryShape: 'present-read' }]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'READ-REGISTRY' }).compactName, 'read_registry');
  const loaded = { abi, circuits: [{ compactName: 'read_registry', class: 'provable' }] };
  const keyHex = 'cd'.repeat(32);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const readCall = checkedCall({ loaded, entrypoint: 'read_registry',
    arguments: [{ kind: 'bytes', hex: keyHex }] });
  assert.equal(readCall.entry.compactName, 'read_registry');
  assert.deepEqual(readCall.args, [keyBytes]);
  assert.deepEqual(encodeValue({
    type: { compactType: 'Field', returnType: 'Field', returnBoundaryKind: 'field', returnFieldPayloadKind: 'canonical-field' },
    value: 42n,
  }), { kind: 'field', decimal: '42' });
});

test('c1-map-bytes32-field-v1 single-entry insert-present-read returns Field on [key, value]', async () => {
  const { abiJson: baseAbi, execJson: baseExec, readExec } = await fieldBundle();
  const keyArg = structuredClone(baseAbi.declarationAbi.entries[0].publicArgs[1]);
  const valueArg = structuredClone(baseAbi.declarationAbi.entries[0].publicArgs[0]);
  const abiJson = structuredClone(baseAbi);
  abiJson.declarationAbi.entries = [{
    sourceName: 'INSERT-AND-READ-REGISTRY', compactName: 'insert_and_read_registry',
    returnType: 'Field', ...fieldReturn, publicArgs: [keyArg, valueArg],
  }];
  const insertRead = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'insert_and_read'));
  insertRead.sourceName = 'INSERT-AND-READ-REGISTRY';
  insertRead.compactName = 'insert_and_read_registry';
  insertRead.publicInputs[1].name = 'PAYLOAD';
  insertRead.publicInputs[1].compactName = 'payload';
  const execJson = structuredClone(baseExec);
  execJson.circuits = [insertRead];
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_FIELD_CAPABILITY_ID);
  assert.deepEqual(capability.circuits,
    [{ compactName: 'insert_and_read_registry', queryShape: 'insert-present-read' }]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'INSERT-AND-READ-REGISTRY' }).compactName, 'insert_and_read_registry');
  const loaded = { abi, circuits: [{ compactName: 'insert_and_read_registry', class: 'provable' }] };
  const keyHex = 'ab'.repeat(32);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const call = checkedCall({ loaded, entrypoint: 'insert_and_read_registry',
    arguments: [{ kind: 'bytes', hex: keyHex }, { kind: 'field', decimal: '7' }] });
  assert.equal(call.entry.compactName, 'insert_and_read_registry');
  assert.deepEqual(call.args, [keyBytes, 7n]);
});

test('c1-map-bytes32-field-v1 multi-entry admits insert-unit, insert-present-read and present-read on one cell', async () => {
  const { abiJson: baseAbi, execJson: baseExec, readExec } = await fieldBundle();
  const abiJson = structuredClone(baseAbi);
  const keyArg = structuredClone(abiJson.declarationAbi.entries[0].publicArgs[1]);
  const valueArg = structuredClone(abiJson.declarationAbi.entries[0].publicArgs[0]);
  abiJson.declarationAbi.entries.push(
    { sourceName: 'INSERT-AND-READ-REGISTRY', compactName: 'insert_and_read_registry',
      returnType: 'Field', ...fieldReturn, publicArgs: [structuredClone(keyArg), structuredClone(valueArg)] },
    { sourceName: 'READ-REGISTRY', compactName: 'read_registry',
      returnType: 'Field', ...fieldReturn, publicArgs: [structuredClone(keyArg)] },
  );
  const insertRead = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'insert_and_read'));
  insertRead.sourceName = 'INSERT-AND-READ-REGISTRY';
  insertRead.compactName = 'insert_and_read_registry';
  insertRead.publicInputs[1].name = 'PAYLOAD';
  insertRead.publicInputs[1].compactName = 'payload';
  const readCircuit = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'read_balance'));
  readCircuit.sourceName = 'READ-REGISTRY';
  readCircuit.compactName = 'read_registry';
  const execJson = structuredClone(baseExec);
  execJson.circuits.push(insertRead, readCircuit);
  const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
  assert.equal(capability.id, MAP_FIELD_CAPABILITY_ID);
  assert.equal(capability.cell, 0);
  assert.equal(capability.keyWidth, 32);
  assert.equal(capability.valueWidth, 32);
  assert.deepEqual(capability.circuits, [
    { compactName: 'update_registry', queryShape: 'insert-unit' },
    { compactName: 'insert_and_read_registry', queryShape: 'insert-present-read' },
    { compactName: 'read_registry', queryShape: 'present-read' },
  ]);
  assert.doesNotThrow(() => assertManifestCapability({ manifest: { mapCapability: capability }, capability }));
  const abi = await loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability });
  assert.equal(resolveEntry({ abi, name: 'UPDATE-REGISTRY' }).compactName, 'update_registry');
  assert.equal(resolveEntry({ abi, name: 'INSERT-AND-READ-REGISTRY' }).compactName, 'insert_and_read_registry');
  assert.equal(resolveEntry({ abi, name: 'READ-REGISTRY' }).compactName, 'read_registry');
  const loaded = { abi, circuits: [
    { compactName: 'update_registry', class: 'provable' },
    { compactName: 'insert_and_read_registry', class: 'provable' },
    { compactName: 'read_registry', class: 'provable' },
  ] };
  const keyHex = 'ef'.repeat(32);
  const keyBytes = Uint8Array.from(Buffer.from(keyHex, 'hex'));
  const update = checkedCall({ loaded, entrypoint: 'update_registry',
    arguments: [{ kind: 'field', decimal: '42' }, { kind: 'bytes', hex: keyHex }] });
  assert.equal(update.entry.compactName, 'update_registry');
  assert.deepEqual(update.args, [42n, keyBytes]);
  const insertAndRead = checkedCall({ loaded, entrypoint: 'insert_and_read_registry',
    arguments: [{ kind: 'bytes', hex: keyHex }, { kind: 'field', decimal: '43' }] });
  assert.equal(insertAndRead.entry.compactName, 'insert_and_read_registry');
  assert.deepEqual(insertAndRead.args, [keyBytes, 43n]);
  const readCall = checkedCall({ loaded, entrypoint: 'read_registry',
    arguments: [{ kind: 'bytes', hex: keyHex }] });
  assert.equal(readCall.entry.compactName, 'read_registry');
  assert.deepEqual(readCall.args, [keyBytes]);
  assert.deepEqual(encodeValue({
    type: { compactType: MAP_FIELD_VALUE_COMPACT, returnType: MAP_FIELD_VALUE_COMPACT,
      returnBoundaryKind: 'field', returnFieldPayloadKind: 'canonical-field' },
    value: 43n,
  }), { kind: 'field', decimal: '43' });
});

test('c1-map-bytes32-field-v1 rejects misshapen reads, writes and raw-data results', async () => {
  const { abiJson: baseAbi, execJson: baseExec, readExec } = await fieldBundle();
  const keyArg = structuredClone(baseAbi.declarationAbi.entries[0].publicArgs[1]);
  const valueArg = structuredClone(baseAbi.declarationAbi.entries[0].publicArgs[0]);
  const fieldEntry = (compactName, sourceName, returnType, publicArgs, extra = {}) => ({
    sourceName, compactName, returnType,
    ...(returnType === 'Field' ? { ...fieldReturn } : {}),
    ...extra, publicArgs,
  });
  // present-read with unit return refuses: shape returns Field but entry claims unit.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [fieldEntry('read_registry', 'READ-REGISTRY', '[]', [structuredClone(keyArg)])];
    const readCircuit = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'read_balance'));
    readCircuit.sourceName = 'READ-REGISTRY';
    readCircuit.compactName = 'read_registry';
    const execJson = structuredClone(baseExec);
    execJson.circuits = [readCircuit];
    assert.throws(() => deriveMapCapability({ abi: abiJson, exec: execJson }),
      /Map arguments and results are unsupported/);
  }
  // insert-present-read with mismatched read key wire refuses.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [fieldEntry('insert_and_read_registry', 'INSERT-AND-READ-REGISTRY',
      'Field', [structuredClone(keyArg), structuredClone(valueArg)])];
    const insertRead = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'insert_and_read'));
    insertRead.sourceName = 'INSERT-AND-READ-REGISTRY';
    insertRead.compactName = 'insert_and_read_registry';
    insertRead.publicInputs[1].name = 'PAYLOAD';
    insertRead.publicInputs[1].compactName = 'payload';
    insertRead.wires.push({
      id: 'wire-constant-key', type: 'Bytes<32>', role: null, storage: null,
      constant: { kind: 'bytes', hex: 'ff'.repeat(32) }, descriptor: 'd0',
    });
    insertRead.body.find((step) => step.step === 'query-map-read').keyWire = 'wire-constant-key';
    const execJson = structuredClone(baseExec);
    execJson.circuits = [insertRead];
    assert.throws(() => deriveMapCapability({ abi: abiJson, exec: execJson }),
      /Map query key is not the public key input/);
  }
  // insert-present-read with reversed [Field, Bytes<32>] arg order refuses.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [fieldEntry('insert_and_read_registry', 'INSERT-AND-READ-REGISTRY',
      'Field', [structuredClone(valueArg), structuredClone(keyArg)])];
    const insertRead = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'insert_and_read'));
    insertRead.sourceName = 'INSERT-AND-READ-REGISTRY';
    insertRead.compactName = 'insert_and_read_registry';
    insertRead.publicInputs = [
      { ...insertRead.publicInputs[1], order: 0, name: 'PAYLOAD', compactName: 'payload' },
      { ...insertRead.publicInputs[0], order: 1 },
    ];
    insertRead.transcriptOrder = [
      insertRead.transcriptOrder[1], insertRead.transcriptOrder[0],
      ...insertRead.transcriptOrder.slice(2),
    ];
    insertRead.transcriptOrder.forEach((row, seq) => { row.seq = seq; });
    const execJson = structuredClone(baseExec);
    execJson.circuits = [insertRead];
    assert.throws(() => deriveMapCapability({ abi: abiJson, exec: execJson }),
      /Map shape is outside the enrolled subset/);
  }
  // read-modify-write refuses on Map<Bytes<32>, Field>.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [fieldEntry('insert_and_read_registry', 'INSERT-AND-READ-REGISTRY',
      'Field', [structuredClone(keyArg), structuredClone(valueArg)])];
    const insertRead = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'insert_and_read'));
    insertRead.sourceName = 'INSERT-AND-READ-REGISTRY';
    insertRead.compactName = 'insert_and_read_registry';
    insertRead.publicInputs[1].name = 'PAYLOAD';
    insertRead.publicInputs[1].compactName = 'payload';
    insertRead.body.find((step) => step.step === 'query-map-insert').mapWrite.readModifyWrite = true;
    const execJson = structuredClone(baseExec);
    execJson.circuits = [insertRead];
    assert.throws(() => deriveMapCapability({ abi: abiJson, exec: execJson }),
      /Map audit admits insert operations only/);
  }
  // raw-data Field return refuses at loadAbi and at capability derivation.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [{
      sourceName: 'READ-REGISTRY', compactName: 'read_registry',
      returnType: 'Field', returnBoundaryKind: 'field', returnFieldPayloadKind: 'raw-data',
      publicArgs: [structuredClone(keyArg)],
    }];
    await assert.rejects(loadAbi({ abi: abiJson, env: mapEnv }), /Raw data fields are unsupported/);
    const readCircuit = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'read_balance'));
    readCircuit.sourceName = 'READ-REGISTRY';
    readCircuit.compactName = 'read_registry';
    const execJson = structuredClone(baseExec);
    execJson.circuits = [readCircuit];
    assert.throws(() => deriveMapCapability({ abi: abiJson, exec: execJson }),
      /Raw data boundaries are unsupported/);
  }
  // non-linkage scalar raw-data storage refuses even with a field-map capability.
  {
    const abiJson = structuredClone(baseAbi);
    abiJson.declarationAbi.entries = [fieldEntry('read_registry', 'READ-REGISTRY',
      'Field', [structuredClone(keyArg)])];
    abiJson.declarationAbi.storage.push({
      sourceName: 'EXTRA', compactName: 'extra', storage: 'ledger',
      compactType: 'Field', boundaryKind: 'field', fieldPayloadKind: 'raw-data',
      fieldPayloadShape: 'non-empty-data-payload',
    });
    const readCircuit = toFieldCircuit(readExec.circuits.find((c) => c.compactName === 'read_balance'));
    readCircuit.sourceName = 'READ-REGISTRY';
    readCircuit.compactName = 'read_registry';
    const cleanAbi = structuredClone(baseAbi);
    cleanAbi.declarationAbi.entries = [fieldEntry('read_registry', 'READ-REGISTRY',
      'Field', [structuredClone(keyArg)])];
    const cleanExec = structuredClone(baseExec);
    cleanExec.circuits = [structuredClone(readCircuit)];
    const capability = deriveMapCapability({ abi: cleanAbi, exec: cleanExec });
    await assert.rejects(loadAbi({ abi: abiJson, env: mapEnv, mapCapability: capability }),
      /Raw data fields are unsupported/);
  }
});
