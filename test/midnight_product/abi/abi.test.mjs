import test from 'node:test';
import assert from 'node:assert/strict';
import { loadAbi, resolveEntry, describeAbi } from '../../../runtime/midnight/abi.mjs';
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
