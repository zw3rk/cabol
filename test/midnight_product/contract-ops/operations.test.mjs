import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, rm, readdir } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { call, checkedCall, prepareSdkCall } from '../../../runtime/midnight/call.mjs';
import { read, verifyDeployedIdentity } from '../../../runtime/midnight/read.mjs';
import { describe } from '../../../runtime/midnight/describe.mjs';
import { prove, checkScenarios, assertProofConstructor } from '../../../runtime/midnight/prove.mjs';
import { createPrivateStore } from '../../../runtime/midnight/private-state.mjs';
import { reconcileOperation } from '../../../runtime/midnight/transactions.mjs';
import { fail } from '../../../runtime/midnight/config.mjs';

const address = 'a'.repeat(64), txId = 'b'.repeat(64), packageDigest = 'c'.repeat(64);
const u = (decimal) => ({ kind: 'uint', decimal });
const entry = { sourceName: 'SET-VALUE', compactName: 'set_value', publicArgs: [
  { sourceName: 'COUNT', compactName: 'count', compactType: 'Uint<64>' },
  { sourceName: 'BYTES', compactName: 'bytes', compactType: 'Bytes<2>' },
  { sourceName: 'FLAG', compactName: 'flag', compactType: 'Boolean' },
  { sourceName: 'FIELD', compactName: 'field', compactType: 'Field' },
], returnType: '[]' };
const args = [u('18446744073709551615'), { kind: 'bytes', hex: '00ff' }, { kind: 'boolean', value: true }, { kind: 'field', decimal: '42' }];
async function fixture(t) {
  const stateDirectory = await mkdtemp(join(tmpdir(), 'cabol-ops-'));
  t.after(() => rm(stateDirectory, { recursive: true, force: true }));
  const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url)));
  profile.wallet = { seedFile: '/unavailable/seed', passwordFile: '/unavailable/password' };
  const loaded = { root: stateDirectory, packageDigest, zkConfigProvider: { getVerifierKey: async () => new Uint8Array([1, 2]) }, circuits: [{ sourceName: entry.sourceName, compactName: entry.compactName, class: 'provable' }],
    abi: { raw: { contract: 'Scalar' }, entries: [entry], witnessCallbacks: [], storage: entry.publicArgs.map((row) => ({ ...row, storage: 'ledger' })) },
    module: { contractName: 'Scalar', Contract: class {}, ledger: () => ({ count: 18446744073709551615n,
      bytes: new Uint8Array([0, 255]), flag: true, field: 42n }) } };
  const validatedBundle = { manifest: { profile }, packageDigest };
  const db = new Map();
  const store = await createPrivateStore({ stateDirectory, networkId: profile.networkId, accountId: 'account',
    passwordProvider: () => 'test-only', providerFactory: () => {
      let scope;
      return { setContractAddress: (a) => { scope = a; }, get: async (k) => structuredClone(db.get(`${scope}/${k}`) ?? null),
        set: async (k, v) => db.set(`${scope}/${k}`, structuredClone(v)) };
    } });
  const scope = { contractAddress: address, privateStateId: 'saved', operationId: 'initial' };
  await store.stageRecovery({ ...scope, recovery: { nextPrivateState: { secret: new Uint8Array([9]), counter: 0n } } });
  await store.commitOperation({ ...scope, expectedStateRevision: 0 });
  const counts = { wallet: 0, prove: 0, send: 0, witnesses: 0 };
  let outcome = 'success';
  const publicProvider = { queryContractState: async () => ({ data: {} }), queryZSwapAndContractState: async () => [null, {}] };
  const dependencies = {
    loadCheckedContract: async () => loaded,
    resolveDeployment: async () => ({ networkId: profile.networkId, contractAddress: address, packageDigest, privateStateId: 'saved', accountId: 'account' }),
    createPublicDataProvider: async () => publicProvider,
    verifyDeployedIdentity: async () => {},
    createWalletContext: async () => { counts.wallet++; return { accountId: 'account', close: async () => {} }; },
    createPrivateStore: async () => store,
    prepareWitnesses: async ({ initialPrivateState }) => { counts.witnesses++; return { witnesses: {}, initialPrivateState: structuredClone(initialPrivateState) }; },
    createSdkProviders: async ({ zkConfigProvider }) => { assert.equal(zkConfigProvider, loaded.zkConfigProvider); return { publicDataProvider: { ...publicProvider } }; },
    prepareSdkCall: async ({ args }) => { assert.deepEqual(args, [18446744073709551615n, new Uint8Array([0, 255]), true, 42n]);
      return { transaction: {}, recovery: { nextPrivateState: { secret: new Uint8Array([9]), counter: 1n } } }; },
    sdkTransactionSteps: () => ({ prove: async (tx) => { counts.prove++; return tx; }, balance: async (tx) => tx,
      sign: async (transaction) => ({ transaction, txId, serializedTransaction: new Uint8Array([1]) }),
      submit: async () => { counts.send++; assert.equal((await store.read(scope)).state.counter, 0n); return txId; },
      watch: async () => ({ status: outcome, txId }) }),
  };
  const options = { validatedBundle, profile, stateDirectory, contractAddress: address, entrypoint: 'set-VALUE', arguments: args,
    deadlineEpochMs: Date.now() + 10000, operationId: 'call-1', dependencies };
  return { options, dependencies, loaded, profile, store, scope, counts, stateDirectory, setOutcome: (v) => { outcome = v; } };
}

