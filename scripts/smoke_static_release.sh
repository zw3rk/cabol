#!/usr/bin/env bash
# Smoke-test the five standalone static/portable release binaries.
# Usage: scripts/smoke_static_release.sh <bin-dir>
# Run from the repository root (uses -I copybooks and test/contracts+
# examples sources). Each binary must: print --help, compile a real
# sample to UPLC, and ignore CABOL_DEBUG_* knobs (release profile).
set -euo pipefail

BIN_DIR="${1:?usage: smoke_static_release.sh <bin-dir>}"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cabol-static-smoke.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "--- --help for all five binaries ---"
for b in cabol pascard karda cardalog adabasic; do
  "$BIN_DIR/$b" --help >/dev/null
  echo "ok: $b --help"
done

echo "--- compile one real sample per binary ---"
"$BIN_DIR/cabol" compile -I copybooks -o "$TMP_DIR/always_accept.uplc" \
  test/contracts/always_accept.cabol
echo "ok: cabol compile"
"$BIN_DIR/pascard" compile examples/pascard/always_accept.pascard \
  -o "$TMP_DIR/pascard_accept.uplc"
echo "ok: pascard compile"
"$BIN_DIR/karda" compile examples/karda/always_accept.karda \
  -o "$TMP_DIR/karda_accept.uplc"
echo "ok: karda compile"
"$BIN_DIR/cardalog" compile examples/cardalog/line_always_accept.clog \
  -o "$TMP_DIR/cardalog_accept.uplc"
echo "ok: cardalog compile"
"$BIN_DIR/adabasic" compile examples/adabasic/always_accept.abas \
  -o "$TMP_DIR/adabasic_accept.uplc"
echo "ok: adabasic compile"

echo "--- CABOL_DEBUG_* is ignored in release mode ---"
CABOL_DEBUG_SMOKE=1 "$BIN_DIR/cabol" compile -I copybooks \
  -o "$TMP_DIR/debug_on.uplc" test/contracts/always_accept.cabol
"$BIN_DIR/cabol" compile -I copybooks \
  -o "$TMP_DIR/debug_off.uplc" test/contracts/always_accept.cabol
if ! cmp -s "$TMP_DIR/debug_on.uplc" "$TMP_DIR/debug_off.uplc"; then
  echo "error: CABOL_DEBUG_SMOKE changed release output" >&2
  exit 1
fi
echo "ok: CABOL_DEBUG_* ignored (byte-identical output)"

echo "static release smoke test passed"
