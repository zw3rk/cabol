#!/usr/bin/env bash
# Repeat-build identity on dedicated test/family/cabol C00–C06 fixtures.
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
echo "=== CABOL backend repeat-build identity: family C00–C06 + C01 reject ==="
for f in "${FIXTURES[@]}"; do
  base=$(basename "$f" .cabol)
  first="$OUT/${base}.backend-first.uplc"
  repeat="$OUT/${base}.backend-repeat.uplc"
  echo "--- $f ---"
  if ! dune exec -- cabol compile "$f" -o "$first" >/dev/null 2>"$OUT/${base}.backend-first.err"; then
    echo "FAIL first backend compile"; tail -3 "$OUT/${base}.backend-first.err"; fail=$((fail+1)); continue
  fi
  if ! dune exec -- cabol compile "$f" -o "$repeat" >/dev/null 2>"$OUT/${base}.backend-repeat.err"; then
    echo "FAIL repeat backend compile"; tail -3 "$OUT/${base}.backend-repeat.err"; fail=$((fail+1)); continue
  fi
  if cmp -s "$first" "$repeat"; then
    echo "OK backend repeat identity ($base) bytes=$(wc -c <"$first")"
    pass=$((pass+1))
  else
    echo "FAIL backend repeat differs ($base)"; fail=$((fail+1))
  fi
done
echo "=== summary pass=$pass fail=$fail expected=$EXPECTED ==="
[[ "$fail" -eq 0 && "$pass" -eq "$EXPECTED" ]]
