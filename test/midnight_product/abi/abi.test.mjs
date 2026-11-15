import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { loadAbi, resolveEntry, describeAbi } from '../../../runtime/midnight/abi.mjs';
import { checkedCall } from '../../../runtime/midnight/call.mjs';
import { read } from '../../../runtime/midnight/read.mjs';
import { deriveMapCapability, assertManifestCapability, encodeMapEntries,
  MAP_FIELD_CAPABILITY_ID, MAP_CAPABILITY_ID } from '../../../runtime/midnight/map-capability.mjs';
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
