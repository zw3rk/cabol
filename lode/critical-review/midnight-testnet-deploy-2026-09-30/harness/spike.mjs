// RUN (after faucet funding lands): wait funds -> dust -> deploy -> calls.
// Mirrors the devnet spike flow against Preprod.
import { mkdirSync, appendFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { CONFIG, loadMasterSeed } from './config.mjs';
import { existsSync, readFileSync } from 'node:fs';
import {
  balances,
  buildWallet,
  registerNightForDust,
  waitForFunds,
  waitForUnshieldedAndDust,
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
  ev('wallet-build', { network: CONFIG.networkId });
  // Restore chunked-sync states (fresh sync would OOM/replay from genesis).
  const statedir = path.resolve(HERE, '..', '..', 'secrets', 'sync-state');
  const restored = {};
  for (const k of ['shielded', 'dust']) {
    const f = path.join(statedir, `${k}.json`);
    if (existsSync(f)) restored[k] = readFileSync(f, 'utf8');
  }
  ev('wallet-restore', { restored: Object.keys(restored) });
  const test = await buildWallet(CONFIG, loadMasterSeed(), restored);
  // Gate on unshielded+dust only (shielded never completes on preprod §4).
  await waitForUnshieldedAndDust(test.wallet, 1800_000);
  ev('wallet-synced', { addr: test.keystore.getBech32Address().asString() });
  await waitForFunds(test.wallet, 1800_000);
  const tb = await balances(test.wallet);
  ev('funded', { night: str(tb.unshielded + tb.shielded), dust: str(tb.dust) });
  assert(tb.unshielded + tb.shielded > 0n, 'wallet funded', tb);
  const treg = await registerNightForDust(test);
  ev('dust', treg);

  const zkDir = path.resolve(HERE, '..', '..', 'compact-out-ref');
  const providers = makeProviders(CONFIG, test, zkDir, `bboard-preprod-${Date.now()}`);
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

  const payload = 'HELLO FROM CABOL';
  const postTx = await deployed.callTx.post_message(toBytes64(payload));
  ev('post-tx', { txId: postTx.public.txId, blockHeight: str(postTx.public.blockHeight) });
  const s1 = await readBoard(providers, contractAddress);
  ev('readback-post', s1);
  assert(s1.board_status === '1', 'status 1 after post', s1);
  assert(s1.current_message === payload, 'payload round-trips', s1);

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
  assert(s1b.board_status === '1' && s1b.current_message === payload, 'state unchanged', s1b);

  const clearTx = await deployed.callTx.clear_message();
  ev('clear-tx', { txId: clearTx.public.txId, blockHeight: str(clearTx.public.blockHeight) });
  const s2 = await readBoard(providers, contractAddress);
  ev('readback-clear', s2);
  assert(s2.board_status === '0', 'status 0 after clear', s2);
  assert(s2.current_message === '', 'message empty after clear', s2);

  ev('done', { elapsedMs: Date.now() - t0 });
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('SPIKE FAILED:', e);
  try {
    ev('fatal', { message: String(e?.stack ?? e).slice(0, 2000) });
  } catch {}
  process.exit(1);
});
