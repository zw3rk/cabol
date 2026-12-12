#!/usr/bin/env bash
# scripts/verify_release_debug_env.sh — ADDENDUM 13(5) verification.
#
# Proves, for all five locked forward compilers (cabol, pascard, karda,
# cardalog, adabasic), that:
#   (a) EVERY CABOL_DEBUG_* env var (plus the sibling gated compiler knobs)
#       is honoured in dev builds, and
#   (b) EVERY one of them is completely ignored in --profile release builds:
#       byte-identical artifacts and identical diagnostics whether the knob
#       is set or unset.
#
# Proof structure (two independent legs):
#   Leg 1 (mechanism, exhaustive): test/test_debug_env.ml loops over every
#     gated name and asserts visibility == (not is_release), run here in
#     BOTH profiles. This covers knobs whose diagnostic only fires under
#     special conditions (e.g. CABOL_DEBUG_REFUSAL_SITE needs a refusal).
#   Leg 2 (end-to-end, per compiler): for each compiler binary, run a fixed
#     hermetic command on a fixed fixture with the knob set vs unset and
#     compare exit code + stdout + stderr + produced files. In release the
#     comparison must be identical for EVERY knob; in dev, universal
#     witness knobs (CABOL_DEBUG_CONT_STATS=1 always adds cont-stats lines;
#     CABOL_DEBUG_NO_SWEEP=1 / CABOL_DEBUG_NO_GATE=1 change the compiled
#     artifact whenever the sweep fires) must differ, proving the dev
#     binary actually consults the environment end to end.
#
# The gated-name list is derived from test/test_debug_env.ml (gated_names),
# and the script hard-fails if any CABOL_DEBUG_* literal under src/ is
# missing from that list (drift check).
#
# Usage: ./scripts/verify_release_debug_env.sh [--dev-exe DIR] [--rel-exe DIR]
#   Without overrides the script builds both profiles itself with
#   DUNE_CACHE=disabled and dune build -j 1 under explicit timeouts.
#   Must run inside the nix devShell (or any env with dune + deps).
set -u

if [ "${BASH_VERSINFO[0]:-0}" -lt 4 ]; then
  echo "verify_release_debug_env.sh requires bash >= 4 (run inside nix develop)" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DEV_DIR=""
REL_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dev-exe) DEV_DIR="$2"; shift 2 ;;
    --rel-exe) REL_DIR="$2"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

DUNE_TIMEOUT=1700
RUN_TIMEOUT=120
FAIL=0
# A separate build directory for the release profile keeps the default
# _build tree (dev) warm and avoids an extra full rebuild to restore it.
REL_BUILD_DIR="$ROOT/_build_verify_release"

