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
echo "Shared vectors: test/family/shared/c01_teaching_vectors.md"
echo "Shared accept constants: now/lower=500 < deadline=1000; lovelace 5<=10"
echo "CABOL reject: now=2000 >= deadline=1000 → before-deadline"
echo "PasCard reject axes: deadline (deadline_ms=400), lovelace (need>have),"
echo "                     redeemer (tag!=0) — see Sc_fixture.c01_reject_*"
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
echo "  test_c01_fixture_bound_vars_accept_reject — accept unit + redeemer reject"
echo "  test_c01_shared_deadline_reject — deadline axis vs CABOL reject"
echo "  test_c01_shared_lovelace_reject — lovelace axis"
echo "  test_c01_live_case_sc — case accept + reject redeemer"
echo "  Host_codec vesting datum Constr-0 roundtrip (PASC-1)"
echo "  fixtures: test/pascard/fixtures/c01_live_sc.pascard"
echo
echo "Agreement summary:"
echo "  ACCEPT: shared teaching constants (see c01_teaching_vectors.md)."
echo "  REJECT: deadline + lovelace axes on both; redeemer PasCard-only for now."
echo "  Not identical ScriptContext Data decode — flat/host constants only."
echo
echo "=== summary pass=$pass fail=$fail ==="
[[ "$fail" -eq 0 ]]
