#!/usr/bin/env bash
# Integration tests using pluc (Plutus VM in C) to evaluate compiled UPLC.
#
# Tests that compiled CABOL contracts produce correct results when applied
# to mock V3 ScriptContext Data values.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

PLUC="${PLUC:-pluc}"
GOLDEN_DIR="${GOLDEN_DIR:-test/golden}"
PASS=0
FAIL=0
SKIP=0

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

# --- Mock V3 ScriptContext builders ---

# Minimal V3 TxInfo with empty fields and configurable params
# Args: $1=signatories $2=valid_range $3=outputs $4=mint
build_txinfo() {
  local sigs="${1:-List []}"
  local vrange="${2:-Constr 0 [Constr 0 [Constr 1 [I 0], B #01], Constr 0 [Constr 2 [], B #01]]}"
  local outputs="${3:-List []}"
  local mint="${4:-Map []}"
  echo "Constr 0 [List [], List [], $outputs, I 0, $mint, List [], Map [], $vrange, $sigs, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}

# Build a Spending ScriptContext
# Args: $1=datum_data $2=txinfo
build_spending_ctx() {
  local datum="$1"
  local txinfo="$2"
  local redeemer="Constr 0 []"
  local script_info="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$datum]]"
  echo "(con data (Constr 0 [$txinfo, $redeemer, $script_info]))"
}

# Build a Minting ScriptContext
# Args: $1=txinfo $2=currency_symbol
build_minting_ctx() {
  local txinfo="$1"
  local cs="${2:-B #aabb}"
  local redeemer="Constr 0 []"
  local script_info="Constr 0 [$cs]"
  echo "(con data (Constr 0 [$txinfo, $redeemer, $script_info]))"
}

# --- Test runner ---

run_test() {
  local name="$1"
  local uplc_file="$2"
  local arg="$3"
  local expect_success="${4:-true}"

  if [ ! -f "$uplc_file" ]; then
    echo -e "  ${YELLOW}SKIP${NC} $name (file not found)"
    SKIP=$((SKIP + 1))
    return
  fi

  local result
  if result=$($PLUC "$uplc_file" --arg "$arg" 2>&1); then
    if [ "$expect_success" = "true" ]; then
      # Check if result contains (con unit ())
      if echo "$result" | grep -q '(con unit ())'; then
        echo -e "  ${GREEN}PASS${NC} $name"
        PASS=$((PASS + 1))
      else
        echo -e "  ${RED}FAIL${NC} $name — expected (con unit ()), got: $(echo "$result" | head -1)"
        FAIL=$((FAIL + 1))
      fi
    else
      echo -e "  ${RED}FAIL${NC} $name — expected failure but got: $(echo "$result" | head -1)"
      FAIL=$((FAIL + 1))
    fi
  else
    if [ "$expect_success" = "false" ]; then
      echo -e "  ${GREEN}PASS${NC} $name (expected failure)"
      PASS=$((PASS + 1))
    else
      echo -e "  ${RED}FAIL${NC} $name — $result"
      FAIL=$((FAIL + 1))
    fi
  fi
}

# --- Check pluc availability ---

if ! command -v "$PLUC" &>/dev/null; then
  echo "pluc not found. Set PLUC=/path/to/pluc or add to PATH."
  exit 1
fi

echo "Running pluc integration tests..."
echo ""

# --- Test 1: always_accept ---
echo "1. always_accept (should accept any ScriptContext)"
TXINFO=$(build_txinfo)
CTX=$(build_spending_ctx "Constr 0 [I 42]" "$TXINFO")
run_test "accept with empty context" "$GOLDEN_DIR/always_accept.uplc" "$CTX" true

# --- Test 2: test_simple_accept ---
echo ""
echo "2. test_simple_accept (should always accept)"
run_test "simple accept" "$GOLDEN_DIR/test_simple_accept.uplc" "$CTX" true

# --- Test 3: minimal (always rejects) ---
echo ""
echo "3. minimal (should always reject)"
run_test "reject" "$GOLDEN_DIR/minimal.uplc" "$CTX" false

# --- Test 4: vesting contract ---
echo ""
echo "4. vesting contract"
BENEFICIARY="B #aabbccdd"
DEADLINE="I 1000"
VESTING_DATUM="Constr 0 [$BENEFICIARY, $DEADLINE]"

# 4a: Valid — beneficiary signed, time after deadline
VRANGE_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], B #01], Constr 0 [Constr 2 [], B #01]]"
TXINFO_OK=$(build_txinfo "List [$BENEFICIARY]" "$VRANGE_AFTER")
CTX_OK=$(build_spending_ctx "$VESTING_DATUM" "$TXINFO_OK")
run_test "valid: beneficiary signed, time after deadline" "$GOLDEN_DIR/vesting.uplc" "$CTX_OK" true

# 4b: Invalid — wrong signer
TXINFO_WRONG_SIG=$(build_txinfo "List [B #deadbeef]" "$VRANGE_AFTER")
CTX_WRONG_SIG=$(build_spending_ctx "$VESTING_DATUM" "$TXINFO_WRONG_SIG")
run_test "invalid: wrong signer" "$GOLDEN_DIR/vesting.uplc" "$CTX_WRONG_SIG" false

# 4c: Invalid — no signatories
TXINFO_NO_SIG=$(build_txinfo "List []" "$VRANGE_AFTER")
CTX_NO_SIG=$(build_spending_ctx "$VESTING_DATUM" "$TXINFO_NO_SIG")
run_test "invalid: no signatories" "$GOLDEN_DIR/vesting.uplc" "$CTX_NO_SIG" false

# 4d: Invalid — time before deadline
VRANGE_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], B #01], Constr 0 [Constr 2 [], B #01]]"
TXINFO_EARLY=$(build_txinfo "List [$BENEFICIARY]" "$VRANGE_BEFORE")
CTX_EARLY=$(build_spending_ctx "$VESTING_DATUM" "$TXINFO_EARLY")
run_test "invalid: time before deadline" "$GOLDEN_DIR/vesting.uplc" "$CTX_EARLY" false

# --- Test 5: time_validation_test ---
echo ""
echo "5. time_validation_test"
# Datum: DEADLINE=1000, START-TIME=500 → COMPUTE EXPIRY = 500 + 31536000 = 31536500
# Valid range: lower=1500 (> DEADLINE=1000), upper=31536499 (< EXPIRY=31536500)
TIME_DATUM="Constr 0 [I 1000, I 500]"
VRANGE_MID="Constr 0 [Constr 0 [Constr 1 [I 1500], B #01], Constr 0 [Constr 1 [I 31536499], B #01]]"
TXINFO_TIME=$(build_txinfo "List []" "$VRANGE_MID")
CTX_TIME=$(build_spending_ctx "$TIME_DATUM" "$TXINFO_TIME")
run_test "valid: time after deadline and before expiry" "$GOLDEN_DIR/time_validation_test.uplc" "$CTX_TIME" true

# --- Test 6: test_goto_def (previously broken: MIN-TIME free variable) ---
echo ""
echo "6. test_goto_def (nested WS subordinate field)"
# Datum is unused (WS vars default to 0), MIN-TIME=0 so IF MIN-TIME > 0 is false → skip DISPLAY → ACCEPT
GOTO_DATUM="Constr 0 [I 0]"
TXINFO_GOTO=$(build_txinfo)
CTX_GOTO=$(build_spending_ctx "$GOTO_DATUM" "$TXINFO_GOTO")
run_test "MIN-TIME=0, skip display, accept" "$GOLDEN_DIR/test_goto_def.uplc" "$CTX_GOTO" true

# --- Test 7: loop_test (previously broken: I_v free variable) ---
echo ""
echo "7. loop_test (PERFORM VARYING with reserved variable name)"
# Datum: MAX-COUNT=3, TOTAL=0 → loop iterates without crashing → GO-BACK
LOOP_DATUM="Constr 0 [I 3, I 0]"
TXINFO_LOOP=$(build_txinfo)
CTX_LOOP=$(build_spending_ctx "$LOOP_DATUM" "$TXINFO_LOOP")
run_test "loop 1..3, accumulate total" "$GOLDEN_DIR/loop_test.uplc" "$CTX_LOOP" true

# --- Summary ---
echo ""
echo "================================"
TOTAL=$((PASS + FAIL + SKIP))
echo -e "Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}, ${YELLOW}$SKIP skipped${NC} (total $TOTAL)"

if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
