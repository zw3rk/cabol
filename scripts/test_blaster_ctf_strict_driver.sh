#!/usr/bin/env bash
# Validate the Cardano CTF strict Blaster driver without requiring Lake.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DRIVER="$REPO_ROOT/scripts/test_blaster_ctf_strict.sh"

fail() {
  echo -e "${RED}✗ $*${NC}" >&2
  exit 1
}

assert_contains() {
  local haystack=$1
  local needle=$2
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "expected output to contain: $needle"
  fi
}

assert_file() {
  local path=$1
  [ -s "$path" ] || fail "expected non-empty file: $path"
}

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

fake_cabol="$tmpdir/cabol"
cat > "$fake_cabol" <<'SH'
#!/usr/bin/env bash
set -euo pipefail

if [ "${1:-}" != "compile" ]; then
  echo "expected compile command" >&2
  exit 2
fi
shift

src=
uplc=
project=
optimization=
prep_fuel=
solver_timeout=

while [ "$#" -gt 0 ]; do
  case "$1" in
    -O)
      optimization=$2
      shift 2
      ;;
    -o)
      uplc=$2
      shift 2
      ;;
    --blaster)
      project=$2
      shift 2
      ;;
    --blaster-prep-fuel)
      prep_fuel=$2
      shift 2
      ;;
    --blaster-solver-timeout)
      solver_timeout=$2
      shift 2
      ;;
    *)
      if [ -z "$src" ]; then
        src=$1
        shift
      else
        echo "unexpected argument: $1" >&2
        exit 2
      fi
      ;;
  esac
done

[ -n "$src" ] || { echo "missing source" >&2; exit 2; }
[ -n "$uplc" ] || { echo "missing -o" >&2; exit 2; }
[ -n "$project" ] || { echo "missing --blaster" >&2; exit 2; }
[ "$optimization" = "${EXPECTED_OPTIMIZATION:-3}" ] || {
  echo "unexpected optimization: $optimization" >&2
  exit 2
}
[ "$prep_fuel" = "${EXPECTED_PREP_FUEL:-77}" ] || {
  echo "unexpected prep fuel: $prep_fuel" >&2
  exit 2
}
[ "$solver_timeout" = "${EXPECTED_SOLVER_TIMEOUT:-5}" ] || {
  echo "unexpected solver timeout: $solver_timeout" >&2
  exit 2
}

mkdir -p "$(dirname "$uplc")" "$project"
printf 'fake uplc for %s\n' "$src" > "$uplc"
cat > "$project/manifest.json" <<'JSON'
{
  "lean": {
    "rootTarget": "CabolBlaster",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ]
  },
  "proofPreparation": {
    "preparedPhase": "recursive-list-walker",
    "recursiveUplc": true,
    "recursiveListWalker": true,
    "uplcTextBytes": 1234,
    "uplcTextLines": 56,
    "uplcBuiltinCount": 7
  },
  "sourceTheorems": [
    {
      "theorem": "FAKE-CTF-DEFECT",
      "direction": "predicates-imply-accepts",
      "conclusion": "FAKE PREDICATE THEN SCRIPT ACCEPTS",
      "sourceLocation": {
        "filename": "test/contracts/fake_ctf.cabol",
        "lineStart": 12
      }
    }
  ]
}
JSON
SH
chmod +x "$fake_cabol"

workdir="$tmpdir/ctf-work"
output=$(
  CABOL="$fake_cabol" \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$workdir" \
  "$DRIVER" 2>&1
)

assert_contains "$output" "Proving CTF defect with Blaster: ctf-01-sell-nft"
assert_contains "$output" "DRY-RUN update: lake update"
assert_contains "$output" "DRY-RUN build CabolBlaster.Spec: lake build CabolBlaster.Spec"
assert_contains "$output" "strict Cardano CTF Blaster Lake targets complete:"
assert_contains "$output" "preserved Cardano CTF Blaster workdir: $workdir"
assert_file "$workdir/ctf_01_sell_nft_shared_payment_defect.uplc"
assert_file "$workdir/ctf-01-sell-nft.blaster/manifest.json"

default_workdir="$tmpdir/ctf-default-work"
default_output=$(
  CABOL="$fake_cabol" \
  EXPECTED_PREP_FUEL=10000 \
  EXPECTED_SOLVER_TIMEOUT=10 \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_WORKDIR="$default_workdir" \
  "$DRIVER" 2>&1
)
assert_contains "$default_output" "DRY-RUN build CabolBlaster.Spec: lake build CabolBlaster.Spec"
assert_contains "$default_output" "strict Cardano CTF Blaster Lake targets complete:"
assert_contains "$default_output" "preserved Cardano CTF Blaster workdir: $default_workdir"

