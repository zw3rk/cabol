#!/usr/bin/env bash
# Executable walkthrough for the Plutonomy-style DAO treasury slice.
#
# Stages:
#   1. TreasuryWithdrawal proposal gate accepts a valid proposal and
#      rejects a malformed one.
#   2. DRep voting gate accepts only when the controlling token is spent.
#   3. Treasury execution accepts only when coupled to the queued proposal
#      and the committed payout reaches the recipient.

set -euo pipefail

PLUC="${PLUC:-pluc}"

PASS=0
FAIL=0

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

if ! command -v "$PLUC" >/dev/null 2>&1; then
  echo "pluc not found. Set PLUC=/path/to/pluc or add it to PATH."
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1 || ! command -v xxd >/dev/null 2>&1; then
  echo "openssl and xxd are required to compute the treasury payload hash."
  exit 1
fi

compile_contract() {
  local src="$1"
  local out="$2"
  echo "  compile $src"
  nix develop -c dune exec --no-build cabol -- compile "$src" -o "$out" -O 1 >/dev/null
}

sha256_hex() {
  local hex="$1"
  printf '%s' "$hex" | xxd -r -p | openssl dgst -sha256 -binary | xxd -p -c 256
}

run_case() {
  local name="$1"
  local uplc_file="$2"
  local arg="$3"
  local expect_success="${4:-true}"
  local result

  if result=$("$PLUC" "$uplc_file" --arg "$arg" 2>&1); then
    if [ "$expect_success" = "true" ] && echo "$result" | grep -q '(con unit ())'; then
      echo -e "  ${GREEN}PASS${NC} $name"
      PASS=$((PASS + 1))
    else
      echo -e "  ${RED}FAIL${NC} $name"
      echo "$result" | head -5
      FAIL=$((FAIL + 1))
    fi
  else
    if [ "$expect_success" = "false" ]; then
      echo -e "  ${GREEN}PASS${NC} $name (expected failure)"
      PASS=$((PASS + 1))
    else
      echo -e "  ${RED}FAIL${NC} $name"
      echo "$result" | head -5
      FAIL=$((FAIL + 1))
    fi
  fi
}

echo "Compiling DAO treasury contracts..."
compile_contract \
  examples/complex/conway_treasury_propose.cabol \
  examples/complex/conway_treasury_propose.uplc
compile_contract \
  examples/complex/conway_dao_voting.cabol \
  examples/complex/conway_dao_voting.uplc
compile_contract \
  examples/complex/plutonomy_treasury_execute.cabol \
  examples/complex/plutonomy_treasury_execute.uplc

echo ""
echo "1. TreasuryWithdrawal proposal gate"
CTP_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
CTP_OTHER="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
CTP_RA1="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
CTP_RA2="dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
CTP_WITHDRAW_OK="Map [(B #${CTP_RA1}, I 500000), (B #${CTP_RA2}, I 500000)]"
CTP_GOV_OK="Constr 2 [$CTP_WITHDRAW_OK, Constr 1 []]"
CTP_PROP_OK="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], $CTP_GOV_OK]"
CTP_PROP_INFO="Constr 0 [I 2000000, Constr 0 [Constr 0 [B #${CTP_ADMIN}], Constr 1 []], Constr 6 []]"
CTP_SIG_A="List [B #${CTP_ADMIN}]"
CTP_SIG_O="List [B #${CTP_OTHER}]"
ctp_ti() {
  echo "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], ${1}, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}
ctp_ctx() {
  echo "(con data (Constr 0 [${1}, Constr 0 [B #${CTP_ADMIN}], Constr 5 [I 0, ${2}]]))"
}

run_case "valid proposal: admin sig, deposit, TreasuryWithdrawals map" \
  examples/complex/conway_treasury_propose.uplc \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_OK")" true
run_case "reject proposal: GovAction is not TreasuryWithdrawals" \
  examples/complex/conway_treasury_propose.uplc \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_A")" "$CTP_PROP_INFO")" false
run_case "reject proposal: missing admin signature" \
  examples/complex/conway_treasury_propose.uplc \
  "$(ctp_ctx "$(ctp_ti "$CTP_SIG_O")" "$CTP_PROP_OK")" false