test('scalar call preserves all scalar types, commits only after success, and reuses saved identity', async (t) => {
  const f = await fixture(t);
  assert.equal((await call(f.options)).exitCode, 0);
  assert.equal((await f.store.read(f.scope)).state.counter, 1n);
  assert.equal((await f.store.read(f.scope)).revision, 2);
  assert.equal(f.counts.send, 1);
});

for (const status of ['failure', 'pending', 'partial']) test(`call ${status} does not commit private state`, async (t) => {
  const f = await fixture(t); f.setOutcome(status);
  assert.equal((await call(f.options)).exitCode, status === 'failure' ? 6 : 7);
  assert.equal((await f.store.read(f.scope)).state.counter, 0n);
  if (status !== 'failure') {
    await assert.rejects(call({ ...f.options, operationId: 'call-2' }), { code: 'MIDNIGHT-PRODUCT-RESERVED' });
    await reconcileOperation({ stateDirectory: f.stateDirectory, operationId: 'call-1', privateStore: f.store,
      deadlineEpochMs: Date.now() + 1000, watch: async () => ({ status: 'success', txId }) });
    await reconcileOperation({ stateDirectory: f.stateDirectory, operationId: 'call-1', privateStore: f.store,
      deadlineEpochMs: Date.now() + 1000, watch: async () => assert.fail('must not observe twice') });
    assert.equal((await f.store.read(f.scope)).revision, 2);
    assert.equal(f.counts.send, 1);
  }
});

for (const bad of ['unknown', 'pure', 'witness-runtime', 'unsupported', 'count', 'type', 'raw-string', 'network', 'digest', 'keys', 'missing-package']) test(`reject ${bad} before private providers`, async (t) => {
  const f = await fixture(t);
  if (bad === 'unknown') f.options.entrypoint = 'setvalue';
  if (['pure', 'witness-runtime', 'unsupported'].includes(bad)) f.loaded.circuits[0].class = bad;
  if (bad === 'count') f.options.arguments = [];
  if (bad === 'type') f.options.arguments = [u('18446744073709551616'), ...args.slice(1)];
  if (bad === 'raw-string') f.options.arguments = ['1', ...args.slice(1)];
  if (bad === 'network') f.options.network = 'devnet';
  if (bad === 'digest') f.dependencies.resolveDeployment = async () => ({ packageDigest: 'x' });
  if (bad === 'keys') f.dependencies.verifyDeployedIdentity = async () => fail('PACKAGE');
  if (bad === 'missing-package') f.dependencies.loadCheckedContract = async () => fail('PACKAGE');
  await assert.rejects(call(f.options));
  assert.deepEqual(f.counts, { wallet: 0, prove: 0, send: 0, witnesses: 0 });
});

