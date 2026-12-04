import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, chmod, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { main, abortable, firstEmission, selectFundingUtxos, hasRegistrationInclusion, hasSyncedRegisteredOutputs, spendableDust } from
  '../../../scripts/test/midnight_kalxas_dust_bootstrap.mjs';
import { validateProfile } from '../../../runtime/midnight/config.mjs';

const profileFixture = JSON.parse(await (await import('node:fs/promises')).readFile(
  new URL('../fixtures/protocol-v1.json', import.meta.url), 'utf8')).profile;
const TX = 'a'.repeat(64), OWNER = '1'.repeat(64), TOKEN = '0'.repeat(64);

test('funding selection binds tx, exact owner, native token, outpoint, value and unspent wallet state', () => {
  const availableCoins = [
    { utxo: { intentHash: 'b'.repeat(64), outputNo: 2, owner: OWNER, type: TOKEN, value: 41n }, meta: { registeredForDustGeneration: false } },
    { utxo: { intentHash: 'c'.repeat(64), outputNo: 3, owner: '2'.repeat(64), type: TOKEN, value: 55n }, meta: { registeredForDustGeneration: false } },
    { utxo: { intentHash: 'd'.repeat(64), outputNo: 4, owner: OWNER, type: 'f'.repeat(64), value: 61n }, meta: { registeredForDustGeneration: false } },
    { utxo: { intentHash: 'e'.repeat(64), outputNo: 5, owner: OWNER, type: TOKEN, value: 67n }, meta: { registeredForDustGeneration: true } },
  ];
  const indexedOutputs = [
    { transactionHash: TX, owner: OWNER, tokenType: TOKEN, value: '41', outputIndex: 2, intentHash: 'b'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: null },
    { transactionHash: TX, owner: '2'.repeat(64), tokenType: TOKEN, value: '55', outputIndex: 3, intentHash: 'c'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: null },
    { transactionHash: TX, owner: OWNER, tokenType: 'f'.repeat(64), value: '61', outputIndex: 4, intentHash: 'd'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: null },
    { transactionHash: TX, owner: OWNER, tokenType: TOKEN, value: '67', outputIndex: 5, intentHash: 'e'.repeat(64), registeredForDustGeneration: true, spentAtTransaction: null },
    { transactionHash: TX, owner: OWNER, tokenType: TOKEN, value: '71', outputIndex: 6, intentHash: 'f'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: null },
    { transactionHash: TX, owner: OWNER, tokenType: TOKEN, value: '73', outputIndex: 7, intentHash: 'a'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: { hash: '9'.repeat(64) } },
    { transactionHash: '9'.repeat(64), owner: OWNER, tokenType: TOKEN, value: '79', outputIndex: 8, intentHash: '8'.repeat(64), registeredForDustGeneration: false, spentAtTransaction: null },
  ];
  const selected = selectFundingUtxos({ indexedOutputs, availableCoins, fundingTxHash: TX, owner: OWNER, nativeTokenType: TOKEN });
  assert.deepEqual(selected.map(({ row }) => row.outputIndex), [2]);
  assert.throws(() => selectFundingUtxos({ indexedOutputs: [], availableCoins, fundingTxHash: TX,
    owner: '8'.repeat(64), nativeTokenType: TOKEN }), /pending/);
});

