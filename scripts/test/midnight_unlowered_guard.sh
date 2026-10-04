#!/usr/bin/env bash
# MZK-O Item 2c guard: fail if any parametrized generic fallback producer
# remains in src/midnight, or any retired token (or SITE-1 output) appears
# in freshly emitted artifacts over the example + golden + probe corpus.
#
# Usage: scripts/test/midnight_unlowered_guard.sh
# Requires: dune build --build-dir=_build_midnight -j 1 src/cabol.exe
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
cabol="$repo_root/_build_midnight/default/src/cabol.exe"

failures=0
fail() { echo "GUARD-FAIL: $*" >&2; failures=$((failures + 1)); }

if [ ! -x "$cabol" ]; then
  echo "GUARD-FAIL: compiler not built: $cabol" >&2
  echo "Run: dune build --build-dir=_build_midnight -j 1 src/cabol.exe" >&2
  exit 2
fi

# 1. Source producers: the retired parametrized expressions must be gone
#    from src/midnight (lowerer_shape_inventory.ml documents them as
#    retired behavior strings and is excluded).
#    SITE-1 (draft.ml opcode_for_operation fallthrough, "draft.unsupported.")
#    is INTENTIONALLY KEPT: proved unreachable (single plan writer, 8
#    static op literals, all matched) and pinned by the 8-op unit test plus
#    the artifact sweep below, which fails on any draft.unsupported output.
echo "--- producer check ---"
while IFS= read -r hit; do
  fail "retired producer still present: $hit"
done < <(grep -rn \
  -e '"draft\.expr\.unsupported\." \^' \
  -e '"wire\.unsupported:" \^' \
  -e '"encode\.unsupported\." \^' \
  -e '"unsupported:" \^' \
  -e 'encode\.unsupported\.<missing>' \
  -- "$repo_root/src/midnight" \
  | grep -v "lowerer_shape_inventory\.ml" || true)

# 2. Use the frozen legacy artifact route. Tolerate nonzero exits: the
#    proof gate can fail closed and emitter negatives can emit partial artifacts.
#    Every collected source must leave fresh IR for this artifact sweep.
workdir="$(mktemp -d "${TMPDIR:-/tmp}/midnight-unlowered-guard.XXXXXX")"
trap 'rm -rf "$workdir"' EXIT
compiled=0
emitted=0
echo "--- corpus compile ---"
collect_sources() {
  for f in "$repo_root"/examples/midnight/*.cabol; do
    [ -f "$f" ] && printf '%s\n' "$f"
  done
  for f in "$repo_root"/test/golden/midnight/*/*.cabol; do
    [ -f "$f" ] && printf '%s\n' "$f"
  done
  probe_dir="$repo_root/implementer/midnight-r3/out/probes"
  if [ -d "$probe_dir" ]; then
    for f in "$probe_dir"/p*.cabol; do
      [ -f "$f" ] && printf '%s\n' "$f"
    done
  fi
}
while IFS= read -r src; do
  name="$(basename "$src" .cabol)"
  outdir="$workdir/$compiled-$name"
  if "$cabol" compile --midnight-summary-json -o "$outdir" "$src" >"$outdir.log" 2>&1; then
    echo "compiled $name (exit 0)"
  else
    echo "compiled $name (exit $?, partial artifacts swept too)"
  fi
  if [ -s "$outdir/contract.midnight-ir.json" ]; then
    emitted=$((emitted + 1))
  else
    fail "no fresh Midnight IR artifact for $src"
  fi
  compiled=$((compiled + 1))
done < <(collect_sources)
echo "compiled $compiled sources; $emitted emitted fresh Midnight IR artifacts"
[ "$compiled" -gt 0 ] || fail "no corpus sources found"

# 3. Sweep fresh artifacts for retired tokens and SITE-1 output.
echo "--- artifact sweep ---"
while IFS= read -r hit; do
  fail "retired token in fresh artifacts: $hit"
done < <(grep -rn \
  -e 'draft\.expr\.unsupported\.' \
  -e 'wire\.unsupported:' \
  -e 'encode\.unsupported\.' \
  -e '"payloadKind": "unsupported:' \
  -e 'draft\.unsupported\.' \
  -- "$workdir" | head -20 || true)

if [ "$failures" -gt 0 ]; then
  echo "GUARD RESULT: FAIL ($failures)" >&2
  exit 1
fi
echo "GUARD RESULT: PASS ($compiled sources swept, no producers, no retired tokens)"
