// Main spike flow: fund -> deploy -> post/negative/clear with readback assertions.
// Writes JSONL evidence to build/midnight-devnet-spike/evidence/spike-run.jsonl
import { mkdirSync, appendFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { CONFIG } from './config.mjs';
import {
  balances,
  buildWallet,
  registerNightForDust,
  transferNight,
  waitForFunds,
  waitForSync,
} from './wallet.mjs';
import { deployBoard, makeProviders, readBoard, toBytes64 } from './bboard.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
mkdirSync(EVIDIR, { recursive: true });
const EVIDENCE = path.join(EVIDIR, 'spike-run.jsonl');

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

const str = (v) => (typeof v === 'bigint' ? v.toString() : v);

const main = async () => {
  const t0 = Date.now();
  // --- AC2a: master wallet (genesis funds prove HD derivation) ---
  ev('master-build', { seed: `${CONFIG.masterSeed.slice(0, 8)}…${CONFIG.masterSeed.slice(-4)}` });
  const master = await buildWallet(CONFIG, CONFIG.masterSeed);
  await waitForSync(master.wallet);
  const mb = await balances(master.wallet);
  ev('master-synced', { night: str(mb.unshielded + mb.shielded), dust: str(mb.dust) });
  assert(mb.unshielded + mb.shielded > 0n, 'master wallet has genesis NIGHT', mb);
  const mreg = await registerNightForDust(master);
  ev('master-dust', mreg);

  // --- AC2b: test wallet + funding ---
  const test = await buildWallet(CONFIG, CONFIG.testSeed);
  await waitForSync(test.wallet);
  const fundTx = await transferNight(master, test.keystore.getBech32Address(), CONFIG.fundAmount);
  ev('fund-tx', { txId: fundTx, amount: str(CONFIG.fundAmount) });
  await waitForFunds(test.wallet);
  const tb = await balances(test.wallet);
  ev('test-funded', { night: str(tb.unshielded + tb.shielded), dust: str(tb.dust) });
  assert(tb.unshielded + tb.shielded > 0n, 'test wallet funded', tb);
  const treg = await registerNightForDust(test);
  ev('test-dust', treg);

  // --- AC3: deploy ---
  const zkDir = path.resolve(HERE, '..', '..', 'compact-out');
  const providers = makeProviders(CONFIG, test, zkDir, `bboard-store-${Date.now()}`);
  const deployed = await deployBoard(providers, zkDir);
  const { contractAddress } = deployed.deployTxData.public;
  ev('deploy', {
    contractAddress,
    txId: deployed.deployTxData.public.txId,
    blockHeight: str(deployed.deployTxData.public.blockHeight),
  });
  const s0 = await readBoard(providers, contractAddress);
  ev('readback-initial', s0);
  assert(s0.board_status === '0', 'initial status 0', s0);
  assert(s0.current_message === '', 'initial message empty', s0);

  // --- AC4: positive POST ---
  const payload = 'HELLO FROM CABOL';
  const postTx = await deployed.callTx.post_message(toBytes64(payload));
  ev('post-tx', { txId: postTx.public.txId, blockHeight: str(postTx.public.blockHeight) });
  const s1 = await readBoard(providers, contractAddress);
  ev('readback-post', s1);
  assert(s1.board_status === '1', 'status 1 after post', s1);
  assert(s1.current_message === payload, 'payload round-trips', s1);

  // --- AC5: negative POST while occupied ---
  let negErr = null;
  try {
    await deployed.callTx.post_message(toBytes64('SECOND POST'));
  } catch (e) {
    negErr = { name: e?.constructor?.name, message: String(e?.message ?? e).slice(0, 500) };
  }
  ev('negative-post', { failed: negErr !== null, error: negErr });
  assert(negErr !== null, 'second post while occupied must fail', {});
  const s1b = await readBoard(providers, contractAddress);
  ev('readback-after-negative', s1b);
  assert(s1b.board_status === '1' && s1b.current_message === payload, 'state unchanged by failed post', s1b);

  // --- AC6: clear ---
  const clearTx = await deployed.callTx.clear_message();
  ev('clear-tx', { txId: clearTx.public.txId, blockHeight: str(clearTx.public.blockHeight) });
  const s2 = await readBoard(providers, contractAddress);
  ev('readback-clear', s2);
  assert(s2.board_status === '0', 'status 0 after clear', s2);
  assert(s2.current_message === '', 'message empty after clear', s2);

  ev('done', { elapsedMs: Date.now() - t0 });
  await master.wallet.stop();
  await test.wallet.stop();
  // Allow sockets/handles to drain, then exit (level/apollo keep handles open).
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('SPIKE FAILED:', e);
  try {
    ev('fatal', { message: String(e?.stack ?? e).slice(0, 2000) });
  } catch {}
  process.exit(1);
});
