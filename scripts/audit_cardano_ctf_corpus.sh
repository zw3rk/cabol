#!/usr/bin/env bash
# Audit the local CABOL transcriptions of the Invariant-0 Cardano CTF
# defect corpus. Set CARDANO_CTF_DIR to an upstream checkout to also
# compare the current upstream challenge folder list.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CONTRACT_DIR="$REPO_ROOT/test/contracts"
BLASTER_SCRIPT="$REPO_ROOT/scripts/test_blaster.sh"
CARDANO_CTF_DIR=${CARDANO_CTF_DIR:-}

fail() {
  echo -e "${RED}$*${NC}" >&2
  exit 1
}

has_required_mapping() {
  local folder=$1
  local found=1
  while IFS='|' read -r upstream _; do
    if [ "$upstream" = "$folder" ]; then
      found=0
      break
    fi
  done <<'EOF'
01_sell_nft|ctf_01_sell_nft_shared_payment_defect.cabol
02_vesting|ctf_02_vesting_defect.cabol
03_multisig_treasury|ctf_03_multisig_treasury_forged_multisig_defect.cabol
04_tipjar|ctf_04_tipjar_unbounded_message_defect.cabol
05_purchase_offer|ctf_05_purchase_offer_shared_sale_defect.cabol
06_tipjar_v2|ctf_06_tipjar_v2_token_bloat_defect.cabol
07_multisig_treasury_v2|ctf_07_multisig_treasury_v2_token_escape_defect.cabol
08_lending|ctf_08_lending_missing_borrower_payment_defect.cabol
09_multisig_treasury_v3|ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol
10_king_of_cardano|ctf_10_king_of_cardano_extra_continuation_defect.cabol
bank_00_core_invariant|bank_00_core_invariant_overdraw_defect.cabol
bank_01_deposit_vulnerability|bank_01_deposit_owner_takeover_defect.cabol
bank_02_mutual_exclusion|bank_02_mutual_exclusion_increase_branch_defect.cabol
bank_03_increase_balance|bank_03_increase_balance_without_deposit_defect.cabol
bank_04_lifecycle|bank_04_lifecycle_forged_account_defect.cabol
bank_05_misconfiguration|bank_05_misconfiguration_fake_config_defect.cabol
bank_06_free_mint|bank_06_free_mint_extra_account_token_defect.cabol
bank_07_no_mint_no_problem|bank_07_no_mint_no_problem_token_escape_defect.cabol
bank_08_self_collision|bank_08_self_collision_token_escape_defect.cabol
bank_09_twin_bank|bank_09_twin_bank_double_satisfaction_defect.cabol
bank_10_transfer|bank_10_transfer_negative_second_output_defect.cabol
bank_11_cheques|bank_11_cheques_unbound_key_defect.cabol
bank_12_free_pass|bank_12_free_pass_replay_defect.cabol
bank_13_almost_there|bank_13_almost_there_cheque_id_defect.cabol
EOF
  return "$found"
}

checked=0
while IFS='|' read -r upstream file; do
  path="$CONTRACT_DIR/$file"
  [ -s "$path" ] ||
    fail "missing local CABOL transcription for $upstream: test/contracts/$file"

  grep -qF "Invariant-0/cardano-ctf" "$path" ||
    fail "missing upstream source marker in test/contracts/$file"
  grep -qF "VERIFICATION DIVISION." "$path" ||
    fail "missing VERIFICATION DIVISION in test/contracts/$file"
  grep -qF "BLASTER SECTION." "$path" ||
    fail "missing BLASTER SECTION in test/contracts/$file"
  grep -Eq '^[[:space:]]*THEOREM [A-Z0-9-]+\.' "$path" ||
    fail "missing in-source Blaster theorem in test/contracts/$file"
  grep -qF "$file" "$BLASTER_SCRIPT" ||
    fail "scripts/test_blaster.sh does not generate test/contracts/$file"

  if [ -n "$CARDANO_CTF_DIR" ]; then
    [ -d "$CARDANO_CTF_DIR/$upstream" ] ||
      fail "upstream checkout is missing expected challenge folder: $upstream"
  fi

  checked=$((checked + 1))
done <<'EOF'
01_sell_nft|ctf_01_sell_nft_shared_payment_defect.cabol
02_vesting|ctf_02_vesting_defect.cabol
03_multisig_treasury|ctf_03_multisig_treasury_forged_multisig_defect.cabol
04_tipjar|ctf_04_tipjar_unbounded_message_defect.cabol
05_purchase_offer|ctf_05_purchase_offer_shared_sale_defect.cabol
06_tipjar_v2|ctf_06_tipjar_v2_token_bloat_defect.cabol
07_multisig_treasury_v2|ctf_07_multisig_treasury_v2_token_escape_defect.cabol
08_lending|ctf_08_lending_missing_borrower_payment_defect.cabol
09_multisig_treasury_v3|ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol
10_king_of_cardano|ctf_10_king_of_cardano_extra_continuation_defect.cabol
bank_00_core_invariant|bank_00_core_invariant_overdraw_defect.cabol
bank_01_deposit_vulnerability|bank_01_deposit_owner_takeover_defect.cabol
bank_02_mutual_exclusion|bank_02_mutual_exclusion_increase_branch_defect.cabol
bank_03_increase_balance|bank_03_increase_balance_without_deposit_defect.cabol
bank_04_lifecycle|bank_04_lifecycle_forged_account_defect.cabol
bank_05_misconfiguration|bank_05_misconfiguration_fake_config_defect.cabol
bank_06_free_mint|bank_06_free_mint_extra_account_token_defect.cabol
bank_07_no_mint_no_problem|bank_07_no_mint_no_problem_token_escape_defect.cabol
bank_08_self_collision|bank_08_self_collision_token_escape_defect.cabol
bank_09_twin_bank|bank_09_twin_bank_double_satisfaction_defect.cabol
bank_10_transfer|bank_10_transfer_negative_second_output_defect.cabol
bank_11_cheques|bank_11_cheques_unbound_key_defect.cabol
bank_12_free_pass|bank_12_free_pass_replay_defect.cabol
bank_13_almost_there|bank_13_almost_there_cheque_id_defect.cabol
EOF

if [ -n "$CARDANO_CTF_DIR" ]; then
  [ -d "$CARDANO_CTF_DIR" ] ||
    fail "CARDANO_CTF_DIR is not a directory: $CARDANO_CTF_DIR"

  while IFS= read -r dir; do
    folder=$(basename "$dir")
    case "$folder" in
      00_hello_world)
        echo -e "${YELLOW}skipping non-defect upstream warmup:${NC} $folder" >&2
        ;;
      [0-9][0-9]_*|bank_[0-9][0-9]_*)
        has_required_mapping "$folder" ||
          fail "upstream challenge folder has no CABOL defect transcription mapping: $folder"
        ;;
    esac
  done <<EOF
$(find "$CARDANO_CTF_DIR" -mindepth 1 -maxdepth 1 -type d | sort)
EOF
fi

echo -e "${GREEN}✓ audited ${checked} Cardano CTF CABOL defect transcriptions${NC}"
