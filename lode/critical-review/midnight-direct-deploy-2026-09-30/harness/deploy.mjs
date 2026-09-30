// Lane D deploy flow: fund -> deploy (shim, no executors) -> readback + VK compare.
// Compactc-free: the Contract class is hand-written (shim.mjs); keys/IR come
// from the Lane K G1 layout. Adapted from the devnet-proven spike flow.
import { mkdirSync, appendFileSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { deployContract } from '@midnight-ntwrk/midnight-js-contracts';
import { httpClientProofProvider } from '@midnight-ntwrk/midnight-js-http-client-proof-provider';
import { indexerPublicDataProvider } from '@midnight-ntwrk/midnight-js-indexer-public-data-provider';
import { levelPrivateStateProvider } from '@midnight-ntwrk/midnight-js-level-private-state-provider';
import { setNetworkId } from '@midnight-ntwrk/midnight-js-network-id';
import { NodeZkConfigProvider } from '@midnight-ntwrk/midnight-js-node-zk-config-provider';
import { CONFIG } from './config.mjs';
import {
  balances,
  buildWallet,
  registerNightForDust,
  transferNight,
  waitForFunds,
  waitForSync,
} from './wallet.mjs';
import { Contract, ledger } from './shim.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
mkdirSync(EVIDIR, { recursive: true });
const EVIDENCE = path.join(EVIDIR, 'deploy-run.jsonl');
// G1 layout (Lane K), absolute so the run is cwd-independent.
const ZKDIR = path.resolve(HERE, '..', '..', '..', 'layout', 'bboard');

const ev = (step, data) => {
  const row = JSON.stringify({ t: new Date().toISOString(), step, ...data });
  appendFileSync(EVIDENCE, row + '\n');
  console.log(`[${step}]`, JSON.stringify(data));
};

const assert = (cond, msg, extra) => {
  if (!cond) {
    ev('ASSERT-FAIL', { msg, ...extra });
    throw new Error(`ASSERT: ${msg} ${JSON.stringify(extra ?? {})}`);
  }
};

const sha = (b) => createHash('sha256').update(b).digest('hex');
const str = (v) => (typeof v === 'bigint' ? v.toString() : v);

export const PRIVATE_STATE_ID = 'laned-private-state';
export const AUTHOR_SECRET_HEX = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
export const initialPrivateState = { secretKey: AUTHOR_SECRET_HEX };
// Deploy path never invokes witnesses (no circuit execution, no proofs).
export const witnesses = {
  get_local_witness: () => {
    throw new Error('Lane D shim: witnesses unavailable (deploy-only, no executors)');
  },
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

export const makeProviders = (env, ctx, zkConfigDir, storeName) => {
  setNetworkId(env.networkId);
  const zkConfigProvider = new NodeZkConfigProvider(zkConfigDir);
  const accountId = Buffer.from(ctx.shieldedSecretKeys.coinPublicKey).toString('hex');
  const walletProvider = walletProviderOf(ctx);
  return {
    privateStateProvider: levelPrivateStateProvider({
      privateStateStoreName: storeName,
      signingKeyStoreName: `${storeName}-signing-keys`,
      privateStoragePasswordProvider: () => 'laned-local-dev-password-000',
      accountId,
    }),
    publicDataProvider: indexerPublicDataProvider(env.indexer, env.indexerWS),
    zkConfigProvider,
    proofProvider: httpClientProofProvider(env.proofServer, zkConfigProvider),
    walletProvider,
    midnightProvider: walletProvider,
  };
};

const fromBytes64 = (bytes) => {
  const buf = Buffer.from(bytes);
  const end = buf.indexOf(0);
  return buf.subarray(0, end === -1 ? 64 : end).toString('utf8');
};

const main = async () => {
  const t0 = Date.now();
  ev('g1-input', {
    zkDir: ZKDIR,
    bzkir: {
      clear_message: sha(readFileSync(path.join(ZKDIR, 'zkir', 'clear_message.bzkir'))),
      post_message: sha(readFileSync(path.join(ZKDIR, 'zkir', 'post_message.bzkir'))),
    },
    verifier: {
      clear_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'clear_message.verifier'))),
      post_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'post_message.verifier'))),
    },
  });

  // --- master wallet (genesis funds) ---
  const master = await buildWallet(CONFIG, CONFIG.masterSeed);
  await waitForSync(master.wallet);
  const mb = await balances(master.wallet);
  ev('master-synced', { night: str(mb.unshielded + mb.shielded), dust: str(mb.dust) });
  assert(mb.unshielded + mb.shielded > 0n, 'master wallet has genesis NIGHT', mb);
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  // Dust registration races freshly-confirmed coins (node 1010/138
  // BalanceCheckOverspend when built too early). Settle + retry with a
  // fresh coin view each attempt; idempotent (a landed attempt leaves no
  // unregistered coins for the next).
  const registerDustWithRetry = async (ctx, label) => {
    let lastErr = null;
    for (let attempt = 1; attempt <= 4; attempt++) {
      try {
        if (attempt > 1) await sleep(20000);
        const res = await registerNightForDust(ctx);
        ev(`${label}-dust`, { attempt, ...res });
        return res;
      } catch (e) {
        lastErr = e;
        ev(`${label}-dust-retry`, { attempt, error: String(e?.message ?? e).slice(0, 300) });
      }
    }
    throw lastErr;
  };
  await registerDustWithRetry(master, 'master');

  // --- test wallet + funding ---
  const test = await buildWallet(CONFIG, CONFIG.testSeed);
  await waitForSync(test.wallet);
  const fundTx = await transferNight(master, test.keystore.getBech32Address(), CONFIG.fundAmount);
  ev('fund-tx', { txId: fundTx, amount: str(CONFIG.fundAmount) });
  await waitForFunds(test.wallet);
  const tb = await balances(test.wallet);
  ev('test-funded', { night: str(tb.unshielded + tb.shielded), dust: str(tb.dust) });
  assert(tb.unshielded + tb.shielded > 0n, 'test wallet funded', tb);
  await sleep(15000); // let the fund block's effects settle before registering
  await registerDustWithRetry(test, 'test');

  // --- deploy via the shim (no executors) ---
  const providers = makeProviders(CONFIG, test, ZKDIR, `laned-store-${Date.now()}`);
  const deployed = await deployContract(providers, {
    compiledContract: CompiledContract.make('BulletinBoard', Contract).pipe(
      CompiledContract.withWitnesses(witnesses),
      CompiledContract.withCompiledFileAssets(ZKDIR),
    ),
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });
  const { contractAddress } = deployed.deployTxData.public;
  ev('deploy', {
    contractAddress,
    txId: deployed.deployTxData.public.txId,
    blockHeight: str(deployed.deployTxData.public.blockHeight),
    status: deployed.deployTxData.public.status,
  });

  // --- readback: initial cells ---
  const st = await providers.publicDataProvider.queryContractState(contractAddress);
  assert(st != null, 'indexer returns contract state', { contractAddress });
  const board = ledger(st.data);
  const s0 = {
    board_status: board.board_status.toString(),
    current_message: fromBytes64(board.current_message),
    current_message_raw: Buffer.from(board.current_message).toString('hex'),
    author_public_key: Buffer.from(board.author_public_key).toString('hex'),
  };
  ev('readback-initial', s0);
  assert(s0.board_status === '0', 'initial status 0', s0);
  assert(s0.current_message === '', 'initial message empty', s0);
  assert(
    s0.author_public_key === '00'.repeat(32),
    'initial author key zeroed',
    s0,
  );

  // --- readback: VK bytes (deploy-side + indexer-side) ---
  const vkOf = (contractState, id) => {
    const op = contractState.operation(id);
    if (!op || op.verifierKey == null) throw new Error(`no embedded VK for ${id}`);
    return Buffer.from(op.verifierKey);
  };
  const vkCompare = {};
  for (const id of ['clear_message', 'post_message']) {
    const want = readFileSync(path.join(ZKDIR, 'keys', `${id}.verifier`));
    const fromDeploy = vkOf(deployed.deployTxData.public.initialContractState, id);
    const fromIndexer = vkOf(st, id);
    vkCompare[id] = {
      layoutSha: sha(want),
      deploySideSha: sha(fromDeploy),
      indexerSideSha: sha(fromIndexer),
      deployMatch: sha(fromDeploy) === sha(want),
      indexerMatch: sha(fromIndexer) === sha(want),
    };
  }
  ev('vk-compare', vkCompare);
  for (const [id, c] of Object.entries(vkCompare)) {
    assert(c.deployMatch, `deploy-side VK matches layout for ${id}`, c);
    assert(c.indexerMatch, `indexer-side VK matches layout for ${id}`, c);
  }

  ev('done', { elapsedMs: Date.now() - t0 });
  await master.wallet.stop();
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('LANE D FAILED:', e);
  try {
    ev('fatal', { message: String(e?.stack ?? e).slice(0, 2000) });
  } catch {}
  process.exit(1);
});
