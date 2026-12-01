// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { createHash } from "node:crypto";
import { constants as fsConstants } from "node:fs";
import { lstat, open } from "node:fs/promises";
import { isIP } from "node:net";
import { fail } from "./config.mjs";

const MAX_GENESIS_BYTES = 64 * 1024 * 1024;
const RPC_TIMEOUT_MS = 5000;
const MAX_RPC_BYTES = 4096;
const ignoreSocketError = () => {};

function loopbackRpcUrl(value) {
  let url;
  try { url = new URL(value); } catch { fail("ENVIRONMENT"); }
  const hostname = url.hostname.toLowerCase().replace(/^\[|\]$/g, "");
  const local = hostname === "localhost" || hostname === "::1" ||
    (isIP(hostname) === 4 && hostname.startsWith("127."));
  if (!local || !["http:", "https:", "ws:", "wss:"].includes(url.protocol) ||
      url.username || url.password || url.search || url.hash) fail("ENVIRONMENT");
  return url;
}

async function readBoundedGenesis({ path, sha256 }) {
  let handle;
  try {
    const pathStat = await lstat(path);
    if (!pathStat.isFile() || !Number.isInteger(fsConstants.O_NOFOLLOW))
      fail("ENVIRONMENT");
    handle = await open(path, fsConstants.O_RDONLY | fsConstants.O_NOFOLLOW | fsConstants.O_NONBLOCK);
    const before = await handle.stat();
    if (!before.isFile() || before.size < 1 || before.size > MAX_GENESIS_BYTES)
      fail("ENVIRONMENT");
    const buffer = Buffer.alloc(MAX_GENESIS_BYTES + 1);
    let offset = 0;
    while (offset < buffer.length) {
      const { bytesRead } = await handle.read(buffer, offset, buffer.length - offset, offset);
      if (bytesRead === 0) break;
      offset += bytesRead;
    }
    const after = await handle.stat();
    if (offset < 1 || offset > MAX_GENESIS_BYTES || !after.isFile() ||
        after.size !== offset || before.dev !== after.dev || before.ino !== after.ino)
      fail("ENVIRONMENT");
    const bytes = buffer.subarray(0, offset);
    if (createHash("sha256").update(bytes).digest("hex") !== sha256)
      fail("ENVIRONMENT");
    return bytes;
  } catch (error) {
    if (error?.code?.startsWith("MIDNIGHT-PRODUCT-")) throw error;
    fail("ENVIRONMENT");
  } finally {
    await handle?.close().catch(() => {});
  }
}

function rpcWebSocketUrl(value) {
  const url = loopbackRpcUrl(value);
  if (url.protocol === "http:") url.protocol = "ws:";
  else if (url.protocol === "https:") url.protocol = "wss:";
  return url;
}

async function fetchGenesisHash({ url, WebSocket, signal }) {
  if (signal?.aborted) fail("ENVIRONMENT");
  return await new Promise((resolve, reject) => {
    let socket;
    let timer;
    let settled = false;
    const cleanup = () => {
      clearTimeout(timer);
      signal?.removeEventListener("abort", onAbort);
      if (socket) {
        // In pinned ws 8.18.1, CONNECTING sockets can have transferred their
        // transport to `_req.socket` before `_socket` is set for WebSocket use.
        const handshakeRequest = socket.readyState === 0 ? socket._req : null;
        socket.removeAllListeners();
        // ws emits an asynchronous error when close/terminate aborts a
        // connection that has not completed its handshake. Keep a sink until
        // close so cleanup cannot turn that expected error into a process crash.
        socket.on("error", ignoreSocketError);
        if (socket.readyState === 3) socket.removeAllListeners();
        else socket.once("close", () => socket.removeAllListeners());
        if (handshakeRequest) {
          try { handshakeRequest.abort(); } catch {}
          try { handshakeRequest.socket?.destroy(); } catch {}
        }
        try { socket.close(); } catch {}
        try { socket.terminate(); } catch {}
      }
    };
    const finish = (error, value) => {
      if (settled) return;
      settled = true;
      cleanup();
      error ? reject(error) : resolve(value);
    };
    const onAbort = () => finish(new Error("aborted"));
    try {
      socket = new WebSocket(url, { maxPayload: MAX_RPC_BYTES });
      timer = setTimeout(() => finish(new Error("timeout")), RPC_TIMEOUT_MS);
      timer.unref?.();
      signal?.addEventListener("abort", onAbort, { once: true });
      socket.once("open", () => {
        socket.send(JSON.stringify({ jsonrpc: "2.0", id: "cabol-genesis", method: "chain_getBlockHash", params: [0] }));
      });
      socket.once("message", (data, isBinary) => {
        try {
          if (isBinary) throw new Error("binary");
          const raw = Buffer.isBuffer(data) ? data : Buffer.from(data);
          if (raw.length > MAX_RPC_BYTES) throw new Error("oversize");
          const message = JSON.parse(raw.toString("utf8"));
          if (message?.jsonrpc !== "2.0" || message.id !== "cabol-genesis" ||
              message.error !== undefined || typeof message.result !== "string" ||
              !/^(?:0x)?[0-9a-f]{64}$/.test(message.result)) throw new Error("response");
          finish(null, message.result.replace(/^0x/, ""));
        } catch { finish(new Error("response")); }
      });
      socket.once("error", () => finish(new Error("socket")));
      socket.once("close", () => { if (!settled) finish(new Error("closed")); });
    } catch { finish(new Error("socket")); }
  }).catch(() => fail("ENVIRONMENT"));
}

/** Validate a generated ledger state and bind it to the node before any wallet secret is read. */
export async function loadGenesisParameters({
  profile,
  signal,
  importModule = (specifier) => import(specifier),
  connectGenesisHash = fetchGenesisHash,
}) {
  const binding = profile?.wallet?.genesisState;
  if (!binding) return undefined;
  try {
    if (profile.networkId !== "devnet") fail("ENVIRONMENT");
    const rpcUrl = rpcWebSocketUrl(profile.endpoints?.rpc);
    const bytes = await readBoundedGenesis(binding);
    const ledger = await importModule("@midnight-ntwrk/ledger-v8");
    const state = ledger.LedgerState.deserialize(bytes);
    if (!state || typeof state.serialize !== "function" || !state.parameters || !state.parameters.dust)
      fail("ENVIRONMENT");
    const canonical = Buffer.from(state.serialize());
    if (!canonical.equals(bytes)) fail("ENVIRONMENT");
    const [{ WebSocket }] = await Promise.all([importModule("ws")]);
    const genesisHash = await connectGenesisHash({
      url: rpcUrl,
      WebSocket,
      signal,
    });
    if (genesisHash !== binding.genesisHash) fail("ENVIRONMENT");
    return { ledgerParameters: state.parameters, dustParameters: state.parameters.dust };
  } catch (error) {
    if (error?.code?.startsWith("MIDNIGHT-PRODUCT-")) throw error;
    fail("ENVIRONMENT");
  }
}

export const genesisParameterLimits = Object.freeze({
  maxBytes: MAX_GENESIS_BYTES,
  rpcTimeoutMs: RPC_TIMEOUT_MS,
  maxRpcBytes: MAX_RPC_BYTES,
});
