// Validates the ACTIVE static Workers Assets deployment (wrangler.jsonc /
// wrangler.turbo.jsonc have no Worker script entry, so _headers.shared --
// staged to _headers by build_deploy.sh -- is the live security surface;
// worker.js + test_worker_auth.mjs exercise an orphaned worker).
// Run: node site/deploy/test_security_headers.mjs
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const here = dirname(fileURLToPath(import.meta.url));
let passed = 0, failed = 0;
function check(name, cond) {
  if (cond) { passed++; console.log(`PASS ${name}`); }
  else { failed++; console.log(`FAIL ${name}`); }
}

// --- wrangler configs: static assets only, no Worker script, no auth ---
for (const name of ["wrangler.jsonc", "wrangler.turbo.jsonc"]) {
  const text = readFileSync(join(here, name), "utf8");
  const cfg = JSON.parse(text.replace(/\/\/.*$/gm, ""));
  check(`${name}: assets.directory present`, typeof cfg.assets?.directory === "string" && cfg.assets.directory.length > 0);
  check(`${name}: no "main" worker entry (static-only)`, !("main" in cfg));
  check(`${name}: no Basic Auth`, !/BASIC_AUTH|WWW-Authenticate/i.test(text));
  check(`${name}: custom domain route present`, Array.isArray(cfg.routes) && cfg.routes.length >= 1 && cfg.routes[0].custom_domain === true);
}

// --- _headers.shared: the live security headers file ---
const headers = readFileSync(join(here, "_headers.shared"), "utf8");
// Global /* block: everything before the first per-path block.
const globalBlock = headers.split(/\n(?=\/)/)[0];
const required = [
  ["Strict-Transport-Security", /Strict-Transport-Security:\s*max-age=31536000; includeSubDomains/i],
  ["X-Content-Type-Options nosniff", /X-Content-Type-Options:\s*nosniff/i],
  ["X-Frame-Options DENY", /X-Frame-Options:\s*DENY/i],
  ["Referrer-Policy", /Referrer-Policy:\s*strict-origin-when-cross-origin/i],
  ["Permissions-Policy", /Permissions-Policy:[^\n]*camera=\(\)/i],
  ["CSP default-src 'self'", /Content-Security-Policy:[^\n]*default-src 'self'/],
  ["CSP object-src 'none'", /object-src 'none'/],
  ["CSP frame-ancestors 'none'", /frame-ancestors 'none'/],
  ["CSP base-uri 'self'", /base-uri 'self'/],
  ["CSP form-action 'self'", /form-action 'self'/],
];
for (const [name, re] of required) check(`_headers /*: ${name}`, re.test(globalBlock));

// --- build_deploy.sh stages the shared file as _headers ---
const build = readFileSync(join(here, "build_deploy.sh"), "utf8");
check("build_deploy.sh stages _headers.shared -> _headers", /_headers\.shared/.test(build) && /_headers["\s]/.test(build));

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
