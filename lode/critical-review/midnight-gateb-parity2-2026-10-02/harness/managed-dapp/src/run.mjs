// Gate-B managed leg: fund -> deploy (no-flag default backend package +
// zkir keys over the direct IrSource) -> SET 7 +proof -> SET 42 +proof,
// with indexer readbacks. One fresh devnet shared with the managed leg.
import { execSync } from 'node:child_process';
import { mkdirSync, appendFileSync, readFileSync, writeFileSync } from 'node:fs';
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
import {
  counterBundle,
  deployCounter,
  makeProviders,
  readCounter,
  sha,
} from './counter.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
mkdirSync(EVIDIR, { recursive: true });
const EVIDENCE = path.join(EVIDIR, 'gateb-managed-run.jsonl');
const ZKDIR = path.resolve(HERE, '..', '..', 'managed-zkconfig');
const PROOF_SERVER_CONTAINER = 'gateb-proof-server';
const FIRST_VALUE = 7n;
const SECOND_VALUE = 42n;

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
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const serverCounts = () => {
  const n = (p) =>
    execSync(`docker logs ${PROOF_SERVER_CONTAINER} 2>&1 | grep -c "Starting to process request for ${p}" || true`)
      .toString()
      .trim();
  return { check: n('/check'), prove: n('/prove') };
};

const feesOf = (pub) => {
  const keys = Object.keys(pub ?? {});
  const picked = {};
  for (const k of keys) {
    if (/fee|cost|price|charged/i.test(k)) {
      const v = pub[k];
      picked[k] = typeof v === 'bigint' ? v.toString() : JSON.stringify(v)?.slice(0, 200);
    }
  }
  return { publicKeys: keys, ...(Object.keys(picked).length > 0 ? { fees: picked } : { feesAvailable: false }) };
};

