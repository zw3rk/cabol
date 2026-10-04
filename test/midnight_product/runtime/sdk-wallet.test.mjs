import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import {
  createWalletContext,
  createSdkProviders,
} from "../../../runtime/midnight/wallet.mjs";
const profile = JSON.parse(
  await readFile(
    new URL("../fixtures/protocol-v1.json", import.meta.url),
    "utf8",
  ),
).profile;
for (const [publicNetworkId, ledgerNetworkId] of [
  ["preprod", "preprod"],
  ["devnet", "undeployed"],
])
  test(`real adapter follows pinned SDK facade construction and balance/sync kinds on ${publicNetworkId}`, async () => {
    const events = [],
      config = structuredClone(profile);
    config.networkId = publicNetworkId;
    config.wallet = {
      seedFile: "/explicit/test-seed",
      passwordFile: "/explicit/test-password",
      tokenKindsToBalance: ["unshielded", "dust"],
    };
    const wallet = {
      start: async () => events.push("start"),
      stop: async () => events.push("stop"),
      state: () => ({
        pipe: (...ops) => {
          const progress = { isStrictlyComplete: () => true };
          const state = {
            shielded: {
              state: { progress: { isStrictlyComplete: () => false } },
            },
            unshielded: { progress },
            dust: { state: { progress } },
          };
          assert.equal(ops[0](state), true);
          return {};
        },
      }),
      balanceUnboundTransaction: async (tx, keys, options) => {
        assert.deepEqual(options.tokenKindsToBalance, ["unshielded", "dust"]);
        events.push("balance");
        return "recipe";
      },
      signRecipe: async (recipe, sign) => {
        assert.equal(recipe, "recipe");
        sign(new Uint8Array([1]));
        events.push("sign");
        return "signed";
      },
      finalizeRecipe: async (recipe) => {
        assert.equal(recipe, "signed");
        events.push("finalize");
        return "finalized";
      },
      submitTransaction: async (tx) => {
        assert.equal(tx, "finalized");
        events.push("submit");
        return "public-id";
      },
    };
    const sdk = {
      "@midnight-ntwrk/ledger-v8": {
        LedgerParameters: { initialParameters: () => ({ dust: {} }) },
        ZswapSecretKeys: {
          fromSeed: () => ({
            coinPublicKey: new Uint8Array([1]),
            encryptionPublicKey: "public-enc",
          }),
        },
        DustSecretKey: { fromSeed: () => ({}) },
      },
      "@midnight-ntwrk/wallet-sdk-hd": {
        Roles: { Zswap: 1, NightExternal: 2, Dust: 3 },
        HDWallet: {
          fromSeed: () => ({
            type: "seedOk",
            hdWallet: {
              selectAccount: () => ({
                selectRole: () => ({
                  deriveKeyAt: () => ({
                    type: "keyDerived",
                    key: new Uint8Array(32),
                  }),
                }),
              }),
              clear: () => events.push("clear"),
            },
          }),
        },
      },
      "@midnight-ntwrk/wallet-sdk-facade": {
        WalletFacade: {
          init: async (opts) => {
            assert.equal(opts.configuration.networkId, ledgerNetworkId);
            assert.equal(opts.configuration.relayURL.protocol, "wss:");
            opts.shielded();
            opts.unshielded();
            opts.dust();
            return wallet;
          },
        },
      },
      "@midnight-ntwrk/wallet-sdk-shielded": {
        ShieldedWallet: () => ({ startWithSeed: () => ({}) }),
      },
      "@midnight-ntwrk/wallet-sdk-unshielded-wallet": {
        InMemoryTransactionHistoryStorage: class {},
        PublicKey: { fromKeyStore: () => ({}) },
        createKeystore: (_seed, networkId) => {
          assert.equal(networkId, ledgerNetworkId);
          return { signData: () => new Uint8Array([2]) };
        },
        UnshieldedWallet: () => ({ startWithPublicKey: () => ({}) }),
      },
      "@midnight-ntwrk/wallet-sdk-dust-wallet": {
        DustWallet: () => ({ startWithSeed: () => ({}) }),
      },
      rxjs: {
        filter: (fn) => fn,
        timeout: () => ({}),
        firstValueFrom: async () => ({}),
      },
      ws: { WebSocket: class {} },
    };
    const context = await createWalletContext({
      profile: config,
      requiredTokenKinds: ["unshielded", "dust"],
      deadlineEpochMs: Date.now() + 10000,
      dependencies: {
        readSecret: async () => "a".repeat(64),
        importModule: async (name) => {
          assert.ok(sdk[name]);
          return sdk[name];
        },
      },
    });
    assert.equal(
      await context.walletProvider.balanceTx("transaction"),
      "finalized",
    );
    assert.equal(
      await context.midnightProvider.submitTx("finalized"),
      "public-id",
    );
    await context.close();
    assert.deepEqual(events, [
      "clear",
      "start",
      "balance",
      "sign",
      "finalize",
      "submit",
      "stop",
    ]);
  });