test('ready gates bind SDK identifier, exact spent funding inputs, replacement outputs and spendable DUST', () => {
  const registrationIdentifier = '4'.repeat(64);
  const tx = { hash: '2'.repeat(64), identifiers: [registrationIdentifier], transactionResult: { status: 'SUCCESS' },
    block: { hash: '3'.repeat(64), height: 4 },
    unshieldedSpentOutputs: [{ owner: 'night-fresh', tokenType: TOKEN, intentHash: 'b'.repeat(64), outputIndex: 2, value: '41' }],
    unshieldedCreatedOutputs: [{ owner: 'night-fresh', tokenType: TOKEN, intentHash: 'c'.repeat(64), outputIndex: 0,
      value: '41', registeredForDustGeneration: true }] };
  const inputs = [{ intentHash: 'b'.repeat(64), outputIndex: 2, value: '41' }];
  assert.equal(hasRegistrationInclusion({ ...tx, block: undefined }, registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion({ ...tx, transactionResult: { status: 'FAILURE' } }, registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion(tx, tx.hash, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion(tx, registrationIdentifier, 'night-fresh', TOKEN, inputs), true);
  assert.equal(hasRegistrationInclusion({ ...tx, unshieldedSpentOutputs: [...tx.unshieldedSpentOutputs,
    { ...tx.unshieldedSpentOutputs[0], intentHash: '5'.repeat(64), outputIndex: 9 }] },
  registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion({ ...tx, unshieldedSpentOutputs: [
    ...tx.unshieldedSpentOutputs, ...tx.unshieldedSpentOutputs,
  ] }, registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion({ ...tx, unshieldedCreatedOutputs: [
    ...tx.unshieldedCreatedOutputs, { ...tx.unshieldedCreatedOutputs[0], outputIndex: 1 },
  ] }, registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  assert.equal(hasRegistrationInclusion({ ...tx, unshieldedCreatedOutputs: [
    { ...tx.unshieldedCreatedOutputs[0], value: '40' },
  ] }, registrationIdentifier, 'night-fresh', TOKEN, inputs), false);
  const replacement = tx.unshieldedCreatedOutputs[0];
  const registeredState = { unshielded: { availableCoins: [{ utxo: { intentHash: replacement.intentHash,
    outputNo: replacement.outputIndex, owner: OWNER, type: TOKEN, value: 41n },
  meta: { registeredForDustGeneration: true } }] }, dust: { availableCoins: [{}], balance: () => 1n } };
  assert.equal(hasSyncedRegisteredOutputs(registeredState, [replacement], 'night-fresh', OWNER, TOKEN), true);
  assert.equal(hasSyncedRegisteredOutputs({ ...registeredState, unshielded: { availableCoins: [] } },
    [replacement], 'night-fresh', OWNER, TOKEN), false);
  assert.equal(hasSyncedRegisteredOutputs({ ...registeredState, unshielded: { availableCoins: [
    { ...registeredState.unshielded.availableCoins[0], meta: { registeredForDustGeneration: false } },
  ] } }, [replacement], 'night-fresh', OWNER, TOKEN), false);
  assert.equal(spendableDust({ dust: { availableCoins: [{}], balance: () => 0n } }), false);
  assert.equal(spendableDust({ dust: { availableCoins: [], balance: () => 1n } }), false);
  assert.equal(spendableDust({ dust: { availableCoins: [{}], balance: () => 1n } }), true);
});

async function privateFixture(t) {
  const dir = await mkdtemp(join(tmpdir(), 'cabol-kalxas-bootstrap-'));
  t.after(() => rm(dir, { recursive: true, force: true }));
  await chmod(dir, 0o700);
  const privateDir = join(dir, 'private'); await mkdir(privateDir, { mode: 0o700 });
  const seedPath = join(privateDir, 'wallet.seed'), passwordPath = join(privateDir, 'wallet.password');
  await writeFile(seedPath, 'ab'.repeat(32), { mode: 0o600 });
  await writeFile(passwordPath, 'unused-secret', { mode: 0o600 });
  const identity = { format: 'cabol-kalxas-public-wallet-identity', version: 1, network: 'undeployed',
    unshieldedAddress: 'night-fresh', dustReceiverAddress: 'dust-fresh', nativeNightTokenType: TOKEN };
  const request = { format: 'cabol-kalxas-disposable-funding-request', version: 1, network: 'undeployed',
    unshieldedAddress: 'night-fresh', dustReceiverAddress: 'dust-fresh', nativeNightTokenType: TOKEN };
  await writeFile(join(privateDir, 'public-identity.json'), JSON.stringify(identity), { mode: 0o600 });
  await writeFile(join(privateDir, 'funding-request.json'), JSON.stringify(request), { mode: 0o600 });
  const profile = structuredClone(profileFixture);
  profile.networkId = 'devnet';
  profile.endpoints = { rpc: 'http://127.0.0.1:1234', indexer: 'http://127.0.0.1:1235',
    indexerWS: 'ws://127.0.0.1:1235', proofServer: 'http://127.0.0.1:1236' };
  profile.wallet = { seedFile: seedPath, passwordFile: passwordPath,
    genesisState: { path: join(dir, 'genesis.bin'), sha256: 'a'.repeat(64), genesisHash: 'b'.repeat(64) } };
  const profilePath = join(dir, 'profile.json');
  await writeFile(profilePath, JSON.stringify(profile), { mode: 0o600 });
  return { dir, privateDir, profilePath, profile, seedPath, passwordPath };
}

function validConfig() {
  return { validateProfile: ({ profile, network, requireWallet }) => validateProfile({ profile, network, requireWallet }),
    sdkNetworkId: ({ profile }) => profile.networkId === 'devnet' ? 'undeployed' : 'preprod',
    readSecret: async () => 'ab'.repeat(32) };
}

test('genesis refusal happens before reading wallet seed or opening wallet modules', async (t) => {
  const f = await privateFixture(t); let reads = 0, moduleImports = 0;
  const config = validConfig();
  await assert.rejects(main(['/runtime', f.privateDir, f.profilePath, TX, '5'], {
    config, runtimeConfig: config, loader: { installRuntimeResolver() {} },
    loadGenesis: async () => { throw new Error('bad genesis'); },
    importModule: async () => { moduleImports++; return {}; },
    readSeed: async () => { reads++; return 'ab'.repeat(32); },
  }));
  assert.equal(reads, 0);
  assert.equal(moduleImports, 0);
});

test('missing private password file is a sanitized environment refusal', async (t) => {
  const f = await privateFixture(t); await rm(f.passwordPath);
  let secretReads = 0;
  const config = validConfig();
  await assert.rejects(main(['/runtime', f.privateDir, f.profilePath, TX, '5'], {
    config, runtimeConfig: config, loader: { installRuntimeResolver() {} },
    readSeed: async () => { secretReads++; return 'ab'.repeat(32); },
  }), (error) => error?.safeKind === 'environment');
  assert.equal(secretReads, 0);
});

function keyModules({ init = () => { throw Error('unexpected-init'); }, nightAddress = 'wrong-night' } = {}) {
  const secret = () => new Uint8Array(32);
  const ledger = { DustSecretKey: { fromSeed: secret }, ZswapSecretKeys: { fromSeed: secret }, nativeToken: () => ({ raw: TOKEN }) };
  const hd = { Roles: { Zswap: 0, NightExternal: 1, Dust: 2 }, HDWallet: { fromSeed: () => ({ type: 'seedOk', hdWallet: {
    selectAccount: () => ({ selectRole: () => ({ deriveKeyAt: () => ({ type: 'keyDerived', key: secret() }) }) }), clear() {},
  } }) } };
  const key = { getBech32Address: () => ({ asString: () => nightAddress }), getAddress: () => OWNER,
    getPublicKey: () => ({}), signData: () => ({}), clear() {} };
  const unshielded = { createKeystore: () => key,
    PublicKey: { fromKeyStore: () => ({ address: nightAddress, addressHex: OWNER }) },
    InMemoryTransactionHistoryStorage: class {} };
  const facade = { WalletFacade: { init: init } };
  return [ledger, facade, {}, unshielded, {}, hd, { DustAddress: { encodePublicKey: () => 'dust-fresh' },
    MidnightBech32m: { parse: () => ({ decode: () => ({}) }) } }, {}];
}

test('a private seed deriving the wrong public receiver refuses before wallet initialization', async (t) => {
  const f = await privateFixture(t); let secretReads = 0, walletInit = 0;
  const config = validConfig();
  await assert.rejects(main(['/runtime', f.privateDir, f.profilePath, TX, '5'], {
    config, runtimeConfig: config, loader: { installRuntimeResolver() {} },
    loadGenesis: async () => ({ ledgerParameters: {}, dustParameters: {} }),
    importModule: async () => ({}), modules: keyModules({ init: async () => { walletInit++; } }),
    readSeed: async () => { secretReads++; return 'ab'.repeat(32); },
  }));
  assert.equal(secretReads, 1);
  assert.equal(walletInit, 0);
});

test('wallet deadline aborts a stuck startup, stops the facade and clears imported runtime hook', async (t) => {
  const f = await privateFixture(t); let stopped = 0, closed = 0;
  const config = validConfig();
  let initialized = 0;
  const modules = keyModules({ nightAddress: 'night-fresh', init: async () => { initialized++; return ({
    start: async () => new Promise(() => {}),
    stop: async () => { stopped++; },
  }); } });
  await assert.rejects(main(['/runtime', f.privateDir, f.profilePath, TX, '1'], {
    config, runtimeConfig: config, loader: { installRuntimeResolver() {} },
    loadGenesis: async () => ({ ledgerParameters: {}, dustParameters: {} }),
    importModule: Object.assign(async () => ({}), { close: () => { closed++; } }), modules,
    readSeed: async () => 'ab'.repeat(32),
  }));
  assert.equal(stopped, 1);
  assert.equal(initialized, 1);
  assert.equal(closed, 1);
});

test('SIGTERM cancellation unsubscribes a wallet sync observation immediately', async () => {
  const controller = new AbortController(); let unsubscribed = 0;
  const never = { subscribe() { return { unsubscribe() { unsubscribed++; } }; } };
  const pending = firstEmission(never, controller.signal);
  controller.abort();
  await assert.rejects(pending, /pending/);
  assert.equal(unsubscribed, 1);
});

test('late facade initialization after cancellation is stopped instead of leaked', async () => {
  const controller = new AbortController(); let stopCalls = 0, resolveInit;
  const pendingInit = new Promise((resolvePromise) => { resolveInit = resolvePromise; });
  const waiting = abortable(pendingInit, controller.signal, (wallet) => { void wallet.stop(); });
  controller.abort();
  await assert.rejects(waiting, /pending/);
  resolveInit({ stop: async () => { stopCalls++; } });
  await new Promise((resolvePromise) => setImmediate(resolvePromise));
  assert.equal(stopCalls, 1);
  controller.abort();
  await assert.rejects(abortable(Promise.resolve({ stop: async () => { stopCalls++; } }), controller.signal,
    (wallet) => { void wallet.stop(); }), /pending/);
  await new Promise((resolvePromise) => setImmediate(resolvePromise));
  assert.equal(stopCalls, 2);
});

test('pre-aborted initialization rejects immediately even if its promise never settles', async () => {
  const controller = new AbortController(); controller.abort();
  const never = new Promise(() => {});
  const outcome = await Promise.race([
    abortable(never, controller.signal).then(() => 'resolved', (error) => error?.safeKind),
    new Promise((resolvePromise) => setTimeout(() => resolvePromise('still-pending'), 50)),
  ]);
  assert.equal(outcome, 'pending');
});

test('interrupted registration resumes its durable SDK identifier without submitting again', async (t) => {
  const f = await privateFixture(t);
  const registrationIdentifier = '4'.repeat(64), registrationHash = '2'.repeat(64);
  const original = { intentHash: 'b'.repeat(64), outputIndex: 2, value: '41' };
  const replacement = { owner: 'night-fresh', tokenType: TOKEN, value: '41', outputIndex: 0,
    intentHash: 'c'.repeat(64), registeredForDustGeneration: true };
  const attempt = { format: 'cabol-kalxas-dust-registration-attempt', version: 1,
    fundingTxHash: TX, unshieldedAddress: 'night-fresh', dustReceiverAddress: 'dust-fresh',
    nativeNightTokenType: TOKEN, registrationIdentifier, fundingOutpoints: [original] };
  await writeFile(join(f.privateDir, '.dust-registration-attempt.json'), JSON.stringify(attempt), { mode: 0o600 });
  const progress = { isStrictlyComplete: () => true };
  const state = { unshielded: { progress, availableCoins: [{ utxo: { intentHash: replacement.intentHash,
    outputNo: replacement.outputIndex, owner: OWNER, type: TOKEN, value: 41n },
  meta: { registeredForDustGeneration: true } }], balances: { [TOKEN]: 90n } },
  dust: { state: { progress }, availableCoins: [{}], balance: () => 11n } };
  const observable = { subscribe(observer) { observer.next(state); return { unsubscribe() {} }; },
    pipe(...operators) { return operators.reduce((source, operator) => operator(source), this); } };
  const wallet = { start: async () => {}, stop: async () => {}, state: () => observable,
    registerNightUtxosForDustGeneration: async () => { throw Error('must resume, not sign again'); },
    submitTransaction: async () => { throw Error('must resume, not submit again'); } };
  const modules = keyModules({ nightAddress: 'night-fresh' });
  modules[1].WalletFacade.init = async () => wallet;
  let submitCalls = 0;
  wallet.submitTransaction = async () => { submitCalls++; throw Error('must not submit'); };
  const rx = { filter: (predicate) => (source) => ({
    subscribe(observer) { return source.subscribe({ next(value) { if (predicate(value)) observer.next(value); } }); },
  }), timeout: () => (source) => source };
  const config = validConfig();
  const result = await main(['/runtime', f.privateDir, f.profilePath, TX, '5'], {
    config, runtimeConfig: config, loader: { installRuntimeResolver() {} },
    loadGenesis: async () => ({ ledgerParameters: {}, dustParameters: {} }),
    importModule: async () => ({}), modules, rx,
    indexerQuery: async ({ variables, query }) => {
      if (variables.hash === TX) return { transactions: [{ hash: TX, unshieldedCreatedOutputs: [{
        owner: 'night-fresh', tokenType: TOKEN, value: '41', outputIndex: 2, intentHash: original.intentHash,
        registeredForDustGeneration: false, spentAtTransaction: { hash: registrationHash },
      }] }] };
      assert.equal(variables.identifier, registrationIdentifier);
      assert.match(query, /offset: \{identifier: \$identifier\}/);
      return { transactions: [{ hash: registrationHash, identifiers: [registrationIdentifier],
        transactionResult: { status: 'SUCCESS' }, block: { hash: '3'.repeat(64), height: 8 },
        unshieldedSpentOutputs: [{ ...original, owner: 'night-fresh', tokenType: TOKEN }],
        unshieldedCreatedOutputs: [replacement] }] };
    },
    readSeed: async () => 'ab'.repeat(32),
  });
  assert.equal(submitCalls, 0);
  assert.equal(result.registrationTxHash, registrationHash);
  assert.equal(result.readiness.fundingOutputIndexes[0], original.outputIndex);
});
