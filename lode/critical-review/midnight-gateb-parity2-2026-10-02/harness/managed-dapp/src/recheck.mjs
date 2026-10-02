// Gate-B fee-recheck (managed): attach to the deployed contract and run one
// more set_counter (value 100) to measure same-route fee variance.
import { appendFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { findDeployedContract } from '@midnight-ntwrk/midnight-js-contracts';
import { CONFIG } from './config.mjs';
import { balances, buildWallet, waitForSync } from './wallet.mjs';
import { counterBundle, makeProviders, readCounter } from './counter.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
const EVIDENCE = path.join(EVIDIR, 'gateb-managed-recheck.jsonl');
const ZKDIR = path.resolve(HERE, '..', '..', 'managed-zkconfig');
const ADDR = process.argv[2];
const VALUE = 100n;

const ev = (step, data) => {
  const row = JSON.stringify({ t: new Date().toISOString(), step, ...data });
  appendFileSync(EVIDENCE, row + '\n');
  console.log(`[${step}]`, JSON.stringify(data));
};
const str = (v) => (typeof v === 'bigint' ? v.toString() : v);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const main = async () => {
  if (!ADDR) throw new Error('usage: recheck.mjs <contractAddress>');
  const proofRows = [];
  const sink = (row) => {
    const { preimageOut, resultOut, ...logged } = row;
    proofRows.push(logged);
    ev(`proof-${row.op}`, logged);
  };
  const test = await buildWallet(CONFIG, CONFIG.testSeed);
  await waitForSync(test.wallet);
  const providers = makeProviders(CONFIG, test, ZKDIR, `gateb-managed-recheck-${Date.now()}`, sink);
  const found = await findDeployedContract(providers, {
    compiledContract: counterBundle(ZKDIR),
    contractAddress: ADDR,
    privateStateId: 'gateb-managed-private-state',
    initialPrivateState: {},
  });
  ev('attach', { contractAddress: ADDR, ok: true });
  let tx = null;
  for (let attempt = 1; ; attempt++) {
    try {
      tx = await found.callTx.set_counter(VALUE);
      ev('set-recheck-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('set-recheck-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const proves = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'set_counter');
  ev('set-recheck-tx', {
    txId: tx.public.txId,
    blockHeight: str(tx.public.blockHeight),
    status: tx.public.status,
    fees: JSON.stringify(tx.public.fees),
    setCounterProves: proves.length,
    proofBytes: proves[proves.length - 1]?.resultBytes ?? null,
  });
  const s = await readCounter(providers, ADDR);
  ev('readback-recheck', s);
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('GATEB-MANAGED-RECHECK FAILED:', e);
  process.exit(1);
});
