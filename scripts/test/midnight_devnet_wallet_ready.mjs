// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Bounded devnet-only SDK genesis NIGHT -> DUST readiness helper.
//
// Uses the installed pinned runtime SDK and established HD derivation only;
// no cryptography is authored here. The flow mirrors production
// `runtime/midnight/wallet.mjs` (WalletFacade 3.0.0, HD roles Zswap /
// NightExternal / Dust) and the historical G4 harness
// `lode/critical-review/midnight-direct-fullcycle-2026-10-01/harness/wallet.mjs`
// (sync wait, unshielded NIGHT + spendable DUST observation,
// `registerNightUtxosForDustGeneration` + sign/finalize/submit + dust wait).
//
// Safety order: profile network (devnet only, SDK `undeployed`) and loopback
// endpoints are validated BEFORE any seed read or signing. Preprod/mainnet or
// non-loopback endpoints refuse with INPUT and never touch secrets. Seed bytes,
// keys, witness preimages and raw SDK errors never reach stdout, the report,
// or logs; failures map to fixed safe classes. Balances are reported only when
// actually read; an unread balance is `null` with `ok: false`, never a fake 0.
//
// Registration of existing unregistered genesis NIGHT UTXOs for DUST happens
// ONLY with `--register`. No fund transfer is performed: the product driver
// can use the same genesis wallet once DUST is ready.
//
// This helper performs no product map cycle and claims none.
//
// Usage:
//   node scripts/test/midnight_devnet_wallet_ready.mjs \
//     --runtime-root /absolute/nix-midnight-runtime-package-output \
//     --profile /absolute/private/devnet.json \
//     --private-dir /absolute/private/fresh-devnet-wallet \
//     --report /absolute/private/fresh-devnet-wallet/readiness.json \
//     [--register] [--sync-seconds 600] [--dust-seconds 180]
//
// --runtime-root is the Nix midnight-runtime PACKAGE OUTPUT directory, i.e.
// the directory CONTAINING `share/cabol/midnight/` (loader, wallet, config).
// It is NOT the `.../share/cabol/midnight` subdirectory itself (that spelling
// belongs to a different `MIDNIGHT_RUNTIME_ROOT` convention in USAGE.md).
// --private-dir must be new or empty: a pre-existing non-empty directory
// refuses, so reruns take a fresh private dir. The report lands inside it.
import { constants, openSync, closeSync, writeSync, lstatSync, statSync, realpathSync, readdirSync } from 'node:fs';
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { isAbsolute, join, dirname, basename, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { registerHooks } from 'node:module';

const FORMAT = 'cabol-devnet-wallet-readiness';
const VERSION = 1;

/** Fixed safe failure classes. Raw SDK messages, causes and URLs never leave. */
const CLASSES = Object.freeze({
  INPUT: 'MIDNIGHT-PRODUCT-INPUT',
  ENVIRONMENT: 'MIDNIGHT-PRODUCT-ENVIRONMENT',
  PENDING: 'MIDNIGHT-PRODUCT-PENDING',
});

/**
 * Overall bounded lifetime for standalone runs (outer workflow bound still
 * applies). Sync + dust waits plus a fixed 180 s allowance for init/start/
 * register/finalize/submit/stop. Exported only as a focused test seam; the
 * CLI surface is unchanged.
 */
export function computeOverallMs({ syncSeconds, dustSeconds }) {
  return Math.min((syncSeconds + dustSeconds + 180) * 1000, 2147483647);
}

/**
 * Bound a real hanging dependency: race any promise against a fixed
 * deadline. Rejects with `Error(errorMessage)` (`'pending'`,
 * `'environment'`, or `'aborted'`) so callers keep fixed safe classes and
 * never forward SDK text. Exported only as a focused test seam.
 */
export function withTimeout(promise, ms, errorMessage = 'pending') {
  if (!Number.isSafeInteger(ms) || ms < 1) throw new Error('usage');
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(errorMessage)), Math.min(ms, 2147483647));
  });
  return Promise.race([Promise.resolve(promise), timeout]).finally(() => clearTimeout(timer));
}

/** Throw `'aborted'` when a signal arrived. Checked BEFORE any signing or submission. */
export function assertNotAborted({ signalAborted, signal }) {
  if (signalAborted || signal?.aborted) throw new Error('aborted');
}

