// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFile } from "node:fs/promises";
import { resolve, isAbsolute } from "node:path";
import { isIP } from "node:net";

const messages = Object.freeze({
  INPUT: ["Invalid runtime input", 2],
  ENVIRONMENT: ["Runtime environment unavailable", 4],
  PACKAGE: ["Invalid contract package", 3],
  REJECT: ["Contract execution rejected", 5],
  PENDING: ["Transaction outcome unresolved", 7],
  CHAIN: ["Transaction failed on chain", 6],
  INTERNAL: ["Runtime operation failed", 1],
  RESERVED: ["Dependent state is reserved by an unresolved operation", 7],
  REVISION: ["Private state revision conflict", 7],
  WITNESS: ["Invalid witness callback or value", 2],
});
export class RuntimeError extends Error {
  constructor(kind = "INTERNAL") {
    const [message, exitCode] = messages[kind] ?? messages.INTERNAL;
    super(message);
    this.code = `MIDNIGHT-PRODUCT-${kind}`;
    this.exitCode = exitCode;
  }
}
// Never copy SDK messages, stack traces, URLs, causes, or arbitrary error fields.
export function redactError({ error }) {
  const kind =
    error instanceof RuntimeError
      ? error.code?.replace("MIDNIGHT-PRODUCT-", "")
      : null;
  const known = Object.hasOwn(messages, kind ?? "") ? kind : "ENVIRONMENT";
  return {
    code: `MIDNIGHT-PRODUCT-${known}`,
    message: messages[known][0],
    exitCode: messages[known][1],
  };
}
/** The pinned SDK wraps executor failures in Error -> ContractRuntimeError ->
 * CompactError. CompactError also describes type/configuration defects, so
 * only known assertions and loader-authorized empty-map reads are
 * rejections. No SDK diagnostic text or cause reaches public results. */
function mapAbsenceContext(context) {
  const c1 = context?.kind === 'c1-map-absence-read' &&
    context.capabilityId === 'c1-map-bytes32-uint64-v1' &&
    context.queryShape === 'present-read';
  const c2 = context?.kind === 'c2-map-absence-read' &&
    context.capabilityId === 'c2-map-rmw-bytes32-uint64-v1' &&
    ['present-read', 'credit-present-read', 'debit-present-read'].includes(context.queryShape);
  const c3 = context?.kind === 'c3-map-absence-read' &&
    context.capabilityId === 'c3-map-guarded-rmw-bytes32-uint64-v1' &&
    ['present-read', 'guarded-credit-present-read',
      'guarded-debit-present-read'].includes(context.queryShape);
  const c4 = context?.kind === 'c4-map-absence-read' &&
    context.capabilityId === 'c4-map-transfer-bytes32-uint64-v1' &&
    ['present-read', 'transfer-present-read'].includes(context.queryShape);
  const c5 = context?.kind === 'c5-map-absence-read' &&
    context.capabilityId === 'c5-map-cross-cell-transfer-bytes32-uint64-v1' &&
    ['cell0-present-read', 'cell1-present-read',
      'cross-cell-transfer-present-read'].includes(context.queryShape);
  const c7 = context?.kind === 'c7-map-absence-read' &&
    context.capabilityId === 'c7-map-guarded-transfer-bytes32-uint64-v1' &&
    ['present-read', 'guarded-transfer-present-read'].includes(context.queryShape);
  const c8 = context?.kind === 'c8-map-absence-read' &&
    context.capabilityId === 'c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1' &&
    ['guarded-cross-cell-transfer-present-read', 'cell0-present-read', 'cell1-present-read']
      .includes(context.queryShape);
  return (c1 || c2 || c3 || c4 || c5 || c7 || c8) &&
    ((c5 || c8) ? (context.queryShape === 'cross-cell-transfer-present-read' ||
      context.queryShape === 'guarded-cross-cell-transfer-present-read'
      ? JSON.stringify(context.cells) === '[0,1]'
      : [0, 1].includes(context.cell)) : context.cell === 0) &&
    context.keyWidth === 32 && context.valueWidth === 8 &&
    typeof context.compactName === 'string' && context.compactName.length > 0;
}
export async function localTransactionError(error, { preparing = false,
  preparationErrorContext = null } = {}) {
  if (error instanceof RuntimeError) {
    const safe = redactError({ error });
    return new RuntimeError(
      safe.exitCode === 6 ? "ENVIRONMENT" : safe.code.slice("MIDNIGHT-PRODUCT-".length),
    );
  }
  if (preparing) {
    try {
      const [{ CompactError }, { ContractRuntimeError }] = await Promise.all([
        import("@midnight-ntwrk/compact-runtime"),
        import("@midnight-ntwrk/compact-js/effect/ContractRuntimeError"),
      ]);
      const cause = error instanceof CompactError
        ? error
        : error instanceof Error && error.cause instanceof ContractRuntimeError
          ? error.cause.cause
          : null;
      if (cause instanceof CompactError && cause.message === 'Error: expected a cell, received null' &&
          mapAbsenceContext(preparationErrorContext)) return new RuntimeError('REJECT');
      if (
        cause instanceof CompactError && typeof cause.message === "string" &&
        cause.message.startsWith("failed assert: ")
      ) return new RuntimeError("REJECT");
    } catch {
      // Missing SDK or an unrecognized error remains an environment failure.
    }
  }
  return new RuntimeError("ENVIRONMENT");
}