optimize_workdir="$tmpdir/ctf-optimize-work"
optimize_output=$(
  CABOL="$fake_cabol" \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_TARGETS=CabolBlaster.Optimize \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$optimize_workdir" \
  "$DRIVER" 2>&1
)
assert_contains "$optimize_output" "DRY-RUN build CabolBlaster.Optimize: lake build CabolBlaster.Optimize"
assert_contains "$optimize_output" "strict Cardano CTF Blaster Lake targets complete:"
assert_contains "$optimize_output" "preserved Cardano CTF Blaster workdir: $optimize_workdir"

override_workdir="$tmpdir/ctf-override-work"
override_output=$(
  CABOL="$fake_cabol" \
  EXPECTED_OPTIMIZATION=2 \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_OPTIMIZATION_LEVEL=2 \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$override_workdir" \
  "$DRIVER" 2>&1
)
assert_contains "$override_output" "strict Cardano CTF Blaster Lake targets complete:"
assert_contains "$override_output" "preserved Cardano CTF Blaster workdir: $override_workdir"

list_output=$(BLASTER_CTF_CASES=list "$DRIVER")
assert_contains "$list_output" "ctf-01-sell-nft"
assert_contains "$list_output" "bank-13-almost-there"

if invalid_output=$(
  CABOL="$fake_cabol" \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_OPTIMIZATION_LEVEL=fast \
  "$DRIVER" 2>&1
); then
  fail "CTF driver accepted an invalid optimization level"
else
  invalid_status=$?
  [ "$invalid_status" -eq 1 ] ||
    fail "expected invalid optimization status 1, got $invalid_status"
fi
assert_contains "$invalid_output" "BLASTER_CTF_OPTIMIZATION_LEVEL must be 0, 1, 2, or 3"

# BLASTER_CTF_CASES must be validated strictly: an invalid selection
# aborts before any fixture work and names every bad identifier.

assert_selection_abort() {
  local description=$1
  local needle=$2
  local workdir=$3
  local cases=$4
  local output status

  if output=$(
    CABOL="$fake_cabol" \
      BLASTER_RUN_DRY_RUN=1 \
      BLASTER_CTF_CASES="$cases" \
      BLASTER_CTF_TARGETS=CabolBlaster.Spec \
      BLASTER_CTF_PREP_FUEL=77 \
      BLASTER_CTF_SOLVER_TIMEOUT=5 \
      BLASTER_CTF_WORKDIR="$workdir" \
      "$DRIVER" 2>&1
  ); then
    fail "CTF driver accepted $description"
  else
    status=$?
    [ "$status" -eq 1 ] ||
      fail "expected abort status 1 for $description, got $status"
  fi

  assert_contains "$output" "$needle"
  if [ -e "$workdir" ]; then
    fail "CTF driver created workdir $workdir despite $description"
  fi
  if [[ "$output" == *"Proving CTF defect"* ]]; then
    fail "CTF driver started fixture work despite $description"
  fi
}

assert_selection_abort \
  "an unknown case alongside a valid one" \
  "unknown case label: 'totally-unknown-case'" \
  "$tmpdir/ctf-mix-work" \
  "ctf-01-sell-nft,totally-unknown-case"

assert_selection_abort \
  "a duplicated case label" \
  "duplicate case label: 'ctf-01-sell-nft'" \
  "$tmpdir/ctf-duplicate-work" \
  "ctf-01-sell-nft,ctf-01-sell-nft"

assert_selection_abort \
  "an empty case identifier" \
  "empty case identifier at position 2" \
  "$tmpdir/ctf-empty-identifier-work" \
  "ctf-01-sell-nft,,bank-13-almost-there"

assert_selection_abort \
  "malformed separators" \
  "empty case identifier at position 1" \
  "$tmpdir/ctf-malformed-separator-work" \
  ",,"

assert_selection_abort \
  "a whitespace-only case identifier" \
  "whitespace-only case identifier at position 2" \
  "$tmpdir/ctf-whitespace-identifier-work" \
  "ctf-01-sell-nft, ,bank-13-almost-there"

assert_selection_abort \
  "a whitespace-only selection" \
  "whitespace-only case identifier at position 1" \
  "$tmpdir/ctf-whitespace-selection-work" \
  "   "

