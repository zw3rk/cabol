// Wallet lifecycle for the spike, adapted from the official sources:
//  - midnight-local-dev src/wallet.ts + src/funding.ts (sync/fund/dust flow)
//  - midnight-js@4.0.4 testkit-js wallet-factory.ts (facade wiring)
// Plain JS against the WO-pinned packages.
import { DustSecretKey, LedgerParameters, ZswapSecretKeys, nativeToken } from '@midnight-ntwrk/ledger-v8';
import { WalletFacade } from '@midnight-ntwrk/wallet-sdk-facade';
import { ShieldedWallet } from '@midnight-ntwrk/wallet-sdk-shielded';
import {
  InMemoryTransactionHistoryStorage,
  PublicKey,
  UnshieldedWallet,
  createKeystore,
} from '@midnight-ntwrk/wallet-sdk-unshielded-wallet';
import { DustWallet } from '@midnight-ntwrk/wallet-sdk-dust-wallet';
import { HDWallet, Roles } from '@midnight-ntwrk/wallet-sdk-hd';
import * as Rx from 'rxjs';
import { WebSocket } from 'ws';

// Needed for WebSocket usage through apollo (per official sources).
globalThis.WebSocket = WebSocket;

export const deriveRole = (hexSeed, role) => {
  const r = HDWallet.fromSeed(Buffer.from(hexSeed, 'hex'));
  if (r.type !== 'seedOk') throw new Error('HD seed rejected');
  const d = r.hdWallet.selectAccount(0).selectRole(role).deriveKeyAt(0);
  if (d.type === 'keyOutOfBounds') throw new Error('HD derivation out of bounds');
  return d.key;
};

export const seedsFromMaster = (hexSeed) => ({
  masterSeed: hexSeed,
  shielded: deriveRole(hexSeed, Roles.Zswap),
  unshielded: deriveRole(hexSeed, Roles.NightExternal),
  dust: deriveRole(hexSeed, Roles.Dust),
});

export const mapEnvToConfig = (env) => ({
  indexerClientConnection: { indexerHttpUrl: env.indexer, indexerWsUrl: env.indexerWS },
  provingServerUrl: new URL(env.proofServer),
  networkId: env.networkId,
  relayURL: new URL(env.nodeWS),
  txHistoryStorage: new InMemoryTransactionHistoryStorage(),
  costParameters: { additionalFeeOverhead: 1000n, feeBlocksMargin: 5 },
});

export const dustConfigOf = (config) => ({
  ...config,
  costParameters: {
    ledgerParams: LedgerParameters.initialParameters(),
    additionalFeeOverhead: 1000n,
    feeBlocksMargin: 5,
  },
});

export const buildWallet = async (env, hexSeed, restored) => {
  const config = mapEnvToConfig(env);
  const seeds = seedsFromMaster(hexSeed);
  const keystore = createKeystore(seeds.unshielded, env.networkId);
  const shieldedWallet =
    restored?.shielded != null
      ? ShieldedWallet(config).restore(restored.shielded)
      : ShieldedWallet(config).startWithSeed(seeds.shielded);
  const unshieldedWallet = UnshieldedWallet({
    ...config,
    txHistoryStorage: new InMemoryTransactionHistoryStorage(),
  }).startWithPublicKey(PublicKey.fromKeyStore(keystore));
  const dustWallet =
    restored?.dust != null
      ? DustWallet(dustConfigOf(config)).restore(restored.dust)
      : DustWallet(dustConfigOf(config)).startWithSeed(
          seeds.dust,
          LedgerParameters.initialParameters().dust,
        );
  const wallet = await WalletFacade.init({
    configuration: config,
    shielded: () => shieldedWallet,
    unshielded: () => unshieldedWallet,
    dust: () => dustWallet,
  });
  const shieldedSecretKeys = ZswapSecretKeys.fromSeed(seeds.shielded);
  const dustSecretKey = DustSecretKey.fromSeed(seeds.dust);
  await wallet.start(shieldedSecretKeys, dustSecretKey);
  return { wallet, shieldedSecretKeys, dustSecretKey, keystore, seeds };
};

