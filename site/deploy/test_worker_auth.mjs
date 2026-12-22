// Unit test for worker.js Basic Auth gate + host routing (no network).
// Run: node site/deploy/test_worker_auth.mjs
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "worker.js"), "utf8");
// Worker source must never hardcode the credential.
if (src.includes("turbo:cabol")) {
  console.error("FAIL worker.js hardcodes credentials");
  process.exit(1);
}
const worker = (await import(`data:text/javascript,${encodeURIComponent(src)}`)).default;

const PAGES = {
  "/main/index.html": "<html><title>CABOL main</title></html>",
  "/turbo/index.html": "<html><title>TurboCABOL</title></html>",
  "/turbo/turbo_c.wasm": "\x00asm-fake",
  "/turbo/cabol_browser_worker.bc.js": "// fake bundle",
  "/main/favicon.svg": "<svg></svg>",
  "/main/favicon-32x32.png": "\x89PNG\r\n\x1a\n-fake-32",
  "/main/apple-touch-icon.png": "\x89PNG\r\n\x1a\n-fake-touch",
  "/main/og-image.png": "\x89PNG\r\n\x1a\n-fake-og-image",
  "/main/midnight-shootout.html": "<html><title>Midnight</title></html>",
  "/turbo/favicon.svg": "<svg>turbo</svg>",
  "/turbo/runtime/session.js": "// runtime session",
  "/main/robots.txt": "User-agent: *\nDisallow: /\n",
  "/turbo/robots.txt": "User-agent: *\nDisallow: /\n",
  "/turbo/favicon-32x32.png": "\x89PNG\r\n\x1a\n-fake32",
  "/turbo/apple-touch-icon.png": "\x89PNG\r\n\x1a\n-faketouch",
};

const env = {
  BASIC_AUTH_CREDS: "turbo:cabol",
  ASSETS: {
    async fetch(req) {
      const p = new URL(req.url).pathname;
      if (!(p in PAGES)) return new Response("Not Found", { status: 404 });
      return new Response(PAGES[p], {
        status: 200,
        headers: { "content-type": "application/octet-stream" },
      });
    },
  },
};

let passed = 0, failed = 0;
function check(name, cond) {
  if (cond) { passed++; console.log(`PASS ${name}`); }
  else { failed++; console.log(`FAIL ${name}`); }
}
const b64 = (s) => Buffer.from(s).toString("base64");
async function call(url, creds, envOverride = env) {
  const headers = {};
  if (creds !== undefined) headers.Authorization = `Basic ${b64(creds)}`;
  return worker.fetch(new Request(url, { headers }), envOverride);
}

// missing auth -> 401 + WWW-Authenticate: Basic
let r = await call("https://cabol.dev/");
check("missing auth cabol.dev -> 401", r.status === 401);
check("missing auth WWW-Authenticate Basic", (r.headers.get("WWW-Authenticate") || "").startsWith("Basic"));
check("missing auth X-Robots-Tag noindex", r.headers.get("X-Robots-Tag") === "noindex, nofollow");
check("missing auth Cache-Control no-store", r.headers.get("Cache-Control") === "no-store");

// wrong auth -> 401 (also on turbo host, and near-miss secrets)
r = await call("https://turbo.cabol.dev/", "turbo:wrong");
check("wrong auth turbo -> 401", r.status === 401);
r = await call("https://cabol.dev/", "turbo:cabo");
check("short-prefix auth cabol.dev -> 401", r.status === 401);
r = await call("https://cabol.dev/", "turbo:cabolx");
check("longer auth cabol.dev -> 401", r.status === 401);

// static asset must also be gated (run_worker_first semantics)
r = await call("https://turbo.cabol.dev/cabol_browser_worker.bc.js");
check("unauthenticated .bc.js -> 401", r.status === 401);

// valid auth -> 200 both hosts
r = await call("https://cabol.dev/", "turbo:cabol");
check("valid cabol.dev / -> 200", r.status === 200);
check("valid cabol.dev body is main", (await r.text()).includes("CABOL main"));
check("valid cabol.dev nosniff", r.headers.get("X-Content-Type-Options") === "nosniff");
check("valid cabol.dev robots noindex", r.headers.get("X-Robots-Tag") === "noindex, nofollow");

r = await call("https://turbo.cabol.dev/", "turbo:cabol");
check("valid turbo.cabol.dev / -> 200", r.status === 200);
check("valid turbo body is turbo", (await r.text()).includes("TurboCABOL"));