/**
 * READY requires actually observed positive balances: synced, NIGHT sum > 0,
 * spendable dustBalance > 0n AND at least one dust coin. A zero balance or
 * zero-coin state is never READY, even when sync completed.
 */
export function isReady({ synced, nightUnshielded, nightShielded, dustCoins, dustBalance, signalAborted }) {
  if (!synced || signalAborted) return false;
  if (!Number.isSafeInteger(dustCoins) || dustCoins < 1) return false;
  let night, dust;
  try {
    night = BigInt(nightUnshielded) + BigInt(nightShielded);
    dust = BigInt(dustBalance);
  } catch {
    return false;
  }
  return night > 0n && dust > 0n;
}

/**
 * Apply a report-file write failure AFTER the outcome is known. A lost report
 * file never stays READY: flip ok false and demote READY to ENVIRONMENT so
 * stdout and the exit code agree. No raw error is recorded or returned.
 */
export function applyReportWriteFailure(report) {
  report.ok = false;
  if (report.code === 'READY') report.code = CLASSES.ENVIRONMENT;
  return report.code === CLASSES.INPUT ? 2 : 1;
}

function parseArguments(args) {
  const options = { register: false, syncSeconds: 600, dustSeconds: 180 };
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === '--register') { options.register = true; continue; }
    const value = args[++i];
    if (value === undefined) throw new Error('usage');
    if (arg === '--runtime-root') options.runtimeRoot = value;
    else if (arg === '--profile') options.profilePath = value;
    else if (arg === '--private-dir') options.privateDir = value;
    else if (arg === '--report') options.reportPath = value;
    else if (arg === '--sync-seconds') options.syncSeconds = Number(value);
    else if (arg === '--dust-seconds') options.dustSeconds = Number(value);
    else throw new Error('usage');
  }
  if (!isAbsolute(options.runtimeRoot ?? '') || !isAbsolute(options.profilePath ?? '') ||
      !isAbsolute(options.privateDir ?? '') || !isAbsolute(options.reportPath ?? '') ||
      !Number.isSafeInteger(options.syncSeconds) || options.syncSeconds < 1 || options.syncSeconds > 1800 ||
      !Number.isSafeInteger(options.dustSeconds) || options.dustSeconds < 1 || options.dustSeconds > 1800)
    throw new Error('usage');
  const dir = resolve(options.privateDir), file = resolve(options.reportPath);
  if (file !== dir && !file.startsWith(dir + '/')) throw new Error('usage');
  return options;
}

/**
 * Reject directories inside any Git checkout without reading secrets.
 *
 * The old `git rev-parse --show-toplevel` probe ran with `cwd: dir`, so a
 * not-yet-created private dir made git fail (or succeed against an unrelated
 * cwd) and a `.git` ancestor could be missed. Instead, resolve the nearest
 * existing ancestor through realpath, reattach any not-yet-created tail, and
 * walk that real path and every ancestor for a `.git` entry before any mkdir.
 */
function rejectInsideCheckout(dir) {
  const abs = resolve(dir);
  let existing = abs;
  const missing = [];
  while (true) {
    try {
      statSync(existing);
      break;
    } catch {
      const parent = dirname(existing);
      if (parent === existing) throw new Error('usage');
      missing.unshift(basename(existing));
      existing = parent;
    }
  }
  let realBase;
  try {
    realBase = realpathSync(existing);
  } catch {
    throw new Error('usage');
  }
  let cursor = missing.length > 0 ? join(realBase, ...missing) : realBase;
  while (true) {
    let dotgit = false;
    try {
      statSync(join(cursor, '.git'));
      dotgit = true;
    } catch (error) {
      if (error instanceof Error && error.message === 'usage') throw error;
    }
    if (dotgit) throw new Error('usage');
    const parent = dirname(cursor);
    if (parent === cursor) return;
    cursor = parent;
  }
}

/**
 * Encode the SDK coin public key without double-encoding.
 *
 * The pinned ledger SDK types `CoinPublicKey` as a hex string
 * (`export type CoinPublicKey = string` in ledger-v8.d.ts), so
 * `Buffer.from(hexString).toString('hex')` would hex-encode the ASCII bytes
 * instead of the key. A string value is validated as exact hex and lowercased;
 * a byte array (older shape) is hex-encoded. Anything else is ENVIRONMENT.
 */
