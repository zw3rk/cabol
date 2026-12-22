// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>
// Licensed under the Apache License, Version 2.0.
//
// Stealth gate for cabol.dev / turbo.cabol.dev: every request (run_worker_first)
// must pass HTTP Basic Auth against env.BASIC_AUTH_CREDS before any static
// asset is served, except the public brand assets in PUBLIC_PATHS
// (og-image.png + favicons, for social cards and iOS Safari). Fails closed
// (503) when the secret is unset. The secret is set out-of-band via
// `wrangler secret put BASIC_AUTH_CREDS`; it is never hardcoded in source.
// Plain-HTTP requests are 301-redirected to HTTPS before any credential
// prompt, so Basic Auth never happens over cleartext.

const REALM = 'Basic realm="CABOL Stealth Preview", charset="UTF-8"';

// Applied to EVERY response (200, 301, 401, 404, 503) so no code path can
// serve a headerless page. The CSP is the union of what cabol.dev (inline
// scripts/styles, self fonts), midnight-shootout.html and turbo.cabol.dev
// (Wasm, blob workers, kalxas.rest / Blockfrost connects) legitimately need;
// per-page <meta> CSPs still apply on top (intersection).
const CSP = [
  "default-src 'self'",
  "script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'",
  "worker-src 'self' blob:",
  "connect-src 'self' https://*.kalxas.rest https://*.blockfrost.io",
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' data: blob:",
  "font-src 'self' data:",
  "object-src 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "frame-ancestors 'none'",
].join("; ");

const SECURITY_HEADERS = {
  "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "strict-origin-when-cross-origin",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
  "Content-Security-Policy": CSP,
};

function baseHeaders(extra = {}) {
  return {
    ...SECURITY_HEADERS,
    "Cache-Control": "no-store",
    "X-Robots-Tag": "noindex, nofollow",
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
  "/favicon.ico",
  "/apple-touch-icon.png",
  "/turbo/favicon.svg",
  "/turbo/favicon-32x32.png",
  "/turbo/favicon.ico",
  "/turbo/apple-touch-icon.png",
  "/turbo/og-image.png",
  "/robots.txt",
  "/turbo/robots.txt",
]);

function publicHeaders(assetPath) {
  return {
    ...SECURITY_HEADERS,
    "Cache-Control": "public, max-age=3600",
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
  if (pathname.endsWith(".ico")) return "image/x-icon";
  if (pathname.endsWith(".woff2")) return "font/woff2";
  if (pathname.endsWith(".html")) return "text/html; charset=utf-8";
  if (pathname.endsWith(".css")) return "text/css; charset=utf-8";
  if (pathname.endsWith(".json")) return "application/json; charset=utf-8";
  if (pathname.endsWith(".txt")) return "text/plain; charset=utf-8";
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
  // Browsers probe /favicon.ico by default; serve the staged PNG.
  if (assetPath.endsWith("/favicon.ico"))
    assetPath = assetPath.slice(0, -"/favicon.ico".length) + "/favicon-32x32.png";
  // turbo.cabol.dev social cards share the main og-image.
  if (assetPath === "/turbo/og-image.png") assetPath = "/main/og-image.png";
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
  if (upstream.status !== 200) {
    // Never forge a public cache lifetime or a synthetic Content-Type on
    // an error body: keep the upstream type, forbid caching, still apply
    // the security headers.
    headers.set("Cache-Control", "no-store");
    for (const [name, value] of Object.entries(SECURITY_HEADERS)) {
      headers.set(name, value);
    }
    return new Response(upstream.body, {
      status: upstream.status,
      statusText: upstream.statusText,
      headers,
    });
  }
  for (const [name, value] of Object.entries(headersFor(assetPath))) {
    headers.set(name, value);
  }
  for (const [name, value] of Object.entries(SECURITY_HEADERS)) {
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

    // HTTPS upgrade before anything else: credentials must never be
    // prompted for (or sent) over cleartext HTTP.
    if (url.protocol === "http:") {
      url.protocol = "https:";
      return new Response(null, {
        status: 301,
        headers: baseHeaders({ Location: url.toString() }),
      });
    }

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
        "X-Robots-Tag": "noindex, nofollow",
        "Cache-Control": "private, no-cache",
      };
      const mime = mimeFor(assetPath);
      if (mime) headers["Content-Type"] = mime;
      return headers;
    });
  },
};