export function fail(kind) {
  throw new RuntimeError(kind);
}
export function identifier(value) {
  if (
    typeof value !== "string" ||
    !value.length ||
    value.length > 512 ||
    /[\x00-\x1f]/.test(value)
  )
    fail("INPUT");
  return value;
}
export async function readSecret({ path }) {
  try {
    if (!isAbsolute(path)) fail("INPUT");
    const value = (await readFile(path, "utf8")).trim();
    if (!value) fail("ENVIRONMENT");
    return value;
  } catch {
    fail("ENVIRONMENT");
  }
}
export const runtimePins = Object.freeze({
  nodeMajor: 24,
  compactRuntime: "0.16.0",
  compactJs: "2.5.0",
  midnightJs: "4.0.4",
  walletFacade: "3.0.0",
  proofServer: "8.0.3",
});
const serializerRevision = "b3551952593f44e82308ca4802bfb849453ea199";
/** Public profile/registry labels remain stable; local compose uses the
 * ledger's undeployed network identity. Only these released targets qualify. */
export function sdkNetworkId({ profile }) {
  if (profile?.networkId === "devnet") return "undeployed";
  if (profile?.networkId === "preprod") return "preprod";
  fail("ENVIRONMENT");
}
export function validateProfile({ profile, network, requireWallet = false }) {
  if (
    !profile ||
    profile.format !== "cabol-midnight-profile" ||
    profile.version !== 1
  )
    fail("INPUT");
  identifier(profile.networkId);
  identifier(profile.name);
  if (network !== undefined && profile.networkId !== network) fail("INPUT");
  if (!["devnet", "preprod"].includes(profile.networkId)) fail("ENVIRONMENT");
  for (const [key, value] of Object.entries(runtimePins))
    if (profile.runtime?.[key] !== value) fail("ENVIRONMENT");
  if (
    profile.zkir?.version !== "2.1.0" ||
    profile.serializer?.kind !== "cabol-ocaml" ||
    profile.serializer?.format !== "ir-source-v2" ||
    profile.serializer?.major !== 2 ||
    profile.serializer?.minor !== profile.irMinor ||
    (profile.serializer?.revision !== undefined &&
      profile.serializer.revision !== serializerRevision) ||
    profile.irMinor !== 0
  )
    fail("ENVIRONMENT");
  if (profile.nativeVerifier !== undefined) {
    const pin = profile.nativeVerifier;
    if (!pin || typeof pin !== "object" || Array.isArray(pin) ||
        typeof pin.path !== "string" || !isAbsolute(pin.path) ||
        typeof pin.sha256 !== "string" || !/^[0-9a-f]{64}$/.test(pin.sha256) ||
        pin.sourceRevision !== "615be91b079ed8df4026c1fd75352ea6d49de1a4")
      fail("ENVIRONMENT");
  }
  const genesisState = profile.wallet?.genesisState;
  if (genesisState !== undefined) {
    if (!genesisState || typeof genesisState !== "object" || Array.isArray(genesisState) ||
        typeof genesisState.path !== "string" || !isAbsolute(genesisState.path) ||
        typeof genesisState.sha256 !== "string" || !/^[0-9a-f]{64}$/.test(genesisState.sha256) ||
        typeof genesisState.genesisHash !== "string" || !/^[0-9a-f]{64}$/.test(genesisState.genesisHash))
      fail("INPUT");
    if (profile.networkId !== "devnet") fail("ENVIRONMENT");
    let rpc;
    try { rpc = new URL(profile.endpoints?.rpc); } catch { fail("INPUT"); }
    const host = rpc.hostname.toLowerCase().replace(/^\[|\]$/g, "");
    const loopback = host === "localhost" || host === "::1" ||
      (isIP(host) === 4 && host.startsWith("127."));
    if (!loopback || rpc.username || rpc.password || rpc.search || rpc.hash || profile.credentials?.rpc)
      fail("ENVIRONMENT");
  }
  for (const key of ["rpc", "indexer", "indexerWS", "proofServer"]) {
    try {
      const u = new URL(profile.endpoints?.[key]);
      if (
        !(
          key === "indexerWS"
            ? ["ws:", "wss:"]
            : ["http:", "https:", "ws:", "wss:"]
        ).includes(u.protocol)
      )
        fail("INPUT");
    } catch {
      fail("INPUT");
    }
  }
  for (const key of ["toolSeconds", "walletSyncSeconds", "transactionSeconds"])
    if (
      !Number.isSafeInteger(profile.timeouts?.[key]) ||
      profile.timeouts[key] < 1
    )
      fail("INPUT");
  for (const [endpoint, ref] of Object.entries(profile.credentials ?? {}))
    if (
      !["rpc", "indexer", "indexerWS", "proofServer"].includes(endpoint) ||
      !ref ||
      typeof ref !== "object" ||
      !isAbsolute(ref.tokenFile ?? "") ||
      Boolean(ref.header) === Boolean(ref.queryParameter) ||
      !/^[-A-Za-z0-9_]+$/.test(ref.header ?? ref.queryParameter ?? "")
    )
      fail("INPUT");
  const kinds = profile.wallet?.tokenKindsToBalance;
  if (
    kinds !== undefined &&
    (!Array.isArray(kinds) ||
      !kinds.length ||
      new Set(kinds).size !== kinds.length ||
      kinds.some((x) => !["shielded", "unshielded", "dust"].includes(x)))
  )
    fail("INPUT");
  if (requireWallet)
    for (const key of ["seedFile", "passwordFile"])
      if (!isAbsolute(profile.wallet?.[key] ?? "")) fail("ENVIRONMENT");
  const normalized = structuredClone(profile);
  normalized.serializer.revision ??= serializerRevision;
  return normalized;
}
/** Explicit path > active profile > canonical/legacy environment > installed default. */
export async function loadProfile({
  stateDirectory,
  profilePath,
  network,
  env = process.env,
  requireWallet = false,
}) {
  try {
    let selected = profilePath;
    if (network && !["devnet", "preprod"].includes(network)) fail("INPUT");
    if (!selected && network)
      selected = resolve(
        stateDirectory,
        "profiles",
        `${identifier(network)}.json`,
      );
    if (!selected) {
      try {
        const active = JSON.parse(
          await readFile(
            resolve(stateDirectory, "profiles", "active.json"),
            "utf8",
          ),
        );
        selected = active.profilePath;
        if (!isAbsolute(selected ?? "")) fail("INPUT");
      } catch (e) {
        if (e.code !== "ENOENT") throw e;
      }
    }
    selected ??=
      env.CABOL_MIDNIGHT_PROFILE ??
      env.CABOL_MIDNIGHT_OFFICIAL_PROFILE ??
      env.CABOL_MIDNIGHT_DEFAULT_PROFILE;
    if (!selected) fail("ENVIRONMENT");
    return validateProfile({
      profile: JSON.parse(await readFile(selected, "utf8")),
      network,
      requireWallet,
    });
  } catch (e) {
    if (e instanceof RuntimeError) throw e;
    fail("ENVIRONMENT");
  }
}
/** Explicit credential file references are resolved only at provider startup. */
export async function credentialHeaders({ profile, endpoint }) {
  const ref = profile.credentials?.[endpoint];
  return ref?.header
    ? { [ref.header]: await readSecret({ path: ref.tokenFile }) }
    : {};
}
export async function endpointUrl({ profile, endpoint }) {
  const url = new URL(profile.endpoints[endpoint]),
    ref = profile.credentials?.[endpoint];
  if (ref?.queryParameter)
    url.searchParams.set(
      ref.queryParameter,
      await readSecret({ path: ref.tokenFile }),
    );
  return url.href;
}
export async function withDeadline({ deadlineEpochMs, action }) {
  const remaining = deadlineEpochMs - Date.now();
  if (!Number.isSafeInteger(deadlineEpochMs) || remaining <= 0) fail("PENDING");
  const controller = new AbortController();
  let timer;
  try {
    return await Promise.race([
      Promise.resolve().then(() => action(controller.signal)),
      new Promise((_, reject) => {
        timer = setTimeout(
          () => {
            controller.abort();
            reject(new RuntimeError("PENDING"));
          },
          Math.min(remaining, 2147483647),
        );
      }),
    ]);
  } finally {
    clearTimeout(timer);
  }
}