function encodeCoinPublicKey(value) {
  if (typeof value === 'string') {
    if (!/^(?:[a-fA-F0-9]{2})+$/.test(value)) throw new Error('environment');
    return value.toLowerCase();
  }
  if (value instanceof Uint8Array) return Buffer.from(value).toString('hex');
  throw new Error('environment');
}

/**
 * Extract the public NIGHT bech32 text from the pinned keystore identity.
 *
 * Pinned wallet-sdk-unshielded-wallet 2.1.0 types `getBech32Address()` as
 * `MidnightBech32m` (an object, never a bare string); the text comes from
 * `.asString()` (dist/KeyStore.js and the G4/R7 harnesses use the same
 * call). A genuine non-empty string passes through; anything else is
 * ENVIRONMENT. Exported only as a focused test seam.
 */
export function decodeBech32Address(value) {
  const text = typeof value === 'string' ? value
    : typeof value?.asString === 'function' ? value.asString()
    : null;
  if (typeof text !== 'string' || text.length === 0) throw new Error('environment');
  return text;
}

function assertPrivateFile(path, kind = 'usage') {
  let stat;
  try {
    stat = statSync(path);
  } catch {
    throw new Error(kind);
  }
  if (!stat.isFile() || (stat.mode & 0o077) !== 0) throw new Error(kind);
}

function isLoopback(hostname) {
  const host = hostname.toLowerCase().replace(/^\[(.*)\]$/, '$1');
  return host === 'localhost' || host === '127.0.0.1' || host === '::1';
}

/** Resolve bare SDK specifiers from the installed runtime, never NODE_PATH. */
function installedImporter(runtimeWalletURL) {
  const hook = registerHooks({ resolve(specifier, context, next) {
    if (context.parentURL === import.meta.url && !specifier.startsWith('.') && !specifier.startsWith('/') && !specifier.includes(':'))
      return next(specifier, { ...context, parentURL: runtimeWalletURL });
    return next(specifier, context);
  } });
  const importer = (specifier) => import(specifier);
  importer.close = () => hook.deregister();
  return importer;
}

const strictComplete = (progress) =>
  !!progress && typeof progress === 'object' && typeof progress.isStrictlyComplete === 'function'
    ? progress.isStrictlyComplete.call(progress) : false;

