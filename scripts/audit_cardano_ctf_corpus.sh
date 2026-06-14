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
BLASTER_MANIFEST_VALIDATOR="$REPO_ROOT/scripts/validate_blaster_manifest.py"
CARDANO_CTF_DIR=${CARDANO_CTF_DIR:-}
CABOL=${CABOL:-}
PYTHON3=${PYTHON3:-$(command -v python3 2>/dev/null || true)}

fail() {
  echo -e "${RED}$*${NC}" >&2
  exit 1
}

if [ -z "$PYTHON3" ]; then
  fail "python3 not found; needed to validate generated Blaster manifests"
fi

if [ -z "$CABOL" ]; then
  if [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
  elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
    CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
  else
    fail "cabol exe not found; run 'dune build src/cabol.exe' first"
  fi
fi

case "$CABOL" in
  */*)
    [ -x "$CABOL" ] || fail "cabol exe not executable at $CABOL"
    ;;
  *)
    command -v "$CABOL" >/dev/null 2>&1 ||
      fail "cabol command not found: $CABOL"
    ;;
esac

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-cardano-ctf-audit.XXXXXX")
cleanup() {
  rm -rf "$tmpdir"
}
trap cleanup EXIT

ctf_mappings() {
  cat <<'EOF'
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
}

has_required_mapping() {
  local folder=$1
  local found=1
  while IFS='|' read -r upstream _; do
    if [ "$upstream" = "$folder" ]; then
      found=0
      break
    fi
  done < <(ctf_mappings)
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
  theorem_count=$(grep -Ec '^[[:space:]]*THEOREM [A-Z0-9-]+\.' "$path" || true)
  [ "$theorem_count" -eq 1 ] ||
    fail "expected exactly one in-source Blaster theorem in test/contracts/$file, got $theorem_count"
  accepts_count=$(grep -Ec '^[[:space:]]*THEN SCRIPT ACCEPTS\.' "$path" || true)
  [ "$accepts_count" -eq 1 ] ||
    fail "expected exactly one defect-direction theorem conclusion in test/contracts/$file, got $accepts_count"
  end_theorem_count=$(grep -Ec '^[[:space:]]*END-THEOREM\.' "$path" || true)
  [ "$end_theorem_count" -eq 1 ] ||
    fail "expected exactly one END-THEOREM in test/contracts/$file, got $end_theorem_count"
  grep -qF "$file" "$BLASTER_SCRIPT" ||
    fail "scripts/test_blaster.sh does not generate test/contracts/$file"

  theorem_name=$(sed -nE 's/^[[:space:]]*THEOREM[[:space:]]+([A-Z0-9-]+)\..*/\1/p' "$path" | head -n 1)
  [ -n "$theorem_name" ] ||
    fail "could not extract theorem name from test/contracts/$file"

  stem=${file%.cabol}
  uplc="$tmpdir/$stem.uplc"
  project="$tmpdir/$stem.blaster"
  compile_log="$tmpdir/$stem.compile.log"
  if ! (cd "$REPO_ROOT" &&
      "$CABOL" compile "test/contracts/$file" -o "$uplc" --blaster "$project" >"$compile_log" 2>&1); then
    sed 's/^/  /' "$compile_log" >&2
    fail "Blaster generation failed for test/contracts/$file"
  fi

  manifest="$project/manifest.json"
  [ -s "$manifest" ] ||
    fail "Blaster generation did not write manifest for test/contracts/$file"
  [ -s "$project/CabolBlaster/Theorems.lean" ] ||
    fail "Blaster generation did not write Theorems.lean for test/contracts/$file"
  [ -s "$project/CabolBlaster/Obligations.lean" ] ||
    fail "Blaster generation did not write Obligations.lean for test/contracts/$file"
  "$PYTHON3" "$BLASTER_MANIFEST_VALIDATOR" "$manifest" ||
    fail "manifest schema validation failed for test/contracts/$file"
  if ! "$PYTHON3" - "$manifest" "test/contracts/$file" "$theorem_name" <<'PY'; then
import json
import sys

manifest_path, source_filename, theorem_name = sys.argv[1:4]

with open(manifest_path, encoding="utf-8") as fh:
    manifest = json.load(fh)

def fail(message):
    raise SystemExit(message)

source = manifest.get("source")
if not isinstance(source, dict) or source.get("filename") != source_filename:
    fail(f"manifest source filename mismatch: {source!r}")

if manifest.get("theorems") != [theorem_name]:
    fail(f"manifest theorem list mismatch: {manifest.get('theorems')!r}")

source_theorems = manifest.get("sourceTheorems")
if not isinstance(source_theorems, list) or len(source_theorems) != 1:
    fail(f"expected exactly one sourceTheorems entry, got {source_theorems!r}")

source_theorem = source_theorems[0]
if source_theorem.get("theorem") != theorem_name:
    fail(f"source theorem name mismatch: {source_theorem.get('theorem')!r}")
if source_theorem.get("direction") != "predicates-imply-accepts":
    fail(f"source theorem direction mismatch: {source_theorem.get('direction')!r}")
if "THEN SCRIPT ACCEPTS" not in source_theorem.get("conclusion", ""):
    fail(f"source theorem conclusion is not defect-direction: {source_theorem.get('conclusion')!r}")
if not source_theorem.get("predicates"):
    fail("source theorem has no generated predicates")

location = source_theorem.get("sourceLocation")
if not isinstance(location, dict) or location.get("filename") != source_filename:
    fail(f"source theorem location mismatch: {location!r}")

lean_theorem = source_theorem.get("leanTheorem")
if not isinstance(lean_theorem, dict) or lean_theorem.get("module") != "CabolBlaster.Theorems":
    fail(f"source theorem leanTheorem metadata mismatch: {lean_theorem!r}")
lean_name = lean_theorem.get("name")
if not lean_name:
    fail("source theorem is missing generated Lean name")

declarations = manifest.get("theoremDeclarations")
if not isinstance(declarations, list) or len(declarations) != 1:
    fail(f"theoremDeclarations mismatch: {declarations!r}")
declaration = declarations[0]
if declaration.get("theorem") != theorem_name:
    fail(f"theoremDeclarations name mismatch: {declaration!r}")
if declaration.get("module") != "CabolBlaster.Theorems":
    fail(f"theoremDeclarations module mismatch: {declaration!r}")
if declaration.get("name") != lean_name:
    fail(f"theoremDeclarations Lean name mismatch: {declaration!r}")
if declaration.get("leanName") != lean_name:
    fail(f"theoremDeclarations legacy leanName mismatch: {declaration!r}")
if declaration.get("sourceLocation") != location:
    fail(f"theoremDeclarations location mismatch: {declaration!r}")

diagnostics = manifest.get("theoremDiagnostics")
if not isinstance(diagnostics, list) or len(diagnostics) != 1:
    fail(f"expected exactly one theoremDiagnostics entry, got {diagnostics!r}")
if diagnostics[0].get("theorem") != theorem_name:
    fail(f"theoremDiagnostics name mismatch: {diagnostics[0]!r}")
if diagnostics[0].get("module") != "CabolBlaster.Obligations":
    fail(f"theoremDiagnostics module mismatch: {diagnostics[0]!r}")
if diagnostics[0].get("sourceLocation") != location:
    fail(f"theoremDiagnostics location mismatch: {diagnostics[0]!r}")
for key in ("hypotheses", "goal", "obligation"):
    if not diagnostics[0].get(key):
        fail(f"theoremDiagnostics missing {key}: {diagnostics[0]!r}")
PY
    fail "manifest theorem metadata mismatch for test/contracts/$file"
  fi

  if [ -n "$CARDANO_CTF_DIR" ]; then
    [ -d "$CARDANO_CTF_DIR/$upstream" ] ||
      fail "upstream checkout is missing expected challenge folder: $upstream"
  fi

  checked=$((checked + 1))
done < <(ctf_mappings)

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

echo -e "${GREEN}✓ audited ${checked} Cardano CTF CABOL defect transcriptions and Blaster manifests${NC}"