echo ""
echo "2. Token-gated DRep vote"
DREP_HASH="abababababababababababababababababababababcafecccccccccc"
GOV_POLICY="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
GOV_NAME="474f5654"
GOV_USER_PKH="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
GOV_INPUT_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
GOV_INPUT_ADDR="Constr 0 [Constr 0 [B #${GOV_USER_PKH}], Constr 1 []]"
GOV_INPUT_WITH="Constr 0 [$GOV_INPUT_REF, Constr 0 [$GOV_INPUT_ADDR, Map [(B #${GOV_POLICY}, Map [(B #${GOV_NAME}, I 1)])], Constr 0 [], Constr 1 []]]"
GOV_INPUT_WITHOUT="Constr 0 [$GOV_INPUT_REF, Constr 0 [$GOV_INPUT_ADDR, Map [(B #, Map [(B #, I 5000000)])], Constr 0 [], Constr 1 []]]"
GOV_VOTER="Constr 2 [Constr 1 [B #${DREP_HASH}]]"
GOV_RED="Constr 0 [B #${GOV_POLICY}, B #${GOV_NAME}]"
gov_ti() {
  echo "Constr 0 [List [$1], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}
gov_ctx() {
  echo "(con data (Constr 0 [${1}, ${2}, Constr 4 [$GOV_VOTER]]))"
}

run_case "valid vote: controlling token spent" \
  examples/complex/conway_dao_voting.uplc \
  "$(gov_ctx "$(gov_ti "$GOV_INPUT_WITH")" "$GOV_RED")" true
run_case "reject vote: controlling token absent" \
  examples/complex/conway_dao_voting.uplc \
  "$(gov_ctx "$(gov_ti "$GOV_INPUT_WITHOUT")" "$GOV_RED")" false

echo ""
echo "3. Treasury execution endpoint"
PROP_SCRIPT="babababababababababababababababababababababababababababa"
TR_SCRIPT="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
PROPOSAL_ID="11111111111111111111111111111111111111111111111111111111"
EXEC_ADMIN="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
RECIPIENT="22222222222222222222222222222222222222222222222222222222"
PAY_POLICY="54525452545254525452545254525452545254525452545254525452"
PAY_NAME="5452"
AMOUNT=5000
AMOUNT_BE="0000000000001388"
PAYLOAD_HASH=$(sha256_hex "${RECIPIENT}${PAY_POLICY}${PAY_NAME}${AMOUNT_BE}")
WRONG_PAYLOAD="0000000000000000000000000000000000000000000000000000000000000000"
PROP_ADDR="Constr 0 [Constr 1 [B #${PROP_SCRIPT}], Constr 1 []]"
TR_ADDR="Constr 0 [Constr 1 [B #${TR_SCRIPT}], Constr 1 []]"
PROP_REF="Constr 0 [B #cafe000000000000000000000000000000000000000000000000babe, I 0]"
TR_REF="Constr 0 [B #ccdd000000000000000000000000000000000000000000000000babe, I 0]"
TR_DATUM="Constr 0 [B #${PROPOSAL_ID}, B #${RECIPIENT}, B #${PAY_POLICY}, B #${PAY_NAME}, I ${AMOUNT}]"
TR_INPUT="Constr 0 [$TR_REF, Constr 0 [$TR_ADDR, Map [(B #${PAY_POLICY}, Map [(B #${PAY_NAME}, I 10000)])], Constr 2 [$TR_DATUM], Constr 1 []]]"

prop_datum() {
  local state="$1"
  local payload="$2"
  echo "Constr 0 [B #${PROPOSAL_ID}, B #${EXEC_ADMIN}, I ${state}, I 3, I 0, I 100, I 200, I 300, B #${payload}]"
}
prop_input() {
  local datum="$1"
  echo "Constr 0 [${PROP_REF}, Constr 0 [${PROP_ADDR}, Map [], Constr 2 [${datum}], Constr 1 []]]"
}
payout() {
  local amount="$1"
  local addr="Constr 0 [Constr 0 [B #${RECIPIENT}], Constr 1 []]"
  local val="Map [(B #${PAY_POLICY}, Map [(B #${PAY_NAME}, I ${amount})])]"
  echo "Constr 0 [${addr}, ${val}, Constr 0 [], Constr 1 []]"
}
treasury_ctx() {
  local prop_in="$1"
  local outputs="$2"
  local txi="Constr 0 [List [${TR_INPUT}, ${prop_in}], List [], ${outputs}, I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
  echo "(con data (Constr 0 [${txi}, Constr 0 [B #00], Constr 1 [${TR_REF}, Constr 0 [${TR_DATUM}]]]))"
}

PROP_IN_OK=$(prop_input "$(prop_datum 1 "$PAYLOAD_HASH")")
PROP_IN_EXECUTED=$(prop_input "$(prop_datum 2 "$PAYLOAD_HASH")")
PROP_IN_BAD_PAYLOAD=$(prop_input "$(prop_datum 1 "$WRONG_PAYLOAD")")
OUT_PAY_OK="List [$(payout 5000)]"
OUT_PAY_LOW="List [$(payout 4999)]"

run_case "valid execute: queued proposal, payload match, recipient paid" \
  examples/complex/plutonomy_treasury_execute.uplc \
  "$(treasury_ctx "$PROP_IN_OK" "$OUT_PAY_OK")" true
run_case "reject execute: proposal already executed" \
  examples/complex/plutonomy_treasury_execute.uplc \
  "$(treasury_ctx "$PROP_IN_EXECUTED" "$OUT_PAY_OK")" false
run_case "reject execute: payload hash mismatch" \
  examples/complex/plutonomy_treasury_execute.uplc \
  "$(treasury_ctx "$PROP_IN_BAD_PAYLOAD" "$OUT_PAY_OK")" false
run_case "reject execute: treasury recipient underpaid" \
  examples/complex/plutonomy_treasury_execute.uplc \
  "$(treasury_ctx "$PROP_IN_OK" "$OUT_PAY_LOW")" false

echo ""
echo "Results: $PASS passed, $FAIL failed"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
