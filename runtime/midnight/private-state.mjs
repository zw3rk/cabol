// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import { fail, identifier, RuntimeError } from "./config.mjs";
import { keyOf, withStateLock } from "./journal.mjs";

/** SDK encrypted Level storage is the only production storage implementation.
 * One encrypted envelope atomically holds state, revision, recovery and commit
 * markers. A journal retry therefore cannot apply a private-state update twice. */
export async function createPrivateStore({
  stateDirectory,
  networkId,
  accountId,
  passwordProvider,
  providerFactory,
}) {
  identifier(networkId);
  identifier(accountId);
  if (typeof passwordProvider !== "function") fail("ENVIRONMENT");
  const root = join(stateDirectory, "private", keyOf(networkId, accountId));
  await mkdir(root, { recursive: true, mode: 0o700 });
  if (!providerFactory) {
    try {
      ({ levelPrivateStateProvider: providerFactory } = await import(
        "@midnight-ntwrk/midnight-js-level-private-state-provider"
      ));
    } catch {
      fail("ENVIRONMENT");
    }
  }
  const provider = providerFactory({
    midnightDbName: join(root, "encrypted"),
    accountId,
    privateStateStoreName: "runtime-v1",
    signingKeyStoreName: "maintenance-v1",
    privateStoragePasswordProvider: passwordProvider,
  });
  const authenticate = async () => {
    // One encrypted account sentinel also authenticates writes to a new contract
    // scope. The SDK otherwise cannot detect a wrong password for a missing key.
    provider.setContractAddress("cabol-runtime-auth-v1");
    const marker = await provider.get("account");
    if (marker === null)
      await provider.set("account", {
        format: "cabol-private-account",
        version: 1,
      });
    else if (marker?.format !== "cabol-private-account" || marker.version !== 1)
      fail("ENVIRONMENT");
  };
  const validOperation = (id) => {
    if (
      typeof id !== "string" ||
      !/^[A-Za-z0-9-]{1,128}$/.test(id) ||
      ["constructor", "toString", "valueOf"].includes(id)
    )
      fail("INPUT");
  };
  const access = ({ contractAddress, privateStateId }, fn) =>
    withStateLock({
      stateDirectory,
      action: async () => {
        identifier(contractAddress);
        identifier(privateStateId);
        try {
          await authenticate();
          provider.setContractAddress(contractAddress);
          const current = (await provider.get(privateStateId)) ?? {
            version: 1,
            revision: 0,
            state: null,
            recovery: {},
            commits: {},
          };
          if (current.version !== 1 || !Number.isSafeInteger(current.revision))
            fail("ENVIRONMENT");
          return await fn(current, () => provider.set(privateStateId, current));
        } catch (e) {
          if (e instanceof RuntimeError) throw e;
          fail("ENVIRONMENT");
        }
      },
    });
  const store = {
    networkId,
    accountId,
    read: (scope) =>
      access(scope, async (c) => ({
        revision: c.revision,
        state: structuredClone(c.state),
      })),
    // Bootstrap witnesses run only when authenticated recovery is absent. This
    // reserves no application revision: only complete transaction success may
    // call commitOperation and install nextPrivateState as application state.
    ensureRecovery: (options) =>
      access(options, async (c, save) => {
        validOperation(options.operationId);
        if (Object.hasOwn(c.recovery, options.operationId))
          return structuredClone(c.recovery[options.operationId]);
        if (c.commits[options.operationId] !== undefined) fail("REVISION");
        if (typeof options.initialize !== "function") fail("INPUT");
        const recovery = await options.initialize();
        if (
          !recovery ||
          typeof recovery !== "object" ||
          Array.isArray(recovery) ||
          !Object.hasOwn(recovery, "nextPrivateState")
        )
          fail("ENVIRONMENT");
        c.recovery[options.operationId] = structuredClone(recovery);
        await save();
        return structuredClone(c.recovery[options.operationId]);
      }),
    stageRecovery: (options) =>
      access(options, async (c, save) => {
        validOperation(options.operationId);
        if (c.commits[options.operationId] !== undefined) fail("REVISION");
        c.recovery[options.operationId] = structuredClone(options.recovery);
        await save();
      }),
    getRecovery: (options) =>
      access(options, async (c) => {
        validOperation(options.operationId);
        const r = c.recovery[options.operationId];
        if (!r) fail("ENVIRONMENT");
        return structuredClone(r);
      }),
    commitOperation: (options) =>
      access(options, async (c, save) => {
        validOperation(options.operationId);
        if (c.commits[options.operationId] !== undefined)
          return c.commits[options.operationId];
        if (c.revision !== options.expectedStateRevision) fail("REVISION");
        const recovery = c.recovery[options.operationId];
        if (!recovery || !Object.hasOwn(recovery, "nextPrivateState"))
          fail("ENVIRONMENT");
        c.state = structuredClone(recovery.nextPrivateState);
        c.revision++;
        c.commits[options.operationId] = c.revision;
        // Keep encrypted maintenance material available after commit and retry.
        await save();
        return c.revision;
      }),
    getSigningKey: async ({ contractAddress }) =>
      withStateLock({
        stateDirectory,
        action: async () => {
          try {
            await authenticate();
            return await provider.getSigningKey(contractAddress);
          } catch {
            fail("ENVIRONMENT");
          }
        },
      }),
    setSigningKey: async ({ contractAddress, signingKey }) =>
      withStateLock({
        stateDirectory,
        action: async () => {
          try {
            await authenticate();
            await provider.setSigningKey(contractAddress, signingKey);
          } catch {
            fail("ENVIRONMENT");
          }
        },
      }),
  };
  store.sdkProvider = ({ contractAddress, privateStateId }) => ({
    setContractAddress(address) {
      if (address !== contractAddress) fail("INPUT");
    },
    async get(id) {
      if (id !== privateStateId) fail("INPUT");
      return (await store.read({ contractAddress, privateStateId })).state;
    },
    async getSigningKey(address) {
      if (address !== contractAddress) fail("INPUT");
      return store.getSigningKey({ contractAddress });
    },
    // SDK submission helpers save too late and bypass revision checks. Consumers
    // use createUnproven* plus runTransaction; this view never commits state.
    async set() {
      fail("INPUT");
    },
    async remove() {
      fail("INPUT");
    },
    async clear() {
      fail("INPUT");
    },
    async setSigningKey() {
      fail("INPUT");
    },
    async removeSigningKey() {
      fail("INPUT");
    },
    async clearSigningKeys() {
      fail("INPUT");
    },
  });
  return store;
}
