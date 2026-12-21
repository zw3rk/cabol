// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>
// Licensed under the Apache License, Version 2.0.
//
// Stealth gate for cabol.dev / turbo.cabol.dev: every request (run_worker_first)
// must pass HTTP Basic Auth against env.BASIC_AUTH_CREDS before any static
// asset is served, except the public brand assets in PUBLIC_PATHS
// (og-image.png + favicons, for social cards and iOS Safari). Fails closed
// (503) when the secret is unset. The secret is set out-of-band via
// `wrangler secret put BASIC_AUTH_CREDS`; it is never hardcoded in source.

const REALM = 'Basic realm="CABOL Stealth Preview", charset="UTF-8"';

function baseHeaders(extra = {}) {
  return {
    "Cache-Control": "no-store",
    "X-Robots-Tag": "noindex, nofollow",
    "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
    "Referrer-Policy": "strict-origin-when-cross-origin",
    ...extra,
  };
}

// Public brand assets exempt from Basic Auth so social crawlers render
// cabol.dev cards (og-image.png) and iOS Safari never loops on favicon
// 401s. Everything else stays fail-closed behind the stealth gate.
const PUBLIC_PATHS = new Set([
  "/og-image.png",
  "/favicon.svg",
  "/favicon-32x32.png",
  "/apple-touch-icon.png",
  "/turbo/favicon.svg",
]);

function publicHeaders(assetPath) {
  return {
    "Cache-Control": "public, max-age=3600",
    "X-Content-Type-Options": "nosniff",
    "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
    "Referrer-Policy": "strict-origin-when-cross-origin",
    "Content-Type": mimeFor(assetPath) || "application/octet-stream",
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

function resolveAssetPath(url) {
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
  return assetPath;
}

async function serveAsset(request, env, url, headersFor) {
  const assetPath = resolveAssetPath(url);
  const assetUrl = new URL(url.toString());
  assetUrl.pathname = assetPath;
  const assetReq = new Request(assetUrl.toString(), {
    method: request.method,
    headers: request.headers,
  });
  const upstream = await env.ASSETS.fetch(assetReq);

  const headers = new Headers(upstream.headers);
  for (const [name, value] of Object.entries(headersFor(assetPath))) {
    headers.set(name, value);
  }
  return new Response(upstream.body, {
    status: upstream.status,
    statusText: upstream.statusText,
    headers,
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    // Public brand assets: served unauthenticated (social cards,
    // favicons) with public caching, even before the gate secret is set.
    if (PUBLIC_PATHS.has(url.pathname)) {
      return serveAsset(request, env, url, publicHeaders);
    }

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

    return serveAsset(request, env, url, (assetPath) => {
      const headers = {
        "X-Content-Type-Options": "nosniff",
        "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
        "Referrer-Policy": "strict-origin-when-cross-origin",
        "X-Robots-Tag": "noindex, nofollow",
        "Cache-Control": "private, no-cache",
      };
      const mime = mimeFor(assetPath);
      if (mime) headers["Content-Type"] = mime;
      return headers;
    });
  },
};
