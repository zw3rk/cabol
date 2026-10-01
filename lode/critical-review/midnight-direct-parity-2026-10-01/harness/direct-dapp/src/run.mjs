// G4 full cycle: deploy (layout-v2 VKs, Lane E executor) -> POST+proof ->
// BB-POST-001 negative (zero server contact) -> CLEAR+proof, all on devnet
// with indexer readbacks. Compactc-free: Contract class is the Lane E
// executor over CABOL exec-IR; keys/IR are Lane S layout-v2.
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
  AUTHOR_SECRET_HEX,
  PRIVATE_STATE_ID,
  boardBundle,
  deployBoard,
  fromBytes64,
  initialPrivateState,
  loadBoard,
  makeProviders,
  sha,
  toBytes64,
} from './board.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
mkdirSync(EVIDIR, { recursive: true });
const EVIDENCE = path.join(EVIDIR, 'parity-direct-run.jsonl');
// Backend-emitted package (Lane X), absolute so the run is cwd-independent.
const ZKDIR = path.resolve(HERE, '..', '..', 'direct-pkg');
const PROOF_SERVER_CONTAINER = 'parity-proof-server';
const POST_PAYLOAD = 'HELLO PARITY';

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

// Proof-server request counters (docker log lines). grep -c exits 1 on zero
// matches, hence || true.
const serverCounts = () => {
  const n = (p) =>
    execSync(`docker logs ${PROOF_SERVER_CONTAINER} 2>&1 | grep -c "Starting to process request for ${p}" || true`)
      .toString()
      .trim();
  return { check: n('/check'), prove: n('/prove') };
};

