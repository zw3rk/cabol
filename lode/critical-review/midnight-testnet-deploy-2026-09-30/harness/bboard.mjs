// Bulletin-board deploy + circuit calls + state readback.
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { deployContract } from '@midnight-ntwrk/midnight-js-contracts';
import { httpClientProofProvider } from '@midnight-ntwrk/midnight-js-http-client-proof-provider';
import { indexerPublicDataProvider } from '@midnight-ntwrk/midnight-js-indexer-public-data-provider';
import { levelPrivateStateProvider } from '@midnight-ntwrk/midnight-js-level-private-state-provider';
import { setNetworkId } from '@midnight-ntwrk/midnight-js-network-id';
import { NodeZkConfigProvider } from '@midnight-ntwrk/midnight-js-node-zk-config-provider';
import * as BBoard from './contract/index.js';

export const PRIVATE_STATE_ID = 'bboard-private-state';
// Fixed 32-byte witness secret (hex). Same author posts and clears.
export const AUTHOR_SECRET_HEX = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

export const witnesses = {
  get_local_witness: ({ privateState }) => [privateState, Buffer.from(privateState.secretKey, 'hex')],
};

export const initialPrivateState = { secretKey: AUTHOR_SECRET_HEX };

// Implements MidnightProvider + WalletProvider over a WalletFacade context.
export const walletProviderOf = (ctx) => ({
  getCoinPublicKey: () => ctx.shieldedSecretKeys.coinPublicKey,
  getEncryptionPublicKey: () => ctx.shieldedSecretKeys.encryptionPublicKey,
  balanceTx: async (tx, ttl = new Date(Date.now() + 60 * 60 * 1000)) => {
    const recipe = await ctx.wallet.balanceUnboundTransaction(
      tx,
      { shieldedSecretKeys: ctx.shieldedSecretKeys, dustSecretKey: ctx.dustSecretKey },
      // Shielded deliberately excluded: our flow is unshielded + dust only,
      // and the shielded wallet never completes on preprod (EVIDENCE.md §4).
      { ttl, tokenKindsToBalance: ['unshielded', 'dust'] },
    );
    const signed = await ctx.wallet.signRecipe(recipe, (payload) => ctx.keystore.signData(payload));
    return ctx.wallet.finalizeRecipe(signed);
  },
  submitTx: (tx) => ctx.wallet.submitTransaction(tx),
});

export const makeProviders = (env, ctx, zkConfigDir, storeName) => {
  setNetworkId(env.networkId);
  const zkConfigProvider = new NodeZkConfigProvider(zkConfigDir);
  const accountId = Buffer.from(ctx.shieldedSecretKeys.coinPublicKey).toString('hex');
  const walletProvider = walletProviderOf(ctx);
  return {
    privateStateProvider: levelPrivateStateProvider({
      privateStateStoreName: storeName,
      signingKeyStoreName: `${storeName}-signing-keys`,
      privateStoragePasswordProvider: () => 'spike-local-dev-password-000',
      accountId,
    }),
    publicDataProvider: indexerPublicDataProvider(env.indexer, env.indexerWS),
    zkConfigProvider,
    proofProvider: httpClientProofProvider(env.proofServer, zkConfigProvider),
    walletProvider,
    midnightProvider: walletProvider,
  };
};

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

export const readBoard = async (providers, contractAddress) => {
  const st = await providers.publicDataProvider.queryContractState(contractAddress);
  if (st == null) return null;
  const ledger = BBoard.ledger(st.data);
  return {
    board_status: ledger.board_status.toString(),
    current_message: fromBytes64(ledger.current_message),
    current_message_raw: Buffer.from(ledger.current_message).toString('hex'),
    author_public_key: Buffer.from(ledger.author_public_key).toString('hex'),
  };
};

export const deployBoard = (providers, zkConfigDir) =>
  deployContract(providers, {
    compiledContract: CompiledContract.make('BulletinBoard', BBoard.Contract).pipe(
      CompiledContract.withWitnesses(witnesses),
      CompiledContract.withCompiledFileAssets(zkConfigDir),
    ),
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });
