#!/usr/bin/env bash
# S-036 / ADR-036: C01 accept+reject observational agreement PasCard ↔ CABOL.
#
# Both sides are *executed*:
#   - CABOL: Class A compile identity + BE-009 Eval_reference via
#     test/family/test_c01_agreement.ml
#   - PasCard: same OUnit harness calls eval_with_sc_fixture +
#     Eval_reference.evaluate_validator on shared teaching fixtures
#   - AdaBasic (optional gate): ABAS-2 BE-009 C01 SC fixture tests
#
# Shared vectors: test/family/shared/c01_teaching_vectors.md
# Residual multi-field SC Data CEK:
#   - PasCard three-axis + AdaBasic lovelace on shared Sc_fixture Data
#   - Product CABOL residual C01 (Residual_c01, language_id=cabol) redeemer+lovelace
# Host-IF CABOL c01_vesting_*.cabol bodies remain optional teaching parallel path.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$ROOT"
OUT="${1:-.scratch/c01-agreement}"
mkdir -p "$OUT"

pass=0
fail=0
ok() { echo "OK $*"; pass=$((pass + 1)); }
bad() { echo "FAIL $*"; fail=$((fail + 1)); }

echo "=== C01 agreement (PasCard ↔ CABOL) — observational ==="
echo "Shared vectors: test/family/shared/c01_teaching_vectors.md"
echo "OUT=$OUT"
echo

# --- 1) CABOL Class A on dedicated accept/reject ---
ACC="test/family/cabol/c01_vesting_shape.cabol"
REJ="test/family/cabol/c01_vesting_reject.cabol"

compile_class_a() {
  local src=$1 base=$2
  local be="$OUT/${base}.backend.uplc"
  local leg="$OUT/${base}.legacy.uplc"
  echo "--- Class A $src ---"
  if ! dune exec -- cabol compile "$src" -o "$be" >/dev/null 2>"$OUT/${base}.backend.err"; then
    bad "backend compile $base"
    tail -5 "$OUT/${base}.backend.err" || true
    return 1
  fi
  if ! CABOL_LEGACY_COMPILE=1 dune exec -- cabol compile "$src" -o "$leg" \
    >/dev/null 2>"$OUT/${base}.legacy.err"; then
    bad "legacy compile $base"
    return 1
  fi
  if ! cmp -s "$be" "$leg"; then
    bad "Class A differs $base"
    return 1
  fi
  ok "Class A $base bytes=$(wc -c <"$be" | tr -d ' ')"
}

compile_class_a "$ACC" "c01_accept" || true
compile_class_a "$REJ" "c01_reject" || true

# --- 2) Observational BE-009 agreement OUnit (both languages) ---
echo
echo "--- test/family/test_c01_agreement (Eval_reference both sides) ---"
AGREE_LOG="$OUT/test_c01_agreement.log"
if dune build test/family/test_c01_agreement.exe 2>"$OUT/agree-build.err"; then
  if _build/default/test/family/test_c01_agreement.exe -runner sequential \
    >"$AGREE_LOG" 2>&1; then
    # Count executed cases that OK'd
    ran=$(grep -E '^Ran:' "$AGREE_LOG" | tail -1 || true)
    echo "$ran"
    if grep -qE 'OK$' "$AGREE_LOG" || grep -q 'Cases:.*Errors: 0' "$AGREE_LOG"; then
      ok "observational agreement suite ($ran)"
    else
      # OUnit prints "OK" on success line after Ran
      if grep -q '^OK' "$AGREE_LOG" || tail -3 "$AGREE_LOG" | grep -q OK; then
        ok "observational agreement suite"
      else
        bad "agreement suite non-OK"
        tail -20 "$AGREE_LOG" || true
      fi
    fi
  else
    bad "test_c01_agreement failed"
    tail -40 "$AGREE_LOG" || true
  fi
else
  bad "build test_c01_agreement"
  tail -20 "$OUT/agree-build.err" || true
fi

# --- 3) PasCard package C01 live tests (extra evidence, executed) ---
echo
echo "--- PasCard PASC-3 / S-036 OUnit subset (executed) ---"
dune build test/pascard/test_pascard.exe 2>"$OUT/pascard-build.err" || true
PASC_LOG="$OUT/pascard-c01-subset.log"
if [[ -x _build/default/test/pascard/test_pascard.exe ]]; then
  if _build/default/test/pascard/test_pascard.exe -runner sequential \
    -only-test 'pascard:132:PASC-3: C01 live fixture-bound Vars accept/reject' \
    -only-test 'pascard:96:S-036: shared deadline reject axis' \
    -only-test 'pascard:97:S-036: shared lovelace reject axis' \
    -only-test 'pascard:94:S-SC: c01_from_sc_fixture accept eval' \
    -only-test 'pascard:95:S-SC: c01_from_sc_fixture reject redeemer eval' \
    >"$PASC_LOG" 2>&1; then
    ok "PasCard C01 OUnit subset ($(grep -E '^Ran:' "$PASC_LOG" | tail -1))"
  else
    bad "PasCard C01 OUnit subset"
    tail -30 "$PASC_LOG" || true
  fi
else
  bad "pascard test binary missing"
fi

# --- 4) AdaBasic ABAS-2 BE-009 C01 (executed) ---
echo
echo "--- AdaBasic ABAS-2 BE-009 OUnit subset (executed) ---"
dune build test/adabasic/test_adabasic.exe 2>"$OUT/abas-build.err" || true
ABAS_LOG="$OUT/adabasic-c01-subset.log"
if [[ -x _build/default/test/adabasic/test_adabasic.exe ]]; then
  # Resolve paths by list-test (indices can shift)
  mapfile -t ABAS_PATHS < <(
    _build/default/test/adabasic/test_adabasic.exe -list-test 2>/dev/null \
      | grep -E 'ABAS-2: C01' || true
  )
  only_args=()
  for p in "${ABAS_PATHS[@]:-}"; do
    only_args+=(-only-test "$p")
  done
  if [[ ${#only_args[@]} -eq 0 ]]; then
    bad "no ABAS-2 C01 tests listed"
  elif _build/default/test/adabasic/test_adabasic.exe -runner sequential \
    "${only_args[@]}" >"$ABAS_LOG" 2>&1; then
    ok "AdaBasic ABAS-2 C01 subset ($(grep -E '^Ran:' "$ABAS_LOG" | tail -1))"
  else
    bad "AdaBasic ABAS-2 C01 subset"
    tail -30 "$ABAS_LOG" || true
  fi
else
  bad "adabasic test binary missing"
fi

echo
echo "Agreement summary:"
echo "  ACCEPT: CABOL c01_vesting_shape + PasCard Sc_fixture.c01_accept → unit"
echo "  REJECT: CABOL c01_vesting_reject + PasCard deadline/lovelace axes → Failure"
echo "  Eval path (product teaching host-IF): Eval_reference.evaluate_validator"
echo "  Residual SC Data CEK (evaluate_validator_with_data, field-dependent):"
echo "    - CABOL Residual_c01 (language_id=cabol) redeemer+lovelace — Tier-12 X1"
echo "    - PasCard three-axis + AdaBasic lovelace on shared Sc_fixture Data"
echo "  Teaching parallel: host-IF c01_vesting_*.cabol still present, optional"
echo
echo "=== summary pass=$pass fail=$fail ==="
[[ "$fail" -eq 0 ]]
