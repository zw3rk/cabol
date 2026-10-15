import test from 'node:test';
import assert from 'node:assert/strict';
import { loadAbi } from '../../../runtime/midnight/abi.mjs';
import { checkedCall } from '../../../runtime/midnight/call.mjs';
import { argumentType, decodeArgument, parseArguments, scalarType,
  decodeValue, encodeValue } from '../../../runtime/midnight/values.mjs';

const vector = { sourceName: 'VALUES', compactName: 'values', storage: 'linkage',
  compactType: 'Vector<Uint<64>>', boundaryKind: 'vector', occursCount: 2,
  vectorElementType: 'Uint<64>', vectorElementKind: 'uint' };
const uint = (decimal) => ({ kind: 'uint', decimal });
const pair = (...items) => ({ kind: 'vector', items });
const entry = { sourceName: 'SET-FIRST', compactName: 'set_first', returnType: 'Uint<64>',
  publicArgs: [vector] };
const raw = () => ({ format: 'cabol-midnight-abi', version: 1, abiSchemaVersion: 3,
  contract: 'PAIR', declarationAbi: { version: 3, entries: [structuredClone(entry)],
    storage: [structuredClone(vector)], witnessCallbacks: [] } });
const rejects = (fn) => assert.throws(fn, (error) => error.code === 'MIDNIGHT-PRODUCT-INPUT');

test('fixed public pairs preserve full Uint64 values through real call argument decoding', async () => {
  const abi = await loadAbi({ abi: raw() });
  const loaded = { abi, circuits: [{ compactName: 'set_first', class: 'provable' }] };
  const args = [pair(uint('0'), uint('18446744073709551615'))];
  assert.deepEqual(checkedCall({ loaded, entrypoint: 'SET-FIRST', arguments: args }).args,
    [[0n, 18446744073709551615n]]);
  assert.deepEqual(parseArguments({ entry, arguments: [['7', '19']] }), [[7n, 19n]]);
  assert.deepEqual(parseArguments({ entry, arguments: { VALUES: args[0] } }),
    [[0n, 18446744073709551615n]]);
});

test('vector length and element type come from exact ABI metadata', () => {
  assert.equal(argumentType({ type: vector }).length, 2);
  for (const change of [
    { occursCount: undefined }, { occursCount: 1 }, { occursCount: 3 },
    { storage: 'ledger' }, { storage: 'working' }, { boundaryKind: 'uint' },
    { vectorElementType: 'Uint<32>' }, { vectorElementKind: 'field' },
    { compactType: 'Vector<Field>' }, { exactByteLength: 16 }, { usage: 'DATA' },
  ]) rejects(() => argumentType({ type: { ...vector, ...change } }));
});

test('typed pairs reject wrong cardinality, holes, bad integers and extra fields', () => {
  for (const value of [
    pair(), pair(uint('1')), pair(uint('1'), uint('2'), uint('3')),
    pair(uint('-1'), uint('2')), pair(uint('18446744073709551616'), uint('2')),
    pair(uint(9007199254740992), uint('2')), pair(uint('1e3'), uint('2')),
    pair(uint('1'), { kind: 'field', decimal: '2' }),
    { ...pair(uint('1'), uint('2')), ignored: true }, [1n, 2n],
  ]) rejects(() => decodeArgument({ type: vector, value }));
  const hole = Array(2); hole[1] = uint('2');
  rejects(() => decodeArgument({ type: vector, value: pair(...hole) }));
  rejects(() => parseArguments({ entry, arguments: [hole] }));
});

test('vector arguments do not open scalar witness, storage or result codecs', async () => {
  rejects(() => scalarType({ type: vector }));
  rejects(() => decodeValue({ type: vector, value: pair(uint('1'), uint('2')) }));
  rejects(() => encodeValue({ type: vector, value: [1n, 2n] }));
  for (const role of ['ledger', 'working', 'witness']) {
    const abi = raw(); abi.declarationAbi.storage[0].storage = role;
    await assert.rejects(loadAbi({ abi }));
  }
  const result = raw();
  Object.assign(result.declarationAbi.entries[0], { returnType: 'Vector<Uint<64>>',
    returnOccursCount: 2, returnBoundaryKind: 'vector', returnVectorElementType: 'Uint<64>' });
  await assert.rejects(loadAbi({ abi: result }));
  const callback = raw();
  callback.declarationAbi.witnessCallbacks = [{ ...vector, sourceName: 'GET',
    compactName: 'get', arguments: [] }];
  await assert.rejects(loadAbi({ abi: callback }));
});

test('the first vector slice has one declaration and one public argument per vector entry', async () => {
  const missing = raw(); missing.declarationAbi.storage = [];
  await assert.rejects(loadAbi({ abi: missing }));
  const duplicate = raw(); duplicate.declarationAbi.storage.push({ ...vector,
    sourceName: 'OTHER', compactName: 'other' });
  await assert.rejects(loadAbi({ abi: duplicate }));
  const mixed = raw(); mixed.declarationAbi.entries[0].publicArgs.push({
    sourceName: 'AMOUNT', compactName: 'amount', compactType: 'Uint<64>' });
  await assert.rejects(loadAbi({ abi: mixed }));
});
