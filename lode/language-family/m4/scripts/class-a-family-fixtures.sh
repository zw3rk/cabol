#!/usr/bin/env bash
# Class A on dedicated test/family/cabol C00–C06 fixtures.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$ROOT"
OUT="${1:-.scratch/class-a-family}"
mkdir -p "$OUT"

FIXTURES=(
  "test/family/cabol/c00_always_accept.cabol"
  "test/family/cabol/c01_vesting_shape.cabol"
  "test/family/cabol/c01_vesting_reject.cabol"
  "test/family/cabol/c02_msig_shape.cabol"
  "test/family/cabol/c03_schema_shape.cabol"
  "test/family/cabol/c04_teach_shape.cabol"
  "test/family/cabol/c05_value_shape.cabol"
  "test/family/cabol/c06_mint_shape.cabol"
)

EXPECTED=${#FIXTURES[@]}
pass=0
fail=0
echo "=== Class A dedicated family C00–C06 + C01 reject ==="
for f in "${FIXTURES[@]}"; do
  base=$(basename "$f" .cabol)
  be="$OUT/${base}.backend.uplc"
  leg="$OUT/${base}.legacy.uplc"
  echo "--- $f ---"
  if ! dune exec -- cabol compile "$f" -o "$be" >/dev/null 2>"$OUT/${base}.backend.err"; then
    echo "FAIL backend compile"; tail -3 "$OUT/${base}.backend.err"; fail=$((fail+1)); continue
  fi
  if ! CABOL_LEGACY_COMPILE=1 dune exec -- cabol compile "$f" -o "$leg" >/dev/null 2>"$OUT/${base}.legacy.err"; then
    echo "FAIL legacy compile"; tail -3 "$OUT/${base}.legacy.err"; fail=$((fail+1)); continue
  fi
  if cmp -s "$be" "$leg"; then
    echo "OK Class A ($base) bytes=$(wc -c <"$be")"
    pass=$((pass+1))
  else
    echo "FAIL Class A differs ($base)"; fail=$((fail+1))
  fi
done
echo "=== summary pass=$pass fail=$fail expected=$EXPECTED ==="
[[ "$fail" -eq 0 && "$pass" -eq "$EXPECTED" ]]
