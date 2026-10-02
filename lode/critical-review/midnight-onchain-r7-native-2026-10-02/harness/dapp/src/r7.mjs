// R7 preprod module: backend-emitted package (post-flip default, minor-0
// text IR) + controller-verified keys + providers. Stateless circuit:
// run(limit_value) -> counter. No witnesses, no ledger cells.
// Single testnet-spike module instance: the package bundles the Lane X
// executor and imports compact-runtime via this dapp's node_modules
// (G5 vendoring lesson satisfied by construction — no upstream import).
import { createHash } from 'node:crypto';
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { deployContract } from '@midnight-ntwrk/midnight-js-contracts';
import { httpClientProvingProvider } from '@midnight-ntwrk/midnight-js-http-client-proof-provider';
import { indexerPublicDataProvider } from '@midnight-ntwrk/midnight-js-indexer-public-data-provider';
import { levelPrivateStateProvider } from '@midnight-ntwrk/midnight-js-level-private-state-provider';
import { setNetworkId } from '@midnight-ntwrk/midnight-js-network-id';
import { NodeZkConfigProvider } from '@midnight-ntwrk/midnight-js-node-zk-config-provider';
import { CostModel } from '@midnight-ntwrk/ledger-v8';
import * as R7 from './contract/index.js';

export const PRIVATE_STATE_ID = 'r7-preprod-private-state';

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
      privateStoragePasswordProvider: () => 'r7-local-preprod-password-001',
      accountId,
    }),
    publicDataProvider: indexerPublicDataProvider(env.indexer, env.indexerWS),
    zkConfigProvider,
    proofProvider: capturingProofProvider(env.proofServer, zkConfigProvider, proofSink),
    walletProvider,
    midnightProvider: walletProvider,
  };
};

export const runBundle = (zkConfigDir) =>
  CompiledContract.make('ProbeDynUntil', R7.Contract).pipe(
    CompiledContract.withWitnesses(witnesses),
    CompiledContract.withCompiledFileAssets(zkConfigDir),
  );

export const deployR7 = (providers, bundle) =>
  deployContract(providers, {
    compiledContract: bundle,
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });

// Stateless contract: queryable (deployed) state snapshot for
// indexer-verifiability; no ledger cells to decode.
export const readDeployed = async (providers, contractAddress) => {
  const st = await providers.publicDataProvider.queryContractState(contractAddress);
  if (st == null) return null;
  return { present: true };
};

// Recursively search a transcript/value tree for a bigint == want.
// Returns the count of matches.
export const countBigint = (node, want) => {
  if (typeof node === 'bigint') return node === want ? 1 : 0;
  if (Array.isArray(node)) return node.reduce((n, v) => n + countBigint(v, want), 0);
  if (node !== null && typeof node === 'object')
    return Object.values(node).reduce((n, v) => n + countBigint(v, want), 0);
  return 0;
};

export const loadR7 = () => ({ E: R7 });
