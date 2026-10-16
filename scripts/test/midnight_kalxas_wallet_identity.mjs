#!/usr/bin/env node
// Derive only public identities for a fresh CABOL local wallet. Secret input and
// derived role keys never enter argv, stdout, reports, or the owner handoff.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { HDWallet, Roles } from '@midnight-ntwrk/wallet-sdk-hd';
import { createKeystore, PublicKey } from '@midnight-ntwrk/wallet-sdk-unshielded-wallet';
import { CompactTypeBytes, persistentHash } from '@midnight-ntwrk/compact-runtime';
import { DustSecretKey, nativeToken } from '@midnight-ntwrk/ledger-v8';
import { DustAddress } from '@midnight-ntwrk/wallet-sdk-address-format';

let raw;
let wallet;
let dustSecretKey;
const secrets = [];
try {
  const chunks = [];
  for await (const chunk of process.stdin) {
    chunks.push(chunk);
    if (chunks.reduce((sum, item) => sum + item.length, 0) > 4096) throw Error('input-size');
  }
  const input = JSON.parse(Buffer.concat(chunks).toString('utf8'));
  if (Object.keys(input).sort().join(',') !== 'network,ownerSecretHex,rootSeedHex' ||
      input.network !== 'undeployed' || !/^[0-9a-f]{64}$/.test(input.rootSeedHex) ||
      !/^[0-9a-f]{64}$/.test(input.ownerSecretHex))
    throw Error('input-shape');
  raw = Buffer.from(input.rootSeedHex, 'hex');
  const result = HDWallet.fromSeed(raw);
  if (result?.type !== 'seedOk') throw Error('hd-seed');
  wallet = result.hdWallet;
  const account = wallet.selectAccount(0);
  const unshielded = account.selectRole(Roles.NightExternal).deriveKeyAt(0);
  if (unshielded?.type !== 'keyDerived' || unshielded.key?.length !== 32)
    throw Error('hd-role');
  secrets.push(unshielded.key);
  const address = PublicKey.fromKeyStore(createKeystore(unshielded.key, 'undeployed')).address;
  const dust = account.selectRole(Roles.Dust).deriveKeyAt(0);
  if (dust?.type !== 'keyDerived' || dust.key?.length !== 32) throw Error('dust-hd-role');
  secrets.push(dust.key);
  dustSecretKey = DustSecretKey.fromSeed(dust.key);
  const dustReceiverAddress = DustAddress.encodePublicKey('undeployed', dustSecretKey.publicKey);
  const nativeNightTokenType = nativeToken().raw;
  const domain = new TextEncoder().encode('bboard:pk:');
  const byte10 = new CompactTypeBytes(10), byte32 = new CompactTypeBytes(32);
  const pair = {
    alignment: () => [...byte10.alignment(), ...byte32.alignment()],
    toValue: ([left, right]) => [...byte10.toValue(left), ...byte32.toValue(right)],
    fromValue: value => [byte10.fromValue(value), byte32.fromValue(value)],
  };
  const ownerSecret = Buffer.from(input.ownerSecretHex, 'hex');
  secrets.push(ownerSecret);
  const sourceKey = Buffer.from(persistentHash(pair,
    [domain, Uint8Array.from(ownerSecret)])).toString('hex');
  if (!/^[0-9a-f]{64}$/.test(sourceKey) || !/^[0-9a-f]{64}$/.test(nativeNightTokenType) ||
      typeof address !== 'string' || !address ||
      typeof dustReceiverAddress !== 'string' || !dustReceiverAddress)
    throw Error('public-identity');
  process.stdout.write(JSON.stringify({format: 'cabol-kalxas-public-wallet-identity',
    version: 1, network: 'undeployed', unshieldedAddress: address,
    dustReceiverAddress, nativeNightTokenType, sourceKey}) + '\n');
} catch {
  process.stderr.write('CABOL fresh wallet public derivation failed\n');
  process.exitCode = 1;
} finally {
  for (const key of secrets) key.fill(0);
  dustSecretKey?.clear();
  wallet?.clear();
  raw?.fill(0);
}
