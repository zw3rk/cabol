import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createHash } from 'node:crypto';
import { deploy, prepareSdkDeployment } from '../../../runtime/midnight/deploy.mjs';
import { transactionStatus, transactionResume } from '../../../runtime/midnight/reconcile.mjs';
import { createPrivateStore } from '../../../runtime/midnight/private-state.mjs';
import { createOperation, loadOperation, updateOperation } from '../../../runtime/midnight/journal.mjs';
import { registerDeployment, resolveDeployment } from '../../../runtime/midnight/registry.mjs';
import { createSdkProviders } from '../../../runtime/midnight/wallet.mjs';

const address = 'a'.repeat(64), txId = 'b'.repeat(64), txHash = 'c'.repeat(64);
const sha = (bytes) => createHash('sha256').update(bytes).digest('hex');
async function fixture(t) {
  const dir = await mkdtemp(join(tmpdir(), 'cabol-deploy-'));
  t.after(() => rm(dir, { recursive: true, force: true }));
  const root = join(dir, 'source'), stateDirectory = join(dir, 'state');
  await mkdir(root);
  const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url)));
  profile.wallet = { seedFile: '/unused/seed', passwordFile: '/unused/password' };
  const circuits = [{ sourceName: 'INCREMENT', compactName: 'increment', class: 'provable', requiredAssets: ['keys/increment.verifier'] }];
  const files = [];
  for (const [path, data] of [['contract/index.js', 'fixture executor'], ['keys/increment.verifier', 'fixture verifier']]) {
    await mkdir(join(root, path, '..'), { recursive: true });
    await writeFile(join(root, path), data);
    files.push({ path, sha256: sha(data), size: Buffer.byteLength(data) });
  }
  const manifest = { profile, circuits, contract: 'Scalar', files };
  const manifestBytes = JSON.stringify(manifest);
  await writeFile(join(root, 'manifest.json'), manifestBytes);
  const validatedBundle = { format: 'cabol-midnight-validated-bundle', version: 1, root, packageDigest: sha(manifestBytes), manifest, files, circuits };
  const db = new Map(), signingKeys = new Map();
  const counts = { wallet: 0, witnesses: 0, prove: 0, submit: 0, close: 0, signingSave: 0, watch: 0 };
  const privateStore = await createPrivateStore({
    stateDirectory, networkId: profile.networkId, accountId: 'account', passwordProvider: () => 'test-password-only',
    providerFactory: () => {
      let address;
      return {
        setContractAddress(a) { address = a; },
        async get(k) { return structuredClone(db.get(`${address}:${k}`) ?? null); },
        async set(k, v) { db.set(`${address}:${k}`, structuredClone(v)); },
        async getSigningKey(a) { return signingKeys.get(a) ?? null; },
        async setSigningKey(a, k) { counts.signingSave++; signingKeys.set(a, k); },
      };
    },
  });
  let outcome = { status: 'success', txId, txHash };
  const dependencies = {
    loadCheckedContract: async ({ validatedBundle: b }) => ({ module: { Contract: class {}, contractName: 'Scalar' }, abi: { witnessCallbacks: [] }, root: b.root, packageDigest: b.packageDigest, circuits: b.circuits }),
    prepareWitnesses: async () => { counts.witnesses++; return { witnesses: {}, initialPrivateState: { secret: 'PRIVATE_SENTINEL' } }; },
    createWalletContext: async () => {
      counts.wallet++;
      return { accountId: 'account', close: async () => { counts.close++; } };
    },
    createPrivateStore: async () => privateStore,
    createSdkProviders: async () => ({}),
    prepareSdkDeployment: async () => ({ transaction: {}, contractAddress: address, recovery: { nextPrivateState: { secret: 'PRIVATE_SENTINEL' }, maintenanceKey: 'MAINTENANCE_SENTINEL' } }),
    sdkTransactionSteps: () => ({
      prove: async (tx) => { counts.prove++; return tx; },
      balance: async (tx) => tx,
      sign: async (transaction) => ({ transaction, txId, serializedTransaction: new Uint8Array([1, 2, 3]) }),
      submit: async () => {
        counts.submit++;
        const op = await loadOperation({ stateDirectory, operationId: 'operation-1' });
        assert.equal(op.phase, 'submitting'); assert.equal(op.contractAddress, address); assert.equal(op.txId, txId);
        const recovery = await privateStore.getRecovery({ contractAddress: address, privateStateId: op.privateStateId, operationId: op.operationId });
        assert.equal(recovery.maintenanceKey, 'MAINTENANCE_SENTINEL');
        assert.deepEqual(recovery.serializedTransaction, new Uint8Array([1, 2, 3]));
        return txId;
      },
      watch: async () => { counts.watch++; return outcome; },
    }),
    createPublicDataProvider: async () => ({ watchForTxData: async () => { counts.watch++; return { status: outcome.status === 'success' ? 'SucceedEntirely' : outcome.status === 'failure' ? 'FailEntirely' : outcome.status === 'partial' ? 'FailFallible' : 'Unknown', txId, txHash }; } }),
  };
  const options = { validatedBundle, profile, stateDirectory, operationId: 'operation-1', deadlineEpochMs: Date.now() + 10000, dependencies };
  return { ...options, options, counts, privateStore, signingKeys, setOutcome: (x) => { outcome = { ...outcome, ...x }; } };
}

