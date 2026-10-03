// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFile } from "node:fs/promises";
import { randomBytes as secureRandomBytes } from "node:crypto";
import { isAbsolute } from "node:path";
import { pathToFileURL } from "node:url";
import { fail } from "./config.mjs";

const safePath = (path) =>
  Array.isArray(path) &&
  path.length > 0 &&
  path.every(
    (k) =>
      typeof k === "string" &&
      k.length > 0 &&
      !["__proto__", "prototype", "constructor"].includes(k),
  );
function field(state, path) {
  let v = state;
  for (const k of path) {
    if (!v || !Object.hasOwn(v, k)) fail("WITNESS");
    v = v[k];
  }
  return v;
}
function initialize(state, path, value) {
  let target = state;
  for (const k of path.slice(0, -1)) {
    if (!Object.hasOwn(target, k)) target[k] = {};
    if (!target[k] || typeof target[k] !== "object") fail("WITNESS");
    target = target[k];
  }
  const key = path.at(-1);
  if (!Object.hasOwn(target, key)) target[key] = value;
}
/** Modules are explicitly configured trusted local code, never bundle code.
 * The cloned witness context prevents mutation escaping a failed callback. */
export async function prepareWitnesses({
  abi,
  config,
  configPath,
  initialPrivateState = {},
  moduleLoader = (url) => import(url),
  randomBytes = secureRandomBytes,
  values,
}) {
  try {
    if (configPath) {
      if (config) fail("WITNESS");
      config = JSON.parse(await readFile(configPath, "utf8"));
    }
    const callbacks =
      abi.witnessCallbacks ??
      abi.declarationAbi?.witnessCallbacks ??
      abi.raw?.declarationAbi?.witnessCallbacks;
    if (!Array.isArray(callbacks)) fail("WITNESS");
    if (!callbacks.length) {
      if (config && Object.keys(config.callbacks ?? {}).length) fail("WITNESS");
      return {
        witnesses: {},
        initialPrivateState: structuredClone(initialPrivateState),
      };
    }
    if (
      config?.format !== "cabol-midnight-witness-config" ||
      config.version !== 1 ||
      !config.callbacks
    )
      fail("WITNESS");
    const names = callbacks.map((x) => x.compactName);
    if (
      new Set(names).size !== names.length ||
      Object.keys(config.callbacks).length !== names.length ||
      Object.keys(config.callbacks).some((n) => !names.includes(n))
    )
      fail("WITNESS");
    values ??= await import("./values.mjs");
    const validate = (type, value) =>
      values.decodeValue({ type, value: values.encodeValue({ type, value }) });
    const state = structuredClone(initialPrivateState),
      witnesses = {};
    for (const callback of callbacks) {
      if (!Object.hasOwn(config.callbacks, callback.compactName))
        fail("WITNESS");
      const mapping = config.callbacks[callback.compactName];
      if (!mapping || !Array.isArray(callback.arguments)) fail("WITNESS");
      values.scalarType({ type: callback });
      callback.arguments.forEach((type) => values.scalarType({ type }));
      let fn;
      if (mapping.kind === "state-field") {
        if (
          callback.arguments.length ||
          !safePath(mapping.path) ||
          !mapping.type
        )
          fail("WITNESS");
        values.scalarType({ type: mapping.type });
        // Both configured and ABI types must accept every returned value.
        if (mapping.initialize) {
          const init = mapping.initialize;
          if (
            init.kind !== "random-bytes" ||
            !Number.isSafeInteger(init.length) ||
            init.length < 1 ||
            init.length > 1048576
          )
            fail("WITNESS");
          initialize(
            state,
            mapping.path,
            validate(
              callback,
              validate(mapping.type, new Uint8Array(randomBytes(init.length))),
            ),
          );
        }
        fn = ({ privateState }) => [
          privateState,
          validate(mapping.type, field(privateState, mapping.path)),
        ];
      } else if (mapping.kind === "module") {
        if (
          mapping.version !== 1 ||
          !isAbsolute(mapping.modulePath ?? "") ||
          typeof mapping.exportName !== "string"
        )
          fail("WITNESS");
        const module = await moduleLoader(
          pathToFileURL(mapping.modulePath).href,
        );
        if (module.version !== 1) fail("WITNESS");
        fn = module[mapping.exportName];
      } else fail("WITNESS");
      if (typeof fn !== "function" || fn.constructor?.name === "AsyncFunction")
        fail("WITNESS");
      witnesses[callback.compactName] = (context, ...args) => {
        try {
          if (args.length !== callback.arguments.length) fail("WITNESS");
          const checked = args.map((arg, i) =>
            validate(callback.arguments[i], arg),
          );
          // Preserve the SDK's public Ledger object/prototype; clone only mutable private state.
          const result = fn(
            { ...context, privateState: structuredClone(context.privateState) },
            ...checked,
          );
          if (result instanceof Promise) {
            void result.catch(() => {});
            fail("WITNESS");
          }
          if (
            !Array.isArray(result) ||
            result.length !== 2 ||
            result?.then ||
            result[0] === undefined
          )
            fail("WITNESS");
          const output = validate(callback, result[1]);
          const next = structuredClone(result[0]);
          return [next, output];
        } catch {
          fail("WITNESS");
        }
      };
    }
    return { witnesses, initialPrivateState: state };
  } catch {
    fail("WITNESS");
  }
}
