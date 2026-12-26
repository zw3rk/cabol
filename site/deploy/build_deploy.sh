#!/usr/bin/env bash
# Stage static assets for cabol.dev (main) and turbo.cabol.dev (turbo) into
# site/deploy/public/. Generated public/ is gitignored; never commit it.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MAIN_PUBLIC="$SCRIPT_DIR/public/main"
TURBO_PUBLIC="$SCRIPT_DIR/public/turbo"
TURBO_REPO="${TURBO_REPO:-$REPO_ROOT/../turbo}"
MAIN_CABOL="${MAIN_CABOL:-$REPO_ROOT}"

# R2 staging atomicity: build into a private temp staging tree and
# swap it into public/ only at the end, so a failed build never
# leaves a half-staged deployable tree behind (the old flow pruned
# public/ up front). The EXIT trap removes the staging tree.
mkdir -p "$SCRIPT_DIR/public"
STAGE_ROOT="$(mktemp -d "$SCRIPT_DIR/public/.stage.XXXXXX")"
trap 'rm -rf "$STAGE_ROOT"' EXIT
MAIN_PUBLIC="$STAGE_ROOT/main"
TURBO_PUBLIC="$STAGE_ROOT/turbo"
mkdir -p "$MAIN_PUBLIC" "$TURBO_PUBLIC"

# --- main site (cabol.dev) -------------------------------------------------
for f in index.html favicon.svg favicon-32x32.png apple-touch-icon.png midnight-shootout.html og-image.png; do
  test -f "$REPO_ROOT/site/$f" || { printf 'missing site/%s\n' "$f" >&2; exit 1; }
  cp "$REPO_ROOT/site/$f" "$MAIN_PUBLIC/$f"
done
printf 'User-agent: *\nAllow: /\n' > "$MAIN_PUBLIC/robots.txt"
cp "$SCRIPT_DIR/_headers.shared" "$MAIN_PUBLIC/_headers"
printf '/favicon.ico /favicon-32x32.png 200\n' > "$MAIN_PUBLIC/_redirects"
if [ -d "$REPO_ROOT/site/fonts" ]; then
  mkdir -p "$MAIN_PUBLIC/fonts"
  cp -R "$REPO_ROOT/site/fonts/." "$MAIN_PUBLIC/fonts/"
fi
printf 'staged main site -> %s\n' "$MAIN_PUBLIC"

# --- full-crypto CABOL browser worker bundle -------------------------------
WORKER_BUNDLE=""
if [ -n "${CABOL_WASM_WORKER:-}" ] && [ -f "${CABOL_WASM_WORKER:-}" ]; then
  WORKER_BUNDLE="$CABOL_WASM_WORKER"
elif [ -f "$MAIN_CABOL/_build/default/src/wasm/cabol_browser_worker.bc.js" ]; then
  WORKER_BUNDLE="$MAIN_CABOL/_build/default/src/wasm/cabol_browser_worker.bc.js"
elif [ -f "$REPO_ROOT/_build/default/src/wasm/cabol_browser_worker.bc.js" ]; then
  WORKER_BUNDLE="$REPO_ROOT/_build/default/src/wasm/cabol_browser_worker.bc.js"
elif [ -f "$TURBO_REPO/www/turbo/cabol_browser_worker.bc.js" ]; then
  # Previously built full-crypto bundle already staged by turbo's www build.
  WORKER_BUNDLE="$TURBO_REPO/www/turbo/cabol_browser_worker.bc.js"
else
  printf 'cabol_browser_worker.bc.js not found; building locally in %s\n' "$REPO_ROOT"
  (cd "$REPO_ROOT" && nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js)
  WORKER_BUNDLE="$REPO_ROOT/_build/default/src/wasm/cabol_browser_worker.bc.js"
fi
test -f "$WORKER_BUNDLE" || { printf 'worker bundle not found: %s\n' "$WORKER_BUNDLE" >&2; exit 1; }
printf 'worker bundle: %s (%s bytes)\n' "$WORKER_BUNDLE" "$(wc -c < "$WORKER_BUNDLE" | tr -d ' ')"

