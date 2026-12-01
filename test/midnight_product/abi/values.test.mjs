import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { FIELD_MODULUS, parseArguments, toRuntimeValue, encodeValue, decodeValue,
  argumentType, toRuntimeArgument, decodeArgument } from '../../../runtime/midnight/values.mjs';
const uint = { compactType: 'Uint<64>' };
const field = { compactType: 'Field' };
const pic = { compactType: 'Bytes<4>', byteLengthPolicy: 'max' };
const octets = { compactType: 'Bytes<4>', byteLengthPolicy: 'exact' };
const bad = (fn) => assert.throws(fn, (e) => e.code === 'MIDNIGHT-PRODUCT-INPUT' && e.exitCode === 2);

test('Uint64 and field boundaries preserve every digit', () => {
  for (const [type, max] of [[uint, (1n << 64n) - 1n], [field, FIELD_MODULUS - 1n]]) {
    for (const value of [0n, 1n, max]) assert.equal(decodeValue({ type, value: encodeValue({ type, value }) }), value);
    for (const value of [-1n, max + 1n, 1, Number.MAX_SAFE_INTEGER + 1, '-1', '1e3', '1.0', ' 1', '+1', '']) bad(() => toRuntimeValue({ type, value }));
  }
});
test('PIC X counts UTF-8 bytes and pads without truncation', () => {
  assert.deepEqual(toRuntimeValue({ type: pic, value: 'é' }), Uint8Array.of(195,169,0,0));
  assert.equal(Buffer.from(toRuntimeValue({ type: pic, value: '💫' })).toString('hex'), 'f09f92ab');
  for (const value of ['ééé', '💫a', '\ud800']) bad(() => toRuntimeValue({ type: pic, value }));
});
test('OCTET-VECTOR and typed hex require exact byte lengths', () => {
  const raw = Uint8Array.of(0,255,0,128);
  assert.deepEqual(toRuntimeValue({ type: octets, value: 'hex:00ff0080' }), raw);
  assert.deepEqual(encodeValue({ type: octets, value: raw }), { kind: 'bytes', hex: '00ff0080' });
  for (const value of ['text', 'hex:ff', 'hex:0g000000', 'hex:0000000', { kind: 'bytes', hex: '00' }]) bad(() => toRuntimeValue({ type: octets, value }));
});
test('boolean and unit have exact wire shapes and runtime representations', () => {
  const type = { compactType: 'Boolean' };
  assert.equal(toRuntimeValue({ type, value: 'false' }), false);
  assert.equal(decodeValue({ type, value: { kind: 'boolean', value: true } }), true);
  bad(() => decodeValue({ type, value: { kind: 'boolean', value: 'false' } }));
  bad(() => encodeValue({ type: uint, value: '1' }));
  assert.equal(encodeValue({ type: { returnType: '[]' }, value: undefined }), null);
  assert.equal(encodeValue({ type: { returnType: '[]' }, value: [] }), null);
  assert.deepEqual(decodeValue({ type: { returnType: '[]' }, value: null }), []);
  bad(() => toRuntimeValue({ type: { returnType: '[]' }, value: [1] }));
  bad(() => toRuntimeValue({ type: { returnType: '[]' }, value: 0 }));
});
test('positional and named arguments use only ABI aliases and reject duplicate aliases', () => {
  const entry = { publicArgs: [{ ...uint, sourceName: 'THE-AMOUNT', compactName: 'the_amount' }, { ...pic, sourceName: 'MSG', compactName: 'msg' }] };
  assert.deepEqual(parseArguments({ entry, arguments: ['18446744073709551615','ok'] }), [18446744073709551615n, Uint8Array.of(111,107,0,0)]);
  assert.deepEqual(parseArguments({ entry, arguments: { 'the-amount': '1', MSG: 'a' } }), [1n,Uint8Array.of(97,0,0,0)]);
  for (const args of [[], ['1'], ['1','a','x'], { THE_AMOUNT:'1', 'THE-AMOUNT':'1', MSG:'a' }, { 'THE AMOUNT':'1', MSG:'a' }]) bad(() => parseArguments({ entry, arguments: args }));
});
test('ambiguous grouped source aliases require distinct emitted names', () => {
  const entry = { publicArgs: ['left_value','right_value'].map((compactName) => ({ ...uint, sourceName:'VALUE',compactName })) };
  assert.deepEqual(parseArguments({ entry, arguments: { left_value:'1',right_value:'2' } }), [1n,2n]);
  bad(() => parseArguments({ entry, arguments: { VALUE:'1',right_value:'2' } }));
});
test('frozen wire fixture scalars decode; unsafe integer and composite fail', async () => {
  const fixture = JSON.parse(await readFile(new URL('../fixtures/protocol-v1.json', import.meta.url), 'utf8'));
  for (const kind of fixture.circuits.runtimeKinds) {
    const value = fixture.typedValues[kind];
    const type = {kind, ...(kind === 'bytes' ? {length:2} : {})};
    assert.deepEqual(encodeValue({ type, value: decodeValue({ type,value }) }), value);
  }
  bad(() => decodeValue({ type:uint,value:fixture.negativeExamples[0].value }));
  bad(() => toRuntimeValue({ type:{kind:'vector'},value:[] }));
  bad(() => toRuntimeValue({ type:{...uint,occursCount:2},value:'1' }));
  bad(() => toRuntimeValue({ type:{...field,fieldPayloadKind:'raw-data'},value:'1' }));
});
test('invalid inputs never appear in boundary error messages', () => {
  const secret = 'SENTINEL-PRIVATE-VALUE';
  for (const type of [uint,field,octets]) {
    assert.throws(() => toRuntimeValue({type,value:secret}), (e) => !e.message.includes(secret));
  }
});

