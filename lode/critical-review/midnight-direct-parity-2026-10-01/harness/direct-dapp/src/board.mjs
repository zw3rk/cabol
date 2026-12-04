// Lane V direct-leg board module: backend-EMITTED package (Lane X path).
//
// The Contract class + ledger come straight from the backend-emitted
// contract/index.js (CABOL executor + exec-IR bundled by the compiler);
// keys/IR come from the same package's zkir//keys/ dirs (real keygen).
// Providers follow the devnet-proven Lane D/spike/G4 shape.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { deployContract } from '@midnight-ntwrk/midnight-js-contracts';
import { httpClientProvingProvider } from '@midnight-ntwrk/midnight-js-http-client-proof-provider';
import { indexerPublicDataProvider } from '@midnight-ntwrk/midnight-js-indexer-public-data-provider';
import { levelPrivateStateProvider } from '@midnight-ntwrk/midnight-js-level-private-state-provider';
import { setNetworkId } from '@midnight-ntwrk/midnight-js-network-id';
import { NodeZkConfigProvider } from '@midnight-ntwrk/midnight-js-node-zk-config-provider';
import { CostModel } from '@midnight-ntwrk/ledger-v8';
import * as PKG from '../../direct-pkg/contract/index.js';

export const PRIVATE_STATE_ID = 'parity-direct-private-state';
// Fixed test witness secret (spike/Lane D convention; devnet-only, public).
export const AUTHOR_SECRET_HEX = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
export const initialPrivateState = { secretKey: AUTHOR_SECRET_HEX };
export const witnesses = {
  get_local_witness: ({ privateState }) => [privateState, Buffer.from(privateState.secretKey, 'hex')],
};

export const sha = (b) => createHash('sha256').update(Buffer.from(b)).digest('hex');

export const loadBoard = (pkgDir) => {
  const info = JSON.parse(readFileSync(`${pkgDir}/compiler/contract-info.json`, 'utf8'));
  const E = { Contract: PKG.Contract, ledger: PKG.ledger };
  return { E, execIrSha: info.execIrDigestSha256, contractInfo: info };
};

// Capture wrapper with EXACTLY the stock httpClientProofProvider semantics
// (proveTx -> unprovenTx.prove(provider, initialCostModel)), plus a per-call
// sink: { op: 'check'|'prove', keyLocation, ms, preimageBytes,
// preimageSha, resultBytes, resultSha, resultJson? }.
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
      privateStoragePasswordProvider: () => 'parity-local-dev-password-000',
      accountId,
    }),
    publicDataProvider: indexerPublicDataProvider(env.indexer, env.indexerWS),
    zkConfigProvider,
    proofProvider: capturingProofProvider(env.proofServer, zkConfigProvider, proofSink),
    walletProvider,
    midnightProvider: walletProvider,
  };
};

export const boardBundle = (E, zkConfigDir) =>
  CompiledContract.make('BulletinBoard', E.Contract).pipe(
    CompiledContract.withWitnesses(witnesses),
    CompiledContract.withCompiledFileAssets(zkConfigDir),
  );

export const deployBoard = (providers, bundle) =>
  deployContract(providers, {
    compiledContract: bundle,
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });

export const toBytes64 = (text) => {
  const raw = Buffer.from(text, 'utf8');
  if (raw.length > 64) throw new Error(`payload too long: ${raw.length} > 64`);
  const out = Buffer.alloc(64);
  raw.copy(out);
  return new Uint8Array(out);
};

export const fromBytes64 = (bytes) => {
  const buf = Buffer.from(bytes);
  const end = buf.indexOf(0);
  return buf.subarray(0, end === -1 ? 64 : end).toString('utf8');
};