# --- turbo site (turbo.cabol.dev) -------------------------------------------
test -d "$TURBO_REPO" || { printf 'turbo repo missing: %s\n' "$TURBO_REPO" >&2; exit 1; }
# Emscripten cache outside /tmp (macOS reaps >3-day-old /tmp files, gutting
# sysroot/include under sysroot_install.stamp); heal a gutted cache dir.
# The turbo flake shellHook exports the versioned path inside nix develop.
export EM_CACHE="${EM_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/turbo-emscripten}"
# R2 EM_CACHE ownership guard: never blindly rm/chown a cache owned
# by another user or on a read-only mount — fall back to a
# per-user cache dir instead of failing the deploy.
if [ -d "$EM_CACHE" ] && [ ! -w "$EM_CACHE" ]; then
  EM_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/turbo-emscripten-${USER:-user}"
  printf 'EM_CACHE not writable; using %s\n' "$EM_CACHE" >&2
fi
mkdir -p "$(dirname "$EM_CACHE")"
if [ -d "$EM_CACHE" ] && [ ! -f "$EM_CACHE/sysroot/include/stdlib.h" ]; then
  if ! rm -rf "$EM_CACHE" 2>/dev/null; then
    EM_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/turbo-emscripten-${USER:-user}"
    printf 'EM_CACHE could not be healed; using %s\n' "$EM_CACHE" >&2
    mkdir -p "$EM_CACHE"
  fi
fi
if [ "$WORKER_BUNDLE" = "$TURBO_REPO/www/turbo/cabol_browser_worker.bc.js" ]; then
  # Bundle already staged in turbo's www tree; passing it via
  # CABOL_WASM_WORKER would make `make` cp a file onto itself.
  (cd "$TURBO_REPO" && nix develop -c make www-turbo)
else
  (cd "$TURBO_REPO" && CABOL_WASM_WORKER="$WORKER_BUNDLE" nix develop -c make www-turbo)
fi

