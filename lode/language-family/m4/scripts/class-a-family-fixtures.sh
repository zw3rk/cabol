#!/usr/bin/env bash
# Class A: backend compile ≡ legacy compile for family fixture set.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$ROOT"
OUT="${1:-/tmp/class-a-family-out}"
mkdir -p "$OUT"

FIXTURES=(
  "test/contracts/always_accept.cabol"
  "test/contracts/arithmetic_check.cabol"
  "test/contracts/assert_test.cabol"
  "examples/nft-minting-example.cabol"
  "examples/defi-staking-example.cabol"
  "test/contracts/array_test.cabol"
  "test/contracts/assert_minted_value_test.cabol"
)

pass=0
fail=0
skip=0

echo "=== Class A family fixtures (backend ≡ legacy UPLC) ==="
echo "root=$ROOT"
echo "out=$OUT"

for f in "${FIXTURES[@]}"; do
  base=$(basename "$f" .cabol)
  be="$OUT/${base}.backend.uplc"
  leg="$OUT/${base}.legacy.uplc"
  echo "--- $f ---"
  if [[ ! -f "$f" ]]; then
    echo "SKIP missing $f"
    skip=$((skip + 1))
    continue
  fi
  if ! dune exec -- cabol compile "$f" -o "$be" >/dev/null 2>"$OUT/${base}.backend.err"; then
    echo "FAIL backend compile $f"
    cat "$OUT/${base}.backend.err" | tail -5
    fail=$((fail + 1))
    continue
  fi
  if ! CABOL_LEGACY_COMPILE=1 dune exec -- cabol compile "$f" -o "$leg" >/dev/null 2>"$OUT/${base}.legacy.err"; then
    echo "FAIL legacy compile $f"
    cat "$OUT/${base}.legacy.err" | tail -5
    fail=$((fail + 1))
    continue
  fi
  if cmp -s "$be" "$leg"; then
    echo "OK Class A UPLC identical ($base) bytes=$(wc -c < "$be")"
    pass=$((pass + 1))
  else
    echo "FAIL Class A UPLC differs ($base)"
    wc -c "$be" "$leg"
    fail=$((fail + 1))
  fi
done

echo "=== summary pass=$pass fail=$fail skip=$skip ==="
if [[ "$fail" -gt 0 ]]; then
  exit 1
fi
if [[ "$pass" -lt 1 ]]; then
  echo "no fixtures passed"
  exit 1
fi
exit 0
