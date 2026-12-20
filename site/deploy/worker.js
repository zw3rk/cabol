// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>
// Licensed under the Apache License, Version 2.0.
//
// Stealth gate for cabol.dev / turbo.cabol.dev: every request (run_worker_first)
// must pass HTTP Basic Auth against env.BASIC_AUTH_CREDS before any static
// asset is served. Fails closed (503) when the secret is unset. The secret is
// set out-of-band via `wrangler secret put BASIC_AUTH_CREDS`; it is never
// hardcoded in source.

const REALM = 'Basic realm="CABOL Stealth Preview", charset="UTF-8"';

function baseHeaders(extra = {}) {
  return {
    "Cache-Control": "no-store",
    "X-Robots-Tag": "noindex, nofollow",
    ...extra,
  };
}

// Constant-time comparison: XOR-accumulate over the max length so neither
// length nor prefix matches short-circuit. Length difference is folded in.
function constantTimeEqual(a, b) {
  const enc = new TextEncoder();
  const ba = enc.encode(a);
  const bb = enc.encode(b);
  const max = Math.max(ba.length, bb.length, 1);
  let diff = ba.length ^ bb.length;
  for (let i = 0; i < max; i++) {
    const x = i < ba.length ? ba[i] : 0;
    const y = i < bb.length ? bb[i] : 0;
    diff |= x ^ y;
  }
  return diff === 0;
}

function parseBasicAuth(request) {
  const header = request.headers.get("Authorization") || "";
  if (!header.startsWith("Basic ")) return null;
  try {
    return atob(header.slice(6).trim());
  } catch {
    return null;
  }
}

function mimeFor(pathname) {
  if (pathname.endsWith(".wasm")) return "application/wasm";
  if (pathname.endsWith(".js") || pathname.endsWith(".mjs"))
    return "application/javascript; charset=utf-8";
  if (pathname.endsWith(".svg")) return "image/svg+xml";
  if (pathname.endsWith(".png")) return "image/png";
  if (pathname.endsWith(".woff2")) return "font/woff2";
  if (pathname.endsWith(".html")) return "text/html; charset=utf-8";
  if (pathname.endsWith(".css")) return "text/css; charset=utf-8";
  if (pathname.endsWith(".json")) return "application/json; charset=utf-8";
  return null;
}

export default {
  async fetch(request, env) {
    const expected = env.BASIC_AUTH_CREDS;
    if (!expected) {
      return new Response("Service Unavailable", {
        status: 503,
        headers: baseHeaders(),
      });
    }

    const provided = parseBasicAuth(request);
    if (provided === null || !constantTimeEqual(provided, expected)) {
      return new Response("Unauthorized", {
        status: 401,
        headers: baseHeaders({ "WWW-Authenticate": REALM }),
      });
    }

    const url = new URL(request.url);
    const isTurbo = url.hostname === "turbo.cabol.dev";
    const prefix = isTurbo ? "/turbo" : "/main";

    let assetPath = url.pathname;
    if (assetPath === "/" || assetPath === "") {
      assetPath = `${prefix}/index.html`;
    } else if (isTurbo) {
      assetPath = assetPath.startsWith("/turbo/")
        ? assetPath
        : `${prefix}${assetPath}`;
    } else {
      assetPath = assetPath.startsWith("/main/")
        ? assetPath
        : assetPath.startsWith("/turbo/")
          ? assetPath
          : `${prefix}${assetPath}`;
    }
    // Canonical wasm name used by the preview loader.
    if (assetPath === "/turbo/turbo.wasm") assetPath = "/turbo/turbo_c.wasm";

    const assetUrl = new URL(url.toString());
    assetUrl.pathname = assetPath;
    const assetReq = new Request(assetUrl.toString(), {
      method: request.method,
      headers: request.headers,
    });
    const upstream = await env.ASSETS.fetch(assetReq);

    const headers = new Headers(upstream.headers);
    const mime = mimeFor(assetPath);
    if (mime) headers.set("Content-Type", mime);
    headers.set("X-Content-Type-Options", "nosniff");
    headers.set("Referrer-Policy", "no-referrer");
    headers.set("X-Robots-Tag", "noindex, nofollow");
    headers.set("Cache-Control", "private, no-cache");

    return new Response(upstream.body, {
      status: upstream.status,
      statusText: upstream.statusText,
      headers,
    });
  },
};