r = await call("https://turbo.cabol.dev/turbo.wasm", "turbo:cabol");
check("valid turbo.wasm -> 200", r.status === 200);
check("turbo.wasm MIME application/wasm", r.headers.get("Content-Type") === "application/wasm");

r = await call("https://turbo.cabol.dev/cabol_browser_worker.bc.js", "turbo:cabol");
check("valid bc.js -> 200 JS MIME", r.status === 200 && (r.headers.get("Content-Type") || "").startsWith("application/javascript"));

r = await call("https://cabol.dev/favicon.svg", "turbo:cabol");
check("valid favicon.svg -> 200 svg MIME", r.status === 200 && r.headers.get("Content-Type") === "image/svg+xml");

// Public brand assets: exempt from Basic Auth (social cards + iOS
// favicon loop), served with public caching; everything else gated.
r = await call("https://cabol.dev/og-image.png");
check("unauthenticated og-image.png -> 200 (public)", r.status === 200 && r.headers.get("Content-Type") === "image/png");
check("unauthenticated og-image.png public cache", r.headers.get("Cache-Control") === "public, max-age=3600");
check("unauthenticated og-image.png nosniff", r.headers.get("X-Content-Type-Options") === "nosniff");
check("unauthenticated og-image.png HSTS", (r.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000"));
r = await call("https://cabol.dev/og-image.png", "turbo:cabol");
check("valid og-image.png -> 200 image/png MIME", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://cabol.dev/favicon.svg");
check("unauthenticated favicon.svg -> 200 svg MIME", r.status === 200 && r.headers.get("Content-Type") === "image/svg+xml");
check("unauthenticated favicon.svg public cache", r.headers.get("Cache-Control") === "public, max-age=3600");
r = await call("https://cabol.dev/favicon-32x32.png");
check("unauthenticated favicon-32x32.png -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://cabol.dev/apple-touch-icon.png");
check("unauthenticated apple-touch-icon.png -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
// R2-15: browsers probe /favicon.ico by default; it must be public
// (rewritten to the staged PNG), never a 401 auth loop.
r = await call("https://cabol.dev/favicon.ico");
check("unauthenticated favicon.ico -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
check("unauthenticated favicon.ico public cache", r.headers.get("Cache-Control") === "public, max-age=3600");
r = await call("https://turbo.cabol.dev/favicon.ico");
check("unauthenticated turbo favicon.ico -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://turbo.cabol.dev/favicon.svg");
check("unauthenticated turbo favicon.svg -> 200", r.status === 200 && (await r.text()).includes("turbo"));
r = await call("https://cabol.dev/midnight-shootout.html");
check("unauthenticated midnight-shootout.html -> 401", r.status === 401);
r = await call("https://cabol.dev/midnight-shootout.html", "turbo:cabol");
check("valid midnight-shootout.html -> 200", r.status === 200);
r = await call("https://cabol.dev/", "turbo:cabol");
check("valid cabol.dev HSTS", (r.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000; includeSubDomains"));
check("valid cabol.dev Referrer-Policy strict-origin", r.headers.get("Referrer-Policy") === "strict-origin-when-cross-origin");

// turbo runtime modules: /runtime/* on turbo.cabol.dev maps to
// /turbo/runtime/* (Pass #2 F1); gated like every other asset.
r = await call("https://turbo.cabol.dev/runtime/session.js");
check("unauthenticated /runtime/session.js -> 401", r.status === 401);
r = await call("https://turbo.cabol.dev/runtime/session.js", "turbo:cabol");
check("valid /runtime/session.js -> 200 via /turbo/runtime/", r.status === 200 && (await r.text()).includes("runtime session"));
check("valid /runtime/session.js JS MIME", (r.headers.get("Content-Type") || "").startsWith("application/javascript"));

// Staged-tree regression (only when build_deploy.sh has staged public/):
// every ../runtime/*.js import in staged turbo resolves on disk.
const stagedTurbo = join(here, "public", "turbo");
if (existsSync(join(stagedTurbo, "index.html"))) {
  const missing = [];
  for (const name of readdirSync(stagedTurbo)) {
    if (!name.endsWith(".js")) continue;
    const text = readFileSync(join(stagedTurbo, name), "utf8");
    for (const dep of new Set(text.match(/\.\.\/runtime\/[A-Za-z0-9_.-]+\.js/g) || [])) {
      if (!existsSync(join(stagedTurbo, "runtime", dep.split("/").pop()))) {
        missing.push(`${name} -> ${dep}`);
      }
    }
  }
  check(`staged turbo ../runtime imports resolve (${missing.length} missing)`, missing.length === 0);
  if (missing.length) console.log("  missing:", missing.join(", "));
  check("staged turbo runtime/session.js exists", existsSync(join(stagedTurbo, "runtime", "session.js")));
} else {
  console.log("SKIP staged turbo runtime check (public/ not staged)");
}

// workers.dev preview host routes to main
r = await call("https://cabol-dev.example.workers.dev/", "turbo:cabol");
check("workers.dev preview -> main 200", r.status === 200 && (await r.text()).includes("CABOL main"));

// unset secret -> 503 fail-closed (even with valid-looking auth)
const noSecret = { ASSETS: env.ASSETS };
r = await call("https://cabol.dev/", "turbo:cabol", noSecret);
check("unset secret -> 503 fail-closed", r.status === 503);
check("unset secret robots noindex", r.headers.get("X-Robots-Tag") === "noindex, nofollow");
r = await call("https://turbo.cabol.dev/", undefined, { ...noSecret, BASIC_AUTH_CREDS: "" });
check("empty secret -> 503 fail-closed", r.status === 503);

// HTTPS redirect BEFORE Basic Auth: no credential prompt over cleartext.
r = await call("http://cabol.dev/");
check("http cabol.dev -> 301", r.status === 301);
check("http redirect Location https", (r.headers.get("Location") || "").startsWith("https://cabol.dev/"));
r = await call("http://turbo.cabol.dev/turbo_c.js", "turbo:cabol");
check("http with creds still 301 before auth", r.status === 301 && (r.headers.get("Location") || "").includes("https://turbo.cabol.dev/turbo_c.js"));
check("301 has HSTS", (r.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000; includeSubDomains"));

// Security headers on 200, 401, 404, 503.
function hasSecurity(resp) {
  const csp = resp.headers.get("Content-Security-Policy") || "";
  return resp.headers.get("X-Frame-Options") === "DENY"
    && csp.includes("frame-ancestors 'none'")
    && resp.headers.get("X-Content-Type-Options") === "nosniff"
    && (resp.headers.get("Permissions-Policy") || "").includes("camera=()")
    && (resp.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000; includeSubDomains")
    && resp.headers.get("Referrer-Policy") === "strict-origin-when-cross-origin";
}
r = await call("https://cabol.dev/", "turbo:cabol");
check("200 security headers", hasSecurity(r));
r = await call("https://cabol.dev/");
check("401 security headers", r.status === 401 && hasSecurity(r));
r = await call("https://cabol.dev/", "turbo:cabol", noSecret);
check("503 security headers", r.status === 503 && hasSecurity(r));

// 404 (authenticated, missing asset): security headers, NO public cache,
// NO forged image/png content type.
r = await call("https://cabol.dev/no-such-page.html", "turbo:cabol");
check("missing asset -> 404", r.status === 404);
check("404 security headers", hasSecurity(r));
check("404 not publicly cached", r.headers.get("Cache-Control") !== "public, max-age=3600");
check("404 no forged image/png", !(r.headers.get("Content-Type") || "").includes("image/png"));

// Public-path 404 must also not be cached/forged.
r = await call("https://cabol.dev/favicon-32x32.png");
check("public favicon 200 (staged in PAGES)", r.status === 200);

// turbo og-image rewrites to the main asset.
r = await call("https://turbo.cabol.dev/og-image.png");
check("turbo og-image.png -> 200 image/png via /main rewrite", r.status === 200 && r.headers.get("Content-Type") === "image/png");

// robots.txt public on both hosts.
r = await call("https://cabol.dev/robots.txt");
check("main robots.txt public 200", r.status === 200);
r = await call("https://turbo.cabol.dev/robots.txt");
check("turbo robots.txt public 200", r.status === 200);

// Staged brand assets exist on disk when public/ has been built.
const stagedMain = join(here, "public", "main");
if (existsSync(join(stagedMain, "index.html"))) {
  for (const f of ["favicon-32x32.png", "apple-touch-icon.png", "og-image.png", "robots.txt"]) {
    check(`staged main/${f} exists`, existsSync(join(stagedMain, f)));
    check(`staged turbo/${f} exists`, existsSync(join(stagedTurbo, f)));
  }
  check("staged turbo has no stale turbo.wasm duplicate", !existsSync(join(stagedTurbo, "turbo.wasm")));
  check("staged turbo turbo_c.wasm exists", existsSync(join(stagedTurbo, "turbo_c.wasm")));
} else {
  console.log("SKIP staged brand asset checks (public/ not staged)");
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
