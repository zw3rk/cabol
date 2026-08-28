#!/usr/bin/env bash
# Direct-path revalidation matrix for product fixtures (17 IDs).
# Formal methods: bank_*/ctf_* are proof-corpus fixture IDs only.
#
# Runs Make product theorems under prep-CEK + productize (root-cache false).
# Writes per-fixture logs under SCRATCH. Valid runs atomically publish sealed v2
# receipts; timeout/error/falsification records go to the separate attempts
# archive and never replace a canonical Valid receipt. Receipt writing fails
# closed unless the retained log and runner exit agree with their exact outcome.
#
# Env:
#   BLASTER_DIRECT_CASES   comma-separated subset (default: all 17)
#   BLASTER_LAKE_TIMEOUT_SECONDS  (default 1800)
#   CABOL_DIRECT_MATRIX_FAIL_FAST=1  stop on first non-Valid
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_DIRECT_MATRIX_SCRATCH:-${TMPDIR:-/tmp}/cabol-direct-matrix}}
mkdir -p "$SCRATCH/logs"
cd "$REPO_ROOT"

ALL_CASES=(
  bank-00-core-invariant
  bank-02-mutual-exclusion
  bank-03-increase-balance
  bank-06-free-mint
  bank-11-cheques
  bank-12-free-pass
  bank-13-almost-there
  ctf-01-sell-nft
  ctf-02-vesting
  ctf-03-multisig-treasury
  ctf-04-tipjar
  ctf-05-purchase-offer
  ctf-06-tipjar-v2
  ctf-07-multisig-treasury-v2
  ctf-08-lending
  ctf-09-multisig-treasury-v3
  ctf-10-king-of-cardano
)

if [ -n "${BLASTER_DIRECT_CASES:-}" ]; then
  IFS=',' read -r -a CASES <<< "$BLASTER_DIRECT_CASES"
else
  CASES=("${ALL_CASES[@]}")
fi

export BLASTER_LAKE_TIMEOUT_SECONDS=${BLASTER_LAKE_TIMEOUT_SECONDS:-1800}
export BLASTER_CTF_KEEP_WORKDIR=${BLASTER_CTF_KEEP_WORKDIR:-1}
export BLASTER_CTF_WORKDIR=${BLASTER_CTF_WORKDIR:-$SCRATCH/workdir}

fail_fast=${CABOL_DIRECT_MATRIX_FAIL_FAST:-0}
failures=0
valids=0

make_target_for() {
  local id=$1
  case "$id" in
    bank-00-core-invariant) echo test-blaster-bank-00-nix ;;
    bank-02-mutual-exclusion) echo test-blaster-bank-02-nix ;;
    bank-03-increase-balance) echo test-blaster-bank-03-nix ;;
    bank-06-free-mint) echo test-blaster-bank-06-nix ;;
    bank-11-cheques) echo test-blaster-bank-11-nix ;;
    bank-12-free-pass) echo test-blaster-bank-12-nix ;;
    bank-13-almost-there) echo test-blaster-bank-13-nix ;;
    ctf-01-sell-nft) echo test-blaster-ctf-01-nix ;;
    ctf-02-vesting) echo test-blaster-ctf-02-nix ;;
    ctf-03-multisig-treasury) echo test-blaster-ctf-03-nix ;;
    ctf-04-tipjar) echo test-blaster-ctf-04-nix ;;
    ctf-05-purchase-offer) echo test-blaster-ctf-05-nix ;;
    ctf-06-tipjar-v2) echo test-blaster-ctf-06-nix ;;
    ctf-07-multisig-treasury-v2) echo test-blaster-ctf-07-nix ;;
    ctf-08-lending) echo test-blaster-ctf-08-nix ;;
    ctf-09-multisig-treasury-v3) echo test-blaster-ctf-09-nix ;;
    ctf-10-king-of-cardano) echo test-blaster-ctf-10-nix ;;
    *) echo "" ;;
  esac
}

classify_log() {
  local log=$1
  # Prefer explicit Blaster outcomes (emoji may be stripped in some log pipes).
  if grep -qE '❌ Falsified|Goal was falsified|Tactic `blaster` failed: Goal was falsified' "$log" 2>/dev/null; then
    echo Falsified
  elif grep -qE '✅ Valid|declaration uses .blasterProven.|Unexpected Valid' "$log" 2>/dev/null; then
    echo Valid
  elif grep -qE 'timed out|timeout after|Blaster Lake .* timed out' "$log" 2>/dev/null; then
    echo timeout
  elif grep -qE 'strict Cardano CTF Blaster Lake targets complete' "$log" 2>/dev/null \
    && ! grep -qE 'error: Lean exited|error: build failed|Blaster target failed' "$log" 2>/dev/null; then
    # Theorems typechecked and runner reported complete without Lean failure.
    echo Valid
  else
    echo error
  fi
}

echo "Direct matrix: ${#CASES[@]} fixtures → $SCRATCH"
summary="$SCRATCH/summary.tsv"
echo -e "id\tresult\twall_s\ttarget" >"$summary"

for id in "${CASES[@]}"; do
  tgt=$(make_target_for "$id")
  if [ -z "$tgt" ]; then
    echo "FAIL: unknown fixture id $id" >&2
    exit 2
  fi
  log="$SCRATCH/logs/${id}.log"
  echo "== $id ($tgt) =="
  start=$(date +%s)
  set +e
  make "$tgt" >"$log" 2>&1
  rc=$?
  set -e
  end=$(date +%s)
  wall=$((end - start))
  result=$(classify_log "$log")
  if [ "$rc" -ne 0 ] && [ "$result" = "Valid" ]; then
    result=error
  fi
  if [ "$rc" -ne 0 ] && [ "$result" = "error" ]; then
    # keep error
    :
  fi
  echo -e "${id}\t${result}\t${wall}\t${tgt}" | tee -a "$summary"
  python3 scripts/write_blaster_evidence_receipt.py "$id" \
    --result "$result" --runner-exit "$rc" \
    --log "$log" --wall-clock-seconds "$wall" \
    --note "direct-matrix $(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    | tee -a "$SCRATCH/receipts.log"
  if [ "$result" = "Valid" ]; then
    valids=$((valids + 1))
  else
    failures=$((failures + 1))
    if [ "$fail_fast" = "1" ]; then
      echo "fail-fast: stopping after $id ($result)" >&2
      break
    fi
  fi
done

python3 scripts/blaster_status.py --write | tee "$SCRATCH/status-after-matrix.log"
echo "direct matrix done: valid=$valids failures=$failures total=${#CASES[@]}"
echo "summary: $summary"
if [ "$failures" -gt 0 ]; then
  exit 1
fi
exit 0
