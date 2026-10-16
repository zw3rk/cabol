// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import {
  validateProfile,
  sdkNetworkId,
  readSecret,
  credentialHeaders,
  endpointUrl,
  withDeadline,
  fail,
  RuntimeError,
} from "./config.mjs";
import { loadGenesisParameters } from "./genesis-parameters.mjs";

/** The pinned wallet prover rewrites the URL to /prove and cannot carry
 * credential headers. Reject unsupported transports before reading any secret;
 * never silently send a balancing proof to a different or unauthenticated URL. */
function validateWalletTransport({ profile }) {
  const proof = new URL(profile.endpoints.proofServer);
  if (
    !["http:", "https:"].includes(proof.protocol) ||
    proof.pathname !== "/" ||
    proof.search ||
    proof.hash ||
    proof.username ||
    proof.password ||
    profile.credentials?.proofServer ||
    Object.values(profile.credentials ?? {}).some((ref) => ref.header)
  )
    fail("ENVIRONMENT");
}

/** Real facade 3.0.0 adapter. All imports resolve in the installed runtime SDK
 * closure. No environment import path and no spike artifact dependency. */
async function buildSdkWallet({
  profile,
  seed,
  walletSyncDeadlineEpochMs,
  transactionDeadlineEpochMs,
  signal,
  importModule = (specifier) => import(specifier),
  genesisParameters,
}) {
  const [ledger, facade, shielded, unshielded, dust, hd, rx, ws] =
    await Promise.all(
      [
        "@midnight-ntwrk/ledger-v8",
        "@midnight-ntwrk/wallet-sdk-facade",
        "@midnight-ntwrk/wallet-sdk-shielded",
        "@midnight-ntwrk/wallet-sdk-unshielded-wallet",
        "@midnight-ntwrk/wallet-sdk-dust-wallet",
        "@midnight-ntwrk/wallet-sdk-hd",
        "rxjs",
        "ws",
      ].map(importModule),
    );
  // Apollo's wallet client requires the standard global WebSocket constructor.
  globalThis.WebSocket ??= ws.WebSocket;
  const raw = Buffer.from(seed, "hex");
  const derived = hd.HDWallet.fromSeed(raw);
  raw.fill(0);
  if (derived.type !== "seedOk") fail("ENVIRONMENT");
  const role = (r) => {
    const k = derived.hdWallet.selectAccount(0).selectRole(r).deriveKeyAt(0);
    if (k.type === "keyOutOfBounds") fail("ENVIRONMENT");
    return k.key;
  };
  const shieldedSeed = role(hd.Roles.Zswap),
    unshieldedSeed = role(hd.Roles.NightExternal),
    dustSeed = role(hd.Roles.Dust);
  derived.hdWallet.clear();
  const endpoints = Object.fromEntries(
    await Promise.all(
      ["rpc", "indexer", "indexerWS", "proofServer"].map(async (endpoint) => [
        endpoint,
        await endpointUrl({ profile, endpoint }),
      ]),
    ),
  );
  const relayURL = new URL(endpoints.rpc);
  if (relayURL.protocol === "https:") relayURL.protocol = "wss:";
  if (relayURL.protocol === "http:") relayURL.protocol = "ws:";
  const config = {
    networkId: sdkNetworkId({ profile }),
    indexerClientConnection: {
      indexerHttpUrl: endpoints.indexer,
      indexerWsUrl: endpoints.indexerWS,
    },
    provingServerUrl: new URL(endpoints.proofServer),
    relayURL,
    txHistoryStorage: new unshielded.InMemoryTransactionHistoryStorage(),
    costParameters: { additionalFeeOverhead: 1000n, feeBlocksMargin: 5 },
  };
  const ledgerParameters = genesisParameters?.ledgerParameters ?? ledger.LedgerParameters.initialParameters();
  const dustParameters = genesisParameters?.dustParameters ?? ledgerParameters.dust;
  const keystore = unshielded.createKeystore(unshieldedSeed, config.networkId);
  const wallet = await facade.WalletFacade.init({
    configuration: config,
    shielded: () => shielded.ShieldedWallet(config).startWithSeed(shieldedSeed),
    unshielded: () =>
      unshielded
        .UnshieldedWallet(config)
        .startWithPublicKey(unshielded.PublicKey.fromKeyStore(keystore)),
    dust: () =>
      dust
        .DustWallet({
          ...config,
          costParameters: {
            ...config.costParameters,
            ledgerParams: ledgerParameters,
          },
        })
        .startWithSeed(dustSeed, dustParameters),
  });
  const keys = {
    shieldedSecretKeys: ledger.ZswapSecretKeys.fromSeed(shieldedSeed),
    dustSecretKey: ledger.DustSecretKey.fromSeed(dustSeed),
  };
  const abort = () => {
    void wallet.stop().catch(() => {});
  };
  if (signal?.aborted) {
    await wallet.stop();
    fail("PENDING");
  }
  signal?.addEventListener("abort", abort, { once: true });
  try {
    await wallet.start(keys.shieldedSecretKeys, keys.dustSecretKey);
  } catch {
    await wallet.stop();
    fail("ENVIRONMENT");
  } finally {
    signal?.removeEventListener("abort", abort);
  }
  if (signal?.aborted) {
    await wallet.stop();
    fail("PENDING");
  }
  const tokenKinds = profile.wallet?.tokenKindsToBalance ?? [
    "shielded",
    "unshielded",
    "dust",
  ];
  const complete = (p) =>
    typeof p?.isStrictlyComplete === "function" && p.isStrictlyComplete();
  return {
    wallet,
    accountId: Buffer.from(keys.shieldedSecretKeys.coinPublicKey).toString(
      "hex",
    ),
    waitForSync: () =>
      rx.firstValueFrom(
        wallet.state().pipe(
          rx.filter((s) =>
            tokenKinds.every((kind) =>
              complete(
                kind === "unshielded"
                  ? s.unshielded.progress
                  : s[kind].state.progress,
              ),
            ),
          ),
          rx.timeout({
            first: Math.max(1, walletSyncDeadlineEpochMs - Date.now()),
          }),
        ),
      ),
    getCoinPublicKey: () => keys.shieldedSecretKeys.coinPublicKey,
    getEncryptionPublicKey: () => keys.shieldedSecretKeys.encryptionPublicKey,
    balance: ({ transaction }) =>
      wallet.balanceUnboundTransaction(transaction, keys, {
        ttl: new Date(transactionDeadlineEpochMs),
        ...(profile.wallet?.tokenKindsToBalance
          ? { tokenKindsToBalance: profile.wallet.tokenKindsToBalance }
          : {}),
      }),
    sign: async ({ recipe }) =>
      wallet.finalizeRecipe(
        await wallet.signRecipe(recipe, (payload) =>
          keystore.signData(payload),
        ),
      ),
    submit: ({ transaction }) => wallet.submitTransaction(transaction),
  };
}
export async function createWalletContext({
  profile,
  deadlineEpochMs,
  requiredTokenKinds,
  dependencies = {},
}) {
  validateProfile({ profile, requireWallet: true });
  validateWalletTransport({ profile });
  if (profile.wallet.tokenKindsToBalance) {
    if (
      !Array.isArray(requiredTokenKinds) ||
      requiredTokenKinds.some(
        (k) => !profile.wallet.tokenKindsToBalance.includes(k),
      )
    )
      fail("PACKAGE");
  }
  let ctx;
  try {
    let genesisParameters;
    if (profile.wallet.genesisState !== undefined) {
      try {
        genesisParameters = await withDeadline({
          deadlineEpochMs: Math.min(deadlineEpochMs, Date.now() + 5000),
          action: (signal) => loadGenesisParameters({
            profile,
            signal,
            importModule: dependencies.importModule,
            connectGenesisHash: dependencies.connectGenesisHash,
          }),
        });
      } catch (error) {
        if (error?.code === "MIDNIGHT-PRODUCT-PENDING") fail("ENVIRONMENT");
        throw error;
      }
    }
    const seed = await (dependencies.readSecret ?? readSecret)({
      path: profile.wallet.seedFile,
    });
    if (!/^(?:[a-fA-F0-9]{2}){16,64}$/.test(seed)) fail("ENVIRONMENT");
    const walletDeadline = Math.min(
      deadlineEpochMs,
      Date.now() + profile.timeouts.walletSyncSeconds * 1000,
    );
    ctx = await withDeadline({
      deadlineEpochMs: walletDeadline,
      action: (signal) =>
        (dependencies.buildWallet ?? buildSdkWallet)({
          profile,
          seed,
          walletSyncDeadlineEpochMs: walletDeadline,
          transactionDeadlineEpochMs: deadlineEpochMs,
          signal,
          importModule: dependencies.importModule,
          genesisParameters,
        }),
    });
    await withDeadline({
      deadlineEpochMs: walletDeadline,
      action: () => ctx.waitForSync(),
    });
    const safe = (fn) => async (options) => {
      try {
        return await fn(options);
      } catch (e) {
        throw e instanceof RuntimeError ? e : new RuntimeError("ENVIRONMENT");
      }
    };
    const balance = safe(ctx.balance),
      sign = safe(ctx.sign),
      submit = safe(ctx.submit);
    const walletProvider = {
      getCoinPublicKey: ctx.getCoinPublicKey,
      getEncryptionPublicKey: ctx.getEncryptionPublicKey,
      balanceTx: async (tx) =>
        sign({ recipe: await balance({ transaction: tx }) }),
    };
    return {
      accountId: ctx.accountId,
      walletProvider,
      midnightProvider: { submitTx: (tx) => submit({ transaction: tx }) },
      balance,
      sign,
      submit,
      close: safe(() =>
        withDeadline({
          deadlineEpochMs: Date.now() + 2000,
          action: () => ctx.wallet.stop(),
        }),
      ),
    };
  } catch (e) {
    if (ctx)
      try {
        await withDeadline({
          deadlineEpochMs: Date.now() + 2000,
          action: () => ctx.wallet.stop(),
        });
      } catch {}
    throw e instanceof RuntimeError ? e : new RuntimeError("ENVIRONMENT");
  }
}
/** Public read callers use this independently: no wallet, secrets or prover. */
export async function createPublicDataProvider({
  profile,
  importModule = (specifier) => import(specifier),
}) {
  try {
    validateProfile({ profile });
    if (
      profile.credentials?.indexer?.header ||
      profile.credentials?.indexerWS?.header
    )
      fail("ENVIRONMENT");
    const [sdk, ws] = await Promise.all([
      importModule("@midnight-ntwrk/midnight-js-indexer-public-data-provider"),
      importModule("ws"),
    ]);
    return sdk.indexerPublicDataProvider(
      await endpointUrl({ profile, endpoint: "indexer" }),
      await endpointUrl({ profile, endpoint: "indexerWS" }),
      ws.WebSocket,
    );
  } catch {
    fail("ENVIRONMENT");
  }
}
export async function createSdkProviders({
  profile,
  bundleRoot,
  zkConfigProvider,
  walletContext,
  privateStateProvider,
  deadlineEpochMs,
  importModule = (specifier) => import(specifier),
}) {
  try {
    validateProfile({ profile });
    if (
      zkConfigProvider !== undefined &&
      ["getProverKey", "getVerifierKey", "getZKIR"].some(
        (method) => typeof zkConfigProvider?.[method] !== "function",
      )
    )
      fail("ENVIRONMENT");
    // Checked product callers supply the loader's immutable byte snapshot.
    // Retain path-backed construction only for the older direct adapter seam.
    const [proof, network] = await Promise.all([
      importModule("@midnight-ntwrk/midnight-js-http-client-proof-provider"),
      importModule("@midnight-ntwrk/midnight-js-network-id"),
    ]);
    network.setNetworkId(sdkNetworkId({ profile }));
    if (zkConfigProvider === undefined) {
      const zk = await importModule(
        "@midnight-ntwrk/midnight-js-node-zk-config-provider",
      );
      zkConfigProvider = new zk.NodeZkConfigProvider(bundleRoot);
    }
    return {
      privateStateProvider,
      zkConfigProvider,
      proofProvider: proof.httpClientProofProvider(
        await endpointUrl({ profile, endpoint: "proofServer" }),
        zkConfigProvider,
        {
          timeout: Math.max(1, deadlineEpochMs - Date.now()),
          headers: await credentialHeaders({
            profile,
            endpoint: "proofServer",
          }),
        },
      ),
      publicDataProvider: await createPublicDataProvider({
        profile,
        importModule,
      }),
      walletProvider: walletContext.walletProvider,
      midnightProvider: walletContext.midnightProvider,
    };
  } catch {
    fail("ENVIRONMENT");
  }
}
