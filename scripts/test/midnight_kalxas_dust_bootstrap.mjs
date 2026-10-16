#!/usr/bin/env node
// Register only this disposable wallet's funded native NIGHT outputs for DUST.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { createHash } from 'node:crypto';
import { constants as fsConstants } from 'node:fs';
import { lstat, open, readFile } from 'node:fs/promises';
import { isIP } from 'node:net';
import { isAbsolute, resolve, join, dirname } from 'node:path';
import { pathToFileURL } from 'node:url';
import { registerHooks } from 'node:module';

const FORMAT = 'cabol-kalxas-dust-bootstrap';
const MAX_PUBLIC_FILE_BYTES = 64 * 1024;
const MAX_INDEXER_BYTES = 1024 * 1024;
const NETWORK = 'undeployed';
const ATTEMPT_FILE = '.dust-registration-attempt.json';
const ENDPOINTS = ['rpc', 'indexer', 'indexerWS', 'proofServer'];

function safe(kind = 'environment') { const error = new Error(kind); error.safeKind = kind; return error; }
function check(condition, kind = 'environment') { if (!condition) throw safe(kind); }
function loopback(urlText) {
  let url;
  try { url = new URL(urlText); } catch { throw safe('input'); }
  const host = url.hostname.toLowerCase().replace(/^\[|\]$/g, '');
  check(host === 'localhost' || host === '::1' || (isIP(host) === 4 && host.startsWith('127.')),
    'environment');
  check(!url.username && !url.password && !url.search && !url.hash, 'environment');
  return url;
}
function hash64(value) { return typeof value === 'string' && /^(?:0x)?[0-9a-f]{64}$/i.test(value); }
function lowerHash(value) { check(hash64(value)); return value.replace(/^0x/i, '').toLowerCase(); }
function timeoutSignal(signal, ms) {
  const controller = new AbortController();
  const onAbort = () => controller.abort();
  signal?.addEventListener('abort', onAbort, { once: true });
  const timer = setTimeout(() => controller.abort(), ms);
  timer.unref?.();
  return { signal: controller.signal, close() { clearTimeout(timer); signal?.removeEventListener('abort', onAbort); } };
}
export function abortable(promise, signal, onLateValue) {
  if (signal.aborted) {
    Promise.resolve(promise).then((value) => {
      try { onLateValue?.(value); } catch {}
    }, () => {});
    return Promise.reject(safe('pending'));
  }
  return new Promise((resolvePromise, rejectPromise) => {
    let settled = false;
    const onAbort = () => {
      if (settled) return;
      settled = true;
      signal.removeEventListener('abort', onAbort);
      rejectPromise(safe('pending'));
    };
    signal.addEventListener('abort', onAbort, { once: true });
    Promise.resolve(promise).then(
      (value) => {
        if (settled) { try { onLateValue?.(value); } catch {} return; }
        settled = true; signal.removeEventListener('abort', onAbort); resolvePromise(value);
      },
      () => {
        if (settled) return;
        settled = true; signal.removeEventListener('abort', onAbort); rejectPromise(safe());
      },
    );
  });
}
function stopBounded(wallet) {
  if (!wallet) return Promise.resolve();
  let stopTimer;
  return Promise.race([Promise.resolve(wallet.stop()),
    new Promise((resolvePromise) => { stopTimer = setTimeout(resolvePromise, 5000); })])
    .finally(() => clearTimeout(stopTimer)).catch(() => {});
}
export function firstEmission(observable, signal) {
  return new Promise((resolvePromise, rejectPromise) => {
    let subscription;
    let settled = false;
    const finish = (error, value) => {
      if (settled) return;
      settled = true;
      signal.removeEventListener('abort', onAbort);
      subscription?.unsubscribe();
      error ? rejectPromise(error) : resolvePromise(value);
    };
    const onAbort = () => finish(safe('pending'));
    if (signal.aborted) return onAbort();
    signal.addEventListener('abort', onAbort, { once: true });
    try {
      subscription = observable.subscribe({ next: (value) => finish(null, value),
        error: () => finish(safe()), complete: () => finish(safe('pending')) });
      if (settled) subscription?.unsubscribe();
    } catch { finish(safe()); }
  });
}
async function boundedJson(path, { privateFile = false } = {}) {
  let handle;
  try {
    const info = await lstat(path);
    check(info.isFile() && !info.isSymbolicLink() && (!privateFile || (info.mode & 0o077) === 0));
    handle = await open(path, fsConstants.O_RDONLY | fsConstants.O_NOFOLLOW | fsConstants.O_NONBLOCK);
    const stat = await handle.stat();
    check(stat.isFile() && stat.size > 0 && stat.size <= MAX_PUBLIC_FILE_BYTES);
    const bytes = Buffer.alloc(stat.size + 1);
    const { bytesRead } = await handle.read(bytes, 0, bytes.length, 0);
    check(bytesRead === stat.size);
    return JSON.parse(bytes.subarray(0, bytesRead).toString('utf8'));
  } catch (error) { if (error?.safeKind) throw error; throw safe(); }
  finally { await handle?.close().catch(() => {}); }
}
async function readAttempt(path) {
  try { await lstat(path); }
  catch (error) { if (error?.code === 'ENOENT') return null; throw safe(); }
  const record = await boundedJson(path, { privateFile: true });
  check(record.format === 'cabol-kalxas-dust-registration-attempt' && record.version === 1 &&
    hash64(record.fundingTxHash) && hash64(record.registrationIdentifier) &&
    typeof record.unshieldedAddress === 'string' && typeof record.dustReceiverAddress === 'string' &&
    hash64(record.nativeNightTokenType) && Array.isArray(record.fundingOutpoints) &&
    record.fundingOutpoints.length > 0 && record.fundingOutpoints.every((item) =>
      hash64(item.intentHash) && Number.isSafeInteger(item.outputIndex) && item.outputIndex >= 0 &&
      /^[0-9]+$/.test(item.value)));
  return record;
}
async function writeAttempt(path, record) {
  let handle, directory;
  try {
    handle = await open(path, fsConstants.O_WRONLY | fsConstants.O_CREAT | fsConstants.O_EXCL | fsConstants.O_NOFOLLOW, 0o600);
    await handle.writeFile(JSON.stringify(record) + '\n', 'utf8');
    await handle.sync();
    directory = await open(dirname(path), fsConstants.O_RDONLY | fsConstants.O_DIRECTORY);
    await directory.sync();
  } catch { throw safe(); }
  finally { await handle?.close().catch(() => {}); await directory?.close().catch(() => {}); }
}
async function assertPrivateFile(path) {
  try {
    const info = await lstat(path);
    check(info.isFile() && !info.isSymbolicLink() && (info.mode & 0o077) === 0);
  } catch (error) { if (error?.safeKind) throw error; throw safe(); }
}
function installedImporter(parentURL) {
  const hook = registerHooks({ resolve(specifier, context, next) {
    if (context.parentURL === import.meta.url && !specifier.startsWith('.') &&
        !specifier.startsWith('/') && !specifier.includes(':'))
      return next(specifier, { ...context, parentURL });
    return next(specifier, context);
  } });
  const importer = (specifier) => import(specifier);
  importer.close = () => hook.deregister();
  return importer;
}