// Fee/cost surface probe (equivalence basis row 5): pick any fee-like
// fields the SDK exposes; otherwise record honestly as not-available.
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
  const { E, execIrSha, contractInfo } = loadBoard(ZKDIR);
  ev('parity-direct-input', {
    zkDir: ZKDIR,
    compiler: contractInfo.compiler,
    entrypointDigest: contractInfo.entrypointDigestSha256,
    execIrSha,
    bzkir: {
      clear_message: sha(readFileSync(path.join(ZKDIR, 'zkir', 'clear_message.bzkir'))),
      post_message: sha(readFileSync(path.join(ZKDIR, 'zkir', 'post_message.bzkir'))),
    },
    prover: {
      clear_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'clear_message.prover'))),
      post_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'post_message.prover'))),
    },
    verifier: {
      clear_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'clear_message.verifier'))),
      post_message: sha(readFileSync(path.join(ZKDIR, 'keys', 'post_message.verifier'))),
    },
  });

  // Proof capture sink: persist per-circuit raw bytes + digests.
  const proofRows = [];
  const proofSink = (row) => {
    const tag = String(row.keyLocation ?? 'unknown').replace(/[^a-z0-9_-]+/gi, '_');
    const { preimageOut, resultOut, ...logged } = row;
    proofRows.push(logged);
    if (row.op === 'prove' && (tag === 'post_message' || tag === 'clear_message')) {
      writeFileSync(path.join(EVIDIR, `parity-direct-${tag}.prove.bin`), resultOut);
      writeFileSync(path.join(EVIDIR, `parity-direct-${tag}.preimage.bin`), preimageOut);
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

  // --- deploy (Lane E executor + layout-v2 VKs) ---
  const providers = makeProviders(CONFIG, test, ZKDIR, `parity-direct-store-${Date.now()}`, proofSink);
  const bundle = boardBundle(E, ZKDIR);
  // Dust accrues over time; a starved balance fails BEFORE submit, so
  // retrying deploy is safe (each attempt makes a fresh contract).
  let deployed = null;
  for (let attempt = 1; ; attempt++) {
    try {
      const db = await balances(test.wallet);
      ev('deploy-dust-balance', { attempt, dust: str(db.dust) });
      deployed = await deployBoard(providers, bundle);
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

  const readBoard = async () => {
    const st = await providers.publicDataProvider.queryContractState(contractAddress);
    assert(st != null, 'indexer returns contract state', { contractAddress });
    const board = E.ledger(st.data);
    return {
      board_status: board.board_status.toString(),
      current_message: fromBytes64(board.current_message),
      current_message_raw: Buffer.from(board.current_message).toString('hex'),
      author_public_key: Buffer.from(board.author_public_key).toString('hex'),
    };
  };

  // --- readback: initial cells ---
  const s0 = await readBoard();
  ev('readback-initial', s0);
  assert(s0.board_status === '0', 'initial status 0', s0);
  assert(s0.current_message === '', 'initial message empty', s0);
  assert(s0.author_public_key === '00'.repeat(32), 'initial author key zeroed', s0);

  // --- VK compare (deploy-side + indexer-side vs package keys) ---
  const vkOf = (contractState, id) => {
    const op = contractState.operation(id);
    if (!op || op.verifierKey == null) throw new Error(`no embedded VK for ${id}`);
    return Buffer.from(op.verifierKey);
  };
  const st0 = await providers.publicDataProvider.queryContractState(contractAddress);
  const vkCompare = {};
  for (const id of ['clear_message', 'post_message']) {
    const want = readFileSync(path.join(ZKDIR, 'keys', `${id}.verifier`));
    const fromDeploy = vkOf(deployed.deployTxData.public.initialContractState, id);
    const fromIndexer = vkOf(st0, id);
    vkCompare[id] = {
      layoutSha: sha(want),
      deploySideSha: sha(fromDeploy),
      indexerSideSha: sha(fromIndexer),
      deployMatch: sha(fromDeploy) === sha(want),
      indexerMatch: sha(fromIndexer) === sha(want),
    };
  }
  // commit is a pure circuit, not a contract operation: no on-chain VK.
  // (Per-circuit commit proof evidence lives in the Lane S dossier.)
  vkCompare.commit = { note: 'not a contract operation; no embedded VK on-chain (N/A)' };
  ev('vk-compare', vkCompare);
  for (const [id, c] of Object.entries(vkCompare)) {
    if (id === 'commit') continue;
    assert(c.deployMatch, `deploy-side VK matches package keys for ${id}`, c);
    assert(c.indexerMatch, `indexer-side VK matches package keys for ${id}`, c);
  }

  // --- POST positive ---
  const cntBeforePost = serverCounts();
  let postTx = null;
  for (let attempt = 1; ; attempt++) {
    try {
      postTx = await deployed.callTx.post_message(toBytes64(POST_PAYLOAD));
      ev('post-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('post-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const postProofs = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'post_message');
  ev('post-tx', {
    txId: postTx.public.txId,
    blockHeight: str(postTx.public.blockHeight),
    status: postTx.public.status,
    serverCounts: { before: cntBeforePost, after: serverCounts() },
    postMessageProves: postProofs.length,
    postProofSha: postProofs[0]?.resultSha ?? null,
    postProofBytes: postProofs[0]?.resultBytes ?? null,
    feeSurface: feesOf(postTx.public),
  });
  assert(postTx.public.status === 'SucceedEntirely', 'post confirms', { status: postTx.public.status });
  assert(postProofs.length >= 1, 'post produced a real post_message proof', { postProofs: postProofs.length });
  const s1 = await readBoard();
  ev('readback-post', s1);
  assert(s1.board_status === '1', 'status 1 after post', s1);
  assert(s1.current_message === POST_PAYLOAD, 'payload round-trips', s1);
  assert(s1.author_public_key !== '00'.repeat(32), 'author key derived and nonzero', s1);

  // --- BB-POST-001 negative (must short-circuit client-side) ---
  const cntBeforeNeg = serverCounts();
  let negErr = null;
  try {
    await deployed.callTx.post_message(toBytes64('SECOND POST'));
  } catch (e) {
    negErr = { name: e?.constructor?.name, message: String(e?.message ?? e).slice(0, 500) };
  }
  const cntAfterNeg = serverCounts();
  ev('negative-post', {
    failed: negErr !== null,
    error: negErr,
    serverCounts: { before: cntBeforeNeg, after: cntAfterNeg },
  });
  assert(negErr !== null, 'second post while occupied must fail', {});
  assert(/BB-POST-001/.test(negErr.message ?? ''), 'negative fails with BB-POST-001', negErr);
  assert(
    cntBeforeNeg.check === cntAfterNeg.check && cntBeforeNeg.prove === cntAfterNeg.prove,
    'negative makes zero proof-server contact',
    { before: cntBeforeNeg, after: cntAfterNeg },
  );
  const s1b = await readBoard();
  ev('readback-after-negative', s1b);
  assert(
    s1b.board_status === '1' && s1b.current_message === POST_PAYLOAD,
    'state unchanged by failed post',
    s1b,
  );

  // --- CLEAR ---
  const cntBeforeClear = serverCounts();
  let clearTx = null;
  for (let attempt = 1; ; attempt++) {
    try {
      clearTx = await deployed.callTx.clear_message();
      ev('clear-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('clear-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds/.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(30000);
    }
  }
  const clearProofs = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'clear_message');
  ev('clear-tx', {
    txId: clearTx.public.txId,
    blockHeight: str(clearTx.public.blockHeight),
    status: clearTx.public.status,
    serverCounts: { before: cntBeforeClear, after: serverCounts() },
    clearMessageProves: clearProofs.length,
    clearProofSha: clearProofs[0]?.resultSha ?? null,
    clearProofBytes: clearProofs[0]?.resultBytes ?? null,
    feeSurface: feesOf(clearTx.public),
  });
  assert(clearTx.public.status === 'SucceedEntirely', 'clear confirms', { status: clearTx.public.status });
  assert(clearProofs.length >= 1, 'clear produced a real clear_message proof', {
    clearProofs: clearProofs.length,
  });
  const s2 = await readBoard();
  ev('readback-clear', s2);
  assert(s2.board_status === '0', 'status 0 after clear', s2);
  assert(s2.current_message === '', 'message empty after clear', s2);
  assert(s2.author_public_key === '00'.repeat(32), 'author key zeroed after clear', s2);

  ev('done', { elapsedMs: Date.now() - t0, proofOps: proofRows.length });
  await master.wallet.stop();
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('PARITY-DIRECT FAILED:', e);
  try {
    ev('fatal', { message: String(e?.stack ?? e).slice(0, 2000) });
  } catch {}
  process.exit(1);
});
