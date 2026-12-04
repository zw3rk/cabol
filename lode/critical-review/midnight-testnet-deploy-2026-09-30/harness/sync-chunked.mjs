// CHUNKED SYNC: full preprod replay OOMs in one process (8GB+). Sync in
// bounded chunks, persisting shielded+dust wallet state between chunks
// (same serialize/restore mechanism production wallets use).
// States live in secrets/sync-state/ (sensitive-adjacent: no secret keys,
// but wallet contents — never copied to the dossier).
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as Rx from 'rxjs';
import { CONFIG, loadMasterSeed } from './config.mjs';
import { buildWallet } from './wallet.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const STATEDIR = path.resolve(HERE, '..', '..', 'secrets', 'sync-state');
mkdirSync(STATEDIR, { recursive: true, mode: 0o700 });

const CHUNK_MS = Number(process.env.SYNC_CHUNK_MS ?? 8 * 60 * 1000);
const MAX_CHUNKS = Number(process.env.SYNC_MAX_CHUNKS ?? 40);

const complete = (p) =>
  !!p && typeof p === 'object' && typeof p.isStrictlyComplete === 'function'
    ? p.isStrictlyComplete.call(p)
    : false;

const fmt = (p) =>
  p == null
    ? 'none'
    : `applied=${p.appliedIndex} relIdx=${p.highestRelevantWalletIndex} conn=${p.isConnected}`;

const loadStates = () => {
  const out = {};
  for (const k of ['shielded', 'dust']) {
    const f = path.join(STATEDIR, `${k}.json`);
    if (existsSync(f)) out[k] = readFileSync(f, 'utf8');
  }
  return out;
};

const main = async () => {
  const seed = loadMasterSeed();
  for (let chunk = 1; chunk <= MAX_CHUNKS; chunk++) {
    const restored = loadStates();
    const t0 = Date.now();
    console.log(
      `--- chunk ${chunk}/${MAX_CHUNKS} (restored: ${Object.keys(restored).join(',') || 'none'}) ---`,
    );
    const ctx = await buildWallet(CONFIG, seed, restored);
    let last = null;
    const sub = ctx.wallet
      .state()
      .pipe(Rx.throttleTime(30000))
      .subscribe((s) => {
        last = s;
        const mem = Math.round(process.memoryUsage().heapUsed / 1024 / 1024);
        console.log(
          `chunk${chunk}@${Math.round((Date.now() - t0) / 1000)}s heap=${mem}MB shielded[${fmt(s.shielded.state.progress)}] unshielded=${complete(s.unshielded.progress)} dust[${fmt(s.dust.state.progress)}]`,
        );
      });
    // NOTE: shielded completion intentionally NOT gated (see EVIDENCE.md
    // §4 decision: frozen at real tip 1575204 with zero coins; our flow
    // uses unshielded + dust only). Shielded keeps syncing in background
    // in case new zswap activity unsticks completion.
    const done = await Rx.firstValueFrom(
      Rx.merge(
        ctx.wallet.state().pipe(
          Rx.filter((s) => complete(s.unshielded.progress) && complete(s.dust.state.progress)),
          Rx.map(() => true),
        ),
        Rx.timer(CHUNK_MS).pipe(Rx.map(() => false)),
      ),
    );
    sub.unsubscribe();
    // Persist partial (or final) states before stopping.
    const [sh, du] = await Promise.all([
      ctx.wallet.shielded.serializeState(),
      ctx.wallet.dust.serializeState(),
    ]);
    writeFileSync(path.join(STATEDIR, 'shielded.json'), sh, { mode: 0o600 });
    writeFileSync(path.join(STATEDIR, 'dust.json'), du, { mode: 0o600 });
    console.log(
      `chunk ${chunk} serialized: shielded=${Math.round(sh.length / 1024)}KB dust=${Math.round(du.length / 1024)}KB complete=${done}`,
    );
    await ctx.wallet.stop();
    if (done) {
      console.log(`SYNC COMPLETE after ${chunk} chunk(s)`);
      console.log(`UNSHIELDED_ADDRESS=${ctx.keystore.getBech32Address().asString()}`);
      setTimeout(() => process.exit(0), 2000).unref();
      return;
    }
  }
  console.error(`NOT COMPLETE after ${MAX_CHUNKS} chunks`);
  process.exit(1);
};

const fmtErr = (e) => {
  if (e == null) return String(e);
  const seen = new Set();
  try {
    return JSON.stringify(
      e,
      (k, v) => {
        if (typeof v === 'bigint') return `${v}n`;
        if (typeof v === 'object' && v !== null) {
          if (seen.has(v)) return '[cycle]';
          seen.add(v);
        }
        return v;
      },
      1,
    ).slice(0, 2000);
  } catch {
    return String(e?.stack ?? e?.message ?? e).slice(0, 2000);
  }
};

main().catch((e) => {
  console.error('CHUNKED SYNC FAILED:', fmtErr(e));
  process.exit(1);
});

// Surface otherwise-swallowed wallet stream errors with structure.
process.on('unhandledRejection', (e) => console.error('UNHANDLED:', fmtErr(e)));