/** Match exact indexed funding outputs to this synced wallet's spendable UTXOs. */
export function selectFundingUtxos({ indexedOutputs, availableCoins, fundingTxHash, owner, ownerHex = owner, nativeTokenType }) {
  const wantedHash = lowerHash(fundingTxHash);
  check(Array.isArray(indexedOutputs) && Array.isArray(availableCoins));
  const selected = [];
  for (const row of indexedOutputs) {
    if (!row || lowerHash(row.transactionHash ?? wantedHash) !== wantedHash ||
        typeof row.owner !== 'string' || row.owner.toLowerCase() !== owner.toLowerCase() ||
        typeof row.tokenType !== 'string' || row.tokenType.toLowerCase() !== nativeTokenType.toLowerCase() ||
        row.spentAtTransaction != null || row.registeredForDustGeneration !== false ||
        !Number.isSafeInteger(row.outputIndex) || row.outputIndex < 0 ||
        !/^[0-9]+$/.test(String(row.value)) || BigInt(row.value) <= 0n ||
        !hash64(row.intentHash)) continue;
    const coin = availableCoins.find(({ utxo, meta }) => utxo && meta &&
      String(utxo.intentHash).toLowerCase() === String(row.intentHash).toLowerCase() &&
      utxo.outputNo === row.outputIndex && String(utxo.owner).toLowerCase() === ownerHex.toLowerCase() &&
      String(utxo.type).toLowerCase() === nativeTokenType.toLowerCase() &&
      BigInt(utxo.value) === BigInt(row.value) && meta.registeredForDustGeneration === false);
    if (coin) selected.push({ row, coin });
  }
  const indexes = selected.map(({ row }) => row.outputIndex);
  check(indexes.length > 0 && new Set(indexes).size === indexes.length, 'pending');
  return selected;
}
export function hasRegistrationInclusion(transaction, registrationIdentifier, owner, nativeTokenType, fundingOutpoints) {
  const identifiers = transaction?.identifiers ?? [];
  const spent = transaction?.unshieldedSpentOutputs ?? [];
  const created = transaction?.unshieldedCreatedOutputs ?? [];
  const inputIds = Array.isArray(fundingOutpoints)
    ? fundingOutpoints.map((input) => `${input.intentHash.toLowerCase()}:${input.outputIndex}`) : [];
  const spentIds = Array.isArray(spent)
    ? spent.map((row) => `${String(row.intentHash).toLowerCase()}:${row.outputIndex}`) : [];
  const expectedValue = Array.isArray(fundingOutpoints)
    ? fundingOutpoints.reduce((sum, input) => sum + BigInt(input.value), 0n) : 0n;
  let replacementValue = 0n;
  let validCreated = Array.isArray(created) && created.length > 0 && created.every((out) => {
    if (out.owner?.toLowerCase() !== owner.toLowerCase() ||
        out.tokenType?.toLowerCase() !== nativeTokenType.toLowerCase() ||
        out.registeredForDustGeneration !== true || !Number.isSafeInteger(out.outputIndex) ||
        out.outputIndex < 0 || !hash64(out.intentHash) || !/^[0-9]+$/.test(String(out.value)) ||
        BigInt(out.value) <= 0n) return false;
    replacementValue += BigInt(out.value);
    return true;
  });
  const exactFundingSpent = Array.isArray(fundingOutpoints) && fundingOutpoints.length > 0 &&
    inputIds.length === new Set(inputIds).size && spent.length === inputIds.length &&
    spentIds.length === new Set(spentIds).size &&
    fundingOutpoints.every((input) => spent.filter((row) => row.owner?.toLowerCase() === owner.toLowerCase() &&
      row.tokenType?.toLowerCase() === nativeTokenType.toLowerCase() &&
      String(row.intentHash).toLowerCase() === input.intentHash.toLowerCase() &&
      row.outputIndex === input.outputIndex && String(row.value) === input.value).length === 1);
  const uniqueReplacements = validCreated && created.length === new Set(
    created.map((out) => `${String(out.intentHash).toLowerCase()}:${out.outputIndex}`)).size;
  return !!transaction && hash64(transaction.hash) && Array.isArray(identifiers) &&
    identifiers.some((id) => hash64(id) && lowerHash(id) === lowerHash(registrationIdentifier)) &&
    transaction.transactionResult?.status === 'SUCCESS' && hash64(transaction.block?.hash) &&
    Number.isSafeInteger(transaction.block?.height) &&
    exactFundingSpent && uniqueReplacements && replacementValue === expectedValue;
}
export function spendableDust(state) {
  const balance = state?.dust?.balance?.(new Date());
  return Array.isArray(state?.dust?.availableCoins) && state.dust.availableCoins.length > 0 &&
    typeof balance === 'bigint' && balance > 0n;
}
export function hasSyncedRegisteredOutputs(state, indexedOutputs, owner, ownerHex, nativeTokenType) {
  const available = state?.unshielded?.availableCoins ?? [];
  const replacements = (indexedOutputs ?? []).filter((out) => out.owner?.toLowerCase() === owner.toLowerCase() &&
    out.tokenType?.toLowerCase() === nativeTokenType.toLowerCase() && out.registeredForDustGeneration === true);
  return replacements.length > 0 && replacements.every((out) => available.some(({ utxo, meta }) =>
    utxo && meta?.registeredForDustGeneration === true && String(utxo.intentHash).toLowerCase() === String(out.intentHash).toLowerCase() &&
    utxo.outputNo === out.outputIndex && String(utxo.owner).toLowerCase() === ownerHex.toLowerCase() &&
    String(utxo.type).toLowerCase() === nativeTokenType.toLowerCase() && String(utxo.value) === String(out.value)));
}
const strictComplete = (progress) => !!progress && typeof progress === 'object' &&
  typeof progress.isStrictlyComplete === 'function' && progress.isStrictlyComplete.call(progress);

