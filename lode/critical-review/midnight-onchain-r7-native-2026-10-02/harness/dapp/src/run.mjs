// LANE 3: R7 512-unrolled loop on PREPROD via the native direct route.
// Deploy PROBE-DYN-UNTIL -> call run(3) (expect transcript return 4) ->
// trap run(1000) (expect client-side PERFORM-UNTIL-UNROLL-LIMIT, zero
// server contact). Stateless circuit: return-value readback from the
// finalized tx transcript instead of ledger state.
import { execSync } from 'node:child_process';
import { existsSync, mkdirSync, appendFileSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SPIKE_SRC = '/Users/angerman/Projects/zw3rk/cabol/build/midnight-testnet-spike/dapp/src';
const { CONFIG, loadMasterSeed } = await import(path.join(SPIKE_SRC, 'config.mjs'));
const { balances, buildWallet, waitForUnshieldedAndDust, waitForSpendableDust } = await import(
  path.join(SPIKE_SRC, 'wallet.mjs')
);
import { countBigint, deployR7, makeProviders, readDeployed, runBundle, sha } from './r7.mjs';

const EVIDIR = path.resolve(HERE, '..', '..', 'evidence');
mkdirSync(EVIDIR, { recursive: true });
const EVIDENCE = path.join(EVIDIR, 'r7-run.jsonl');
const ZKDIR = path.resolve(HERE, '..', '..', 'zkconfig');
const PROOF_SERVER_CONTAINER = 'midnight-testnet-proof-server';
const LIMIT = 3n;
const TRAP_LIMIT = 1000n;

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
const jstr = (v) => JSON.stringify(v, (k, x) => (typeof x === 'bigint' ? `bigint:${x.toString()}` : x));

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
  ev('r7-input', {
    zkDir: ZKDIR,
    bzkir: { run: sha(readFileSync(path.join(ZKDIR, 'zkir', 'run.bzkir'))) },
    prover: { run: sha(readFileSync(path.join(ZKDIR, 'keys', 'run.prover'))) },
    verifier: { run: sha(readFileSync(path.join(ZKDIR, 'keys', 'run.verifier'))) },
  });

  const proofRows = [];
  const proofSink = (row) => {
    const tag = String(row.keyLocation ?? 'unknown').replace(/[^a-z0-9_-]+/gi, '_');
    const { preimageOut, resultOut, ...logged } = row;
    proofRows.push(logged);
    if (row.op === 'prove' && tag === 'run') {
      writeFileSync(path.join(EVIDIR, `r7-${tag}-${proofRows.length}.prove.bin`), resultOut);
      writeFileSync(path.join(EVIDIR, `r7-${tag}-${proofRows.length}.preimage.bin`), preimageOut);
    }
    ev(`proof-${row.op}`, logged);
  };

  // --- wallet (G5 recipe: restored sync state, read-only until submit) ---
  const statedir = '/Users/angerman/Projects/zw3rk/cabol/build/midnight-testnet-spike/secrets/sync-state';
  const restored = {};
  for (const k of ['shielded', 'dust']) {
    const f = path.join(statedir, `${k}.json`);
    if (existsSync(f)) restored[k] = readFileSync(f, 'utf8');
  }
  const test = await buildWallet(CONFIG, loadMasterSeed(), restored);
  await waitForUnshieldedAndDust(test.wallet, 1800_000);
  const tb0 = await balances(test.wallet);
  ev('wallet-synced', {
    addr: test.keystore.getBech32Address().asString(),
    night: str(tb0.unshielded + tb0.shielded),
    dust: str(tb0.dust),
  });
  assert(tb0.unshielded + tb0.shielded > 0n, 'wallet funded', tb0);
  await waitForSpendableDust(test.wallet, 600_000);

  // --- deploy ---
  const providers = makeProviders(CONFIG, test, ZKDIR, `r7-preprod-store-${Date.now()}`, proofSink);
  const bundle = runBundle(ZKDIR);
  let deployed = null;
  for (let attempt = 1; ; attempt++) {
    try {
      const db = await balances(test.wallet);
      ev('deploy-dust-balance', { attempt, dust: str(db.dust) });
      deployed = await deployR7(providers, bundle);
      ev('deploy-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('deploy-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds|SubmissionError|submission error/i.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(60000);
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

  // --- indexer presence + VK compare ---
  const st0 = await providers.publicDataProvider.queryContractState(contractAddress);
  ev('readback-deployed', st0 == null ? null : { present: true });
  assert(st0 != null, 'contract visible on indexer', { contractAddress });
  const vkOf = (contractState, id) => {
    const op = contractState.operation(id);
    if (!op || op.verifierKey == null) throw new Error(`no embedded VK for ${id}`);
    return Buffer.from(op.verifierKey);
  };
  const want = readFileSync(path.join(ZKDIR, 'keys', 'run.verifier'));
  const vkCompare = {
    run: {
      layoutSha: sha(want),
      deploySideSha: sha(vkOf(deployed.deployTxData.public.initialContractState, 'run')),
      indexerSideSha: sha(vkOf(st0, 'run')),
    },
  };
  vkCompare.run.deployMatch = vkCompare.run.deploySideSha === vkCompare.run.layoutSha;
  vkCompare.run.indexerMatch = vkCompare.run.indexerSideSha === vkCompare.run.layoutSha;
  ev('vk-compare', vkCompare);
  assert(vkCompare.run.deployMatch, 'deploy-side VK matches', vkCompare);
  assert(vkCompare.run.indexerMatch, 'indexer-side VK matches', vkCompare);

  // --- call run(3), expect return 4 in the transcript ---
  const cntBefore = serverCounts();
  let tx1 = null;
  for (let attempt = 1; ; attempt++) {
    try {
      tx1 = await deployed.callTx.run(LIMIT);
      ev('call-attempt', { attempt, ok: true });
      break;
    } catch (e) {
      ev('call-attempt', { attempt, ok: false, error: String(e?.message ?? e).slice(0, 300) });
      if (!/InsufficientFunds|SubmissionError|submission error/i.test(String(e?.message ?? e)) || attempt >= 6) throw e;
      await sleep(60000);
    }
  }
  const proves1 = proofRows.filter((r) => r.op === 'prove' && r.keyLocation === 'run');
  const transcriptJson = jstr(tx1.publicTranscript);
  writeFileSync(path.join(EVIDIR, 'r7-call-transcript.json'), transcriptJson);
  const retCount = countBigint(tx1.publicTranscript, LIMIT + 1n);
  ev('call-tx', {
    txId: tx1.public.txId,
    blockHeight: str(tx1.public.blockHeight),
    status: tx1.public.status,
    feeSurface: feesOf(tx1.public),
    serverCounts: { before: cntBefore, after: serverCounts() },
    runProves: proves1.length,
    proofSha: proves1[proves1.length - 1]?.resultSha ?? null,
    proofBytes: proves1[proves1.length - 1]?.resultBytes ?? null,
    transcriptOps: tx1.publicTranscript?.length ?? null,
    transcriptBytes: transcriptJson.length,
    returnMatches: retCount,
  });
  assert(tx1.public.status === 'SucceedEntirely', 'call confirms', { status: tx1.public.status });
  assert(proves1.length >= 1, 'call produced a real run proof', { runProves: proves1.length });
  assert(retCount >= 1, `transcript carries return ${LIMIT + 1n}`, { returnMatches: retCount });

  // --- trap: run(1000) must fail client-side, zero server contact ---
  const cntBeforeTrap = serverCounts();
  let trapErr = null;
  try {
    await deployed.callTx.run(TRAP_LIMIT);
  } catch (e) {
    trapErr = String(e?.message ?? e);
  }
  const cntAfterTrap = serverCounts();
  ev('trap', {
    limit: str(TRAP_LIMIT),
    threw: trapErr != null,
    error: trapErr?.slice(0, 300) ?? null,
    serverCounts: { before: cntBeforeTrap, after: cntAfterTrap },
  });
  assert(trapErr != null && /PERFORM-UNTIL-UNROLL-LIMIT/.test(trapErr), 'trap throws UNROLL-LIMIT', {
    trapErr: trapErr?.slice(0, 200),
  });
  assert(
    cntAfterTrap.check === cntBeforeTrap.check && cntAfterTrap.prove === cntBeforeTrap.prove,
    'trap made zero server contact',
    { before: cntBeforeTrap, after: cntAfterTrap },
  );

  // --- dust after (upper-bound honesty note per G5) ---
  const tb1 = await balances(test.wallet);
  ev('done', { elapsedMs: Date.now() - t0, dustAfter: str(tb1.dust), dustBefore: str(tb0.dust) });
  await test.wallet.stop();
  setTimeout(() => process.exit(0), 2000).unref();
};

main().catch((e) => {
  console.error('R7-PREPROD FAILED:', e);
  process.exit(1);
});
