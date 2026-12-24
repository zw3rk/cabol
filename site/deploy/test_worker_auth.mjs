// Unit test for worker.js public routing, MIME types, caching, and security headers (no network).
// Run: node site/deploy/test_worker_auth.mjs
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const here = dirname(fileURLToPath(import.meta.url));
const src = readFileSync(join(here, "worker.js"), "utf8");
if (src.includes("BASIC_AUTH_CREDS") || src.includes("WWW-Authenticate")) {
  console.error("FAIL worker.js still contains Basic Auth gate");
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
  "/main/robots.txt": "User-agent: *\nAllow: /\n",
  "/turbo/robots.txt": "User-agent: *\nAllow: /\n",
  "/turbo/favicon-32x32.png": "\x89PNG\r\n\x1a\n-fake32",
  "/turbo/apple-touch-icon.png": "\x89PNG\r\n\x1a\n-faketouch",
};

const env = {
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
async function call(url, envOverride = env) {
  return worker.fetch(new Request(url), envOverride);
}

// Public access on both hosts without credentials.
let r = await call("https://cabol.dev/");
check("public cabol.dev / -> 200", r.status === 200);
check("public cabol.dev body is main", (await r.text()).includes("CABOL main"));
check("public cabol.dev no WWW-Authenticate", !r.headers.get("WWW-Authenticate"));
check("public cabol.dev no X-Robots-Tag noindex", !r.headers.get("X-Robots-Tag"));
check("public cabol.dev Cache-Control public", r.headers.get("Cache-Control") === "public, max-age=300");

r = await call("https://turbo.cabol.dev/");
check("public turbo.cabol.dev / -> 200", r.status === 200);
check("public turbo body is turbo", (await r.text()).includes("TurboCABOL"));

r = await call("https://turbo.cabol.dev/turbo.wasm");
check("public turbo.wasm -> 200", r.status === 200);
check("turbo.wasm MIME application/wasm", r.headers.get("Content-Type") === "application/wasm");

r = await call("https://turbo.cabol.dev/cabol_browser_worker.bc.js");
check("public bc.js -> 200 JS MIME", r.status === 200 && (r.headers.get("Content-Type") || "").startsWith("application/javascript"));

r = await call("https://cabol.dev/midnight-shootout.html");
check("public midnight-shootout.html -> 200", r.status === 200);

// Brand assets with 1-hour public caching.
r = await call("https://cabol.dev/og-image.png");
check("og-image.png -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
check("og-image.png public max-age=3600", r.headers.get("Cache-Control") === "public, max-age=3600");
r = await call("https://cabol.dev/favicon.svg");
check("favicon.svg -> 200 svg MIME", r.status === 200 && r.headers.get("Content-Type") === "image/svg+xml");
check("favicon.svg public max-age=3600", r.headers.get("Cache-Control") === "public, max-age=3600");
r = await call("https://cabol.dev/favicon-32x32.png");
check("favicon-32x32.png -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://cabol.dev/apple-touch-icon.png");
check("apple-touch-icon.png -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://cabol.dev/favicon.ico");
check("favicon.ico -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://turbo.cabol.dev/favicon.ico");
check("turbo favicon.ico -> 200 image/png", r.status === 200 && r.headers.get("Content-Type") === "image/png");
r = await call("https://turbo.cabol.dev/favicon.svg");
check("turbo favicon.svg -> 200", r.status === 200 && (await r.text()).includes("turbo"));
r = await call("https://turbo.cabol.dev/og-image.png");
check("turbo og-image.png -> 200 image/png via /main rewrite", r.status === 200 && r.headers.get("Content-Type") === "image/png");

// turbo runtime modules: /runtime/* on turbo.cabol.dev maps to /turbo/runtime/*.
r = await call("https://turbo.cabol.dev/runtime/session.js");
check("/runtime/session.js -> 200 via /turbo/runtime/", r.status === 200 && (await r.text()).includes("runtime session"));
check("/runtime/session.js JS MIME", (r.headers.get("Content-Type") || "").startsWith("application/javascript"));

// workers.dev preview host routes to main.
r = await call("https://cabol-dev.example.workers.dev/");
check("workers.dev preview -> main 200", r.status === 200 && (await r.text()).includes("CABOL main"));

// HTTPS redirect.
r = await call("http://cabol.dev/");
check("http cabol.dev -> 301", r.status === 301);
check("http redirect Location https", (r.headers.get("Location") || "").startsWith("https://cabol.dev/"));
r = await call("http://turbo.cabol.dev/turbo_c.js");
check("http turbo -> 301 https", r.status === 301 && (r.headers.get("Location") || "").includes("https://turbo.cabol.dev/turbo_c.js"));
check("301 has HSTS", (r.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000; includeSubDomains"));

// Security headers on 200, 301, 404.
function hasSecurity(resp) {
  const csp = resp.headers.get("Content-Security-Policy") || "";
  return resp.headers.get("X-Frame-Options") === "DENY"
    && csp.includes("frame-ancestors 'none'")
    && resp.headers.get("X-Content-Type-Options") === "nosniff"
    && (resp.headers.get("Permissions-Policy") || "").includes("camera=()")
    && (resp.headers.get("Strict-Transport-Security") || "").includes("max-age=31536000; includeSubDomains")
    && resp.headers.get("Referrer-Policy") === "strict-origin-when-cross-origin";
}
r = await call("https://cabol.dev/");
check("200 security headers", hasSecurity(r));
r = await call("http://cabol.dev/");
check("301 security headers", hasSecurity(r));

// 404: security headers, NO public cache, NO forged image/png content type.
r = await call("https://cabol.dev/no-such-page.html");
check("missing asset -> 404", r.status === 404);
check("404 security headers", hasSecurity(r));
check("404 Cache-Control no-store", r.headers.get("Cache-Control") === "no-store");
check("404 no forged image/png", !(r.headers.get("Content-Type") || "").includes("image/png"));

// robots.txt public on both hosts.
r = await call("https://cabol.dev/robots.txt");
check("main robots.txt public 200", r.status === 200);
r = await call("https://turbo.cabol.dev/robots.txt");
check("turbo robots.txt public 200", r.status === 200);

// Staged-tree checks (when public/ has been built).
const stagedMain = join(here, "public", "main");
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
  check("staged turbo runtime/session.js exists", existsSync(join(stagedTurbo, "runtime", "session.js")));
}
if (existsSync(join(stagedMain, "index.html"))) {
  for (const f of ["favicon-32x32.png", "apple-touch-icon.png", "og-image.png", "robots.txt"]) {
    check(`staged main/${f} exists`, existsSync(join(stagedMain, f)));
    check(`staged turbo/${f} exists`, existsSync(join(stagedTurbo, f)));
  }
  check("staged turbo has no stale turbo.wasm duplicate", !existsSync(join(stagedTurbo, "turbo.wasm")));
  check("staged turbo turbo_c.wasm exists", existsSync(join(stagedTurbo, "turbo_c.wasm")));
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