# A valid multi-case selection still runs exactly the requested cases.
multi_workdir="$tmpdir/ctf-multi-work"
multi_output=$(
  CABOL="$fake_cabol" \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES=ctf-01-sell-nft,bank-13-almost-there \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$multi_workdir" \
  "$DRIVER" 2>&1
)
assert_contains "$multi_output" "Proving CTF defect with Blaster: ctf-01-sell-nft"
assert_contains "$multi_output" "Proving CTF defect with Blaster: bank-13-almost-there"
assert_contains "$multi_output" "strict Cardano CTF Blaster Lake targets complete:"
assert_file "$multi_workdir/ctf-01-sell-nft.blaster/manifest.json"
assert_file "$multi_workdir/bank-13-almost-there.blaster/manifest.json"

# Whitespace is a valid separator alongside commas.
ws_workdir="$tmpdir/ctf-whitespace-separator-work"
ws_output=$(
  CABOL="$fake_cabol" \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_CASES="ctf-01-sell-nft bank-13-almost-there" \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$ws_workdir" \
  "$DRIVER" 2>&1
)
assert_contains "$ws_output" "Proving CTF defect with Blaster: ctf-01-sell-nft"
assert_contains "$ws_output" "Proving CTF defect with Blaster: bank-13-almost-there"
assert_contains "$ws_output" "strict Cardano CTF Blaster Lake targets complete:"

# Unset and empty BLASTER_CTF_CASES keep the all-cases semantics.
all_workdir="$tmpdir/ctf-all-work"
all_output=$(
  env -u BLASTER_CTF_CASES \
    CABOL="$fake_cabol" \
    BLASTER_RUN_DRY_RUN=1 \
    BLASTER_CTF_TARGETS=CabolBlaster.Spec \
    BLASTER_CTF_PREP_FUEL=77 \
    BLASTER_CTF_SOLVER_TIMEOUT=5 \
    BLASTER_CTF_WORKDIR="$all_workdir" \
    "$DRIVER" 2>&1
)
all_count=$(printf '%s\n' "$all_output" | grep -c "Proving CTF defect with Blaster:")
[ "$all_count" -eq 24 ] ||
  fail "expected 24 cases for unset BLASTER_CTF_CASES, got $all_count"
assert_contains "$all_output" "strict Cardano CTF Blaster Lake targets complete:"

empty_selection_workdir="$tmpdir/ctf-empty-selection-work"
empty_selection_output=$(
  CABOL="$fake_cabol" \
  BLASTER_CTF_CASES= \
  BLASTER_RUN_DRY_RUN=1 \
  BLASTER_CTF_TARGETS=CabolBlaster.Spec \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$empty_selection_workdir" \
  "$DRIVER" 2>&1
)
empty_selection_count=$(
  printf '%s\n' "$empty_selection_output" |
    grep -c "Proving CTF defect with Blaster:"
)
[ "$empty_selection_count" -eq 24 ] ||
  fail "expected 24 cases for empty BLASTER_CTF_CASES, got $empty_selection_count"
assert_contains "$empty_selection_output" "strict Cardano CTF Blaster Lake targets complete:"

fake_runner="$tmpdir/failing-runner"
cat > "$fake_runner" <<'SH'
#!/usr/bin/env bash
echo "simulated manifest runner failure for $1" >&2
exit 42
SH
chmod +x "$fake_runner"

failure_workdir="$tmpdir/ctf-failure-work"
if failure_output=$(
  CABOL="$fake_cabol" \
  BLASTER_MANIFEST_RUNNER="$fake_runner" \
  BLASTER_CTF_CASES=ctf-01-sell-nft \
  BLASTER_CTF_TARGETS=CabolBlaster.Theorems \
  BLASTER_CTF_PREP_FUEL=77 \
  BLASTER_CTF_SOLVER_TIMEOUT=5 \
  BLASTER_CTF_WORKDIR="$failure_workdir" \
  "$DRIVER" 2>&1
); then
  fail "CTF driver accepted a failing manifest runner"
else
  status=$?
  [ "$status" -eq 42 ] || fail "expected failure status 42, got $status"
fi

assert_contains "$failure_output" "simulated manifest runner failure"
assert_contains "$failure_output" "Cardano CTF Blaster target failed:"
assert_contains "$failure_output" "ctf-01-sell-nft"
assert_contains "$failure_output" "project: $failure_workdir/ctf-01-sell-nft.blaster"
assert_contains "$failure_output" "proofPreparation: phase=recursive-list-walker, recursiveUplc=True, recursiveListWalker=True, uplcTextBytes=1234, uplcTextLines=56, uplcBuiltinCount=7"
assert_contains "$failure_output" "FAKE-CTF-DEFECT [predicates-imply-accepts] at test/contracts/fake_ctf.cabol:12"
assert_contains "$failure_output" "FAKE PREDICATE THEN SCRIPT ACCEPTS"

echo -e "${GREEN}✓ CABOL Blaster CTF strict driver${NC}"
