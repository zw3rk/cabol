// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Deterministic C1 public ledger map readback: real map iterator, exact
// bytes32 keys and uint64 values, duplicates and malformed rows refuse,
// entries sort by key hex with nothing omitted. No SDK or network.
import test from 'node:test';
import assert from 'node:assert/strict';
import { read } from '../../../runtime/midnight/read.mjs';
import { encodeMapEntries } from '../../../runtime/midnight/map-capability.mjs';

const ON = { CABOL_MIDNIGHT_MAP_READS: '1' };
const OFF = {};
const KEY_A_HEX = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const KEY_B_HEX = 'ff'.repeat(32);
const keyA = () => Uint8Array.from(Buffer.from(KEY_A_HEX, 'hex'));
const keyB = () => Uint8Array.from(Buffer.from(KEY_B_HEX, 'hex'));

// The executor's ledger map accessor exposes the real [Symbol.iterator]
// yielding [key, value] runtime pairs; the readback consumes exactly that.
const accessor = (pairs) => ({
  *[Symbol.iterator]() {
    for (const pair of pairs) yield pair;
  },
});

test('empty maps read back complete with no entries', () => {
  assert.deepEqual(encodeMapEntries({ accessor: accessor([]) }), { kind: 'map', entries: [] });
});

test('asymmetric value 171205 and max uint64 encode exactly and sort by key', () => {
  const out = encodeMapEntries({ accessor: accessor([[keyB(), 18446744073709551615n], [keyA(), 171205n]]) });
  assert.deepEqual(out, { kind: 'map', entries: [
    { key: { kind: 'bytes', hex: KEY_A_HEX }, value: { kind: 'uint', decimal: '171205' } },
    { key: { kind: 'bytes', hex: KEY_B_HEX }, value: { kind: 'uint', decimal: '18446744073709551615' } },
  ] });
});

test('duplicate keys refuse instead of collapsing', () => {
  assert.throws(() => encodeMapEntries({ accessor: accessor([[keyA(), 1n], [keyA(), 2n]]) }));
});

test('malformed iteration rows, wrong types and out-of-range values refuse', () => {
  const bad = [
    [[KEY_A_HEX, 1n]], // raw hex string is not the runtime bytes form
    [[keyA().slice(0, 31), 1n]], // short key
    [[keyA(), -1n]], // negative value
    [[keyA(), 18446744073709551616n]], // uint64 overflow
    [[keyA(), '171205']], // decimal string is not the runtime bigint form
    [[keyA()]], // not a pair
    [null],
  ];
  for (const pairs of bad) {
    assert.throws(() => encodeMapEntries({ accessor: accessor(pairs) }));
  }
  assert.throws(() => encodeMapEntries({ accessor: {} }));
  assert.throws(() => encodeMapEntries({ accessor: null }));
});

const mapRow = () => ({ sourceName: 'BALANCES', compactName: 'balances',
  storage: 'ledger', compactType: 'Map<Bytes<32>, Uint<64>>', boundaryKind: 'map',
  mapOf: { key_type: 'BYTESTRING', value_type: 'INTEGER' },
  mapBoundary: {
    key: { mapType: 'BYTESTRING', compactType: 'Bytes<32>', exactByteLength: 32,
      boundaryKind: 'bytes', byteLengthPolicy: 'exact' },
    value: { mapType: 'INTEGER', compactType: 'Uint<64>', boundaryKind: 'uint', minimumInteger: 0 },
  } });
const capability = { id: 'c1-map-bytes32-uint64-v1', cell: 0, keyWidth: 32,
  valueWidth: 8, circuits: [{ compactName: 'beta_read', queryShape: 'present-read' }] };

const profile = { format: 'cabol-midnight-profile', version: 1, name: 'test',
  networkId: 'devnet', irMinor: 0,
  runtime: { nodeMajor: 24, compactRuntime: '0.16.0', compactJs: '2.5.0',
    midnightJs: '4.0.4', walletFacade: '3.0.0', proofServer: '8.0.3' },
  zkir: { version: '2.1.0' },
  serializer: { kind: 'cabol-ocaml', format: 'ir-source-v2', major: 2, minor: 0 },
  endpoints: { rpc: 'http://localhost:1/', indexer: 'http://localhost:1/',
    indexerWS: 'ws://localhost:1/', proofServer: 'http://localhost:1/' },
  timeouts: { toolSeconds: 10, walletSyncSeconds: 10, transactionSeconds: 10 } };