for (const [label, type8, type7] of [
  ['compact', { compactType: 'Uint<8>' }, { compactType: 'Uint<7>' }],
  ['declarative', { kind: 'uint', bits: 8 }, { kind: 'uint', bits: 7 }],
]) {
  test(`${label} integer widths match the executor byte boundaries`, () => {
    for (const value of [0n, 255n]) {
      assert.equal(toRuntimeValue({ type: type8, value: value.toString() }), value);
      assert.equal(decodeValue({ type: type8, value: encodeValue({ type: type8, value }) }), value);
    }
    bad(() => toRuntimeValue({ type: type8, value: '256' }));
    bad(() => toRuntimeValue({ type: type7, value: '127' }));
  });
}

test('c1-map-bytes32-field-v1 raw-data Field public arguments decode, other raw-data refuses', () => {
  const rawField = {
    compactType: 'Field', boundaryKind: 'field', storage: 'linkage',
    fieldPayloadKind: 'raw-data', fieldPayloadShape: 'non-empty-data-payload',
  };
  assert.deepEqual(argumentType({ type: rawField }), { kind: 'field', rawDataArgument: true });
  assert.equal(toRuntimeArgument({ type: rawField, value: '42' }), 42n);
  assert.equal(decodeArgument({ type: rawField, value: { kind: 'field', decimal: '42' } }), 42n);
  assert.equal(
    decodeValue({ type: { compactType: 'Field' }, value: { kind: 'field', decimal: '42' } }),
    toRuntimeArgument({ type: rawField, value: { kind: 'field', decimal: '42' } }),
  );
  for (const change of [
    { boundaryKind: 'uint' },
    { fieldPayloadShape: 'empty-data-payload' },
    { fieldPayloadShape: undefined },
    { storage: 'ledger' },
    { storage: 'working' },
    { fieldRangePolicy: 'range' },
    { fieldMinimumInteger: 0 },
    { fieldMaximumInteger: 1 },
    { fieldModulus: '52435875175126190479447740508185965837690552500527637822603658996438581184513' },
    { occursCount: 1 },
    { mapOf: { key_type: 'BYTESTRING', value_type: 'DATA' } },
  ]) {
    bad(() => argumentType({ type: { ...rawField, ...change } }));
    bad(() => toRuntimeArgument({ type: { ...rawField, ...change }, value: '42' }));
    bad(() => decodeArgument({ type: { ...rawField, ...change }, value: { kind: 'field', decimal: '42' } }));
  }
  bad(() => toRuntimeValue({ type: { ...field, fieldPayloadKind: 'raw-data' }, value: '1' }));
  bad(() => decodeValue({ type: { ...field, fieldPayloadKind: 'raw-data' }, value: { kind: 'field', decimal: '1' } }));
  bad(() => encodeValue({ type: { ...field, fieldPayloadKind: 'raw-data' }, value: 1n }));
});

test('c1-map-bytes32-field-v1 canonical-field Field results encode present-read values', () => {
  const canonicalReturn = {
    compactType: 'Field', returnType: 'Field',
    returnBoundaryKind: 'field', returnFieldPayloadKind: 'canonical-field',
  };
  for (const value of [0n, 1n, 42n, FIELD_MODULUS - 1n]) {
    const encoded = encodeValue({ type: canonicalReturn, value });
    assert.deepEqual(encoded, { kind: 'field', decimal: value.toString() });
    assert.equal(decodeValue({ type: canonicalReturn, value: encoded }), value);
    assert.equal(toRuntimeValue({ type: canonicalReturn, value: value.toString() }), value);
  }
  bad(() => toRuntimeValue({ type: canonicalReturn, value: FIELD_MODULUS.toString() }));
  bad(() => encodeValue({ type: canonicalReturn, value: FIELD_MODULUS }));
  bad(() => encodeValue({ type: canonicalReturn, value: '42' }));
  for (const rawReturn of [
    { ...canonicalReturn, returnFieldPayloadKind: 'raw-data' },
    { ...canonicalReturn, returnUsage: 'DATA' },
  ]) {
    bad(() => toRuntimeValue({ type: rawReturn, value: '1' }));
    bad(() => decodeValue({ type: rawReturn, value: { kind: 'field', decimal: '1' } }));
    bad(() => encodeValue({ type: rawReturn, value: 1n }));
  }
});