test -d "$TURBO_REPO/www/turbo" || { printf 'turbo www output missing\n' >&2; exit 1; }
test -d "$TURBO_REPO/www/runtime" || { printf 'turbo www runtime output missing (run make www-runtime)\n' >&2; exit 1; }
cp -R "$TURBO_REPO/www/turbo/." "$TURBO_PUBLIC/"
# The turbo shell modules import ../runtime/*.js; the worker maps
# /runtime/* on turbo.cabol.dev to /turbo/runtime/*, so the vendored
# runtime must be staged beside the shell (Pass #2 F1).
mkdir -p "$TURBO_PUBLIC/runtime"
cp -R "$TURBO_REPO/www/runtime/." "$TURBO_PUBLIC/runtime/"
# Staging regression check: every ../runtime/*.js import referenced by
# the staged turbo shell must resolve inside the staged tree.
import_failures=0
for js in "$TURBO_PUBLIC"/*.js; do
  for dep in $(grep -oE '\.\./runtime/[A-Za-z0-9_.-]+\.js' "$js" | sort -u); do
    if [ ! -f "$TURBO_PUBLIC/runtime/$(basename "$dep")" ]; then
      printf 'staged turbo import unresolved: %s imports %s\n' "$js" "$dep" >&2
      import_failures=1
    fi
  done
done
if [ "$import_failures" -ne 0 ]; then
  printf 'staging check FAILED: unresolved ../runtime imports\n' >&2
  exit 1
fi
printf 'staging check ok: all ../runtime imports in staged turbo resolve\n'
# Public brand assets for turbo.cabol.dev: PNG favicons + og-image
# (worker.js rewrites /turbo/og-image.png to /main/og-image.png, and the
# staged copy keeps the file present under public/turbo/ as well).
for f in favicon-32x32.png apple-touch-icon.png og-image.png; do
  test -f "$REPO_ROOT/site/$f" || { printf 'missing site/%s\n' "$f" >&2; exit 1; }
  cp "$REPO_ROOT/site/$f" "$TURBO_PUBLIC/$f"
done
printf 'User-agent: *\nAllow: /\n' > "$TURBO_PUBLIC/robots.txt"
cp "$SCRIPT_DIR/_headers.shared" "$TURBO_PUBLIC/_headers"
printf '/favicon.ico /favicon-32x32.png 200\n/turbo.wasm /turbo_c.wasm 200\n' > "$TURBO_PUBLIC/_redirects"
printf 'staged turbo site -> %s\n' "$TURBO_PUBLIC"

# R2 (0.9.3): validate ALL required staged files INSIDE $STAGE_ROOT
# BEFORE touching public/ — a missing file must fail the deploy with
# the previously deployed tree untouched, not after it was deleted.
for required in \
  "$MAIN_PUBLIC/index.html" \
  "$MAIN_PUBLIC/og-image.png" \
  "$MAIN_PUBLIC/favicon-32x32.png" \
  "$MAIN_PUBLIC/apple-touch-icon.png" \
  "$MAIN_PUBLIC/robots.txt" \
  "$TURBO_PUBLIC/index.html" \
  "$TURBO_PUBLIC/cabol_browser_worker.bc.js" \
  "$TURBO_PUBLIC/turbo_c.wasm" \
  "$TURBO_PUBLIC/favicon-32x32.png" \
  "$TURBO_PUBLIC/apple-touch-icon.png" \
  "$TURBO_PUBLIC/og-image.png" \
  "$TURBO_PUBLIC/robots.txt" \
  "$TURBO_PUBLIC/runtime/session.js"; do
  test -f "$required" || { printf 'staged output missing: %s\n' "$required" >&2; exit 1; }
done
printf 'staging validation ok: all required files present in %s\n' "$STAGE_ROOT"

# Safe swap with backup/rollback: move the live trees aside to
# .prev, move the staged trees in, and restore .prev on any failure.
# .prev is removed only after the new trees are fully in place.
rm -rf "$SCRIPT_DIR/public/main.prev" "$SCRIPT_DIR/public/turbo.prev"
if [ -d "$SCRIPT_DIR/public/main" ]; then
  mv "$SCRIPT_DIR/public/main" "$SCRIPT_DIR/public/main.prev"
fi
if [ -d "$SCRIPT_DIR/public/turbo" ]; then
  mv "$SCRIPT_DIR/public/turbo" "$SCRIPT_DIR/public/turbo.prev"
fi
if ! mv "$MAIN_PUBLIC" "$SCRIPT_DIR/public/main" \
   || ! mv "$TURBO_PUBLIC" "$SCRIPT_DIR/public/turbo"; then
  printf 'swap FAILED; rolling back to previous public trees\n' >&2
  rm -rf "$SCRIPT_DIR/public/main" "$SCRIPT_DIR/public/turbo"
  if [ -d "$SCRIPT_DIR/public/main.prev" ]; then
    mv "$SCRIPT_DIR/public/main.prev" "$SCRIPT_DIR/public/main"
  fi
  if [ -d "$SCRIPT_DIR/public/turbo.prev" ]; then
    mv "$SCRIPT_DIR/public/turbo.prev" "$SCRIPT_DIR/public/turbo"
  fi
  exit 1
fi
rm -rf "$SCRIPT_DIR/public/main.prev" "$SCRIPT_DIR/public/turbo.prev"
MAIN_PUBLIC="$SCRIPT_DIR/public/main"
TURBO_PUBLIC="$SCRIPT_DIR/public/turbo"
printf 'staged deploy -> %s\n' "$SCRIPT_DIR/public"

for required in \
  "$MAIN_PUBLIC/index.html" \
  "$MAIN_PUBLIC/og-image.png" \
  "$MAIN_PUBLIC/favicon-32x32.png" \
  "$MAIN_PUBLIC/apple-touch-icon.png" \
  "$MAIN_PUBLIC/robots.txt" \
  "$TURBO_PUBLIC/index.html" \
  "$TURBO_PUBLIC/cabol_browser_worker.bc.js" \
  "$TURBO_PUBLIC/turbo_c.wasm" \
  "$TURBO_PUBLIC/favicon-32x32.png" \
  "$TURBO_PUBLIC/apple-touch-icon.png" \
  "$TURBO_PUBLIC/og-image.png" \
  "$TURBO_PUBLIC/robots.txt" \
  "$TURBO_PUBLIC/runtime/session.js"; do
  test -f "$required" || { printf 'staged output missing: %s\n' "$required" >&2; exit 1; }
  printf 'ok %s (%s bytes)\n' "$required" "$(wc -c < "$required" | tr -d ' ')"
done