const manifestProfile = { networkId: 'devnet', irMinor: 0, runtime: { ...profile.runtime },
  serializer: { ...profile.serializer }, zkir: { ...profile.zkir } };

async function readWith({ accessor: acc, env, mapCapability: mapCap, onProvider } = {}) {
  const loaded = { abi: { storage: [mapRow()] }, mapCapability: mapCap,
    packageDigest: 'a'.repeat(64), module: { ledger: () => ({ balances: acc }) } };
  return read({ env, loaded, profile, validatedBundle: { manifest: { profile: manifestProfile } },
    contractAddress: 'b'.repeat(64), deadlineEpochMs: Date.now() + 60000,
    dependencies: {
      loadCheckedContract: async () => loaded,
      createPublicDataProvider: async () => {
        onProvider?.();
        return { queryContractState: async () => ({ data: null }) };
      },
      verifyDeployedIdentity: async () => {},
    } });
}

test('read serves the full sorted map with the current opt-in and verified capability', async () => {
  const out = await readWith({ accessor: accessor([[keyB(), 18446744073709551615n], [keyA(), 171205n]]),
    env: ON, mapCapability: capability });
  assert.equal(out.ledger.length, 1);
  assert.deepEqual(out.ledger[0].value, { kind: 'map', entries: [
    { key: { kind: 'bytes', hex: KEY_A_HEX }, value: { kind: 'uint', decimal: '171205' } },
    { key: { kind: 'bytes', hex: KEY_B_HEX }, value: { kind: 'uint', decimal: '18446744073709551615' } },
  ] });
});

test('read refuses with the flag off, without capability, or on duplicate keys', async () => {
  await assert.rejects(readWith({ accessor: accessor([[keyA(), 1n]]), env: OFF, mapCapability: capability }),
    { code: 'MIDNIGHT-PRODUCT-INPUT' });
  await assert.rejects(readWith({ accessor: accessor([[keyA(), 1n]]), env: ON, mapCapability: null }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  await assert.rejects(readWith({ accessor: accessor([[keyA(), 1n], [keyA(), 2n]]), env: ON, mapCapability: capability }),
    { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});

test('refused map reads create no provider; the scalar route still does', async () => {
  let providerCalls = 0;
  const onProvider = () => { providerCalls += 1; };
  await assert.rejects(readWith({ accessor: accessor([[keyA(), 1n]]),
    env: OFF, mapCapability: capability, onProvider }), { code: 'MIDNIGHT-PRODUCT-INPUT' });
  await assert.rejects(readWith({ accessor: accessor([[keyA(), 1n]]),
    env: ON, mapCapability: null, onProvider }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  assert.equal(providerCalls, 0);
  const scalarRow = { sourceName: 'COUNT', compactName: 'count',
    storage: 'ledger', compactType: 'Uint<64>' };
  const loaded = { abi: { storage: [scalarRow] }, mapCapability: null,
    packageDigest: 'a'.repeat(64), module: { ledger: () => ({ count: 7n }) } };
  const out = await read({ env: OFF, loaded, profile,
    validatedBundle: { manifest: { profile: manifestProfile } },
    contractAddress: 'b'.repeat(64), deadlineEpochMs: Date.now() + 60000,
    dependencies: {
      loadCheckedContract: async () => loaded,
      createPublicDataProvider: async () => {
        onProvider();
        return { queryContractState: async () => ({ data: null }) };
      },
      verifyDeployedIdentity: async () => {},
    } });
  assert.equal(providerCalls, 1);
  assert.deepEqual(out.ledger, [{ sourceName: 'COUNT', compactName: 'count',
    value: { kind: 'uint', decimal: '7' } }]);
});