const main = async () => {
  const t0 = Date.now();
  ev('gateb-managed-input', {
    zkDir: ZKDIR,
    bzkir: { set_counter: sha(readFileSync(path.join(ZKDIR, 'zkir', 'set_counter.bzkir'))) },
    prover: { set_counter: sha(readFileSync(path.join(ZKDIR, 'keys', 'set_counter.prover'))) },
    verifier: { set_counter: sha(readFileSync(path.join(ZKDIR, 'keys', 'set_counter.verifier'))) },
  });

  const proofRows = [];
  const proofSink = (row) => {
    const tag = String(row.keyLocation ?? 'unknown').replace(/[^a-z0-9_-]+/gi, '_');
    const { preimageOut, resultOut, ...logged } = row;
    proofRows.push(logged);
    if (row.op === 'prove' && tag === 'set_counter') {
      writeFileSync(path.join(EVIDIR, `gateb-managed-${tag}-${proofRows.length}.prove.bin`), resultOut);
      writeFileSync(path.join(EVIDIR, `gateb-managed-${tag}-${proofRows.length}.preimage.bin`), preimageOut);
    }
    ev(`proof-${row.op}`, logged);
  };

  // --- master wallet (genesis funds) ---
  const master = await buildWallet(CONFIG, CONFIG.masterSeed);
  await waitForSync(master.wallet);
  const mb = await balances(master.wallet);
  ev('master-synced', { night: str(mb.unshielded + mb.shielded), dust: str(mb.dust) });
  assert(mb.unshielded + mb.shielded > 0n, 'master wallet has genesis NIGHT', mb);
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
  await sleep(15000);
  await registerDustWithRetry(test, 'test');

  // --- deploy ---
  const providers = makeProviders(CONFIG, test, ZKDIR, `gateb-managed-store-${Date.now()}`, proofSink);
  const bundle = counterBundle(ZKDIR);
  let deployed = null;
  for (let attempt = 1; ; attempt++) {
    try {
      const db = await balances(test.wallet);
      ev('deploy-dust-balance', { attempt, dust: str(db.dust) });
      deployed = await deployCounter(providers, bundle);
      ev('deploy-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('deploy-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const { contractAddress } = deployed.deployTxData.public;
  ev('deploy', {
    contractAddress,
    txId: deployed.deployTxData.public.txId,
    blockHeight: str(deployed.deployTxData.public.blockHeight),
    status: deployed.deployTxData.public.status,
    feeSurface: feesOf(deployed.deployTxData.public),
  });
  assert(deployed.deployTxData.public.status === 'SucceedEntirely', 'deploy confirms', {
    status: deployed.deployTxData.public.status,
  });

  // --- readback: initial cell ---
  const s0 = await readCounter(providers, contractAddress);
  ev('readback-initial', s0);
  assert(s0.counter === '0', 'initial counter 0', s0);

  // --- VK compare (deploy-side + indexer-side vs package) ---
  const vkOf = (contractState, id) => {
    const op = contractState.operation(id);
    if (!op || op.verifierKey == null) throw new Error(`no embedded VK for ${id}`);
    return Buffer.from(op.verifierKey);
  };
  const st0 = await providers.publicDataProvider.queryContractState(contractAddress);
  const want = readFileSync(path.join(ZKDIR, 'keys', 'set_counter.verifier'));
  const vkCompare = {
    set_counter: {
      layoutSha: sha(want),
      deploySideSha: sha(vkOf(deployed.deployTxData.public.initialContractState, 'set_counter')),
      indexerSideSha: sha(vkOf(st0, 'set_counter')),
    },
  };
  vkCompare.set_counter.deployMatch = vkCompare.set_counter.deploySideSha === vkCompare.set_counter.layoutSha;
  vkCompare.set_counter.indexerMatch = vkCompare.set_counter.indexerSideSha === vkCompare.set_counter.layoutSha;
  ev('vk-compare', vkCompare);
  assert(vkCompare.set_counter.deployMatch, 'deploy-side VK matches package', vkCompare);
  assert(vkCompare.set_counter.indexerMatch, 'indexer-side VK matches package', vkCompare);

  // --- SET first value ---
  const cntBeforeFirst = serverCounts();
  let tx1 = null;
  for (let attempt = 1; ; attempt++) {
    try {
      tx1 = await deployed.callTx.set_counter(FIRST_VALUE);
      ev('set-first-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('set-first-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const proves1 = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'set_counter');
  ev('set-first-tx', {
    txId: tx1.public.txId,
    blockHeight: str(tx1.public.blockHeight),
    status: tx1.public.status,
    feeSurface: feesOf(tx1.public),
    serverCounts: { before: cntBeforeFirst, after: serverCounts() },
    setCounterProves: proves1.length,
    proofSha: proves1[proves1.length - 1]?.resultSha ?? null,
    proofBytes: proves1[proves1.length - 1]?.resultBytes ?? null,
  });
  assert(tx1.public.status === 'SucceedEntirely', 'first set confirms', { status: tx1.public.status });
  assert(proves1.length >= 1, 'first set produced a real set_counter proof', { proves1: proves1.length });
  const s1 = await readCounter(providers, contractAddress);
  ev('readback-first', s1);
  assert(s1.counter === FIRST_VALUE.toString(), 'counter equals first value', s1);

  // --- SET second value ---
  const cntBeforeSecond = serverCounts();
  let tx2 = null;
  for (let attempt = 1; ; attempt++) {
    try {
      tx2 = await deployed.callTx.set_counter(SECOND_VALUE);
      ev('set-second-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('set-second-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const proves2 = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'set_counter');
  ev('set-second-tx', {
    txId: tx2.public.txId,
    blockHeight: str(tx2.public.blockHeight),
    status: tx2.public.status,
    feeSurface: feesOf(tx2.public),
    serverCounts: { before: cntBeforeSecond, after: serverCounts() },
    setCounterProvesTotal: proves2.length,
    proofSha: proves2[proves2.length - 1]?.resultSha ?? null,
    proofBytes: proves2[proves2.length - 1]?.resultBytes ?? null,
  });
  assert(tx2.public.status === 'SucceedEntirely', 'second set confirms', { status: tx2.public.status });
  assert(proves2.length >= 2, 'second set produced a real set_counter proof', { proves2: proves2.length });
  const s2 = await readCounter(providers, contractAddress);
  ev('readback-second', s2);
  assert(s2.counter === SECOND_VALUE.toString(), 'counter equals second value', s2);

  ev('done', { elapsedMs: Date.now() - t0 });
  await test.wallet.stop();
  await master.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('GATEB-MANAGED FAILED:', e);
  process.exit(1);
});