test('deployment persists before send and registers complete success; status is public-only', async (t) => {
  const f = await fixture(t), result = await deploy(f.options);
  assert.equal(result.exitCode, 0); assert.equal(result.contractAddress, address);
  assert.equal(result.txId, txId); assert.equal(result.receipt.txHash, txHash);
  const record = await resolveDeployment({ ...f, networkId: f.profile.networkId, contractAddress: address });
  assert.notEqual(record.bundleRoot, f.validatedBundle.root);
  assert.equal(f.signingKeys.get(address), 'MAINTENANCE_SENTINEL');
  assert.equal(f.counts.submit, 1); assert.equal(f.counts.close, 1);
  const status = await transactionStatus({ ...f.options, dependencies: { createWalletContext: () => assert.fail('wallet during status') } });
  assert.deepEqual(status, result);
  const publicJournal = await readFile(join(f.stateDirectory, 'operations/journal.json'), 'utf8');
  for (const text of [JSON.stringify(result), JSON.stringify(record), publicJournal]) {
    assert(!text.includes('PRIVATE_SENTINEL')); assert(!text.includes('MAINTENANCE_SENTINEL'));
  }
});

for (const bad of ['tamper', 'missing-key', 'pure', 'network', 'profile']) test(`reject ${bad} before wallet and witnesses`, async (t) => {
  const f = await fixture(t);
  if (bad === 'tamper') await writeFile(join(f.validatedBundle.root, 'contract/index.js'), 'modified');
  if (bad === 'missing-key') await rm(join(f.validatedBundle.root, 'keys/increment.verifier'));
  if (bad === 'pure') f.validatedBundle.circuits[0].class = 'pure';
  if (bad === 'network') f.options.network = 'devnet';
  if (bad === 'profile') f.profile.runtime.midnightJs = 'unsupported';
  await assert.rejects(deploy(f.options));
  assert.equal(f.counts.wallet, 0); assert.equal(f.counts.witnesses, 0); assert.equal(f.counts.prove, 0);
});

for (const status of ['failure', 'pending', 'partial']) test(`chain ${status} retains correct result and barriers`, async (t) => {
  const f = await fixture(t); f.setOutcome({ status });
  const result = await deploy(f.options);
  assert.equal(result.exitCode, status === 'failure' ? 6 : 7);
  assert.equal(result.operationId, 'operation-1');
  assert.equal(f.signingKeys.size, 0);
  await assert.rejects(resolveDeployment({ ...f, networkId: f.profile.networkId, contractAddress: address }));
  const op = await loadOperation(f.options);
  assert.equal(op.phase, status === 'failure' ? 'reconciled' : status === 'partial' ? 'unknown' : 'pending');
});

test('insufficient DUST aborts before send and closes wallet with a redacted error', async (t) => {
  const f = await fixture(t), steps = f.dependencies.sdkTransactionSteps();
  f.dependencies.sdkTransactionSteps = () => ({ ...steps, balance: async () => { throw new Error('DUST PRIVATE_SENTINEL'); } });
  await assert.rejects(deploy(f.options), (error) => error.exitCode === 4 && !error.message.includes('PRIVATE_SENTINEL'));
  assert.equal(f.counts.submit, 0); assert.equal(f.counts.close, 1);
  assert.equal((await loadOperation(f.options)).phase, 'reconciled');
});

