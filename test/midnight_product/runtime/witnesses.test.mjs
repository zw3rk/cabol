import test from "node:test";
import assert from "node:assert/strict";
import { prepareWitnesses } from "../../../runtime/midnight/witnesses.mjs";
const callback = {
  compactName: "get_local_witness",
  arguments: [],
  returnType: "Bytes<32>",
  returnExactByteLength: 32,
};
const abi = { witnessCallbacks: [callback] };
const config = {
  format: "cabol-midnight-witness-config",
  version: 1,
  callbacks: {
    get_local_witness: {
      kind: "state-field",
      path: ["secret"],
      type: { kind: "bytes", length: 32 },
      initialize: { kind: "random-bytes", length: 32 },
    },
  },
};
test("no witnesses needs no config and no secret provisioning", async () => {
  assert.deepEqual(await prepareWitnesses({ abi: { witnessCallbacks: [] } }), {
    witnesses: {},
    initialPrivateState: {},
  });
});
test("explicit declarative initialization and result copied with correct bytes", async () => {
  const p = await prepareWitnesses({
    abi,
    config,
    randomBytes: (n) => new Uint8Array(n).fill(7),
  });
  const [state, result] = p.witnesses.get_local_witness({
    privateState: p.initialPrivateState,
  });
  assert.equal(result.length, 32);
  result[0] = 0;
  assert.equal(state.secret[0], 7);
});
test("missing mapping, extra names, wrong bytes and async module are rejected without mutation", async () => {
  await assert.rejects(prepareWitnesses({ abi }), /witness/i);
  await assert.rejects(
    prepareWitnesses({
      abi,
      config: {
        ...config,
        callbacks: {
          ...config.callbacks,
          extra: config.callbacks.get_local_witness,
        },
      },
    }),
    /witness/i,
  );
  const p = await prepareWitnesses({ abi, config });
  assert.throws(
    () =>
      p.witnesses.get_local_witness({
        privateState: { secret: new Uint8Array(31) },
      }),
    /witness/i,
  );
  const computed = {
    ...config,
    callbacks: {
      get_local_witness: {
        kind: "module",
        modulePath: "/explicit/provider.mjs",
        exportName: "read",
        version: 1,
      },
    },
  };
  await assert.rejects(
    prepareWitnesses({
      abi,
      config: computed,
      moduleLoader: async () => ({
        version: 1,
        read: async () => [{}, new Uint8Array(32)],
      }),
    }),
    /witness/i,
  );
  const q = await prepareWitnesses({
    abi,
    config: computed,
    moduleLoader: async () => ({
      version: 1,
      read: (c) => {
        c.privateState.secret[0] = 9;
        return [c.privateState, new Uint8Array(31)];
      },
    }),
  });
  const state = { secret: new Uint8Array(32) };
  assert.throws(
    () => q.witnesses.get_local_witness({ privateState: state }),
    /witness/i,
  );
  assert.equal(state.secret[0], 0);
});
test("synchronous computed callbacks validate arguments and executor unit results", async () => {
  const signature = {
    compactName: "increment",
    arguments: [{ compactType: "Uint<64>" }],
    returnType: "Uint<64>",
  };
  const cfg = {
    format: "cabol-midnight-witness-config",
    version: 1,
    callbacks: {
      increment: {
        kind: "module",
        modulePath: "/explicit/provider.mjs",
        exportName: "increment",
        version: 1,
      },
    },
  };
  const p = await prepareWitnesses({
    abi: { witnessCallbacks: [signature] },
    config: cfg,
    moduleLoader: async () => ({
      version: 1,
      increment: (ctx, n) => [ctx.privateState, n + 1n],
    }),
  });
  assert.equal(p.witnesses.increment({ privateState: {} }, 4n)[1], 5n);
  assert.throws(
    () => p.witnesses.increment({ privateState: {} }, 4),
    /witness/i,
  );
  const unit = await prepareWitnesses({
    abi: {
      witnessCallbacks: [{ ...signature, arguments: [], returnType: "[]" }],
    },
    config: cfg,
    moduleLoader: async () => ({
      version: 1,
      increment: (ctx) => [ctx.privateState, []],
    }),
  });
  assert.deepEqual(unit.witnesses.increment({ privateState: {} })[1], []);
});
test("a returned rejected Promise is rejected and cannot leak through unhandled rejection", async () => {
  const cfg = {
    ...config,
    callbacks: {
      get_local_witness: {
        kind: "module",
        modulePath: "/explicit/provider.mjs",
        exportName: "read",
        version: 1,
      },
    },
  };
  const p = await prepareWitnesses({
    abi,
    config: cfg,
    moduleLoader: async () => ({
      version: 1,
      read: () => Promise.reject(Error("PRIVATE-SENTINEL")),
    }),
  });
  assert.throws(
    () => p.witnesses.get_local_witness({ privateState: {} }),
    /witness/i,
  );
  await new Promise((r) => setImmediate(r));
});
