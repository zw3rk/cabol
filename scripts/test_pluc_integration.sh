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
# When set to "1", each [run_test] also emits a cost line of the form
# "BENCH name cpu mem" on stdout. The bench script consumes those
# lines to build a regression table.
RECORD_COST="${RECORD_COST:-0}"
MAP_SINK=$(mktemp "${TMPDIR:-/tmp}/cabol-pluc-map.XXXXXX")

cleanup_generated_map() {
  rm -f "$MAP_SINK"
}
trap cleanup_generated_map EXIT

# Reuse an active project dev shell. Re-entering the same flake for each of
# the later generated fixtures is unnecessary and can stall Nix evaluation on
# a dirty artifact-review tree. Outside a dev shell, preserve the reproducible
# `nix develop -c` path.
dev_run() {
  if [[ -n "${IN_NIX_SHELL:-}" ]]; then
    "$@"
  else
    nix develop -c "$@"
  fi
}

# Plutus encodes the Bool in an Interval Bound as constructor Data, never as
# a one-byte bytestring.  Keep this check beside the hand-written contexts so
# a copied legacy `B #00` / `B #01` closure fails before any contract runs.
assert_canonical_interval_closures() {
  local legacy
  legacy=$(grep -nE ', B #0[01]\]' "$0" || true)
  if [[ -n "$legacy" ]]; then
    echo "Non-canonical Plutus interval closure(s); use Constr 0 [] or Constr 1 []:" >&2
    echo "$legacy" >&2
    exit 1
  fi
}

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

finish_tests() {
  echo ""
  echo "================================"
  local total=$((PASS + FAIL + SKIP))
  echo -e "Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}, ${YELLOW}$SKIP skipped${NC} (total $total)"

  if [ "$FAIL" -gt 0 ]; then
    exit 1
  fi
  exit 0
}

finish_if_requested() {
  local section="$1"
  if [[ "${PLUC_TEST_STOP_AFTER:-}" == "$section" ]]; then
    finish_tests
  fi
}

# --- Mock V3 ScriptContext builders ---

# Minimal V3 TxInfo with empty fields and configurable params
# Args: $1=signatories $2=valid_range $3=outputs $4=mint
build_txinfo() {
  local sigs="${1:-List []}"
  local vrange="${2:-Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]}"
  local outputs="${3:-List []}"
  local mint="${4:-Map []}"
  echo "Constr 0 [List [], List [], $outputs, I 0, $mint, List [], Map [], $vrange, $sigs, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}

# Build a Spending ScriptContext
# Args: $1=datum_data $2=txinfo $3=redeemer (optional)
build_spending_ctx() {
  local datum="$1"
  local txinfo="$2"
  local redeemer="${3:-Constr 0 []}"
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
  local pluc_args=("$uplc_file" --arg "$arg")
  # When recording costs we ask pluc to print the cost summary on
  # stdout. It interleaves with the program result, which we still
  # detect via the `(con unit ())` marker.
  if [ "$RECORD_COST" = "1" ]; then
    pluc_args+=("--costs-stdout")
  fi

  if result=$("$PLUC" "${pluc_args[@]}" 2>&1); then
    if [ "$expect_success" = "true" ]; then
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

  # Emit a machine-readable cost line for the bench consumer.
  # Format: BENCH <slug> <cpu> <mem>. Pluc prints something like
  # "cpu: 12345 | mem: 678" or "({cpu: 12345 | mem: 678})" — both
  # cases match the same regex.
  #
  # Each helper is suffixed with `|| true` so that an unmatched grep
  # / sed exit status (which is 1, not 0) doesn't trip `set -e` on
  # the [run_test] caller. Without the guards, a contract whose
  # pluc output doesn't carry cost info aborts the whole bench
  # suite mid-stream.
  if [ "$RECORD_COST" = "1" ]; then
    local cpu mem slug
    cpu=$(echo "$result" | grep -oE 'cpu: [0-9]+' | head -1 | awk '{print $2}' || true)
    mem=$(echo "$result" | grep -oE 'mem: [0-9]+' | head -1 | awk '{print $2}' || true)
    slug=$(echo "$name" | tr -c 'A-Za-z0-9' '_' | sed 's/__*/_/g; s/^_//; s/_$//' || true)
    printf "BENCH %s %s %s\n" "${slug:-unknown}" "${cpu:-0}" "${mem:-0}"
  fi
}

# --- Check pluc availability ---

if ! command -v "$PLUC" &>/dev/null; then
  echo "pluc not found. Set PLUC=/path/to/pluc or add to PATH."
  exit 1
fi

assert_canonical_interval_closures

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
VRANGE_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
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
VRANGE_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
TXINFO_EARLY=$(build_txinfo "List [$BENEFICIARY]" "$VRANGE_BEFORE")
CTX_EARLY=$(build_spending_ctx "$VESTING_DATUM" "$TXINFO_EARLY")
run_test "invalid: time before deadline" "$GOLDEN_DIR/vesting.uplc" "$CTX_EARLY" false

# --- Test 5: time_validation_test ---
echo ""
echo "5. time_validation_test"
# Datum: DEADLINE=1000, START-TIME=500 → COMPUTE EXPIRY = 500 + 31536000 = 31536500
# Valid range: lower=1500 (> DEADLINE=1000), upper=31536499 (< EXPIRY=31536500)
TIME_DATUM="Constr 0 [I 1000, I 500]"
VRANGE_MID="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 31536499], Constr 1 []]]"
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

# --- Test 8: nft-mint (INSPECT TALLYING over INPUTS + MINT) ---
# nft-mint requires: (a) the SELECT'd UTXO ref is spent, (b) exactly one
# distinct asset is minted under CURRENT-POLICY-ID, (c) that asset's
# quantity is 1. Hardcoded MINT-AUTHORITY-UTXO is hash#0 where hash =
# #a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2.
echo ""
echo "8. nft-mint (oneshot NFT minting policy)"
AUTH_HASH="#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2"
AUTH_REF="Constr 0 [B $AUTH_HASH, I 0]"
# Placeholder TxOut: Constr 0 [Address, Value, Datum, RefScript]
DUMMY_OUT="Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [], Constr 0 [], Constr 1 []]"
AUTH_INPUT="Constr 0 [$AUTH_REF, $DUMMY_OUT]"
WRONG_REF="Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, I 0]"
WRONG_INPUT="Constr 0 [$WRONG_REF, $DUMMY_OUT]"
POLICY_ID="#cafebabecafebabecafebabecafebabecafebabecafebabecafebabe"
ASSET_NAME="#deadbeef"
# Mint Value: Map currency → (Map token → qty) with exactly one asset of qty 1
MINT_OK="Map [(B $POLICY_ID, Map [(B $ASSET_NAME, I 1)])]"
MINT_TWO_ASSETS="Map [(B $POLICY_ID, Map [(B $ASSET_NAME, I 1), (B #beef, I 1)])]"
MINT_WRONG_QTY="Map [(B $POLICY_ID, Map [(B $ASSET_NAME, I 5)])]"

build_minting_ctx_v3() {
  local txinfo="$1"
  local cs="$2"
  echo "(con data (Constr 0 [$txinfo, Constr 0 [], Constr 0 [$cs]]))"
}

# Happy path: authority UTXO spent, exactly one asset minted, qty 1.
TXINFO_NFT_OK=$(build_txinfo "List []" "" "" "$MINT_OK")
TXINFO_NFT_OK_INPUTS="${TXINFO_NFT_OK/List \[\], List \[\]/List [$AUTH_INPUT], List []}"
CTX_NFT_OK=$(build_minting_ctx_v3 "$TXINFO_NFT_OK_INPUTS" "B $POLICY_ID")
run_test "valid: auth UTXO spent, one NFT minted" "$GOLDEN_DIR/nft-mint.uplc" "$CTX_NFT_OK" true

# Reject: authority UTXO not in inputs
TXINFO_NFT_NOAUTH=$(build_txinfo "List []" "" "" "$MINT_OK")
TXINFO_NFT_NOAUTH_INPUTS="${TXINFO_NFT_NOAUTH/List \[\], List \[\]/List [$WRONG_INPUT], List []}"
CTX_NFT_NOAUTH=$(build_minting_ctx_v3 "$TXINFO_NFT_NOAUTH_INPUTS" "B $POLICY_ID")
run_test "invalid: authority UTXO not spent" "$GOLDEN_DIR/nft-mint.uplc" "$CTX_NFT_NOAUTH" false

# Reject: two distinct assets minted under current policy
TXINFO_NFT_TWO=$(build_txinfo "List []" "" "" "$MINT_TWO_ASSETS")
TXINFO_NFT_TWO_INPUTS="${TXINFO_NFT_TWO/List \[\], List \[\]/List [$AUTH_INPUT], List []}"
CTX_NFT_TWO=$(build_minting_ctx_v3 "$TXINFO_NFT_TWO_INPUTS" "B $POLICY_ID")
run_test "invalid: two assets minted" "$GOLDEN_DIR/nft-mint.uplc" "$CTX_NFT_TWO" false

# Reject: quantity > 1
TXINFO_NFT_QTY=$(build_txinfo "List []" "" "" "$MINT_WRONG_QTY")
TXINFO_NFT_QTY_INPUTS="${TXINFO_NFT_QTY/List \[\], List \[\]/List [$AUTH_INPUT], List []}"
CTX_NFT_QTY=$(build_minting_ctx_v3 "$TXINFO_NFT_QTY_INPUTS" "B $POLICY_ID")
run_test "invalid: quantity is 5" "$GOLDEN_DIR/nft-mint.uplc" "$CTX_NFT_QTY" false

# --- Test 9: array_assign_test (WS-OCCURS init + static array write) ---
# Initialises NUMS = [0,0,0] in working storage, writes 42 to NUMS(1),
# reads it back, compares against EXPECTED. The datum is unused, but the V3
# preamble still requires a canonical ScriptContext and TxInfo shape.
echo ""
echo "9. array_assign_test (MOVE TO array element, WS-OCCURS init)"
ARR_TXINFO=$(build_txinfo)
ARR_CTX=$(build_spending_ctx "Constr 0 []" "$ARR_TXINFO")
run_test "WS-array write/read round-trip" "$GOLDEN_DIR/array_assign_test.uplc" "$ARR_CTX" true

# --- Test 10: array_assign_dynamic_test (dynamic-index write via fix combinator) ---
echo ""
echo "10. array_assign_dynamic_test (dynamic-index MOVE + READ)"
run_test "WS-array dynamic write+read round-trip" "$GOLDEN_DIR/array_assign_dynamic_test.uplc" "$ARR_CTX" true

# --- Test 11: perform_thru_test (multi-paragraph PERFORM ... THRU) ---
echo ""
echo "11. perform_thru_test (paragraph binding via inline splice)"
run_test "PERFORM STEP-1 THRU STEP-3 sums to 6" "$GOLDEN_DIR/perform_thru_test.uplc" "$ARR_CTX" true

# --- Test 12: move_corresponding_test (qualified WS field access) ---
echo ""
echo "12. move_corresponding_test (qualified WS bindings)"
run_test "MOVE CORRESPONDING copies ALPHA + BETA" "$GOLDEN_DIR/move_corresponding_test.uplc" "$ARR_CTX" true

# --- Test 13: inspect_all_test (INSPECT TALLYING ALL on WS array) ---
echo ""
echo "13. inspect_all_test (INSPECT TALLYING FOR ALL on WS-OCCURS array)"
run_test "Count 3 sevens in [7,11,7,5,7]" "$GOLDEN_DIR/inspect_all_test.uplc" "$ARR_CTX" true

# --- Test 14: search_test (SEARCH walks the table) ---
echo ""
echo "14. search_test (SEARCH WHEN over OCCURS array)"
run_test "Find 13 in [7,11,13,17]" "$GOLDEN_DIR/search_test.uplc" "$ARR_CTX" true

# --- Test 15: search_all_test (SEARCH ALL falls back to linear scan) ---
echo ""
echo "15. search_all_test (SEARCH ALL WHEN over OCCURS array)"
run_test "Find 15 in [5,10,15,20]" "$GOLDEN_DIR/search_all_test.uplc" "$ARR_CTX" true

# --- Test 16: string_unstring_test (STRING concat + UNSTRING split) ---
echo ""
echo "16. string_unstring_test (STRING + UNSTRING round-trip)"
run_test "Concat 'abc|xyz' then split on '|'" "$GOLDEN_DIR/string_unstring_test.uplc" "$ARR_CTX" true

# --- Test 17: bytestring_eq_test (PEqualsByteString dispatch in IF) ---
echo ""
echo "17. bytestring_eq_test (bytestring equality in conditions)"
run_test "WS-NAME = 'alice', != WS-OTHER" "$GOLDEN_DIR/bytestring_eq_test.uplc" "$ARR_CTX" true

# --- Test 18: call_test (CALL sha256 deterministic check) ---
echo ""
echo "18. call_test (CALL sha256 twice, results must agree)"
run_test "sha256('hello') equals itself" "$GOLDEN_DIR/call_test.uplc" "$ARR_CTX" true

# --- Test 19: inspect_replacing_test (INSPECT REPLACING ALL) ---
echo ""
echo "19. inspect_replacing_test (INSPECT REPLACING ALL substitution)"
run_test "REPLACING ALL 'A' BY 'X' yields 'XBCXBCXBCX'" "$GOLDEN_DIR/inspect_replacing_test.uplc" "$ARR_CTX" true

# --- Test 20: assert_test (ASSERT OUTPUT 0 HAS-DATUM with V3 ctx) ---
# Build a TxInfo whose outputs[0] carries an OutputDatumHash variant
# (Constr 1 [B <empty>]) — WS-EXPECTED-DATUM defaults to VALUE SPACES
# which lowers to an empty bytestring lifted via PBData.
echo ""
echo "20. assert_test (ASSERT OUTPUT 0 HAS-DATUM matches)"
DUMMY_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
TXOUT_OK="Constr 0 [$DUMMY_ADDR, Map [], Constr 1 [B #6f6b], Constr 1 []]"
TXINFO_ASSERT=$(build_txinfo "List []" "" "List [$TXOUT_OK]" "Map []")
CTX_ASSERT_OK=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_ASSERT")
run_test "valid: output[0] datum hash matches WS-EXPECTED-DATUM" "$GOLDEN_DIR/assert_test.uplc" "$CTX_ASSERT_OK" true

# Reject scenario: output's datum hash differs from the expected.
TXOUT_WRONG="Constr 0 [$DUMMY_ADDR, Map [], Constr 1 [B #ff], Constr 1 []]"
TXINFO_ASSERT_BAD=$(build_txinfo "List []" "" "List [$TXOUT_WRONG]" "Map []")
CTX_ASSERT_BAD=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_ASSERT_BAD")
run_test "invalid: output[0] datum hash mismatch" "$GOLDEN_DIR/assert_test.uplc" "$CTX_ASSERT_BAD" false

# --- Test 21: perform_backward_test (mixed forward + backward paragraph refs) ---
echo ""
echo "21. perform_backward_test (PERFORM refs in both directions)"
run_test "INIT + 2 USE-BUMP rounds sum to 4" "$GOLDEN_DIR/perform_backward_test.uplc" "$ARR_CTX" true

# --- Test 22: assert_matches_test (ASSERT OUTPUT 0 MATCHES D-REDEEMER) ---
# The contract compares outputs[0] (Data) against the redeemer (Data).
# Use a distinct shape that's easy to construct identically in both
# places — a Constr 7 [I 42] sentinel.
echo ""
echo "22. assert_matches_test (ASSERT OUTPUT 0 MATCHES redeemer)"
ASSERT_PAYLOAD="Constr 7 [I 42]"
TXINFO_MATCH_OK=$(build_txinfo "List []" "" "List [$ASSERT_PAYLOAD]" "Map []")
CTX_MATCH_OK=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_MATCH_OK" "$ASSERT_PAYLOAD")
run_test "valid: outputs[0] equals redeemer" "$GOLDEN_DIR/assert_matches_test.uplc" "$CTX_MATCH_OK" true

ASSERT_PAYLOAD_OTHER="Constr 8 [I 99]"
TXINFO_MATCH_BAD=$(build_txinfo "List []" "" "List [$ASSERT_PAYLOAD_OTHER]" "Map []")
CTX_MATCH_BAD=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_MATCH_BAD" "$ASSERT_PAYLOAD")
run_test "invalid: outputs[0] differs from redeemer" "$GOLDEN_DIR/assert_matches_test.uplc" "$CTX_MATCH_BAD" false

# --- Test 23: assert_has_value_test (ASSERT OUTPUT 0 HAS-VALUE D-REDEEMER) ---
# Compares outputs[0].value (Map Data, field 1 of TxOut Constr 0 [...]) against
# the redeemer Data. We construct a TxOut whose value field is exactly the
# redeemer's Data — accept; then swap the value for the reject scenario.
echo ""
echo "23. assert_has_value_test (ASSERT OUTPUT 0 HAS-VALUE redeemer)"
VALUE_OK="Map [(B #aa, Map [(B #cc, I 100)])]"
VALUE_BAD="Map [(B #aa, Map [(B #cc, I 200)])]"
DUMMY_ADDR2="Constr 0 [Constr 0 [B #00], Constr 1 []]"
TXOUT_HV_OK="Constr 0 [$DUMMY_ADDR2, $VALUE_OK, Constr 0 [], Constr 1 []]"
TXOUT_HV_BAD="Constr 0 [$DUMMY_ADDR2, $VALUE_BAD, Constr 0 [], Constr 1 []]"
TXINFO_HV_OK=$(build_txinfo "List []" "" "List [$TXOUT_HV_OK]" "Map []")
TXINFO_HV_BAD=$(build_txinfo "List []" "" "List [$TXOUT_HV_BAD]" "Map []")
CTX_HV_OK=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_HV_OK" "$VALUE_OK")
CTX_HV_BAD=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_HV_BAD" "$VALUE_OK")
run_test "valid: outputs[0].value equals redeemer" "$GOLDEN_DIR/assert_has_value_test.uplc" "$CTX_HV_OK" true
run_test "invalid: outputs[0].value differs from redeemer" "$GOLDEN_DIR/assert_has_value_test.uplc" "$CTX_HV_BAD" false

# --- Test 24: assert_minted_value_test (ASSERT MINTED-VALUE IS D-REDEEMER) ---
# Compares txInfo.mint (Map Data, field 4 of TxInfo) against the redeemer Data.
echo ""
echo "24. assert_minted_value_test (ASSERT MINTED-VALUE IS redeemer)"
MINT_OK="Map [(B #aabb, Map [(B #ccdd, I 1)])]"
MINT_BAD="Map [(B #aabb, Map [(B #ccdd, I 5)])]"
TXINFO_MV_OK=$(build_txinfo "List []" "" "List []" "$MINT_OK")
TXINFO_MV_BAD=$(build_txinfo "List []" "" "List []" "$MINT_BAD")
CTX_MV_OK=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_MV_OK" "$MINT_OK")
CTX_MV_BAD=$(build_spending_ctx "Constr 0 [I 0]" "$TXINFO_MV_BAD" "$MINT_OK")
run_test "valid: mint equals redeemer" "$GOLDEN_DIR/assert_minted_value_test.uplc" "$CTX_MV_OK" true
run_test "invalid: mint differs from redeemer" "$GOLDEN_DIR/assert_minted_value_test.uplc" "$CTX_MV_BAD" false

# --- Test 25: builtin_extras_test (cons-bytestring round-trip) ---
# Prepends byte 65 ('A') to bytestring "BCD"; expects "ABCD".
echo ""
echo "25. builtin_extras_test (cons-bytestring)"
DUMMY_CTX_BE=$(build_spending_ctx "Constr 0 [I 0]" "$(build_txinfo "List []" "" "List []" "Map []")")
run_test "valid: cons 65 onto 'BCD' yields 'ABCD'" "$GOLDEN_DIR/builtin_extras_test.uplc" "$DUMMY_CTX_BE" true

# --- Test 26: wide_integer_test (S9(18) * S9(18) = S9(36) round-trip) ---
# Verifies wide-integer arithmetic survives the full pipeline. The
# contract does P = A*B then checks P/B = A for A=B=10^18 - 1.
echo ""
echo "26. wide_integer_test (S9(36) round-trip)"
DUMMY_CTX_WI=$(build_spending_ctx "Constr 0 [I 0]" "$(build_txinfo "List []" "" "List []" "Map []")")
run_test "valid: (10^18-1)^2 / (10^18-1) = 10^18-1" "$GOLDEN_DIR/wide_integer_test.uplc" "$DUMMY_CTX_WI" true

# --- Test 26b: compute_reject_guard_test (regression: fused COMPUTE + IF REJECT polarity) ---
echo ""
echo "26b. compute_reject_guard_test (COMPUTE followed by IF < REJECT)"
COMPUTE_GUARD_TXINFO=$(build_txinfo "List []" "" "List []" "Map []")
COMPUTE_GUARD_DATUM_OK="Constr 0 [I 5, I 10]"
COMPUTE_GUARD_DATUM_BAD="Constr 0 [I 5, I 9]"
run_test "valid: output equals computed minimum" "$GOLDEN_DIR/compute_reject_guard_test.uplc" \
  "$(build_spending_ctx "$COMPUTE_GUARD_DATUM_OK" "$COMPUTE_GUARD_TXINFO")" true
run_test "invalid: output below computed minimum" "$GOLDEN_DIR/compute_reject_guard_test.uplc" \
  "$(build_spending_ctx "$COMPUTE_GUARD_DATUM_BAD" "$COMPUTE_GUARD_TXINFO")" false

# --- Test 26c: evaluate_fallthrough_test (non-TRUE EVALUATE fall-through) ---
# Regression for the value-EVALUATE clause-terminality bug: every
# Condition/RangeCond WHEN arm used to be terminal, so only the first
# was honoured. SUBJECT = 15 (WS const) must hit the SECOND range
# (10 THRU 19) and REJECT; pre-fix it fell through to ACCEPT.
echo ""
echo "26c. evaluate_fallthrough_test (EVALUATE range fall-through)"
DUMMY_CTX_EF=$(build_spending_ctx "Constr 0 [I 0]" "$(build_txinfo "List []" "" "List []" "Map []")")
run_test "invalid: SUBJECT=15 hits second range (10 THRU 19) -> reject" "$GOLDEN_DIR/evaluate_fallthrough_test.uplc" "$DUMMY_CTX_EF" false

# --- Test 27: amm_demo (constant-product AMM swap math) ---
# Stage-1 datum-only AMM. Datum is (reserve_A, reserve_B). Redeemer
# is (direction, input, min_output, proposed_new_A, proposed_new_B).
# With x=1000, y=2000, dx=100 (A→B):
#   dx_fee = 100 * 997 = 99700
#   dy     = (2000 * 99700) / (1000*1000 + 99700) = 199400000 / 1099700 = 181
#   new    = (1100, 1819) ; k_old = 2_000_000, k_new = 2_000_900 ≥ k_old ✓
echo ""
echo "27. amm_demo (constant-product swap)"
AMM_DATUM="Constr 0 [I 1000, I 2000]"
TXINFO_AMM=$(build_txinfo "List []" "" "List []" "Map []")
# Accept: A→B 100→181, proposed=(1100,1819).
AMM_REDEEMER_OK="Constr 0 [I 0, I 100, I 180, I 1100, I 1819]"
CTX_AMM_OK="(con data (Constr 0 [$TXINFO_AMM, $AMM_REDEEMER_OK, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$AMM_DATUM]]]))"
run_test "valid: A→B 100→181 swap" "$GOLDEN_DIR/amm_demo.uplc" "$CTX_AMM_OK" true

# Reject: slippage — user demands min_output = 200 but computed dy = 181.
AMM_REDEEMER_SLIP="Constr 0 [I 0, I 100, I 200, I 1100, I 1819]"
CTX_AMM_SLIP="(con data (Constr 0 [$TXINFO_AMM, $AMM_REDEEMER_SLIP, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$AMM_DATUM]]]))"
run_test "invalid: slippage (min_output > computed dy)" "$GOLDEN_DIR/amm_demo.uplc" "$CTX_AMM_SLIP" false

# Reject: proposed_new_A disagrees with computed (1101 ≠ 1100).
AMM_REDEEMER_BAD="Constr 0 [I 0, I 100, I 180, I 1101, I 1819]"
CTX_AMM_BAD="(con data (Constr 0 [$TXINFO_AMM, $AMM_REDEEMER_BAD, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$AMM_DATUM]]]))"
run_test "invalid: proposed-new-A disagrees" "$GOLDEN_DIR/amm_demo.uplc" "$CTX_AMM_BAD" false

# Reject: zero input.
AMM_REDEEMER_ZERO="Constr 0 [I 0, I 0, I 0, I 1000, I 2000]"
CTX_AMM_ZERO="(con data (Constr 0 [$TXINFO_AMM, $AMM_REDEEMER_ZERO, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$AMM_DATUM]]]))"
run_test "invalid: zero input rejected" "$GOLDEN_DIR/amm_demo.uplc" "$CTX_AMM_ZERO" false

# Accept: B→A symmetric. dx_in_b=100 → dy_out_a=47 ; new=(953, 2100).
AMM_REDEEMER_B2A="Constr 0 [I 1, I 100, I 47, I 953, I 2100]"
CTX_AMM_B2A="(con data (Constr 0 [$TXINFO_AMM, $AMM_REDEEMER_B2A, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$AMM_DATUM]]]))"
run_test "valid: B→A 100→47 swap" "$GOLDEN_DIR/amm_demo.uplc" "$CTX_AMM_B2A" true

# --- Test 28: value_of_asset_test (multi-asset Value Map lookup) ---
# outputs[0].value = { policy-A: { name-A1: 100, name-A2: 50 },
#                      policy-B: { name-B1: 7 } }
# Five lookups: (A,A1)→100, (A,A2)→50, (B,B1)→7, (X,X)→0 (absent),
# (A,X)→0 (present policy, absent name).
echo ""
echo "28. value_of_asset_test (multi-asset map lookup)"
VAL_MAP_V="Map [(B #4141, Map [(B #4e31, I 100), (B #4e32, I 50)]), (B #4242, Map [(B #4d31, I 7)])]"
DUMMY_ADDR_V="Constr 0 [Constr 0 [B #00], Constr 1 []]"
TXOUT_V="Constr 0 [$DUMMY_ADDR_V, $VAL_MAP_V, Constr 0 [], Constr 1 []]"
TXI_V="Constr 0 [List [], List [], List [$TXOUT_V], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
CTX_V="(con data (Constr 0 [$TXI_V, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 0]]]]))"
run_test "valid: all five lookups produce expected amounts" "$GOLDEN_DIR/value_of_asset_test.uplc" "$CTX_V" true

# --- Test 29: assert_at_script_test (ASSERT OUTPUT N AT SCRIPT-HASH) ---
echo ""
echo "29. assert_at_script_test (ASSERT OUTPUT N AT SCRIPT-HASH)"
HASH_AS="abababababababababababababababababababababababababababab"
SCRIPT_ADDR_AS="Constr 0 [Constr 1 [B #${HASH_AS}], Constr 1 []]"
PUBKEY_ADDR_AS="Constr 0 [Constr 0 [B #${HASH_AS}], Constr 1 []]"
DIFF_ADDR_AS="Constr 0 [Constr 1 [B #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd], Constr 1 []]"
mk_ctx_as () {
  local addr="$1"
  local tx="Constr 0 [$addr, Map [], Constr 0 [], Constr 1 []]"
  local txi="Constr 0 [List [], List [], List [$tx], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [$txi, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 0]]]]))"
}
run_test "valid: script credential matches"          "$GOLDEN_DIR/assert_at_script_test.uplc" "$(mk_ctx_as "$SCRIPT_ADDR_AS")" true
run_test "invalid: pubkey credential not script"      "$GOLDEN_DIR/assert_at_script_test.uplc" "$(mk_ctx_as "$PUBKEY_ADDR_AS")" false
run_test "invalid: different script hash"             "$GOLDEN_DIR/assert_at_script_test.uplc" "$(mk_ctx_as "$DIFF_ADDR_AS")" false

# --- Test 30: amm_stage2 (deployable constant-product AMM) ---
# Combines all three Stage-2 primitives: AT SCRIPT-HASH, value-of-output-asset,
# HAS-DATUM-CONSTR. Pool reserves (1000, 2000); swap A→B input 100 → output 181;
# new reserves (1100, 1819).
echo ""
echo "30. amm_stage2 (deployable AMM)"
HASH_S2="abababababababababababababababababababababababababababab"
SCRIPT_ADDR_S2="Constr 0 [Constr 1 [B #${HASH_S2}], Constr 1 []]"
USER_ADDR_S2="Constr 0 [Constr 0 [B #00], Constr 1 []]"
DATUM_S2="Constr 0 [I 1000, I 2000]"
REDEEMER_S2="Constr 0 [I 0, I 100, I 180]"
USER_OUT_S2="Constr 0 [$USER_ADDR_S2, Map [(B #4242, Map [(B #5442, I 181)])], Constr 0 [], Constr 1 []]"
POOL_VAL_S2="Map [(B #4141, Map [(B #5441, I 1100)]), (B #4242, Map [(B #5442, I 1819)])]"
POOL_DATUM_S2="Constr 2 [Constr 0 [I 1100, I 1819]]"
POOL_OUT_S2="Constr 0 [$SCRIPT_ADDR_S2, $POOL_VAL_S2, $POOL_DATUM_S2, Constr 1 []]"
mk_ctx_s2 () {
  local pool="$1"
  local txi="Constr 0 [List [], List [], List [$USER_OUT_S2, $pool], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [$txi, $REDEEMER_S2, Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$DATUM_S2]]]))"
}
run_test "valid: A→B swap, pool stays at script with new value+datum" "$GOLDEN_DIR/amm_stage2.uplc" "$(mk_ctx_s2 "$POOL_OUT_S2")" true

# Reject: pool redirected to user.
POOL_USERADDR="Constr 0 [$USER_ADDR_S2, $POOL_VAL_S2, $POOL_DATUM_S2, Constr 1 []]"
run_test "invalid: pool redirected to user address"   "$GOLDEN_DIR/amm_stage2.uplc" "$(mk_ctx_s2 "$POOL_USERADDR")" false

# Reject: pool value tampered (A=1000 instead of 1100).
POOL_VAL_BAD="Map [(B #4141, Map [(B #5441, I 1000)]), (B #4242, Map [(B #5442, I 1819)])]"
POOL_BADVAL="Constr 0 [$SCRIPT_ADDR_S2, $POOL_VAL_BAD, $POOL_DATUM_S2, Constr 1 []]"
run_test "invalid: pool value (A) tampered"           "$GOLDEN_DIR/amm_stage2.uplc" "$(mk_ctx_s2 "$POOL_BADVAL")" false

# Reject: pool datum tampered (A=1099 instead of 1100).
POOL_DATUM_BAD="Constr 2 [Constr 0 [I 1099, I 1819]]"
POOL_BADDAT="Constr 0 [$SCRIPT_ADDR_S2, $POOL_VAL_S2, $POOL_DATUM_BAD, Constr 1 []]"
run_test "invalid: pool datum tampered"               "$GOLDEN_DIR/amm_stage2.uplc" "$(mk_ctx_s2 "$POOL_BADDAT")" false

finish_if_requested 30

# --- Test 31: lp_token_policy (LP-token minting policy) ---
# Companion to amm_stage2: validates that an LP-token mint matches a
# redeemer-declared transition and that the pool's new state is at the
# AMM pool spending script with the correct datum.
#
# Old reserves (1000, 2000), old supply 100; new reserves (1100, 1819),
# new supply 110; mint delta 10.
echo ""
echo "31. lp_token_policy (LP-token minting policy)"
HASH_LP="abababababababababababababababababababababababababababab"
POL_LP="aabb"
NAME_LP="4c50"                                # "LP" in ASCII hex
SCRIPT_ADDR_LP="Constr 0 [Constr 1 [B #${HASH_LP}], Constr 1 []]"
USER_ADDR_LP="Constr 0 [Constr 0 [B #00], Constr 1 []]"
USER_OUT_LP="Constr 0 [$USER_ADDR_LP, Map [], Constr 0 [], Constr 1 []]"
POOL_DATUM_LP="Constr 2 [Constr 0 [I 1100, I 1819, I 110]]"
POOL_OUT_LP="Constr 0 [$SCRIPT_ADDR_LP, Map [], $POOL_DATUM_LP, Constr 1 []]"
REDEEMER_LP="Constr 0 [I 1000, I 2000, I 100, I 1100, I 1819, I 10]"
MINT_LP_OK="Map [(B #${POL_LP}, Map [(B #${NAME_LP}, I 10)])]"
mk_ctx_lp () {
  local mint="$1"
  local pool_out="$2"
  local txi="Constr 0 [List [], List [], List [$USER_OUT_LP, $pool_out], I 0, $mint, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [$txi, $REDEEMER_LP, Constr 0 [B #${POL_LP}]]))"
}
run_test "valid: mint delta=10 matches redeemer; pool output correct" "$GOLDEN_DIR/lp_token_policy.uplc" "$(mk_ctx_lp "$MINT_LP_OK" "$POOL_OUT_LP")" true

# Reject: mint amount disagrees with redeemer (delta=11 not 10).
MINT_LP_BAD="Map [(B #${POL_LP}, Map [(B #${NAME_LP}, I 11)])]"
run_test "invalid: mint amount disagrees with redeemer" "$GOLDEN_DIR/lp_token_policy.uplc" "$(mk_ctx_lp "$MINT_LP_BAD" "$POOL_OUT_LP")" false

# Reject: pool output redirected to user (not at script).
POOL_OUT_USER_LP="Constr 0 [$USER_ADDR_LP, Map [], $POOL_DATUM_LP, Constr 1 []]"
run_test "invalid: pool output not at AMM script"       "$GOLDEN_DIR/lp_token_policy.uplc" "$(mk_ctx_lp "$MINT_LP_OK" "$POOL_OUT_USER_LP")" false

# Reject: pool datum doesn't reflect new supply (110 → 109).
POOL_DATUM_BAD_LP="Constr 2 [Constr 0 [I 1100, I 1819, I 109]]"
POOL_OUT_BADDAT_LP="Constr 0 [$SCRIPT_ADDR_LP, Map [], $POOL_DATUM_BAD_LP, Constr 1 []]"
run_test "invalid: pool datum mis-records new supply"   "$GOLDEN_DIR/lp_token_policy.uplc" "$(mk_ctx_lp "$MINT_LP_OK" "$POOL_OUT_BADDAT_LP")" false

# --- Test 32: ref_input_test (Phase 0.1 — reference-input lookup) ---
# Exercises SELECT name ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH.
# The V3 preamble walks txInfo.reference_inputs to find one whose
# address has script credential matching the declared hash, then
# binds its inline datum to PRICE-FEED.
echo ""
echo "32. ref_input_test (reference-input lookup)"
HASH_RI="abababababababababababababababababababababababababababab"
SC_RI="Constr 1 [B #${HASH_RI}]"
ADDR_RI="Constr 0 [${SC_RI}, Constr 1 []]"
OTHER_HASH="cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"
OTHER_SC="Constr 1 [B #${OTHER_HASH}]"
OTHER_ADDR="Constr 0 [${OTHER_SC}, Constr 1 []]"
PUBKEY_ADDR_RI="Constr 0 [Constr 0 [B #${HASH_RI}], Constr 1 []]"
mk_ri_ctx () {
  local ri_list="$1"
  local price="$2"
  local datum_inner="Constr 0 [I 7, I ${price}, I 1000]"
  local _unused="$datum_inner"  # kept for grep visibility
  local txi="Constr 0 [List [], ${ri_list}, List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
mk_ri () {
  local addr="$1"
  local price="$2"
  local datum="Constr 2 [Constr 0 [I 7, I ${price}, I 1000]]"
  local txo="Constr 0 [${addr}, Map [], ${datum}, Constr 1 []]"
  echo "Constr 0 [Constr 0 [B #aabb, I 0], ${txo}]"
}
RI_OK=$(mk_ri "$ADDR_RI" 100)
RI_BAD_PRICE=$(mk_ri "$ADDR_RI" 0)
RI_WRONG_HASH=$(mk_ri "$OTHER_ADDR" 100)
RI_PUBKEY=$(mk_ri "$PUBKEY_ADDR_RI" 100)

run_test "valid: matching ref input with positive price"          "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List [${RI_OK}]" 100)" true
run_test "invalid: matching ref input but non-positive price"      "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List [${RI_BAD_PRICE}]" 0)" false
run_test "invalid: empty reference-input list"                     "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List []" 0)" false
run_test "invalid: ref input has wrong script hash"                "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List [${RI_WRONG_HASH}]" 100)" false
run_test "invalid: ref input has pubkey credential (not script)"   "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List [${RI_PUBKEY}]" 100)" false
run_test "valid: first ref input mismatches, second matches"       "$GOLDEN_DIR/ref_input_test.uplc" "$(mk_ri_ctx "List [${RI_WRONG_HASH}, ${RI_OK}]" 100)" true

# --- Test 33: oracle_feed (Phase 1 — admin-signed price-feed updater) ---
# REJECT-ONLY coverage. The validator's signature check requires a
# real ed25519 keypair; positive-path testing needs a signing tool
# outside this dev shell (cardano-cli or PyNaCl).
# Reject paths reachable without a valid signature:
#   1. NEW-ROUND-ID not monotonic — fails BEFORE the sig check.
#   2. Garbage signature with otherwise-valid redeemer/outputs —
#      fails AT the sig check. The output / datum-continuation
#      checks happen after the sig in the contract, so they are
#      indirectly exercised by this scenario too.
echo ""
echo "33. oracle_feed (admin-signed updater, reject paths)"
FEED_HASH="cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"
FEED_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${FEED_HASH}], Constr 1 []]"
GARBAGE_SIG="B #00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
# Constr 0 [I new-rid, I new-price, I new-pub, B sig] — redeemer shape.
build_oracle_redeemer () {
  local new_rid="$1"; local new_price="$2"; local new_pub="$3"
  echo "Constr 0 [I ${new_rid}, I ${new_price}, I ${new_pub}, ${GARBAGE_SIG}]"
}
# Spending ScriptContext for our datum/redeemer/output shape.
build_oracle_ctx () {
  local datum="$1"; local redeemer="$2"; local out_addr="$3"
  local out_datum="$4"
  local txout="Constr 0 [${out_addr}, Map [], ${out_datum}, Constr 1 []]"
  local txi="Constr 0 [List [], List [], List [${txout}], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
ORACLE_DATUM_INIT="Constr 0 [I 0, I 100, I 1000]"
ORACLE_NEW_DATUM_GOOD="Constr 2 [Constr 0 [I 1, I 101, I 1100]]"

# Reject: NEW-ROUND-ID is 2, not 0+1=1. Fails at the monotonic check
# BEFORE the signature step (sig can be anything).
RED_BAD_ROUND=$(build_oracle_redeemer 2 101 1100)
run_test "invalid: non-monotonic round-id" "$GOLDEN_DIR/oracle_feed.uplc" \
  "$(build_oracle_ctx "$ORACLE_DATUM_INIT" "$RED_BAD_ROUND" "$FEED_SCRIPT_ADDR" "$ORACLE_NEW_DATUM_GOOD")" false

# Reject: monotonic round + matching output/datum, but garbage admin
# signature. Fails at verify-ed25519. (Indirectly demonstrates the
# digest construction reaches the verify primop.)
RED_OK_SHAPE=$(build_oracle_redeemer 1 101 1100)
run_test "invalid: garbage admin signature" "$GOLDEN_DIR/oracle_feed.uplc" \
  "$(build_oracle_ctx "$ORACLE_DATUM_INIT" "$RED_OK_SHAPE" "$FEED_SCRIPT_ADDR" "$ORACLE_NEW_DATUM_GOOD")" false

# --- Test 34: oracle_consumer_demo (Phase 1 — ref-input + signatory) ---
# Locks funds and releases when the oracle PRICE > threshold AND
# OWNER-PKH is in txInfo.signatories. Reads the oracle via reference
# input — no need for a real ed25519 signature on this side.
echo ""
echo "34. oracle_consumer_demo (oracle-gated release)"
OWNER_PKH="11111111111111111111111111111111111111111111111111111111"
WRONG_PKH="22222222222222222222222222222222222222222222222222222222"
ORACLE_FEED_TXOUT="Constr 0 [${FEED_SCRIPT_ADDR}, Map [], Constr 2 [Constr 0 [I 0, I 100, I 1000]], Constr 1 []]"
ORACLE_FEED_TXIN="Constr 0 [Constr 0 [B #aabb, I 0], ${ORACLE_FEED_TXOUT}]"
build_consumer_ctx () {
  local datum="$1"; local sigs="$2"; local refs="$3"
  local txi="Constr 0 [List [], ${refs}, List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
DATUM_TH_50="Constr 0 [I 50, B #${OWNER_PKH}]"
DATUM_TH_200="Constr 0 [I 200, B #${OWNER_PKH}]"
SIGS_OWNER="List [B #${OWNER_PKH}]"
SIGS_WRONG="List [B #${WRONG_PKH}]"
SIGS_EMPTY="List []"
REFS_WITH_FEED="List [${ORACLE_FEED_TXIN}]"
REFS_EMPTY="List []"

run_test "valid: price 100 > threshold 50, owner signs"            "$GOLDEN_DIR/oracle_consumer_demo.uplc" "$(build_consumer_ctx "$DATUM_TH_50"  "$SIGS_OWNER" "$REFS_WITH_FEED")" true
run_test "invalid: price 100 < threshold 200 (below threshold)"     "$GOLDEN_DIR/oracle_consumer_demo.uplc" "$(build_consumer_ctx "$DATUM_TH_200" "$SIGS_OWNER" "$REFS_WITH_FEED")" false
run_test "invalid: threshold OK but owner not in signatories"       "$GOLDEN_DIR/oracle_consumer_demo.uplc" "$(build_consumer_ctx "$DATUM_TH_50"  "$SIGS_WRONG" "$REFS_WITH_FEED")" false
run_test "invalid: empty signatories"                               "$GOLDEN_DIR/oracle_consumer_demo.uplc" "$(build_consumer_ctx "$DATUM_TH_50"  "$SIGS_EMPTY" "$REFS_WITH_FEED")" false
run_test "invalid: oracle reference input missing"                  "$GOLDEN_DIR/oracle_consumer_demo.uplc" "$(build_consumer_ctx "$DATUM_TH_50"  "$SIGS_OWNER" "$REFS_EMPTY")" false

# --- Test 35: cdp_vault (Phase 2 — Indigo-style CDP, 6 paths) ---
# DEPOSIT/WITHDRAW/MINT/BURN/LIQUIDATE/CLOSE redeemer dispatch via
# EVALUATE on 88-level action tags. Oracle PRICE read from a
# reference input at the Phase 1 oracle's hash. Ratio test:
# coll × price × 10000 ≥ RATIO_BPS × debt × 10^6, with MIN=15000
# (150% min ratio for WITHDRAW/MINT) and LIQ=13000 (130% liquid-
# ation threshold for LIQUIDATE).
echo ""
echo "35. cdp_vault (CDP, 6 redeemer paths)"
CDP_VAULT_HASH="deaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddead"
CDP_VAULT_ADDR="Constr 0 [Constr 1 [B #${CDP_VAULT_HASH}], Constr 1 []]"
# Oracle feed reference input — same hash as Test 32/34 (FEED_HASH).
ORACLE_REF_PRICE_1M="Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${FEED_SCRIPT_ADDR}, Map [], Constr 2 [Constr 0 [I 0, I 1000000, I 1700000000]], Constr 1 []]]"
REFS_ORACLE="List [${ORACLE_REF_PRICE_1M}]"

build_cdp_datum () {
  local pkh="$1"; local coll="$2"; local debt="$3"; local opened="$4"
  echo "Constr 0 [B #${pkh}, I ${coll}, I ${debt}, I ${opened}]"
}
build_cdp_redeemer () {
  local action="$1"; local amount="$2"
  echo "Constr 0 [I ${action}, I ${amount}]"
}
build_cdp_output () {
  local pkh="$1"; local coll="$2"; local debt="$3"; local opened="$4"
  local dat="Constr 0 [B #${pkh}, I ${coll}, I ${debt}, I ${opened}]"
  local inl="Constr 2 [${dat}]"
  echo "Constr 0 [${CDP_VAULT_ADDR}, Map [], ${inl}, Constr 1 []]"
}
build_cdp_ctx () {
  local datum="$1"; local redeemer="$2"; local out="$3"
  local sigs="$4"; local refs="$5"; local mint="${6:-Map []}"
  local txi="Constr 0 [List [], ${refs}, List [${out}], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}

CDP_OWNER="${OWNER_PKH}"
SIGS_CDP_OWNER="List [B #${CDP_OWNER}]"
SIGS_CDP_EMPTY="List []"
OPENED=1700000000
CDP_IUSD_POLICY="feedfacefeedfacefeedfacefeedfacefeedfacefeedfacefeedface"
CDP_IUSD_NAME="69555344"  # "iUSD" in hex
mint_iusd () {
  echo "Map [(B #${CDP_IUSD_POLICY}, Map [(B #${CDP_IUSD_NAME}, I $1)])]"
}
MINT_NONE="Map []"
MINT_IUSD_POS_2000=$(mint_iusd 2000)
MINT_IUSD_NEG_2000=$(mint_iusd -2000)
MINT_IUSD_NEG_7000=$(mint_iusd -7000)
MINT_IUSD_NEG_5000=$(mint_iusd -5000)

# 1. DEPOSIT happy: coll 10000+1000=11000. iUSD mint must be 0.
DATUM_D=$(build_cdp_datum "$CDP_OWNER" 10000 5000 $OPENED)
RED_DEPOSIT=$(build_cdp_redeemer 0 1000)
OUT_DEPOSIT=$(build_cdp_output "$CDP_OWNER" 11000 5000 $OPENED)
run_test "valid: DEPOSIT 1000, owner signs, no iUSD mint" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_DEPOSIT" "$OUT_DEPOSIT" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" true

# 2. DEPOSIT but no owner signature.
run_test "invalid: DEPOSIT without owner signature" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_DEPOSIT" "$OUT_DEPOSIT" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_NONE")" false

# 2b (v4): DEPOSIT but the tx also mints iUSD — reject.
run_test "invalid: DEPOSIT with stray iUSD mint" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_DEPOSIT" "$OUT_DEPOSIT" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_IUSD_POS_2000")" false

# 3. WITHDRAW happy: coll 15000→10000, debt 5000. Ratio:
#    10000*1e6*10000=1e14 ≥ 15000*5000*1e6=7.5e13 ✓ ; iUSD mint = 0.
DATUM_W=$(build_cdp_datum "$CDP_OWNER" 15000 5000 $OPENED)
RED_WITHDRAW_OK=$(build_cdp_redeemer 1 5000)
OUT_WITHDRAW_OK=$(build_cdp_output "$CDP_OWNER" 10000 5000 $OPENED)
run_test "valid: WITHDRAW 5000, post-ratio 200% > 150%" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_W" "$RED_WITHDRAW_OK" "$OUT_WITHDRAW_OK" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" true

# 4. WITHDRAW that breaks ratio: coll 10000→6000, debt 5000.
DATUM_W2=$(build_cdp_datum "$CDP_OWNER" 10000 5000 $OPENED)
RED_WITHDRAW_BAD=$(build_cdp_redeemer 1 4000)
OUT_WITHDRAW_BAD=$(build_cdp_output "$CDP_OWNER" 6000 5000 $OPENED)
run_test "invalid: WITHDRAW breaks 150% ratio" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_W2" "$RED_WITHDRAW_BAD" "$OUT_WITHDRAW_BAD" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" false

# 5. MINT happy: coll 15000, debt 5000→7000. Ratio OK ; iUSD mint = +2000.
DATUM_M=$(build_cdp_datum "$CDP_OWNER" 15000 5000 $OPENED)
RED_MINT_OK=$(build_cdp_redeemer 2 2000)
OUT_MINT_OK=$(build_cdp_output "$CDP_OWNER" 15000 7000 $OPENED)
run_test "valid: MINT 2000, post-ratio 214% > 150%, iUSD+2000" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_M" "$RED_MINT_OK" "$OUT_MINT_OK" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_IUSD_POS_2000")" true

# 5b (v4): MINT 2000 but no iUSD mint in tx — reject.
run_test "invalid: MINT without corresponding iUSD mint" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_M" "$RED_MINT_OK" "$OUT_MINT_OK" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" false

# 5c (v4): MINT 2000 but iUSD mint amount disagrees (+1000 not +2000).
MINT_IUSD_POS_1000=$(mint_iusd 1000)
run_test "invalid: MINT iUSD mint amount mismatch" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_M" "$RED_MINT_OK" "$OUT_MINT_OK" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_IUSD_POS_1000")" false

# 6. MINT that breaks ratio: coll 15000, debt 5000→12000.
RED_MINT_BAD=$(build_cdp_redeemer 2 7000)
OUT_MINT_BAD=$(build_cdp_output "$CDP_OWNER" 15000 12000 $OPENED)
MINT_IUSD_POS_7000=$(mint_iusd 7000)
run_test "invalid: MINT breaks 150% ratio" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_M" "$RED_MINT_BAD" "$OUT_MINT_BAD" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_IUSD_POS_7000")" false

# 7. Unknown action tag (= 9): WHEN OTHER → reject (mint irrelevant).
RED_BAD_ACTION=$(build_cdp_redeemer 9 100)
run_test "invalid: unknown action tag" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_BAD_ACTION" "$OUT_DEPOSIT" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" false

# 8. Oracle reference input missing — preamble walker fails.
run_test "invalid: oracle reference input missing" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_W" "$RED_WITHDRAW_OK" "$OUT_WITHDRAW_OK" "$SIGS_CDP_OWNER" "List []" "$MINT_NONE")" false

# 9. BURN happy: debt 5000 → 3000 ; iUSD mint must be -2000.
DATUM_B=$(build_cdp_datum "$CDP_OWNER" 10000 5000 $OPENED)
RED_BURN_OK=$(build_cdp_redeemer 3 2000)
OUT_BURN_OK=$(build_cdp_output "$CDP_OWNER" 10000 3000 $OPENED)
run_test "valid: BURN 2000 (anyone-callable), iUSD-2000" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_B" "$RED_BURN_OK" "$OUT_BURN_OK" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_IUSD_NEG_2000")" true

# 9b (v4): BURN but iUSD mint amount mismatches the action.
run_test "invalid: BURN 2000 without corresponding iUSD burn" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_B" "$RED_BURN_OK" "$OUT_BURN_OK" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_NONE")" false

# 10. BURN exceeds outstanding debt.
RED_BURN_TOOBIG=$(build_cdp_redeemer 3 6000)
OUT_BURN_TOOBIG=$(build_cdp_output "$CDP_OWNER" 10000 -1000 $OPENED)
run_test "invalid: BURN amount exceeds debt" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_B" "$RED_BURN_TOOBIG" "$OUT_BURN_TOOBIG" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_NONE")" false

# 11. LIQUIDATE happy: coll=8000, debt=7000 ; iUSD mint = -7000.
DATUM_LIQ_BAD=$(build_cdp_datum "$CDP_OWNER" 8000 7000 $OPENED)
RED_LIQ=$(build_cdp_redeemer 4 0)
OUT_PASSTHROUGH=$(build_cdp_output "$CDP_OWNER" 0 0 $OPENED)
run_test "valid: LIQUIDATE under-collateralised vault, burn-all" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_LIQ_BAD" "$RED_LIQ" "$OUT_PASSTHROUGH" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_IUSD_NEG_7000")" true

# 11b (v4): LIQUIDATE but mint doesn't burn all the debt.
run_test "invalid: LIQUIDATE without burning all iUSD debt" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_LIQ_BAD" "$RED_LIQ" "$OUT_PASSTHROUGH" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_IUSD_NEG_2000")" false

# 12. LIQUIDATE on a healthy vault is rejected (mint irrelevant).
DATUM_LIQ_OK=$(build_cdp_datum "$CDP_OWNER" 15000 5000 $OPENED)
run_test "invalid: LIQUIDATE on healthy vault" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_LIQ_OK" "$RED_LIQ" "$OUT_PASSTHROUGH" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_IUSD_NEG_7000")" false

# 13. CLOSE happy: DATUM_D has debt=5000; owner signs ; iUSD-5000.
RED_CLOSE=$(build_cdp_redeemer 5 0)
run_test "valid: CLOSE owner-signed, burn iUSD-5000" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_CLOSE" "$OUT_PASSTHROUGH" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_IUSD_NEG_5000")" true

# 14. CLOSE without owner signature.
run_test "invalid: CLOSE without owner signature" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_CLOSE" "$OUT_PASSTHROUGH" "$SIGS_CDP_EMPTY" "$REFS_ORACLE" "$MINT_IUSD_NEG_5000")" false

# 14b (v4): CLOSE owner-signed but iUSD debt not fully burned.
run_test "invalid: CLOSE without burning all iUSD debt" "$GOLDEN_DIR/cdp_vault.uplc" \
  "$(build_cdp_ctx "$DATUM_D" "$RED_CLOSE" "$OUT_PASSTHROUGH" "$SIGS_CDP_OWNER" "$REFS_ORACLE" "$MINT_NONE")" false

# --- Test 36: tx_input_at_script_test (Phase 3 — ASSERT TX-INPUT primitive) ---
# Smoke-tests the bare ASSERT TX-INPUT AT SCRIPT-HASH primitive. The
# validator passes iff one of txInfo.inputs has a Script credential
# whose hash matches the SELECT-bound script-hash literal.
echo ""
echo "36. tx_input_at_script_test (ASSERT TX-INPUT)"
TXIA_HASH="abababababababababababababababababababababababababababab"
TXIA_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${TXIA_HASH}], Constr 1 []]"
TXIA_PUBKEY_ADDR="Constr 0 [Constr 0 [B #11111111111111111111111111111111111111111111111111111111], Constr 1 []]"
build_txininfo () {
  local addr="$1"
  echo "Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${addr}, Map [], Constr 0 [], Constr 1 []]]"
}
build_txia_ctx () {
  local inputs="$1"
  local txi="Constr 0 [${inputs}, List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
TXIA_MATCH=$(build_txininfo "$TXIA_SCRIPT_ADDR")
TXIA_NOMATCH=$(build_txininfo "$TXIA_PUBKEY_ADDR")
run_test "valid: tx input at matching script hash"        "$GOLDEN_DIR/tx_input_at_script_test.uplc" "$(build_txia_ctx "List [${TXIA_MATCH}]")"   true
run_test "invalid: tx input has pubkey credential"        "$GOLDEN_DIR/tx_input_at_script_test.uplc" "$(build_txia_ctx "List [${TXIA_NOMATCH}]")" false
run_test "invalid: empty input list"                       "$GOLDEN_DIR/tx_input_at_script_test.uplc" "$(build_txia_ctx "List []")"               false
run_test "valid: matching input second in a 2-element list" "$GOLDEN_DIR/tx_input_at_script_test.uplc" "$(build_txia_ctx "List [${TXIA_NOMATCH}, ${TXIA_MATCH}]")" true

# --- Test 37: order_listing (Phase 3 — first cross-script demo) ---
# Order-book listing with CANCEL (owner-signed) + MATCH (deadline +
# pool-input assertion). v1 trusts the batcher to construct the
# owner's payout output — the value-paid-to-pubkey primitive that
# would enforce it lands in Phase 3 v2.
echo ""
echo "37. order_listing (CANCEL + MATCH paths)"
ORDER_OWNER_PKH="${OWNER_PKH}"
ORDER_POOL_HASH="${TXIA_HASH}"
ORDER_POOL_ADDR="${TXIA_SCRIPT_ADDR}"
ORDER_POOL_TXIN=$(build_txininfo "$ORDER_POOL_ADDR")
ORDER_USER_TXIN=$(build_txininfo "$TXIA_PUBKEY_ADDR")
ORDER_DEADLINE=1000
# Offer: 100 of (B #01..., B #AA...); Want: 50 of (B #02..., B #BB...).
build_order_datum () {
  local pkh="$1"; local deadline="$2"
  echo "Constr 0 [B #${pkh}, B #0101010101010101010101010101010101010101010101010101010101, B #aaaa, I 100, B #0202020202020202020202020202020202020202020202020202020202, B #bbbb, I 50, I ${deadline}]"
}
build_order_redeemer () { echo "Constr 0 [I $1]"; }
build_order_ctx () {
  local datum="$1"; local redeemer="$2"; local sigs="$3"
  local inputs="$4"; local upper_bound_extended="$5"
  local vr="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [${upper_bound_extended}, Constr 1 []]]"
  local txi="Constr 0 [${inputs}, List [], List [], I 0, Map [], List [], Map [], ${vr}, ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
ORDER_DATUM=$(build_order_datum "$ORDER_OWNER_PKH" "$ORDER_DEADLINE")
RED_CANCEL=$(build_order_redeemer 0)
RED_MATCH=$(build_order_redeemer 1)
UB_BEFORE_DL="Constr 1 [I 999]"
UB_AFTER_DL="Constr 1 [I 2000]"
SIGS_ORDER_OWNER="List [B #${ORDER_OWNER_PKH}]"
SIGS_ORDER_EMPTY="List []"

# Owner payout TxOut — pubkey credential = OWNER-PKH, value carries
# WANT-POLICY=B #0202...02 + WANT-NAME=B #bbbb at the given amount.
build_owner_payout () {
  local amount="$1"
  local addr="Constr 0 [Constr 0 [B #${ORDER_OWNER_PKH}], Constr 1 []]"
  local val="Map [(B #0202020202020202020202020202020202020202020202020202020202, Map [(B #bbbb, I ${amount})])]"
  echo "Constr 0 [${addr}, ${val}, Constr 0 [], Constr 1 []]"
}
build_order_ctx_with_outputs () {
  local datum="$1"; local redeemer="$2"; local sigs="$3"
  local inputs="$4"; local outputs="$5"; local upper="$6"
  local vr="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [${upper}, Constr 1 []]]"
  local txi="Constr 0 [${inputs}, List [], ${outputs}, I 0, Map [], List [], Map [], ${vr}, ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
PAYOUT_OK=$(build_owner_payout 50)
PAYOUT_LOW=$(build_owner_payout 30)
PAYOUT_OUTPUTS_OK="List [${PAYOUT_OK}]"
PAYOUT_OUTPUTS_LOW="List [${PAYOUT_LOW}]"
PAYOUT_OUTPUTS_NONE="List []"

run_test "valid: CANCEL with owner signature" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_CANCEL" "$SIGS_ORDER_OWNER" "List []" "$PAYOUT_OUTPUTS_NONE" "$UB_BEFORE_DL")" true
run_test "invalid: CANCEL without owner signature" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_CANCEL" "$SIGS_ORDER_EMPTY" "List []" "$PAYOUT_OUTPUTS_NONE" "$UB_BEFORE_DL")" false
run_test "valid: MATCH with pool input + owner paid 50 ≥ 50" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_MATCH" "$SIGS_ORDER_EMPTY" "List [${ORDER_POOL_TXIN}]" "$PAYOUT_OUTPUTS_OK" "$UB_BEFORE_DL")" true
run_test "invalid: MATCH but owner paid only 30 < 50" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_MATCH" "$SIGS_ORDER_EMPTY" "List [${ORDER_POOL_TXIN}]" "$PAYOUT_OUTPUTS_LOW" "$UB_BEFORE_DL")" false
run_test "invalid: MATCH but no payout output to owner at all" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_MATCH" "$SIGS_ORDER_EMPTY" "List [${ORDER_POOL_TXIN}]" "$PAYOUT_OUTPUTS_NONE" "$UB_BEFORE_DL")" false
run_test "invalid: MATCH with no pool input" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_MATCH" "$SIGS_ORDER_EMPTY" "List [${ORDER_USER_TXIN}]" "$PAYOUT_OUTPUTS_OK" "$UB_BEFORE_DL")" false
run_test "invalid: MATCH after deadline expired" "$GOLDEN_DIR/order_listing.uplc" \
  "$(build_order_ctx_with_outputs "$ORDER_DATUM" "$RED_MATCH" "$SIGS_ORDER_EMPTY" "List [${ORDER_POOL_TXIN}]" "$PAYOUT_OUTPUTS_OK" "$UB_AFTER_DL")" false

# --- Test 38: iusd_policy (Phase 2 v3 — iUSD minting policy) ---
# Authorises mint/burn only when a vault validator UTxO is being
# consumed in the same transaction. Cross-script coordination via
# Phase 3 v1's ASSERT TX-INPUT primitive.
echo ""
echo "38. iusd_policy (iUSD minting authorisation)"
IUSD_POLICY_ID="aabb"
IUSD_VAULT_ADDR="Constr 0 [Constr 1 [B #${CDP_VAULT_HASH}], Constr 1 []]"
IUSD_VAULT_TXIN="Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${IUSD_VAULT_ADDR}, Map [], Constr 0 [], Constr 1 []]]"
IUSD_USER_TXIN="Constr 0 [Constr 0 [B #ccdd, I 0], Constr 0 [${PUBKEY_ADDR_RI}, Map [], Constr 0 [], Constr 1 []]]"
build_iusd_ctx () {
  local inputs="$1"
  local txi="Constr 0 [${inputs}, List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 0 [B #${IUSD_POLICY_ID}]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
run_test "valid: vault UTxO consumed in mint tx" "$GOLDEN_DIR/iusd_policy.uplc" \
  "$(build_iusd_ctx "List [${IUSD_VAULT_TXIN}]")" true
run_test "invalid: no vault UTxO consumed (rogue mint)" "$GOLDEN_DIR/iusd_policy.uplc" \
  "$(build_iusd_ctx "List [${IUSD_USER_TXIN}]")" false
run_test "invalid: empty input list" "$GOLDEN_DIR/iusd_policy.uplc" \
  "$(build_iusd_ctx "List []")" false

# --- Test 39: batched_pool (Phase 3 v4 — pool with AMM math) ---
# Pool side of the order-book DEX. v4 enforces:
#   - ≥ 1 order UTxO matched (count-tx-inputs-at-script).
#   - Constant-product invariant: new_A × new_B ≥ old_A × old_B.
#   - Output value carries exactly new_A of (POLICY-A, NAME-A) and
#     new_B of (POLICY-B, NAME-B) (value-of-output-asset).
#   - Continuation datum restates the new reserves.
echo ""
echo "39. batched_pool (count + invariant + value + continuation)"
BP_POOL_HASH="abababababababababababababababababababababababababababab"
BP_ORDER_HASH="fefefefefefefefefefefefefefefefefefefefefefefefefefefefe"
BP_POOL_ADDR="Constr 0 [Constr 1 [B #${BP_POOL_HASH}], Constr 1 []]"
BP_ORDER_ADDR="Constr 0 [Constr 1 [B #${BP_ORDER_HASH}], Constr 1 []]"
BP_USER_ADDR="Constr 0 [Constr 0 [B #11111111111111111111111111111111111111111111111111111111], Constr 1 []]"
# Pool's asset identifiers — match the contract's WS constants.
BP_POLICY_A="41414141414141414141414141414141414141414141414141414141"
BP_NAME_A="5441"  # "TA"
BP_POLICY_B="42424242424242424242424242424242424242424242424242424242"
BP_NAME_B="5442"  # "TB"
build_bp_input () {
  local addr="$1"
  echo "Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${addr}, Map [], Constr 0 [], Constr 1 []]]"
}
BP_INPUT_ORDER=$(build_bp_input "$BP_ORDER_ADDR")
BP_INPUT_USER=$(build_bp_input "$BP_USER_ADDR")
# Pool output now carries Value containing both reserves.
build_bp_output () {
  local addr="$1"; local datum_a="$2"; local datum_b="$3"
  local val_a="$4"; local val_b="$5"
  local val="Map [(B #${BP_POLICY_A}, Map [(B #${BP_NAME_A}, I ${val_a})]), (B #${BP_POLICY_B}, Map [(B #${BP_NAME_B}, I ${val_b})])]"
  local dat="Constr 0 [I ${datum_a}, I ${datum_b}]"
  echo "Constr 0 [${addr}, ${val}, Constr 2 [${dat}], Constr 1 []]"
}
build_bp_ctx () {
  local datum="$1"; local redeemer="$2"; local inputs="$3"; local outputs="$4"
  local txi="Constr 0 [${inputs}, List [], ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
# Pool starts at (1000, 2000) ; k_old = 2,000,000.
# Trade brings reserves to (1100, 1850) ; k_new = 2,035,000 ≥ k_old ✓.
BP_DATUM="Constr 0 [I 1000, I 2000]"
BP_REDEEMER="Constr 0 [I 1100, I 1850]"
BP_OUT_OK=$(build_bp_output "$BP_POOL_ADDR" 1100 1850 1100 1850)
# datum claims (1200, 1850) but value carries (1100, 1850) — mismatch.
BP_OUT_VALUE_MISMATCH_A=$(build_bp_output "$BP_POOL_ADDR" 1100 1850 1099 1850)
BP_OUT_VALUE_MISMATCH_B=$(build_bp_output "$BP_POOL_ADDR" 1100 1850 1100 1849)
# Datum claim disagrees with redeemer.
BP_OUT_WRONG_DATUM=$(build_bp_output "$BP_POOL_ADDR" 1200 1850 1100 1850)
# Output at user address.
BP_OUT_USER=$(build_bp_output "$BP_USER_ADDR" 1100 1850 1100 1850)
# Invariant-violating new reserves (1000, 1500 ; k = 1.5M < 2M).
BP_REDEEMER_BAD_K="Constr 0 [I 1000, I 1500]"
BP_OUT_BAD_K=$(build_bp_output "$BP_POOL_ADDR" 1000 1500 1000 1500)

run_test "valid: 1 order matched + correct continuation + invariant"  "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_OK}]")" true
run_test "valid: 3 orders matched + correct continuation"             "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}, ${BP_INPUT_ORDER}, ${BP_INPUT_ORDER}]" "List [${BP_OUT_OK}]")" true
run_test "invalid: no order inputs (only user input)"                 "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_USER}]" "List [${BP_OUT_OK}]")" false
run_test "invalid: empty input list"                                   "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List []" "List [${BP_OUT_OK}]")" false
run_test "invalid: constant-product invariant violated"                "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER_BAD_K" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_BAD_K}]")" false
run_test "invalid: pool output value (A) mismatch with new reserve"     "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_VALUE_MISMATCH_A}]")" false
run_test "invalid: pool output value (B) mismatch with new reserve"     "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_VALUE_MISMATCH_B}]")" false
run_test "invalid: continuation datum disagrees with redeemer"          "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_WRONG_DATUM}]")" false
run_test "invalid: continuation output not at pool script"              "$GOLDEN_DIR/batched_pool.uplc" \
  "$(build_bp_ctx "$BP_DATUM" "$BP_REDEEMER" "List [${BP_INPUT_ORDER}]" "List [${BP_OUT_USER}]")" false

# --- Test 40: proposal_validator (Phase 5 v3 — governance + vote NFT) ---
# 4-way state machine: VOTING → QUEUED|DEFEATED via QUEUE, QUEUED →
# EXECUTED|EXPIRED via EXECUTE|EXPIRE. v3 couples VOTE to the
# vote-receipt minting policy: VOTE requires exactly 1 mint of
# (VOTE-RECEIPT-POLICY-ID, sha256(PROPOSAL-ID || VOTER-PKH)).
# Other actions are unaffected by mint state.
echo ""
echo "40. proposal_validator (governance + vote-receipt mint check)"
PROP_HASH="babababababababababababababababababababababababababababa"
PROP_ADDR="Constr 0 [Constr 1 [B #${PROP_HASH}], Constr 1 []]"
PROP_PROPOSER="2222222222222222222222222222222222222222222222222222222222"
PROP_VOTER="${OWNER_PKH}"
PROP_PROPOSAL_ID="abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefab"
PROP_VRP_POLICY="aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd"
PROP_VRP_NAME=$(echo -n "${PROP_PROPOSAL_ID}${PROP_VOTER}" | xxd -r -p | openssl dgst -sha256 -binary | xxd -p -c 64)
PROP_VRP_WRONG="ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
PROP_PAYLOAD_HASH="00000000000000000000000000000000000000000000000000000000000000aa"
PROP_VD=1000   # VOTING-DEADLINE
PROP_EA=2000   # EXECUTE-AFTER
PROP_EB=3000   # EXECUTE-BEFORE
SIGS_VOTER="List [B #${PROP_VOTER}]"
SIGS_NONE="List []"

# Validity ranges.
VR_BEFORE_VD="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 1 [I 999], Constr 1 []]]"
VR_AFTER_VD="Constr 0 [Constr 0 [Constr 1 [I 1001], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
VR_BEFORE_EA="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 1900], Constr 1 []]]"
VR_IN_EXEC="Constr 0 [Constr 0 [Constr 1 [I 2001], Constr 1 []], Constr 0 [Constr 1 [I 2999], Constr 1 []]]"
VR_AFTER_EB="Constr 0 [Constr 0 [Constr 1 [I 3001], Constr 1 []], Constr 0 [Constr 1 [I 3500], Constr 1 []]]"

# Mint maps for VOTE scenarios.
MINT_VRP_OK="Map [(B #${PROP_VRP_POLICY}, Map [(B #${PROP_VRP_NAME}, I 1)])]"
MINT_VRP_WRONG_NAME="Map [(B #${PROP_VRP_POLICY}, Map [(B #${PROP_VRP_WRONG}, I 1)])]"
MINT_VRP_WRONG_QTY="Map [(B #${PROP_VRP_POLICY}, Map [(B #${PROP_VRP_NAME}, I 2)])]"
MINT_EMPTY="Map []"

# Helpers (9-field datum with PROPOSAL-ID first).
build_prop_datum () {
  local state="$1"; local for_v="$2"; local against_v="$3"
  echo "Constr 0 [B #${PROP_PROPOSAL_ID}, B #${PROP_PROPOSER}, I ${state}, I ${for_v}, I ${against_v}, I ${PROP_VD}, I ${PROP_EA}, I ${PROP_EB}, B #${PROP_PAYLOAD_HASH}]"
}
build_prop_redeemer () {
  local action="$1"; local choice="$2"; local voter="$3"
  echo "Constr 0 [I ${action}, I ${choice}, B #${voter}]"
}
build_prop_output () {
  local state="$1"; local for_v="$2"; local against_v="$3"
  local dat="Constr 0 [B #${PROP_PROPOSAL_ID}, B #${PROP_PROPOSER}, I ${state}, I ${for_v}, I ${against_v}, I ${PROP_VD}, I ${PROP_EA}, I ${PROP_EB}, B #${PROP_PAYLOAD_HASH}]"
  echo "Constr 0 [${PROP_ADDR}, Map [], Constr 2 [${dat}], Constr 1 []]"
}
# 6-arg form: explicit mint Map for VOTE scenarios.
build_prop_ctx () {
  local datum="$1"; local redeemer="$2"; local output="$3"
  local sigs="$4"; local vr="$5"; local mint="${6:-Map []}"
  local txi="Constr 0 [List [], List [], List [${output}], I 0, ${mint}, List [], Map [], ${vr}, ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}

# Common shorthands.
DATUM_VOTING_00=$(build_prop_datum 0 0 0)
DATUM_VOTING_22=$(build_prop_datum 0 2 2)
DATUM_VOTING_30=$(build_prop_datum 0 3 0)
DATUM_VOTING_03=$(build_prop_datum 0 0 3)
DATUM_QUEUED=$(build_prop_datum 1 5 1)
DATUM_DEFEATED=$(build_prop_datum 3 1 5)

# VOTE scenarios (now require the right NFT mint).
RED_VOTE_FOR=$(build_prop_redeemer 0 0 "$PROP_VOTER")
OUT_VOTE_FOR_OK=$(build_prop_output 0 1 0)
run_test "valid: VOTE FOR with signature + correct NFT mint"  "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD" "$MINT_VRP_OK")" true
run_test "invalid: VOTE without voter signature"              "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_NONE" "$VR_BEFORE_VD" "$MINT_VRP_OK")" false
run_test "invalid: VOTE after voting deadline"                "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_AFTER_VD" "$MINT_VRP_OK")" false
run_test "invalid: VOTE on QUEUED proposal"                   "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD" "$MINT_VRP_OK")" false
# v3-specific: cross-script enforcement.
run_test "invalid: VOTE with no vote-NFT minted (empty mint)" "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD" "$MINT_EMPTY")" false
run_test "invalid: VOTE with wrong NFT asset name"            "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD" "$MINT_VRP_WRONG_NAME")" false
run_test "invalid: VOTE with NFT minted qty 2"                "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_VOTE_FOR" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD" "$MINT_VRP_WRONG_QTY")" false

# Non-VOTE actions still need no mint.
RED_QUEUE=$(build_prop_redeemer 1 0 "$PROP_VOTER")
OUT_QUEUE_QUEUED=$(build_prop_output 1 3 0)
OUT_QUEUE_DEFEATED=$(build_prop_output 3 0 3)
run_test "valid: QUEUE after deadline (FOR 3 > 0) → QUEUED"  "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_30" "$RED_QUEUE" "$OUT_QUEUE_QUEUED" "$SIGS_NONE" "$VR_AFTER_VD")" true
run_test "valid: QUEUE after deadline (0 < 3) → DEFEATED"    "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_03" "$RED_QUEUE" "$OUT_QUEUE_DEFEATED" "$SIGS_NONE" "$VR_AFTER_VD")" true
run_test "invalid: QUEUE before voting deadline"             "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_30" "$RED_QUEUE" "$OUT_QUEUE_QUEUED" "$SIGS_NONE" "$VR_BEFORE_VD")" false

RED_EXEC=$(build_prop_redeemer 2 0 "$PROP_VOTER")
OUT_EXECUTED=$(build_prop_output 2 5 1)
run_test "valid: EXECUTE in [AFTER, BEFORE] window"          "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_EXEC" "$OUT_EXECUTED" "$SIGS_NONE" "$VR_IN_EXEC")" true
run_test "invalid: EXECUTE before EXECUTE-AFTER"             "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_EXEC" "$OUT_EXECUTED" "$SIGS_NONE" "$VR_BEFORE_EA")" false
run_test "invalid: EXECUTE after EXECUTE-BEFORE"             "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_EXEC" "$OUT_EXECUTED" "$SIGS_NONE" "$VR_AFTER_EB")" false
run_test "invalid: EXECUTE on DEFEATED proposal"             "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_DEFEATED" "$RED_EXEC" "$OUT_EXECUTED" "$SIGS_NONE" "$VR_IN_EXEC")" false

RED_EXPIRE=$(build_prop_redeemer 3 0 "$PROP_VOTER")
OUT_EXPIRED=$(build_prop_output 4 5 1)
run_test "valid: EXPIRE QUEUED after EXECUTE-BEFORE"         "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_EXPIRE" "$OUT_EXPIRED" "$SIGS_NONE" "$VR_AFTER_EB")" true
run_test "invalid: EXPIRE QUEUED while still in window"      "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_QUEUED" "$RED_EXPIRE" "$OUT_EXPIRED" "$SIGS_NONE" "$VR_IN_EXEC")" false

RED_BAD_ACTION=$(build_prop_redeemer 9 0 "$PROP_VOTER")
run_test "invalid: unknown action tag"                       "$GOLDEN_DIR/proposal_validator.uplc" \
  "$(build_prop_ctx "$DATUM_VOTING_00" "$RED_BAD_ACTION" "$OUT_VOTE_FOR_OK" "$SIGS_VOTER" "$VR_BEFORE_VD")" false

# --- Test 41: marketplace_listing (Phase 6 v1 — NFT marketplace) ---
# JPG-style listing with royalty + marketplace fee splits. BUY
# enforces value-paid-to-pubkey for each of seller / royalty
# recipient / marketplace fee recipient using the same shared
# PAY-POLICY / PAY-NAME payment token. CANCEL is seller-signed.
echo ""
echo "41. marketplace_listing (NFT marketplace with royalty + fee)"
MKT_SELLER_PKH="1111111111111111111111111111111111111111111111111111111e"
MKT_ROYALTY_PKH="2222222222222222222222222222222222222222222222222222222e"
MKT_MARKET_PKH="3333333333333333333333333333333333333333333333333333333e"
MKT_PAY_POLICY="44444444444444444444444444444444444444444444444444444444"
MKT_PAY_NAME="5555"  # 2 bytes
build_mkt_datum () {
  local seller="$1"; local price="$2"; local roy_pkh="$3"
  local roy_bps="$4"; local mkt_bps="$5"; local mkt_pkh="$6"
  echo "Constr 0 [B #${seller}, I ${price}, B #${MKT_PAY_POLICY}, B #${MKT_PAY_NAME}, B #${roy_pkh}, I ${roy_bps}, I ${mkt_bps}, B #${mkt_pkh}]"
}
build_mkt_redeemer () { echo "Constr 0 [I $1]"; }
build_mkt_output () {
  local pkh="$1"; local amount="$2"
  local addr="Constr 0 [Constr 0 [B #${pkh}], Constr 1 []]"
  local val="Map [(B #${MKT_PAY_POLICY}, Map [(B #${MKT_PAY_NAME}, I ${amount})])]"
  echo "Constr 0 [${addr}, ${val}, Constr 0 [], Constr 1 []]"
}
build_mkt_ctx () {
  local datum="$1"; local redeemer="$2"; local sigs="$3"; local outputs="$4"
  local txi="Constr 0 [List [], List [], ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
# Listing: price 10000, royalty 5% (500 BPS), marketplace fee 2.5% (250 BPS).
# Expected splits: seller 9250 ; royalty 500 ; marketplace 250.
MKT_DATUM=$(build_mkt_datum "$MKT_SELLER_PKH" 10000 "$MKT_ROYALTY_PKH" 500 250 "$MKT_MARKET_PKH")
RED_BUY=$(build_mkt_redeemer 0)
RED_CANCEL=$(build_mkt_redeemer 1)
SIGS_SELLER="List [B #${MKT_SELLER_PKH}]"
SIGS_EMPTY="List []"
OUT_SELLER_OK=$(build_mkt_output "$MKT_SELLER_PKH"  9250)
OUT_ROYALTY_OK=$(build_mkt_output "$MKT_ROYALTY_PKH"  500)
OUT_MARKET_OK=$(build_mkt_output "$MKT_MARKET_PKH"    250)
OUT_SELLER_LOW=$(build_mkt_output "$MKT_SELLER_PKH" 9000)
OUT_ROYALTY_LOW=$(build_mkt_output "$MKT_ROYALTY_PKH" 100)
OUT_MARKET_LOW=$(build_mkt_output "$MKT_MARKET_PKH"   100)
OUTPUTS_OK="List [${OUT_SELLER_OK}, ${OUT_ROYALTY_OK}, ${OUT_MARKET_OK}]"
OUTPUTS_SELLER_LOW="List [${OUT_SELLER_LOW}, ${OUT_ROYALTY_OK}, ${OUT_MARKET_OK}]"
OUTPUTS_ROY_LOW="List [${OUT_SELLER_OK}, ${OUT_ROYALTY_LOW}, ${OUT_MARKET_OK}]"
OUTPUTS_MKT_LOW="List [${OUT_SELLER_OK}, ${OUT_ROYALTY_OK}, ${OUT_MARKET_LOW}]"

run_test "valid: BUY with correct seller / royalty / market splits" "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_BUY" "$SIGS_EMPTY" "$OUTPUTS_OK")" true
run_test "invalid: BUY with seller underpaid (9000 < 9250)"          "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_BUY" "$SIGS_EMPTY" "$OUTPUTS_SELLER_LOW")" false
run_test "invalid: BUY with royalty underpaid (100 < 500)"           "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_BUY" "$SIGS_EMPTY" "$OUTPUTS_ROY_LOW")" false
run_test "invalid: BUY with marketplace underpaid (100 < 250)"        "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_BUY" "$SIGS_EMPTY" "$OUTPUTS_MKT_LOW")" false
run_test "valid: CANCEL by seller"                                    "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_CANCEL" "$SIGS_SELLER" "List []")" true
run_test "invalid: CANCEL without seller signature"                    "$GOLDEN_DIR/marketplace_listing.uplc" \
  "$(build_mkt_ctx "$MKT_DATUM" "$RED_CANCEL" "$SIGS_EMPTY" "List []")" false

# --- Test 42: linkage_native_test (auto-unwrap LINKAGE for FUNCTION) ---
# Computes SHA-256 of a LINKAGE bytestring field directly via
# FUNCTION SHA-256(PAYLOAD) — no MOVE-to-WS staging. Tests that
# the auto-unwrap (#121) wraps PAYLOAD with PUnBData before
# PSha256 sees it.
echo ""
echo "42. linkage_native_test (FUNCTION auto-unwrap of LINKAGE)"
# sha256("hello") = 2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824
LN_HASH_HELLO="2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
LN_HASH_WRONG="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
build_ln_ctx () {
  local expected="$1"; local payload="$2"
  local datum="Constr 0 [B #${expected}]"
  local redeemer="Constr 0 [B #${payload}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
# "hello" = 0x68656c6c6f
run_test "valid: SHA-256(LINKAGE PAYLOAD) matches expected"   "$GOLDEN_DIR/linkage_native_test.uplc" \
  "$(build_ln_ctx "$LN_HASH_HELLO" "68656c6c6f")" true
run_test "invalid: SHA-256(LINKAGE PAYLOAD) mismatch"          "$GOLDEN_DIR/linkage_native_test.uplc" \
  "$(build_ln_ctx "$LN_HASH_WRONG" "68656c6c6f")" false

# --- Test 43: vote_receipt_policy (Phase 5 v2 — vote NFT) ---
# Soul-bound voting receipt with asset name = sha256(proposal-id ||
# voter-pkh). Policy enforces: voter signs + mint qty = 1 with the
# expected name. Cross-tx replay isn't prevented in v2 (queued
# follow-up); v2 demonstrates the cross-script mint pattern.
echo ""
echo "43. vote_receipt_policy (vote NFT)"
VRP_POLICY_ID="aabbccdd"
VRP_PROPOSAL_ID="3333333333333333333333333333333333333333333333333333333e"
VRP_VOTER_PKH="${OWNER_PKH}"
# Precomputed: sha256(PROPOSAL-ID || VOTER-PKH).
VRP_EXPECTED_NAME=$(echo -n "${VRP_PROPOSAL_ID}${VRP_VOTER_PKH}" | xxd -r -p | openssl dgst -sha256 -binary | xxd -p -c 64)
VRP_WRONG_NAME="ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
build_vrp_redeemer () {
  echo "Constr 0 [B #${VRP_PROPOSAL_ID}, B #${VRP_VOTER_PKH}]"
}
build_vrp_mint () {
  local name="$1"; local qty="$2"
  echo "Map [(B #${VRP_POLICY_ID}, Map [(B #${name}, I ${qty})])]"
}
build_vrp_ctx () {
  local mint="$1"; local sigs="$2"
  local txi="Constr 0 [List [], List [], List [], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 0 [B #${VRP_POLICY_ID}]"
  echo "(con data (Constr 0 [${txi}, $(build_vrp_redeemer), ${si}]))"
}
SIGS_VRP_VOTER="List [B #${VRP_VOTER_PKH}]"
SIGS_VRP_EMPTY="List []"

run_test "valid: VOTE mints 1 NFT with sha256(proposal||voter)" "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "$(build_vrp_mint "$VRP_EXPECTED_NAME" 1)" "$SIGS_VRP_VOTER")" true
run_test "invalid: VOTE without voter signature"               "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "$(build_vrp_mint "$VRP_EXPECTED_NAME" 1)" "$SIGS_VRP_EMPTY")" false
run_test "invalid: VOTE mints 0 of the expected NFT"           "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "$(build_vrp_mint "$VRP_EXPECTED_NAME" 0)" "$SIGS_VRP_VOTER")" false
run_test "invalid: VOTE mints 2 of the expected NFT"           "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "$(build_vrp_mint "$VRP_EXPECTED_NAME" 2)" "$SIGS_VRP_VOTER")" false
run_test "invalid: VOTE mints wrong asset name"                "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "$(build_vrp_mint "$VRP_WRONG_NAME" 1)" "$SIGS_VRP_VOTER")" false
run_test "invalid: VOTE empty mint Map"                         "$GOLDEN_DIR/vote_receipt_policy.uplc" \
  "$(build_vrp_ctx "Map []" "$SIGS_VRP_VOTER")" false

# --- Test 44: hex_literal_test (x"…" hex literal lexer rule #134) ---
# Exercises hex literals in VALUE clause, CondCompare operand, and
# FUNCTION-call arg. The CIP-68 (100) prefix 0x000643B0 (4 binary
# bytes, no ASCII equivalent) is the canonical use case.
echo ""
echo "44. hex_literal_test (x\"…\" hex literals)"
build_hex_ctx () {
  local prefix_hex="$1"
  local datum="Constr 0 [B #${prefix_hex}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
run_test "valid: GIVEN-PREFIX = 0x000643B0 matches WS-PREFIX-100"   "$GOLDEN_DIR/hex_literal_test.uplc" \
  "$(build_hex_ctx "000643b0")" true
run_test "invalid: GIVEN-PREFIX = 0xdeadbeef (wrong bytes)"          "$GOLDEN_DIR/hex_literal_test.uplc" \
  "$(build_hex_ctx "deadbeef")" false
run_test "invalid: GIVEN-PREFIX = 0x000643B1 (off by one byte)"      "$GOLDEN_DIR/hex_literal_test.uplc" \
  "$(build_hex_ctx "000643b1")" false

# --- Test 45: cip68_mint_policy (Phase 6 v2 — CIP-68 pair-mint) ---
# Mints the (100)+(222) token pair with a shared 28-byte suffix.
# Enforces exactly 1 of each. Suffix in the redeemer; prefixes
# (0x000643B0 / 0x000DE140) embedded via #134 hex literals.
echo ""
echo "45. cip68_mint_policy (CIP-68 pair-mint)"
CIP68_POLICY_ID="cafebabecafebabecafebabecafebabecafebabecafebabecafebabe"
CIP68_SUFFIX="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CIP68_REF_NAME="000643b0${CIP68_SUFFIX}"
CIP68_USER_NAME="000de140${CIP68_SUFFIX}"
CIP68_WRONG_NAME="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
build_cip68_redeemer () { echo "Constr 0 [B #${CIP68_SUFFIX}]"; }
mint_cip68 () {
  local ref_qty="$1"; local user_qty="$2"
  echo "Map [(B #${CIP68_POLICY_ID}, Map [(B #${CIP68_REF_NAME}, I ${ref_qty}), (B #${CIP68_USER_NAME}, I ${user_qty})])]"
}
build_cip68_ctx () {
  local mint="$1"
  local txi="Constr 0 [List [], List [], List [], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 0 [B #${CIP68_POLICY_ID}]"
  echo "(con data (Constr 0 [${txi}, $(build_cip68_redeemer), ${si}]))"
}
MINT_CIP68_OK=$(mint_cip68 1 1)
MINT_CIP68_REF_2=$(mint_cip68 2 1)
MINT_CIP68_USER_0=$(mint_cip68 1 0)
MINT_CIP68_BOTH_0=$(mint_cip68 0 0)
MINT_CIP68_WRONG_NAME="Map [(B #${CIP68_POLICY_ID}, Map [(B #${CIP68_WRONG_NAME}, I 1), (B #${CIP68_USER_NAME}, I 1)])]"

run_test "valid: mint 1×(100) + 1×(222) with shared suffix"     "$GOLDEN_DIR/cip68_mint_policy.uplc" \
  "$(build_cip68_ctx "$MINT_CIP68_OK")" true
run_test "invalid: mint 2 reference tokens"                      "$GOLDEN_DIR/cip68_mint_policy.uplc" \
  "$(build_cip68_ctx "$MINT_CIP68_REF_2")" false
run_test "invalid: mint 0 user tokens"                           "$GOLDEN_DIR/cip68_mint_policy.uplc" \
  "$(build_cip68_ctx "$MINT_CIP68_USER_0")" false
run_test "invalid: mint empty"                                    "$GOLDEN_DIR/cip68_mint_policy.uplc" \
  "$(build_cip68_ctx "Map []")" false
run_test "invalid: reference token has wrong asset name"          "$GOLDEN_DIR/cip68_mint_policy.uplc" \
  "$(build_cip68_ctx "$MINT_CIP68_WRONG_NAME")" false

# --- Test 46: cip68_metadata_validator (Phase 6 v2) ---
# Spending validator on the (100) reference UTxO. Owner-signed
# updates only; continuation must stay at this same script.
echo ""
echo "46. cip68_metadata_validator (metadata updates)"
META_HASH="decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff"
META_ADDR="Constr 0 [Constr 1 [B #${META_HASH}], Constr 1 []]"
META_OWNER="${OWNER_PKH}"
META_ROYALTY="3333333333333333333333333333333333333333333333333333333e"
META_NFT_NAME="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
build_meta_datum () {
  local owner="$1"; local royalty_pkh="$2"; local royalty_bps="$3"
  echo "Constr 0 [B #${owner}, B #${royalty_pkh}, I ${royalty_bps}, B #${META_NFT_NAME}]"
}
build_meta_output () {
  local addr="$1"; local owner="$2"; local royalty_pkh="$3"; local royalty_bps="$4"
  local dat="Constr 0 [B #${owner}, B #${royalty_pkh}, I ${royalty_bps}, B #${META_NFT_NAME}]"
  echo "Constr 0 [${addr}, Map [], Constr 2 [${dat}], Constr 1 []]"
}
build_meta_ctx () {
  local datum="$1"; local output="$2"; local sigs="$3"
  local txi="Constr 0 [List [], List [], List [${output}], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [], ${si}]))"
}
META_DATUM=$(build_meta_datum "$META_OWNER" "$META_ROYALTY" 500)
# Owner updates royalty bps from 500 (5%) → 750 (7.5%).
META_DATUM_NEW=$(build_meta_datum "$META_OWNER" "$META_ROYALTY" 750)
OUT_META_OK=$(build_meta_output "$META_ADDR" "$META_OWNER" "$META_ROYALTY" 750)
OUT_META_WRONG_SCRIPT=$(build_meta_output "$PUBKEY_ADDR_RI" "$META_OWNER" "$META_ROYALTY" 750)
SIGS_META_OWNER="List [B #${META_OWNER}]"
SIGS_META_EMPTY="List []"

run_test "valid: owner-signed metadata update + continuation"  "$GOLDEN_DIR/cip68_metadata_validator.uplc" \
  "$(build_meta_ctx "$META_DATUM" "$OUT_META_OK" "$SIGS_META_OWNER")" true
run_test "invalid: metadata update without owner signature"     "$GOLDEN_DIR/cip68_metadata_validator.uplc" \
  "$(build_meta_ctx "$META_DATUM" "$OUT_META_OK" "$SIGS_META_EMPTY")" false
run_test "invalid: continuation not at metadata script"          "$GOLDEN_DIR/cip68_metadata_validator.uplc" \
  "$(build_meta_ctx "$META_DATUM" "$OUT_META_WRONG_SCRIPT" "$SIGS_META_OWNER")" false

# --- Test 47: vaa_consumer (Phase 4 v1 — Wormhole-style VAA) ---
# 3-of-5 ed25519 threshold + replay-protection via nullifier NFT.
# Test vectors are deterministic: 5 guardian seeds 0x00..0x04 ;
# payload digest = sha256("VAA payload v1") ; sigs from G0, G2, G4.
# All vectors generated via #122's PyNaCl tooling.
echo ""
echo "47. vaa_consumer (3-of-5 ed25519 threshold + nullifier mint)"
VAA_NULL_POLICY="facadefacadefacadefacadefacadefacadefacadefacadefacadefa"
VAA_DIGEST="c69e0aeac899b8c2caeafffd149de31533f45ac3736cf22ff782024deefbf0b2"
VAA_SIG_G0="4bd002b598c9298c3fb191147a8ec98eaa368f441b74994339c4972d5b57a0e81cc4e39b4d69359afcd1be0518dbced0dd18a182b96246c6faeafb07015b2807"
VAA_SIG_G2="8329df1aa366205e63ea5f1c2a579ef40b1dde3da3735241abed55d9818928cb6c2ba7da893159e65c562afd7f2a2e7d63e8cf4a17327ab99ae4b6dd92880c00"
VAA_SIG_G4="29ae3578bcada6b7c945350fef093d8cd9c053a52860fc6c1f11e66add1fb30a6988ac953f2719d9fc59cf748dfc4a55c4952f038ce39d21e1a62bacef8d8605"
# 64-byte garbage signature for reject tests.
VAA_GARBAGE_SIG="0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaaa"
build_vaa_redeemer () {
  local digest="$1"
  local idx1="$2"; local sig1="$3"
  local idx2="$4"; local sig2="$5"
  local idx3="$6"; local sig3="$7"
  echo "Constr 0 [B #${digest}, I ${idx1}, B #${sig1}, I ${idx2}, B #${sig2}, I ${idx3}, B #${sig3}]"
}
build_vaa_mint () {
  local name="$1"; local qty="$2"
  echo "Map [(B #${VAA_NULL_POLICY}, Map [(B #${name}, I ${qty})])]"
}
build_vaa_ctx () {
  local redeemer="$1"; local mint="$2"
  local txi="Constr 0 [List [], List [], List [], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
VAA_RED_OK=$(build_vaa_redeemer "$VAA_DIGEST" 0 "$VAA_SIG_G0" 2 "$VAA_SIG_G2" 4 "$VAA_SIG_G4")
VAA_MINT_OK=$(build_vaa_mint "$VAA_DIGEST" 1)
VAA_MINT_QTY_2=$(build_vaa_mint "$VAA_DIGEST" 2)
VAA_MINT_WRONG_NAME=$(build_vaa_mint "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff" 1)

run_test "valid: 3-of-5 sigs from G0/G2/G4 + nullifier mint"      "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_OK" "$VAA_MINT_OK")" true

# Duplicate index reject.
VAA_RED_DUP=$(build_vaa_redeemer "$VAA_DIGEST" 0 "$VAA_SIG_G0" 0 "$VAA_SIG_G0" 4 "$VAA_SIG_G4")
run_test "invalid: duplicate guardian indices"                    "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_DUP" "$VAA_MINT_OK")" false

# Index out of range (guardian 5 doesn't exist).
VAA_RED_BAD_IDX=$(build_vaa_redeemer "$VAA_DIGEST" 0 "$VAA_SIG_G0" 2 "$VAA_SIG_G2" 5 "$VAA_SIG_G4")
run_test "invalid: guardian index out of range"                   "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_BAD_IDX" "$VAA_MINT_OK")" false

# Sig 1 is garbage.
VAA_RED_BAD_SIG=$(build_vaa_redeemer "$VAA_DIGEST" 0 "$VAA_GARBAGE_SIG" 2 "$VAA_SIG_G2" 4 "$VAA_SIG_G4")
run_test "invalid: signature 1 garbage"                           "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_BAD_SIG" "$VAA_MINT_OK")" false

# Sig swap — G0 signed the right digest but redeemer claims it's G2.
VAA_RED_WRONG_IDX=$(build_vaa_redeemer "$VAA_DIGEST" 2 "$VAA_SIG_G0" 4 "$VAA_SIG_G4" 0 "$VAA_SIG_G0")
run_test "invalid: signature mapped to wrong guardian index"      "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_WRONG_IDX" "$VAA_MINT_OK")" false

# Nullifier not minted.
run_test "invalid: nullifier NFT not minted"                       "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_OK" "Map []")" false

# Nullifier minted twice.
run_test "invalid: nullifier minted with qty 2"                    "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_OK" "$VAA_MINT_QTY_2")" false

# Nullifier name doesn't match the payload digest.
run_test "invalid: nullifier minted with wrong asset name"         "$GOLDEN_DIR/vaa_consumer.uplc" \
  "$(build_vaa_ctx "$VAA_RED_OK" "$VAA_MINT_WRONG_NAME")" false

# --- Test 48: vaa_nullifier_policy (Phase 4 v1 — replay NFT) ---
echo ""
echo "48. vaa_nullifier_policy (per-payload replay NFT)"
build_vrn_ctx () {
  local mint="$1"; local digest="$2"
  local txi="Constr 0 [List [], List [], List [], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 0 [B #${VAA_NULL_POLICY}]"
  local red="Constr 0 [B #${digest}]"
  echo "(con data (Constr 0 [${txi}, ${red}, ${si}]))"
}
run_test "valid: 1 nullifier NFT minted with payload-digest name" "$GOLDEN_DIR/vaa_nullifier_policy.uplc" \
  "$(build_vrn_ctx "$VAA_MINT_OK" "$VAA_DIGEST")" true
run_test "invalid: nullifier policy with empty mint"               "$GOLDEN_DIR/vaa_nullifier_policy.uplc" \
  "$(build_vrn_ctx "Map []" "$VAA_DIGEST")" false
run_test "invalid: nullifier policy mints 2 of same NFT"           "$GOLDEN_DIR/vaa_nullifier_policy.uplc" \
  "$(build_vrn_ctx "$VAA_MINT_QTY_2" "$VAA_DIGEST")" false

# --- Test 49: bls_pairing_smoke (Phase 7 v1 — BLS12-381 pairing) ---
# Verifies e(a*G1, b*G2) == e(b*G1, a*G2). Bilinearity makes this
# always true mathematically — the test demonstrates the dispatch
# wiring for the BLS12-381 builtins (uncompress, scalarMul,
# millerLoop, finalVerify) through nested FUNCTION calls.
echo ""
echo "49. bls_pairing_smoke (BLS12-381 pairing builtins)"
build_bls_ctx () {
  local a="$1"; local b="$2"
  local redeemer="Constr 0 [I ${a}, I ${b}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
run_test "valid: a=2 b=3 ; e(2G1,3G2)==e(3G1,2G2)"  "$GOLDEN_DIR/bls_pairing_smoke.uplc" \
  "$(build_bls_ctx 2 3)" true
run_test "valid: a=1 b=1 ; identity scalars"         "$GOLDEN_DIR/bls_pairing_smoke.uplc" \
  "$(build_bls_ctx 1 1)" true
run_test "valid: a=7 b=11 ; commutative bilinearity" "$GOLDEN_DIR/bls_pairing_smoke.uplc" \
  "$(build_bls_ctx 7 11)" true
run_test "valid: a=0 b=42 ; 0·G1=infinity, identity pairing" "$GOLDEN_DIR/bls_pairing_smoke.uplc" \
  "$(build_bls_ctx 0 42)" true

# --- Test 50: secp256k1_smoke (ECDSA verify dispatch) ---
# Real test vector generated via coincurve. Demonstrates the new
# FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE dispatch (Phase 4
# secp256k1-swap follow-up).
echo ""
echo "50. secp256k1_smoke (ECDSA verify via coincurve fixture)"
SK_MSG_HASH="197eb4808fda1ebe63863b10839499f2d07a7a18a922cb262794dc523f5b0336"
SK_SIG="963bd7946816e38f4810a8ae246e45ab7e6c1b11d5ba023fc1475f07a5e375a14ad5932bcd9e911a1b45c78f66148052bdf6e183f6651e19d617a02eb5ef2a3b"
SK_BAD_SIG="0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaaa"
build_sk_ctx () {
  local msg="$1"; local sig="$2"
  local red="Constr 0 [B #${msg}, B #${sig}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${red}, ${si}]))"
}
run_test "valid: real ECDSA sig over sha256('secp256k1 ECDSA test message')" \
  "$GOLDEN_DIR/secp256k1_smoke.uplc" "$(build_sk_ctx "$SK_MSG_HASH" "$SK_SIG")" true
run_test "invalid: garbage signature" \
  "$GOLDEN_DIR/secp256k1_smoke.uplc" "$(build_sk_ctx "$SK_MSG_HASH" "$SK_BAD_SIG")" false
run_test "invalid: correct sig but tampered message" \
  "$GOLDEN_DIR/secp256k1_smoke.uplc" "$(build_sk_ctx "${SK_MSG_HASH%??}aa" "$SK_SIG")" false

# --- Test 51: schnorr_secp256k1_smoke (BIP-340 Schnorr verify) ---
echo ""
echo "51. schnorr_secp256k1_smoke (BIP-340 Schnorr verify)"
SN_MSG="590139f2416d52f3664dde265c815a7622b642fa9c02dfb0d93cb64de0fab255"
SN_SIG="7540106a2e6163a342f5ef7c8a2a7eb1af5e13efc0d6e8595ac3f65b1f6505a1f4dd2537fd3012df8f7deb7b91961bbbb5c189d751864e7661e8055cdd270b32"
SN_BAD_SIG="0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaaa"
build_sn_ctx () {
  local msg="$1"; local sig="$2"
  local red="Constr 0 [B #${msg}, B #${sig}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${red}, ${si}]))"
}
run_test "valid: real BIP-340 Schnorr sig over sha256('Schnorr secp256k1 test')" \
  "$GOLDEN_DIR/schnorr_secp256k1_smoke.uplc" "$(build_sn_ctx "$SN_MSG" "$SN_SIG")" true
run_test "invalid: garbage Schnorr signature" \
  "$GOLDEN_DIR/schnorr_secp256k1_smoke.uplc" "$(build_sn_ctx "$SN_MSG" "$SN_BAD_SIG")" false

# --- Test 52: marketplace_listing_cip68 (Phase 6 v3) ---
# Marketplace listing that sources royalty (recipient + BPS) from
# the CIP-68 (100) metadata reference UTxO via SELECT REFERENCE-
# INPUT, instead of embedding royalty terms in the listing datum.
echo ""
echo "52. marketplace_listing_cip68 (royalty from CIP-68 ref NFT)"
M68_META_HASH="decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff"
M68_META_ADDR="Constr 0 [Constr 1 [B #${M68_META_HASH}], Constr 1 []]"
M68_SELLER_PKH="${MKT_SELLER_PKH}"
M68_ROYALTY_PKH="${MKT_ROYALTY_PKH}"
M68_MARKET_PKH="${MKT_MARKET_PKH}"
M68_PAY_POLICY="${MKT_PAY_POLICY}"
M68_PAY_NAME="${MKT_PAY_NAME}"
M68_OWNER_PKH="${OWNER_PKH}"
M68_NFT_NAME="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
# Listing datum (no royalty fields).
build_m68_datum () {
  local seller="$1"; local price="$2"
  local mkt_bps="$3"; local mkt_pkh="$4"
  echo "Constr 0 [B #${seller}, I ${price}, B #${M68_PAY_POLICY}, B #${M68_PAY_NAME}, I ${mkt_bps}, B #${mkt_pkh}]"
}
# CIP-68 metadata UTxO inline datum (royalty info).
build_m68_metadata_datum () {
  local royalty_pkh="$1"; local royalty_bps="$2"
  echo "Constr 0 [B #${M68_OWNER_PKH}, B #${royalty_pkh}, I ${royalty_bps}, B #${M68_NFT_NAME}]"
}
build_m68_metadata_ref_input () {
  local royalty_pkh="$1"; local royalty_bps="$2"
  local dat=$(build_m68_metadata_datum "$royalty_pkh" "$royalty_bps")
  local txo="Constr 0 [${M68_META_ADDR}, Map [], Constr 2 [${dat}], Constr 1 []]"
  echo "Constr 0 [Constr 0 [B #aabb, I 0], ${txo}]"
}
build_m68_redeemer () { echo "Constr 0 [I $1]"; }
build_m68_output () {
  local pkh="$1"; local amount="$2"
  local addr="Constr 0 [Constr 0 [B #${pkh}], Constr 1 []]"
  local val="Map [(B #${M68_PAY_POLICY}, Map [(B #${M68_PAY_NAME}, I ${amount})])]"
  echo "Constr 0 [${addr}, ${val}, Constr 0 [], Constr 1 []]"
}
build_m68_ctx () {
  local datum="$1"; local redeemer="$2"; local sigs="$3"
  local refs="$4"; local outputs="$5"
  local txi="Constr 0 [List [], ${refs}, ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}

# Listing: price 10000, marketplace 2.5% (250 BPS).
# CIP-68 says royalty is 5% (500 BPS) to MKT_ROYALTY_PKH.
# Splits: seller 9250 ; royalty 500 ; marketplace 250.
M68_DATUM=$(build_m68_datum "$M68_SELLER_PKH" 10000 250 "$M68_MARKET_PKH")
M68_REF_OK=$(build_m68_metadata_ref_input "$M68_ROYALTY_PKH" 500)
M68_RED_BUY=$(build_m68_redeemer 0)
M68_RED_CANCEL=$(build_m68_redeemer 1)
SIGS_M68_SELLER="List [B #${M68_SELLER_PKH}]"
SIGS_M68_EMPTY="List []"
M68_OUT_SELLER_OK=$(build_m68_output "$M68_SELLER_PKH"  9250)
M68_OUT_ROYALTY_OK=$(build_m68_output "$M68_ROYALTY_PKH"  500)
M68_OUT_MARKET_OK=$(build_m68_output "$M68_MARKET_PKH"    250)
M68_OUT_ROYALTY_LOW=$(build_m68_output "$M68_ROYALTY_PKH" 100)
M68_OUTPUTS_OK="List [${M68_OUT_SELLER_OK}, ${M68_OUT_ROYALTY_OK}, ${M68_OUT_MARKET_OK}]"
M68_OUTPUTS_ROY_LOW="List [${M68_OUT_SELLER_OK}, ${M68_OUT_ROYALTY_LOW}, ${M68_OUT_MARKET_OK}]"
M68_REFS_WITH_META="List [${M68_REF_OK}]"
M68_REFS_EMPTY="List []"

run_test "valid: BUY with royalty 5% sourced from CIP-68 metadata"   "$GOLDEN_DIR/marketplace_listing_cip68.uplc" \
  "$(build_m68_ctx "$M68_DATUM" "$M68_RED_BUY" "$SIGS_M68_EMPTY" "$M68_REFS_WITH_META" "$M68_OUTPUTS_OK")" true
run_test "invalid: royalty recipient underpaid (100 < 500)"          "$GOLDEN_DIR/marketplace_listing_cip68.uplc" \
  "$(build_m68_ctx "$M68_DATUM" "$M68_RED_BUY" "$SIGS_M68_EMPTY" "$M68_REFS_WITH_META" "$M68_OUTPUTS_ROY_LOW")" false
run_test "invalid: CIP-68 metadata reference input missing"          "$GOLDEN_DIR/marketplace_listing_cip68.uplc" \
  "$(build_m68_ctx "$M68_DATUM" "$M68_RED_BUY" "$SIGS_M68_EMPTY" "$M68_REFS_EMPTY" "$M68_OUTPUTS_OK")" false
# CANCEL still needs the metadata ref input present — the V3 preamble's
# SELECT REFERENCE-INPUT walker fires unconditionally regardless of
# which redeemer action is taken. In practice the seller's wallet
# always attaches the metadata UTxO when building any tx against the
# listing; documented limitation.
run_test "valid: CANCEL by seller (metadata ref input still present)" "$GOLDEN_DIR/marketplace_listing_cip68.uplc" \
  "$(build_m68_ctx "$M68_DATUM" "$M68_RED_CANCEL" "$SIGS_M68_SELLER" "$M68_REFS_WITH_META" "List []")" true
run_test "invalid: CANCEL without seller signature"                    "$GOLDEN_DIR/marketplace_listing_cip68.uplc" \
  "$(build_m68_ctx "$M68_DATUM" "$M68_RED_CANCEL" "$SIGS_M68_EMPTY" "$M68_REFS_WITH_META" "List []")" false

# --- Test 53: bls_aggregate_sig (eth2-style aggregate signature) ---
# 3-signer BLS12-381 aggregate signature verification. Vectors
# from py_ecc.bls.G2ProofOfPossession (seeds 0x0a..0c).
# Demonstrates Plutus's bls12_381_G2_hashToGroup matches py-ecc's
# eth2 hash-to-curve when handed the canonical
# BLS_SIG_BLS12381G2_XMD:SHA-256_SSWU_RO_POP_ DST.
echo ""
echo "53. bls_aggregate_sig (eth2 3-of-3 aggregate verify)"
AGG_MSG="4daa742a0bf56a4eda0a0ab9b23129b6d2b8d5d2891dcb8bd31da27255f2f441"
AGG_SIG_OK="acb1172a397b7ad550c473a7a41373e132c4e36e3ecf74a95965886f7155aa472255c1b4cd967946b73bec085d9978ae15f27ec9db34fa6bda4bbba17315aca9fd1e4a157e8bcde52a423c710c824310a79040c68b2b6ad3ab6c5b4f1c6f71a1"
# Tamper: flip last byte of signature.
AGG_SIG_BAD="acb1172a397b7ad550c473a7a41373e132c4e36e3ecf74a95965886f7155aa472255c1b4cd967946b73bec085d9978ae15f27ec9db34fa6bda4bbba17315aca9fd1e4a157e8bcde52a423c710c824310a79040c68b2b6ad3ab6c5b4f1c6f71a2"
# Different message but same signature.
AGG_MSG_TAMPERED="0000000000000000000000000000000000000000000000000000000000000000"
build_agg_ctx () {
  local msg="$1"; local sig="$2"
  local red="Constr 0 [B #${msg}, B #${sig}]"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${red}, ${si}]))"
}
run_test "valid: 3-signer aggregate sig over sha256('BLS aggregate test')" \
  "$GOLDEN_DIR/bls_aggregate_sig.uplc" "$(build_agg_ctx "$AGG_MSG" "$AGG_SIG_OK")" true
run_test "invalid: tampered aggregate signature (last byte flipped)" \
  "$GOLDEN_DIR/bls_aggregate_sig.uplc" "$(build_agg_ctx "$AGG_MSG" "$AGG_SIG_BAD")" false
run_test "invalid: tampered message" \
  "$GOLDEN_DIR/bls_aggregate_sig.uplc" "$(build_agg_ctx "$AGG_MSG_TAMPERED" "$AGG_SIG_OK")" false

# --- Test 54: vaa_consumer_secp256k1 (Phase 4 v2 — secp256k1 swap) ---
# Same 3-of-5 threshold + nullifier mint as Phase 4 v1 but with
# secp256k1 ECDSA sigs instead of ed25519. Demonstrates the
# #140 dispatch composes with the v1 contract shape.
echo ""
echo "54. vaa_consumer_secp256k1 (3-of-5 secp256k1 ECDSA + nullifier)"
SK_VAA_DIGEST="b1811ed1ca696be5b7c46533cf50893199708995df169ed7557d0c34fe0c6543"
SK_VAA_SIG_G0="0fbf51f4e91539705d5dbe6ece5db79ab2b62ac2ae97b21270b6b7f3f22e3d8e6c35ea0b1181782a661989854aceaad1bee6d2da360962e50aeaa394feb225f4"
SK_VAA_SIG_G2="3a54b368cc92e58cb02e70dc07dbd3c4c40e85661a28573211fb5400f9a8f5d414a0413be20badd3c23641a82c03efe96d1091547f079c970d2b63715b654207"
SK_VAA_SIG_G4="ff03d824b5fffb3f8db5fc7e337e757a4908badcffd7def8d645563792c0d29d45aab6f3dec069fd9f111680cd5de9eb6ffeb12a74ad1c4c6d8a7bfb5189e4a4"
SK_VAA_GARBAGE="0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaaa"
build_skvaa_redeemer () {
  local d="$1"; local i1="$2"; local s1="$3"
  local i2="$4"; local s2="$5"; local i3="$6"; local s3="$7"
  echo "Constr 0 [B #${d}, I ${i1}, B #${s1}, I ${i2}, B #${s2}, I ${i3}, B #${s3}]"
}
build_skvaa_mint () {
  local name="$1"; local qty="$2"
  echo "Map [(B #${VAA_NULL_POLICY}, Map [(B #${name}, I ${qty})])]"
}
build_skvaa_ctx () {
  local redeemer="$1"; local mint="$2"
  local txi="Constr 0 [List [], List [], List [], I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
SK_VAA_RED_OK=$(build_skvaa_redeemer "$SK_VAA_DIGEST" 0 "$SK_VAA_SIG_G0" 2 "$SK_VAA_SIG_G2" 4 "$SK_VAA_SIG_G4")
SK_VAA_MINT_OK=$(build_skvaa_mint "$SK_VAA_DIGEST" 1)
SK_VAA_RED_BAD_SIG=$(build_skvaa_redeemer "$SK_VAA_DIGEST" 0 "$SK_VAA_GARBAGE" 2 "$SK_VAA_SIG_G2" 4 "$SK_VAA_SIG_G4")
SK_VAA_RED_DUP=$(build_skvaa_redeemer "$SK_VAA_DIGEST" 0 "$SK_VAA_SIG_G0" 0 "$SK_VAA_SIG_G0" 4 "$SK_VAA_SIG_G4")

run_test "valid: 3-of-5 secp256k1 sigs from G0/G2/G4 + nullifier"  "$GOLDEN_DIR/vaa_consumer_secp256k1.uplc" \
  "$(build_skvaa_ctx "$SK_VAA_RED_OK" "$SK_VAA_MINT_OK")" true
run_test "invalid: garbage signature 1"                            "$GOLDEN_DIR/vaa_consumer_secp256k1.uplc" \
  "$(build_skvaa_ctx "$SK_VAA_RED_BAD_SIG" "$SK_VAA_MINT_OK")" false
run_test "invalid: duplicate guardian indices"                     "$GOLDEN_DIR/vaa_consumer_secp256k1.uplc" \
  "$(build_skvaa_ctx "$SK_VAA_RED_DUP" "$SK_VAA_MINT_OK")" false
run_test "invalid: nullifier NFT not minted"                       "$GOLDEN_DIR/vaa_consumer_secp256k1.uplc" \
  "$(build_skvaa_ctx "$SK_VAA_RED_OK" "Map []")" false

# --- Test 55: proposal_validator_weighted (Phase 5 v4) ---
# Stake-weighted governance variant. VOTE additionally requires
# an ed25519 admin attestation over (PROPOSAL-ID || VOTER-PKH ||
# 8-byte-BE VOTE-STAKE). Tallies accumulate by VOTE-STAKE rather
# than 1.
echo ""
echo "55. proposal_validator_weighted (token-weighted votes)"
PVW_PROPOSAL_ID="${PROP_PROPOSAL_ID}"
PVW_VOTER="${PROP_VOTER}"
PVW_STAKE=100
# Pre-signed by admin seed 0x77 × 32.
PVW_STAKE_SIG="f3b59881c82ea9c19c458f58a50461c8134289623faf1ada1a3c9ade741accc40e484c5366fb6403341f9ba619b66576ffb6c62d48e9277966d71021d1501c07"
PVW_BAD_SIG="0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaaa"
# Reuse the VRP fixtures for the vote-receipt NFT mint.
PVW_VRP_POLICY="${PROP_VRP_POLICY}"
PVW_VRP_NAME="${PROP_VRP_NAME}"
PVW_MINT_OK="Map [(B #${PVW_VRP_POLICY}, Map [(B #${PVW_VRP_NAME}, I 1)])]"

build_pvw_datum () {
  local state="$1"; local for_v="$2"; local against_v="$3"
  echo "Constr 0 [B #${PVW_PROPOSAL_ID}, B #${PROP_PROPOSER}, I ${state}, I ${for_v}, I ${against_v}, I ${PROP_VD}, I ${PROP_EA}, I ${PROP_EB}, B #${PROP_PAYLOAD_HASH}]"
}
build_pvw_redeemer () {
  local action="$1"; local choice="$2"; local stake="$3"; local sig="$4"
  echo "Constr 0 [I ${action}, I ${choice}, B #${PVW_VOTER}, I ${stake}, B #${sig}]"
}
build_pvw_output () {
  local state="$1"; local for_v="$2"; local against_v="$3"
  local dat="Constr 0 [B #${PVW_PROPOSAL_ID}, B #${PROP_PROPOSER}, I ${state}, I ${for_v}, I ${against_v}, I ${PROP_VD}, I ${PROP_EA}, I ${PROP_EB}, B #${PROP_PAYLOAD_HASH}]"
  echo "Constr 0 [${PROP_ADDR}, Map [], Constr 2 [${dat}], Constr 1 []]"
}
build_pvw_ctx () {
  local datum="$1"; local redeemer="$2"; local output="$3"
  local sigs="$4"; local vr="$5"; local mint="${6:-Map []}"
  local txi="Constr 0 [List [], List [], List [${output}], I 0, ${mint}, List [], Map [], ${vr}, ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}

PVW_DATUM_0_0=$(build_pvw_datum 0 0 0)
PVW_RED_VOTE_FOR=$(build_pvw_redeemer 0 0 "$PVW_STAKE" "$PVW_STAKE_SIG")
PVW_RED_VOTE_BAD_SIG=$(build_pvw_redeemer 0 0 "$PVW_STAKE" "$PVW_BAD_SIG")
PVW_RED_VOTE_ZERO_STAKE=$(build_pvw_redeemer 0 0 0 "$PVW_STAKE_SIG")
PVW_OUT_FOR_100=$(build_pvw_output 0 100 0)

run_test "valid: VOTE FOR with stake 100, valid attestation"        "$GOLDEN_DIR/proposal_validator_weighted.uplc" \
  "$(build_pvw_ctx "$PVW_DATUM_0_0" "$PVW_RED_VOTE_FOR" "$PVW_OUT_FOR_100" "$SIGS_VOTER" "$VR_BEFORE_VD" "$PVW_MINT_OK")" true
run_test "invalid: VOTE with garbage stake attestation"             "$GOLDEN_DIR/proposal_validator_weighted.uplc" \
  "$(build_pvw_ctx "$PVW_DATUM_0_0" "$PVW_RED_VOTE_BAD_SIG" "$PVW_OUT_FOR_100" "$SIGS_VOTER" "$VR_BEFORE_VD" "$PVW_MINT_OK")" false
run_test "invalid: VOTE with non-positive stake"                    "$GOLDEN_DIR/proposal_validator_weighted.uplc" \
  "$(build_pvw_ctx "$PVW_DATUM_0_0" "$PVW_RED_VOTE_ZERO_STAKE" "$PVW_OUT_FOR_100" "$SIGS_VOTER" "$VR_BEFORE_VD" "$PVW_MINT_OK")" false

# --- Test 56: batched_pool_v5 (Phase 3 v5 — per-script aggregate inflow) ---
# v5 closes the v4 loophole by pinning NEW-RESERVE-A to the exact
# aggregate inflow of asset A from order_listing UTxOs (via the
# new sum-input-value-at-script fold primitive). One-directional
# A→B batches; B inflow from orders must be 0.
echo ""
echo "56. batched_pool_v5 (sum-input-value-at-script aggregation)"
BP5_POOL_HASH="abababababababababababababababababababababababababababab"
BP5_ORDER_HASH="fefefefefefefefefefefefefefefefefefefefefefefefefefefefe"
BP5_POOL_ADDR="Constr 0 [Constr 1 [B #${BP5_POOL_HASH}], Constr 1 []]"
BP5_ORDER_ADDR="Constr 0 [Constr 1 [B #${BP5_ORDER_HASH}], Constr 1 []]"
BP5_POLICY_A="41414141414141414141414141414141414141414141414141414141"
BP5_NAME_A="5441"
BP5_POLICY_B="42424242424242424242424242424242424242424242424242424242"
BP5_NAME_B="5442"
# Build an input at addr carrying optional A and/or B amounts.
# A-amount defaults to 0, B-amount defaults to 0 (set -u safe).
build_bp5_input () {
  local addr="$1"
  local a_amt="${2:-0}"
  local b_amt="${3:-0}"
  local val parts=()
  if [ -n "$a_amt" ] && [ "$a_amt" != "0" ]; then
    parts+=("(B #${BP5_POLICY_A}, Map [(B #${BP5_NAME_A}, I ${a_amt})])")
  fi
  if [ -n "$b_amt" ] && [ "$b_amt" != "0" ]; then
    parts+=("(B #${BP5_POLICY_B}, Map [(B #${BP5_NAME_B}, I ${b_amt})])")
  fi
  if [ ${#parts[@]} -eq 0 ]; then
    val="Map []"
  else
    val="Map [$(IFS=,; echo "${parts[*]}")]"
  fi
  echo "Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${addr}, ${val}, Constr 0 [], Constr 1 []]]"
}
build_bp5_output () {
  local addr="$1"; local d_a="$2"; local d_b="$3"; local v_a="$4"; local v_b="$5"
  local val="Map [(B #${BP5_POLICY_A}, Map [(B #${BP5_NAME_A}, I ${v_a})]), (B #${BP5_POLICY_B}, Map [(B #${BP5_NAME_B}, I ${v_b})])]"
  local dat="Constr 0 [I ${d_a}, I ${d_b}]"
  echo "Constr 0 [${addr}, ${val}, Constr 2 [${dat}], Constr 1 []]"
}
build_bp5_ctx () {
  local datum="$1"; local redeemer="$2"; local inputs="$3"; local outputs="$4"
  local txi="Constr 0 [${inputs}, List [], ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
# Pool starts at (1000, 2000) ; k_old = 2,000,000.
BP5_DATUM="Constr 0 [I 1000, I 2000]"
# After 100 A inflow and new_b=1850 the trade leaves k_new=2,035,000 ≥ k_old.
BP5_REDEEMER="Constr 0 [I 1100, I 1850]"
BP5_POOL_IN=$(build_bp5_input "$BP5_POOL_ADDR" 1000)
BP5_ORDER_100=$(build_bp5_input "$BP5_ORDER_ADDR" 100)
BP5_ORDER_30=$(build_bp5_input "$BP5_ORDER_ADDR" 30)
BP5_ORDER_40=$(build_bp5_input "$BP5_ORDER_ADDR" 40)
BP5_ORDER_100_B50=$(build_bp5_input "$BP5_ORDER_ADDR" 100 50)
BP5_OUT_OK=$(build_bp5_output "$BP5_POOL_ADDR" 1100 1850 1100 1850)
# Δ-mismatch redeemer (claims +200 with only 100 of A inflow); choose
# (1200, 1700) so k_new = 2,040,000 ≥ k_old (isolates the Δ check).
BP5_REDEEMER_BAD_DELTA="Constr 0 [I 1200, I 1700]"
BP5_OUT_BAD_DELTA=$(build_bp5_output "$BP5_POOL_ADDR" 1200 1700 1200 1700)

run_test "valid: 1 order with 100 of A, Δ matches"                       "$GOLDEN_DIR/batched_pool_v5.uplc" \
  "$(build_bp5_ctx "$BP5_DATUM" "$BP5_REDEEMER" "List [${BP5_POOL_IN}, ${BP5_ORDER_100}]" "List [${BP5_OUT_OK}]")" true
run_test "valid: 3 orders (30+30+40 = 100), Δ matches"                   "$GOLDEN_DIR/batched_pool_v5.uplc" \
  "$(build_bp5_ctx "$BP5_DATUM" "$BP5_REDEEMER" "List [${BP5_POOL_IN}, ${BP5_ORDER_30}, ${BP5_ORDER_30}, ${BP5_ORDER_40}]" "List [${BP5_OUT_OK}]")" true
run_test "invalid: A inflow=100 but redeemer claims Δ=+200"              "$GOLDEN_DIR/batched_pool_v5.uplc" \
  "$(build_bp5_ctx "$BP5_DATUM" "$BP5_REDEEMER_BAD_DELTA" "List [${BP5_POOL_IN}, ${BP5_ORDER_100}]" "List [${BP5_OUT_BAD_DELTA}]")" false
run_test "invalid: no order inputs, Δ=+100 unjustified"                  "$GOLDEN_DIR/batched_pool_v5.uplc" \
  "$(build_bp5_ctx "$BP5_DATUM" "$BP5_REDEEMER" "List [${BP5_POOL_IN}]" "List [${BP5_OUT_OK}]")" false
run_test "invalid: order carries B (bidirectional batch rejected)"       "$GOLDEN_DIR/batched_pool_v5.uplc" \
  "$(build_bp5_ctx "$BP5_DATUM" "$BP5_REDEEMER" "List [${BP5_POOL_IN}, ${BP5_ORDER_100_B50}]" "List [${BP5_OUT_OK}]")" false

# --- Test 57: treasury_withdrawal (Phase 5 v5 — coupled to proposal EXECUTE) ---
# Treasury validator that releases (amount) of a treasury asset
# to (recipient) only when a coupled proposal_validator input
# is being consumed in state=QUEUED and that proposal's
# PAYLOAD-HASH = sha256(recipient || 8-byte-BE amount). Uses
# the new read-input-datum-field-{int,bytes} CALLs that walk
# txInfo.inputs and pull a specific field out of the matched
# input's inline datum.
echo ""
echo "57. treasury_withdrawal (read-input-datum-field coupling)"
TW_PROP_HASH="babababababababababababababababababababababababababababa"
TW_TR_HASH="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
TW_PROP_ADDR="Constr 0 [Constr 1 [B #${TW_PROP_HASH}], Constr 1 []]"
TW_TR_ADDR="Constr 0 [Constr 1 [B #${TW_TR_HASH}], Constr 1 []]"
TW_RECIPIENT="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
TW_RECIPIENT_ADDR="Constr 0 [Constr 0 [B #${TW_RECIPIENT}], Constr 1 []]"
TW_POLICY_T="54525452545254525452545254525452545254525452545254525452"
TW_NAME_T="5452"
TW_AMOUNT=5000
# sha256(recipient || 5000-as-8-byte-be) — generated via python.
TW_PAYLOAD_HASH="c33b31195b1f655258e24d8ea4265e9b21e179d7fb8e49bd4e20a8132a620ff2"
TW_WRONG_PAYLOAD="0000000000000000000000000000000000000000000000000000000000000000"
# Proposal datum shape mirrors proposal_validator's PROP-DATUM:
# [PROPOSAL-ID, PROPOSER-PKH, STATE, FOR, AGAINST,
#  VOTING-DEADLINE, EXECUTE-AFTER, EXECUTE-BEFORE, PAYLOAD-HASH]
build_tw_prop_datum () {
  local state="$1"; local payload="$2"
  echo "Constr 0 [B #11111111111111111111111111111111111111111111111111111111, B #22222222222222222222222222222222222222222222222222222222, I ${state}, I 10, I 0, I 100, I 200, I 999, B #${payload}]"
}
TW_PROP_DATUM_QUEUED=$(build_tw_prop_datum 1 "$TW_PAYLOAD_HASH")
TW_PROP_DATUM_VOTING=$(build_tw_prop_datum 0 "$TW_PAYLOAD_HASH")
TW_PROP_DATUM_BAD_PAYLOAD=$(build_tw_prop_datum 1 "$TW_WRONG_PAYLOAD")
TW_TR_DATUM="Constr 0 [B #${TW_RECIPIENT}, I ${TW_AMOUNT}]"
# Inline-datum input at the proposal script.
build_tw_prop_input () {
  local datum="$1"
  echo "Constr 0 [Constr 0 [B #aabb, I 0], Constr 0 [${TW_PROP_ADDR}, Map [], Constr 2 [${datum}], Constr 1 []]]"
}
TW_TR_INPUT="Constr 0 [Constr 0 [B #ccdd, I 0], Constr 0 [${TW_TR_ADDR}, Map [(B #${TW_POLICY_T}, Map [(B #${TW_NAME_T}, I 10000)])], Constr 2 [${TW_TR_DATUM}], Constr 1 []]]"
TW_PAY_OK="Constr 0 [${TW_RECIPIENT_ADDR}, Map [(B #${TW_POLICY_T}, Map [(B #${TW_NAME_T}, I ${TW_AMOUNT})])], Constr 0 [], Constr 1 []]"
TW_PAY_UNDER="Constr 0 [${TW_RECIPIENT_ADDR}, Map [(B #${TW_POLICY_T}, Map [(B #${TW_NAME_T}, I 4000)])], Constr 0 [], Constr 1 []]"
build_tw_ctx () {
  local datum="$1"; local redeemer="$2"; local inputs="$3"; local outputs="$4"; local outref="$5"
  local txi="Constr 0 [${inputs}, List [], ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [${outref}, Constr 0 [${datum}]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
TW_REDEEMER="Constr 0 [B #00]"
TW_OUTREF="Constr 0 [B #ccdd, I 0]"
TW_PROP_IN_OK=$(build_tw_prop_input "$TW_PROP_DATUM_QUEUED")
TW_PROP_IN_VOTING=$(build_tw_prop_input "$TW_PROP_DATUM_VOTING")
TW_PROP_IN_BAD=$(build_tw_prop_input "$TW_PROP_DATUM_BAD_PAYLOAD")

run_test "valid: QUEUED proposal + payload match + recipient paid"        "$GOLDEN_DIR/treasury_withdrawal.uplc" \
  "$(build_tw_ctx "$TW_TR_DATUM" "$TW_REDEEMER" "List [${TW_TR_INPUT}, ${TW_PROP_IN_OK}]" "List [${TW_PAY_OK}]" "$TW_OUTREF")" true
run_test "invalid: proposal still in VOTING state"                        "$GOLDEN_DIR/treasury_withdrawal.uplc" \
  "$(build_tw_ctx "$TW_TR_DATUM" "$TW_REDEEMER" "List [${TW_TR_INPUT}, ${TW_PROP_IN_VOTING}]" "List [${TW_PAY_OK}]" "$TW_OUTREF")" false
run_test "invalid: proposal payload-hash doesn't commit to recipient/amount" "$GOLDEN_DIR/treasury_withdrawal.uplc" \
  "$(build_tw_ctx "$TW_TR_DATUM" "$TW_REDEEMER" "List [${TW_TR_INPUT}, ${TW_PROP_IN_BAD}]" "List [${TW_PAY_OK}]" "$TW_OUTREF")" false
run_test "invalid: recipient underpaid (4000 vs 5000)"                    "$GOLDEN_DIR/treasury_withdrawal.uplc" \
  "$(build_tw_ctx "$TW_TR_DATUM" "$TW_REDEEMER" "List [${TW_TR_INPUT}, ${TW_PROP_IN_OK}]" "List [${TW_PAY_UNDER}]" "$TW_OUTREF")" false
run_test "invalid: no proposal input at all"                              "$GOLDEN_DIR/treasury_withdrawal.uplc" \
  "$(build_tw_ctx "$TW_TR_DATUM" "$TW_REDEEMER" "List [${TW_TR_INPUT}]" "List [${TW_PAY_OK}]" "$TW_OUTREF")" false

# --- Test 58: groth16_verifier (Phase 7 v3 — BLS12-381 zk-SNARK) ---
# Pure-composition verifier: no new compiler primitive. Composes
# the existing bls12_381_* builtins into the Groth16 pairing-check
# equation
#     e(A,B) = e(αG1,βG2) · e(IC_0 + pub·IC_1, γG2) · e(C,δG2)
# Verifying key (α, β, γ, δ, IC_0, IC_1) hardcoded in WORKING-
# STORAGE; proof (A, B, C) + public input arrive via redeemer.
#
# Test vectors generated via py_ecc.optimized_bls12_381 with
# small but consistent scalars (α=1, β=1, γ=3, δ=7, ic0=2, ic1=4,
# c=3, a=8, b=11, pub=5 ; verify a·b=88=αβ+(ic0+pub·ic1)·γ+c·δ).
# The cryptography pluc executes is real BLS12-381 — only the
# trusted-setup scalars are artificially small. A real snarkjs /
# arkworks proof slots into the same redeemer positions.
echo ""
echo "58. groth16_verifier (BLS12-381 zk-SNARK pairing check)"
G16_PROOF_A="a85ae765588126f5e860d019c0e26235f567a9c0c0b2d8ff30f3e8d436b1082596e5e7462d20f5be3764fd473e57f9cf"
G16_PROOF_B="a190be857d602284393305bfe0a29e29a6982ed3f04ccaabafb7e59cdc7eda85c22bc3e8690355c7a0fb7590ae40f1b009303f04d568e289a35102b6df883d5ed620355c0eb5d02236718cdaf99fba6e19ef5cee2996268eb9a53ae1ee09bce3"
G16_PROOF_C="89ece308f9d1f0131765212deca99697b112d61f9be9a5f1f3780a51335b3ff981747a0b2ca2179b96d2c0c9024e5224"
# Well-formed but equation-failing alternative A (= 9·G1 instead of 8·G1).
G16_PROOF_A_BAD="99cdf3807146e68e041314ca93e1fee0991224ec2a74beb2866816fd0826ce7b6263ee31e953a86d1b72cc2215a57793"
build_g16_redeemer () {
  local pub="$1"; local a="$2"; local b="$3"; local c="$4"
  echo "Constr 0 [I ${pub}, B #${a}, B #${b}, B #${c}]"
}
build_g16_ctx () {
  local redeemer="$1"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}

run_test "valid: scalars verify a·b = αβ + (ic0+pub·ic1)·γ + c·δ"        "$GOLDEN_DIR/groth16_verifier.uplc" \
  "$(build_g16_ctx "$(build_g16_redeemer 5 $G16_PROOF_A $G16_PROOF_B $G16_PROOF_C)")" true
run_test "invalid: wrong public input (pub=6 breaks equation)"           "$GOLDEN_DIR/groth16_verifier.uplc" \
  "$(build_g16_ctx "$(build_g16_redeemer 6 $G16_PROOF_A $G16_PROOF_B $G16_PROOF_C)")" false
run_test "invalid: well-formed but wrong A (= 9·G1)"                     "$GOLDEN_DIR/groth16_verifier.uplc" \
  "$(build_g16_ctx "$(build_g16_redeemer 5 $G16_PROOF_A_BAD $G16_PROOF_B $G16_PROOF_C)")" false

# --- Test 59: condbool_surface_test (#123 — bare-FUNCTION as condition) ---
# Regression for the new condition_term grammar branch that lets
# users write
#     IF FUNCTION VERIFY-…(...) ...
# without the older
#     IF FUNCTION VERIFY-…(...) IS EQUAL TO TRUE/FALSE ...
# wart. The contract exercises three IF positions: bare form,
# NOT-bare form, and the legacy form (which must keep working
# so previously-shipped contracts don't break).
echo ""
echo "59. condbool_surface_test (bare FUNCTION-call as condition)"
CB_PK="677a74d964e4a84ffa5025a8b5537b5c4a37ad6d146e854783ac734684a207c4"
CB_MSG="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
# Signature over MSG by the seed-0x40 ed25519 keypair (PyNaCl).
CB_SIG_OK="2690cf156a3408b7f397b8be0ba1aac76300964a0f32080379352a3bb69bd7bd27d6544d2fd6d11fc4c8617225bb8692ad2d8cd65793ef5890195f8161797701"
CB_SIG_BAD="11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111"
build_cb_ctx () {
  local redeemer="$1"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, ${redeemer}, ${si}]))"
}
run_test "valid: bare + NOT-bare + legacy forms all evaluate correctly"  "$GOLDEN_DIR/condbool_surface_test.uplc" \
  "$(build_cb_ctx "Constr 0 [B #${CB_MSG}, B #${CB_SIG_OK}]")" true
run_test "invalid: bad signature trips the bare-form REJECT"             "$GOLDEN_DIR/condbool_surface_test.uplc" \
  "$(build_cb_ctx "Constr 0 [B #${CB_MSG}, B #${CB_SIG_BAD}]")" false

# --- Test 60: exit_perform_test (Review #D — real EXIT PERFORM) ---
# EXIT PERFORM now sets a synthetic exit_flag accumulator; the
# next loop-body wrapper short-circuits when the flag is 1, so
# subsequent iterations don't execute. The contract REJECTs from
# inside the loop body if iteration > 5 ever runs — which only
# fails if EXIT PERFORM is the old no-op semantics.
echo ""
echo "60. exit_perform_test (real EXIT PERFORM termination)"
build_ep_ctx () {
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [B #00], ${si}]))"
}
run_test "valid: EXIT PERFORM stops loop at WS-IDX=5"                    "$GOLDEN_DIR/exit_perform_test.uplc" \
  "$(build_ep_ctx)" true

# --- Test 61: elsif_chain_test (Review #E — ELSIF chained-IF) ---
# Chained IF/ELSIF/ELSIF/ELSE/END-IF with one closing END-IF.
# X is the datum's first digit; the chain selects which arm fires.
echo ""
echo "61. elsif_chain_test (CABOL ELSIF extension)"
build_elsif_ctx () {
  local x="$1"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I ${x}]]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [B #00], ${si}]))"
}
run_test "valid: X=1 → first arm accepts"                                "$GOLDEN_DIR/elsif_chain_test.uplc" \
  "$(build_elsif_ctx 1)" true
run_test "valid: X=2 → first ELSIF arm accepts"                          "$GOLDEN_DIR/elsif_chain_test.uplc" \
  "$(build_elsif_ctx 2)" true
run_test "valid: X=3 → second ELSIF arm accepts"                         "$GOLDEN_DIR/elsif_chain_test.uplc" \
  "$(build_elsif_ctx 3)" true
run_test "invalid: X=5 → ELSE arm rejects"                               "$GOLDEN_DIR/elsif_chain_test.uplc" \
  "$(build_elsif_ctx 5)" false

# --- Test 62: compute_multi_target_test (Review §3 — COMPUTE A B C = expr) ---
# Multi-target COMPUTE binds the expression once and shadows
# the extras to TVar dest. The contract computes 6*7=42 into
# WS-A WS-B WS-C and verifies all three carry the expected
# datum-supplied value.
echo ""
echo "62. compute_multi_target_test (COMPUTE A B C = expr)"
build_cmt_ctx () {
  local expected="$1"
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I ${expected}]]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [B #00], ${si}]))"
}
run_test "valid: COMPUTE A B C = 6*7 → all three equal 42"               "$GOLDEN_DIR/compute_multi_target_test.uplc" \
  "$(build_cmt_ctx 42)" true
run_test "invalid: expected=43 → primary target mismatch"                "$GOLDEN_DIR/compute_multi_target_test.uplc" \
  "$(build_cmt_ctx 43)" false

# --- Test 63: perform_post_loop_test (#157 — PERFORM mutation persistence) ---
# Loop sums I from 1 to 10 into WS-SUM. Post-loop IF checks WS-SUM
# == 55. Before #157 the post-loop IF saw WS-SUM = 0 (the initial
# value) because lambda accumulator parameters never escaped the
# fix-combinator; contract rejected regardless of loop output.
# After #157 the rest_stmts (the IF + ACCEPT) are spliced INSIDE
# the lambda's until-cond branch so WS-SUM resolves to the lambda
# parameter (the final 55).
echo ""
echo "63. perform_post_loop_test (PERFORM mutations persist post-loop)"
build_ppl_ctx () {
  local txi="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  local si="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 []]]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [B #00], ${si}]))"
}
run_test "valid: WS-SUM correctly carries Σ(1..10)=55 post-loop"         "$GOLDEN_DIR/perform_post_loop_test.uplc" \
  "$(build_ppl_ctx)" true

# --- Test 64: multisig (#157 + #159 — full 2-of-3 multisig end-to-end) ---
# 3 authorized PKHs in datum; threshold = 2. PERFORM VARYING walks
# the 3 authorized signers and ADDs 1 to WS-SIGNATURE-COUNT for
# each that appears in txInfo.signatories. PERFORM CHECK-SIGNATURE-
# THRESHOLD then runs (#157 splicing keeps WS-SIGNATURE-COUNT in
# scope through the paragraph marker) and asserts >= 2.
# CONTAINS itself works because #159 added with_iter_list +
# PEqualsData + UnListData for LINKAGE OCCURS leaves.
echo ""
echo "64. multisig (2-of-3 full end-to-end after #157 + #159)"
MS_PKH_A="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
MS_PKH_B="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
MS_PKH_C="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
MS_PKH_X="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
MS_DATUM="Constr 0 [List [B #${MS_PKH_A}, B #${MS_PKH_B}, B #${MS_PKH_C}]]"
build_ms_ctx () {
  local sigs="$1"
  local txi=$(build_txinfo "$sigs")
  build_spending_ctx "$MS_DATUM" "$txi"
}
run_test "valid: 2 of 3 authorized signers present"                      "$GOLDEN_DIR/multisig.uplc" \
  "$(build_ms_ctx "List [B #${MS_PKH_A}, B #${MS_PKH_B}]")" true
run_test "valid: 3 of 3 authorized signers present"                      "$GOLDEN_DIR/multisig.uplc" \
  "$(build_ms_ctx "List [B #${MS_PKH_A}, B #${MS_PKH_B}, B #${MS_PKH_C}]")" true
run_test "invalid: 1 of 3 signers — below threshold"                     "$GOLDEN_DIR/multisig.uplc" \
  "$(build_ms_ctx "List [B #${MS_PKH_A}]")" false
run_test "invalid: 0 of 3 — empty signatory list"                        "$GOLDEN_DIR/multisig.uplc" \
  "$(build_ms_ctx "List []")" false
run_test "invalid: 0 of 3 — unrelated signer"                            "$GOLDEN_DIR/multisig.uplc" \
  "$(build_ms_ctx "List [B #${MS_PKH_X}]")" false

# --- Test 65: simple_loop (#157 + #160 — ADD loop accumulator) ---
# Sums 1..LIMIT into WS-SUM (copied from LINKAGE field SUM at entry,
# since CBL-57 forbids LINKAGE writes), then checks WS-SUM = N*(N+1)/2.
# Requires #160 (PERFORM accumulator init unwraps Data to
# Integer so ADD I TO WS-SUM produces an Integer) + #157 (post-loop
# IF check sees the final WS-SUM via lambda-parameter shadowing).
echo ""
echo "65. simple_loop (WS-copy accumulator ADD/COMPUTE after CBL-57)"
build_sl_ctx () {
  local datum="$1"
  local txi=$(build_txinfo)
  build_spending_ctx "$datum" "$txi"
}
run_test "valid: LIMIT=10, SUM_init=0 → Σ=55 = 10*11/2"                  "$GOLDEN_DIR/simple_loop.uplc" \
  "$(build_sl_ctx 'Constr 0 [I 10, I 0]')" true
run_test "valid: LIMIT=3, SUM_init=0 → Σ=6 = 3*4/2"                      "$GOLDEN_DIR/simple_loop.uplc" \
  "$(build_sl_ctx 'Constr 0 [I 3, I 0]')" true
run_test "invalid: LIMIT=10, SUM_init=5 → Σ=60 ≠ 55"                     "$GOLDEN_DIR/simple_loop.uplc" \
  "$(build_sl_ctx 'Constr 0 [I 10, I 5]')" false

# --- Test 66: hash_preimage (HTLC swap end-to-end) ---
# CLAIM: reveal SHA-256 preimage matching the datum's HASH-LOCK,
#   recipient signs.
# REFUND: deadline elapsed, sender signs.
# Requires fixes for CALL "sha256" (was misspelled SHA2-256),
# 88-level VALUE "STR" → VByteString (was emitting VString and
# type-mismatching the bytestring ACTION field), PIC widths
# (PKH 28, hash 32) — all this session.
echo ""
echo "66. hash_preimage (HTLC atomic swap end-to-end)"
mkdir -p test/golden 2>/dev/null
dev_run dune exec --no-build cabol -- compile examples/complex/hash_preimage.cabol -o test/golden/hash_preimage.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
HP_RECIP="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
HP_SENDER="34343434343434343434343434343434343434343434343434343434"
HP_HASH="e0e77a507412b120f6ede61f62295b1a7b2ff19d3dcc8f7253e51663470c888e"
HP_PREIMAGE="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
HP_WRONG_PRE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
HP_DATUM="Constr 0 [B #${HP_RECIP}, B #${HP_SENDER}, B #${HP_HASH}, I 100]"
build_hp_ctx () {
  local action_hex="$1"; local preimage="$2"; local sigs="$3"
  local vrange="${4:-Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]}"
  local redeemer="Constr 0 [B #${action_hex}, B #${preimage}]"
  local txi=$(build_txinfo "$sigs" "$vrange")
  build_spending_ctx "$HP_DATUM" "$txi" "$redeemer"
}
# action ASCII bytes: CLAIM = 434c41494d, REFUND = 524546554e44
HP_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 200], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"

run_test "valid: CLAIM correct preimage + recipient signs"               "$GOLDEN_DIR/hash_preimage.uplc" \
  "$(build_hp_ctx "434c41494d" "${HP_PREIMAGE}" "List [B #${HP_RECIP}]")" true
run_test "invalid: CLAIM wrong preimage"                                 "$GOLDEN_DIR/hash_preimage.uplc" \
  "$(build_hp_ctx "434c41494d" "${HP_WRONG_PRE}" "List [B #${HP_RECIP}]")" false
run_test "invalid: CLAIM correct preimage but recipient absent"          "$GOLDEN_DIR/hash_preimage.uplc" \
  "$(build_hp_ctx "434c41494d" "${HP_PREIMAGE}" "List [B #${HP_SENDER}]")" false
run_test "valid: REFUND past deadline + sender signed"                   "$GOLDEN_DIR/hash_preimage.uplc" \
  "$(build_hp_ctx "524546554e44" "${HP_PREIMAGE}" "List [B #${HP_SENDER}]" "$HP_VR_AFTER")" true
run_test "invalid: REFUND before deadline"                               "$GOLDEN_DIR/hash_preimage.uplc" \
  "$(build_hp_ctx "524546554e44" "${HP_PREIMAGE}" "List [B #${HP_SENDER}]")" false

# --- Test 67: hello_world (simplest pattern: message + signature) ---
echo ""
echo "67. hello_world (Aiken-canonical message+sig validator)"
dev_run dune exec --no-build cabol -- compile examples/aiken/hello_world.cabol -o test/golden/hello_world.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
HW_OWNER="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
HW_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
HW_DATUM="Constr 0 [B #${HW_OWNER}]"
HW_MSG_GOOD="48656c6c6f2c20576f726c6421"      # "Hello, World!"
HW_MSG_BAD="48656c6c6f2c20416c69636521"       # "Hello, Alice!"
build_hw_ctx () {
  local msg="$1"; local sigs="$2"
  local redeemer="Constr 0 [B #${msg}]"
  local txi=$(build_txinfo "$sigs")
  build_spending_ctx "$HW_DATUM" "$txi" "$redeemer"
}
run_test "valid: correct message + owner signed"                          "$GOLDEN_DIR/hello_world.uplc" \
  "$(build_hw_ctx "$HW_MSG_GOOD" "List [B #${HW_OWNER}]")" true
run_test "invalid: wrong message"                                         "$GOLDEN_DIR/hello_world.uplc" \
  "$(build_hw_ctx "$HW_MSG_BAD" "List [B #${HW_OWNER}]")" false
run_test "invalid: correct message but owner not signed"                  "$GOLDEN_DIR/hello_world.uplc" \
  "$(build_hw_ctx "$HW_MSG_GOOD" "List [B #${HW_OTHER}]")" false

# --- Test 68: aiken/vesting (time-locked vesting) ---
echo ""
echo "68. aiken/vesting (beneficiary signature + deadline)"
dev_run dune exec --no-build cabol -- compile examples/aiken/vesting.cabol -o test/golden/aiken_vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
AV_BENE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
AV_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
AV_DATUM="Constr 0 [B #${AV_BENE}, I 1000]"
AV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
AV_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_av_ctx () {
  local sigs="$1"; local vrange="$2"
  local txi=$(build_txinfo "$sigs" "$vrange")
  build_spending_ctx "$AV_DATUM" "$txi"
}
run_test "valid: after deadline + beneficiary signed"                     "$GOLDEN_DIR/aiken_vesting.uplc" \
  "$(build_av_ctx "List [B #${AV_BENE}]" "$AV_VR_AFTER")" true
run_test "invalid: after deadline + wrong signer"                         "$GOLDEN_DIR/aiken_vesting.uplc" \
  "$(build_av_ctx "List [B #${AV_OTHER}]" "$AV_VR_AFTER")" false
run_test "invalid: before deadline + beneficiary signed"                  "$GOLDEN_DIR/aiken_vesting.uplc" \
  "$(build_av_ctx "List [B #${AV_BENE}]" "$AV_VR_BEFORE")" false

# --- Test 69: escrow_arbitration (3-action dispatch + arbiter) ---
echo ""
echo "69. escrow_arbitration (multi-party with dispute resolution)"
dev_run dune exec --no-build cabol -- compile examples/complex/escrow_arbitration.cabol -o test/golden/escrow_arbitration.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
EA_SELLER="11111111111111111111111111111111111111111111111111111111"
EA_BUYER="22222222222222222222222222222222222222222222222222222222"
EA_ARB="33333333333333333333333333333333333333333333333333333333"
EA_DATUM="Constr 0 [B #${EA_SELLER}, B #${EA_BUYER}, B #${EA_ARB}, I 1000]"
EA_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_ea_ctx () {
  local action="$1"; local decision="$2"; local sigs="$3"
  local vrange="${4:-Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]}"
  local redeemer="Constr 0 [B #${action}, B #${decision}]"
  local txi=$(build_txinfo "$sigs" "$vrange")
  build_spending_ctx "$EA_DATUM" "$txi" "$redeemer"
}
# Action ASCII hex: RELEASE=52454c45415345 REFUND=524546554e44 ARBITRATE=415242495452415445
# Decision ASCII hex: PAY=504159 REFUND=524546554e44 BOGUS=424f47555300
run_test "valid: RELEASE + buyer signs"                                   "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "52454c45415345" "00" "List [B #${EA_BUYER}]")" true
run_test "invalid: RELEASE + only seller signs"                           "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "52454c45415345" "00" "List [B #${EA_SELLER}]")" false
run_test "valid: REFUND + seller signs"                                   "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "524546554e44" "00" "List [B #${EA_SELLER}]")" true
run_test "valid: ARBITRATE + arbiter signs + PAY decision + past deadline" "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "415242495452415445" "504159" "List [B #${EA_ARB}]" "$EA_VR_AFTER")" true
run_test "invalid: ARBITRATE before deadline"                             "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "415242495452415445" "504159" "List [B #${EA_ARB}]")" false
run_test "invalid: ARBITRATE with bogus decision"                         "$GOLDEN_DIR/escrow_arbitration.uplc" \
  "$(build_ea_ctx "415242495452415445" "424f47555300" "List [B #${EA_ARB}]" "$EA_VR_AFTER")" false

# --- Test 70-72: gift validators (opshin + plutarch + scalus hello) ---
# Three minimal patterns share the same fixture shape:
#   - opshin/gift:  VALIDATE SIGNATURE OF BENEFICIARY (preamble lookup)
#   - plutarch/gift: SIGNATORIES CONTAINS BENEFICIARY (FIELD-INDEX SIGNATORIES)
#   - scalus/hello_validator: message-equals + VALIDATE SIGNATURE
echo ""
echo "70. opshin/gift (preamble VALIDATE SIGNATURE)"
dev_run dune exec --no-build cabol -- compile examples/opshin/gift.cabol -o test/golden/opshin_gift.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
GIFT_BENE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
GIFT_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
GIFT_DATUM="Constr 0 [B #${GIFT_BENE}]"
build_gift_ctx () {
  local sigs="$1"
  local txi=$(build_txinfo "$sigs")
  build_spending_ctx "$GIFT_DATUM" "$txi"
}
run_test "valid: beneficiary signs"                                      "$GOLDEN_DIR/opshin_gift.uplc" \
  "$(build_gift_ctx "List [B #${GIFT_BENE}]")" true
run_test "invalid: stranger signs"                                       "$GOLDEN_DIR/opshin_gift.uplc" \
  "$(build_gift_ctx "List [B #${GIFT_OTHER}]")" false

echo ""
echo "71. plutarch/gift (SIGNATORIES CONTAINS — via #159)"
dev_run dune exec --no-build cabol -- compile examples/plutarch/gift.cabol -o test/golden/plutarch_gift.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
run_test "valid: beneficiary in signatories list"                        "$GOLDEN_DIR/plutarch_gift.uplc" \
  "$(build_gift_ctx "List [B #${GIFT_BENE}]")" true
run_test "invalid: beneficiary absent"                                   "$GOLDEN_DIR/plutarch_gift.uplc" \
  "$(build_gift_ctx "List [B #${GIFT_OTHER}]")" false
run_test "invalid: empty signatory list"                                 "$GOLDEN_DIR/plutarch_gift.uplc" \
  "$(build_gift_ctx "List []")" false

echo ""
echo "72. plutarch/vesting (CONTAINS + VALIDATE TIME-RANGE)"
dev_run dune exec --no-build cabol -- compile examples/plutarch/vesting.cabol -o test/golden/plutarch_vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PV_DATUM="Constr 0 [B #${GIFT_BENE}, I 1000]"
PV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
PV_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_pv_ctx () {
  local sigs="$1"; local vrange="$2"
  local txi=$(build_txinfo "$sigs" "$vrange")
  build_spending_ctx "$PV_DATUM" "$txi"
}
run_test "valid: after deadline + beneficiary in signatories"            "$GOLDEN_DIR/plutarch_vesting.uplc" \
  "$(build_pv_ctx "List [B #${GIFT_BENE}]" "$PV_VR_AFTER")" true
run_test "invalid: before deadline"                                      "$GOLDEN_DIR/plutarch_vesting.uplc" \
  "$(build_pv_ctx "List [B #${GIFT_BENE}]" "$PV_VR_BEFORE")" false
run_test "invalid: after deadline but beneficiary absent"                "$GOLDEN_DIR/plutarch_vesting.uplc" \
  "$(build_pv_ctx "List [B #${GIFT_OTHER}]" "$PV_VR_AFTER")" false

echo ""
echo "73. scalus/hello_validator (message + signature)"
dev_run dune exec --no-build cabol -- compile examples/scalus/hello_validator.cabol -o test/golden/scalus_hello.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
SH_OWNER="44444444444444444444444444444444444444444444444444444444"
SH_MSG_GOOD="48656c6c6f2c2043617264616e6f21"  # "Hello, Cardano!" = 15 bytes
SH_MSG_BAD="48656c6c6f2c20576f726c6421"        # "Hello, World!" = 13 bytes
SH_DATUM="Constr 0 [B #${SH_OWNER}]"
build_sh_ctx () {
  local msg="$1"; local sigs="$2"
  local redeemer="Constr 0 [B #${msg}]"
  local txi=$(build_txinfo "$sigs")
  build_spending_ctx "$SH_DATUM" "$txi" "$redeemer"
}
run_test "valid: 'Hello, Cardano!' + owner signs"                        "$GOLDEN_DIR/scalus_hello.uplc" \
  "$(build_sh_ctx "$SH_MSG_GOOD" "List [B #${SH_OWNER}]")" true
run_test "invalid: 'Hello, World!' wrong message"                        "$GOLDEN_DIR/scalus_hello.uplc" \
  "$(build_sh_ctx "$SH_MSG_BAD" "List [B #${SH_OWNER}]")" false
run_test "invalid: correct message but owner absent"                     "$GOLDEN_DIR/scalus_hello.uplc" \
  "$(build_sh_ctx "$SH_MSG_GOOD" "List [B #${GIFT_OTHER}]")" false

# --- Tests 74-75: aiken/multisig + opshin/multisig (N-of-M wallets) ---
echo ""
echo "74. aiken/multisig (5-signer datum, dynamic threshold)"
dev_run dune exec --no-build cabol -- compile examples/aiken/multisig.cabol -o test/golden/aiken_multisig.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
AM_A="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
AM_B="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
AM_C="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
AM_D="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
AM_E="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
AM_DATUM_T3="Constr 0 [List [B #${AM_A}, B #${AM_B}, B #${AM_C}, B #${AM_D}, B #${AM_E}], I 3]"
build_am_ctx () {
  local sigs="$1"
  build_spending_ctx "$AM_DATUM_T3" "$(build_txinfo "$sigs")"
}
run_test "valid: 3 of 5 signers, threshold=3"                            "$GOLDEN_DIR/aiken_multisig.uplc" \
  "$(build_am_ctx "List [B #${AM_A}, B #${AM_B}, B #${AM_C}]")" true
run_test "valid: 5 of 5 signers (over threshold)"                        "$GOLDEN_DIR/aiken_multisig.uplc" \
  "$(build_am_ctx "List [B #${AM_A}, B #${AM_B}, B #${AM_C}, B #${AM_D}, B #${AM_E}]")" true
run_test "invalid: 2 of 5 signers, threshold=3"                          "$GOLDEN_DIR/aiken_multisig.uplc" \
  "$(build_am_ctx "List [B #${AM_A}, B #${AM_B}]")" false

echo ""
echo "75. opshin/multisig (7-signer datum, dynamic threshold)"
dev_run dune exec --no-build cabol -- compile examples/opshin/multisig.cabol -o test/golden/opshin_multisig.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OM_PAD="00000000000000000000000000000000000000000000000000000000"
OM_DATUM_T2="Constr 0 [List [B #${AM_A}, B #${AM_B}, B #${AM_C}, B #${AM_D}, B #${AM_E}, B #${OM_PAD}, B #${OM_PAD}], I 2]"
build_om_ctx () {
  local sigs="$1"
  build_spending_ctx "$OM_DATUM_T2" "$(build_txinfo "$sigs")"
}
run_test "valid: 2 of 7 signers (A+B), threshold=2"                      "$GOLDEN_DIR/opshin_multisig.uplc" \
  "$(build_om_ctx "List [B #${AM_A}, B #${AM_B}]")" true
run_test "invalid: 1 of 7 signers, threshold=2"                          "$GOLDEN_DIR/opshin_multisig.uplc" \
  "$(build_om_ctx "List [B #${AM_A}]")" false

# --- Tests 76-78: vesting variants from PlutusTx, plu-ts, Scalus ---
# All three are the same shape: VALIDATE SIGNATURE OF BENEFICIARY +
# VALIDATE TIME-RANGE IS AFTER DEADLINE. Datum = (PKH, deadline).
echo ""
echo "76-78. plutustx/vesting + pluts/vesting + scalus/vesting_validator"
VV_BENE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
VV_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
VV_DATUM="Constr 0 [B #${VV_BENE}, I 1000]"
VV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
VV_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_vv_ctx () {
  local sigs="$1"; local vrange="$2"
  build_spending_ctx "$VV_DATUM" "$(build_txinfo "$sigs" "$vrange")"
}

for v in plutustx_vesting pluts_vesting scalus_vesting_validator; do
  run_test "valid ($v): after deadline + bene signs"   "$GOLDEN_DIR/${v}.uplc" \
    "$(build_vv_ctx "List [B #${VV_BENE}]" "$VV_VR_AFTER")" true
  run_test "invalid ($v): before deadline"             "$GOLDEN_DIR/${v}.uplc" \
    "$(build_vv_ctx "List [B #${VV_BENE}]" "$VV_VR_BEFORE")" false
  run_test "invalid ($v): wrong signer"                "$GOLDEN_DIR/${v}.uplc" \
    "$(build_vv_ctx "List [B #${VV_OTHER}]" "$VV_VR_AFTER")" false
done

# --- Tests 79-80: pluts/multisig + plutustx/multi_sig ---
echo ""
echo "79. pluts/multisig (5-signer datum)"
dev_run dune exec --no-build cabol -- compile examples/pluts/multisig.cabol -o test/golden/pluts_multisig.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PM_A="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
PM_B="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
PM_C="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
PM_D="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
PM_E="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
PM_DATUM_T2="Constr 0 [List [B #${PM_A}, B #${PM_B}, B #${PM_C}, B #${PM_D}, B #${PM_E}], I 2]"
build_pm_ctx () {
  build_spending_ctx "$PM_DATUM_T2" "$(build_txinfo "$1")"
}
run_test "valid: 2 of 5 signers, threshold=2"                            "$GOLDEN_DIR/pluts_multisig.uplc" \
  "$(build_pm_ctx "List [B #${PM_A}, B #${PM_B}]")" true
run_test "invalid: 1 of 5 signers, threshold=2"                          "$GOLDEN_DIR/pluts_multisig.uplc" \
  "$(build_pm_ctx "List [B #${PM_A}]")" false

echo ""
echo "80. plutustx/multi_sig (3-signer datum)"
dev_run dune exec --no-build cabol -- compile examples/plutustx/multi_sig.cabol -o test/golden/plutustx_multi_sig.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PXM_DATUM_T2="Constr 0 [List [B #${PM_A}, B #${PM_B}, B #${PM_C}], I 2]"
build_pxm_ctx () {
  build_spending_ctx "$PXM_DATUM_T2" "$(build_txinfo "$1")"
}
run_test "valid: 2 of 3 signers"                                         "$GOLDEN_DIR/plutustx_multi_sig.uplc" \
  "$(build_pxm_ctx "List [B #${PM_A}, B #${PM_B}]")" true
run_test "valid: 3 of 3 signers"                                         "$GOLDEN_DIR/plutustx_multi_sig.uplc" \
  "$(build_pxm_ctx "List [B #${PM_A}, B #${PM_B}, B #${PM_C}]")" true
run_test "invalid: 1 of 3 signers, threshold=2"                          "$GOLDEN_DIR/plutustx_multi_sig.uplc" \
  "$(build_pxm_ctx "List [B #${PM_A}]")" false

# --- Test 81: pluts/hello_pluts (polite message + signature) ---
echo ""
echo "81. pluts/hello_pluts (message + signature from redeemer)"
dev_run dune exec --no-build cabol -- compile examples/pluts/hello_pluts.cabol -o test/golden/pluts_hello.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PHP_OWNER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
PHP_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
PHP_MSG_GOOD="48656c6c6f20706c752d7473"  # "Hello plu-ts" = 12 bytes
PHP_MSG_BAD="48656c6c6f"                  # "Hello" — wrong
build_php_ctx () {
  local msg="$1"; local sigs="$2"
  local r="Constr 0 [B #${PHP_OWNER}, B #${msg}]"
  build_spending_ctx "Constr 0 [B #00]" "$(build_txinfo "$sigs")" "$r"
}
run_test "valid: polite msg + owner signs"                               "$GOLDEN_DIR/pluts_hello.uplc" \
  "$(build_php_ctx "$PHP_MSG_GOOD" "List [B #${PHP_OWNER}]")" true
run_test "invalid: wrong msg"                                            "$GOLDEN_DIR/pluts_hello.uplc" \
  "$(build_php_ctx "$PHP_MSG_BAD" "List [B #${PHP_OWNER}]")" false
run_test "invalid: owner not signed"                                     "$GOLDEN_DIR/pluts_hello.uplc" \
  "$(build_php_ctx "$PHP_MSG_GOOD" "List [B #${PHP_OTHER}]")" false

# --- Test 82: opshin/vesting (vesting + fee payment via value-paid-to-pubkey) ---
echo ""
echo "82. opshin/vesting (vesting + fee paid to FEE-PKH)"
dev_run dune exec --no-build cabol -- compile examples/opshin/vesting.cabol -o test/golden/opshin_vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OV_BENE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
OV_FEE_PKH="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
OV_FEE_ADDR="Constr 0 [Constr 0 [B #${OV_FEE_PKH}], Constr 1 []]"
OV_DATUM="Constr 0 [B #${OV_BENE}, I 1000, B #${OV_FEE_PKH}, I 1000000]"
OV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_ov_output () {
  local amount="$1"
  echo "Constr 0 [${OV_FEE_ADDR}, Map [(B #, Map [(B #, I ${amount})])], Constr 0 [], Constr 1 []]"
}
build_ov_ctx () {
  local outputs="$1"; local sigs="$2"
  local txi="Constr 0 [List [], List [], ${outputs}, I 0, Map [], List [], Map [], ${OV_VR_AFTER}, ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  build_spending_ctx "$OV_DATUM" "$txi"
}
run_test "valid: fee paid (2M lovelace > 1M required)"                   "$GOLDEN_DIR/opshin_vesting.uplc" \
  "$(build_ov_ctx "List [$(build_ov_output 2000000)]" "List [B #${OV_BENE}]")" true
run_test "invalid: fee underpaid (500K < 1M required)"                   "$GOLDEN_DIR/opshin_vesting.uplc" \
  "$(build_ov_ctx "List [$(build_ov_output 500000)]" "List [B #${OV_BENE}]")" false
run_test "invalid: no fee output at all"                                 "$GOLDEN_DIR/opshin_vesting.uplc" \
  "$(build_ov_ctx "List []" "List [B #${OV_BENE}]")" false

# --- Test 83: plutustx/oracle (UPDATE + USE actions) ---
# Action dispatch with EVALUATE ACTION WHEN "UPDATE"/WHEN "USE".
# UPDATE requires owner signature + monotonic timestamp; USE is
# anyone-can-read. The EVALUATE-on-LINKAGE-field path uses the
# transform_evaluate auto-unwrap (PUnBData on scrutinee) +
# codegen EqualsByteString for VByteString patterns.
echo ""
echo "83. plutustx/oracle (UPDATE + USE action dispatch)"
dev_run dune exec --no-build cabol -- compile examples/plutustx/oracle.cabol -o test/golden/plutustx_oracle.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PO_OWNER="11111111111111111111111111111111111111111111111111111111"
PO_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
PO_DATUM="Constr 0 [I 100, I 1000, B #${PO_OWNER}]"
build_po_ctx () {
  local action_hex="$1"; local sigs="$2"; local new_ts="${3:-2000}"
  local r="Constr 0 [B #${action_hex}, I 200, I ${new_ts}]"
  build_spending_ctx "$PO_DATUM" "$(build_txinfo "$sigs")" "$r"
}
# ASCII hex: UPDATE=555044415445  USE=555345  BOGUS=424f47554d
run_test "valid: UPDATE owner signs + new ts > last"                     "$GOLDEN_DIR/plutustx_oracle.uplc" \
  "$(build_po_ctx "555044415445" "List [B #${PO_OWNER}]")" true
run_test "invalid: UPDATE owner not signed"                              "$GOLDEN_DIR/plutustx_oracle.uplc" \
  "$(build_po_ctx "555044415445" "List [B #${PO_OTHER}]")" false
run_test "invalid: UPDATE timestamp not increasing"                      "$GOLDEN_DIR/plutustx_oracle.uplc" \
  "$(build_po_ctx "555044415445" "List [B #${PO_OWNER}]" 500)" false
run_test "valid: USE (anyone can read)"                                  "$GOLDEN_DIR/plutustx_oracle.uplc" \
  "$(build_po_ctx "555345" "List [B #${PO_OTHER}]")" true
run_test "invalid: bogus action"                                         "$GOLDEN_DIR/plutustx_oracle.uplc" \
  "$(build_po_ctx "424f47554d" "List [B #${PO_OWNER}]")" false

# --- Test 84: scalus/htlc_contract (HTLC swap; production rewrite) ---
echo ""
echo "84. scalus/htlc_contract (HTLC atomic swap)"
dev_run dune exec --no-build cabol -- compile examples/scalus/htlc_contract.cabol -o test/golden/scalus_htlc.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
SH_SELLER="11111111111111111111111111111111111111111111111111111111"
SH_BUYER="22222222222222222222222222222222222222222222222222222222"
SH_PREIMAGE="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
SH_HASH="e0e77a507412b120f6ede61f62295b1a7b2ff19d3dcc8f7253e51663470c888e"
SH_BAD_PRE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
SH_DATUM="Constr 0 [B #${SH_SELLER}, B #${SH_BUYER}, B #${SH_HASH}, I 1000]"
SH_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_sh_ctx () {
  local action_hex="$1"; local preimage="$2"; local sigs="$3"
  local vrange="${4:-Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]}"
  local r="Constr 0 [B #${action_hex}, B #${preimage}]"
  build_spending_ctx "$SH_DATUM" "$(build_txinfo "$sigs" "$vrange")" "$r"
}
run_test "valid: CLAIM correct preimage + buyer signs"                   "$GOLDEN_DIR/scalus_htlc.uplc" \
  "$(build_sh_ctx "434c41494d" "$SH_PREIMAGE" "List [B #${SH_BUYER}]")" true
run_test "invalid: CLAIM wrong preimage"                                 "$GOLDEN_DIR/scalus_htlc.uplc" \
  "$(build_sh_ctx "434c41494d" "$SH_BAD_PRE" "List [B #${SH_BUYER}]")" false
run_test "valid: REFUND past deadline + seller signs"                    "$GOLDEN_DIR/scalus_htlc.uplc" \
  "$(build_sh_ctx "524546554e44" "00" "List [B #${SH_SELLER}]" "$SH_VR_AFTER")" true
run_test "invalid: REFUND before deadline"                               "$GOLDEN_DIR/scalus_htlc.uplc" \
  "$(build_sh_ctx "524546554e44" "00" "List [B #${SH_SELLER}]")" false

# --- Test 85: scalus/preimage_validator (sha256 + exactly-one-sig) ---
echo ""
echo "85. scalus/preimage_validator (sha256 + exactly-one-sig)"
dev_run dune exec --no-build cabol -- compile examples/scalus/preimage_validator.cabol -o test/golden/scalus_preimage.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
SPV_SIGNER="11111111111111111111111111111111111111111111111111111111"
SPV_DATUM="Constr 0 [B #${SH_HASH}]"
build_spv_ctx () {
  local preimage="$1"; local sigs="$2"
  build_spending_ctx "$SPV_DATUM" "$(build_txinfo "$sigs")" "Constr 0 [B #${preimage}]"
}
run_test "valid: correct preimage + 1 sig"                               "$GOLDEN_DIR/scalus_preimage.uplc" \
  "$(build_spv_ctx "$SH_PREIMAGE" "List [B #${SPV_SIGNER}]")" true
run_test "invalid: wrong preimage"                                       "$GOLDEN_DIR/scalus_preimage.uplc" \
  "$(build_spv_ctx "$SH_BAD_PRE" "List [B #${SPV_SIGNER}]")" false
run_test "invalid: 0 sigs"                                               "$GOLDEN_DIR/scalus_preimage.uplc" \
  "$(build_spv_ctx "$SH_PREIMAGE" "List []")" false
run_test "invalid: 2 sigs"                                               "$GOLDEN_DIR/scalus_preimage.uplc" \
  "$(build_spv_ctx "$SH_PREIMAGE" "List [B #${SPV_SIGNER}, B #${SPV_SIGNER}]")" false

# --- Test 86: complex/treasury (M-of-N DAO treasury) ---
# WITHDRAW (action=0): single-signer up to DAILY-LIMIT
# APPROVE  (action=1): ≥ THRESHOLD signers among the 5 authorized.
# Requester must be in the authorized set + must have signed the tx.
echo ""
echo "86. complex/treasury (DAO treasury — WITHDRAW + APPROVE)"
dev_run dune exec --no-build cabol -- compile examples/complex/treasury.cabol -o test/golden/treasury.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
TR_S1="11111111111111111111111111111111111111111111111111111111"
TR_S2="22222222222222222222222222222222222222222222222222222222"
TR_S3="33333333333333333333333333333333333333333333333333333333"
TR_S4="44444444444444444444444444444444444444444444444444444444"
TR_S5="55555555555555555555555555555555555555555555555555555555"
TR_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
TR_DATUM='Constr 0 [List [B #'${TR_S1}', B #'${TR_S2}', B #'${TR_S3}', B #'${TR_S4}', B #'${TR_S5}'], I 1000000, I 3]'
build_tr_ctx () {
  local action="$1"; local amount="$2"; local requester="$3"; local sigs="$4"
  local r="Constr 0 [I ${action}, I ${amount}, B #${requester}]"
  build_spending_ctx "$TR_DATUM" "$(build_txinfo "$sigs")" "$r"
}
run_test "valid: WITHDRAW 500 by authorized signer"                      "$GOLDEN_DIR/treasury.uplc" \
  "$(build_tr_ctx 0 500 "$TR_S1" "List [B #${TR_S1}]")" true
run_test "invalid: WITHDRAW 2M exceeds daily limit"                      "$GOLDEN_DIR/treasury.uplc" \
  "$(build_tr_ctx 0 2000000 "$TR_S1" "List [B #${TR_S1}]")" false
run_test "invalid: WITHDRAW by stranger"                                 "$GOLDEN_DIR/treasury.uplc" \
  "$(build_tr_ctx 0 500 "$TR_OTHER" "List [B #${TR_OTHER}]")" false
run_test "valid: APPROVE 3 of 5 authorized sign"                         "$GOLDEN_DIR/treasury.uplc" \
  "$(build_tr_ctx 1 5000000 "$TR_S1" "List [B #${TR_S1}, B #${TR_S2}, B #${TR_S3}]")" true
run_test "invalid: APPROVE only 2 of 5 sign (below threshold)"           "$GOLDEN_DIR/treasury.uplc" \
  "$(build_tr_ctx 1 5000000 "$TR_S1" "List [B #${TR_S1}, B #${TR_S2}]")" false

# --- Test 87: defi-staking-example (STAKE/UNSTAKE/CLAIM dispatch) ---
echo ""
echo "87. defi-staking-example (3-endpoint staking validator)"
dev_run dune exec --no-build cabol -- compile examples/defi-staking-example.cabol -o test/golden/defi_staking.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
# Datum: STAKED=2000, MIN=1000, STAKE-TIMESTAMP=500, LOCK-PERIOD=1000, PENDING-REWARDS=100
DS_DATUM="Constr 0 [I 2000, I 1000, I 500, I 1000, I 100]"
DS_DATUM_LOW="Constr 0 [I 500, I 1000, I 500, I 1000, I 100]"
DS_DATUM_NOREWARD="Constr 0 [I 2000, I 1000, I 500, I 1000, I 0]"
DS_VR_PAST="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
DS_VR_EARLY="Constr 0 [Constr 0 [Constr 1 [I 800], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
DS_VR_DEFAULT="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_ds_ctx () {
  local action="$1"; local vrange="${2:-$DS_VR_DEFAULT}"; local datum="${3:-$DS_DATUM}"
  build_spending_ctx "$datum" "$(build_txinfo "List []" "$vrange")" "Constr 0 [I ${action}]"
}
run_test "valid: STAKE 2000 ≥ MIN 1000"                                  "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 0)" true
run_test "invalid: STAKE 500 below MIN 1000"                             "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 0 "$DS_VR_DEFAULT" "$DS_DATUM_LOW")" false
run_test "valid: UNSTAKE past unlock (timestamp+lock=1500, tx at 2000)"  "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 1 "$DS_VR_PAST")" true
run_test "invalid: UNSTAKE before unlock (tx at 800 < 1500)"             "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 1 "$DS_VR_EARLY")" false
run_test "valid: CLAIM with pending rewards 100"                         "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 2)" true
run_test "invalid: CLAIM with 0 pending rewards"                         "$GOLDEN_DIR/defi_staking.uplc" \
  "$(build_ds_ctx 2 "$DS_VR_DEFAULT" "$DS_DATUM_NOREWARD")" false

# --- Test 88: complex/token_faucet (rate-limited claim) ---
echo ""
echo "88. complex/token_faucet (cooldown + payout amount)"
dev_run dune exec --no-build cabol -- compile examples/complex/token_faucet.cabol -o test/golden/token_faucet.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
TF_CLAIMANT="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
# datum: CLAIM-AMOUNT=100, COOLDOWN-PERIOD=1000, LAST-CLAIM-TIME=500
TF_DATUM="Constr 0 [I 100, I 1000, I 500]"
# tx validity range entirely AFTER last+cooldown=1500 → past cooldown
TF_VR_PAST="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
TF_VR_EARLY="Constr 0 [Constr 0 [Constr 1 [I 800], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
# payout output: 100 ada lovelace (adaPolicy = empty bs, adaName = empty bs)
TF_PAYOUT_OK="Constr 0 [Constr 0 [Constr 0 [B #${TF_CLAIMANT}], Constr 1 []], Map [(B #, Map [(B #, I 100)])], Constr 0 [], Constr 1 []]"
TF_PAYOUT_LOW="Constr 0 [Constr 0 [Constr 0 [B #${TF_CLAIMANT}], Constr 1 []], Map [(B #, Map [(B #, I 50)])], Constr 0 [], Constr 1 []]"
build_tf_ctx () {
  local sigs="$1"; local vrange="$2"; local payout="$3"
  local outputs="List [${payout}]"
  # Redeemer: claimant PKH (single LINKAGE field)
  build_spending_ctx "$TF_DATUM" "$(build_txinfo "$sigs" "$vrange" "$outputs")" "Constr 0 [B #${TF_CLAIMANT}]"
}
run_test "valid: claim past cooldown with full payout"                   "$GOLDEN_DIR/token_faucet.uplc" \
  "$(build_tf_ctx "List [B #${TF_CLAIMANT}]" "$TF_VR_PAST" "$TF_PAYOUT_OK")" true
run_test "invalid: before cooldown elapsed"                              "$GOLDEN_DIR/token_faucet.uplc" \
  "$(build_tf_ctx "List [B #${TF_CLAIMANT}]" "$TF_VR_EARLY" "$TF_PAYOUT_OK")" false
run_test "invalid: claimant underpaid"                                   "$GOLDEN_DIR/token_faucet.uplc" \
  "$(build_tf_ctx "List [B #${TF_CLAIMANT}]" "$TF_VR_PAST" "$TF_PAYOUT_LOW")" false
run_test "invalid: claimant did not sign"                                "$GOLDEN_DIR/token_faucet.uplc" \
  "$(build_tf_ctx "List []" "$TF_VR_PAST" "$TF_PAYOUT_OK")" false

# --- Test 89: complex/token_voting (CREATE/VOTE/TALLY governance) ---
echo ""
echo "89. complex/token_voting (proposal lifecycle)"
dev_run dune exec --no-build cabol -- compile examples/complex/token_voting.cabol -o test/golden/token_voting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
TV_PROPOSER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
TV_VOTER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
# datum: proposer, quorum=5, deadline=1000, yes=0, no=0, status=ACTIVE
TV_DATUM_FRESH="Constr 0 [B #${TV_PROPOSER}, I 5, I 1000, I 0, I 0, I 0]"
TV_DATUM_BADINIT="Constr 0 [B #${TV_PROPOSER}, I 5, I 1000, I 1, I 0, I 0]"
TV_DATUM_VOTED="Constr 0 [B #${TV_PROPOSER}, I 5, I 1000, I 3, I 2, I 0]"
TV_DATUM_LOW="Constr 0 [B #${TV_PROPOSER}, I 5, I 1000, I 1, I 1, I 0]"
# VOTE needs upper bound Finite ≤ deadline → here upper=500 < 1000
TV_VR_BEFORE="Constr 0 [Constr 0 [Constr 0 [], Constr 1 []], Constr 0 [Constr 1 [I 500], Constr 1 []]]"
TV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
build_tv_ctx () {
  local action="$1"; local claimed="${2:-0}"; local sigs="$3"; local vrange="${4:-$TV_VR_BEFORE}"; local datum="${5:-$TV_DATUM_FRESH}"
  build_spending_ctx "$datum" "$(build_txinfo "$sigs" "$vrange")" "Constr 0 [I ${action}, I ${claimed}]"
}
run_test "valid: CREATE by proposer with zeroed votes"                   "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 0 0 "List [B #${TV_PROPOSER}]")" true
run_test "invalid: CREATE not signed by proposer"                        "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 0 0 "List [B #${TV_VOTER}]")" false
run_test "invalid: CREATE with non-zero initial votes"                   "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 0 0 "List [B #${TV_PROPOSER}]" "$TV_VR_BEFORE" "$TV_DATUM_BADINIT")" false
run_test "valid: VOTE before deadline"                                   "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 1 0 "List [B #${TV_VOTER}]")" true
run_test "invalid: VOTE after deadline"                                  "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 1 0 "List [B #${TV_VOTER}]" "$TV_VR_AFTER")" false
run_test "valid: TALLY after deadline, quorum reached, claim PASSED"     "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 2 1 "List [B #${TV_PROPOSER}]" "$TV_VR_AFTER" "$TV_DATUM_VOTED")" true
run_test "invalid: TALLY claims FAILED but YES > NO"                     "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 2 2 "List [B #${TV_PROPOSER}]" "$TV_VR_AFTER" "$TV_DATUM_VOTED")" false
run_test "invalid: TALLY below quorum"                                   "$GOLDEN_DIR/token_voting.uplc" \
  "$(build_tv_ctx 2 1 "List [B #${TV_PROPOSER}]" "$TV_VR_AFTER" "$TV_DATUM_LOW")" false

# --- Tests 90-95: NFT / token minting policy family ---
#
# Six ecosystem-flavoured minting policies all using the same canonical
# one-shot template: SELECT MINT-AUTH-UTXO via ENVIRONMENT, then enforce
# "exactly one asset of CURRENT-POLICY-ID minted with quantity 1"
# (plus per-variant twists). Shared mint-policy test scaffolding:

NFT_DUMMY_OUT="Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [], Constr 0 [], Constr 1 []]"
NFT_POLICY="#cafebabecafebabecafebabecafebabecafebabecafebabecafebabe"
NFT_NAME="#deadbeef"
NFT_MINT_OK="Map [(B $NFT_POLICY, Map [(B $NFT_NAME, I 1)])]"
NFT_MINT_NEG1="Map [(B $NFT_POLICY, Map [(B $NFT_NAME, I -1)])]"
NFT_MINT_QTY5="Map [(B $NFT_POLICY, Map [(B $NFT_NAME, I 5)])]"

# mk_nft_ctx <auth_hash> <auth_idx> <mint> [<redeemer>] [<sigs>]
mk_nft_ctx () {
  local auth_hash="$1"; local auth_idx="$2"; local mint="$3"
  local redeemer="${4:-Constr 0 []}"; local sigs="${5:-List []}"
  local auth_ref="Constr 0 [B $auth_hash, I $auth_idx]"
  local auth_in="Constr 0 [$auth_ref, $NFT_DUMMY_OUT]"
  local ti
  ti=$(build_txinfo "$sigs" "" "" "$mint")
  local ti_in="${ti/List \[\], List \[\]/List [$auth_in], List []}"
  echo "(con data (Constr 0 [$ti_in, $redeemer, Constr 0 [B $NFT_POLICY]]))"
}

# --- Test 90: aiken/nft_minting (one-shot) ---
echo ""
echo "90. aiken/nft_minting (one-shot via auth UTxO)"
dev_run dune exec --no-build cabol -- compile examples/aiken/nft_minting.cabol -o examples/aiken/nft_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
AIKEN_AUTH="#a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4"
run_test "valid: auth UTxO spent, one NFT qty=1"   "examples/aiken/nft_minting.uplc" \
  "$(mk_nft_ctx "$AIKEN_AUTH" 0 "$NFT_MINT_OK")" true
run_test "invalid: wrong auth UTxO"                "examples/aiken/nft_minting.uplc" \
  "$(mk_nft_ctx "#bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" 0 "$NFT_MINT_OK")" false

# --- Test 91: opshin/nft_minting (one-shot) ---
echo ""
echo "91. opshin/nft_minting (one-shot via auth UTxO)"
dev_run dune exec --no-build cabol -- compile examples/opshin/nft_minting.cabol -o examples/opshin/nft_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OPSHIN_AUTH="#0123456789abcdef0123456789abcdef0123456789abcdef01234567"
run_test "valid: auth UTxO #1 spent"               "examples/opshin/nft_minting.uplc" \
  "$(mk_nft_ctx "$OPSHIN_AUTH" 1 "$NFT_MINT_OK")" true
run_test "invalid: wrong auth output index"        "examples/opshin/nft_minting.uplc" \
  "$(mk_nft_ctx "$OPSHIN_AUTH" 0 "$NFT_MINT_OK")" false

# --- Test 92: plutarch/nft_minting (bounded mint, cap 5) ---
echo ""
echo "92. plutarch/nft_minting (bounded, cap 5 distinct, qty 1)"
dev_run dune exec --no-build cabol -- compile examples/plutarch/nft_minting.cabol -o examples/plutarch/nft_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PLUTARCH_AUTH="#feedfacefeedfacefeedfacefeedfacefeedfacefeedfacefeedface"
run_test "valid: 1 asset, qty 1"                   "examples/plutarch/nft_minting.uplc" \
  "$(mk_nft_ctx "$PLUTARCH_AUTH" 2 "$NFT_MINT_OK")" true
run_test "invalid: qty 5 violates NFT semantics"   "examples/plutarch/nft_minting.uplc" \
  "$(mk_nft_ctx "$PLUTARCH_AUTH" 2 "$NFT_MINT_QTY5")" false

# --- Test 93: pluts/nft_minting (MINT / BURN actions) ---
echo ""
echo "93. pluts/nft_minting (MINT=0 / BURN=1 dispatch)"
dev_run dune exec --no-build cabol -- compile examples/pluts/nft_minting.cabol -o examples/pluts/nft_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PLUTS_AUTH="#abcdef0123456789abcdef0123456789abcdef0123456789abcdef01"
run_test "valid: MINT(0) with auth + qty 1"        "examples/pluts/nft_minting.uplc" \
  "$(mk_nft_ctx "$PLUTS_AUTH" 3 "$NFT_MINT_OK" "Constr 0 [I 0]")" true
run_test "valid: BURN(1) with qty -1"              "examples/pluts/nft_minting.uplc" \
  "$(mk_nft_ctx "$PLUTS_AUTH" 3 "$NFT_MINT_NEG1" "Constr 0 [I 1]")" true
run_test "invalid: BURN(1) with qty 1"             "examples/pluts/nft_minting.uplc" \
  "$(mk_nft_ctx "$PLUTS_AUTH" 3 "$NFT_MINT_OK" "Constr 0 [I 1]")" false

# --- Test 94: plutustx/token_minting (owner-signed fungible) ---
echo ""
echo "94. plutustx/token_minting (owner-signed fungible)"
dev_run dune exec --no-build cabol -- compile examples/plutustx/token_minting.cabol -o examples/plutustx/token_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
TOK_OWNER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
mk_tok_ctx () {
  local mint="$1"; local redeemer="$2"; local sigs="${3:-List []}"
  local ti
  ti=$(build_txinfo "$sigs" "" "" "$mint")
  echo "(con data (Constr 0 [$ti, $redeemer, Constr 0 [B $NFT_POLICY]]))"
}
run_test "valid: MINT(0) qty 5 with owner sig"     "examples/plutustx/token_minting.uplc" \
  "$(mk_tok_ctx "$NFT_MINT_QTY5" "Constr 0 [I 0, B #${TOK_OWNER}]" "List [B #${TOK_OWNER}]")" true
run_test "valid: BURN(1) qty -1 with owner sig"    "examples/plutustx/token_minting.uplc" \
  "$(mk_tok_ctx "$NFT_MINT_NEG1" "Constr 0 [I 1, B #${TOK_OWNER}]" "List [B #${TOK_OWNER}]")" true
run_test "invalid: MINT(0) without owner sig"      "examples/plutustx/token_minting.uplc" \
  "$(mk_tok_ctx "$NFT_MINT_QTY5" "Constr 0 [I 0, B #${TOK_OWNER}]" "List []")" false

# --- Test 95: nft-minting-example (MINT/BURN/UPDATE) ---
echo ""
echo "95. nft-minting-example (3-action policy)"
dev_run dune exec --no-build cabol -- compile examples/nft-minting-example.cabol -o examples/nft-minting-example.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
NFT_EX_AUTH="#1234567890123456789012345678901234567890123456789012345678901234"
run_test "valid: MINT(0) with auth + qty 1"        "examples/nft-minting-example.uplc" \
  "$(mk_nft_ctx "$NFT_EX_AUTH" 0 "$NFT_MINT_OK" "Constr 0 [I 0]")" true
run_test "valid: BURN(1) qty -1"                   "examples/nft-minting-example.uplc" \
  "$(mk_nft_ctx "$NFT_EX_AUTH" 0 "$NFT_MINT_NEG1" "Constr 0 [I 1]")" true
run_test "invalid: UPDATE(2) endpoint disabled"    "examples/nft-minting-example.uplc" \
  "$(mk_nft_ctx "$NFT_EX_AUTH" 0 "$NFT_MINT_OK" "Constr 0 [I 2]")" false

# --- Test 96: plutarch/stake_validator (owner-locked treasury) ---
echo ""
echo "96. plutarch/stake_validator (owner-locked UTxO)"
dev_run dune exec --no-build cabol -- compile examples/plutarch/stake_validator.cabol -o examples/plutarch/stake_validator.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
SV_OWNER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
SV_OTHER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
SV_DATUM="Constr 0 [B #${SV_OWNER}]"
run_test "valid: DELEGATION-OWNER signs"                     "examples/plutarch/stake_validator.uplc" \
  "$(build_spending_ctx "$SV_DATUM" "$(build_txinfo "List [B #${SV_OWNER}]")" "Constr 0 []")" true
run_test "invalid: stranger signs"                           "examples/plutarch/stake_validator.uplc" \
  "$(build_spending_ctx "$SV_DATUM" "$(build_txinfo "List [B #${SV_OTHER}]")" "Constr 0 []")" false

# --- Test 97: plutarch/multi_validator (CLAIM / CANCEL dispatch) ---
echo ""
echo "97. plutarch/multi_validator (CLAIM=0 / CANCEL=1)"
dev_run dune exec --no-build cabol -- compile examples/plutarch/multi_validator.cabol -o examples/plutarch/multi_validator.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
MV_SELLER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
MV_BENEF="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
MV_DATUM="Constr 0 [B #${MV_SELLER}, B #${MV_BENEF}, I 1000]"
MV_VR_BEFORE="Constr 0 [Constr 0 [Constr 0 [], Constr 1 []], Constr 0 [Constr 1 [I 500], Constr 1 []]]"
MV_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
run_test "valid: CLAIM by BENEFICIARY after unlock"          "examples/plutarch/multi_validator.uplc" \
  "$(build_spending_ctx "$MV_DATUM" "$(build_txinfo "List [B #${MV_BENEF}]" "$MV_VR_AFTER")" "Constr 0 [I 0]")" true
run_test "invalid: CLAIM before unlock"                      "examples/plutarch/multi_validator.uplc" \
  "$(build_spending_ctx "$MV_DATUM" "$(build_txinfo "List [B #${MV_BENEF}]" "$MV_VR_BEFORE")" "Constr 0 [I 0]")" false
run_test "valid: CANCEL by SELLER"                           "examples/plutarch/multi_validator.uplc" \
  "$(build_spending_ctx "$MV_DATUM" "$(build_txinfo "List [B #${MV_SELLER}]" "$MV_VR_BEFORE")" "Constr 0 [I 1]")" true
run_test "invalid: CANCEL by BENEFICIARY (must be SELLER)"   "examples/plutarch/multi_validator.uplc" \
  "$(build_spending_ctx "$MV_DATUM" "$(build_txinfo "List [B #${MV_BENEF}]" "$MV_VR_BEFORE")" "Constr 0 [I 1]")" false

# --- Test 98: plutustx/auction (English auction BID/CLOSE) ---
echo ""
echo "98. plutustx/auction (BID=0 / CLOSE=1 dispatch)"
dev_run dune exec --no-build cabol -- compile examples/plutustx/auction.cabol -o examples/plutustx/auction.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
AU_SELLER="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
AU_BIDDER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
# Datum: seller, deadline=1000, min-bid=100, current high-bidder + high-bid=200
AU_DATUM="Constr 0 [B #${AU_SELLER}, I 1000, I 100, B #${AU_BIDDER}, I 200]"
run_test "valid: BID 300 before deadline"                    "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List []" "$MV_VR_BEFORE")" "Constr 0 [I 0, I 300]")" true
run_test "invalid: BID 150 not above HIGH=200"               "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List []" "$MV_VR_BEFORE")" "Constr 0 [I 0, I 150]")" false
run_test "invalid: BID after deadline"                       "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List []" "$MV_VR_AFTER")" "Constr 0 [I 0, I 300]")" false
run_test "valid: CLOSE after deadline by SELLER"             "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List [B #${AU_SELLER}]" "$MV_VR_AFTER")" "Constr 0 [I 1, I 0]")" true
run_test "invalid: CLOSE before deadline"                    "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List [B #${AU_SELLER}]" "$MV_VR_BEFORE")" "Constr 0 [I 1, I 0]")" false
run_test "invalid: CLOSE without SELLER signature"           "examples/plutustx/auction.uplc" \
  "$(build_spending_ctx "$AU_DATUM" "$(build_txinfo "List []" "$MV_VR_AFTER")" "Constr 0 [I 1, I 0]")" false

# --- Test 99: opshin/oracle (rate-limited UPDATE / READ) ---
echo ""
echo "99. opshin/oracle (signature-auth + rate limit)"
dev_run dune exec --no-build cabol -- compile examples/opshin/oracle.cabol -o examples/opshin/oracle.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OR_OWNER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
OR_OTHER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
# DATUM: owner, current=100, last-updated=1000, min-gap=60
OR_DATUM_OS="Constr 0 [B #${OR_OWNER}, I 100, I 1000, I 60]"
run_test "valid: UPDATE by owner, ts past gap"                "examples/opshin/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_OS" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 110, I 1100]")" true
run_test "invalid: UPDATE without owner sig"                  "examples/opshin/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_OS" "$(build_txinfo "List [B #${OR_OTHER}]")" "Constr 0 [I 0, I 110, I 1100]")" false
run_test "invalid: UPDATE inside rate-limit window"           "examples/opshin/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_OS" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 110, I 1030]")" false
run_test "invalid: UPDATE timestamp goes backwards"           "examples/opshin/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_OS" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 110, I 500]")" false
run_test "valid: READ (no owner sig required)"                "examples/opshin/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_OS" "$(build_txinfo "List []")" "Constr 0 [I 1, I 0, I 0]")" true

# --- Test 100: pluts/oracle (bounded UPDATE / READ) ---
echo ""
echo "100. pluts/oracle (signature-auth + value bounds)"
dev_run dune exec --no-build cabol -- compile examples/pluts/oracle.cabol -o examples/pluts/oracle.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
# DATUM: owner, current=100, last-updated=1000, min=80, max=120
OR_DATUM_PL="Constr 0 [B #${OR_OWNER}, I 100, I 1000, I 80, I 120]"
run_test "valid: UPDATE 110 inside bounds"                    "examples/pluts/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_PL" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 110, I 1100]")" true
run_test "invalid: UPDATE 50 below floor"                     "examples/pluts/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_PL" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 50, I 1100]")" false
run_test "invalid: UPDATE 200 above ceiling"                  "examples/pluts/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_PL" "$(build_txinfo "List [B #${OR_OWNER}]")" "Constr 0 [I 0, I 200, I 1100]")" false
run_test "valid: READ"                                        "examples/pluts/oracle.uplc" \
  "$(build_spending_ctx "$OR_DATUM_PL" "$(build_txinfo "List []")" "Constr 0 [I 1, I 0, I 0]")" true

# --- Test 101: aiken/fortuna (PoW commitment validator) ---
echo ""
echo "101. aiken/fortuna (SHA-256 nonce commitment)"
dev_run dune exec --no-build cabol -- compile examples/aiken/fortuna.cabol -o examples/aiken/fortuna.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
FT_NONCE="0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20"
FT_PROOF=$(printf "%s" "$FT_NONCE" | xxd -r -p | sha256sum | awk '{print $1}')
FT_WRONG_PROOF="ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
FT_PREV_NONCE="0000000000000000000000000000000000000000000000000000000000000000"
FT_DATUM="Constr 0 [I 42, B #${FT_PREV_NONCE}]"
run_test "valid: new nonce + matching SHA-256 proof"          "examples/aiken/fortuna.uplc" \
  "$(build_spending_ctx "$FT_DATUM" "$(build_txinfo "List []")" "Constr 0 [B #${FT_NONCE}, B #${FT_PROOF}]")" true
run_test "invalid: proof does not match SHA-256(nonce)"       "examples/aiken/fortuna.uplc" \
  "$(build_spending_ctx "$FT_DATUM" "$(build_txinfo "List []")" "Constr 0 [B #${FT_NONCE}, B #${FT_WRONG_PROOF}]")" false
run_test "invalid: nonce unchanged from previous block"       "examples/aiken/fortuna.uplc" \
  "$(build_spending_ctx "$FT_DATUM" "$(build_txinfo "List []")" "Constr 0 [B #${FT_PREV_NONCE}, B #${FT_PROOF}]")" false

# --- Test 102: complex/vesting_cliff (two-stage cliff vesting) ---
echo ""
echo "102. complex/vesting_cliff (CLIFF / END tier release)"
dev_run dune exec --no-build cabol -- compile examples/complex/vesting_cliff.cabol -o examples/complex/vesting_cliff.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
VC_BEN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
VC_OTHER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
# datum: beneficiary, cliff=1000, end=2000, cliff-amount=250, full-amount=1000
VC_DATUM="Constr 0 [B #${VC_BEN}, I 1000, I 2000, I 250, I 1000]"
VC_VR_PRE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 800], Constr 1 []]]"
VC_VR_MID="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 1800], Constr 1 []]]"
VC_VR_POST="Constr 0 [Constr 0 [Constr 1 [I 2500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
run_test "invalid: any claim before cliff"                    "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_BEN}]" "$VC_VR_PRE")" "Constr 0 [I 100]")" false
run_test "valid: between cliff/end, claim ≤ CLIFF-AMOUNT"     "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_BEN}]" "$VC_VR_MID")" "Constr 0 [I 250]")" true
run_test "invalid: between, claim exceeds CLIFF-AMOUNT"       "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_BEN}]" "$VC_VR_MID")" "Constr 0 [I 300]")" false
run_test "valid: post-end, claim full grant"                  "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_BEN}]" "$VC_VR_POST")" "Constr 0 [I 1000]")" true
run_test "invalid: post-end, claim exceeds FULL-AMOUNT"       "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_BEN}]" "$VC_VR_POST")" "Constr 0 [I 1500]")" false
run_test "invalid: wrong signer (not beneficiary)"            "examples/complex/vesting_cliff.uplc" \
  "$(build_spending_ctx "$VC_DATUM" "$(build_txinfo "List [B #${VC_OTHER}]" "$VC_VR_POST")" "Constr 0 [I 100]")" false

# --- Tests 103-106: remaining ecosystem vesting + scalus token minting ---
#
# These four contracts use only canonical primitives (VALIDATE
# SIGNATURE + VALIDATE TIME-RANGE for the vesting trio; FIELD-INDEX
# MINT + INSPECT TALLYING + WS-PKH signature for scalus token).
# Shared fixture for the three vesting variants:
ECO_BEN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
ECO_OTHER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
ECO_DATUM="Constr 0 [B #${ECO_BEN}, I 1000]"
ECO_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
ECO_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 800], Constr 1 []]]"

# --- Test 103: pluts/vesting ---
echo ""
echo "103. pluts/vesting (beneficiary sig + deadline)"
dev_run dune exec --no-build cabol -- compile examples/pluts/vesting.cabol -o examples/pluts/vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
run_test "valid: BEN signs, tx after deadline"               "examples/pluts/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_AFTER")" "Constr 0 []")" true
run_test "invalid: tx before deadline"                       "examples/pluts/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_BEFORE")" "Constr 0 []")" false
run_test "invalid: stranger signs"                           "examples/pluts/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_OTHER}]" "$ECO_VR_AFTER")" "Constr 0 []")" false

# --- Test 104: plutustx/vesting ---
echo ""
echo "104. plutustx/vesting (beneficiary sig + deadline)"
dev_run dune exec --no-build cabol -- compile examples/plutustx/vesting.cabol -o examples/plutustx/vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
run_test "valid: BEN signs, tx after deadline"               "examples/plutustx/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_AFTER")" "Constr 0 []")" true
run_test "invalid: tx before deadline"                       "examples/plutustx/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_BEFORE")" "Constr 0 []")" false
run_test "invalid: stranger signs"                           "examples/plutustx/vesting.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_OTHER}]" "$ECO_VR_AFTER")" "Constr 0 []")" false

# --- Test 105: scalus/vesting_validator ---
echo ""
echo "105. scalus/vesting_validator (beneficiary sig + deadline)"
dev_run dune exec --no-build cabol -- compile examples/scalus/vesting_validator.cabol -o examples/scalus/vesting_validator.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
run_test "valid: BEN signs, tx after deadline"               "examples/scalus/vesting_validator.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_AFTER")" "Constr 0 []")" true
run_test "invalid: tx before deadline"                       "examples/scalus/vesting_validator.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_BEN}]" "$ECO_VR_BEFORE")" "Constr 0 []")" false
run_test "invalid: stranger signs"                           "examples/scalus/vesting_validator.uplc" \
  "$(build_spending_ctx "$ECO_DATUM" "$(build_txinfo "List [B #${ECO_OTHER}]" "$ECO_VR_AFTER")" "Constr 0 []")" false

# --- Test 106: scalus/token_minting (WS-PKH compile-time auth) ---
echo ""
echo "106. scalus/token_minting (compile-time auth + MINT/BURN)"
dev_run dune exec --no-build cabol -- compile examples/scalus/token_minting.cabol -o examples/scalus/token_minting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
SC_MINTER="deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef"
SC_STRANGER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
SC_MINT_POS="Map [(B $NFT_POLICY, Map [(B $NFT_NAME, I 10)])]"
SC_MINT_NEG="Map [(B $NFT_POLICY, Map [(B $NFT_NAME, I -5)])]"
mk_sc_ctx () {
  local mint="$1"; local redeemer="$2"; local sigs="${3:-List []}"
  local ti
  ti=$(build_txinfo "$sigs" "" "" "$mint")
  echo "(con data (Constr 0 [$ti, $redeemer, Constr 0 [B $NFT_POLICY]]))"
}
run_test "valid: MINT(0) qty 10 with authorised-minter sig" "examples/scalus/token_minting.uplc" \
  "$(mk_sc_ctx "$SC_MINT_POS" "Constr 0 [I 0]" "List [B #${SC_MINTER}]")" true
run_test "invalid: MINT(0) without authorised-minter sig"   "examples/scalus/token_minting.uplc" \
  "$(mk_sc_ctx "$SC_MINT_POS" "Constr 0 [I 0]" "List [B #${SC_STRANGER}]")" false
run_test "valid: BURN(1) qty -5 (anyone may burn)"          "examples/scalus/token_minting.uplc" \
  "$(mk_sc_ctx "$SC_MINT_NEG" "Constr 0 [I 1]" "List [B #${SC_STRANGER}]")" true
run_test "invalid: BURN(1) with positive quantity"          "examples/scalus/token_minting.uplc" \
  "$(mk_sc_ctx "$SC_MINT_POS" "Constr 0 [I 1]" "List [B #${SC_STRANGER}]")" false

# --- Test 107: complex/nft_gated_treasury (NFT-authority spend gate) ---
echo ""
echo "107. complex/nft_gated_treasury (value-spent-of-asset gate)"
dev_run dune exec --no-build cabol -- compile examples/complex/nft_gated_treasury.cabol -o examples/complex/nft_gated_treasury.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
NGT_POLICY="cafebabecafebabecafebabecafebabecafebabecafebabecafebabe"
NGT_NAME="deadbeef"
NGT_DATUM="Constr 0 [B #${NGT_POLICY}, B #${NGT_NAME}]"
NGT_REF="Constr 0 [B #ababababababababababababababababababababababababababababababab, I 0]"
NGT_TXOUT_WITH="Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [(B #${NGT_POLICY}, Map [(B #${NGT_NAME}, I 1)])], Constr 0 [], Constr 1 []]"
NGT_TXOUT_NO="Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [], Constr 0 [], Constr 1 []]"
NGT_INPUT_WITH="Constr 0 [$NGT_REF, $NGT_TXOUT_WITH]"
NGT_INPUT_NO="Constr 0 [$NGT_REF, $NGT_TXOUT_NO]"
NGT_TI_WITH=$(build_txinfo "List []")
NGT_TI_WITH_INS="${NGT_TI_WITH/List \[\], List \[\]/List [$NGT_INPUT_WITH], List []}"
NGT_TI_NO=$(build_txinfo "List []")
NGT_TI_NO_INS="${NGT_TI_NO/List \[\], List \[\]/List [$NGT_INPUT_NO], List []}"
run_test "valid: authority NFT present in inputs"            "examples/complex/nft_gated_treasury.uplc" \
  "$(build_spending_ctx "$NGT_DATUM" "$NGT_TI_WITH_INS" "Constr 0 []")" true
run_test "invalid: authority NFT absent from inputs"         "examples/complex/nft_gated_treasury.uplc" \
  "$(build_spending_ctx "$NGT_DATUM" "$NGT_TI_NO_INS" "Constr 0 []")" false

# --- Test 108: complex/linear_vesting (tx-valid-from interpolation) ---
echo ""
echo "108. complex/linear_vesting (linear interpolation via tx-valid-from)"
dev_run dune exec --no-build cabol -- compile examples/complex/linear_vesting.cabol -o examples/complex/linear_vesting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
LV_BEN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
LV_OTHER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
# datum: beneficiary, total=1000, cliff=1000, end=2000
LV_DATUM="Constr 0 [B #${LV_BEN}, I 1000, I 1000, I 2000]"
mk_lv_vr() { echo "Constr 0 [Constr 0 [Constr 1 [I $1], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"; }
run_test "invalid: before cliff (now=500)"                    "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_BEN}]" "$(mk_lv_vr 500)")" "Constr 0 [I 100]")" false
run_test "valid: mid-vest (now=1500), withdraw 400 ≤ 500"    "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_BEN}]" "$(mk_lv_vr 1500)")" "Constr 0 [I 400]")" true
run_test "invalid: mid-vest, withdraw 600 > 500 unlocked"    "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_BEN}]" "$(mk_lv_vr 1500)")" "Constr 0 [I 600]")" false
run_test "valid: past end (now=2500), full withdraw 1000"    "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_BEN}]" "$(mk_lv_vr 2500)")" "Constr 0 [I 1000]")" true
run_test "invalid: past end, withdraw > TOTAL"               "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_BEN}]" "$(mk_lv_vr 2500)")" "Constr 0 [I 1500]")" false
run_test "invalid: wrong signer"                              "examples/complex/linear_vesting.uplc" \
  "$(build_spending_ctx "$LV_DATUM" "$(build_txinfo "List [B #${LV_OTHER}]" "$(mk_lv_vr 2500)")" "Constr 0 [I 100]")" false

# --- Test 109: signed integer literals (lexer-level disambiguation) ---
#
# Each of the six REJECT BECAUSE branches inside the contract checks
# one corner of the lexer's `'-' (digit+)?` rule. With a correct
# lexer the constant-folded checks (#1, #2, #4, #5, #6) always pass
# and only #3 depends on the runtime redeemer R-VAL. With any of
# the lexer regressions described in c8edb71 (negative-literal
# rule disabled, binary push-back broken, etc.) the contract either
# fails to compile or trips one of the asserts — both manifest as a
# "valid" run that we expect to PASS in CI:
echo ""
echo "109. negative_literal_test (lexer signed-literal regression guard)"
dev_run dune exec --no-build cabol -- compile test/contracts/negative_literal_test.cabol -o test/golden/negative_literal_test.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
# Empty datum + dummy context — only R-VAL gates the only runtime check.
NL_DATUM="Constr 0 []"
run_test "valid: R-VAL = -1 (every constant-folded assertion holds)" \
  "test/golden/negative_literal_test.uplc" \
  "$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I -1]")" true
# Negative paths — exercises 'IF R-VAL IS NOT EQUAL TO -1' specifically.
# Without the lexer fix this line wouldn't have compiled at all, so
# reaching the reject branch already proves the negative literal in
# comparison-RHS position lex'd correctly.
run_test "invalid: R-VAL = 0 trips redeemer != -1 reject" \
  "test/golden/negative_literal_test.uplc" \
  "$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I 0]")" false
run_test "invalid: R-VAL = 5 trips redeemer != -1 reject" \
  "test/golden/negative_literal_test.uplc" \
  "$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I 5]")" false
run_test "invalid: R-VAL = -2 trips redeemer != -1 reject" \
  "test/golden/negative_literal_test.uplc" \
  "$(build_spending_ctx "$NL_DATUM" "$(build_txinfo "List []")" "Constr 0 [I -2]")" false

# --- Test 110: complex/amm_pool (production-grade constant-product AMM) ---
#
# Pool datum (Constr 0, 10 fields):
#   TOKEN-A-POLICY, TOKEN-A-NAME, TOKEN-B-POLICY, TOKEN-B-NAME,
#   LP-POLICY, LP-NAME, RESERVE-A, RESERVE-B, LP-SUPPLY, FEE-BPS
#
# Initial state: reserves (1000, 2000); LP-SUPPLY = 100; FEE = 30bps
# (0.3% Uniswap-V2 fee). Tests every action (SWAP A→B, SWAP B→A,
# DEPOSIT, WITHDRAW) and every reject reason (slippage, hijacked
# output, tampered datum, siphoned value, ghost mint, wrong-ratio
# deposit, over-withdraw, duplicate pool output).
echo ""
echo "110. complex/amm_pool (constant-product AMM)"
dev_run dune exec --no-build cabol -- compile examples/complex/amm_pool.cabol -o examples/complex/amm_pool.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
AMM_HASH="abababababababababababababababababababababababababababab"
AMM_POL_A="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
AMM_NAME_A="5441"
AMM_POL_B="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
AMM_NAME_B="5442"
AMM_POL_LP="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
AMM_NAME_LP="4c50"
AMM_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${AMM_HASH}], Constr 1 []]"
AMM_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
amm_datum () {
  echo "Constr 0 [B #${AMM_POL_A}, B #${AMM_NAME_A}, B #${AMM_POL_B}, B #${AMM_NAME_B}, B #${AMM_POL_LP}, B #${AMM_NAME_LP}, I ${1}, I ${2}, I ${3}, I 30]"
}
AMM_DATUM_INIT=$(amm_datum 1000 2000 100)
AMM_POOL_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
amm_pool_in () {
  echo "Constr 0 [$AMM_POOL_REF, Constr 0 [$AMM_SCRIPT_ADDR, Map [(B #${AMM_POL_A}, Map [(B #${AMM_NAME_A}, I ${2})]), (B #${AMM_POL_B}, Map [(B #${AMM_NAME_B}, I ${3})])], Constr 2 [${1}], Constr 1 []]]"
}
amm_pool_out () {
  local addr="${4:-$AMM_SCRIPT_ADDR}"
  echo "Constr 0 [$addr, Map [(B #${AMM_POL_A}, Map [(B #${AMM_NAME_A}, I ${2})]), (B #${AMM_POL_B}, Map [(B #${AMM_NAME_B}, I ${3})])], Constr 2 [${1}], Constr 1 []]"
}
AMM_POOL_IN=$(amm_pool_in "$AMM_DATUM_INIT" 1000 2000)
amm_ti () {
  echo "Constr 0 [${1}, List [], ${2}, I 0, ${3}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}
amm_ctx () {
  echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$AMM_POOL_REF, Constr 0 [$AMM_DATUM_INIT]]]))"
}
AMM_MINT_EMPTY="Map []"

# --- Happy: SWAP A→B (100 A in → 181 B out under 0.3% fee) ---
AMM_DATUM_SWAP=$(amm_datum 1100 1819 100)
AMM_POOL_OUT_SWAP=$(amm_pool_out "$AMM_DATUM_SWAP" 1100 1819)
AMM_RED_SWAP_AB="Constr 0 [I 0, I 100, I 0, I 0, I 180]"
run_test "valid: SWAP A→B (100→181, k preserved)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_SWAP]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_AB")" true

# --- Happy: SWAP B→A (100 B in → 47 A out) ---
AMM_DATUM_SWAP_BA=$(amm_datum 953 2100 100)
AMM_POOL_OUT_BA=$(amm_pool_out "$AMM_DATUM_SWAP_BA" 953 2100)
AMM_RED_SWAP_BA="Constr 0 [I 1, I 0, I 100, I 47, I 0]"
run_test "valid: SWAP B→A (100→47, k preserved)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_BA]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_BA")" true

# --- Happy: DEPOSIT (in-ratio 100 A + 200 B → 10 LP) ---
AMM_DATUM_DEP=$(amm_datum 1100 2200 110)
AMM_POOL_OUT_DEP=$(amm_pool_out "$AMM_DATUM_DEP" 1100 2200)
AMM_RED_DEP="Constr 0 [I 2, I 100, I 200, I 0, I 10]"
AMM_MINT_DEP="Map [(B #${AMM_POL_LP}, Map [(B #${AMM_NAME_LP}, I 10)])]"
run_test "valid: DEPOSIT in pool ratio (100A + 200B → +10 LP)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_DEP]" "$AMM_MINT_DEP")" "$AMM_RED_DEP")" true

# --- Happy: WITHDRAW (burn 10 LP → 100 A + 200 B) ---
AMM_DATUM_WIT=$(amm_datum 900 1800 90)
AMM_POOL_OUT_WIT=$(amm_pool_out "$AMM_DATUM_WIT" 900 1800)
AMM_RED_WIT="Constr 0 [I 3, I 10, I 0, I 100, I 200]"
AMM_MINT_WIT="Map [(B #${AMM_POL_LP}, Map [(B #${AMM_NAME_LP}, I -10)])]"
run_test "valid: WITHDRAW (burn 10 LP → 100A, 200B)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_WIT]" "$AMM_MINT_WIT")" "$AMM_RED_WIT")" true

# --- Reject: SWAP slippage (MIN-OUT-B = 200 > dy 181) ---
AMM_RED_SWAP_SLIP="Constr 0 [I 0, I 100, I 0, I 0, I 200]"
run_test "invalid: SWAP A→B slippage (MIN-OUT > dy)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_SWAP]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_SLIP")" false

# --- Reject: pool output redirected to user wallet ---
AMM_POOL_OUT_HIJACK=$(amm_pool_out "$AMM_DATUM_SWAP" 1100 1819 "$AMM_USER_ADDR")
run_test "invalid: pool output redirected to user address" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_HIJACK]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_AB")" false

# --- Reject: tampered output datum (B-reserve off by one) ---
AMM_DATUM_BADRES=$(amm_datum 1100 1818 100)
AMM_POOL_OUT_BADRES=$(amm_pool_out "$AMM_DATUM_BADRES" 1100 1819)
run_test "invalid: output datum reserve-B tampered (1818)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_BADRES]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_AB")" false

# --- Reject: siphoned value (pool output value B=1500 ≠ datum) ---
AMM_POOL_OUT_SIPHON=$(amm_pool_out "$AMM_DATUM_SWAP" 1100 1500)
run_test "invalid: pool value B siphoned (1500 ≠ datum 1819)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_SIPHON]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_AB")" false

# --- Reject: ghost LP mint during swap ---
AMM_MINT_GHOST="Map [(B #${AMM_POL_LP}, Map [(B #${AMM_NAME_LP}, I 5)])]"
run_test "invalid: ghost LP mint during swap (expected 0)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_SWAP]" "$AMM_MINT_GHOST")" "$AMM_RED_SWAP_AB")" false

# --- Reject: DEPOSIT wrong ratio (100 A + 300 B, not 1:2) ---
AMM_DATUM_DEP_BAD=$(amm_datum 1100 2300 110)
AMM_POOL_OUT_DEP_BAD=$(amm_pool_out "$AMM_DATUM_DEP_BAD" 1100 2300)
AMM_RED_DEP_BAD="Constr 0 [I 2, I 100, I 300, I 0, I 10]"
run_test "invalid: DEPOSIT wrong ratio (100A + 300B)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_DEP_BAD]" "$AMM_MINT_DEP")" "$AMM_RED_DEP_BAD")" false

# --- Reject: WITHDRAW exceeds LP-SUPPLY (burn 200 > 100) ---
AMM_DATUM_WIT_BIG=$(amm_datum 0 0 -100)
AMM_POOL_OUT_WIT_BIG=$(amm_pool_out "$AMM_DATUM_WIT_BIG" 0 0)
AMM_RED_WIT_BIG="Constr 0 [I 3, I 200, I 0, I 100, I 200]"
AMM_MINT_WIT_BIG="Map [(B #${AMM_POL_LP}, Map [(B #${AMM_NAME_LP}, I -200)])]"
run_test "invalid: WITHDRAW exceeds LP supply (200 > 100)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_WIT_BIG]" "$AMM_MINT_WIT_BIG")" "$AMM_RED_WIT_BIG")" false

# --- Reject: duplicate pool output (count > 1) ---
AMM_DUP_OUT=$(amm_pool_out "$AMM_DATUM_SWAP" 1100 1819)
run_test "invalid: duplicate pool output (count > 1)" \
  "examples/complex/amm_pool.uplc" \
  "$(amm_ctx "$(amm_ti "List [$AMM_POOL_IN]" "List [$AMM_POOL_OUT_SWAP, $AMM_DUP_OUT]" "$AMM_MINT_EMPTY")" "$AMM_RED_SWAP_AB")" false

# --- Test 111: complex/amm_lp_mint (LP token minting policy) ---
#
# Thin policy: requires a pool UTxO at AMM-POOL hash to be spent.
# The pool spending validator enforces the mint delta separately.
echo ""
echo "111. complex/amm_lp_mint (LP minting policy)"
dev_run dune exec --no-build cabol -- compile examples/complex/amm_lp_mint.cabol -o examples/complex/amm_lp_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
LP_ANY_DATUM="Constr 0 []"
LP_POOL_IN="Constr 0 [$AMM_POOL_REF, Constr 0 [$AMM_SCRIPT_ADDR, Map [], Constr 2 [$LP_ANY_DATUM], Constr 1 []]]"
LP_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
LP_USER_IN="Constr 0 [$LP_USER_REF, Constr 0 [$AMM_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
LP_MINT_OK="Map [(B #${AMM_POL_LP}, Map [(B #${AMM_NAME_LP}, I 10)])]"
lp_ctx () {
  local ti="$1"
  echo "(con data (Constr 0 [${ti}, Constr 0 [], Constr 0 [B #${AMM_POL_LP}]]))"
}
run_test "valid: LP mint with pool UTxO spent" \
  "examples/complex/amm_lp_mint.uplc" \
  "$(lp_ctx "$(amm_ti "List [$LP_POOL_IN]" "List []" "$LP_MINT_OK")")" true
run_test "invalid: LP mint without pool spend" \
  "examples/complex/amm_lp_mint.uplc" \
  "$(lp_ctx "$(amm_ti "List [$LP_USER_IN]" "List []" "$LP_MINT_OK")")" false

# --- Test 112: complex/auction_english (ascending-bid auction) ---
echo ""
echo "112. complex/auction_english (English auction state machine)"
dev_run dune exec --no-build cabol -- compile examples/complex/auction_english.cabol -o examples/complex/auction_english.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
EN_HASH="abababababababababababababababababababababababababababcd"
EN_SELLER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
EN_BIDDER1="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
EN_BIDDER2="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
EN_NULL="00000000000000000000000000000000000000000000000000000000"
EN_POL_X="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
EN_NAME_X="5848"
EN_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${EN_HASH}], Constr 1 []]"
EN_SELLER_ADDR="Constr 0 [Constr 0 [B #${EN_SELLER}], Constr 1 []]"
EN_BIDDER1_ADDR="Constr 0 [Constr 0 [B #${EN_BIDDER1}], Constr 1 []]"
en_au_datum () { echo "Constr 0 [B #${EN_SELLER}, B #${EN_POL_X}, B #${EN_NAME_X}, I 1, I 100, I 1000, B #${1}, I ${2}]"; }
EN_DATUM_FRESH=$(en_au_datum "$EN_NULL" 0)
EN_DATUM_HAS_BID=$(en_au_datum "$EN_BIDDER1" 150)
EN_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
en_au_in () { echo "Constr 0 [$EN_REF, Constr 0 [$EN_SCRIPT_ADDR, Map [(B #${EN_POL_X}, Map [(B #${EN_NAME_X}, I 1)]), (B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]]"; }
en_au_out () { local addr="${3:-$EN_SCRIPT_ADDR}"; echo "Constr 0 [$addr, Map [(B #${EN_POL_X}, Map [(B #${EN_NAME_X}, I 1)]), (B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
en_user_out () { local addr="$1"; local lov="$2"; local q="${3:-0}"; if [ "$q" = "0" ]; then echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; else echo "Constr 0 [$addr, Map [(B #${EN_POL_X}, Map [(B #${EN_NAME_X}, I ${q})]), (B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; fi; }
en_ti () { echo "Constr 0 [${1}, List [], ${2}, I 0, Map [], List [], Map [], ${4}, ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
en_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$EN_REF, Constr 0 [$3]]]))"; }
EN_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 600], Constr 1 []]]"
EN_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
EN_IN_FRESH=$(en_au_in "$EN_DATUM_FRESH" 0)
EN_IN_BID=$(en_au_in "$EN_DATUM_HAS_BID" 150)
EN_DATUM_AFTER1=$(en_au_datum "$EN_BIDDER1" 150)
EN_DATUM_AFTER2=$(en_au_datum "$EN_BIDDER2" 200)
EN_OUT_AFTER1=$(en_au_out "$EN_DATUM_AFTER1" 150)
EN_OUT_AFTER2=$(en_au_out "$EN_DATUM_AFTER2" 200)
EN_REFUND=$(en_user_out "$EN_BIDDER1_ADDR" 150)
EN_WIN=$(en_user_out "$EN_BIDDER1_ADDR" 0 1)
EN_PAY_SELLER=$(en_user_out "$EN_SELLER_ADDR" 150)
EN_SELLER_BACK=$(en_user_out "$EN_SELLER_ADDR" 0 1)

run_test "valid: BID #1 (first bid 150)" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_FRESH]" "List [$EN_OUT_AFTER1]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER1}, I 150]" "$EN_DATUM_FRESH")" true
run_test "valid: BID #2 (200 over 150, refunds bidder1)" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_OUT_AFTER2, $EN_REFUND]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER2}, I 200]" "$EN_DATUM_HAS_BID")" true
run_test "valid: CLOSE-WITH-WINNER" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_WIN, $EN_PAY_SELLER]" "List []" "$EN_VR_AFTER")" "Constr 0 [I 1, B #${EN_NULL}, I 0]" "$EN_DATUM_HAS_BID")" true
run_test "valid: CLOSE-NO-BIDS (seller signs)" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_FRESH]" "List [$EN_SELLER_BACK]" "List [B #${EN_SELLER}]" "$EN_VR_AFTER")" "Constr 0 [I 2, B #${EN_NULL}, I 0]" "$EN_DATUM_FRESH")" true
run_test "invalid: BID after deadline" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_FRESH]" "List [$EN_OUT_AFTER1]" "List []" "$EN_VR_AFTER")" "Constr 0 [I 0, B #${EN_BIDDER1}, I 150]" "$EN_DATUM_FRESH")" false
EN_OUT_LOW=$(en_au_out "$(en_au_datum "$EN_BIDDER1" 50)" 50)
run_test "invalid: BID below reserve" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_FRESH]" "List [$EN_OUT_LOW]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER1}, I 50]" "$EN_DATUM_FRESH")" false
EN_HIGH200=$(en_au_datum "$EN_BIDDER1" 200)
EN_IN_HIGH=$(en_au_in "$EN_HIGH200" 200)
EN_TIE=$(en_au_datum "$EN_BIDDER2" 200)
EN_OUT_TIE=$(en_au_out "$EN_TIE" 200)
EN_REFUND200=$(en_user_out "$EN_BIDDER1_ADDR" 200)
run_test "invalid: BID equal to current high" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_HIGH]" "List [$EN_OUT_TIE, $EN_REFUND200]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER2}, I 200]" "$EN_HIGH200")" false
run_test "invalid: BID without refund chain" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_OUT_AFTER2]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER2}, I 200]" "$EN_DATUM_HAS_BID")" false
EN_SIPHON="Constr 0 [$EN_SCRIPT_ADDR, Map [(B #, Map [(B #, I 150)])], Constr 2 [${EN_DATUM_AFTER1}], Constr 1 []]"
run_test "invalid: asset siphoned from auction UTxO" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_FRESH]" "List [$EN_SIPHON]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 0, B #${EN_BIDDER1}, I 150]" "$EN_DATUM_FRESH")" false
run_test "invalid: CLOSE-NO-BIDS when bids exist" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_SELLER_BACK]" "List [B #${EN_SELLER}]" "$EN_VR_AFTER")" "Constr 0 [I 2, B #${EN_NULL}, I 0]" "$EN_DATUM_HAS_BID")" false
run_test "invalid: CLOSE-WIN before deadline" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_WIN, $EN_PAY_SELLER]" "List []" "$EN_VR_BEFORE")" "Constr 0 [I 1, B #${EN_NULL}, I 0]" "$EN_DATUM_HAS_BID")" false
EN_SELLER_UNDER=$(en_user_out "$EN_SELLER_ADDR" 100)
run_test "invalid: CLOSE-WIN seller underpaid" "examples/complex/auction_english.uplc" \
  "$(en_ctx "$(en_ti "List [$EN_IN_BID]" "List [$EN_WIN, $EN_SELLER_UNDER]" "List []" "$EN_VR_AFTER")" "Constr 0 [I 1, B #${EN_NULL}, I 0]" "$EN_DATUM_HAS_BID")" false

# --- Test 113: complex/auction_dutch (descending-price auction) ---
echo ""
echo "113. complex/auction_dutch (Dutch auction linear price decay)"
dev_run dune exec --no-build cabol -- compile examples/complex/auction_dutch.cabol -o examples/complex/auction_dutch.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
DT_HASH="abababababababababababababababababababababababababcdef01"
DT_SELLER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
DT_BUYER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
DT_POL_X="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
DT_NAME_X="5848"
DT_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${DT_HASH}], Constr 1 []]"
DT_SELLER_ADDR="Constr 0 [Constr 0 [B #${DT_SELLER}], Constr 1 []]"
DT_BUYER_ADDR="Constr 0 [Constr 0 [B #${DT_BUYER}], Constr 1 []]"
DT_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
DT_DATUM="Constr 0 [B #${DT_SELLER}, B #${DT_POL_X}, B #${DT_NAME_X}, I 1, I 1000, I 2000, I 1000, I 200]"
DT_IN="Constr 0 [$DT_REF, Constr 0 [$DT_SCRIPT_ADDR, Map [(B #${DT_POL_X}, Map [(B #${DT_NAME_X}, I 1)])], Constr 2 [${DT_DATUM}], Constr 1 []]]"
dt_user_out () { local addr="$1"; local lov="$2"; local q="${3:-0}"; if [ "$q" = "0" ]; then echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; else echo "Constr 0 [$addr, Map [(B #${DT_POL_X}, Map [(B #${DT_NAME_X}, I ${q})]), (B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; fi; }
dt_ti () { echo "Constr 0 [List [$DT_IN], List [], ${1}, I 0, Map [], List [], Map [], ${3}, ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
dt_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$DT_REF, Constr 0 [$DT_DATUM]]]))"; }
DT_VR_START="Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 1 [I 1010], Constr 1 []]]"
DT_VR_MID="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 1510], Constr 1 []]]"
DT_VR_END="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 1 [I 2010], Constr 1 []]]"
DT_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
DT_VR_PRE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 510], Constr 1 []]]"
DT_BUYER_OUT=$(dt_user_out "$DT_BUYER_ADDR" 0 1)
DT_SELLER_BACK=$(dt_user_out "$DT_SELLER_ADDR" 0 1)

run_test "valid: BUY at NOW=1000 paying 1000" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 1000)]" "List []" "$DT_VR_START")" "Constr 0 [I 0, B #${DT_BUYER}, I 1000]")" true
run_test "valid: BUY at NOW=1500 paying 600" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 600)]" "List []" "$DT_VR_MID")" "Constr 0 [I 0, B #${DT_BUYER}, I 600]")" true
run_test "valid: BUY at NOW=2000 paying 200" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 200)]" "List []" "$DT_VR_END")" "Constr 0 [I 0, B #${DT_BUYER}, I 200]")" true
run_test "valid: CANCEL after END-TIME" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_SELLER_BACK]" "List [B #${DT_SELLER}]" "$DT_VR_AFTER")" "Constr 0 [I 1, B #00, I 0]")" true
run_test "invalid: BUY before START" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 1000)]" "List []" "$DT_VR_PRE")" "Constr 0 [I 0, B #${DT_BUYER}, I 1000]")" false
run_test "invalid: BUY underpaying current decayed price" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 500)]" "List []" "$DT_VR_MID")" "Constr 0 [I 0, B #${DT_BUYER}, I 500]")" false
run_test "invalid: CANCEL before END" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_SELLER_BACK]" "List [B #${DT_SELLER}]" "$DT_VR_MID")" "Constr 0 [I 1, B #00, I 0]")" false
run_test "invalid: CANCEL without seller sig" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_SELLER_BACK]" "List []" "$DT_VR_AFTER")" "Constr 0 [I 1, B #00, I 0]")" false
run_test "invalid: BUY but seller underpaid" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$DT_BUYER_OUT, $(dt_user_out "$DT_SELLER_ADDR" 100)]" "List []" "$DT_VR_MID")" "Constr 0 [I 0, B #${DT_BUYER}, I 600]")" false
run_test "invalid: BUY but buyer received no asset" "examples/complex/auction_dutch.uplc" \
  "$(dt_ctx "$(dt_ti "List [$(dt_user_out "$DT_BUYER_ADDR" 0), $(dt_user_out "$DT_SELLER_ADDR" 600)]" "List []" "$DT_VR_MID")" "Constr 0 [I 0, B #${DT_BUYER}, I 600]")" false

# --- Test 114: complex/djed_pool (algorithmic stablecoin) ---
echo ""
echo "114. complex/djed_pool (DJED-style algorithmic stablecoin)"
dev_run dune exec --no-build cabol -- compile examples/complex/djed_pool.cabol -o examples/complex/djed_pool.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
DJ_HASH="abababababababababababababababababababababababababcdeffe"
DJ_POL_SC="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
DJ_NAME_SC="5343"
DJ_POL_RC="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
DJ_NAME_RC="5243"
DJ_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${DJ_HASH}], Constr 1 []]"
DJ_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
dj_datum () { echo "Constr 0 [B #${DJ_POL_SC}, B #${DJ_NAME_SC}, B #${DJ_POL_RC}, B #${DJ_NAME_RC}, I 2000000, I ${1}, I ${2}, I ${3}, I 40000, I 80000]"; }
DJ_DATUM_INIT=$(dj_datum 1000000000 100 100)
DJ_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
dj_in () { echo "Constr 0 [$DJ_REF, Constr 0 [$DJ_SCRIPT_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]]"; }
dj_out () { local addr="${3:-$DJ_SCRIPT_ADDR}"; echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
dj_ti () { echo "Constr 0 [${1}, List [], ${2}, I 0, ${3}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
dj_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$DJ_REF, Constr 0 [$DJ_DATUM_INIT]]]))"; }
DJ_IN_INIT=$(dj_in "$DJ_DATUM_INIT" 1000000000)
DJ_OUT_MINT_SC=$(dj_out "$(dj_datum 1020000000 110 100)" 1020000000)
DJ_OUT_BURN_SC=$(dj_out "$(dj_datum 900000000 50 100)" 900000000)
DJ_OUT_MINT_RC=$(dj_out "$(dj_datum 1080000000 100 110)" 1080000000)
DJ_OUT_BURN_RC=$(dj_out "$(dj_datum 920000000 100 90)" 920000000)
DJ_MINT_SC10="Map [(B #${DJ_POL_SC}, Map [(B #${DJ_NAME_SC}, I 10)])]"
DJ_MINT_SC_NEG50="Map [(B #${DJ_POL_SC}, Map [(B #${DJ_NAME_SC}, I -50)])]"
DJ_MINT_RC10="Map [(B #${DJ_POL_RC}, Map [(B #${DJ_NAME_RC}, I 10)])]"
DJ_MINT_RC_NEG10="Map [(B #${DJ_POL_RC}, Map [(B #${DJ_NAME_RC}, I -10)])]"

run_test "valid: MINT-SC 10 SC (ratio 500%→464%)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_MINT_SC]" "$DJ_MINT_SC10")" "Constr 0 [I 0, I 10, I 20000000]")" true
run_test "valid: BURN-SC 50 SC (ratio rises)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_BURN_SC]" "$DJ_MINT_SC_NEG50")" "Constr 0 [I 1, I 50, I 100000000]")" true
run_test "valid: MINT-RC 10 RC (equity-share priced)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_MINT_RC]" "$DJ_MINT_RC10")" "Constr 0 [I 2, I 10, I 80000000]")" true
run_test "valid: BURN-RC 10 RC (proportional withdraw)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_BURN_RC]" "$DJ_MINT_RC_NEG10")" "Constr 0 [I 3, I 10, I 80000000]")" true
DJ_OUT_BREACH=$(dj_out "$(dj_datum 1200000000 200 100)" 1200000000)
DJ_MINT_SC100="Map [(B #${DJ_POL_SC}, Map [(B #${DJ_NAME_SC}, I 100)])]"
run_test "invalid: MINT-SC 100 would breach MIN ratio" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_BREACH]" "$DJ_MINT_SC100")" "Constr 0 [I 0, I 100, I 200000000]")" false
DJ_OUT_MIS=$(dj_out "$(dj_datum 1019000000 110 100)" 1019000000)
run_test "invalid: MINT-SC lovelace mismatch (off by 1M)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_MIS]" "$DJ_MINT_SC10")" "Constr 0 [I 0, I 10, I 19000000]")" false
DJ_OUT_RC_BAD=$(dj_out "$(dj_datum 360000000 100 20)" 360000000)
DJ_MINT_RC_NEG80="Map [(B #${DJ_POL_RC}, Map [(B #${DJ_NAME_RC}, I -80)])]"
run_test "invalid: BURN-RC 80 would breach MIN ratio" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_RC_BAD]" "$DJ_MINT_RC_NEG80")" "Constr 0 [I 3, I 80, I 640000000]")" false
DJ_OUT_RC_MIS=$(dj_out "$(dj_datum 1079000000 100 110)" 1079000000)
run_test "invalid: MINT-RC price mismatch (cross-mult fails)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_RC_MIS]" "$DJ_MINT_RC10")" "Constr 0 [I 2, I 10, I 79000000]")" false
DJ_OUT_HIJACK=$(dj_out "$(dj_datum 1020000000 110 100)" 1020000000 "$DJ_USER_ADDR")
run_test "invalid: MINT-SC pool output redirected" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_HIJACK]" "$DJ_MINT_SC10")" "Constr 0 [I 0, I 10, I 20000000]")" false
DJ_MINT_GHOST="Map [(B #${DJ_POL_SC}, Map [(B #${DJ_NAME_SC}, I 10)]), (B #${DJ_POL_RC}, Map [(B #${DJ_NAME_RC}, I 5)])]"
run_test "invalid: MINT-SC ghost RC mint" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_MINT_SC]" "$DJ_MINT_GHOST")" "Constr 0 [I 0, I 10, I 20000000]")" false
DJ_OUT_OVER=$(dj_out "$(dj_datum 600000000 -100 100)" 600000000)
DJ_MINT_SC_NEG200="Map [(B #${DJ_POL_SC}, Map [(B #${DJ_NAME_SC}, I -200)])]"
run_test "invalid: BURN-SC exceeds supply (200 > 100)" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_OVER]" "$DJ_MINT_SC_NEG200")" "Constr 0 [I 1, I 200, I 400000000]")" false
DJ_OUT_RC_HUGE=$(dj_out "$(dj_datum 9000000000 100 1100)" 9000000000)
DJ_MINT_RC1000="Map [(B #${DJ_POL_RC}, Map [(B #${DJ_NAME_RC}, I 1000)])]"
run_test "invalid: MINT-RC 1000 breaches MAX ratio" "examples/complex/djed_pool.uplc" \
  "$(dj_ctx "$(dj_ti "List [$DJ_IN_INIT]" "List [$DJ_OUT_RC_HUGE]" "$DJ_MINT_RC1000")" "Constr 0 [I 2, I 1000, I 8000000000]")" false

# --- Test 115: complex/nft_marketplace (JPG-style NFT listing) ---
echo ""
echo "115. complex/nft_marketplace (NFT listing + royalty + market fee)"
dev_run dune exec --no-build cabol -- compile examples/complex/nft_marketplace.cabol -o examples/complex/nft_marketplace.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
NM_HASH="abababababababababababababababababababababababcafe1111"
NM_SELLER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
NM_ROYALTY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
NM_MARKET="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
NM_BUYER="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
NM_POL_X="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
NM_NAME_X="4e46"
NM_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${NM_HASH}], Constr 1 []]"
NM_SELLER_ADDR="Constr 0 [Constr 0 [B #${NM_SELLER}], Constr 1 []]"
NM_ROYALTY_ADDR="Constr 0 [Constr 0 [B #${NM_ROYALTY}], Constr 1 []]"
NM_MARKET_ADDR="Constr 0 [Constr 0 [B #${NM_MARKET}], Constr 1 []]"
NM_BUYER_ADDR="Constr 0 [Constr 0 [B #${NM_BUYER}], Constr 1 []]"
NM_DATUM="Constr 0 [B #${NM_SELLER}, B #${NM_POL_X}, B #${NM_NAME_X}, I 10000, B #${NM_ROYALTY}, I 500, B #${NM_MARKET}, I 200]"
NM_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
NM_IN="Constr 0 [$NM_REF, Constr 0 [$NM_SCRIPT_ADDR, Map [(B #${NM_POL_X}, Map [(B #${NM_NAME_X}, I 1)])], Constr 2 [${NM_DATUM}], Constr 1 []]]"
nm_user_out () { local addr="$1"; local lov="$2"; local q="${3:-0}"; if [ "$q" = "0" ]; then echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; else echo "Constr 0 [$addr, Map [(B #${NM_POL_X}, Map [(B #${NM_NAME_X}, I ${q})]), (B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; fi; }
nm_ti () { echo "Constr 0 [List [$NM_IN], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
nm_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$NM_REF, Constr 0 [$NM_DATUM]]]))"; }
NM_SELLER_OUT=$(nm_user_out "$NM_SELLER_ADDR" 9300)
NM_ROYALTY_OUT=$(nm_user_out "$NM_ROYALTY_ADDR" 500)
NM_MARKET_OUT=$(nm_user_out "$NM_MARKET_ADDR" 200)
NM_BUYER_OUT=$(nm_user_out "$NM_BUYER_ADDR" 0 1)
NM_ASSET_BACK=$(nm_user_out "$NM_SELLER_ADDR" 0 1)
NM_DATUM_NEW="Constr 0 [B #${NM_SELLER}, B #${NM_POL_X}, B #${NM_NAME_X}, I 8000, B #${NM_ROYALTY}, I 500, B #${NM_MARKET}, I 200]"
NM_LIST_OUT="Constr 0 [$NM_SCRIPT_ADDR, Map [(B #${NM_POL_X}, Map [(B #${NM_NAME_X}, I 1)])], Constr 2 [${NM_DATUM_NEW}], Constr 1 []]"

run_test "valid: BUY (9300 seller + 500 royalty + 200 market)" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_SELLER_OUT, $NM_ROYALTY_OUT, $NM_MARKET_OUT, $NM_BUYER_OUT]" "List []")" "Constr 0 [I 0, I 0]")" true
run_test "valid: CANCEL (seller reclaims asset)" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_ASSET_BACK]" "List [B #${NM_SELLER}]")" "Constr 0 [I 1, I 0]")" true
run_test "valid: UPDATE price 10000→8000" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_LIST_OUT]" "List [B #${NM_SELLER}]")" "Constr 0 [I 2, I 8000]")" true
NM_SELLER_LOW=$(nm_user_out "$NM_SELLER_ADDR" 8000)
run_test "invalid: BUY seller underpaid (8000 < 9300)" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_SELLER_LOW, $NM_ROYALTY_OUT, $NM_MARKET_OUT, $NM_BUYER_OUT]" "List []")" "Constr 0 [I 0, I 0]")" false
run_test "invalid: BUY royalty recipient unpaid" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_SELLER_OUT, $NM_MARKET_OUT, $NM_BUYER_OUT]" "List []")" "Constr 0 [I 0, I 0]")" false
run_test "invalid: BUY marketplace fee unpaid" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_SELLER_OUT, $NM_ROYALTY_OUT, $NM_BUYER_OUT]" "List []")" "Constr 0 [I 0, I 0]")" false
run_test "invalid: CANCEL without seller sig" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_ASSET_BACK]" "List []")" "Constr 0 [I 1, I 0]")" false
run_test "invalid: UPDATE without seller sig" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_LIST_OUT]" "List []")" "Constr 0 [I 2, I 8000]")" false
NM_NO_ASSET="Constr 0 [$NM_SCRIPT_ADDR, Map [(B #, Map [(B #, I 1)])], Constr 2 [${NM_DATUM_NEW}], Constr 1 []]"
run_test "invalid: UPDATE strips asset from listing" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_NO_ASSET]" "List [B #${NM_SELLER}]")" "Constr 0 [I 2, I 8000]")" false
NM_DATUM_TAMPER="Constr 0 [B #${NM_SELLER}, B #${NM_POL_X}, B #${NM_NAME_X}, I 8000, B #${NM_ROYALTY}, I 100, B #${NM_MARKET}, I 200]"
NM_LIST_TAMPER="Constr 0 [$NM_SCRIPT_ADDR, Map [(B #${NM_POL_X}, Map [(B #${NM_NAME_X}, I 1)])], Constr 2 [${NM_DATUM_TAMPER}], Constr 1 []]"
run_test "invalid: UPDATE tampers royalty BPS (500→100)" "examples/complex/nft_marketplace.uplc" \
  "$(nm_ctx "$(nm_ti "List [$NM_LIST_TAMPER]" "List [B #${NM_SELLER}]")" "Constr 0 [I 2, I 8000]")" false

# --- Test 116: complex/name_registry (ENS-style name registry) ---
echo ""
echo "116. complex/name_registry (ENS-style name registry)"
dev_run dune exec --no-build cabol -- compile examples/complex/name_registry.cabol -o examples/complex/name_registry.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
NR_HASH="abababababababababababababababababababababcafe11111111"
NR_OWNER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
NR_NEW_OWNER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
NR_RESOLVED="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
NR_NEW_RESOLVED="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
NR_AUTH="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
NR_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
NR_NAME="616c696365313233"   # "alice123"
NR_ONE_YEAR=31536000
NR_EXPIRY=10000
NR_NEW_EXPIRY=$((NR_EXPIRY + NR_ONE_YEAR))
NR_RECLAIM_EXPIRY=$((20000 + NR_ONE_YEAR))
NR_TAMPER_EXPIRY=$((NR_NEW_EXPIRY + 100000))
NR_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${NR_HASH}], Constr 1 []]"
NR_AUTH_ADDR="Constr 0 [Constr 0 [B #${NR_AUTH}], Constr 1 []]"
nr_datum () { echo "Constr 0 [B #${NR_NAME}, B #${1}, I ${2}, B #${3}, B #${NR_AUTH}, I 1000000, I ${NR_ONE_YEAR}]"; }
NR_DATUM=$(nr_datum "$NR_OWNER" "$NR_EXPIRY" "$NR_RESOLVED")
NR_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
NR_IN="Constr 0 [$NR_REF, Constr 0 [$NR_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${NR_DATUM}], Constr 1 []]]"
nr_out () { local d="$1"; echo "Constr 0 [$NR_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${d}], Constr 1 []]"; }
nr_pay () { local addr="$1"; local lov="$2"; echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${lov})])], Constr 0 [], Constr 1 []]"; }
nr_ti () { echo "Constr 0 [List [$NR_IN], List [], ${1}, I 0, Map [], List [], Map [], ${3}, ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
nr_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$NR_REF, Constr 0 [$NR_DATUM]]]))"; }
NR_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 5000], Constr 1 []], Constr 0 [Constr 1 [I 5500], Constr 1 []]]"
NR_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 20000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
NR_FEE=$(nr_pay "$NR_AUTH_ADDR" 1000000)
NR_FEE_LOW=$(nr_pay "$NR_AUTH_ADDR" 500000)
DATUM_RENEW=$(nr_datum "$NR_OWNER" "$NR_NEW_EXPIRY" "$NR_RESOLVED")
DATUM_XFER=$(nr_datum "$NR_NEW_OWNER" "$NR_EXPIRY" "$NR_NEW_RESOLVED")
DATUM_UPD=$(nr_datum "$NR_OWNER" "$NR_EXPIRY" "$NR_NEW_RESOLVED")
DATUM_RECLAIM=$(nr_datum "$NR_NEW_OWNER" "$NR_RECLAIM_EXPIRY" "$NR_NEW_RESOLVED")
DATUM_RENEW_BAD=$(nr_datum "$NR_OWNER" "$NR_TAMPER_EXPIRY" "$NR_RESOLVED")
DATUM_XFER_TAMPER=$(nr_datum "$NR_NEW_OWNER" "$NR_TAMPER_EXPIRY" "$NR_NEW_RESOLVED")

run_test "valid: RENEW (anyone pays annual fee)" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RENEW"), $NR_FEE]" "List []" "$NR_VR_BEFORE")" "Constr 0 [I 0, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" true
run_test "valid: TRANSFER (owner → new-owner)" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_XFER")]" "List [B #${NR_OWNER}]" "$NR_VR_BEFORE")" "Constr 0 [I 1, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" true
run_test "valid: UPDATE-RESOLVED (owner repoints)" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_UPD")]" "List [B #${NR_OWNER}]" "$NR_VR_BEFORE")" "Constr 0 [I 2, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" true
run_test "valid: RECLAIM after expiry (new owner pays fee)" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RECLAIM"), $NR_FEE]" "List []" "$NR_VR_AFTER")" "Constr 0 [I 3, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" true
run_test "invalid: RENEW after expiry (use RECLAIM)" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RENEW"), $NR_FEE]" "List []" "$NR_VR_AFTER")" "Constr 0 [I 0, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: RENEW fee underpaid" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RENEW"), $NR_FEE_LOW]" "List []" "$NR_VR_BEFORE")" "Constr 0 [I 0, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: TRANSFER without owner sig" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_XFER")]" "List []" "$NR_VR_BEFORE")" "Constr 0 [I 1, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: TRANSFER signed by stranger" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_XFER")]" "List [B #${NR_OTHER}]" "$NR_VR_BEFORE")" "Constr 0 [I 1, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: RECLAIM before expiry" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RECLAIM"), $NR_FEE]" "List []" "$NR_VR_BEFORE")" "Constr 0 [I 3, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: RENEW datum claims excessive extension" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RENEW_BAD"), $NR_FEE]" "List []" "$NR_VR_BEFORE")" "Constr 0 [I 0, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: TRANSFER tampers EXPIRY" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_XFER_TAMPER")]" "List [B #${NR_OWNER}]" "$NR_VR_BEFORE")" "Constr 0 [I 1, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false
run_test "invalid: RECLAIM without fee paid" "examples/complex/name_registry.uplc" \
  "$(nr_ctx "$(nr_ti "List [$(nr_out "$DATUM_RECLAIM")]" "List []" "$NR_VR_AFTER")" "Constr 0 [I 3, B #${NR_NEW_OWNER}, B #${NR_NEW_RESOLVED}]")" false

# --- Test 117: complex/lending_position (oracle ref-input + accrual) ---
#
# First contract exercising the new
# `read-reference-input-datum-field-int` primitive. Per-borrower
# lending position with simple-interest accrual + oracle-priced
# health check + partial liquidation.
echo ""
echo "117. complex/lending_position (Morpho-style oracle-priced CDP)"
dev_run dune exec --no-build cabol -- compile examples/complex/lending_position.cabol -o examples/complex/lending_position.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
LP_HASH="abababababababababababababababababababababcafe22222222"
LP_ORACLE_HASH="0123456789abcdef0123456789abcdef0123456789abcdef01234567"
LP_BORROWER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
LP_AUTHORITY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
LP_LIQUIDATOR="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
LP_POL="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
LP_NAME="5742"
LP_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${LP_HASH}], Constr 1 []]"
LP_ORACLE_ADDR="Constr 0 [Constr 1 [B #${LP_ORACLE_HASH}], Constr 1 []]"
LP_AUTHORITY_ADDR="Constr 0 [Constr 0 [B #${LP_AUTHORITY}], Constr 1 []]"
LP_LIQUIDATOR_ADDR="Constr 0 [Constr 0 [B #${LP_LIQUIDATOR}], Constr 1 []]"
lp_datum () { echo "Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I ${1}, I ${2}, I ${3}, I 1000, I 7500, I 500]"; }
LP_DATUM=$(lp_datum 100 5000 0)
LP_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
LP_IN="Constr 0 [$LP_REF, Constr 0 [$LP_SCRIPT_ADDR, Map [(B #${LP_POL}, Map [(B #${LP_NAME}, I 100)])], Constr 2 [${LP_DATUM}], Constr 1 []]]"
LP_ORACLE_REF="Constr 0 [B #deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef, I 0]"
lp_oracle_in () { local p="$1"; echo "Constr 0 [$LP_ORACLE_REF, Constr 0 [$LP_ORACLE_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [Constr 0 [I ${p}]], Constr 1 []]]"; }
lp_out () { local d="$1"; local c="$2"; echo "Constr 0 [$LP_SCRIPT_ADDR, Map [(B #${LP_POL}, Map [(B #${LP_NAME}, I ${c})])], Constr 2 [${d}], Constr 1 []]"; }
lp_pay_lov () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
lp_pay_coll () { local addr="$1"; local q="$2"; echo "Constr 0 [$addr, Map [(B #${LP_POL}, Map [(B #${LP_NAME}, I ${q})])], Constr 0 [], Constr 1 []]"; }
lp_ti () { echo "Constr 0 [List [$LP_IN], ${2}, ${1}, I 0, Map [], List [], Map [], ${4}, ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lp_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$LP_REF, Constr 0 [$LP_DATUM]]]))"; }
LP_VR="Constr 0 [Constr 0 [Constr 1 [I 10000000], Constr 1 []], Constr 0 [Constr 1 [I 10001000], Constr 1 []]]"
LP_ORACLE_100=$(lp_oracle_in 100)
LP_ORACLE_5=$(lp_oracle_in 5)
LP_ORACLE_0=$(lp_oracle_in 0)

LP_DATUM_ADD="Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I 120, I 5158, I 10000000, I 1000, I 7500, I 500]"
LP_OUT_ADD=$(lp_out "$LP_DATUM_ADD" 120)
LP_DATUM_REPAY="Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I 100, I 4158, I 10000000, I 1000, I 7500, I 500]"
LP_OUT_REPAY=$(lp_out "$LP_DATUM_REPAY" 100)
LP_REPAY_PAY=$(lp_pay_lov "$LP_AUTHORITY_ADDR" 1000)
LP_DATUM_LIQ="Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I 16, I 4758, I 10000000, I 1000, I 7500, I 500]"
LP_OUT_LIQ=$(lp_out "$LP_DATUM_LIQ" 16)
LP_LIQ_AUTH=$(lp_pay_lov "$LP_AUTHORITY_ADDR" 400)
LP_LIQ_RECV=$(lp_pay_coll "$LP_LIQUIDATOR_ADDR" 84)

run_test "valid: ADD-COLLATERAL +20 (oracle ref-input read OK)" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_ADD]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 0, I 20, B #${LP_LIQUIDATOR}]")" true
run_test "valid: REPAY 1000 lovelace to authority" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_REPAY, $LP_REPAY_PAY]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 1, I 1000, B #${LP_LIQUIDATOR}]")" true
run_test "valid: LIQUIDATE 400 when price drops, unhealthy" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_LIQ, $LP_LIQ_AUTH, $LP_LIQ_RECV]" "List [$LP_ORACLE_5]" "List []" "$LP_VR")" "Constr 0 [I 2, I 400, B #${LP_LIQUIDATOR}]")" true
run_test "invalid: LIQUIDATE while position still healthy" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_LIQ, $LP_LIQ_AUTH, $LP_LIQ_RECV]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 2, I 400, B #${LP_LIQUIDATOR}]")" false
run_test "invalid: REPAY without paying authority" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_REPAY]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 1, I 1000, B #${LP_LIQUIDATOR}]")" false
run_test "invalid: REPAY exceeds accrued debt" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_REPAY, $LP_REPAY_PAY]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 1, I 100000, B #${LP_LIQUIDATOR}]")" false
LP_DATUM_ADD_TAMPER="Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I 200, I 5158, I 10000000, I 1000, I 7500, I 500]"
LP_OUT_ADD_TAMPER=$(lp_out "$LP_DATUM_ADD_TAMPER" 200)
run_test "invalid: ADD-COLLATERAL but datum claims excess (200 vs 120)" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_ADD_TAMPER]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 0, I 20, B #${LP_LIQUIDATOR}]")" false
run_test "invalid: oracle reports price=0" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_ADD]" "List [$LP_ORACLE_0]" "List []" "$LP_VR")" "Constr 0 [I 0, I 20, B #${LP_LIQUIDATOR}]")" false
run_test "invalid: no oracle reference input present" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_ADD]" "List []" "List []" "$LP_VR")" "Constr 0 [I 0, I 20, B #${LP_LIQUIDATOR}]")" false
run_test "invalid: LIQUIDATE but liquidator unpaid" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_LIQ, $LP_LIQ_AUTH]" "List [$LP_ORACLE_5]" "List []" "$LP_VR")" "Constr 0 [I 2, I 400, B #${LP_LIQUIDATOR}]")" false
LP_DATUM_ADD_ZERO="Constr 0 [B #${LP_BORROWER}, B #${LP_POL}, B #${LP_NAME}, B #${LP_AUTHORITY}, I 100, I 5158, I 10000000, I 1000, I 7500, I 500]"
LP_OUT_ADD_ZERO=$(lp_out "$LP_DATUM_ADD_ZERO" 100)
run_test "invalid: ADD-COLLATERAL with DELTA=0" "examples/complex/lending_position.uplc" \
  "$(lp_ctx "$(lp_ti "List [$LP_OUT_ADD_ZERO]" "List [$LP_ORACLE_100]" "List []" "$LP_VR")" "Constr 0 [I 0, I 0, B #${LP_LIQUIDATOR}]")" false

# --- Test 118: complex/prediction_market (CTF binary outcome) ---
echo ""
echo "118. complex/prediction_market (binary outcome CTF + oracle resolution)"
dev_run dune exec --no-build cabol -- compile examples/complex/prediction_market.cabol -o examples/complex/prediction_market.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PM_HASH="abababababababababababababababababababababcafe33333333"
PM_ORACLE_HASH="0123456789abcdef0123456789abcdef0123456789abcdef01234567"
PM_OUTCOME_POL="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
PM_YES_NAME="5945"
PM_NO_NAME="4e4f"
PM_USER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
PM_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${PM_HASH}], Constr 1 []]"
PM_ORACLE_ADDR="Constr 0 [Constr 1 [B #${PM_ORACLE_HASH}], Constr 1 []]"
PM_USER_ADDR="Constr 0 [Constr 0 [B #${PM_USER}], Constr 1 []]"
pm_datum () { echo "Constr 0 [B #${PM_OUTCOME_POL}, B #${PM_YES_NAME}, B #${PM_NO_NAME}, I ${1}, I ${2}, I ${3}, I 5000, I 100, I ${4}]"; }
PM_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
pm_out () { echo "Constr 0 [$PM_SCRIPT_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
pm_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
PM_ORACLE_REF="Constr 0 [B #deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef, I 0]"
pm_oracle () { echo "Constr 0 [$PM_ORACLE_REF, Constr 0 [$PM_ORACLE_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [Constr 0 [I ${1}]], Constr 1 []]]"; }
pm_run () {
  local d="$1"; local outs="$2"; local refs="$3"; local mint="$4"; local vr="$5"; local r="$6"
  local input="Constr 0 [$PM_REF, Constr 0 [$PM_SCRIPT_ADDR, Map [(B #, Map [(B #, I 1000)])], Constr 2 [${d}], Constr 1 []]]"
  local ti="Constr 0 [List [$input], ${refs}, ${outs}, I 0, ${mint}, List [], Map [], ${vr}, List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [${ti}, ${r}, Constr 1 [$PM_REF, Constr 0 [$d]]]))"
}
PM_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 100], Constr 1 []], Constr 0 [Constr 1 [I 200], Constr 1 []]]"
PM_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 6000], Constr 1 []], Constr 0 [Constr 1 [I 7000], Constr 1 []]]"
PM_DATUM_INIT=$(pm_datum 1000 1000 1000 0)
PM_DATUM_YES=$(pm_datum 1000 1000 1000 1)
PM_DATUM_NO=$(pm_datum 1000 1000 1000 2)
PM_ORACLE_HIGH=$(pm_oracle 150)
PM_ORACLE_LOW=$(pm_oracle 50)
PM_MINT_SPLIT500="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I 500), (B #${PM_NO_NAME}, I 500)])]"
PM_MINT_MERGE300="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I -300), (B #${PM_NO_NAME}, I -300)])]"
PM_MINT_REDEEM_YES="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I -200), (B #${PM_NO_NAME}, I 0)])]"
PM_MINT_REDEEM_NO="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I 0), (B #${PM_NO_NAME}, I -200)])]"
PM_OUT_SPLIT=$(pm_out "$(pm_datum 1500 1500 1500 0)" 1500)
PM_OUT_MERGE=$(pm_out "$(pm_datum 700 700 700 0)" 700)
PM_OUT_RES_YES=$(pm_out "$PM_DATUM_YES" 1000)
PM_OUT_RES_NO=$(pm_out "$PM_DATUM_NO" 1000)
PM_OUT_REDEEM_YES=$(pm_out "$(pm_datum 800 800 1000 1)" 800)
PM_OUT_REDEEM_NO=$(pm_out "$(pm_datum 800 1000 800 2)" 800)
PM_PAY200=$(pm_pay "$PM_USER_ADDR" 200)
PM_PAY300=$(pm_pay "$PM_USER_ADDR" 300)

run_test "valid: SPLIT 500 (mint 500 YES + 500 NO)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_SPLIT]" "List []" "$PM_MINT_SPLIT500" "$PM_VR_BEFORE" "Constr 0 [I 0, I 500]")" true
run_test "valid: MERGE 300 (burn 300 each, claim 300 lovelace)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_MERGE, $PM_PAY300]" "List []" "$PM_MINT_MERGE300" "$PM_VR_BEFORE" "Constr 0 [I 1, I 300]")" true
run_test "valid: RESOLVE (oracle 150 ≥ 100 → YES wins)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_RES_YES]" "List [$PM_ORACLE_HIGH]" "Map []" "$PM_VR_AFTER" "Constr 0 [I 2, I 0]")" true
run_test "valid: RESOLVE (oracle 50 < 100 → NO wins)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_RES_NO]" "List [$PM_ORACLE_LOW]" "Map []" "$PM_VR_AFTER" "Constr 0 [I 2, I 0]")" true
run_test "valid: REDEEM-YES 200 after YES wins" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_YES" "List [$PM_OUT_REDEEM_YES, $PM_PAY200]" "List []" "$PM_MINT_REDEEM_YES" "$PM_VR_AFTER" "Constr 0 [I 3, I 200]")" true
run_test "valid: REDEEM-NO 200 after NO wins" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_NO" "List [$PM_OUT_REDEEM_NO, $PM_PAY200]" "List []" "$PM_MINT_REDEEM_NO" "$PM_VR_AFTER" "Constr 0 [I 4, I 200]")" true
PM_OUT_SPLIT_BAD=$(pm_out "$(pm_datum 1500 1500 1500 1)" 1500)
run_test "invalid: SPLIT after market resolved" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_YES" "List [$PM_OUT_SPLIT_BAD]" "List []" "$PM_MINT_SPLIT500" "$PM_VR_BEFORE" "Constr 0 [I 0, I 500]")" false
PM_OUT_OVER=$(pm_out "$(pm_datum -1000 -1000 -1000 0)" -1000)
PM_MINT_OVER="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I -2000), (B #${PM_NO_NAME}, I -2000)])]"
run_test "invalid: MERGE 2000 exceeds supply 1000" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_OVER]" "List []" "$PM_MINT_OVER" "$PM_VR_BEFORE" "Constr 0 [I 1, I 2000]")" false
run_test "invalid: RESOLVE before resolution time" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_RES_YES]" "List [$PM_ORACLE_HIGH]" "Map []" "$PM_VR_BEFORE" "Constr 0 [I 2, I 0]")" false
run_test "invalid: RESOLVE when already resolved" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_YES" "List [$PM_OUT_RES_YES]" "List [$PM_ORACLE_HIGH]" "Map []" "$PM_VR_AFTER" "Constr 0 [I 2, I 0]")" false
run_test "invalid: RESOLVE without oracle reference input" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_RES_YES]" "List []" "Map []" "$PM_VR_AFTER" "Constr 0 [I 2, I 0]")" false
PM_OUT_REDEEM_WRONG=$(pm_out "$(pm_datum 800 800 1000 2)" 800)
run_test "invalid: REDEEM-YES when NO won" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_NO" "List [$PM_OUT_REDEEM_WRONG, $PM_PAY200]" "List []" "$PM_MINT_REDEEM_YES" "$PM_VR_AFTER" "Constr 0 [I 3, I 200]")" false
PM_MINT_BAD="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I 500), (B #${PM_NO_NAME}, I 100)])]"
run_test "invalid: SPLIT mint deltas mismatch (500 YES vs 100 NO)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_SPLIT]" "List []" "$PM_MINT_BAD" "$PM_VR_BEFORE" "Constr 0 [I 0, I 500]")" false
PM_OUT_HIGH=$(pm_out "$(pm_datum 1500 1500 1500 0)" 2000)
run_test "invalid: SPLIT output value tampered (2000 vs 1500)" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_HIGH]" "List []" "$PM_MINT_SPLIT500" "$PM_VR_BEFORE" "Constr 0 [I 0, I 500]")" false
PM_OUT_HIJACK="Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [(B #, Map [(B #, I 1500)])], Constr 2 [$(pm_datum 1500 1500 1500 0)], Constr 1 []]"
run_test "invalid: market redirected to user wallet" "examples/complex/prediction_market.uplc" \
  "$(pm_run "$PM_DATUM_INIT" "List [$PM_OUT_HIJACK]" "List []" "$PM_MINT_SPLIT500" "$PM_VR_BEFORE" "Constr 0 [I 0, I 500]")" false

# --- Test 119: complex/prediction_market_outcome_mint (companion policy) ---
echo ""
echo "119. complex/prediction_market_outcome_mint (delegated outcome mint)"
dev_run dune exec --no-build cabol -- compile examples/complex/prediction_market_outcome_mint.cabol -o examples/complex/prediction_market_outcome_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PM_OM_ANY_DATUM="Constr 0 []"
PM_OM_MARKET_IN="Constr 0 [$PM_REF, Constr 0 [$PM_SCRIPT_ADDR, Map [], Constr 2 [$PM_OM_ANY_DATUM], Constr 1 []]]"
PM_OM_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
PM_OM_USER_ADDR_DUMMY="Constr 0 [Constr 0 [B #00], Constr 1 []]"
PM_OM_USER_IN="Constr 0 [$PM_OM_USER_REF, Constr 0 [$PM_OM_USER_ADDR_DUMMY, Map [], Constr 0 [], Constr 1 []]]"
PM_OM_MINT="Map [(B #${PM_OUTCOME_POL}, Map [(B #${PM_YES_NAME}, I 10)])]"
pm_om_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
pm_om_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${PM_OUTCOME_POL}]]))"; }
run_test "valid: mint outcome tokens with market spend" "examples/complex/prediction_market_outcome_mint.uplc" \
  "$(pm_om_ctx "$(pm_om_ti "List [$PM_OM_MARKET_IN]" "$PM_OM_MINT")")" true
run_test "invalid: mint outcome tokens without market spend" "examples/complex/prediction_market_outcome_mint.uplc" \
  "$(pm_om_ctx "$(pm_om_ti "List [$PM_OM_USER_IN]" "$PM_OM_MINT")")" false

# --- Test 120: complex/curve_stableswap (StableSwap-2 with inequality form) ---
echo ""
echo "120. complex/curve_stableswap (Curve invariant — inequality form)"
dev_run dune exec --no-build cabol -- compile examples/complex/curve_stableswap.cabol -o examples/complex/curve_stableswap.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CV_HASH="abababababababababababababababababababababcafe44444444"
CV_POL_A="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CV_NAME_A="5441"
CV_POL_B="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CV_NAME_B="5442"
CV_POL_LP="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CV_NAME_LP="4c50"
CV_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${CV_HASH}], Constr 1 []]"
CV_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
cv_datum () { echo "Constr 0 [B #${CV_POL_A}, B #${CV_NAME_A}, B #${CV_POL_B}, B #${CV_NAME_B}, B #${CV_POL_LP}, B #${CV_NAME_LP}, I ${1}, I ${2}, I 100, I 1, I 4, I 200]"; }
CV_DATUM_INIT=$(cv_datum 100 100)
CV_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
CV_IN="Constr 0 [$CV_REF, Constr 0 [$CV_SCRIPT_ADDR, Map [(B #${CV_POL_A}, Map [(B #${CV_NAME_A}, I 100)]), (B #${CV_POL_B}, Map [(B #${CV_NAME_B}, I 100)])], Constr 2 [${CV_DATUM_INIT}], Constr 1 []]]"
cv_out () { local d="$1"; local ra="$2"; local rb="$3"; local addr="${4:-$CV_SCRIPT_ADDR}"; echo "Constr 0 [$addr, Map [(B #${CV_POL_A}, Map [(B #${CV_NAME_A}, I ${ra})]), (B #${CV_POL_B}, Map [(B #${CV_NAME_B}, I ${rb})])], Constr 2 [${d}], Constr 1 []]"; }
cv_ti () { echo "Constr 0 [List [$CV_IN], List [], ${1}, I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cv_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$CV_REF, Constr 0 [$CV_DATUM_INIT]]]))"; }
CV_OUT_SWAP=$(cv_out "$(cv_datum 110 92)" 110 92)
CV_OUT_SWAP_BA=$(cv_out "$(cv_datum 92 110)" 92 110)
run_test "valid: SWAP A→B 10 (DY-NF=9 → AMOUNT-OUT=8)" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP]" "Map []")" "Constr 0 [I 0, I 10, I 8, I 5, I 9]")" true
run_test "valid: SWAP B→A 10 (symmetric)" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP_BA]" "Map []")" "Constr 0 [I 1, I 10, I 8, I 5, I 9]")" true
CV_OUT_INV_BAD=$(cv_out "$(cv_datum 110 91)" 110 91)
run_test "invalid: SWAP A→B DY-NF=10 breaks invariant at D=200" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_INV_BAD]" "Map []")" "Constr 0 [I 0, I 10, I 9, I 5, I 10]")" false
run_test "invalid: SWAP A→B AMOUNT-OUT doesn't match fee math" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP]" "Map []")" "Constr 0 [I 0, I 10, I 9, I 5, I 9]")" false
run_test "invalid: SWAP A→B slippage breach (MIN-OUT=100 > 8)" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP]" "Map []")" "Constr 0 [I 0, I 10, I 8, I 100, I 9]")" false
CV_OUT_TAMPER=$(cv_out "$(cv_datum 110 92)" 110 100)
run_test "invalid: SWAP A→B pool output value tampered" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_TAMPER]" "Map []")" "Constr 0 [I 0, I 10, I 8, I 5, I 9]")" false
CV_OUT_HIJACK=$(cv_out "$(cv_datum 110 92)" 110 92 "$CV_USER_ADDR")
run_test "invalid: SWAP A→B pool redirected to user" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_HIJACK]" "Map []")" "Constr 0 [I 0, I 10, I 8, I 5, I 9]")" false
CV_GHOST_MINT="Map [(B #${CV_POL_LP}, Map [(B #${CV_NAME_LP}, I 1)])]"
run_test "invalid: SWAP A→B with ghost LP mint" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP]" "$CV_GHOST_MINT")" "Constr 0 [I 0, I 10, I 8, I 5, I 9]")" false
run_test "invalid: SWAP A→B AMOUNT-IN=0" "examples/complex/curve_stableswap.uplc" \
  "$(cv_ctx "$(cv_ti "List [$CV_OUT_SWAP]" "Map []")" "Constr 0 [I 0, I 0, I 0, I 0, I 0]")" false

# --- Test 121: complex/opyn_covered_call (covered call option) ---
echo ""
echo "121. complex/opyn_covered_call (WRITE / EXERCISE / REDEEM-EXPIRED)"
dev_run dune exec --no-build cabol -- compile examples/complex/opyn_covered_call.cabol -o examples/complex/opyn_covered_call.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OP_HASH="abababababababababababababababababababababcafe55555555"
OP_WRITER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
OP_EXERCISER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
OP_UNDERLYING_POL="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
OP_UNDERLYING_NAME="5742"
OP_STRIKE_POL="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
OP_STRIKE_NAME="5553"
OP_OTOKEN_POL="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
OP_OTOKEN_NAME="4f54"
OP_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${OP_HASH}], Constr 1 []]"
OP_WRITER_ADDR="Constr 0 [Constr 0 [B #${OP_WRITER}], Constr 1 []]"
OP_EXERCISER_ADDR="Constr 0 [Constr 0 [B #${OP_EXERCISER}], Constr 1 []]"
op_datum () { echo "Constr 0 [B #${OP_WRITER}, B #${OP_UNDERLYING_POL}, B #${OP_UNDERLYING_NAME}, B #${OP_STRIKE_POL}, B #${OP_STRIKE_NAME}, I 100, I 1000, I ${1}, B #${OP_OTOKEN_POL}, B #${OP_OTOKEN_NAME}, I ${2}]"; }
OP_DATUM_INIT=$(op_datum 10 10)
OP_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
OP_IN="Constr 0 [$OP_REF, Constr 0 [$OP_SCRIPT_ADDR, Map [(B #${OP_UNDERLYING_POL}, Map [(B #${OP_UNDERLYING_NAME}, I 10)])], Constr 2 [${OP_DATUM_INIT}], Constr 1 []]]"
op_out () { local d="$1"; local locked="$2"; echo "Constr 0 [$OP_SCRIPT_ADDR, Map [(B #${OP_UNDERLYING_POL}, Map [(B #${OP_UNDERLYING_NAME}, I ${locked})])], Constr 2 [${d}], Constr 1 []]"; }
op_pay_strike () { echo "Constr 0 [${1}, Map [(B #${OP_STRIKE_POL}, Map [(B #${OP_STRIKE_NAME}, I ${2})])], Constr 0 [], Constr 1 []]"; }
op_pay_under () { echo "Constr 0 [${1}, Map [(B #${OP_UNDERLYING_POL}, Map [(B #${OP_UNDERLYING_NAME}, I ${2})])], Constr 0 [], Constr 1 []]"; }
op_ti () { echo "Constr 0 [List [$OP_IN], List [], ${1}, I 0, ${2}, List [], Map [], ${4}, ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
op_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$OP_REF, Constr 0 [$OP_DATUM_INIT]]]))"; }
OP_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 600], Constr 1 []]]"
OP_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
OP_OUT_WRITE=$(op_out "$(op_datum 15 15)" 15)
OP_OUT_EX=$(op_out "$(op_datum 6 6)" 6)
OP_WRITER_PAY=$(op_pay_strike "$OP_WRITER_ADDR" 400)
OP_EX_PAY=$(op_pay_under "$OP_EXERCISER_ADDR" 4)
OP_WRITER_RECLAIM=$(op_pay_under "$OP_WRITER_ADDR" 10)
OP_MINT_WRITE5="Map [(B #${OP_OTOKEN_POL}, Map [(B #${OP_OTOKEN_NAME}, I 5)])]"
OP_MINT_EX="Map [(B #${OP_OTOKEN_POL}, Map [(B #${OP_OTOKEN_NAME}, I -4)])]"

run_test "valid: WRITE 5 (writer adds 5 underlying + mints 5 oTokens)" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_WRITE]" "$OP_MINT_WRITE5" "List [B #${OP_WRITER}]" "$OP_VR_BEFORE")" "Constr 0 [I 0, I 5, B #${OP_EXERCISER}]")" true
run_test "valid: EXERCISE 4 (pays 400 strike, gets 4 underlying)" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_PAY, $OP_EX_PAY]" "$OP_MINT_EX" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 1, I 4, B #${OP_EXERCISER}]")" true
run_test "valid: REDEEM-EXPIRED (writer reclaims 10 underlying)" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_WRITER_RECLAIM]" "Map []" "List [B #${OP_WRITER}]" "$OP_VR_AFTER")" "Constr 0 [I 2, I 0, B #${OP_EXERCISER}]")" true
run_test "invalid: EXERCISE after expiry" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_PAY, $OP_EX_PAY]" "$OP_MINT_EX" "List []" "$OP_VR_AFTER")" "Constr 0 [I 1, I 4, B #${OP_EXERCISER}]")" false
OP_WRITER_LOW=$(op_pay_strike "$OP_WRITER_ADDR" 200)
run_test "invalid: EXERCISE writer underpaid strike (200 < 400)" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_LOW, $OP_EX_PAY]" "$OP_MINT_EX" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 1, I 4, B #${OP_EXERCISER}]")" false
run_test "invalid: EXERCISE exerciser unpaid underlying" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_PAY]" "$OP_MINT_EX" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 1, I 4, B #${OP_EXERCISER}]")" false
run_test "invalid: WRITE without writer signature" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_WRITE]" "$OP_MINT_WRITE5" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 0, I 5, B #${OP_EXERCISER}]")" false
run_test "invalid: REDEEM-EXPIRED before expiry" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_WRITER_RECLAIM]" "Map []" "List [B #${OP_WRITER}]" "$OP_VR_BEFORE")" "Constr 0 [I 2, I 0, B #${OP_EXERCISER}]")" false
run_test "invalid: REDEEM-EXPIRED without writer sig" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_WRITER_RECLAIM]" "Map []" "List []" "$OP_VR_AFTER")" "Constr 0 [I 2, I 0, B #${OP_EXERCISER}]")" false
run_test "invalid: EXERCISE 100 exceeds oToken supply 10" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_PAY, $OP_EX_PAY]" "$OP_MINT_EX" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 1, I 100, B #${OP_EXERCISER}]")" false
OP_MINT_BAD="Map [(B #${OP_OTOKEN_POL}, Map [(B #${OP_OTOKEN_NAME}, I -2)])]"
run_test "invalid: EXERCISE 4 but only burn 2 oTokens" "examples/complex/opyn_covered_call.uplc" \
  "$(op_ctx "$(op_ti "List [$OP_OUT_EX, $OP_WRITER_PAY, $OP_EX_PAY]" "$OP_MINT_BAD" "List []" "$OP_VR_BEFORE")" "Constr 0 [I 1, I 4, B #${OP_EXERCISER}]")" false

# --- Test 122: complex/opyn_otoken_mint (companion oToken policy) ---
echo ""
echo "122. complex/opyn_otoken_mint (delegated oToken mint)"
dev_run dune exec --no-build cabol -- compile examples/complex/opyn_otoken_mint.cabol -o examples/complex/opyn_otoken_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
OP_OM_ANY_DATUM="Constr 0 []"
OP_OM_POSITION_IN="Constr 0 [$OP_REF, Constr 0 [$OP_SCRIPT_ADDR, Map [], Constr 2 [$OP_OM_ANY_DATUM], Constr 1 []]]"
OP_OM_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
OP_OM_USER_IN="Constr 0 [$OP_OM_USER_REF, Constr 0 [Constr 0 [Constr 0 [B #00], Constr 1 []], Map [], Constr 0 [], Constr 1 []]]"
OP_OM_MINT="Map [(B #${OP_OTOKEN_POL}, Map [(B #${OP_OTOKEN_NAME}, I 10)])]"
op_om_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
op_om_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${OP_OTOKEN_POL}]]))"; }
run_test "valid: oToken mint with position spent" "examples/complex/opyn_otoken_mint.uplc" \
  "$(op_om_ctx "$(op_om_ti "List [$OP_OM_POSITION_IN]" "$OP_OM_MINT")")" true
run_test "invalid: oToken mint without position spent" "examples/complex/opyn_otoken_mint.uplc" \
  "$(op_om_ctx "$(op_om_ti "List [$OP_OM_USER_IN]" "$OP_OM_MINT")")" false

# --- Test 123: complex/permissioned_token_control (USDC-style roles) ---
echo ""
echo "123. complex/permissioned_token_control (issuer/master/minter + quota + pause)"
dev_run dune exec --no-build cabol -- compile examples/complex/permissioned_token_control.cabol -o examples/complex/permissioned_token_control.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PT_HASH="abababababababababababababababababababababcafe66666666"
PT_ISSUER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
PT_MASTER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
PT_MINTER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
PT_NEW_MINTER="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
PT_NEW_MASTER="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
PT_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
PT_TOKEN_POL="1111111111111111111111111111111111111111111111111111111111"
PT_TOKEN_NAME="544b"
PT_NULL="00000000000000000000000000000000000000000000000000000000"
PT_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${PT_HASH}], Constr 1 []]"
pt_datum () { echo "Constr 0 [B #${PT_ISSUER}, B #${1}, B #${2}, I ${3}, I ${4}, B #${PT_TOKEN_POL}, B #${PT_TOKEN_NAME}]"; }
PT_DATUM_INIT=$(pt_datum "$PT_MASTER" "$PT_MINTER" 10000 0)
PT_DATUM_PAUSED=$(pt_datum "$PT_MASTER" "$PT_MINTER" 10000 1)
PT_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
PT_IN_INIT="Constr 0 [$PT_REF, Constr 0 [$PT_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${PT_DATUM_INIT}], Constr 1 []]]"
PT_IN_PAUSED="Constr 0 [$PT_REF, Constr 0 [$PT_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${PT_DATUM_PAUSED}], Constr 1 []]]"
pt_out () { echo "Constr 0 [$PT_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${1}], Constr 1 []]"; }
pt_ti () { echo "Constr 0 [List [${1}], List [], ${2}, I 0, ${3}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${4}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
pt_ctx () { echo "(con data (Constr 0 [${2}, ${3}, Constr 1 [$PT_REF, Constr 0 [$1]]]))"; }
PT_MINT_500="Map [(B #${PT_TOKEN_POL}, Map [(B #${PT_TOKEN_NAME}, I 500)])]"
PT_MINT_300="Map [(B #${PT_TOKEN_POL}, Map [(B #${PT_TOKEN_NAME}, I 300)])]"
PT_MINT_20K="Map [(B #${PT_TOKEN_POL}, Map [(B #${PT_TOKEN_NAME}, I 20000)])]"
PT_MINT_NONE="Map []"
PT_OUT_MINT=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" 9500 0)")
PT_OUT_CONFIG=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_NEW_MINTER" 5000 0)")
PT_OUT_INC=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" 12000 0)")
PT_OUT_PAUSED=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" 10000 1)")
PT_OUT_UNPAUSED=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" 10000 0)")
PT_OUT_ROTATE=$(pt_out "$(pt_datum "$PT_NEW_MASTER" "$PT_MINTER" 10000 0)")
PT_OUT_OVER=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" -10000 0)")
PT_OUT_MINT_FROM_PAUSED=$(pt_out "$(pt_datum "$PT_MASTER" "$PT_MINTER" 9500 1)")

run_test "valid: MINT-CYCLE 500 (minter signs, quota 10000→9500)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_MINT]" "$PT_MINT_500" "List [B #${PT_MINTER}]")" "Constr 0 [I 0, I 500, B #${PT_NULL}]")" true
run_test "valid: CONFIGURE-MINTER (master rotates + sets quota=5000)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_CONFIG]" "$PT_MINT_NONE" "List [B #${PT_MASTER}]")" "Constr 0 [I 1, I 5000, B #${PT_NEW_MINTER}]")" true
run_test "valid: INCREASE-QUOTA +2000 (master)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_INC]" "$PT_MINT_NONE" "List [B #${PT_MASTER}]")" "Constr 0 [I 2, I 2000, B #${PT_NULL}]")" true
run_test "valid: PAUSE (issuer)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_PAUSED]" "$PT_MINT_NONE" "List [B #${PT_ISSUER}]")" "Constr 0 [I 3, I 0, B #${PT_NULL}]")" true
run_test "valid: UNPAUSE (issuer)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_PAUSED" "$(pt_ti "$PT_IN_PAUSED" "List [$PT_OUT_UNPAUSED]" "$PT_MINT_NONE" "List [B #${PT_ISSUER}]")" "Constr 0 [I 4, I 0, B #${PT_NULL}]")" true
run_test "valid: ROTATE-MASTER-MINTER (issuer)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_ROTATE]" "$PT_MINT_NONE" "List [B #${PT_ISSUER}]")" "Constr 0 [I 5, I 0, B #${PT_NEW_MASTER}]")" true
run_test "invalid: MINT-CYCLE without minter signature" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_MINT]" "$PT_MINT_500" "List [B #${PT_OTHER}]")" "Constr 0 [I 0, I 500, B #${PT_NULL}]")" false
run_test "invalid: MINT-CYCLE while paused" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_PAUSED" "$(pt_ti "$PT_IN_PAUSED" "List [$PT_OUT_MINT_FROM_PAUSED]" "$PT_MINT_500" "List [B #${PT_MINTER}]")" "Constr 0 [I 0, I 500, B #${PT_NULL}]")" false
run_test "invalid: MINT-CYCLE exceeds quota (20000 > 10000)" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_OVER]" "$PT_MINT_20K" "List [B #${PT_MINTER}]")" "Constr 0 [I 0, I 20000, B #${PT_NULL}]")" false
run_test "invalid: MINT-CYCLE delta in tx ≠ claimed delta" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_MINT]" "$PT_MINT_300" "List [B #${PT_MINTER}]")" "Constr 0 [I 0, I 500, B #${PT_NULL}]")" false
run_test "invalid: PAUSE without issuer signature" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_PAUSED]" "$PT_MINT_NONE" "List [B #${PT_MASTER}]")" "Constr 0 [I 3, I 0, B #${PT_NULL}]")" false
run_test "invalid: CONFIGURE-MINTER without master signature" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_CONFIG]" "$PT_MINT_NONE" "List [B #${PT_ISSUER}]")" "Constr 0 [I 1, I 5000, B #${PT_NEW_MINTER}]")" false
run_test "invalid: ROTATE-MASTER-MINTER without issuer signature" "examples/complex/permissioned_token_control.uplc" \
  "$(pt_ctx "$PT_DATUM_INIT" "$(pt_ti "$PT_IN_INIT" "List [$PT_OUT_ROTATE]" "$PT_MINT_NONE" "List [B #${PT_MASTER}]")" "Constr 0 [I 5, I 0, B #${PT_NEW_MASTER}]")" false

# --- Test 124: complex/permissioned_token_mint (delegated mint + permissionless burn) ---
echo ""
echo "124. complex/permissioned_token_mint (control-gated mint, free burn)"
dev_run dune exec --no-build cabol -- compile examples/complex/permissioned_token_mint.cabol -o examples/complex/permissioned_token_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
PT_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
PT_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
PT_USER_IN="Constr 0 [$PT_USER_REF, Constr 0 [$PT_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
PT_BURN_100="Map [(B #${PT_TOKEN_POL}, Map [(B #${PT_TOKEN_NAME}, I -100)])]"
pt_mint_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
pt_mint_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${PT_TOKEN_POL}]]))"; }
run_test "valid: positive mint with control UTxO spent" "examples/complex/permissioned_token_mint.uplc" \
  "$(pt_mint_ctx "$(pt_mint_ti "List [$PT_IN_INIT]" "$PT_MINT_500")")" true
run_test "invalid: positive mint without control UTxO spent" "examples/complex/permissioned_token_mint.uplc" \
  "$(pt_mint_ctx "$(pt_mint_ti "List [$PT_USER_IN]" "$PT_MINT_500")")" false
run_test "valid: burn -100 unconditional (no control spend)" "examples/complex/permissioned_token_mint.uplc" \
  "$(pt_mint_ctx "$(pt_mint_ti "List [$PT_USER_IN]" "$PT_BURN_100")")" true

# --- Test 125: complex/centrifuge_tranche_pool (waterfall structured-credit pool) ---
echo ""
echo "125. complex/centrifuge_tranche_pool (senior/junior waterfall + NAV)"
dev_run dune exec --no-build cabol -- compile examples/complex/centrifuge_tranche_pool.cabol -o examples/complex/centrifuge_tranche_pool.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CF_HASH="abababababababababababababababababababababcafe77777777"
CF_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CF_OTHER="ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
CF_SR_POL="1111111111111111111111111111111111111111111111111111111111"
CF_SR_NAME="5352"
CF_JR_POL="2222222222222222222222222222222222222222222222222222222222"
CF_JR_NAME="4a52"
CF_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${CF_HASH}], Constr 1 []]"
CF_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
cf_datum () { echo "Constr 0 [B #${CF_ADMIN}, B #${CF_SR_POL}, B #${CF_SR_NAME}, B #${CF_JR_POL}, B #${CF_JR_NAME}, I ${1}, I ${2}, I ${3}]"; }
CF_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
cf_in () { echo "Constr 0 [$CF_REF, Constr 0 [$CF_SCRIPT_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]]"; }
cf_out () { local addr="${3:-$CF_SCRIPT_ADDR}"; echo "Constr 0 [$addr, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
cf_run () {
  local id="$1"; local ib="$2"; local outs="$3"; local mint="$4"; local sigs="$5"; local r="$6"
  local input=$(cf_in "$id" "$ib")
  local ti="Constr 0 [List [$input], List [], ${outs}, I 0, ${mint}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${sigs}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [${ti}, ${r}, Constr 1 [$CF_REF, Constr 0 [$id]]]))"
}
CF_INIT=$(cf_datum 1000 500 500)
CF_LOSS=$(cf_datum 800 500 500)
CF_UNDER=$(cf_datum 400 500 500)
CF_JR_WIPED=$(cf_datum 300 500 500)
CF_NO_JR=$(cf_datum 1000 1000 0)
CF_PROFITED=$(cf_datum 1500 500 500)
CF_MINT_SR_P100="Map [(B #${CF_SR_POL}, Map [(B #${CF_SR_NAME}, I 100)])]"
CF_MINT_SR_M100="Map [(B #${CF_SR_POL}, Map [(B #${CF_SR_NAME}, I -100)])]"
CF_MINT_JR_P100="Map [(B #${CF_JR_POL}, Map [(B #${CF_JR_NAME}, I 100)])]"
CF_MINT_JR_M100="Map [(B #${CF_JR_POL}, Map [(B #${CF_JR_NAME}, I -100)])]"
CF_MINT_NONE="Map []"

run_test "valid: DEPOSIT-SR 100 (par mint, 500→600)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 1100 600 500)" 1100)]" "$CF_MINT_SR_P100" "List []" "Constr 0 [I 0, I 100, I 100]")" true
run_test "valid: WITHDRAW-SR 100 at par (pool solvent)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 900 400 500)" 900)]" "$CF_MINT_SR_M100" "List []" "Constr 0 [I 1, I 100, I 100]")" true
run_test "valid: DEPOSIT-JR 100 at NAV 1.0" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 1100 500 600)" 1100)]" "$CF_MINT_JR_P100" "List []" "Constr 0 [I 2, I 100, I 100]")" true
run_test "valid: WITHDRAW-JR 100 at NAV 1.0" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 900 500 400)" 900)]" "$CF_MINT_JR_M100" "List []" "Constr 0 [I 3, I 100, I 100]")" true
run_test "valid: DISTRIBUTE-LOSS 200 (admin signs)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 800 500 500)" 800)]" "$CF_MINT_NONE" "List [B #${CF_ADMIN}]" "Constr 0 [I 4, I 200, I 0]")" true
run_test "valid: WITHDRAW-JR 100 at NAV 0.6 after loss" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_LOSS" 800 "List [$(cf_out "$(cf_datum 740 500 400)" 740)]" "$CF_MINT_JR_M100" "List []" "Constr 0 [I 3, I 100, I 60]")" true
run_test "valid: WITHDRAW-SR 100 pro-rata at 0.8 (undercollateralised)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_UNDER" 400 "List [$(cf_out "$(cf_datum 320 400 500)" 320)]" "$CF_MINT_SR_M100" "List []" "Constr 0 [I 1, I 100, I 80]")" true
run_test "valid: first DEPOSIT-JR 100 at par (jr_supply=0)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_NO_JR" 1000 "List [$(cf_out "$(cf_datum 1100 1000 100)" 1100)]" "$CF_MINT_JR_P100" "List []" "Constr 0 [I 2, I 100, I 100]")" true
run_test "invalid: DEPOSIT-SR par mismatch (DELTA=200, FLOW=100)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 1100 700 500)" 1100)]" "Map [(B #${CF_SR_POL}, Map [(B #${CF_SR_NAME}, I 200)])]" "List []" "Constr 0 [I 0, I 200, I 100]")" false
run_test "invalid: WITHDRAW-SR claims par when undercollateralised" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_UNDER" 400 "List [$(cf_out "$(cf_datum 300 400 500)" 300)]" "$CF_MINT_SR_M100" "List []" "Constr 0 [I 1, I 100, I 100]")" false
run_test "invalid: DEPOSIT-JR NAV mismatch (NAV=2.0, par paid)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_PROFITED" 1500 "List [$(cf_out "$(cf_datum 1600 500 600)" 1600)]" "$CF_MINT_JR_P100" "List []" "Constr 0 [I 2, I 100, I 100]")" false
run_test "invalid: WITHDRAW-JR when junior wiped (equity ≤ 0)" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_JR_WIPED" 300 "List [$(cf_out "$(cf_datum 300 500 490)" 300)]" "Map [(B #${CF_JR_POL}, Map [(B #${CF_JR_NAME}, I -10)])]" "List []" "Constr 0 [I 3, I 10, I 0]")" false
run_test "invalid: WITHDRAW-JR 600 exceeds JR-SUPPLY 500" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 400 500 -100)" 400)]" "Map [(B #${CF_JR_POL}, Map [(B #${CF_JR_NAME}, I -600)])]" "List []" "Constr 0 [I 3, I 600, I 600]")" false
run_test "invalid: DISTRIBUTE-LOSS without admin signature" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 800 500 500)" 800)]" "$CF_MINT_NONE" "List [B #${CF_OTHER}]" "Constr 0 [I 4, I 200, I 0]")" false
run_test "invalid: DEPOSIT-SR pool redirected to user" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 1100 600 500)" 1100 "$CF_USER_ADDR")]" "$CF_MINT_SR_P100" "List []" "Constr 0 [I 0, I 100, I 100]")" false
run_test "invalid: DEPOSIT-SR with ghost JR mint" "examples/complex/centrifuge_tranche_pool.uplc" \
  "$(cf_run "$CF_INIT" 1000 "List [$(cf_out "$(cf_datum 1100 600 500)" 1100)]" "Map [(B #${CF_SR_POL}, Map [(B #${CF_SR_NAME}, I 100)]), (B #${CF_JR_POL}, Map [(B #${CF_JR_NAME}, I 50)])]" "List []" "Constr 0 [I 0, I 100, I 100]")" false

# --- Test 126: complex/centrifuge_tranche_mint (combined SR+JR mint policy) ---
echo ""
echo "126. complex/centrifuge_tranche_mint (delegated SR/JR mint)"
dev_run dune exec --no-build cabol -- compile examples/complex/centrifuge_tranche_mint.cabol -o examples/complex/centrifuge_tranche_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CF_M_INPUT=$(cf_in "$CF_INIT" 1000)
CF_M_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
CF_M_USER_IN="Constr 0 [$CF_M_USER_REF, Constr 0 [$CF_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
cf_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cf_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${CF_SR_POL}]]))"; }
run_test "valid: tranche mint with pool UTxO spent" "examples/complex/centrifuge_tranche_mint.uplc" \
  "$(cf_m_ctx "$(cf_m_ti "List [$CF_M_INPUT]" "$CF_MINT_SR_P100")")" true
run_test "invalid: tranche mint without pool spend" "examples/complex/centrifuge_tranche_mint.uplc" \
  "$(cf_m_ctx "$(cf_m_ti "List [$CF_M_USER_IN]" "$CF_MINT_SR_P100")")" false

# --- Test 127: complex/compliance_registry (ERC-3643 Merkle whitelist) ---
echo ""
echo "127. complex/compliance_registry (Merkle-rooted approved holders)"
dev_run dune exec --no-build cabol -- compile examples/complex/compliance_registry.cabol -o examples/complex/compliance_registry.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CR_HASH="abababababababababababababababababababababcafe88888888"
CR_ISSUER="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CR_HOLDER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CR_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CR_TOKEN_POL="1111111111111111111111111111111111111111111111111111111111"
CR_TOKEN_NAME="544b"
# Merkle tree (depth 4, 16 leaves): leaf_0 = SHA-256(REAL holder, 28 bytes of 0xaa);
# all other leaves = SHA-256(28 bytes of 0x00). Proof for position-0 holder.
CR_ROOT="51d1518ca7b587453c50811f86a7d6404bba27c6febcc08fa26537f638742d9a"
CR_SIBLING_0="3addfb141cd7c9c4c6543a82191a3707ac29c7a041217782e61d4d91c691aee8"
CR_SIBLING_1="65c1d29e33004871b9b0ad210d82512f75d49c25514340330368633d013f1fb4"
CR_SIBLING_2="6a4a94c594c8aa9f435e40249a201c3bc0a22806a9282ac3b686449db2376597"
CR_SIBLING_3="4b342b31656a4576da51c1bed81fc545c13f948611873d5e55ec074b3477fefb"
CR_NEW_ROOT="ff00000000000000000000000000000000000000000000000000000000000000"
CR_NULL_HASH="0000000000000000000000000000000000000000000000000000000000000000"
CR_WRONG_SIBLING="ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
CR_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${CR_HASH}], Constr 1 []]"
CR_DATUM_INIT="Constr 0 [B #${CR_ISSUER}, B #${CR_ROOT}, B #${CR_TOKEN_POL}, B #${CR_TOKEN_NAME}]"
CR_DATUM_NEW="Constr 0 [B #${CR_ISSUER}, B #${CR_NEW_ROOT}, B #${CR_TOKEN_POL}, B #${CR_TOKEN_NAME}]"
CR_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
CR_IN="Constr 0 [$CR_REF, Constr 0 [$CR_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${CR_DATUM_INIT}], Constr 1 []]]"
cr_out () { echo "Constr 0 [$CR_SCRIPT_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${1}], Constr 1 []]"; }
cr_ti () { echo "Constr 0 [List [$CR_IN], List [], ${1}, I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cr_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$CR_REF, Constr 0 [$CR_DATUM_INIT]]]))"; }
CR_RED_VALID="Constr 0 [I 0, B #${CR_HOLDER}, B #${CR_SIBLING_0}, I 0, B #${CR_SIBLING_1}, I 0, B #${CR_SIBLING_2}, I 0, B #${CR_SIBLING_3}, I 0, I 100, B #${CR_NULL_HASH}]"
CR_RED_INTRUDER="Constr 0 [I 0, B #${CR_OTHER}, B #${CR_SIBLING_0}, I 0, B #${CR_SIBLING_1}, I 0, B #${CR_SIBLING_2}, I 0, B #${CR_SIBLING_3}, I 0, I 100, B #${CR_NULL_HASH}]"
CR_RED_WRONG_SIB="Constr 0 [I 0, B #${CR_HOLDER}, B #${CR_WRONG_SIBLING}, I 0, B #${CR_SIBLING_1}, I 0, B #${CR_SIBLING_2}, I 0, B #${CR_SIBLING_3}, I 0, I 100, B #${CR_NULL_HASH}]"
CR_RED_WRONG_DIR="Constr 0 [I 0, B #${CR_HOLDER}, B #${CR_SIBLING_0}, I 1, B #${CR_SIBLING_1}, I 0, B #${CR_SIBLING_2}, I 0, B #${CR_SIBLING_3}, I 0, I 100, B #${CR_NULL_HASH}]"
CR_RED_UPDATE="Constr 0 [I 1, B #${CR_HOLDER}, B #${CR_NULL_HASH}, I 0, B #${CR_NULL_HASH}, I 0, B #${CR_NULL_HASH}, I 0, B #${CR_NULL_HASH}, I 0, I 0, B #${CR_NEW_ROOT}]"
CR_MINT_100="Map [(B #${CR_TOKEN_POL}, Map [(B #${CR_TOKEN_NAME}, I 100)])]"
CR_MINT_50="Map [(B #${CR_TOKEN_POL}, Map [(B #${CR_TOKEN_NAME}, I 50)])]"
CR_MINT_NONE="Map []"
CR_OUT_SAME=$(cr_out "$CR_DATUM_INIT")
CR_OUT_NEW=$(cr_out "$CR_DATUM_NEW")

run_test "valid: ATTEST-AND-MINT with valid Merkle proof" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_100" "List [B #${CR_HOLDER}]")" "$CR_RED_VALID")" true
run_test "valid: UPDATE-ROOT (issuer signs)" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_NEW]" "$CR_MINT_NONE" "List [B #${CR_ISSUER}]")" "$CR_RED_UPDATE")" true
run_test "invalid: ATTEST with wrong sibling hash at level 0" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_100" "List [B #${CR_HOLDER}]")" "$CR_RED_WRONG_SIB")" false
run_test "invalid: ATTEST with non-approved holder PKH" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_100" "List [B #${CR_OTHER}]")" "$CR_RED_INTRUDER")" false
run_test "invalid: ATTEST without holder signature" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_100" "List []")" "$CR_RED_VALID")" false
run_test "invalid: ATTEST claims 100 but tx mints 50" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_50" "List [B #${CR_HOLDER}]")" "$CR_RED_VALID")" false
run_test "invalid: UPDATE-ROOT without issuer signature" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_NEW]" "$CR_MINT_NONE" "List [B #${CR_OTHER}]")" "$CR_RED_UPDATE")" false
run_test "invalid: ATTEST with wrong direction bit at level 0" "examples/complex/compliance_registry.uplc" \
  "$(cr_ctx "$(cr_ti "List [$CR_OUT_SAME]" "$CR_MINT_100" "List [B #${CR_HOLDER}]")" "$CR_RED_WRONG_DIR")" false

# --- Test 128: complex/compliance_registry_mint (delegated permissioned mint) ---
echo ""
echo "128. complex/compliance_registry_mint (control-gated mint, free burn)"
dev_run dune exec --no-build cabol -- compile examples/complex/compliance_registry_mint.cabol -o examples/complex/compliance_registry_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CR_M_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
CR_M_USER_ADDR="Constr 0 [Constr 0 [B #00], Constr 1 []]"
CR_M_USER_IN="Constr 0 [$CR_M_USER_REF, Constr 0 [$CR_M_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
CR_M_BURN_50="Map [(B #${CR_TOKEN_POL}, Map [(B #${CR_TOKEN_NAME}, I -50)])]"
cr_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cr_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${CR_TOKEN_POL}]]))"; }
run_test "valid: positive mint with registry UTxO spent" "examples/complex/compliance_registry_mint.uplc" \
  "$(cr_m_ctx "$(cr_m_ti "List [$CR_IN]" "$CR_MINT_100")")" true
run_test "invalid: positive mint without registry spend" "examples/complex/compliance_registry_mint.uplc" \
  "$(cr_m_ctx "$(cr_m_ti "List [$CR_M_USER_IN]" "$CR_MINT_100")")" false
run_test "valid: burn -50 unconditional (no registry spend)" "examples/complex/compliance_registry_mint.uplc" \
  "$(cr_m_ctx "$(cr_m_ti "List [$CR_M_USER_IN]" "$CR_M_BURN_50")")" true

# --- Test 129: complex/gmx_perp (GMX-style stripped perpetual) ---
echo ""
echo "129. complex/gmx_perp (oracle-priced perp position, LONG + SHORT)"
dev_run dune exec --no-build cabol -- compile examples/complex/gmx_perp.cabol -o examples/complex/gmx_perp.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
GP_HASH="abababababababababababababababababababababcafe55555555"
GP_ORACLE_HASH="0123456789abcdef0123456789abcdef0123456789abcdef01234567"
GP_TRADER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
GP_HOUSE="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
GP_LIQ="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
GP_SCRIPT_ADDR="Constr 0 [Constr 1 [B #${GP_HASH}], Constr 1 []]"
GP_ORACLE_ADDR="Constr 0 [Constr 1 [B #${GP_ORACLE_HASH}], Constr 1 []]"
GP_TRADER_ADDR="Constr 0 [Constr 0 [B #${GP_TRADER}], Constr 1 []]"
GP_HOUSE_ADDR="Constr 0 [Constr 0 [B #${GP_HOUSE}], Constr 1 []]"
GP_LIQ_ADDR="Constr 0 [Constr 0 [B #${GP_LIQ}], Constr 1 []]"
# datum: trader, house, side, notional=10M, entry=100, t-coll=1M, h-coll=10M, maint=500bps, liq-fee=100k
gp_datum () { echo "Constr 0 [B #${GP_TRADER}, B #${GP_HOUSE}, I ${1}, I 10000000, I 100, I 1000000, I 10000000, I 500, I 100000]"; }
GP_DATUM_LONG=$(gp_datum 0)
GP_DATUM_SHORT=$(gp_datum 1)
GP_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
gp_in () { echo "Constr 0 [$GP_REF, Constr 0 [$GP_SCRIPT_ADDR, Map [(B #, Map [(B #, I 11000000)])], Constr 2 [${1}], Constr 1 []]]"; }
GP_ORACLE_REF="Constr 0 [B #deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef, I 0]"
gp_oracle_in () { echo "Constr 0 [$GP_ORACLE_REF, Constr 0 [$GP_ORACLE_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [Constr 0 [I ${1}]], Constr 1 []]]"; }
gp_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
gp_ti () { local in=$(gp_in "$1"); echo "Constr 0 [List [$in], ${4}, ${2}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
gp_ctx () { echo "(con data (Constr 0 [${2}, ${3}, Constr 1 [$GP_REF, Constr 0 [$1]]]))"; }

GP_O110=$(gp_oracle_in 110)
GP_O95=$(gp_oracle_in 95)
GP_O94=$(gp_oracle_in 94)
GP_O90=$(gp_oracle_in 90)
GP_O106=$(gp_oracle_in 106)
GP_O200=$(gp_oracle_in 200)
GP_O100=$(gp_oracle_in 100)
# redeemer: action, payout-trader, liquidator-pkh
GP_RED_C_2M="Constr 0 [I 0, I 2000000, B #${GP_LIQ}]"
GP_RED_C_500K="Constr 0 [I 0, I 500000, B #${GP_LIQ}]"
GP_RED_C_11M="Constr 0 [I 0, I 11000000, B #${GP_LIQ}]"
GP_RED_LIQ="Constr 0 [I 1, I 0, B #${GP_LIQ}]"
GP_RED_BAD="Constr 0 [I 0, I 2000001, B #${GP_LIQ}]"
GP_PT_2M=$(gp_pay "$GP_TRADER_ADDR" 2000000)
GP_PH_9M=$(gp_pay "$GP_HOUSE_ADDR" 9000000)
GP_PT_500K=$(gp_pay "$GP_TRADER_ADDR" 500000)
GP_PH_10500K=$(gp_pay "$GP_HOUSE_ADDR" 10500000)
GP_PT_11M=$(gp_pay "$GP_TRADER_ADDR" 11000000)
GP_PH_0=$(gp_pay "$GP_HOUSE_ADDR" 0)
GP_PLIQ_FEE=$(gp_pay "$GP_LIQ_ADDR" 100000)
GP_PH_10_9M=$(gp_pay "$GP_HOUSE_ADDR" 10900000)
GP_SIG_T="List [B #${GP_TRADER}]"
GP_SIG_LIQ="List [B #${GP_LIQ}]"
GP_SIG_EMPTY="List []"

run_test "valid: LONG CLOSE @110 (profit; trader gets 2M, house 9M)" "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_2M, $GP_PH_9M]"     "$GP_SIG_T"     "List [$GP_O110]")" "$GP_RED_C_2M")" true
run_test "valid: LONG CLOSE @95 (loss but healthy; equity == maint)" "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_500K, $GP_PH_10500K]" "$GP_SIG_T"  "List [$GP_O95]")"  "$GP_RED_C_500K")" true
run_test "valid: LONG CLOSE @200 (PnL capped at house collateral)"  "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_11M, $GP_PH_0]"     "$GP_SIG_T"     "List [$GP_O200]")" "$GP_RED_C_11M")" true
run_test "valid: SHORT CLOSE @90 (profit; symmetric to LONG @110)"  "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_SHORT" "$(gp_ti "$GP_DATUM_SHORT" "List [$GP_PT_2M, $GP_PH_9M]"     "$GP_SIG_T"     "List [$GP_O90]")"  "$GP_RED_C_2M")" true
run_test "valid: LONG LIQUIDATE @94 (anyone-can-liquidate)"         "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PLIQ_FEE, $GP_PH_10_9M]" "$GP_SIG_LIQ" "List [$GP_O94]")"  "$GP_RED_LIQ")" true
run_test "valid: SHORT LIQUIDATE @106"                              "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_SHORT" "$(gp_ti "$GP_DATUM_SHORT" "List [$GP_PLIQ_FEE, $GP_PH_10_9M]" "$GP_SIG_LIQ" "List [$GP_O106]")" "$GP_RED_LIQ")" true
run_test "invalid: CLOSE PAYOUT off by +1"                          "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_2M, $GP_PH_9M]"     "$GP_SIG_T"     "List [$GP_O110]")" "$GP_RED_BAD")" false
run_test "invalid: CLOSE without trader signature"                  "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_2M, $GP_PH_9M]"     "$GP_SIG_EMPTY" "List [$GP_O110]")" "$GP_RED_C_2M")" false
run_test "invalid: LIQUIDATE while position still healthy (@100)"   "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PLIQ_FEE, $GP_PH_10_9M]" "$GP_SIG_LIQ" "List [$GP_O100]")" "$GP_RED_LIQ")" false
run_test "invalid: LIQUIDATE without paying LIQ-FEE"                "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PH_10_9M]"             "$GP_SIG_LIQ"   "List [$GP_O94]")"  "$GP_RED_LIQ")" false
run_test "invalid: LIQUIDATE without liquidator signature"          "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PLIQ_FEE, $GP_PH_10_9M]" "$GP_SIG_EMPTY" "List [$GP_O94]")" "$GP_RED_LIQ")" false
run_test "invalid: CLOSE without paying house"                      "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_2M]"                "$GP_SIG_T"     "List [$GP_O110]")" "$GP_RED_C_2M")" false
run_test "invalid: no oracle reference input present"               "examples/complex/gmx_perp.uplc" \
  "$(gp_ctx "$GP_DATUM_LONG"  "$(gp_ti "$GP_DATUM_LONG"  "List [$GP_PT_2M, $GP_PH_9M]"     "$GP_SIG_T"     "List []")"          "$GP_RED_C_2M")" false

# --- Test 130: complex/lido_oracle (BLS aggregate-sig oracle) ---
#
# Stripped Lido-style oracle committee. Real BLS_POP fixtures
# generated by scripts/generate_bls_fixture.py (deterministic
# 3-committee aggregation). The valid agg sig is over the full
# 3-of-3; the adversarial one is a 2-of-3 against the 3-member
# apk and must be rejected by the on-chain pairing.
echo ""
echo "130. complex/lido_oracle (BLS aggregate-sig oracle committee)"
dev_run dune exec --no-build cabol -- compile examples/complex/lido_oracle.cabol -o examples/complex/lido_oracle.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
LO_HASH="abababababababababababababababababababababcafe66666666"
LO_ADMIN="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
LO_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
LO_APK="8cde8c12693642604b23d14f8d300bca62783d054bd6e856037155046f57f7753ff9129bed5a85471de55011756f5381"
LO_NEW_APK="aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899"
LO_Z32="0000000000000000000000000000000000000000000000000000000000000000"
LO_Z48="000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
LO_Z96="000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
LO_MSG="deadbeef00000000000000000000000000000000000000000000000000000000"
LO_SHA_MSG="561c9f2cc0e720388ff4e57611e7bce3d0b3d5b44563b15486646372b0f4ffc9"
LO_SIG_OK="ac4d069cf2fb15dc99babf30fdf49f54195fa3866ce998ecf056a32850b6778009a1d5a4656dab97dc98be0f9b9272030dcca3aa28c5e86a2efab0062d9753c821d1c06efc56a0f4c01698c54da1d3111633162bc5ccebf5d56c12f4b4b76d6b"
LO_SIG_BAD="85f9f85ba87f149003b4759dfe36636c05658550df87c72af9afd0d510e91cdc8362def510fe87fe5a8d8980eee0fb8713c291606cc77d64b698fbdc815c7ba48644dd7293874700f7236db3d9eb34967de86651b2cebf02c14254737bdc9452"
LO_ADDR="Constr 0 [Constr 1 [B #${LO_HASH}], Constr 1 []]"
LO_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
LO_DATUM="Constr 0 [B #${LO_ADMIN}, B #${LO_APK}, B #${LO_Z32}, I 5]"
LO_IN="Constr 0 [$LO_REF, Constr 0 [$LO_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${LO_DATUM}], Constr 1 []]]"
lo_out () { echo "Constr 0 [$LO_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${1}], Constr 1 []]"; }
lo_ti () { echo "Constr 0 [List [$LO_IN], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lo_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$LO_REF, Constr 0 [$LO_DATUM]]]))"; }
LO_DATUM_POST="Constr 0 [B #${LO_ADMIN}, B #${LO_APK}, B #${LO_SHA_MSG}, I 6]"
LO_DATUM_POST_BAD_DIGEST="Constr 0 [B #${LO_ADMIN}, B #${LO_APK}, B #${LO_Z32}, I 6]"
LO_DATUM_POST_BAD_COUNT="Constr 0 [B #${LO_ADMIN}, B #${LO_APK}, B #${LO_SHA_MSG}, I 99]"
LO_DATUM_POST_MUTATED_APK="Constr 0 [B #${LO_ADMIN}, B #${LO_NEW_APK}, B #${LO_SHA_MSG}, I 6]"
LO_DATUM_ROT="Constr 0 [B #${LO_ADMIN}, B #${LO_NEW_APK}, B #${LO_Z32}, I 5]"
LO_DATUM_ROT_BAD_DIGEST="Constr 0 [B #${LO_ADMIN}, B #${LO_NEW_APK}, B #${LO_SHA_MSG}, I 5]"
LO_DATUM_ROT_BAD_COUNT="Constr 0 [B #${LO_ADMIN}, B #${LO_NEW_APK}, B #${LO_Z32}, I 6]"
LO_OUT_POST=$(lo_out "$LO_DATUM_POST")
LO_OUT_POST_BD=$(lo_out "$LO_DATUM_POST_BAD_DIGEST")
LO_OUT_POST_BC=$(lo_out "$LO_DATUM_POST_BAD_COUNT")
LO_OUT_POST_MA=$(lo_out "$LO_DATUM_POST_MUTATED_APK")
LO_OUT_ROT=$(lo_out "$LO_DATUM_ROT")
LO_OUT_ROT_BD=$(lo_out "$LO_DATUM_ROT_BAD_DIGEST")
LO_OUT_ROT_BC=$(lo_out "$LO_DATUM_ROT_BAD_COUNT")
LO_RED_POST="Constr 0 [I 0, B #${LO_MSG}, B #${LO_SIG_OK}, B #${LO_Z48}]"
LO_RED_POST_BAD_SIG="Constr 0 [I 0, B #${LO_MSG}, B #${LO_SIG_BAD}, B #${LO_Z48}]"
LO_RED_ROT="Constr 0 [I 1, B #${LO_Z32}, B #${LO_Z96}, B #${LO_NEW_APK}]"
LO_SIGS_ADMIN="List [B #${LO_ADMIN}]"
LO_SIGS_OTHER="List [B #${LO_OTHER}]"
LO_SIGS_EMPTY="List []"

run_test "valid: POST-REPORT with 3-of-3 BLS aggregate sig" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_POST]" "$LO_SIGS_EMPTY")" "$LO_RED_POST")" true
run_test "valid: ROTATE-COMMITTEE (admin signs, new APK installed)" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_ROT]" "$LO_SIGS_ADMIN")" "$LO_RED_ROT")" true
run_test "invalid: POST-REPORT with 2-of-3 aggregate sig (below threshold)" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_POST]" "$LO_SIGS_EMPTY")" "$LO_RED_POST_BAD_SIG")" false
run_test "invalid: POST-REPORT continuing digest not SHA-256(report)" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_POST_BD]" "$LO_SIGS_EMPTY")" "$LO_RED_POST")" false
run_test "invalid: POST-REPORT report-count skipped from 6 to 99" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_POST_BC]" "$LO_SIGS_EMPTY")" "$LO_RED_POST")" false
run_test "invalid: POST-REPORT mutates APK in continuing datum" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_POST_MA]" "$LO_SIGS_EMPTY")" "$LO_RED_POST")" false
run_test "invalid: POST-REPORT with no continuing output" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List []" "$LO_SIGS_EMPTY")" "$LO_RED_POST")" false
run_test "invalid: ROTATE-COMMITTEE without admin signature" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_ROT]" "$LO_SIGS_OTHER")" "$LO_RED_ROT")" false
run_test "invalid: ROTATE-COMMITTEE silently mutates digest" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_ROT_BD]" "$LO_SIGS_ADMIN")" "$LO_RED_ROT")" false
run_test "invalid: ROTATE-COMMITTEE silently bumps report-count" "examples/complex/lido_oracle.uplc" \
  "$(lo_ctx "$(lo_ti "List [$LO_OUT_ROT_BC]" "$LO_SIGS_ADMIN")" "$LO_RED_ROT")" false

# --- Tests 131-134: Cardano-native LST (4 scripts coordinated) ---
#
# Spending pool + delegation cert + reward withdrawal + LST mint
# policy. First CABOL contracts exercising the new CertifyingScript
# and RewardingScript purposes added this round.
echo ""
echo "131. complex/cardano_lst_pool (NAV pool, DEPOSIT/WITHDRAW/ABSORB)"
for f in cardano_lst_pool cardano_lst_mint cardano_lst_reward cardano_lst_cert; do
  dev_run dune exec --no-build cabol -- compile examples/complex/$f.cabol -o examples/complex/$f.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
done
LST_HASH="abababababababababababababababababababababcafe99999999"
LST_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
LST_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
LST_POLICY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
LST_NAME="73744144"  # "stAD"
LST_ADDR="Constr 0 [Constr 1 [B #${LST_HASH}], Constr 1 []]"
LST_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
lst_d () { echo "Constr 0 [B #${LST_ADMIN}, B #${LST_POLICY}, B #${LST_NAME}, I ${1}, I ${2}]"; }
lst_in () { echo "Constr 0 [$LST_REF, Constr 0 [$LST_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]]"; }
lst_out () { echo "Constr 0 [$LST_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
lst_mint () { echo "Map [(B #${LST_POLICY}, Map [(B #${LST_NAME}, I ${1})])]"; }
LST_MINT_NONE="Map []"
lst_ti () { echo "Constr 0 [${1}, List [], ${2}, I 0, ${3}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${4}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lst_ctx () { echo "(con data (Constr 0 [${2}, ${3}, Constr 1 [$LST_REF, Constr 0 [$1]]]))"; }

# Genesis deposit (1:1 anchor)
LST_DG=$(lst_d 0 0)
LST_DG_A=$(lst_d 1000000 1000000)
LST_DG_IN=$(lst_in "$LST_DG" 0)
LST_DG_OUT=$(lst_out "$LST_DG_A" 1000000)
LST_RED_GEN="Constr 0 [I 0, I 1000000, I 1000000, I 0]"
LST_RED_GEN_BAD="Constr 0 [I 0, I 1000000, I 999999, I 0]"
LST_DG_A_BAD=$(lst_d 1000000 999999)
LST_DG_OUT_BAD=$(lst_out "$LST_DG_A_BAD" 1000000)

# Post-genesis deposit at NAV 1.1
LST_D2=$(lst_d 11000000 10000000)
LST_D2_IN=$(lst_in "$LST_D2" 11000000)
LST_D2_A=$(lst_d 12100000 11000000)
LST_D2_OUT=$(lst_out "$LST_D2_A" 12100000)
LST_RED_D2="Constr 0 [I 0, I 1100000, I 1000000, I 0]"
# Adversarial: NAV-violating mint amount
LST_D2_A_BAD=$(lst_d 12100000 11000001)
LST_D2_OUT_NAV=$(lst_out "$LST_D2_A_BAD" 12100000)
LST_RED_D2_NAV="Constr 0 [I 0, I 1100000, I 1000001, I 0]"

# Withdraw at NAV 1.1: burn 1M LST → receive 1.1M lovelace
LST_D2_AW=$(lst_d 9900000 9000000)
LST_D2_OUT_W=$(lst_out "$LST_D2_AW" 9900000)
LST_RED_W="Constr 0 [I 1, I 1100000, I 1000000, I 0]"

# ABSORB-REWARD: 500k → BALANCE grows, SUPPLY unchanged
LST_D3=$(lst_d 10000000 10000000)
LST_D3_IN=$(lst_in "$LST_D3" 10000000)
LST_D3_A=$(lst_d 10500000 10000000)
LST_D3_OUT=$(lst_out "$LST_D3_A" 10500000)
LST_RED_ABS="Constr 0 [I 2, I 0, I 0, I 500000]"
# Adversarial: ABSORB silently bumps SUPPLY
LST_D3_A_BAD=$(lst_d 10500000 10000001)
LST_D3_OUT_BS=$(lst_out "$LST_D3_A_BAD" 10500000)

run_test "valid: GENESIS DEPOSIT 1:1 (supply=0, anchor)" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_DG" "$(lst_ti "List [$LST_DG_IN]" "List [$LST_DG_OUT]" "$(lst_mint 1000000)" "List []")" "$LST_RED_GEN")" true
run_test "valid: DEPOSIT 1.1M at NAV 1.1 (supply > 0)" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D2" "$(lst_ti "List [$LST_D2_IN]" "List [$LST_D2_OUT]" "$(lst_mint 1000000)" "List []")" "$LST_RED_D2")" true
run_test "valid: WITHDRAW 1M LST at NAV 1.1 (receive 1.1M lovelace)" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D2" "$(lst_ti "List [$LST_D2_IN]" "List [$LST_D2_OUT_W]" "$(lst_mint -1000000)" "List []")" "$LST_RED_W")" true
run_test "valid: ABSORB-REWARD raises BALANCE only" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D3" "$(lst_ti "List [$LST_D3_IN]" "List [$LST_D3_OUT]" "$LST_MINT_NONE" "List []")" "$LST_RED_ABS")" true
run_test "invalid: GENESIS DEPOSIT with mismatched 1:1" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_DG" "$(lst_ti "List [$LST_DG_IN]" "List [$LST_DG_OUT_BAD]" "$(lst_mint 999999)" "List []")" "$LST_RED_GEN_BAD")" false
run_test "invalid: DEPOSIT mints off-NAV (off by 1 LST)" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D2" "$(lst_ti "List [$LST_D2_IN]" "List [$LST_D2_OUT_NAV]" "$(lst_mint 1000001)" "List []")" "$LST_RED_D2_NAV")" false
run_test "invalid: DEPOSIT mint delta != redeemer DELTA-LST" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D2" "$(lst_ti "List [$LST_D2_IN]" "List [$LST_D2_OUT]" "$(lst_mint 500000)" "List []")" "$LST_RED_D2")" false
run_test "invalid: ABSORB silently bumps supply" "examples/complex/cardano_lst_pool.uplc" \
  "$(lst_ctx "$LST_D3" "$(lst_ti "List [$LST_D3_IN]" "List [$LST_D3_OUT_BS]" "$LST_MINT_NONE" "List []")" "$LST_RED_ABS")" false

# --- Test 132: cardano_lst_mint (gated by pool spend) ---
echo ""
echo "132. complex/cardano_lst_mint (LST mint/burn gated by pool spend)"
LST_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
LST_USER_ADDR="Constr 0 [Constr 0 [B #${LST_OTHER}], Constr 1 []]"
LST_USER_IN="Constr 0 [$LST_USER_REF, Constr 0 [$LST_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
LST_POOL_IN="Constr 0 [$LST_REF, Constr 0 [$LST_ADDR, Map [(B #, Map [(B #, I 11000000)])], Constr 2 [$LST_D2], Constr 1 []]]"
lst_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lst_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${LST_POLICY}]]))"; }

run_test "valid: LST mint with pool spend" "examples/complex/cardano_lst_mint.uplc" \
  "$(lst_m_ctx "$(lst_m_ti "List [$LST_POOL_IN]" "$(lst_mint 1000000)")")" true
run_test "valid: LST burn with pool spend" "examples/complex/cardano_lst_mint.uplc" \
  "$(lst_m_ctx "$(lst_m_ti "List [$LST_POOL_IN]" "$(lst_mint -500000)")")" true
run_test "invalid: LST mint without pool spend" "examples/complex/cardano_lst_mint.uplc" \
  "$(lst_m_ctx "$(lst_m_ti "List [$LST_USER_IN]" "$(lst_mint 1000000)")")" false

# --- Test 133: cardano_lst_reward (gated by pool spend) ---
echo ""
echo "133. complex/cardano_lst_reward (reward absorption requires pool spend)"
LST_REW_CRED="Constr 1 [B #${LST_HASH}]"
lst_r_ti () { echo "Constr 0 [${1}, List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lst_r_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 2 [$LST_REW_CRED]]))"; }

run_test "valid: reward withdrawal with pool spend" "examples/complex/cardano_lst_reward.uplc" \
  "$(lst_r_ctx "$(lst_r_ti "List [$LST_POOL_IN]")")" true
run_test "invalid: reward withdrawal without pool spend" "examples/complex/cardano_lst_reward.uplc" \
  "$(lst_r_ctx "$(lst_r_ti "List [$LST_USER_IN]")")" false

# --- Test 134: cardano_lst_cert (admin-signed delegation cert) ---
echo ""
echo "134. complex/cardano_lst_cert (delegation cert validator, admin-signed)"
LST_CERT_RED="Constr 0 [B #${LST_ADMIN}]"
LST_CERT_BODY="Constr 0 [Constr 0 [B #${LST_HASH}]]"
lst_c_ti () { echo "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${1}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
lst_c_ctx () { echo "(con data (Constr 0 [${1}, $LST_CERT_RED, Constr 3 [I 0, $LST_CERT_BODY]]))"; }

run_test "valid: delegation cert with admin signature" "examples/complex/cardano_lst_cert.uplc" \
  "$(lst_c_ctx "$(lst_c_ti "List [B #${LST_ADMIN}]")")" true
run_test "invalid: delegation cert without admin signature" "examples/complex/cardano_lst_cert.uplc" \
  "$(lst_c_ctx "$(lst_c_ti "List []")")" false
run_test "invalid: delegation cert signed by non-admin" "examples/complex/cardano_lst_cert.uplc" \
  "$(lst_c_ctx "$(lst_c_ti "List [B #${LST_OTHER}]")")" false

# --- Test 135: complex/htlc_swap (hash-locked time-locked swap) ---
#
# Classic cross-chain atomic-swap primitive. Two redemption paths:
# RECEIVER can CLAIM by revealing the preimage before DEADLINE;
# SENDER can REFUND after DEADLINE if no preimage was ever revealed.
echo ""
echo "135. complex/htlc_swap (hash-locked + time-locked atomic swap)"
dev_run dune exec --no-build cabol -- compile examples/complex/htlc_swap.cabol -o examples/complex/htlc_swap.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
HTLC_SENDER="11111111111111111111111111111111111111111111111111111111"
HTLC_RECEIVER="22222222222222222222222222222222222222222222222222222222"
HTLC_OTHER="33333333333333333333333333333333333333333333333333333333"
HTLC_PREIMAGE="73656372657400000000000000000000000000000000000000000000000000ff"
HTLC_WRONG="73656372657400000000000000000000000000000000000000000000000000fe"
HTLC_HASH=$(dev_run python3 -c "import hashlib; print(hashlib.sha256(bytes.fromhex('${HTLC_PREIMAGE}')).hexdigest())" 2>&1 | tail -1)
HTLC_DEADLINE=1000
HTLC_SCRIPT_HASH="abababababababababababababababababababababcafe11111111"
HTLC_ADDR="Constr 0 [Constr 1 [B #${HTLC_SCRIPT_HASH}], Constr 1 []]"
HTLC_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
HTLC_DATUM="Constr 0 [B #${HTLC_SENDER}, B #${HTLC_RECEIVER}, B #${HTLC_HASH}, I ${HTLC_DEADLINE}]"
HTLC_IN="Constr 0 [$HTLC_REF, Constr 0 [$HTLC_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${HTLC_DATUM}], Constr 1 []]]"
HTLC_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 1 [I 500], Constr 1 []]]"
HTLC_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 2000], Constr 1 []]]"
HTLC_VR_SPANS="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 1500], Constr 1 []]]"
htlc_ti () { echo "Constr 0 [List [$HTLC_IN], List [], List [], I 0, Map [], List [], Map [], ${1}, ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
htlc_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$HTLC_REF, Constr 0 [$HTLC_DATUM]]]))"; }
HTLC_RED_CLAIM="Constr 0 [I 0, B #${HTLC_PREIMAGE}]"
HTLC_RED_CLAIM_BAD="Constr 0 [I 0, B #${HTLC_WRONG}]"
HTLC_RED_REFUND="Constr 0 [I 1, B #${HTLC_PREIMAGE}]"

run_test "valid: CLAIM before deadline with valid preimage" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_BEFORE" "List [B #${HTLC_RECEIVER}]")" "$HTLC_RED_CLAIM")" true
run_test "valid: REFUND after deadline (sender signs)" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_AFTER" "List [B #${HTLC_SENDER}]")" "$HTLC_RED_REFUND")" true
run_test "invalid: CLAIM with wrong preimage" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_BEFORE" "List [B #${HTLC_RECEIVER}]")" "$HTLC_RED_CLAIM_BAD")" false
run_test "invalid: CLAIM tx-valid-to spans past DEADLINE" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_SPANS" "List [B #${HTLC_RECEIVER}]")" "$HTLC_RED_CLAIM")" false
run_test "invalid: CLAIM without receiver signature" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_BEFORE" "List [B #${HTLC_OTHER}]")" "$HTLC_RED_CLAIM")" false
run_test "invalid: REFUND before deadline reached" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_BEFORE" "List [B #${HTLC_SENDER}]")" "$HTLC_RED_REFUND")" false
run_test "invalid: REFUND without sender signature" "examples/complex/htlc_swap.uplc" \
  "$(htlc_ctx "$(htlc_ti "$HTLC_VR_AFTER" "List [B #${HTLC_OTHER}]")" "$HTLC_RED_REFUND")" false

# --- Test 136-137: CIP-68 reference NFT (datum-carrying NFT) ---
#
# Reference validator (SPENDING) + companion mint policy (MINTING).
# CIP-68 pairs a "reference" token (label 100) at a script with a
# "user" token (label 222) held by the owner. Wallets resolve the
# user-token metadata by looking up the reference's datum, so an
# admin update propagates everywhere without touching user UTxOs.
echo ""
echo "136. complex/cip68_reference (admin-only metadata updates)"
dev_run dune exec --no-build cabol -- compile examples/complex/cip68_reference.cabol -o examples/complex/cip68_reference.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CIP_HASH="abababababababababababababababababababababcafeaaaaaaaa"
CIP_POLICY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CIP_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CIP_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CIP_REF_NAME="000643b0424f524f"
CIP_USER_NAME="000de140424f524f"
CIP_NAME_OLD="4f4c44494d414745"
CIP_NAME_NEW="4e4557494d414745"
CIP_IMG_OLD="0000000000000000000000000000000000000000000000000000000000000001"
CIP_IMG_NEW="0000000000000000000000000000000000000000000000000000000000000002"
CIP_ADDR="Constr 0 [Constr 1 [B #${CIP_HASH}], Constr 1 []]"
CIP_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
CIP_DATUM_OLD="Constr 0 [B #${CIP_ADMIN}, B #${CIP_NAME_OLD}, B #${CIP_IMG_OLD}, I 7]"
CIP_DATUM_NEW="Constr 0 [B #${CIP_ADMIN}, B #${CIP_NAME_NEW}, B #${CIP_IMG_NEW}, I 8]"
CIP_DATUM_BAD_VER="Constr 0 [B #${CIP_ADMIN}, B #${CIP_NAME_NEW}, B #${CIP_IMG_NEW}, I 99]"
CIP_IN_REF="Constr 0 [$CIP_REF, Constr 0 [$CIP_ADDR, Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I 1)])], Constr 2 [$CIP_DATUM_OLD], Constr 1 []]]"
CIP_OUT_REF="Constr 0 [$CIP_ADDR, Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I 1)])], Constr 2 [$CIP_DATUM_NEW], Constr 1 []]"
CIP_OUT_REF_BV="Constr 0 [$CIP_ADDR, Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I 1)])], Constr 2 [$CIP_DATUM_BAD_VER], Constr 1 []]"
CIP_RED_UPDATE="Constr 0 [I 0, B #${CIP_NAME_NEW}, B #${CIP_IMG_NEW}]"
cip_ref_ti () { echo "Constr 0 [List [$CIP_IN_REF], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cip_ref_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$CIP_REF, Constr 0 [$CIP_DATUM_OLD]]]))"; }

run_test "valid: UPDATE-METADATA admin signs (version bump)" "examples/complex/cip68_reference.uplc" \
  "$(cip_ref_ctx "$(cip_ref_ti "List [$CIP_OUT_REF]" "List [B #${CIP_ADMIN}]")" "$CIP_RED_UPDATE")" true
run_test "invalid: UPDATE-METADATA without admin signature" "examples/complex/cip68_reference.uplc" \
  "$(cip_ref_ctx "$(cip_ref_ti "List [$CIP_OUT_REF]" "List [B #${CIP_OTHER}]")" "$CIP_RED_UPDATE")" false
run_test "invalid: UPDATE-METADATA wrong version bump" "examples/complex/cip68_reference.uplc" \
  "$(cip_ref_ctx "$(cip_ref_ti "List [$CIP_OUT_REF_BV]" "List [B #${CIP_ADMIN}]")" "$CIP_RED_UPDATE")" false
run_test "invalid: UPDATE-METADATA no continuing reference output" "examples/complex/cip68_reference.uplc" \
  "$(cip_ref_ctx "$(cip_ref_ti "List []" "List [B #${CIP_ADMIN}]")" "$CIP_RED_UPDATE")" false

echo ""
echo "137. complex/cip68_mint (reference + user token pair policy)"
dev_run dune exec --no-build cabol -- compile examples/complex/cip68_mint.cabol -o examples/complex/cip68_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CIP_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
CIP_USER_ADDR="Constr 0 [Constr 0 [B #${CIP_OTHER}], Constr 1 []]"
CIP_USER_IN="Constr 0 [$CIP_USER_REF, Constr 0 [$CIP_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
CIP_MINT_PAIR="Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I 1), (B #${CIP_USER_NAME}, I 1)])]"
CIP_MINT_REF_ONLY="Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I 1)])]"
CIP_MINT_USER_BURN="Map [(B #${CIP_POLICY}, Map [(B #${CIP_USER_NAME}, I -1)])]"
CIP_MINT_REF_BURN="Map [(B #${CIP_POLICY}, Map [(B #${CIP_REF_NAME}, I -1)])]"
CIP_RED_MINT="Constr 0 [I 0]"
CIP_RED_BURN="Constr 0 [I 1]"
cip_m_ti () { echo "Constr 0 [List [$CIP_USER_IN], List [], List [], I 0, ${1}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cip_m_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 0 [B #${CIP_POLICY}]]))"; }

run_test "valid: MINT-PAIR (one reference + one user)" "examples/complex/cip68_mint.uplc" \
  "$(cip_m_ctx "$(cip_m_ti "$CIP_MINT_PAIR")" "$CIP_RED_MINT")" true
run_test "invalid: MINT-PAIR with only reference token" "examples/complex/cip68_mint.uplc" \
  "$(cip_m_ctx "$(cip_m_ti "$CIP_MINT_REF_ONLY")" "$CIP_RED_MINT")" false
run_test "valid: BURN-USER unconditional" "examples/complex/cip68_mint.uplc" \
  "$(cip_m_ctx "$(cip_m_ti "$CIP_MINT_USER_BURN")" "$CIP_RED_BURN")" true
run_test "invalid: BURN-USER attempts to burn reference token" "examples/complex/cip68_mint.uplc" \
  "$(cip_m_ctx "$(cip_m_ti "$CIP_MINT_REF_BURN")" "$CIP_RED_BURN")" false

# --- Test 138-139: bridge_attest + bridge_mint (Wormhole-style) ---
#
# N-of-N threshold ed25519 oracle. Pairs with lido_oracle as
# "different sig scheme, same on-chain shape" — Lido uses BLS
# aggregate; this uses discrete threshold sigs (matches real
# Wormhole / LayerZero attester / Axelar TSS designs).
echo ""
echo "138. complex/bridge_attest (Wormhole-style N-of-N ed25519)"
dev_run dune exec --no-build cabol -- compile examples/complex/bridge_attest.cabol -o examples/complex/bridge_attest.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
BR_HASH="abababababababababababababababababababababcafebbbbbbbb"
BR_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
BR_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
BR_GK0="8a88e3dd7409f195fd52db2d3cba5d72ca6709bf1d94121bf3748801b40f6f5c"
BR_GK1="8139770ea87d175f56a35466c34c7ecccb8d8a91b4ee37a25df60f5b8fc9b394"
BR_GK2="ed4928c628d1c2c6eae90338905995612959273a5c63f93636c14614ac8737d1"
BR_MSG="deadbeef00000000000000000000000000000000000000000000000000000000"
BR_MSG_SHA="561c9f2cc0e720388ff4e57611e7bce3d0b3d5b44563b15486646372b0f4ffc9"
BR_SIG0="d084f4f7a48159611b8378a157d933e635f09241456f328a6e7658dc25c1b45aefa9beff7ab796d15a5077e42721b8ebab974e3d7bc714735255fa67fbb90300"
BR_SIG1="11fa486f98fdda4b774b23b65c58f8072c7c72914194903aceedcd90003437cc52d2993eb2e1a4d79b83d7e655fd8f0502d265bb03078541cab8a509063b8b03"
BR_SIG2="2aa37d03904af395dce9410131b0be122c33f4281a9355572d36d4ceecce3a11cb5b08d47daee0923176b5a02682a03a47ff59f5cc17a1fe7a60e2f2ee89a50b"
BR_SIG0_OFF="0a85d8ba7f48b5d10e92e7ab352ab73a9b1c747ebea4fb5f58f2795b816dec22400f11637fb00af216c52929863fa5b10e88fdda47ba145c178f160fe860730b"
BR_Z32="0000000000000000000000000000000000000000000000000000000000000000"
BR_Z64="00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
BR_NEW_GK0="1111111111111111111111111111111111111111111111111111111111111111"
BR_NEW_GK1="2222222222222222222222222222222222222222222222222222222222222222"
BR_NEW_GK2="3333333333333333333333333333333333333333333333333333333333333333"
BR_ADDR="Constr 0 [Constr 1 [B #${BR_HASH}], Constr 1 []]"
BR_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
BR_DATUM_INIT="Constr 0 [B #${BR_ADMIN}, I 2, B #${BR_GK0}, B #${BR_GK1}, B #${BR_GK2}, B #${BR_Z32}, I 5]"
BR_DATUM_ATT="Constr 0 [B #${BR_ADMIN}, I 2, B #${BR_GK0}, B #${BR_GK1}, B #${BR_GK2}, B #${BR_MSG_SHA}, I 6]"
BR_DATUM_ROT="Constr 0 [B #${BR_ADMIN}, I 3, B #${BR_NEW_GK0}, B #${BR_NEW_GK1}, B #${BR_NEW_GK2}, B #${BR_Z32}, I 5]"
BR_DATUM_ATT_BAD_T="Constr 0 [B #${BR_ADMIN}, I 1, B #${BR_GK0}, B #${BR_GK1}, B #${BR_GK2}, B #${BR_MSG_SHA}, I 6]"
BR_DATUM_ATT_BAD_N="Constr 0 [B #${BR_ADMIN}, I 2, B #${BR_GK0}, B #${BR_GK1}, B #${BR_GK2}, B #${BR_MSG_SHA}, I 99]"
BR_IN="Constr 0 [$BR_REF, Constr 0 [$BR_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${BR_DATUM_INIT}], Constr 1 []]]"
br_out () { echo "Constr 0 [$BR_ADDR, Map [(B #, Map [(B #, I 2000000)])], Constr 2 [${1}], Constr 1 []]"; }
br_ti () { echo "Constr 0 [List [$BR_IN], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
br_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$BR_REF, Constr 0 [$BR_DATUM_INIT]]]))"; }
BR_OUT_ATT=$(br_out "$BR_DATUM_ATT")
BR_OUT_ROT=$(br_out "$BR_DATUM_ROT")
BR_OUT_ATT_BAD_T=$(br_out "$BR_DATUM_ATT_BAD_T")
BR_OUT_ATT_BAD_N=$(br_out "$BR_DATUM_ATT_BAD_N")
BR_RED_A3="Constr 0 [I 0, B #${BR_MSG}, I 1, B #${BR_SIG0}, I 1, B #${BR_SIG1}, I 1, B #${BR_SIG2}, I 0, B #${BR_Z32}, B #${BR_Z32}, B #${BR_Z32}]"
BR_RED_A2="Constr 0 [I 0, B #${BR_MSG}, I 1, B #${BR_SIG0}, I 1, B #${BR_SIG1}, I 0, B #${BR_Z64}, I 0, B #${BR_Z32}, B #${BR_Z32}, B #${BR_Z32}]"
BR_RED_A1="Constr 0 [I 0, B #${BR_MSG}, I 1, B #${BR_SIG0}, I 0, B #${BR_Z64}, I 0, B #${BR_Z64}, I 0, B #${BR_Z32}, B #${BR_Z32}, B #${BR_Z32}]"
BR_RED_FAKE="Constr 0 [I 0, B #${BR_MSG}, I 1, B #${BR_SIG0_OFF}, I 1, B #${BR_SIG1}, I 0, B #${BR_Z64}, I 0, B #${BR_Z32}, B #${BR_Z32}, B #${BR_Z32}]"
BR_RED_SWAP="Constr 0 [I 0, B #${BR_MSG}, I 0, B #${BR_Z64}, I 1, B #${BR_SIG0}, I 1, B #${BR_SIG2}, I 0, B #${BR_Z32}, B #${BR_Z32}, B #${BR_Z32}]"
BR_RED_ROT="Constr 0 [I 1, B #${BR_MSG}, I 0, B #${BR_Z64}, I 0, B #${BR_Z64}, I 0, B #${BR_Z64}, I 3, B #${BR_NEW_GK0}, B #${BR_NEW_GK1}, B #${BR_NEW_GK2}]"
BR_RED_ROT_T0="Constr 0 [I 1, B #${BR_MSG}, I 0, B #${BR_Z64}, I 0, B #${BR_Z64}, I 0, B #${BR_Z64}, I 0, B #${BR_NEW_GK0}, B #${BR_NEW_GK1}, B #${BR_NEW_GK2}]"
BR_DATUM_ROT_T0="Constr 0 [B #${BR_ADMIN}, I 0, B #${BR_NEW_GK0}, B #${BR_NEW_GK1}, B #${BR_NEW_GK2}, B #${BR_Z32}, I 5]"
BR_OUT_ROT_T0=$(br_out "$BR_DATUM_ROT_T0")
BR_SIGS_ADMIN="List [B #${BR_ADMIN}]"
BR_SIGS_OTHER="List [B #${BR_OTHER}]"
BR_SIGS_EMPTY="List []"

run_test "valid: ATTEST 3-of-3 (above threshold)" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT]" "$BR_SIGS_EMPTY")" "$BR_RED_A3")" true
run_test "valid: ATTEST 2-of-3 (meets threshold=2)" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT]" "$BR_SIGS_EMPTY")" "$BR_RED_A2")" true
run_test "invalid: ATTEST 1-of-3 (below threshold)" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT]" "$BR_SIGS_EMPTY")" "$BR_RED_A1")" false
run_test "invalid: ATTEST guardian 0 sig over wrong message" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT]" "$BR_SIGS_EMPTY")" "$BR_RED_FAKE")" false
run_test "invalid: ATTEST guardian 0 sig placed at index 1 (pk mismatch)" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT]" "$BR_SIGS_EMPTY")" "$BR_RED_SWAP")" false
run_test "invalid: ATTEST mutates threshold in continuing datum" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT_BAD_T]" "$BR_SIGS_EMPTY")" "$BR_RED_A3")" false
run_test "invalid: ATTEST skips nonce" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ATT_BAD_N]" "$BR_SIGS_EMPTY")" "$BR_RED_A3")" false
run_test "valid: ROTATE-GUARDIANS admin signs" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ROT]" "$BR_SIGS_ADMIN")" "$BR_RED_ROT")" true
run_test "invalid: ROTATE-GUARDIANS without admin sig" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ROT]" "$BR_SIGS_OTHER")" "$BR_RED_ROT")" false
run_test "invalid: ROTATE-GUARDIANS with threshold=0" "examples/complex/bridge_attest.uplc" \
  "$(br_ctx "$(br_ti "List [$BR_OUT_ROT_T0]" "$BR_SIGS_ADMIN")" "$BR_RED_ROT_T0")" false

# --- Test 139: bridge_mint (positive mint gated on bridge spend) ---
echo ""
echo "139. complex/bridge_mint (gated on bridge UTxO spend)"
dev_run dune exec --no-build cabol -- compile examples/complex/bridge_mint.cabol -o examples/complex/bridge_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
BR_BT_POLICY="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
BR_BT_NAME="4254"  # "BT"
BR_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
BR_USER_ADDR="Constr 0 [Constr 0 [B #${BR_OTHER}], Constr 1 []]"
BR_USER_IN="Constr 0 [$BR_USER_REF, Constr 0 [$BR_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
BR_MINT_POS="Map [(B #${BR_BT_POLICY}, Map [(B #${BR_BT_NAME}, I 1000)])]"
BR_BURN_NEG="Map [(B #${BR_BT_POLICY}, Map [(B #${BR_BT_NAME}, I -500)])]"
br_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
br_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${BR_BT_POLICY}]]))"; }

run_test "valid: bridge mint 1000 with bridge UTxO spend" "examples/complex/bridge_mint.uplc" \
  "$(br_m_ctx "$(br_m_ti "List [$BR_IN]" "$BR_MINT_POS")")" true
run_test "invalid: bridge mint 1000 without bridge UTxO spend" "examples/complex/bridge_mint.uplc" \
  "$(br_m_ctx "$(br_m_ti "List [$BR_USER_IN]" "$BR_MINT_POS")")" false
run_test "valid: bridge burn -500 unconditional" "examples/complex/bridge_mint.uplc" \
  "$(br_m_ctx "$(br_m_ti "List [$BR_USER_IN]" "$BR_BURN_NEG")")" true

# --- Test 140: complex/conway_dao_voting (DRep VotingScript) ---
echo ""
echo "140. complex/conway_dao_voting (token-gated Conway DRep vote)"
dev_run dune exec --no-build cabol -- compile examples/complex/conway_dao_voting.cabol -o examples/complex/conway_dao_voting.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
DREP_HASH="abababababababababababababababababababababcafecccccccccc"
GOV_POLICY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
GOV_NAME="474f5654"
GOV_USER_PKH="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
GOV_INPUT_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
GOV_INPUT_ADDR="Constr 0 [Constr 0 [B #${GOV_USER_PKH}], Constr 1 []]"
GOV_INPUT_WITH="Constr 0 [$GOV_INPUT_REF, Constr 0 [$GOV_INPUT_ADDR, Map [(B #${GOV_POLICY}, Map [(B #${GOV_NAME}, I 1)])], Constr 0 [], Constr 1 []]]"
GOV_INPUT_WITHOUT="Constr 0 [$GOV_INPUT_REF, Constr 0 [$GOV_INPUT_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 0 [], Constr 1 []]]"
gov_ti () { echo "Constr 0 [List [$1], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
GOV_VOTER="Constr 2 [Constr 1 [B #${DREP_HASH}]]"
GOV_RED="Constr 0 [B #${GOV_POLICY}, B #${GOV_NAME}]"
gov_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 4 [$GOV_VOTER]]))"; }

run_test "valid: DRep vote with controlling token spent" "examples/complex/conway_dao_voting.uplc" \
  "$(gov_ctx "$(gov_ti "$GOV_INPUT_WITH")" "$GOV_RED")" true
run_test "invalid: DRep vote without controlling token" "examples/complex/conway_dao_voting.uplc" \
  "$(gov_ctx "$(gov_ti "$GOV_INPUT_WITHOUT")" "$GOV_RED")" false

# --- Test 141-142: bonding curve sale + mint ---
#
# Linear bonding curve: price(supply) = SLOPE * supply + BASE.
# Closed-form cost via the linear-sequence sum, cross-multiplied
# to keep the validator division-free. Test fixtures use
# SLOPE=1, BASE=1000, so the BUY/SELL prices are exact integers
# (sum of arithmetic progression).
echo ""
echo "141. complex/bonding_curve_sale (linear curve BUY + SELL)"
dev_run dune exec --no-build cabol -- compile examples/complex/bonding_curve_sale.cabol -o examples/complex/bonding_curve_sale.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
BC_HASH="abababababababababababababababababababababcafedddddddd"
BC_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
BC_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
BC_POL="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
BC_NAME="42544358"
BC_ADDR="Constr 0 [Constr 1 [B #${BC_HASH}], Constr 1 []]"
BC_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
# State at supply=10, pool=10045
BC_DATUM_10="Constr 0 [B #${BC_ADMIN}, B #${BC_POL}, B #${BC_NAME}, I 1, I 1000, I 10, I 10045]"
# State at supply=15, pool=15105 (after BUY 5)
BC_DATUM_15="Constr 0 [B #${BC_ADMIN}, B #${BC_POL}, B #${BC_NAME}, I 1, I 1000, I 15, I 15105]"
BC_IN_10="Constr 0 [$BC_REF, Constr 0 [$BC_ADDR, Map [(B #, Map [(B #, I 10045)])], Constr 2 [${BC_DATUM_10}], Constr 1 []]]"
BC_IN_15="Constr 0 [$BC_REF, Constr 0 [$BC_ADDR, Map [(B #, Map [(B #, I 15105)])], Constr 2 [${BC_DATUM_15}], Constr 1 []]]"
bc_out () { echo "Constr 0 [$BC_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
bc_mint () { echo "Map [(B #${BC_POL}, Map [(B #${BC_NAME}, I ${1})])]"; }
bc_ti () { echo "Constr 0 [${1}, List [], ${2}, I 0, ${3}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
bc_ctx_buy () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$BC_REF, Constr 0 [$BC_DATUM_10]]]))"; }
bc_ctx_sell () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$BC_REF, Constr 0 [$BC_DATUM_15]]]))"; }

BC_OUT_BUY=$(bc_out "$BC_DATUM_15" 15105)
BC_OUT_SELL=$(bc_out "$BC_DATUM_10" 10045)
BC_RED_BUY_OK="Constr 0 [I 0, I 5, I 5060]"
BC_RED_BUY_BAD="Constr 0 [I 0, I 5, I 5061]"
BC_RED_SELL_OK="Constr 0 [I 1, I 5, I 5060]"
BC_RED_SELL_BIG="Constr 0 [I 1, I 100, I 5060]"

run_test "valid: BUY 5 tokens (sum 10..14 + 5*1000 = 5060)" "examples/complex/bonding_curve_sale.uplc" \
  "$(bc_ctx_buy "$(bc_ti "List [$BC_IN_10]" "List [$BC_OUT_BUY]" "$(bc_mint 5)")" "$BC_RED_BUY_OK")" true
run_test "valid: SELL 5 tokens at supply=15 (refund 5060)" "examples/complex/bonding_curve_sale.uplc" \
  "$(bc_ctx_sell "$(bc_ti "List [$BC_IN_15]" "List [$BC_OUT_SELL]" "$(bc_mint -5)")" "$BC_RED_SELL_OK")" true
run_test "invalid: BUY off-curve price (off by 1)" "examples/complex/bonding_curve_sale.uplc" \
  "$(bc_ctx_buy "$(bc_ti "List [$BC_IN_10]" "List [$BC_OUT_BUY]" "$(bc_mint 5)")" "$BC_RED_BUY_BAD")" false
run_test "invalid: BUY mint mismatch (claim 5 mint 4)" "examples/complex/bonding_curve_sale.uplc" \
  "$(bc_ctx_buy "$(bc_ti "List [$BC_IN_10]" "List [$BC_OUT_BUY]" "$(bc_mint 4)")" "$BC_RED_BUY_OK")" false
run_test "invalid: SELL exceeds outstanding supply" "examples/complex/bonding_curve_sale.uplc" \
  "$(bc_ctx_sell "$(bc_ti "List [$BC_IN_15]" "List [$BC_OUT_SELL]" "$(bc_mint -100)")" "$BC_RED_SELL_BIG")" false

# --- Test 142: bonding_curve_mint ---
echo ""
echo "142. complex/bonding_curve_mint (gated on pool spend)"
dev_run dune exec --no-build cabol -- compile examples/complex/bonding_curve_mint.cabol -o examples/complex/bonding_curve_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
BC_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
BC_USER_ADDR="Constr 0 [Constr 0 [B #${BC_OTHER}], Constr 1 []]"
BC_USER_IN="Constr 0 [$BC_USER_REF, Constr 0 [$BC_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
bc_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
bc_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${BC_POL}]]))"; }

run_test "valid: token mint with pool UTxO spend" "examples/complex/bonding_curve_mint.uplc" \
  "$(bc_m_ctx "$(bc_m_ti "List [$BC_IN_10]" "$(bc_mint 5)")")" true
run_test "invalid: token mint without pool spend" "examples/complex/bonding_curve_mint.uplc" \
  "$(bc_m_ctx "$(bc_m_ti "List [$BC_USER_IN]" "$(bc_mint 5)")")" false

# --- Test 143: hydra_channel (CLOSE / CONTEST / FANOUT) ---
#
# Stripped Hydra Head — the on-chain endgame for a 3-party
# off-chain payment channel. CLOSE locks in the latest mutually-
# signed snapshot and starts a contestation window. CONTEST lets
# anyone post a newer signed snapshot during the window. FANOUT
# consumes the channel UTxO after the window closes; UTxO
# distribution to participants happens via the tx outputs and is
# off-scope for the demo.
echo ""
echo "143. complex/hydra_channel (Hydra-style 3-party CLOSE/CONTEST/FANOUT)"
dev_run dune exec --no-build cabol -- compile examples/complex/hydra_channel.cabol -o examples/complex/hydra_channel.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
HY_HASH="abababababababababababababababababababababcafeeeeeeeeeee"
HY_ID="11223344556677889900aabbccddeeff11223344556677889900aabb"
HY_PK0="b533d8ad9fcfbdde0b481c1b334ddc3c53412fd614564e7e5afd020368d382c3"
HY_PK1="bc7cbcb5636375fa1d82434d466724d92377f53b980695dd49d26d0ce12205a5"
HY_PK2="65e8f9b0bc6eae124169f0576f97362d295a8cf5f770b45e14357ce647d33eec"
HY_DIG1="1111111111111111111111111111111111111111111111111111111111111111"
HY_DIG2="2222222222222222222222222222222222222222222222222222222222222222"
HY_Z32="0000000000000000000000000000000000000000000000000000000000000000"
HY_Z64="00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
HY_V1S0="667e28293384ce1728c23bf2bd1d208af61f0911ce13e8e94295427f72b64cc1be399fdee78e406cfab7229d2c12b5a7b53b00f4099dc195017492aad3307400"
HY_V1S1="9a1c5e1142549930501d08a4200fb6d12145a774aaece6e2893f2f02be332ecd6ab2dc60c5cf3cbcb39e47a27ecbd38c812fd1d990db99a7ace22eaed5271f02"
HY_V1S2="2a71e67c59b0595a2f78f17c0b660e6a83a2dad8fcc31e32c0733240dab23d01a95681c97946aeb62524052c68cbb581c22bb785f9759e7e8117ab0c75996b01"
HY_V2S0="8e7717b76a34fae81f3148d27922cf93d5c4889c26d565a98ea0e8d31cd24db6da3670ddb9ae8b2cc35d802f4a93bbd9a4fb3fbfa07fc5bc1305b365c074a803"
HY_V2S1="526bfaba693c1763392cd2a8a19da6a874201406ee19878bd18b2540826e31f36e2a94b316997ec380b8f44ab103c5f3b12d511393cb2adecc603beb3b65ff0c"
HY_V2S2="a6cc459ff57661bb5193f666bc294c90b95fc5647588b7fad5e1e1683ef327261a32277aff4524d6730e82edc0346442a0acffe3e40fc1e7520a566daa10d402"
HY_ADDR="Constr 0 [Constr 1 [B #${HY_HASH}], Constr 1 []]"
HY_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
HY_DATUM_OPEN="Constr 0 [B #${HY_ID}, B #${HY_PK0}, B #${HY_PK1}, B #${HY_PK2}, I 0, I 0, B #${HY_Z32}, I 0]"
HY_DATUM_CLOSED_V1="Constr 0 [B #${HY_ID}, B #${HY_PK0}, B #${HY_PK1}, B #${HY_PK2}, I 1, I 1, B #${HY_DIG1}, I 600]"
HY_DATUM_CLOSED_V2="Constr 0 [B #${HY_ID}, B #${HY_PK0}, B #${HY_PK1}, B #${HY_PK2}, I 1, I 2, B #${HY_DIG2}, I 600]"
HY_IN_OPEN="Constr 0 [$HY_REF, Constr 0 [$HY_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${HY_DATUM_OPEN}], Constr 1 []]]"
HY_IN_CLOSED="Constr 0 [$HY_REF, Constr 0 [$HY_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${HY_DATUM_CLOSED_V1}], Constr 1 []]]"
HY_OUT_V1="Constr 0 [$HY_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${HY_DATUM_CLOSED_V1}], Constr 1 []]"
HY_OUT_V2="Constr 0 [$HY_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${HY_DATUM_CLOSED_V2}], Constr 1 []]"
HY_VR_CLOSE="Constr 0 [Constr 0 [Constr 1 [I 400], Constr 1 []], Constr 0 [Constr 1 [I 500], Constr 1 []]]"
HY_VR_CONTEST="Constr 0 [Constr 0 [Constr 1 [I 550], Constr 1 []], Constr 0 [Constr 1 [I 599], Constr 1 []]]"
HY_VR_FANOUT="Constr 0 [Constr 0 [Constr 1 [I 601], Constr 1 []], Constr 0 [Constr 1 [I 700], Constr 1 []]]"
hy_ti_open () { echo "Constr 0 [List [$HY_IN_OPEN], List [], ${1}, I 0, Map [], List [], Map [], ${2}, List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
hy_ti_closed () { echo "Constr 0 [List [$HY_IN_CLOSED], List [], ${1}, I 0, Map [], List [], Map [], ${2}, List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
hy_ctx_open () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$HY_REF, Constr 0 [$HY_DATUM_OPEN]]]))"; }
hy_ctx_closed () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$HY_REF, Constr 0 [$HY_DATUM_CLOSED_V1]]]))"; }
HY_RED_CLOSE_V1="Constr 0 [I 0, I 1, B #${HY_DIG1}, B #${HY_V1S0}, B #${HY_V1S1}, B #${HY_V1S2}]"
HY_RED_CONTEST_V2="Constr 0 [I 1, I 2, B #${HY_DIG2}, B #${HY_V2S0}, B #${HY_V2S1}, B #${HY_V2S2}]"
HY_RED_FANOUT="Constr 0 [I 2, I 0, B #${HY_Z32}, B #${HY_Z64}, B #${HY_Z64}, B #${HY_Z64}]"
HY_RED_CLOSE_BAD="Constr 0 [I 0, I 1, B #${HY_DIG1}, B #${HY_V2S0}, B #${HY_V1S1}, B #${HY_V1S2}]"
HY_RED_CONTEST_STALE="Constr 0 [I 1, I 1, B #${HY_DIG1}, B #${HY_V1S0}, B #${HY_V1S1}, B #${HY_V1S2}]"

run_test "valid: CLOSE with 3-of-3 valid party sigs" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_open "$(hy_ti_open "List [$HY_OUT_V1]" "$HY_VR_CLOSE")" "$HY_RED_CLOSE_V1")" true
run_test "valid: CONTEST with newer snapshot (v2)" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_closed "$(hy_ti_closed "List [$HY_OUT_V2]" "$HY_VR_CONTEST")" "$HY_RED_CONTEST_V2")" true
run_test "valid: FANOUT after CONTEST-DEADLINE" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_closed "$(hy_ti_closed "List []" "$HY_VR_FANOUT")" "$HY_RED_FANOUT")" true
run_test "invalid: CLOSE with one bad participant sig" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_open "$(hy_ti_open "List [$HY_OUT_V1]" "$HY_VR_CLOSE")" "$HY_RED_CLOSE_BAD")" false
run_test "invalid: CONTEST with stale snapshot version" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_closed "$(hy_ti_closed "List [$HY_OUT_V1]" "$HY_VR_CONTEST")" "$HY_RED_CONTEST_STALE")" false
run_test "invalid: FANOUT before CONTEST-DEADLINE passes" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_closed "$(hy_ti_closed "List []" "$HY_VR_CONTEST")" "$HY_RED_FANOUT")" false
run_test "invalid: CONTEST after CONTEST-DEADLINE closed" "examples/complex/hydra_channel.uplc" \
  "$(hy_ctx_closed "$(hy_ti_closed "List [$HY_OUT_V2]" "$HY_VR_FANOUT")" "$HY_RED_CONTEST_V2")" false

# --- Test 144: flash_loan_pool (atomic flash loan) ---
#
# Classic DeFi flash-loan primitive in UTxO style: borrowing
# AMOUNT is "free" within the same transaction so long as the
# continuing pool output restores POOL-BALANCE + FEE. If the
# borrower fails to repay, the validator rejects and the entire
# tx is undone — no callback machinery required (Cardano's
# atomic UTxO model handles it).
echo ""
echo "144. complex/flash_loan_pool (atomic flash loan + admin withdraw)"
dev_run dune exec --no-build cabol -- compile examples/complex/flash_loan_pool.cabol -o examples/complex/flash_loan_pool.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
FL_HASH="abababababababababababababababababababababcafefff1000100"
FL_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
FL_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
FL_ADDR="Constr 0 [Constr 1 [B #${FL_HASH}], Constr 1 []]"
FL_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
FL_DATUM_INIT="Constr 0 [B #${FL_ADMIN}, I 30, I 1000000]"
FL_DATUM_FLASHED="Constr 0 [B #${FL_ADMIN}, I 30, I 1000030]"
FL_DATUM_WD="Constr 0 [B #${FL_ADMIN}, I 30, I 500000]"
FL_DATUM_NOFEE_OUT="Constr 0 [B #${FL_ADMIN}, I 30, I 1000000]"
FL_DATUM_TOOBIG_OUT="Constr 0 [B #${FL_ADMIN}, I 30, I 1006000]"
FL_IN="Constr 0 [$FL_REF, Constr 0 [$FL_ADDR, Map [(B #, Map [(B #, I 1000000)])], Constr 2 [${FL_DATUM_INIT}], Constr 1 []]]"
fl_out () { echo "Constr 0 [$FL_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
fl_ti () { echo "Constr 0 [List [$FL_IN], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
fl_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$FL_REF, Constr 0 [$FL_DATUM_INIT]]]))"; }
FL_OUT_FLASH=$(fl_out "$FL_DATUM_FLASHED" 1000030)
FL_OUT_WD=$(fl_out "$FL_DATUM_WD" 500000)
FL_OUT_NOFEE=$(fl_out "$FL_DATUM_NOFEE_OUT" 1000000)
FL_OUT_TOOBIG=$(fl_out "$FL_DATUM_TOOBIG_OUT" 1006000)
FL_RED_FLASH="Constr 0 [I 0, I 10000, I 30]"
FL_RED_FLASH_NOFEE="Constr 0 [I 0, I 10000, I 0]"
FL_RED_FLASH_TOOBIG="Constr 0 [I 0, I 2000000, I 6000]"
FL_RED_WD="Constr 0 [I 1, I 500000, I 0]"
FL_RED_WD_TOOBIG="Constr 0 [I 1, I 2000000, I 0]"
FL_SIG_ADMIN="List [B #${FL_ADMIN}]"
FL_SIG_OTHER="List [B #${FL_OTHER}]"
FL_SIG_EMPTY="List []"

run_test "valid: FLASH 10k lovelace, repay 10030 (fee 30bps)" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_FLASH]" "$FL_SIG_EMPTY")" "$FL_RED_FLASH")" true
run_test "valid: WITHDRAW 500k admin signs" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_WD]" "$FL_SIG_ADMIN")" "$FL_RED_WD")" true
run_test "invalid: FLASH without paying FEE" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_NOFEE]" "$FL_SIG_EMPTY")" "$FL_RED_FLASH_NOFEE")" false
run_test "invalid: FLASH amount exceeds pool reserves" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_TOOBIG]" "$FL_SIG_EMPTY")" "$FL_RED_FLASH_TOOBIG")" false
run_test "invalid: FLASH with no continuing pool output" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List []" "$FL_SIG_EMPTY")" "$FL_RED_FLASH")" false
run_test "invalid: WITHDRAW without admin signature" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_WD]" "$FL_SIG_OTHER")" "$FL_RED_WD")" false
run_test "invalid: WITHDRAW amount exceeds pool" "examples/complex/flash_loan_pool.uplc" \
  "$(fl_ctx "$(fl_ti "List [$FL_OUT_WD]" "$FL_SIG_ADMIN")" "$FL_RED_WD_TOOBIG")" false

# --- Test 145: joint_escrow (2-party joint custody + timeout) ---
#
# Two-party escrow that releases on both-party signature OR
# refunds to sender after a timeout deadline. Distinct from
# escrow_arbitration (3-party with arbiter) and htlc_swap
# (hash-locked).
echo ""
echo "145. complex/joint_escrow (2-party joint custody + timeout)"
dev_run dune exec --no-build cabol -- compile examples/complex/joint_escrow.cabol -o examples/complex/joint_escrow.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
JE_HASH="abababababababababababababababababababababcafe00000ab1"
JE_SEND="11111111111111111111111111111111111111111111111111111111"
JE_RECV="22222222222222222222222222222222222222222222222222222222"
JE_OTH="33333333333333333333333333333333333333333333333333333333"
JE_SEND_ADDR="Constr 0 [Constr 0 [B #${JE_SEND}], Constr 1 []]"
JE_RECV_ADDR="Constr 0 [Constr 0 [B #${JE_RECV}], Constr 1 []]"
JE_ADDR="Constr 0 [Constr 1 [B #${JE_HASH}], Constr 1 []]"
JE_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
JE_DATUM="Constr 0 [B #${JE_SEND}, B #${JE_RECV}, I 5000000, I 1000]"
JE_IN="Constr 0 [$JE_REF, Constr 0 [$JE_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 2 [${JE_DATUM}], Constr 1 []]]"
je_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
JE_OUT_R=$(je_pay "$JE_RECV_ADDR" 5000000)
JE_OUT_S=$(je_pay "$JE_SEND_ADDR" 5000000)
JE_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 100], Constr 1 []], Constr 0 [Constr 1 [I 500], Constr 1 []]]"
JE_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 2000], Constr 1 []]]"
je_ti () { echo "Constr 0 [List [$JE_IN], List [], ${1}, I 0, Map [], List [], Map [], ${2}, ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
je_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$JE_REF, Constr 0 [$JE_DATUM]]]))"; }
JE_RED_REL="Constr 0 [I 0]"
JE_RED_TIM="Constr 0 [I 1]"
JE_SIGS_BOTH="List [B #${JE_SEND}, B #${JE_RECV}]"
JE_SIGS_SEND="List [B #${JE_SEND}]"
JE_SIGS_RECV="List [B #${JE_RECV}]"
JE_SIGS_OTH="List [B #${JE_OTH}]"

run_test "valid: JOINT-RELEASE both parties sign" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_R]" "$JE_VR_BEFORE" "$JE_SIGS_BOTH")" "$JE_RED_REL")" true
run_test "invalid: JOINT-RELEASE only sender signs" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_R]" "$JE_VR_BEFORE" "$JE_SIGS_SEND")" "$JE_RED_REL")" false
run_test "invalid: JOINT-RELEASE only receiver signs" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_R]" "$JE_VR_BEFORE" "$JE_SIGS_RECV")" "$JE_RED_REL")" false
run_test "invalid: JOINT-RELEASE without paying receiver" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List []" "$JE_VR_BEFORE" "$JE_SIGS_BOTH")" "$JE_RED_REL")" false
run_test "valid: TIMEOUT-REFUND after deadline sender signs" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_S]" "$JE_VR_AFTER" "$JE_SIGS_SEND")" "$JE_RED_TIM")" true
run_test "invalid: TIMEOUT-REFUND before deadline reached" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_S]" "$JE_VR_BEFORE" "$JE_SIGS_SEND")" "$JE_RED_TIM")" false
run_test "invalid: TIMEOUT-REFUND without sender signature" "examples/complex/joint_escrow.uplc" \
  "$(je_ctx "$(je_ti "List [$JE_OUT_S]" "$JE_VR_AFTER" "$JE_SIGS_OTH")" "$JE_RED_TIM")" false

# --- Test 146: subscription (recurring payment + cancel) ---
#
# Provider claims discrete N-period payments at a time; subscriber
# can CANCEL at any time and reclaim the unclaimed pool balance.
# Distinct from existing linear_vesting / vesting_cliff in that
# the schedule is period-discrete and there is a cancel escape.
echo ""
echo "146. complex/subscription (recurring payment + cancel)"
dev_run dune exec --no-build cabol -- compile examples/complex/subscription.cabol -o examples/complex/subscription.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
S_HASH="abababababababababababababababababababababcafe55ab15001f"
S_PROV="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
S_SUBR="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
S_OTH="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
S_PROV_ADDR="Constr 0 [Constr 0 [B #${S_PROV}], Constr 1 []]"
S_SUBR_ADDR="Constr 0 [Constr 0 [B #${S_SUBR}], Constr 1 []]"
S_ADDR="Constr 0 [Constr 1 [B #${S_HASH}], Constr 1 []]"
S_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
# Datum: PROV, SUBR, PERIOD-LENGTH=100, AMOUNT-PER-PERIOD=50, LAST-CLAIM=1000, POOL-BALANCE=500
S_DATUM_INIT="Constr 0 [B #${S_PROV}, B #${S_SUBR}, I 100, I 50, I 1000, I 500]"
# After CLAIM 2: LAST-CLAIM=1200, POOL-BALANCE=400
S_DATUM_AFTER="Constr 0 [B #${S_PROV}, B #${S_SUBR}, I 100, I 50, I 1200, I 400]"
S_IN="Constr 0 [$S_REF, Constr 0 [$S_ADDR, Map [(B #, Map [(B #, I 500)])], Constr 2 [${S_DATUM_INIT}], Constr 1 []]]"
s_out () { echo "Constr 0 [$S_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
s_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
S_OUT_CLAIM=$(s_out "$S_DATUM_AFTER" 400)
S_PAY_PROV=$(s_pay "$S_PROV_ADDR" 100)
S_PAY_SUBR=$(s_pay "$S_SUBR_ADDR" 500)
S_VR_2P="Constr 0 [Constr 0 [Constr 1 [I 1200], Constr 1 []], Constr 0 [Constr 1 [I 1250], Constr 1 []]]"
S_VR_15="Constr 0 [Constr 0 [Constr 1 [I 1150], Constr 1 []], Constr 0 [Constr 1 [I 1200], Constr 1 []]]"
S_VR_ANY="Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 1 [I 9999], Constr 1 []]]"
s_ti () { echo "Constr 0 [List [$S_IN], List [], ${1}, I 0, Map [], List [], Map [], ${2}, ${3}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
s_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$S_REF, Constr 0 [$S_DATUM_INIT]]]))"; }
S_RED_C2="Constr 0 [I 0, I 2]"
S_RED_C3="Constr 0 [I 0, I 3]"
S_RED_C0="Constr 0 [I 0, I 0]"
S_RED_CN="Constr 0 [I 1, I 0]"

run_test "valid: CLAIM N=2 with 2 periods elapsed" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_OUT_CLAIM, $S_PAY_PROV]" "$S_VR_2P" "List [B #${S_PROV}]")" "$S_RED_C2")" true
run_test "invalid: CLAIM N=2 with only 1.5 periods elapsed" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_OUT_CLAIM, $S_PAY_PROV]" "$S_VR_15" "List [B #${S_PROV}]")" "$S_RED_C2")" false
run_test "invalid: CLAIM without provider signature" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_OUT_CLAIM, $S_PAY_PROV]" "$S_VR_2P" "List [B #${S_OTH}]")" "$S_RED_C2")" false
run_test "invalid: CLAIM N=3 (would need 3 periods elapsed)" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_OUT_CLAIM, $S_PAY_PROV]" "$S_VR_2P" "List [B #${S_PROV}]")" "$S_RED_C3")" false
run_test "invalid: CLAIM N=0 (must be positive)" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_OUT_CLAIM, $S_PAY_PROV]" "$S_VR_2P" "List [B #${S_PROV}]")" "$S_RED_C0")" false
run_test "valid: CANCEL subscriber reclaims pool balance" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_PAY_SUBR]" "$S_VR_ANY" "List [B #${S_SUBR}]")" "$S_RED_CN")" true
run_test "invalid: CANCEL without subscriber signature" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List [$S_PAY_SUBR]" "$S_VR_ANY" "List [B #${S_OTH}]")" "$S_RED_CN")" false
run_test "invalid: CANCEL without paying subscriber" "examples/complex/subscription.uplc" \
  "$(s_ctx "$(s_ti "List []" "$S_VR_ANY" "List [B #${S_SUBR}]")" "$S_RED_CN")" false

# --- Test 147-148: crowdsale pool + mint ---
#
# Time-bounded fixed-price token sale. Sale parameters baked into
# the validator at compile time as WORKING-STORAGE constants;
# datum carries only the mutable ADMIN-PKH + (TOKENS-SOLD,
# LOVELACE-RAISED) accumulators. Companion mint policy gates
# positive mints on the pool UTxO being spent so the pool
# validator's price + hard-cap checks run in the same tx.
echo ""
echo "147. complex/crowdsale_pool (time-bounded fixed-price sale)"
dev_run dune exec --no-build cabol -- compile examples/complex/crowdsale_pool.cabol -o examples/complex/crowdsale_pool.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CS_HASH="abababababababababababababababababababababcafe5011550100"
CS_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CS_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CS_TOK_POL="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CS_TOK_NAME="544b7878"
CS_ADDR="Constr 0 [Constr 1 [B #${CS_HASH}], Constr 1 []]"
CS_ADMIN_ADDR="Constr 0 [Constr 0 [B #${CS_ADMIN}], Constr 1 []]"
CS_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
CS_DATUM_INIT="Constr 0 [B #${CS_ADMIN}, I 0, I 0]"
CS_DATUM_AFTER="Constr 0 [B #${CS_ADMIN}, I 50, I 5000]"
CS_DATUM_END="Constr 0 [B #${CS_ADMIN}, I 50, I 5000]"
CS_IN_INIT="Constr 0 [$CS_REF, Constr 0 [$CS_ADDR, Map [(B #, Map [(B #, I 0)])], Constr 2 [${CS_DATUM_INIT}], Constr 1 []]]"
CS_IN_END="Constr 0 [$CS_REF, Constr 0 [$CS_ADDR, Map [(B #, Map [(B #, I 5000)])], Constr 2 [${CS_DATUM_END}], Constr 1 []]]"
cs_out () { echo "Constr 0 [$CS_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
cs_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
cs_mint () { echo "Map [(B #${CS_TOK_POL}, Map [(B #${CS_TOK_NAME}, I ${1})])]"; }
CS_MINT_NONE="Map []"
CS_OUT_CONT=$(cs_out "$CS_DATUM_AFTER" 5000)
CS_PAY_5K=$(cs_pay "$CS_ADMIN_ADDR" 5000)
CS_VR_IN="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 1600], Constr 1 []]]"
CS_VR_BEFORE="Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 800], Constr 1 []]]"
CS_VR_AFTER="Constr 0 [Constr 0 [Constr 1 [I 2500], Constr 1 []], Constr 0 [Constr 1 [I 2600], Constr 1 []]]"
cs_ti_init () { echo "Constr 0 [List [$CS_IN_INIT], List [], ${1}, I 0, ${2}, List [], Map [], ${3}, ${4}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cs_ti_end () { echo "Constr 0 [List [$CS_IN_END], List [], ${1}, I 0, ${2}, List [], Map [], ${3}, ${4}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cs_ctx_init () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$CS_REF, Constr 0 [$CS_DATUM_INIT]]]))"; }
cs_ctx_end () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$CS_REF, Constr 0 [$CS_DATUM_END]]]))"; }
CS_RED_C="Constr 0 [I 0, I 50, I 5000]"
CS_RED_CBP="Constr 0 [I 0, I 50, I 4999]"
CS_RED_CBIG="Constr 0 [I 0, I 11000, I 1100000]"
CS_RED_WD="Constr 0 [I 1, I 0, I 0]"

run_test "valid: CONTRIBUTE 50 tokens for 5000 lovelace within window" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_init "$(cs_ti_init "List [$CS_OUT_CONT]" "$(cs_mint 50)" "$CS_VR_IN" "List []")" "$CS_RED_C")" true
run_test "valid: WITHDRAW after end admin signs" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_end "$(cs_ti_end "List [$CS_PAY_5K]" "$CS_MINT_NONE" "$CS_VR_AFTER" "List [B #${CS_ADMIN}]")" "$CS_RED_WD")" true
run_test "invalid: CONTRIBUTE off-curve price (5000 expected vs 4999)" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_init "$(cs_ti_init "List [$CS_OUT_CONT]" "$(cs_mint 50)" "$CS_VR_IN" "List []")" "$CS_RED_CBP")" false
run_test "invalid: CONTRIBUTE before sale window opens" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_init "$(cs_ti_init "List [$CS_OUT_CONT]" "$(cs_mint 50)" "$CS_VR_BEFORE" "List []")" "$CS_RED_C")" false
run_test "invalid: CONTRIBUTE after sale window closes" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_init "$(cs_ti_init "List [$CS_OUT_CONT]" "$(cs_mint 50)" "$CS_VR_AFTER" "List []")" "$CS_RED_C")" false
run_test "invalid: CONTRIBUTE exceeds HARD-CAP-TOKENS" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_init "$(cs_ti_init "List [$CS_OUT_CONT]" "$(cs_mint 11000)" "$CS_VR_IN" "List []")" "$CS_RED_CBIG")" false
run_test "invalid: WITHDRAW before sale ends" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_end "$(cs_ti_end "List [$CS_PAY_5K]" "$CS_MINT_NONE" "$CS_VR_IN" "List [B #${CS_ADMIN}]")" "$CS_RED_WD")" false
run_test "invalid: WITHDRAW without admin signature" "examples/complex/crowdsale_pool.uplc" \
  "$(cs_ctx_end "$(cs_ti_end "List [$CS_PAY_5K]" "$CS_MINT_NONE" "$CS_VR_AFTER" "List [B #${CS_OTHER}]")" "$CS_RED_WD")" false

echo ""
echo "148. complex/crowdsale_mint (mint gated by pool spend)"
dev_run dune exec --no-build cabol -- compile examples/complex/crowdsale_mint.cabol -o examples/complex/crowdsale_mint.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CS_USER_REF="Constr 0 [B #babe000000000000000000000000000000000000000000000000cafe, I 0]"
CS_USER_ADDR="Constr 0 [Constr 0 [B #${CS_OTHER}], Constr 1 []]"
CS_USER_IN="Constr 0 [$CS_USER_REF, Constr 0 [$CS_USER_ADDR, Map [], Constr 0 [], Constr 1 []]]"
cs_m_ti () { echo "Constr 0 [${1}, List [], List [], I 0, ${2}, List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cs_m_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [], Constr 0 [B #${CS_TOK_POL}]]))"; }

run_test "valid: crowdsale mint with pool UTxO spent" "examples/complex/crowdsale_mint.uplc" \
  "$(cs_m_ctx "$(cs_m_ti "List [$CS_IN_INIT]" "$(cs_mint 50)")")" true
run_test "valid: crowdsale burn -10 unconditional" "examples/complex/crowdsale_mint.uplc" \
  "$(cs_m_ctx "$(cs_m_ti "List [$CS_USER_IN]" "$(cs_mint -10)")")" true
run_test "invalid: crowdsale mint without pool spend" "examples/complex/crowdsale_mint.uplc" \
  "$(cs_m_ctx "$(cs_m_ti "List [$CS_USER_IN]" "$(cs_mint 50)")")" false

# --- Test 149: multisig_rotation (3-of-N vault + key rotation) ---
#
# Distinct from the existing treasury contract (fixed signer set
# with daily-limit + threshold approval): this one threads a
# NONCE-bumped rotation through the signer set, so compromised or
# retired keys can be replaced without tearing down the vault.
echo ""
echo "149. complex/multisig_rotation (threshold-spend + key rotation)"
dev_run dune exec --no-build cabol -- compile examples/complex/multisig_rotation.cabol -o examples/complex/multisig_rotation.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
MR_HASH="abababababababababababababababababababababcafe111111ab17"
MR_S0="11111111111111111111111111111111111111111111111111111111"
MR_S1="22222222222222222222222222222222222222222222222222222222"
MR_S2="33333333333333333333333333333333333333333333333333333333"
MR_RECV="44444444444444444444444444444444444444444444444444444444"
MR_S0N="55555555555555555555555555555555555555555555555555555555"
MR_S1N="66666666666666666666666666666666666666666666666666666666"
MR_S2N="77777777777777777777777777777777777777777777777777777777"
MR_Z28="00000000000000000000000000000000000000000000000000000000"
MR_ADDR="Constr 0 [Constr 1 [B #${MR_HASH}], Constr 1 []]"
MR_RECV_ADDR="Constr 0 [Constr 0 [B #${MR_RECV}], Constr 1 []]"
MR_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
MR_DATUM_INIT="Constr 0 [B #${MR_S0}, B #${MR_S1}, B #${MR_S2}, I 2, I 5, I 10000000]"
MR_DATUM_SPEND="Constr 0 [B #${MR_S0}, B #${MR_S1}, B #${MR_S2}, I 2, I 5, I 9000000]"
MR_DATUM_ROT="Constr 0 [B #${MR_S0N}, B #${MR_S1N}, B #${MR_S2N}, I 3, I 6, I 10000000]"
MR_DATUM_ROT_T0="Constr 0 [B #${MR_S0N}, B #${MR_S1N}, B #${MR_S2N}, I 0, I 6, I 10000000]"
MR_DATUM_SPEND_SNEAK="Constr 0 [B #${MR_S0N}, B #${MR_S1N}, B #${MR_S2N}, I 2, I 5, I 9000000]"
MR_IN="Constr 0 [$MR_REF, Constr 0 [$MR_ADDR, Map [(B #, Map [(B #, I 10000000)])], Constr 2 [${MR_DATUM_INIT}], Constr 1 []]]"
mr_out () { echo "Constr 0 [$MR_ADDR, Map [(B #, Map [(B #, I ${2})])], Constr 2 [${1}], Constr 1 []]"; }
mr_pay () { echo "Constr 0 [${1}, Map [(B #, Map [(B #, I ${2})])], Constr 0 [], Constr 1 []]"; }
MR_OUT_S=$(mr_out "$MR_DATUM_SPEND" 9000000)
MR_OUT_R=$(mr_out "$MR_DATUM_ROT" 10000000)
MR_OUT_T0=$(mr_out "$MR_DATUM_ROT_T0" 10000000)
MR_OUT_SNEAK=$(mr_out "$MR_DATUM_SPEND_SNEAK" 9000000)
MR_PAY=$(mr_pay "$MR_RECV_ADDR" 1000000)
mr_ti () { echo "Constr 0 [List [$MR_IN], List [], ${1}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${2}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
mr_ctx () { echo "(con data (Constr 0 [${1}, ${2}, Constr 1 [$MR_REF, Constr 0 [$MR_DATUM_INIT]]]))"; }
MR_RED_SPEND="Constr 0 [I 0, I 1, I 1, I 0, I 1000000, B #${MR_RECV}, B #${MR_Z28}, B #${MR_Z28}, B #${MR_Z28}, I 0]"
MR_RED_SPEND_LOW="Constr 0 [I 0, I 1, I 0, I 0, I 1000000, B #${MR_RECV}, B #${MR_Z28}, B #${MR_Z28}, B #${MR_Z28}, I 0]"
MR_RED_ROT="Constr 0 [I 1, I 1, I 1, I 0, I 0, B #${MR_Z28}, B #${MR_S0N}, B #${MR_S1N}, B #${MR_S2N}, I 3]"
MR_RED_ROT_T0="Constr 0 [I 1, I 1, I 1, I 0, I 0, B #${MR_Z28}, B #${MR_S0N}, B #${MR_S1N}, B #${MR_S2N}, I 0]"
MR_SIGS_2OF3="List [B #${MR_S0}, B #${MR_S1}]"
MR_SIGS_1OF3="List [B #${MR_S0}]"
MR_SIGS_EMPTY="List []"

run_test "valid: SPEND 1M lovelace with 2-of-3 signers" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_S, $MR_PAY]" "$MR_SIGS_2OF3")" "$MR_RED_SPEND")" true
run_test "valid: ROTATE with 2-of-3 sigs installs new signer triple" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_R]" "$MR_SIGS_2OF3")" "$MR_RED_ROT")" true
run_test "invalid: SPEND with only 1-of-3 (below threshold=2)" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_S, $MR_PAY]" "$MR_SIGS_1OF3")" "$MR_RED_SPEND_LOW")" false
run_test "invalid: SPEND claims PRESENT-0=1 without actual signature" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_S, $MR_PAY]" "$MR_SIGS_EMPTY")" "$MR_RED_SPEND")" false
run_test "invalid: SPEND without paying recipient" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_S]" "$MR_SIGS_2OF3")" "$MR_RED_SPEND")" false
run_test "invalid: ROTATE with NEW-THRESHOLD=0" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_T0]" "$MR_SIGS_2OF3")" "$MR_RED_ROT_T0")" false
run_test "invalid: SPEND silently rotates signers in continuing datum" "examples/complex/multisig_rotation.uplc" \
  "$(mr_ctx "$(mr_ti "List [$MR_OUT_SNEAK, $MR_PAY]" "$MR_SIGS_2OF3")" "$MR_RED_SPEND")" false

# --- Test 150: conway_dao_propose (Conway ProposingScript demo) ---
#
# Exercises the new Data-Constr destructuring CALLs added this
# round (data-constr-tag, data-constr-field-int,
# data-constr-field-bytes). The ProposingScript inspects
# CURRENT-PROPOSAL — opaque Data Constr ProposalProcedure — to
# enforce a minimum deposit anti-spam guardrail and a sanity
# check on the Constr tag.
echo ""
echo "150. complex/conway_dao_propose (Conway ProposingScript + Data destructuring)"
dev_run dune exec --no-build cabol -- compile examples/complex/conway_dao_propose.cabol -o examples/complex/conway_dao_propose.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CDP_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CDP_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CDP_PROP_OK="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CDP_ADMIN}], Constr 1 []], Constr 2 [Map [], Constr 0 [B #aabb]]]"
CDP_PROP_LOW="Constr 0 [I 500000, Constr 0 [Constr 0 [B #${CDP_ADMIN}], Constr 1 []], Constr 2 [Map [], Constr 0 [B #aabb]]]"
CDP_PROP_BAD_TAG="Constr 5 [I 2000000, Constr 0 [Constr 0 [B #${CDP_ADMIN}], Constr 1 []], Constr 2 [Map [], Constr 0 [B #aabb]]]"
CDP_PROP_WRONG_ACTION="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CDP_ADMIN}], Constr 1 []], Constr 6 []]"
cdp_ti () { echo "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${1}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
cdp_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [B #${CDP_ADMIN}], Constr 5 [I 0, ${2}]]))"; }
CDP_SIG_A="List [B #${CDP_ADMIN}]"
CDP_SIG_O="List [B #${CDP_OTHER}]"

run_test "valid: proposal with admin sig + 2M deposit + Constr 0 shape" "examples/complex/conway_dao_propose.uplc" \
  "$(cdp_ctx "$(cdp_ti "$CDP_SIG_A")" "$CDP_PROP_OK")" true
run_test "invalid: proposal deposit below MIN-DEPOSIT (500k vs 1M)" "examples/complex/conway_dao_propose.uplc" \
  "$(cdp_ctx "$(cdp_ti "$CDP_SIG_A")" "$CDP_PROP_LOW")" false
run_test "invalid: proposal with malformed Constr 5 shape" "examples/complex/conway_dao_propose.uplc" \
  "$(cdp_ctx "$(cdp_ti "$CDP_SIG_A")" "$CDP_PROP_BAD_TAG")" false
run_test "invalid: proposal without admin signature" "examples/complex/conway_dao_propose.uplc" \
  "$(cdp_ctx "$(cdp_ti "$CDP_SIG_O")" "$CDP_PROP_OK")" false
run_test "invalid: GovAction is InfoAction not TreasuryWithdrawals" "examples/complex/conway_dao_propose.uplc" \
  "$(cdp_ctx "$(cdp_ti "$CDP_SIG_A")" "$CDP_PROP_WRONG_ACTION")" false

# --- Test 151: conway_treasury_propose (Map-driven Conway demo) ---
#
# Exercises the full Map compiler surface shipped this round:
# MAP-OF declaration, data-constr-field-data drill-down,
# PERFORM VARYING K, V IN map iteration with both per-recipient
# cap and aggregate-cap enforcement. Real workflow that a DRep
# proposing treasury withdrawals would need.
echo ""
echo "151. complex/conway_treasury_propose (Conway TreasuryWithdrawals proposer with Map iteration)"
dev_run dune exec --no-build cabol -- compile examples/complex/conway_treasury_propose.cabol -o examples/complex/conway_treasury_propose.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
CTP_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CTP_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CTP_RA1="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CTP_RA2="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
CTP_RA3="eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
CTP_WITHDRAW_OK="Map [(B #${CTP_RA1}, I 500000), (B #${CTP_RA2}, I 500000)]"
CTP_GOV_OK="Constr 2 [$CTP_WITHDRAW_OK, Constr 1 []]"
CTP_PROP_OK="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], $CTP_GOV_OK]"
CTP_WITHDRAW_BIG="Map [(B #${CTP_RA1}, I 2000000), (B #${CTP_RA2}, I 500000)]"
CTP_GOV_BIG="Constr 2 [$CTP_WITHDRAW_BIG, Constr 1 []]"
CTP_PROP_BIG="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], $CTP_GOV_BIG]"
CTP_WITHDRAW_AGG="Map [(B #${CTP_RA1}, I 900000), (B #${CTP_RA2}, I 900000), (B #${CTP_RA3}, I 900000), (B #1111111111111111111111111111111111111111111111111111111a, I 900000), (B #2222222222222222222222222222222222222222222222222222222a, I 900000), (B #3333333333333333333333333333333333333333333333333333333a, I 900000)]"
CTP_GOV_AGG="Constr 2 [$CTP_WITHDRAW_AGG, Constr 1 []]"
CTP_PROP_AGG="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], $CTP_GOV_AGG]"
CTP_PROP_INFO="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], Constr 6 []]"
CTP_PROP_LOW="Constr 0 [I 500000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], $CTP_GOV_OK]"
ctp_ti () { echo "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${1}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; }
ctp_ctx () { echo "(con data (Constr 0 [${1}, Constr 0 [B #${CTP_ADMIN}], Constr 5 [I 0, ${2}]]))"; }
CTP_SIG_A="List [B #${CTP_ADMIN}]"
CTP_SIG_O="List [B #${CTP_OTHER}]"

run_test "valid: 2 recipients × 500k each, total 1M, deposit 2M" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_OK")" true
run_test "invalid: single 2M payment over WS-PER-CAP" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_BIG")" false
run_test "invalid: 6 × 900k = 5.4M over WS-MAX-AGG" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_AGG")" false
run_test "invalid: GovAction is InfoAction not TreasuryWithdrawals" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_INFO")" false
run_test "invalid: deposit below MIN-DEPOSIT" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_LOW")" false
run_test "invalid: proposal without admin signature" "examples/complex/conway_treasury_propose.uplc" \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_O")" "$CTP_PROP_OK")" false

# --- Test 152: multi_shape_vault (EVALUATE MATCHING pattern match) ---
#
# Exercises the new EVALUATE MATCHING / WHEN CONSTR construct.
# One spending validator consuming three datum shapes:
#   Constr 0 — TIME-LOCK (owner_pk, unlock_time)
#   Constr 1 — HASH-LOCK (receiver_pk, sha256_digest)
#   Constr 2 — REVOKE    (admin_pk)
# Each arm rebinds the matching fields with PIC-driven unwrap.
echo ""
echo "152. complex/multi_shape_vault (EVALUATE MATCHING pattern match over Constr arms)"
dev_run dune exec --no-build cabol -- compile examples/complex/multi_shape_vault.cabol -o examples/complex/multi_shape_vault.uplc --source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1} >/dev/null 2>&1
MSV_OWNER="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
MSV_RECV="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
MSV_ADMIN="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
MSV_OTHER="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
MSV_PRE="73656372657400000000000000000000000000000000000000000000000000ff"
MSV_DIG=$(dev_run python3 -c "import hashlib; print(hashlib.sha256(bytes.fromhex('${MSV_PRE}')).hexdigest())" 2>&1 | tail -1)
MSV_WRONG_DIG="0000000000000000000000000000000000000000000000000000000000000001"
MSV_REF='Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]'
MSV_ADDR='Constr 0 [Constr 1 [B #11111111111111111111111111111111111111111111111111111111], Constr 1 []]'
MSV_VR='Constr 0 [Constr 0 [Constr 1 [I 500], Constr 1 []], Constr 0 [Constr 1 [I 600], Constr 1 []]]'
MSV_D_TL_UN="Constr 0 [B #${MSV_OWNER}, I 100]"
MSV_D_TL_LK="Constr 0 [B #${MSV_OWNER}, I 9999]"
MSV_D_HL_OK="Constr 1 [B #${MSV_RECV}, B #${MSV_DIG}]"
MSV_D_HL_WR="Constr 1 [B #${MSV_RECV}, B #${MSV_WRONG_DIG}]"
MSV_D_RV="Constr 2 [B #${MSV_ADMIN}]"
MSV_D_UNK="Constr 5 []"
msv_ctx () { local d="$1"; local sigs="$2"; local pre="$3"; local in="Constr 0 [$MSV_REF, Constr 0 [$MSV_ADDR, Map [], Constr 2 [$d], Constr 1 []]]"; local ti="Constr 0 [List [$in], List [], List [], I 0, Map [], List [], Map [], $MSV_VR, $sigs, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; echo "(con data (Constr 0 [$ti, Constr 0 [B #${pre}], Constr 1 [$MSV_REF, Constr 0 [$d]]]))"; }
MSV_ZERO_PRE="0000000000000000000000000000000000000000000000000000000000000000"
MSV_BAD_PRE="0000000000000000000000000000000000000000000000000000000000000000aa"
MSV_S_OWN="List [B #${MSV_OWNER}]"
MSV_S_RCV="List [B #${MSV_RECV}]"
MSV_S_ADM="List [B #${MSV_ADMIN}]"
MSV_S_OTH="List [B #${MSV_OTHER}]"
MSV_S_NIL="List []"

run_test "valid: TIME-LOCK unlocked, owner signs" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_TL_UN" "$MSV_S_OWN" "$MSV_ZERO_PRE")" true
run_test "valid: HASH-LOCK receiver + valid preimage" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_HL_OK" "$MSV_S_RCV" "$MSV_PRE")" true
run_test "valid: REVOKE admin signs" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_RV" "$MSV_S_ADM" "$MSV_ZERO_PRE")" true
run_test "invalid: TIME-LOCK still locked" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_TL_LK" "$MSV_S_OWN" "$MSV_ZERO_PRE")" false
run_test "invalid: HASH-LOCK wrong preimage" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_HL_OK" "$MSV_S_RCV" "$MSV_BAD_PRE")" false
run_test "invalid: HASH-LOCK datum digest doesn't match preimage" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_HL_WR" "$MSV_S_RCV" "$MSV_PRE")" false
run_test "invalid: REVOKE without admin signature" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_RV" "$MSV_S_OTH" "$MSV_ZERO_PRE")" false
run_test "invalid: unrecognised Constr 5 (WHEN OTHER reject)" "examples/complex/multi_shape_vault.uplc" \
  "$(msv_ctx "$MSV_D_UNK" "$MSV_S_NIL" "$MSV_ZERO_PRE")" false

finish_tests
