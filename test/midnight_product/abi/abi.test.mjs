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