test('lost acknowledgement resumes from cached recovery after original deletion, never resends', async (t) => {
  const f = await fixture(t), steps = f.dependencies.sdkTransactionSteps();
  f.dependencies.sdkTransactionSteps = () => ({ ...steps, submit: async (tx) => { await steps.submit(tx); throw new Error('lost PRIVATE_SENTINEL'); } });
  assert.equal((await deploy(f.options)).exitCode, 7);
  await rm(f.validatedBundle.root, { recursive: true });
  const result = await transactionResume(f.options);
  assert.equal(result.exitCode, 0);
  assert.equal((await transactionResume(f.options)).exitCode, 0);
  assert.equal(f.counts.wallet, 1); assert.equal(f.counts.submit, 1); assert.equal(f.counts.signingSave, 1);
  assert.equal((await f.privateStore.read({ contractAddress: address, privateStateId: 'private-operation-1' })).revision, 1);
});

for (const afterSave of [false, true]) test(`interruption ${afterSave ? 'after' : 'before'} registry save resumes idempotently`, async (t) => {
  const f = await fixture(t);
  f.dependencies.registerDeployment = async (options) => { if (afterSave) await registerDeployment(options); throw new Error('interrupted'); };
  const pending = await deploy(f.options);
  assert.equal(pending.exitCode, 7); assert.equal(pending.phase, 'confirmed-success');
  delete f.dependencies.registerDeployment;
  assert.equal((await transactionResume(f.options)).exitCode, 0);
  assert.equal((await transactionResume(f.options)).exitCode, 0);
  assert.equal(f.counts.submit, 1); assert.equal(f.counts.signingSave, 1);
  assert.equal((await f.privateStore.read({ contractAddress: address, privateStateId: 'private-operation-1' })).revision, 1);
});

test('pinned SDK preparation uses initializer, verifier assets and private constructor output', async () => {
  const calls = [];
  const CompiledContract = {
    make: (name, Contract) => ({ pipe: (...stages) => { calls.push({ name, Contract, stages }); return 'compiled'; } }),
    withWitnesses: (w) => w, withCompiledFileAssets: (root) => root,
  };
  const result = await prepareSdkDeployment({
    loaded: { root: '/verified', module: { Contract: class Scalar {}, contractName: 'Scalar' } },
    witnesses: { witness: () => {} }, initialPrivateState: { x: 1 }, providers: 'providers',
    importModule: async (name) => name === '@midnight-ntwrk/compact-js' ? { CompiledContract } : {
      createUnprovenDeployTx: async (providers, options) => {
        assert.equal(providers, 'providers'); assert.equal(options.compiledContract, 'compiled');
        assert.deepEqual(options.initialPrivateState, { x: 1 });
        return { public: { contractAddress: address }, private: { unprovenTx: 'tx', signingKey: 'key', initialPrivateState: { x: 2 } } };
      },
    },
  });
  assert.equal(calls[0].name, 'Scalar'); assert.equal(calls[0].stages[1], '/verified');
  assert.equal(result.transaction, 'tx'); assert.equal(result.contractAddress, address);
  assert.deepEqual(result.recovery, { nextPrivateState: { x: 2 }, maintenanceKey: 'key' });
});

test('a missing or expired transaction stays unknown across bounded resumes', async (t) => {
  const f = await fixture(t); f.setOutcome({ status: 'pending' });
  assert.equal((await deploy(f.options)).exitCode, 7);
  f.dependencies.createPublicDataProvider = async () => ({ watchForTxData: () => new Promise(() => {}) });
  const result = await transactionResume({ ...f.options, deadlineEpochMs: Date.now() + 1000 });
  assert.equal(result.exitCode, 7); assert.equal(result.phase, 'unknown');
  assert.equal(f.counts.submit, 1); assert.equal(f.counts.wallet, 1);
  f.dependencies.createPublicDataProvider = async () => ({ watchForTxData: async () => { throw new Error('expired PRIVATE_SENTINEL'); } });
  assert.equal((await transactionResume({ ...f.options, deadlineEpochMs: Date.now() + 10000 })).exitCode, 7);
  await assert.rejects(createOperation({ stateDirectory: f.stateDirectory, operation: {
    kind: 'call', networkId: f.profile.networkId, packageDigest: f.validatedBundle.packageDigest,
    accountId: 'account', privateStateId: 'other', expectedStateRevision: 0, contractAddress: address,
  } }), /reserved/);
});

test('partial outcome cannot commit state or signing authority on repeated resume', async (t) => {
  const f = await fixture(t); f.setOutcome({ status: 'partial' });
  await deploy(f.options);
  assert.equal((await transactionResume(f.options)).status, 'partial');
  assert.equal((await transactionResume(f.options)).exitCode, 7);
  assert.equal((await f.privateStore.read({ contractAddress: address, privateStateId: 'private-operation-1' })).revision, 0);
  assert.equal(f.counts.signingSave, 0); assert.equal(f.counts.submit, 1);
});