async function main(args) {
  // Isolate raw SDK logging from the fixed public report. No diagnostic
  // strings, wallet state, seed, key, or error text is intercepted or kept.
  const output = process.stdout.write.bind(process.stdout);
  for (const stream of [process.stdout, process.stderr])
    stream.write = (_chunk, encoding, callback) => { (typeof encoding === 'function' ? encoding : callback)?.(); return true; };
  for (const key of ['log', 'info', 'warn', 'error', 'debug', 'dir', 'trace']) console[key] = () => {};
  const report = { format: FORMAT, version: VERSION, ok: false, code: CLASSES.ENVIRONMENT,
    networkId: null, coinPublicKeyHex: null, nightAddressBech32: null,
    nightUnshielded: null, nightShielded: null,
    dustBalance: null, dustCoins: null, synced: false, registered: 0, registerTxId: null,
    needsRegistration: null };
  let exitCode = 1, importer, wallet, signalAborted = false, reportFile = null;
  let overallTimer = null, forceTimer = null;
  const controller = new AbortController();
  const abort = () => { signalAborted = true; try { controller.abort(); } catch {} };
  process.once('SIGTERM', abort); process.once('SIGINT', abort);
  try {
    const options = parseArguments(args);
    // Explicit overall bounded lifetime: soft abort plus a hard forced exit
    // so a hung SDK await cannot outlive the standalone claim. The outer
    // workflow bound still applies when root runs this helper.
    const overallMs = computeOverallMs(options);
    overallTimer = setTimeout(() => {
      signalAborted = true;
      try { controller.abort(); } catch {}
    }, overallMs);
    forceTimer = setTimeout(() => process.exit(1), Math.min(overallMs + 10000, 2147483647));
    // The report path stays a local candidate until every private-dir check
    // passed: a refusal must never truncate a user file or write into a
    // rejected checkout.
    const candidateReportFile = resolve(options.reportPath);
    report.code = CLASSES.INPUT;
    let privateExisted = true;
    try {
      statSync(options.privateDir);
    } catch {
      privateExisted = false;
    }
    rejectInsideCheckout(options.privateDir);
    await mkdir(options.privateDir, { recursive: true, mode: 0o700 });
    const dirStat = lstatSync(options.privateDir);
    if (!dirStat.isDirectory() || (dirStat.mode & 0o077) !== 0) throw new Error('usage');
    // Canonicalize symlinks on BOTH sides (e.g. macOS /tmp -> /private/tmp):
    // the private dir must be a real 0700 dir, the report must stay inside
    // it, and a pre-existing dir must be empty so a run always starts fresh
    // (reruns take a new private dir).
    const realDir = realpathSync(options.privateDir);
    let realReportParent;
    try {
      realReportParent = realpathSync(dirname(candidateReportFile));
    } catch {
      throw new Error('usage');
    }
    const canonicalCandidate = join(realReportParent, basename(candidateReportFile));
    if (canonicalCandidate !== realDir && !canonicalCandidate.startsWith(realDir + '/')) throw new Error('usage');
    if (privateExisted && readdirSync(realDir).length > 0) throw new Error('usage');
    // Every fresh-real-0700/outside-checkout/containment check passed: only
    // now does the candidate become the writable report path.
    reportFile = canonicalCandidate;
    assertPrivateFile(options.profilePath);
    const base = pathToFileURL(join(options.runtimeRoot, 'share/cabol/midnight/')).href;
    const loader = await import(base + 'loader.mjs');
    loader.installRuntimeResolver();
    const config = await import(base + 'config.mjs');
    const profile = config.validateProfile({
      profile: JSON.parse(await readFile(options.profilePath, 'utf8')),
      requireWallet: true,
    });
    // Devnet-only gate BEFORE any seed read or signing. The SDK maps devnet
    // to the `undeployed` network identity; anything else refuses here.
    if (profile.networkId !== 'devnet' || config.sdkNetworkId({ profile }) !== 'undeployed')
      throw new Error('usage');
    for (const endpoint of ['rpc', 'indexer', 'indexerWS', 'proofServer']) {
      const url = new URL(profile.endpoints[endpoint]);
      if (!isLoopback(url.hostname)) throw new Error('usage');
    }
    report.networkId = 'devnet';
    report.code = CLASSES.ENVIRONMENT;
    assertPrivateFile(profile.wallet.seedFile, 'environment');
    assertPrivateFile(profile.wallet.passwordFile, 'environment');
    importer = installedImporter(base + 'wallet.mjs');
    const [ledger, facade, shielded, unshielded, dust, hd, rx, ws] = await withTimeout(Promise.all(
      ['@midnight-ntwrk/ledger-v8', '@midnight-ntwrk/wallet-sdk-facade',
       '@midnight-ntwrk/wallet-sdk-shielded', '@midnight-ntwrk/wallet-sdk-unshielded-wallet',
       '@midnight-ntwrk/wallet-sdk-dust-wallet', '@midnight-ntwrk/wallet-sdk-hd',
       'rxjs', 'ws'].map(importer)), 60000, 'environment');
    globalThis.WebSocket ??= ws.WebSocket;
    const seed = await config.readSecret({ path: profile.wallet.seedFile });
    if (!/^(?:[a-fA-F0-9]{2}){16,64}$/.test(seed)) throw new Error('environment');
    const raw = Buffer.from(seed, 'hex');
    const derived = hd.HDWallet.fromSeed(raw);
    raw.fill(0);
    if (derived.type !== 'seedOk') throw new Error('environment');
    const role = (r) => {
      const k = derived.hdWallet.selectAccount(0).selectRole(r).deriveKeyAt(0);
      if (k.type === 'keyOutOfBounds') throw new Error('environment');
      return k.key;
    };
    const shieldedSeed = role(hd.Roles.Zswap), unshieldedSeed = role(hd.Roles.NightExternal), dustSeed = role(hd.Roles.Dust);
    derived.hdWallet.clear();
    const relayURL = new URL(profile.endpoints.rpc);
    if (relayURL.protocol === 'https:') relayURL.protocol = 'wss:';
    if (relayURL.protocol === 'http:') relayURL.protocol = 'ws:';
    const sdkConfig = {
      networkId: 'undeployed',
      indexerClientConnection: { indexerHttpUrl: profile.endpoints.indexer, indexerWsUrl: profile.endpoints.indexerWS },
      provingServerUrl: new URL(profile.endpoints.proofServer),
      relayURL,
      txHistoryStorage: new unshielded.InMemoryTransactionHistoryStorage(),
      costParameters: { additionalFeeOverhead: 1000n, feeBlocksMargin: 5 },
    };
    const keystore = unshielded.createKeystore(unshieldedSeed, 'undeployed');
    const shieldedSecretKeys = ledger.ZswapSecretKeys.fromSeed(shieldedSeed);
    const dustSecretKey = ledger.DustSecretKey.fromSeed(dustSeed);
    assertNotAborted({ signalAborted, signal: controller.signal });
    wallet = await withTimeout(facade.WalletFacade.init({
      configuration: sdkConfig,
      shielded: () => shielded.ShieldedWallet(sdkConfig).startWithSeed(shieldedSeed),
      unshielded: () => unshielded.UnshieldedWallet(sdkConfig).startWithPublicKey(unshielded.PublicKey.fromKeyStore(keystore)),
      dust: () => dust.DustWallet({ ...sdkConfig,
        costParameters: { ...sdkConfig.costParameters, ledgerParams: ledger.LedgerParameters.initialParameters() } })
        .startWithSeed(dustSeed, ledger.LedgerParameters.initialParameters().dust),
    }), 120000, 'environment');
    // Shielded coin key is already SDK hex (`CoinPublicKey = string`); the
    // public NIGHT bech32 address is a separate keystore identity
    // (`MidnightBech32m`, text via `.asString()`).
    report.coinPublicKeyHex = encodeCoinPublicKey(shieldedSecretKeys.coinPublicKey);
    report.nightAddressBech32 = decodeBech32Address(keystore.getBech32Address());
    assertNotAborted({ signalAborted, signal: controller.signal });
    try {
      await withTimeout(wallet.start(shieldedSecretKeys, dustSecretKey), 120000, 'environment');
    } catch (error) {
      if (error instanceof Error && (error.message === 'aborted' || error.message === 'pending')) throw error;
      throw new Error('environment');
    }
    const syncMs = Math.min(options.syncSeconds, profile.timeouts.walletSyncSeconds) * 1000;
    report.code = CLASSES.PENDING;
    const synced = await rx.firstValueFrom(wallet.state().pipe(
      rx.filter((s) => strictComplete(s.shielded.state.progress) && strictComplete(s.unshielded.progress) && strictComplete(s.dust.state.progress)),
      rx.timeout({ first: Math.max(1, syncMs) }))).catch(() => null);
    if (synced === null || controller.signal.aborted) throw new Error(signalAborted ? 'aborted' : 'pending');
    report.synced = true;
    const token = ledger.nativeToken().raw;
    const state = await withTimeout(rx.firstValueFrom(wallet.state()), 30000, 'environment');
    const night = (lane) => { const v = state[lane]?.balances?.[token]; return typeof v === 'bigint' ? v.toString(10) : null; };
    report.nightUnshielded = night('unshielded');
    report.nightShielded = night('shielded');
    const dustNow = await withTimeout(rx.firstValueFrom(wallet.state()), 30000, 'environment');
    report.dustCoins = Number.isSafeInteger(dustNow.dust?.availableCoins.length) ? dustNow.dust.availableCoins.length : null;
    const dustBalance = dustNow.dust?.balance(new Date());
    report.dustBalance = typeof dustBalance === 'bigint' ? dustBalance.toString(10) : null;
    if (report.nightUnshielded === null || report.nightShielded === null || report.dustCoins === null || report.dustBalance === null) throw new Error('environment');
    const unregistered = (dustNow.unshielded?.availableCoins ?? []).filter((c) => c?.meta?.registeredForDustGeneration === false);
    report.needsRegistration = unregistered.length > 0 && report.dustCoins < 1;
    if (report.needsRegistration && options.register) {
      // A signal between sync and here must not initiate a transaction:
      // re-check cancellation immediately before register/sign/finalize/submit.
      // Registration stays devnet-loopback-only (validated before seed read).
      assertNotAborted({ signalAborted, signal: controller.signal });
      const recipe = await withTimeout(wallet.registerNightUtxosForDustGeneration(
        unregistered, keystore.getPublicKey(), (payload) => keystore.signData(payload)), 120000, 'environment');
      assertNotAborted({ signalAborted, signal: controller.signal });
      const finalized = await withTimeout(wallet.finalizeRecipe(recipe), 120000, 'environment');
      assertNotAborted({ signalAborted, signal: controller.signal });
      report.registerTxId = await withTimeout(wallet.submitTransaction(finalized), 120000, 'environment');
      report.registered = unregistered.length;
      const dustReady = await rx.firstValueFrom(wallet.state().pipe(
        rx.filter((s) => (s.dust?.availableCoins.length ?? 0) >= 1),
        rx.timeout({ first: Math.max(1, options.dustSeconds * 1000) }))).catch(() => null);
      if (dustReady === null || controller.signal.aborted) throw new Error(signalAborted ? 'aborted' : 'pending');
      const after = await withTimeout(rx.firstValueFrom(wallet.state()), 30000, 'environment');
      report.dustCoins = Number.isSafeInteger(after.dust?.availableCoins.length) ? after.dust.availableCoins.length : report.dustCoins;
      const afterBalance = after.dust?.balance(new Date());
      if (typeof afterBalance === 'bigint') report.dustBalance = afterBalance.toString(10);
    }
    report.ok = isReady({ ...report, signalAborted });
    report.code = report.ok ? 'READY' : signalAborted ? CLASSES.PENDING : CLASSES.ENVIRONMENT;
    exitCode = report.ok ? 0 : 1;
  } catch (error) {
    // Fixed safe classes only: usage/input refusals (incl. preprod and
    // non-loopback) exit 2; nothing secret or vendor-textured is reported.
    if (error instanceof Error && error.message === 'usage') { report.code = CLASSES.INPUT; exitCode = 2; }
    else if (error instanceof Error && error.message === 'pending') { report.code = CLASSES.PENDING; exitCode = 1; }
    else if (error instanceof Error && error.message === 'aborted') { report.code = CLASSES.PENDING; exitCode = 1; }
    else { report.code = report.code === CLASSES.INPUT ? CLASSES.INPUT : CLASSES.ENVIRONMENT; exitCode = report.code === CLASSES.INPUT ? 2 : 1; }
    report.ok = false;
  } finally {
    try { await withTimeout(wallet?.stop() ?? Promise.resolve(), 5000, 'pending'); }
    catch { if (report.ok) { report.ok = false; report.code = CLASSES.ENVIRONMENT; exitCode = 1; } }
    try { importer?.close(); } catch { if (report.ok) { report.ok = false; report.code = CLASSES.ENVIRONMENT; exitCode = 1; } }
    if (overallTimer !== null) clearTimeout(overallTimer);
    // Keep the hard forced-exit armed until the exit callback runs so a
    // stalled close below still terminates; it is cleared before process.exit.
    process.removeListener('SIGTERM', abort); process.removeListener('SIGINT', abort);
  }
  if (reportFile !== null) {
    try {
      // Serialize inside the write so the file and stdout cannot disagree:
      // the stdout line is built AFTER this outcome is final.
      const bytes = Buffer.from(JSON.stringify(report) + '\n');
      // Exclusive creation: a pre-existing file is never truncated; a lost
      // race demotes to ENVIRONMENT via applyReportWriteFailure below.
      const fd = openSync(reportFile, constants.O_WRONLY | constants.O_CREAT | constants.O_EXCL | constants.O_NOFOLLOW, 0o600);
      try { let offset = 0; while (offset < bytes.length) offset += writeSync(fd, bytes, offset); }
      finally { closeSync(fd); }
    } catch { exitCode = applyReportWriteFailure(report); }
  }
  const line = JSON.stringify(report) + '\n';
  // The hard forced-exit stays armed across a backpressured drain and is
  // cleared only inside the write-completion callback, before process.exit.
  output(line, () => {
    if (forceTimer !== null) clearTimeout(forceTimer);
    process.exit(signalAborted ? 1 : exitCode);
  });
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) await main(process.argv.slice(2));
