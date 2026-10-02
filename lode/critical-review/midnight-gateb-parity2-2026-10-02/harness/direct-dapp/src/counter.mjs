// Counter deploy + set_counter calls + ledger readback (Gate-B direct leg).
// Contract class + ledger come straight from the backend-emitted package
// (Lane X shape, compiled with NO backend flag post-FLIP); keys are zkir
// 2.1.0 over the direct IrSource. Proof-capture wrapper mirrors Lane V
// exactly for leg comparability.
import { createHash } from 'node:crypto';
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { deployContract } from '@midnight-ntwrk/midnight-js-contracts';
import { httpClientProvingProvider } from '@midnight-ntwrk/midnight-js-http-client-proof-provider';
import { indexerPublicDataProvider } from '@midnight-ntwrk/midnight-js-indexer-public-data-provider';
import { levelPrivateStateProvider } from '@midnight-ntwrk/midnight-js-level-private-state-provider';
import { setNetworkId } from '@midnight-ntwrk/midnight-js-network-id';
import { NodeZkConfigProvider } from '@midnight-ntwrk/midnight-js-node-zk-config-provider';
import { CostModel } from '@midnight-ntwrk/ledger-v8';
import * as Counter from './contract/index.js';

export const PRIVATE_STATE_ID = 'gateb-direct-private-state';

export const sha = (b) => createHash('sha256').update(Buffer.from(b)).digest('hex');

export const capturingProofProvider = (url, zkConfigProvider, sink) => {
  const base = httpClientProvingProvider(url, zkConfigProvider);
  const loc = (keyLocation) => {
    try {
      return JSON.parse(JSON.stringify(keyLocation));
    } catch {
      return String(keyLocation);
    }
  };
  const logging = {
    async check(preimage, keyLocation) {
      const t0 = Date.now();
      const resp = await base.check(preimage, keyLocation);
      sink({
        op: 'check',
        keyLocation: loc(keyLocation),
        ms: Date.now() - t0,
        preimageBytes: preimage.length,
        preimageSha: sha(preimage),
        resultJson: JSON.stringify(resp.map((v) => (v === undefined ? null : String(v)))),
      });
      return resp;
    },
    async prove(preimage, keyLocation, binding) {
      const t0 = Date.now();
      const resp = await base.prove(preimage, keyLocation, binding);
      const bytes = Buffer.from(resp);
      sink({
        op: 'prove',
        keyLocation: loc(keyLocation),
        ms: Date.now() - t0,
        preimageBytes: preimage.length,
        preimageSha: sha(preimage),
        preimageOut: Buffer.from(preimage),
        resultBytes: bytes.length,
        resultSha: sha(bytes),
        resultMagic: bytes.subarray(0, 24).toString('utf8'),
        resultOut: bytes,
      });
      return resp;
    },
  };
  return {
    async proveTx(unprovenTx) {
      return unprovenTx.prove(logging, CostModel.initialCostModel());
    },
  };
};

// No witnesses: set_counter takes only public input.
export const witnesses = {};
export const initialPrivateState = {};

export const walletProviderOf = (ctx) => ({
  getCoinPublicKey: () => ctx.shieldedSecretKeys.coinPublicKey,
  getEncryptionPublicKey: () => ctx.shieldedSecretKeys.encryptionPublicKey,
  balanceTx: async (tx, ttl = new Date(Date.now() + 60 * 60 * 1000)) => {
    const recipe = await ctx.wallet.balanceUnboundTransaction(
      tx,
      { shieldedSecretKeys: ctx.shieldedSecretKeys, dustSecretKey: ctx.dustSecretKey },
      { ttl },
    );
    const signed = await ctx.wallet.signRecipe(recipe, (payload) => ctx.keystore.signData(payload));
    return ctx.wallet.finalizeRecipe(signed);
  },
  submitTx: (tx) => ctx.wallet.submitTransaction(tx),
});

export const makeProviders = (env, ctx, zkConfigDir, storeName, proofSink) => {
  setNetworkId(env.networkId);
  const zkConfigProvider = new NodeZkConfigProvider(zkConfigDir);
  const accountId = Buffer.from(ctx.shieldedSecretKeys.coinPublicKey).toString('hex');
  const walletProvider = walletProviderOf(ctx);
  return {
    privateStateProvider: levelPrivateStateProvider({
      privateStateStoreName: storeName,
      signingKeyStoreName: `${storeName}-signing-keys`,
      privateStoragePasswordProvider: () => 'gateb-local-dev-password-000',
      accountId,
    }),
    publicDataProvider: indexerPublicDataProvider(env.indexer, env.indexerWS),
    zkConfigProvider,
    proofProvider: capturingProofProvider(env.proofServer, zkConfigProvider, proofSink),
    walletProvider,
    midnightProvider: walletProvider,
  };
};

export const counterBundle = (zkConfigDir) =>
  CompiledContract.make('Counter', Counter.Contract).pipe(
    CompiledContract.withWitnesses(witnesses),
    CompiledContract.withCompiledFileAssets(zkConfigDir),
  );

export const deployCounter = (providers, bundle) =>
  deployContract(providers, {
    compiledContract: bundle,
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });

export const readCounter = async (providers, contractAddress) => {
  const st = await providers.publicDataProvider.queryContractState(contractAddress);
  if (st == null) return null;
  const ledger = Counter.ledger(st.data);
  return { counter: ledger.counter.toString() };
};

export const loadCounter = () => ({ E: Counter });