test('resume refuses another network before public or private providers', async (t) => {
  const f = await fixture(t); f.setOutcome({ status: 'pending' }); await deploy(f.options);
  const profile = { ...f.profile, networkId: 'devnet' };
  await assert.rejects(transactionResume({ ...f.options, profile, dependencies: {
    createPrivateStore: () => assert.fail('private store opened for another network'),
    createPublicDataProvider: () => assert.fail('indexer opened for another network'),
  } }), /Invalid runtime input/);
});

test('conflicting stored signing authority is never overwritten', async (t) => {
  const f = await fixture(t); f.signingKeys.set(address, 'EXISTING_AUTHORITY');
  const result = await deploy(f.options);
  assert.equal(result.exitCode, 7); assert.equal(result.phase, 'confirmed-success');
  assert.equal((await transactionResume(f.options)).exitCode, 7);
  assert.equal(f.signingKeys.get(address), 'EXISTING_AUTHORITY');
  assert.equal(f.counts.signingSave, 0); assert.equal(f.counts.submit, 1);
});

test('interrupted unsent preparation is cancelled by resume without submit or observation', async (t) => {
  const f = await fixture(t);
  await createOperation({ stateDirectory: f.stateDirectory, operation: {
    kind: 'deploy', operationId: 'operation-1', networkId: f.profile.networkId,
    packageDigest: f.validatedBundle.packageDigest, accountId: 'account',
    privateStateId: 'private-operation-1', expectedStateRevision: 0,
  } });
  const result = await transactionResume(f.options);
  assert.equal(result.exitCode, 4); assert.equal(result.phase, 'reconciled');
  assert.equal(f.counts.wallet, 0); assert.equal(f.counts.submit, 0); assert.equal(f.counts.watch, 0);
});

test('resume releases a reconciled journal barrier left by an interrupted release', async (t) => {
  const f = await fixture(t);
  const operation = {
    kind: 'deploy', operationId: 'operation-1', networkId: f.profile.networkId,
    packageDigest: f.validatedBundle.packageDigest, accountId: 'account',
    privateStateId: 'private-operation-1', expectedStateRevision: 0,
  };
  await createOperation({ stateDirectory: f.stateDirectory, operation });
  await updateOperation({ ...f.options, patch: { phase: 'confirmed-failure', receipt: { status: 'failure' } } });
  await updateOperation({ ...f.options, patch: { phase: 'reconciled' } });
  const next = { stateDirectory: f.stateDirectory, operation: { ...operation, operationId: 'operation-2' } };
  await assert.rejects(createOperation(next), /reserved/);
  assert.equal((await transactionResume(f.options)).exitCode, 4);
  await createOperation(next);
  assert.equal(f.counts.wallet, 0); assert.equal(f.counts.watch, 0);
});

for (const valid of [true, false]) test(`deployment ${valid ? 'uses supplied' : 'rejects malformed'} bound proof assets without a path provider`, async (t) => {
  const f = await fixture(t);
  const snapshot = valid ? Object.freeze({
    getProverKey: async () => Uint8Array.of(1),
    getVerifierKey: async () => Uint8Array.of(2),
    getZKIR: async () => Uint8Array.of(3),
  }) : {};
  const load = f.dependencies.loadCheckedContract;
  f.dependencies.loadCheckedContract = async (options) => ({ ...await load(options), zkConfigProvider: snapshot });
  let proofAssets;
  const modules = {
    '@midnight-ntwrk/midnight-js-http-client-proof-provider': {
      httpClientProofProvider: (_url, assets) => { proofAssets = assets; return {}; },
    },
    '@midnight-ntwrk/midnight-js-network-id': { setNetworkId() {} },
    '@midnight-ntwrk/midnight-js-indexer-public-data-provider': { indexerPublicDataProvider: () => ({}) },
    ws: { WebSocket: class {} },
  };
  const imports = [];
  f.dependencies.createSdkProviders = (options) => createSdkProviders({
    ...options,
    importModule: async (name) => {
      imports.push(name);
      assert.ok(modules[name], 'a checked deployment must not construct a path-backed provider');
      return modules[name];
    },
  });
  if (valid) {
    assert.equal((await deploy(f.options)).exitCode, 0);
    assert.equal(proofAssets, snapshot);
  } else {
    await assert.rejects(deploy(f.options), (e) => e.code === 'MIDNIGHT-PRODUCT-ENVIRONMENT');
    assert.equal(f.counts.submit, 0);
    assert.deepEqual(imports, []);
  }
  assert.equal(imports.some((name) => name.includes('node-zk-config')), false);
});
