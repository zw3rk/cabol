// Lane V fee-noise probe: re-run post+clear on the ALREADY-DEPLOYED managed
// contract (same route, second sample) to decide whether the 2M clear-fee
// delta vs the direct leg is run noise or systematic.
import { appendFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { CompiledContract } from '@midnight-ntwrk/compact-js';
import { findDeployedContract } from '@midnight-ntwrk/midnight-js-contracts';
import { CONFIG } from './managed-dapp/src/config.mjs';
import { balances, buildWallet, waitForSync } from './managed-dapp/src/wallet.mjs';
import {
  AUTHOR_SECRET_HEX,
  PRIVATE_STATE_ID,
  initialPrivateState,
  makeProviders,
  readBoard,
  toBytes64,
  witnesses,
} from './managed-dapp/src/bboard.mjs';
import * as BBoard from './managed-dapp/src/contract/index.js';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDENCE = path.join(HERE, 'evidence', 'parity-fee-recheck.jsonl');
const ZKDIR = path.join(HERE, 'compact-out');
const CONTRACT = 'db7f2c5c84a533f39f45ed61e56e58929fbd4fbd01c5c1eccf6d82f4b7b848fc';

const ev = (step, data) => {
  const row = JSON.stringify({ t: new Date().toISOString(), step, ...data });
  appendFileSync(EVIDENCE, row + '\n');
  console.log(`[${step}]`, JSON.stringify(data));
};

const main = async () => {
  const test = await buildWallet(CONFIG, CONFIG.testSeed);
  await waitForSync(test.wallet);
  const providers = makeProviders(CONFIG, test, ZKDIR, `parity-feerecheck-${Date.now()}`, () => {});
  const bundle = CompiledContract.make('BulletinBoard', BBoard.Contract).pipe(
    CompiledContract.withWitnesses(witnesses),
    CompiledContract.withCompiledFileAssets(ZKDIR),
  );
  const found = await findDeployedContract(providers, {
    compiledContract: bundle,
    contractAddress: CONTRACT,
    privateStateId: PRIVATE_STATE_ID,
    initialPrivateState,
  });
  ev('attached', { contractAddress: CONTRACT });
  const postTx = await found.callTx.post_message(toBytes64('SECOND'));
  ev('recheck-post', {
    txId: postTx.public.txId,
    blockHeight: String(postTx.public.blockHeight),
    status: postTx.public.status,
    fees: postTx.public.fees,
  });
  const s1 = await readBoard(providers, CONTRACT);
  ev('recheck-readback-post', { status: s1.board_status, msg: s1.current_message });
  const clearTx = await found.callTx.clear_message();
  ev('recheck-clear', {
    txId: clearTx.public.txId,
    blockHeight: String(clearTx.public.blockHeight),
    status: clearTx.public.status,
    fees: clearTx.public.fees,
  });
  const s2 = await readBoard(providers, CONTRACT);
  ev('recheck-readback-clear', { status: s2.board_status, msg: s2.current_message });
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('FEE-RECHECK FAILED:', e);
  process.exit(1);
});
