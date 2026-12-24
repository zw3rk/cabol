// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>
// Licensed under the Apache License, Version 2.0.
//
// Public edge worker for cabol.dev / turbo.cabol.dev: enforces HTTPS,
// applies security headers + CSP, routes cabol.dev -> /main and
// turbo.cabol.dev -> /turbo, and sets MIME types and cache lifetimes.

// Applied to EVERY response (200, 301, 404) so no code path can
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
    ...extra,
  };
}

// Long-lived public cache for brand & static font/image assets.
const LONG_CACHE_PATHS = new Set([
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

    // HTTPS upgrade before anything else.
    if (url.protocol === "http:") {
      url.protocol = "https:";
      return new Response(null, {
        status: 301,
        headers: baseHeaders({ Location: url.toString() }),
      });
    }

    const longCache = LONG_CACHE_PATHS.has(url.pathname) || url.pathname.endsWith(".woff2");
    return serveAsset(request, env, url, (assetPath) => {
      const headers = {
        "Cache-Control": longCache ? "public, max-age=3600" : "public, max-age=300",
      };
      const mime = mimeFor(assetPath);
      if (mime) headers["Content-Type"] = mime;
      return headers;
    });
  },
};