note() { printf '%s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*"; FAIL=1; }

# ---------------------------------------------------------------- drift check
# Every CABOL_DEBUG_* string literal under src/ must be covered by the
# OUnit gated_names list (which is also the knob list used below).
SRC_DEBUG_NAMES=()
while IFS= read -r line; do SRC_DEBUG_NAMES+=("$line"); done < <(grep -rhoE '"CABOL_DEBUG_[A-Z0-9_]+"' src/ --include='*.ml' --include='*.mli' | tr -d '"' | sort -u)
TEST_GATED_NAMES=()
while IFS= read -r line; do TEST_GATED_NAMES+=("$line"); done < <(sed -n '/^let gated_names =$/,/^  \]/p' test/test_debug_env.ml | grep -oE '"[A-Z0-9_]+"' | tr -d '"')
for name in "${SRC_DEBUG_NAMES[@]}"; do
  found=0
  for listed in "${TEST_GATED_NAMES[@]}"; do
    if [ "$name" = "$listed" ]; then found=1; break; fi
  done
  if [ "$found" = 0 ]; then
    fail "drift: $name read in src/ but missing from test gated_names"
  fi
done
note "drift check: ${#SRC_DEBUG_NAMES[@]} CABOL_DEBUG_* literals in src/, all listed in test."

KNOBS=("${TEST_GATED_NAMES[@]}")

# Unset every knob so baselines are deterministic.
for knob in "${KNOBS[@]}"; do unset "$knob" 2>/dev/null || true; done

# A Dune executable can be read-only. Stage a fresh copy per run so a
# failed rebuild or copy cannot leave an older witness in the test.
WORK="$(mktemp -d)" || exit 1
trap 'rm -rf "$WORK"' EXIT

# ------------------------------------------------------------- build binaries
EXES=(src/cabol.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe src/adabasic/adabasic_main.exe)
if [ -z "$DEV_DIR" ]; then
  DEV_DIR="$WORK/bin/dev"
  mkdir -p "$DEV_DIR" || exit 1
  note "building dev exes..."
  DUNE_CACHE=disabled timeout "$DUNE_TIMEOUT" dune build -j 1 "${EXES[@]}" || { fail "dev build failed"; exit 1; }
  for exe in "${EXES[@]}"; do cp "_build/default/$exe" "$DEV_DIR/$(basename "$exe" .exe).dev" || exit 1; done
fi
if [ -z "$REL_DIR" ]; then
  REL_DIR="$WORK/bin/rel"
  mkdir -p "$REL_DIR" || exit 1
  note "building release exes (--profile release) into $REL_BUILD_DIR..."
  DUNE_CACHE=disabled timeout "$DUNE_TIMEOUT" dune build --build-dir="$REL_BUILD_DIR" -j 1 --profile release "${EXES[@]}" || { fail "release build failed"; exit 1; }
  for exe in "${EXES[@]}"; do cp "$REL_BUILD_DIR/default/$exe" "$REL_DIR/$(basename "$exe" .exe).rel" || exit 1; done
fi

# ------------------------------------------------------- compiler command map
# Each entry: "id|exe-file|mode|fixture". Commands are hermetic (no pluc,
# no network): compile-only routes through Cabol_backend, whose effect
# boundary excludes external tools. Every command runs with cwd in a fresh
# directory and a RELATIVE -o path so no absolute path leaks into
# diagnostics; all files left in the directory are hashed.
# The four open-world CLIs accept the same compile verb. Use standalone
# spending contracts with no deployment parameters.
declare -a CASES=(
  "cabol|cabol.dev|compile-o|test/fixtures/ep_purpose/fc01_spending.cabol"
  "cabol-cir|cabol.dev|compile-cir|comparison/v3-bench/contracts/cabol/vesting.cabol"
  "pascard|pascard_main.dev|compile-o|comparison/v3-bench/contracts/pascard/vesting.pascard"
  "karda|karda_main.dev|compile-o|comparison/v3-bench/contracts/karda/vesting.karda"
  "cardalog|cardalog_main.dev|compile-o|comparison/v3-bench/contracts/cardalog/vesting.clog"
  "adabasic|adabasic_main.dev|compile-o|comparison/v3-bench/contracts/adabasic/vesting.abas"
)

# Witness knobs: must observably fire in dev on the accept fixture.
# CONT_STATS=1 appends cont-stats diagnostics to stderr on any successful
# full-pipeline run; NO_SWEEP=1 / NO_GATE=1 reroute the artifact gate.
WITNESS_DIAG="CABOL_DEBUG_CONT_STATS"
WITNESS_BEHAVIOR="CABOL_DEBUG_NO_SWEEP CABOL_DEBUG_NO_GATE"

run_case() {
  # run_case <bindir> <exefile> <mode> <fixture> <knob or -> <outdir>
  local bindir="$1" exefile="$2" mode="$3" fixture="$4" knob="$5" outdir="$6"
  mkdir -p "$outdir"
  local bin="$bindir/$exefile"
  local code=0
  set -- compile "$ROOT/$fixture" -o out.uplc
  if [ "$mode" = "compile-cir" ]; then
    set -- "$@" --backend=cardano-ir --source-map
  fi
  if [ "$knob" = "-" ]; then
    (cd "$outdir" && timeout "$RUN_TIMEOUT" "$bin" "$@" >stdout 2>stderr) || code=$?
  else
    (cd "$outdir" && timeout "$RUN_TIMEOUT" env "$knob=1" "$bin" "$@" >stdout 2>stderr) || code=$?
  fi
  printf '%s' "$code" >"$outdir/exit"
  (cd "$outdir" && sha256sum stdout stderr exit out.uplc* >hashes.txt 2>/dev/null || true)
}

# trees_equal <a> <b>: exit code, stdout, stderr, and every produced
# artifact file identical (names and bytes).
trees_equal() {
  [ "$(cat "$1/exit")" = "$(cat "$2/exit")" ] || return 1
  cmp -s "$1/stdout" "$2/stdout" || return 1
  cmp -s "$1/stderr" "$2/stderr" || return 1
  local la lb
  la="$(artifacts "$1")"; lb="$(artifacts "$2")"
  [ "$la" = "$lb" ] || return 1
  local f
  for f in $la; do cmp -s "$1/$f" "$2/$f" || return 1; done
  return 0
}

artifacts() {
  (cd "$1" && ls | grep -v -x -e stdout -e stderr -e exit -e hashes.txt | sort | tr '\n' ' ')
}

for spec in "${CASES[@]}"; do
  IFS='|' read -r id exefile mode fixture <<<"$spec"
  note "=== compiler: $id ($mode $fixture)"
  if [ ! -f "$ROOT/$fixture" ]; then fail "$id: fixture missing: $fixture"; continue; fi
  base="$WORK/$id/base"; mkdir -p "$base"
  # Baselines must succeed; otherwise witness/identity comparisons are vacuous.
  run_case "$DEV_DIR" "$exefile" "$mode" "$fixture" "-" "$base/dev"
  run_case "$REL_DIR" "${exefile%.dev}.rel" "$mode" "$fixture" "-" "$base/rel"
  dev_code="$(cat "$base/dev/exit")"; rel_code="$(cat "$base/rel/exit")"
  note "  baseline exit: dev=$dev_code rel=$rel_code"
  if [ "$dev_code" != "0" ] || [ "$rel_code" != "0" ]; then
    fail "$id: baseline $mode failed (dev=$dev_code rel=$rel_code); cannot verify on this fixture"
    continue
  fi

  # Release leg: EVERY knob set must be byte-identical to unset
  # (exit code, stdout, stderr, produced artifacts).
  for knob in "${KNOBS[@]}"; do
    dir="$WORK/$id/rel-$knob"
    run_case "$REL_DIR" "${exefile%.dev}.rel" "$mode" "$fixture" "$knob" "$dir"
    if ! trees_equal "$base/rel" "$dir"; then
      fail "$id release: $knob=1 differs from unset (exit/stdout/stderr/artifacts)"
    fi
  done
  note "  release leg: ${#KNOBS[@]} knobs byte-identical"

  # Dev leg: witness knobs must observably fire.
  dev_witness_ok=0
  dir="$WORK/$id/dev-$WITNESS_DIAG"
  run_case "$DEV_DIR" "$exefile" "$mode" "$fixture" "$WITNESS_DIAG" "$dir"
  if ! cmp -s "$base/dev/stderr" "$dir/stderr" || ! cmp -s "$base/dev/stdout" "$dir/stdout"; then
    note "  dev witness: $WITNESS_DIAG fires (diagnostics differ)"
    dev_witness_ok=1
  else
    fail "$id dev: witness $WITNESS_DIAG=1 produced identical diagnostics (env not honoured?)"
  fi
  for knob in $WITNESS_BEHAVIOR; do
    dir="$WORK/$id/dev-$knob"
    run_case "$DEV_DIR" "$exefile" "$mode" "$fixture" "$knob" "$dir"
    if ! trees_equal "$base/dev" "$dir"; then
      note "  dev witness: $knob fires (output differs)"
      dev_witness_ok=1
    else
      note "  dev witness: $knob silent on this fixture (conditional path)"
    fi
  done
  if [ "$dev_witness_ok" = 0 ]; then
    fail "$id dev: no witness knob fired; end-to-end env honour unproven"
  fi
  if [ "$mode" = "compile-cir" ]; then
    dir="$WORK/$id/dev-CABOL_DEBUG_CIR_LABELS"
    run_case "$DEV_DIR" "$exefile" "$mode" "$fixture" CABOL_DEBUG_CIR_LABELS "$dir"
    if [ "$(cat "$dir/exit")" != 0 ] || cmp -s "$base/dev/out.uplc" "$dir/out.uplc"; then
      fail "$id dev: expected debug labels to change the generated program"
    fi
  fi
  # Dev leg (informational): record per-knob deltas for the audit table.
  for knob in "${KNOBS[@]}"; do
    dir="$WORK/$id/dev-$knob"
    if [ ! -f "$dir/exit" ]; then
      run_case "$DEV_DIR" "$exefile" "$mode" "$fixture" "$knob" "$dir"
    fi
    if trees_equal "$base/dev" "$dir"; then
      note "  dev info: $knob silent on fixture (conditional; mechanism covered by OUnit leg)"
    fi
  done
done

# ------------------------------------------------- Leg 1: OUnit both profiles
note "=== OUnit leg (dev profile)"
DUNE_CACHE=disabled timeout 600 dune exec -j 1 test/test_debug_env.exe || fail "OUnit dev run failed"
note "=== OUnit leg (--profile release)"
DUNE_CACHE=disabled timeout 600 dune build --build-dir="$REL_BUILD_DIR" -j 1 --profile release test/test_debug_env.exe || fail "OUnit release build failed"
"$REL_BUILD_DIR/default/test/test_debug_env.exe" || fail "OUnit release run failed"

if [ "$FAIL" = 0 ]; then note "VERIFY-RELEASE-DEBUG-ENV: PASS"; else note "VERIFY-RELEASE-DEBUG-ENV: FAIL"; fi
exit "$FAIL"
