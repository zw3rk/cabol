#!/usr/bin/env bash
# S-036 / ADR-036 spirit: C01 accept+reject observational agreement.
# PasCard: live SC residual fixtures via OUnit (documented outcomes).
# CABOL: family accept/reject host-constant bodies → UPLC shape + Class A.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$ROOT"
OUT="${1:-.scratch/c01-agreement}"
mkdir -p "$OUT"

echo "=== C01 agreement (PasCard ↔ CABOL family) ==="
echo "Shared accept constants: now=500 < deadline=1000; lovelace 5<=10"
echo "CABOL reject vector: now=2000 >= deadline=1000 → before-deadline"
echo "PasCard reject vector: Sc_fixture.c01_reject_redeemer (redeemer_tag!=0)"
echo

# --- CABOL family accept ---
ACC="test/family/cabol/c01_vesting_shape.cabol"
REJ="test/family/cabol/c01_vesting_reject.cabol"

compile_one() {
  local src=$1 base=$2
  local be="$OUT/${base}.backend.uplc"
  local leg="$OUT/${base}.legacy.uplc"
  echo "--- compile $src ---"
  dune exec -- cabol compile "$src" -o "$be" >/dev/null 2>"$OUT/${base}.backend.err"
  CABOL_LEGACY_COMPILE=1 dune exec -- cabol compile "$src" -o "$leg" >/dev/null 2>"$OUT/${base}.legacy.err"
  if ! cmp -s "$be" "$leg"; then
    echo "FAIL Class A differs ($base)"
    return 1
  fi
  echo "OK Class A $base bytes=$(wc -c <"$be")"
  # Accept path should mention unit; reject path should mention error
  if grep -q '(error)' "$be" || grep -q '(con unit' "$be"; then
    echo "OK UPLC shape markers present in $base"
  else
    echo "WARN: no unit/error markers grepped in $base"
  fi
  return 0
}

pass=0
fail=0
if compile_one "$ACC" "c01_accept"; then pass=$((pass+1)); else fail=$((fail+1)); fi
if compile_one "$REJ" "c01_reject"; then pass=$((pass+1)); else fail=$((fail+1)); fi

# Shape checks: accept has success unit path; reject has error
if grep -q '(con unit' "$OUT/c01_accept.backend.uplc"; then
  echo "OK CABOL accept UPLC contains unit success path"
  pass=$((pass+1))
else
  echo "FAIL CABOL accept missing unit"
  fail=$((fail+1))
fi
if grep -q '(error)' "$OUT/c01_reject.backend.uplc"; then
  echo "OK CABOL reject UPLC contains error path"
  pass=$((pass+1))
else
  echo "FAIL CABOL reject missing error"
  fail=$((fail+1))
fi

# PasCard evidence: rely on make test-pascard PASC-3 live tests (documented)
echo
echo "PasCard evidence (shipped tests):"
echo "  test_c01_fixture_bound_vars_accept_reject — accept unit + reject not unit"
echo "  test_c01_live_case_sc — case accept + reject redeemer"
echo "  fixtures: test/pascard/fixtures/c01_live_sc.pascard"
echo
echo "Agreement summary:"
echo "  ACCEPT: both languages encode deadline/lovelace teaching checks;"
echo "          CABOL host IF now<deadline & need<=have; PasCard residual"
echo "          redeemer_tag=0 + 500<deadline_ms + need<=have via Sc_fixture."
echo "  REJECT: CABOL before-deadline (now past); PasCard bad redeemer_tag."
echo "  Not identical ScriptContext Data decode — flat/host constants only."
echo
echo "=== summary pass=$pass fail=$fail ==="
[[ "$fail" -eq 0 ]]