test('read returns complete typed public ledger and describe is offline without profile', async (t) => {
  const f = await fixture(t);
  for (const name of ['createPrivateStore', 'createWalletContext', 'prepareWitnesses', 'createSdkProviders'])
    f.dependencies[name] = async () => assert.fail(`private provider ${name}`);
  const result = await read(f.options);
  assert.deepEqual(result.ledger.map((r) => r.value), args);
  f.dependencies.createPublicDataProvider = async () => assert.fail('network in describe');
  const metadata = await describe({ ...f.options, profile: undefined });
  assert.equal(metadata.entries[0].compactName, 'set_value');
  assert(!JSON.stringify(result).includes('secret'));
});

test('deployed verifier check uses exact emitted names and public SDK check', async (t) => {
  const f = await fixture(t);
  await mkdir(join(f.loaded.root, 'keys'));
  await writeFile(join(f.loaded.root, 'keys/set_value.verifier'), new Uint8Array([1, 2]));
  let called = false;
  await verifyDeployedIdentity({ loaded: f.loaded, contractState: 'state', importModule: async () => ({
    verifyContractState: (keys, state) => { called = true; assert.equal(state, 'state');
      assert.deepEqual(keys, [['set_value', new Uint8Array([1, 2])]]); },
  }) });
  assert(called);
  await assert.rejects(verifyDeployedIdentity({ loaded: f.loaded, contractState: 'wrong',
    importModule: async () => ({ verifyContractState: () => { throw new Error('bad key'); } }) }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});

async function proofFixture(t) {
  const f = await fixture(t), scenariosFile = join(f.stateDirectory, 'scenarios.json');
  const raw = { format: 'cabol-midnight-proof-scenarios', version: 1,
    scenarios: [{ privateState: { secret: { kind: 'bytes', hex: '09' }, counter: u('0') },
      calls: [{ entrypoint: 'SET-VALUE', arguments: args }, { entrypoint: 'set_value', arguments: args }] }] };
  await writeFile(scenariosFile, JSON.stringify(raw));
  const encrypted = [];
  f.dependencies.createPrivateStore = async ({ stateDirectory, accountId }) => {
    assert.equal(stateDirectory, join(f.stateDirectory, 'proof-evidence')); assert.equal(accountId, 'proof-check');
    return { read: async () => ({ state: null }), stageRecovery: async (r) => encrypted.push(r) };
  };
  f.dependencies.createSdkProviders = async ({ zkConfigProvider }) => { assert.equal(zkConfigProvider, f.loaded.zkConfigProvider); return { proofProvider: { proveTx: async () => ({ serialize: () => new Uint8Array([6]) }) } }; };
  f.dependencies.createProofSession = async ({ initialPrivateState }) => {
    let count = initialPrivateState.counter;
    return { prepare: async () => ({ private: { unprovenTx: {}, nextPrivateState: { counter: ++count } } }), accept: async () => {} };
  };
  return { ...f, raw, encrypted, scenariosFile, options: { ...f.options, scenariosFile } };
}

test('dry proof records opaque public evidence and encrypted input/proofs; application state is untouched', async (t) => {
  const f = await proofFixture(t), before = await f.store.read(f.scope);
  const result = await prove(f.options);
  assert.equal(result.proofVerified, true); assert.equal(result.proofCount, 2);
  assert.deepEqual(await f.store.read(f.scope), before);
  assert.deepEqual(f.encrypted[0].recovery.scenarios, f.raw);
  assert.equal(f.encrypted[0].recovery.proofs.length, 2);
  const text = await readFile(join(f.stateDirectory, 'evidence', `${result.evidenceRef}.json`), 'utf8');
  for (const secret of ['secret', 'counter', 'arguments', '18446744073709551615', 'digest']) assert(!text.includes(secret));
});

for (const bad of ['empty', 'no-calls', 'replay', 'proof', 'verification']) test(`dry ${bad} cannot attest success`, async (t) => {
  const f = await proofFixture(t);
  if (bad === 'empty') f.raw.scenarios = [];
  if (bad === 'no-calls') f.raw.scenarios[0].calls = [];
  await writeFile(f.scenariosFile, JSON.stringify(f.raw));
  if (bad === 'replay') f.dependencies.createProofSession = async () => ({ prepare: async () => { throw new Error('private'); } });
  if (bad === 'proof') f.dependencies.createSdkProviders = async () => ({ proofProvider: { proveTx: async () => { throw new Error('private'); } } });
  if (bad === 'verification') f.dependencies.createProofSession = async () => ({ prepare: async () => ({ private: { unprovenTx: {} } }), accept: async () => { throw new Error('invalid proof'); } });
  await assert.rejects(prove(f.options));
  assert.equal(f.encrypted.length, 0);
  await assert.rejects(readdir(join(f.stateDirectory, 'evidence')), { code: 'ENOENT' });
});

test('state-changing real witness is isolated and its actual replay state remains encrypted', async (t) => {
  const f = await proofFixture(t);
  const modulePath = join(f.stateDirectory, 'witness.mjs');
  await writeFile(modulePath, 'export const version=1; export function counter(ctx) { ctx.privateState.counter++; return [ctx.privateState,ctx.privateState.counter]; }');
  f.loaded.abi.witnessCallbacks = [{ sourceName: 'COUNTER', compactName: 'counter', arguments: [], returnType: 'Uint<64>' }];
  const witnessConfigPath = join(f.stateDirectory, 'witness.json');
  await writeFile(witnessConfigPath, JSON.stringify({ format: 'cabol-midnight-witness-config', version: 1,
    callbacks: { counter: { kind: 'module', version: 1, modulePath, exportName: 'counter' } } }));
  delete f.dependencies.prepareWitnesses;
  f.dependencies.createProofSession = async ({ witnesses, initialPrivateState }) => {
    let state = initialPrivateState;
    return { prepare: async () => {
      const [next, value] = witnesses.counter({ privateState: state });
      assert.equal(value, state.counter + 1n);
      return { private: { nextPrivateState: next, unprovenTx: {} } };
    }, accept: async ({ prepared }) => { state = prepared.private.nextPrivateState; } };
  };
  const before = await f.store.read(f.scope);
  await prove({ ...f.options, witnessConfigPath });
  assert.deepEqual(await f.store.read(f.scope), before);
  const replay = f.encrypted[0].recovery.executions[0];
  assert.equal(replay.initialPrivateState.counter, 0n);
  assert.equal(replay.calls[0].nextPrivateState.counter, 1n);
  assert.equal(replay.calls[1].nextPrivateState.counter, 2n);
});


test('only an isolated constructor with one deploy and zero proof-bearing actions may erase proofs', () => {
  class ContractDeploy {}
  const valid = () => ({ intents: new Map([[1, { actions: [new ContractDeploy()] }]]) });
  assert.doesNotThrow(() => assertProofConstructor({ transaction: valid(), ContractDeploy }));
  for (const change of [
    (tx) => tx.intents.get(1).actions.push({ proof: 'call' }),
    (tx) => { tx.intents.get(1).actions = [{ proof: 'call' }]; },
    (tx) => tx.intents.set(2, { actions: [new ContractDeploy()] }),
    (tx) => { tx.guaranteedOffer = {}; },
    (tx) => { tx.fallibleOffer = new Map([[1, {}]]); },
    (tx) => { tx.rewards = {}; },
    (tx) => { tx.intents.get(1).guaranteedUnshieldedOffer = {}; },
    (tx) => { tx.intents.get(1).fallibleUnshieldedOffer = {}; },
    (tx) => { tx.intents.get(1).dustActions = {}; },
  ]) {
    const transaction = valid(); change(transaction);
    assert.throws(() => assertProofConstructor({ transaction, ContractDeploy }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  }
});


test('ambiguous emitted aliases are refused before wallet even with an injected loader', async (t) => {
  const f = await fixture(t);
  f.loaded.abi.entries = [entry, { ...entry, compactName: 'other' }];
  await assert.rejects(call(f.options), { code: 'MIDNIGHT-PRODUCT-INPUT' });
  assert.equal(f.counts.wallet, 0);
});

test('a different wallet account cannot open the saved contract private store', async (t) => {
  const f = await fixture(t);
  let closed = false;
  f.dependencies.createWalletContext = async () => ({ accountId: 'different', close: async () => { closed = true; } });
  f.dependencies.createPrivateStore = async () => assert.fail('must not open another account state');
  await assert.rejects(call(f.options), { code: 'MIDNIGHT-PRODUCT-INPUT' });
  assert(closed);
});


test('public read excludes working, linkage and witness declarations even if a decoder exposes them', async (t) => {
  const f = await fixture(t);
  f.loaded.abi.storage.push(...['working', 'linkage', 'witness'].map((storage) => ({
    sourceName: `PRIVATE-${storage}`, compactName: `private_${storage}`, compactType: 'Uint<64>', storage,
  })));
  const ledger = f.loaded.module.ledger();
  f.loaded.module.ledger = () => ({ ...ledger, private_working: 101n, private_linkage: 102n, private_witness: 103n });
  const result = await read(f.options);
  assert.deepEqual(result.ledger.map((row) => row.value), args);
  assert(!JSON.stringify(result).includes('private_'));
});

async function attachedFixture(t, witness = false) {
  const f = await fixture(t);
  delete f.dependencies.resolveDeployment;
  f.dependencies.cacheBundle = async () => f.stateDirectory;
  const { resolveDeployment } = await import('../../../runtime/midnight/registry.mjs');
  const binding = () => resolveDeployment({ stateDirectory: f.stateDirectory, networkId: f.profile.networkId, contractAddress: address });
  delete f.dependencies.prepareWitnesses;
  if (witness) {
    f.loaded.abi.witnessCallbacks = [{ sourceName: 'SECRET', compactName: 'secret', arguments: [], returnType: 'Bytes<32>' }];
    const witnessConfigPath = join(f.stateDirectory, 'bootstrap-witness.json');
    await writeFile(witnessConfigPath, JSON.stringify({ format: 'cabol-midnight-witness-config', version: 1,
      callbacks: { secret: { kind: 'state-field', path: ['secret'], type: { kind: 'bytes', length: 32 },
        initialize: { kind: 'random-bytes', length: 32 } } } }));
    f.options.witnessConfigPath = witnessConfigPath;
  }
  const preparedStates = [];
  let stateAtSubmit;
  f.dependencies.createSdkProviders = async ({ privateStateProvider }) => ({ privateStateProvider,
    publicDataProvider: { queryZSwapAndContractState: async () => [null, {}] } });
  f.dependencies.prepareSdkCall = async ({ providers, privateStateId, witnesses }) => {
    const state = await providers.privateStateProvider.get(privateStateId);
    preparedStates.push(structuredClone(state));
    if (witness) assert.deepEqual(witnesses.secret({ privateState: state })[1], state.secret);
    return { transaction: {}, recovery: { nextPrivateState: { ...state, counter: (state.counter ?? 0n) + 1n } } };
  };
  const steps = f.dependencies.sdkTransactionSteps();
  f.dependencies.sdkTransactionSteps = () => ({ ...steps, submit: async () => {
    f.counts.send++;
    const dep = await binding();
    stateAtSubmit = await f.store.read({ contractAddress: address, privateStateId: dep.privateStateId });
    return txId;
  } });
  return { ...f, binding, preparedStates, stateAtSubmit: () => stateAtSubmit };
}

test('external scalar attaches after identity check, commits only on chain success and reconnects later', async (t) => {
  const f = await attachedFixture(t);
  assert.equal((await call(f.options)).exitCode, 0);
  const binding = await f.binding();
  assert.equal(binding.bindingKind, 'attached'); assert.equal(binding.receipt.status, 'unknown');
  assert.deepEqual(f.preparedStates[0], {});
  assert.deepEqual(f.stateAtSubmit(), { revision: 0, state: null });
  const scope = { contractAddress: address, privateStateId: binding.privateStateId };
  assert.equal((await f.store.read(scope)).revision, 1);
  assert.equal((await call({ ...f.options, operationId: 'later-call' })).exitCode, 0);
  assert.equal((await f.binding()).privateStateId, binding.privateStateId);
  assert.equal((await f.store.read(scope)).state.counter, 2n);
});

for (const bad of ['mismatched-key', 'missing-witness-config']) test(`external ${bad} rejects before wallet and attachment`, async (t) => {
  const f = await attachedFixture(t, bad === 'missing-witness-config');
  if (bad === 'mismatched-key') f.dependencies.verifyDeployedIdentity = async () => fail('PACKAGE');
  if (bad === 'missing-witness-config') delete f.options.witnessConfigPath;
  await assert.rejects(call(f.options));
  assert.equal(f.counts.wallet, 0); assert.equal(f.counts.prove, 0);
  await assert.rejects(f.binding(), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});

test('explicit witness bootstrap survives local rejection without changing application state', async (t) => {
  const f = await attachedFixture(t, true), prepare = f.dependencies.prepareSdkCall;
  f.dependencies.prepareSdkCall = async (o) => { await prepare(o); throw new Error('local rejection'); };
  await assert.rejects(call(f.options), { code: 'MIDNIGHT-PRODUCT-REJECT' });
  const binding = await f.binding(), scope = { contractAddress: address, privateStateId: binding.privateStateId };
  assert.deepEqual(await f.store.read(scope), { revision: 0, state: null });
  assert.equal(f.preparedStates[0].secret.length, 32);
  f.dependencies.prepareSdkCall = prepare;
  assert.equal((await call({ ...f.options, operationId: 'retry-after-rejection' })).exitCode, 0);
  assert.deepEqual(f.preparedStates[1].secret, f.preparedStates[0].secret);
  assert.equal((await f.store.read(scope)).revision, 1);
});

for (const outcome of ['pending', 'lost-ack']) test(`attached ${outcome} preserves bootstrap, blocks writes and reconciles exactly once`, async (t) => {
  const f = await attachedFixture(t, true); f.setOutcome('pending');
  if (outcome === 'lost-ack') {
    const steps = f.dependencies.sdkTransactionSteps();
    f.dependencies.sdkTransactionSteps = () => ({ ...steps, submit: async () => { await steps.submit(); throw new Error('acknowledgement lost'); } });
  }
  assert.equal((await call(f.options)).exitCode, 7);
  const binding = await f.binding(), scope = { contractAddress: address, privateStateId: binding.privateStateId };
  assert.deepEqual(await f.store.read(scope), { revision: 0, state: null });
  await assert.rejects(call({ ...f.options, operationId: 'blocked-call' }), { code: 'MIDNIGHT-PRODUCT-RESERVED' });
  for (let i = 0; i < 2; i++) await reconcileOperation({ stateDirectory: f.stateDirectory, privateStore: f.store,
    operationId: 'call-1', deadlineEpochMs: Date.now() + 10000, watch: async () => ({ status: 'success', txId }) });
  assert.equal((await f.store.read(scope)).revision, 1);
  assert.deepEqual((await f.store.read(scope)).state.secret, f.preparedStates[0].secret);
  assert.equal((await f.binding()).privateStateId, binding.privateStateId);
  assert.equal(f.counts.send, 1);
});

test('attachment survives interruption before bootstrap and does not overwrite a different account', async (t) => {
  const f = await attachedFixture(t, true), makeStore = f.dependencies.createPrivateStore;
  f.dependencies.createPrivateStore = async () => { throw new Error('crash after binding'); };
  await assert.rejects(call(f.options));
  const binding = await f.binding();
  f.dependencies.createPrivateStore = makeStore;
  assert.equal((await call({ ...f.options, operationId: 'restart' })).exitCode, 0);
  assert.equal((await f.binding()).privateStateId, binding.privateStateId);
  f.dependencies.createWalletContext = async () => ({ accountId: 'different', close: async () => {} });
  await assert.rejects(call({ ...f.options, operationId: 'other-account' }), { code: 'MIDNIGHT-PRODUCT-INPUT' });
  assert.deepEqual(await f.binding(), binding);
});

test('interruption after encrypted bootstrap reuses the configured secret without advancing application revision', async (t) => {
  const f = await attachedFixture(t, true), providers = f.dependencies.createSdkProviders;
  f.dependencies.createSdkProviders = async () => { throw new Error('crash after bootstrap'); };
  await assert.rejects(call(f.options));
  const binding = await f.binding(), scope = { contractAddress: address, privateStateId: binding.privateStateId };
  const saved = await f.store.getRecovery({ ...scope, operationId: binding.operationId });
  assert.equal(saved.nextPrivateState.secret.length, 32);
  assert.deepEqual(await f.store.read(scope), { revision: 0, state: null });
  f.dependencies.createSdkProviders = providers;
  assert.equal((await call({ ...f.options, operationId: 'restart-after-bootstrap' })).exitCode, 0);
  assert.deepEqual(f.preparedStates[0].secret, saved.nextPrivateState.secret);
  assert.equal((await f.store.read(scope)).revision, 1);
});

test('concurrent external first use selects one durable account binding and one bootstrap', async (t) => {
  const f = await attachedFixture(t, true), prepare = f.dependencies.prepareSdkCall;
  f.dependencies.prepareSdkCall = async (o) => { await prepare(o); throw new Error('local rejection'); };
  const outcomes = await Promise.allSettled([call(f.options), call({ ...f.options, operationId: 'concurrent' })]);
  assert(outcomes.every((o) => o.status === 'rejected'));
  assert(outcomes.every((o) => ['MIDNIGHT-PRODUCT-REJECT', 'MIDNIGHT-PRODUCT-RESERVED'].includes(o.reason.code)));
  const binding = await f.binding(), scope = { contractAddress: address, privateStateId: binding.privateStateId };
  const bootstrap = await f.store.getRecovery({ ...scope, operationId: binding.operationId });
  assert(f.preparedStates.length > 0);
  for (const state of f.preparedStates) assert.deepEqual(state.secret, bootstrap.nextPrivateState.secret);
  assert.deepEqual(await f.store.read(scope), { revision: 0, state: null });
  assert.equal(f.counts.send, 0);
});

test('a corrupt registry record is not mistaken for an absent external binding', async (t) => {
  const f = await attachedFixture(t);
  const { keyOf } = await import('../../../runtime/midnight/journal.mjs');
  await mkdir(join(f.stateDirectory, 'deployments'));
  const path = join(f.stateDirectory, 'deployments', `${keyOf(f.profile.networkId, address)}.json`);
  await writeFile(path, '{invalid');
  await assert.rejects(call(f.options), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
  assert.equal(f.counts.wallet, 0);
  assert.equal(await readFile(path, 'utf8'), '{invalid');
});


test('dry proof attestation retains the public devnet profile label', async (t) => {
  const f = await proofFixture(t);
  f.profile.networkId = 'devnet';
  const result = await prove(f.options);
  assert.equal(result.networkId, 'devnet');
  assert.equal(f.profile.networkId, 'devnet');
  const stored = JSON.parse(await readFile(join(f.stateDirectory, 'evidence', `${result.evidenceRef}.json`)));
  assert.equal(stored.networkId, 'devnet');
});