const complete = (progress) =>
  !!progress && typeof progress === 'object' && typeof progress.isStrictlyComplete === 'function'
    ? progress.isStrictlyComplete.call(progress)
    : false;

export const waitForSync = (wallet, timeout = 300_000) =>
  Rx.firstValueFrom(
    wallet.state().pipe(
      Rx.filter(
        (s) =>
          complete(s.shielded.state.progress) &&
          complete(s.unshielded.progress) &&
          complete(s.dust.state.progress),
      ),
      Rx.timeout({ each: timeout, with: () => Rx.throwError(() => new Error(`sync timeout ${timeout}ms`)) }),
    ),
  );

export const waitForUnshieldedAndDust = (wallet, timeout = 300_000) =>
  Rx.firstValueFrom(
    wallet.state().pipe(
      Rx.filter(
        (s) =>
          complete(s.unshielded.progress) && complete(s.dust.state.progress),
      ),
      Rx.timeout({ each: timeout, with: () => Rx.throwError(() => new Error(`sync timeout ${timeout}ms`)) }),
    ),
  );

export const waitForFunds = (wallet, timeout = 300_000) =>
  Rx.firstValueFrom(
    wallet.state().pipe(
      Rx.throttleTime(5000),
      Rx.map((s) => (s.unshielded?.balances[nativeToken().raw] ?? 0n) + (s.shielded?.balances[nativeToken().raw] ?? 0n)),
      Rx.filter((b) => b > 0n),
      Rx.timeout({ each: timeout, with: () => Rx.throwError(() => new Error(`funds timeout ${timeout}ms`)) }),
    ),
  );

export const balances = async (wallet) => {
  const s = await Rx.firstValueFrom(wallet.state());
  return {
    unshielded: s.unshielded?.balances[nativeToken().raw] ?? 0n,
    shielded: s.shielded?.balances[nativeToken().raw] ?? 0n,
    dust: s.dust?.balance(new Date()) ?? 0n,
    dustCoins: s.dust?.availableCoins.length ?? 0,
  };
};

export const waitForSpendableDust = (wallet, timeout = 180_000) =>
  Rx.firstValueFrom(
    wallet.state().pipe(
      Rx.throttleTime(5000),
      Rx.filter((s) => (s.dust?.availableCoins.length ?? 0) >= 1),
      Rx.timeout({ each: timeout, with: () => Rx.throwError(() => new Error(`dust timeout ${timeout}ms`)) }),
    ),
  );

export const registerNightForDust = async (ctx) => {
  const s = await Rx.firstValueFrom(
    ctx.wallet.state().pipe(Rx.filter((st) => complete(st.unshielded.progress))),
  );
  const unregistered = s.unshielded?.availableCoins.filter((c) => c.meta.registeredForDustGeneration === false) ?? [];
  if (unregistered.length === 0) {
    if ((s.dust?.availableCoins.length ?? 0) >= 1) return { registered: 0, waited: false };
    await waitForSpendableDust(ctx.wallet);
    return { registered: 0, waited: true };
  }
  const recipe = await ctx.wallet.registerNightUtxosForDustGeneration(
    unregistered,
    ctx.keystore.getPublicKey(),
    (payload) => ctx.keystore.signData(payload),
  );
  const finalized = await ctx.wallet.finalizeRecipe(recipe);
  const txId = await ctx.wallet.submitTransaction(finalized);
  await waitForSpendableDust(ctx.wallet);
  return { registered: unregistered.length, txId, waited: true };
};

export const transferNight = async (from, toBech32Address, amount) => {
  const ttl = new Date(Date.now() + 30 * 60 * 1000);
  const recipe = await from.wallet.transferTransaction(
    [{ type: 'unshielded', outputs: [{ type: nativeToken().raw, receiverAddress: toBech32Address, amount }] }],
    { shieldedSecretKeys: from.shieldedSecretKeys, dustSecretKey: from.dustSecretKey },
    { ttl },
  );
  const signed = await from.wallet.signRecipe(recipe, (payload) => from.keystore.signData(payload));
  const finalized = await from.wallet.finalizeRecipe(signed);
  return from.wallet.submitTransaction(finalized);
};
