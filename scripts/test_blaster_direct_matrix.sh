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
# Per-row timeout/profile authority is the committed matrix TSV
# test/blaster_prep_cek/ctf-matrix.tsv (label, profile, cap): this driver
# never exports a blanket lake-timeout default; it exports the TSV cap and
# the shared profile env per row (same mapping as
# test/blaster_prep_cek/run_ctf_matrix.sh). The TSV must exactly match the
# frozen expectations (interfaces-freeze.md §6) or the driver fails closed
# before running anything, naming the drifted rows.
#
# Per-attempt artifacts: every invocation of a row writes
# logs/<id>.<attempt>.log (unique attempt stamp; a retry never truncates or
# overwrites a previous attempt's log) and runs in a fresh per-attempt
# workdir work/<id>.<attempt>/.
#
# Env:
#   BLASTER_DIRECT_CASES   comma-separated subset (default: all 17); unknown,
#                          duplicate, or TSV-missing ids fail closed
#   CABOL_DIRECT_MATRIX_FAIL_FAST=1  stop on first non-Valid
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_DIRECT_MATRIX_SCRATCH:-${TMPDIR:-/tmp}/cabol-direct-matrix}}
mkdir -p "$SCRATCH/logs"
cd "$REPO_ROOT"

MATRIX_TSV="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.tsv"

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

# Frozen per-row authority (interfaces-freeze.md §6). The committed TSV must
# match this exactly: same rows, same profiles, same caps, no extras, no
# duplicates. Any drift is a hard failure naming the drifted rows.
frozen_matrix_rows() {
  cat <<'EOF'
ctf-01-sell-nft	plain	3600
ctf-02-vesting	plain	3600
ctf-03-multisig-treasury	plain	3600
ctf-04-tipjar	plain	3600
ctf-05-purchase-offer	plain	3600
ctf-06-tipjar-v2	legacy-list	3600
ctf-07-multisig-treasury-v2	legacy-list	3600
ctf-08-lending	plain	3600
ctf-09-multisig-treasury-v3	legacy-list	3600
ctf-10-king-of-cardano	plain	3600
bank-00-core-invariant	plain	3600
bank-01-deposit	plain	3600
bank-02-mutual-exclusion	plain	3600
bank-03-increase-balance	plain	3600
bank-04-lifecycle	legacy-list-data-only	3600
bank-05-misconfiguration	plain	3600
bank-06-free-mint	plain	3600
bank-07-no-mint-no-problem	plain	3600
bank-08-self-collision	plain	3600
bank-09-twin-bank	plain	3600
bank-10-transfer	plain	3600
bank-11-cheques	plain	3600
bank-12-free-pass	plain	3600
bank-13-almost-there	plain	3600
EOF
}

matrix_field() { # $1=id, $2=TSV column (2=profile, 3=cap)
  awk -F'\t' -v id="$1" -v f="$2" '$1 == id { print $f }' "$MATRIX_TSV"
}

validate_matrix_tsv() {
  local expected actual drifted
  if [ ! -r "$MATRIX_TSV" ]; then
    echo "FATAL: matrix authority TSV is not readable: $MATRIX_TSV" >&2
    exit 2
  fi
  expected=$(frozen_matrix_rows | LC_ALL=C sort)
  actual=$(LC_ALL=C sort "$MATRIX_TSV")
  if [ "$expected" != "$actual" ]; then
    drifted=$(diff <(printf '%s\n' "$expected") <(printf '%s\n' "$actual") 2>/dev/null |
      awk '/^[<>] / { sub(/^[<>] /, ""); print }' |
      cut -f1 | LC_ALL=C sort -u | paste -sd, - || true)
    echo "FATAL: cap/profile drift in $MATRIX_TSV; drifted rows: ${drifted:-<unparsed>}" >&2
    echo "FATAL: the TSV must exactly match the frozen matrix (interfaces-freeze.md §6)" >&2
    exit 2
  fi
}

validate_case_request() {
  local id known_id dup known
  dup=$(printf '%s\n' "${CASES[@]}" | LC_ALL=C sort | uniq -d)
  if [ -n "$dup" ]; then
    echo "FAIL: duplicate fixture ids in BLASTER_DIRECT_CASES: $(printf '%s' "$dup" | paste -sd, -)" >&2
    exit 2
  fi
  for id in "${CASES[@]}"; do
    known=0
    for known_id in "${ALL_CASES[@]}"; do
      if [ "$id" = "$known_id" ]; then
        known=1
        break
      fi
    done
    if [ "$known" -ne 1 ]; then
      echo "FAIL: unknown fixture id $id" >&2
      exit 2
    fi
  done
}

validate_matrix_tsv

if [ -n "${BLASTER_DIRECT_CASES:-}" ]; then
  IFS=',' read -r -a CASES <<< "$BLASTER_DIRECT_CASES"
else
  CASES=("${ALL_CASES[@]}")
fi

validate_case_request

export BLASTER_CTF_KEEP_WORKDIR=${BLASTER_CTF_KEEP_WORKDIR:-1}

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
  profile=$(matrix_field "$id" 2)
  cap=$(matrix_field "$id" 3)
  if [ -z "$profile" ] || [ -z "$cap" ]; then
    echo "FAIL: fixture $id missing from matrix TSV $MATRIX_TSV" >&2
    exit 2
  fi
  # Unique per-attempt stamp: a retry never reuses (and thus never truncates
  # or overwrites) a previous attempt's log or workdir.
  stamp=$(date -u +%Y%m%dT%H%M%SZ)-$$
  n=0
  while [ -e "$SCRATCH/logs/${id}.${stamp}-${n}.log" ] ||
    [ -e "$SCRATCH/work/${id}.${stamp}-${n}" ]; do
    n=$((n + 1))
  done
  attempt="${stamp}-${n}"
  log="$SCRATCH/logs/${id}.${attempt}.log"
  row_work="$SCRATCH/work/${id}.${attempt}"
  mkdir -p "$row_work"

  # Per-row authority from the committed TSV; no blanket default, and the
  # shared profile->env mapping from test/blaster_prep_cek/run_ctf_matrix.sh.
  export BLASTER_LAKE_TIMEOUT_SECONDS="$cap"
  export BLASTER_CTF_WORKDIR="$row_work"
  case "$profile" in
    plain)
      unset BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES \
        BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY
      ;;
    legacy-list)
      export BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1
      unset BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY
      ;;
    legacy-list-data-only)
      export BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1
      export BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY=1
      ;;
    *)
      echo "FAIL: unknown matrix profile for $id: $profile" >&2
      exit 2
      ;;
  esac

  echo "== $id ($tgt) attempt=$attempt cap=${cap}s profile=$profile =="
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