async function indexerQuery({ endpoint, query, variables, signal }) {
  const timer = timeoutSignal(signal, 5000);
  let reader;
  let consumed = false;
  try {
    const response = await fetch(endpoint, { method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ query, variables }), signal: timer.signal });
    check(response.ok);
    reader = response.body?.getReader();
    check(reader);
    const chunks = []; let size = 0;
    while (true) {
      const { done, value } = await reader.read(); if (done) { consumed = true; break; }
      size += value.byteLength; check(size <= MAX_INDEXER_BYTES); chunks.push(Buffer.from(value));
    }
    const json = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    check(!json.errors && json.data);
    return json.data;
  } catch (error) { if (error?.safeKind) throw error; throw safe(signal.aborted ? 'pending' : 'environment'); }
  finally { if (reader && !consumed) await reader.cancel().catch(() => {}); timer.close(); }
}

async function poll({ deadline, signal, intervalMs, work }) {
  while (Date.now() < deadline && !signal.aborted) {
    const result = await work();
    if (result) return result;
    await new Promise((resolvePromise) => {
      let timer;
      const finish = () => { clearTimeout(timer); signal.removeEventListener('abort', finish); resolvePromise(); };
      timer = setTimeout(finish, Math.min(intervalMs, Math.max(1, deadline - Date.now())));
      signal.addEventListener('abort', finish, { once: true });
    });
  }
  throw safe('pending');
}

async function run(argv, deps = {}) {
  const [runtimeRoot, privateDirArg, profilePathArg, fundingArg, timeoutArg] = argv;
  check(argv.length === 5 && runtimeRoot && isAbsolute(runtimeRoot) && isAbsolute(privateDirArg) &&
    isAbsolute(profilePathArg) && hash64(fundingArg) && /^[1-9][0-9]{0,3}$/.test(timeoutArg), 'input');
  const timeoutMs = Number(timeoutArg) * 1000;
  check(Number.isSafeInteger(timeoutMs) && timeoutMs <= 15 * 60_000, 'input');
  const deadline = Date.now() + timeoutMs;
  const privateDir = resolve(privateDirArg);
  const dirStat = await lstat(privateDir).catch(() => null);
  check(dirStat?.isDirectory() && !dirStat.isSymbolicLink() && (dirStat.mode & 0o077) === 0);
  const profilePath = resolve(profilePathArg);
  const profile = await boundedJson(profilePath);
  const config = deps.config ?? await import(pathToFileURL(join(runtimeRoot, 'config.mjs')));
  const validated = config.validateProfile({ profile, network: 'devnet', requireWallet: true });
  check(validated.networkId === 'devnet' && config.sdkNetworkId({ profile: validated }) === NETWORK);
  check(validated.wallet?.genesisState, 'environment');
  check(!Object.keys(validated.credentials ?? {}).length, 'environment');
  for (const key of ENDPOINTS) {
    const url = loopback(validated.endpoints[key]);
    if (key === 'indexer') check(['http:', 'https:'].includes(url.protocol), 'input');
    if (key === 'indexerWS') check(['ws:', 'wss:'].includes(url.protocol), 'input');
    if (key === 'proofServer') check(['http:', 'https:'].includes(url.protocol), 'input');
  }
  const seedPath = join(privateDir, 'wallet.seed');
  const passwordPath = join(privateDir, 'wallet.password');
  check(resolve(validated.wallet.seedFile) === seedPath && resolve(validated.wallet.passwordFile) === passwordPath);
  await assertPrivateFile(passwordPath);
  const identity = await boundedJson(join(privateDir, 'public-identity.json'), { privateFile: true });
  const request = await boundedJson(join(privateDir, 'funding-request.json'), { privateFile: true });
  check(identity.format === 'cabol-kalxas-public-wallet-identity' && identity.version === 1 &&
    identity.network === NETWORK && request.format === 'cabol-kalxas-disposable-funding-request' &&
    request.version === 1 && request.network === NETWORK &&
    identity.unshieldedAddress === request.unshieldedAddress &&
    identity.dustReceiverAddress === request.dustReceiverAddress && hash64(identity.nativeNightTokenType) &&
    request.nativeNightTokenType === identity.nativeNightTokenType);
  const attemptPath = join(privateDir, ATTEMPT_FILE);

  const baseURL = pathToFileURL(resolve(runtimeRoot) + '/').href;
  const loader = deps.loader ?? await import(new URL('loader.mjs', baseURL));
  loader.installRuntimeResolver();
  const runtimeConfig = deps.runtimeConfig ?? await import(new URL('config.mjs', baseURL));
  const genesis = deps.loadGenesis ?? (await import(new URL('genesis-parameters.mjs', baseURL))).loadGenesisParameters;
  let importer = deps.importModule;
  let facadeWallet;
  let hdWallet;
  let keys = [];
  let seedBytes;
  const controller = new AbortController();
  const alarm = setTimeout(() => controller.abort(), Math.max(1, deadline - Date.now()));
  const onSignal = () => controller.abort();
  process.once('SIGINT', onSignal); process.once('SIGTERM', onSignal);
  try {
    importer ??= installedImporter(new URL('wallet.mjs', baseURL).href);
    const queryIndexer = deps.indexerQuery ?? indexerQuery;
    // Authenticate the genesis bytes and node before reading the fresh seed.
    const genesisParams = await genesis({ profile: validated, signal: controller.signal, importModule: importer });
    check(genesisParams?.ledgerParameters && genesisParams?.dustParameters);
    const modules = deps.modules ?? await Promise.all([
      '@midnight-ntwrk/ledger-v8', '@midnight-ntwrk/wallet-sdk-facade',
      '@midnight-ntwrk/wallet-sdk-shielded', '@midnight-ntwrk/wallet-sdk-unshielded-wallet',
      '@midnight-ntwrk/wallet-sdk-dust-wallet', '@midnight-ntwrk/wallet-sdk-hd',
      '@midnight-ntwrk/wallet-sdk-address-format', 'rxjs',
    ].map(importer));
    const [ledger, facade, shielded, unshielded, dust, hd, addressFormat, defaultRx] = modules;
    const rx = deps.rx ?? defaultRx;
    const seed = await (deps.readSeed ?? runtimeConfig.readSecret)({ path: seedPath });
    check(/^(?:[a-fA-F0-9]{2}){16,64}$/.test(seed));
    seedBytes = Buffer.from(seed, 'hex');
    const derived = hd.HDWallet.fromSeed(seedBytes);
    seedBytes.fill(0); seedBytes = null;
    check(derived?.type === 'seedOk'); hdWallet = derived.hdWallet;
    const deriveRole = (role) => {
      const result = hdWallet.selectAccount(0).selectRole(role).deriveKeyAt(0);
      check(result?.type === 'keyDerived' && result.key?.length === 32);
      keys.push(result.key); return result.key;
    };
    const shieldedSeed = deriveRole(hd.Roles.Zswap);
    const unshieldedSeed = deriveRole(hd.Roles.NightExternal);
    const dustSeed = deriveRole(hd.Roles.Dust);
    const keystore = unshielded.createKeystore(unshieldedSeed, NETWORK);
    const nightAddress = keystore.getBech32Address().asString();
    const publicKey = unshielded.PublicKey.fromKeyStore(keystore);
    const dustSecretKey = ledger.DustSecretKey.fromSeed(dustSeed); keys.push(dustSecretKey);
    const dustAddress = addressFormat.DustAddress.encodePublicKey(NETWORK, dustSecretKey.publicKey);
    const dustAddressObject = addressFormat.MidnightBech32m.parse(dustAddress)
      .decode(addressFormat.DustAddress, NETWORK);
    check(nightAddress === identity.unshieldedAddress && dustAddress === identity.dustReceiverAddress);
    check(ledger.nativeToken().raw.toLowerCase() === identity.nativeNightTokenType.toLowerCase());
    const relayURL = new URL(validated.endpoints.rpc);
    if (relayURL.protocol === 'http:') relayURL.protocol = 'ws:';
    if (relayURL.protocol === 'https:') relayURL.protocol = 'wss:';
    const sdkConfig = {
      networkId: NETWORK,
      indexerClientConnection: { indexerHttpUrl: validated.endpoints.indexer, indexerWsUrl: validated.endpoints.indexerWS },
      provingServerUrl: new URL(validated.endpoints.proofServer), relayURL,
      txHistoryStorage: new unshielded.InMemoryTransactionHistoryStorage(),
      costParameters: { additionalFeeOverhead: 1000n, feeBlocksMargin: 5 },
    };
    const shieldedSecretKeys = ledger.ZswapSecretKeys.fromSeed(shieldedSeed); keys.push(shieldedSecretKeys);
    facadeWallet = await abortable(facade.WalletFacade.init({ configuration: sdkConfig,
      shielded: () => shielded.ShieldedWallet(sdkConfig).startWithSeed(shieldedSeed),
      unshielded: () => unshielded.UnshieldedWallet(sdkConfig).startWithPublicKey(
        unshielded.PublicKey.fromKeyStore(keystore)),
      dust: () => dust.DustWallet({ ...sdkConfig, costParameters: { ...sdkConfig.costParameters,
        ledgerParams: genesisParams.ledgerParameters } }).startWithSeed(dustSeed, genesisParams.dustParameters),
    }), controller.signal, (lateWallet) => { void stopBounded(lateWallet); });
    await abortable(facadeWallet.start(shieldedSecretKeys, dustSecretKey), controller.signal);
    const synced = await firstEmission(facadeWallet.state().pipe(
      rx.filter((s) => strictComplete(s.unshielded?.progress) && strictComplete(s.dust?.state?.progress)),
      rx.timeout({ first: Math.max(1, deadline - Date.now()) })), controller.signal).catch(() => null);
    check(synced && !controller.signal.aborted, 'pending');
    const fundingTxHash = lowerHash(fundingArg);
    const funding = await queryIndexer({ endpoint: validated.endpoints.indexer,
      query: `query($hash: HexEncoded!) { transactions(offset: {hash: $hash}) { hash unshieldedCreatedOutputs { owner tokenType value outputIndex intentHash registeredForDustGeneration spentAtTransaction { hash } } } }`,
      variables: { hash: fundingTxHash }, signal: controller.signal });
    const indexedFunding = funding.transactions?.find((tx) => lowerHash(tx.hash) === fundingTxHash);
    check(indexedFunding, 'pending');
    const nativeTokenType = ledger.nativeToken().raw;
    const rows = (indexedFunding.unshieldedCreatedOutputs ?? []).map((row) => ({ ...row,
      transactionHash: indexedFunding.hash }));
    const current = await firstEmission(facadeWallet.state(), controller.signal);
    let attempt = await readAttempt(attemptPath);
    if (attempt) {
      check(attempt.fundingTxHash === fundingTxHash && attempt.unshieldedAddress === nightAddress &&
        attempt.dustReceiverAddress === dustAddress && attempt.nativeNightTokenType === nativeTokenType.toLowerCase());
      for (const outpoint of attempt.fundingOutpoints) {
        check(rows.some((row) => row.owner === nightAddress && row.tokenType.toLowerCase() === nativeTokenType.toLowerCase() &&
          row.intentHash.toLowerCase() === outpoint.intentHash.toLowerCase() && row.outputIndex === outpoint.outputIndex &&
          String(row.value) === outpoint.value));
      }
    } else {
      const selected = selectFundingUtxos({ indexedOutputs: rows,
        availableCoins: current.unshielded?.availableCoins ?? [], fundingTxHash,
        owner: nightAddress, ownerHex: publicKey.addressHex, nativeTokenType });
      const fundingOutpoints = selected.map(({ row }) => ({ intentHash: lowerHash(row.intentHash),
        outputIndex: row.outputIndex, value: String(row.value) }));
      const recipe = await abortable(facadeWallet.registerNightUtxosForDustGeneration(
        selected.map(({ coin }) => coin), keystore.getPublicKey(), (payload) => keystore.signData(payload), dustAddressObject), controller.signal);
      check(!controller.signal.aborted, 'pending');
      const finalized = await abortable(facadeWallet.finalizeRecipe(recipe), controller.signal);
      check(!controller.signal.aborted, 'pending');
      const registrationIdentifier = lowerHash(finalized.identifiers().at(-1));
      attempt = { format: 'cabol-kalxas-dust-registration-attempt', version: 1,
        fundingTxHash, unshieldedAddress: nightAddress, dustReceiverAddress: dustAddress,
        nativeNightTokenType: nativeTokenType.toLowerCase(), registrationIdentifier, fundingOutpoints };
      // Durable public identifier before submission makes reruns resume-only.
      await writeAttempt(attemptPath, attempt);
      check(!controller.signal.aborted, 'pending');
      const submittedIdentifier = lowerHash(await abortable(facadeWallet.submitTransaction(finalized), controller.signal));
      check(submittedIdentifier === registrationIdentifier, 'pending');
    }
    const inclusion = await poll({ deadline, signal: controller.signal, intervalMs: 500,
      work: async () => {
        const data = await queryIndexer({ endpoint: validated.endpoints.indexer,
          query: `query($identifier: HexEncoded!) { transactions(offset: {identifier: $identifier}) { hash block { hash height } ... on RegularTransaction { identifiers transactionResult { status } } unshieldedSpentOutputs { owner tokenType value outputIndex intentHash } unshieldedCreatedOutputs { owner tokenType value outputIndex intentHash registeredForDustGeneration } } }`,
          variables: { identifier: attempt.registrationIdentifier }, signal: controller.signal });
        const transaction = data.transactions?.find((tx) => (tx.identifiers ?? []).some((id) =>
          hash64(id) && lowerHash(id) === attempt.registrationIdentifier));
        if (!transaction || transaction.transactionResult?.status !== 'SUCCESS' ||
            !hash64(transaction.block?.hash) || !Number.isSafeInteger(transaction.block?.height)) return null;
        return hasRegistrationInclusion(transaction, attempt.registrationIdentifier, nightAddress,
          nativeTokenType, attempt.fundingOutpoints) ? transaction : null;
      } });
    const registrationTxHash = lowerHash(inclusion.hash);
    const readyState = await poll({ deadline, signal: controller.signal, intervalMs: 500,
      work: async () => {
        const state = await firstEmission(facadeWallet.state(), controller.signal);
        const registeredOutputs = hasSyncedRegisteredOutputs(state, inclusion.unshieldedCreatedOutputs,
          nightAddress, publicKey.addressHex, nativeTokenType);
        const dustBalance = state.dust?.balance(new Date());
        if (!registeredOutputs || !spendableDust(state)) return null;
        return { state, dustBalance };
      } });
    const nightBalance = readyState.state.unshielded?.balances?.[nativeTokenType];
    check(typeof nightBalance === 'bigint' && nightBalance > 0n);
    return { format: FORMAT, version: 1, status: 'ready', fundingTxHash,
      registrationTxHash, blockHash: lowerHash(inclusion.block.hash), blockHeight: inclusion.block.height,
      dustReceiverAddress: dustAddress, nativeNightTokenType: nativeTokenType.toLowerCase(),
      readiness: { nightUnshielded: nightBalance.toString(10), dustCoins: readyState.state.dust.availableCoins.length,
        dustBalance: readyState.dustBalance.toString(10), fundingOutputIndexes: attempt.fundingOutpoints.map(({ outputIndex }) => outputIndex),
        nativeNightTokenType: nativeTokenType.toLowerCase() } };
  } finally {
    clearTimeout(alarm); process.removeListener('SIGINT', onSignal); process.removeListener('SIGTERM', onSignal);
    await stopBounded(facadeWallet);
    for (const key of keys) { try { key.clear?.(); key.fill?.(0); } catch {} }
    try { hdWallet?.clear(); } catch {}
    seedBytes?.fill(0);
    try { importer.close?.(); } catch {}
  }
}

export async function main(argv = process.argv.slice(2), deps = {}) {
  try { return await run(argv, deps); }
  catch (error) { throw safe(error?.safeKind === 'input' ? 'input' : error?.safeKind === 'pending' ? 'pending' : 'environment'); }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const stdout = process.stdout.write.bind(process.stdout);
  const stderr = process.stderr.write.bind(process.stderr);
  for (const stream of [process.stdout, process.stderr])
    stream.write = (_chunk, encoding, callback) => { (typeof encoding === 'function' ? encoding : callback)?.(); return true; };
  for (const key of ['log', 'info', 'warn', 'error', 'debug', 'dir', 'trace']) console[key] = () => {};
  try { stdout(JSON.stringify(await main()) + '\n'); }
  catch (error) {
    const kind = error?.safeKind ?? 'environment';
    stderr(`CABOL fresh-wallet DUST bootstrap failed (${kind})\n`);
    process.exitCode = kind === 'input' ? 2 : 1;
  }
}
