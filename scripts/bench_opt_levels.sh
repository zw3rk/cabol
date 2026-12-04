#!/usr/bin/env bash
# Compare representative contract execution costs across O0/O1/O3.

set -euo pipefail

PLUC="${PLUC:-pluc}"
MODE="${1:-show}" # show | --save
BASELINE="${BASELINE:-bench/opt-levels-baseline.txt}"

if ! command -v "$PLUC" >/dev/null 2>&1; then
  echo "pluc not found. Set PLUC=/path/to/pluc or enter the Nix dev shell." >&2
  exit 1
fi

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

build_txinfo() {
  local sigs="${1:-List []}"
  local vrange="${2:-Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]}"
  local outputs="${3:-List []}"
  local mint="${4:-Map []}"
  echo "Constr 0 [List [], List [], $outputs, I 0, $mint, List [], Map [], $vrange, $sigs, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
}

build_spending_ctx() {
  local datum="$1"
  local txinfo="$2"
  local redeemer="${3:-Constr 0 []}"
  local script_info="Constr 1 [Constr 0 [B #00, I 0], Constr 0 [$datum]]"
  echo "(con data (Constr 0 [$txinfo, $redeemer, $script_info]))"
}

S0="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
S1="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
S2="cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"

case_ctx() {
  case "$1" in
    always_accept)
      build_spending_ctx "Constr 0 [I 42]" "$(build_txinfo)"
      ;;
    vesting)
      local beneficiary="B #aabbccdd"
      local datum="Constr 0 [$beneficiary, I 1000]"
      local vrange="Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]]"
      build_spending_ctx "$datum" "$(build_txinfo "List [$beneficiary]" "$vrange")"
      ;;
    time_validation_test)
      local datum="Constr 0 [I 1000, I 500]"
      local vrange="Constr 0 [Constr 0 [Constr 1 [I 1500], Constr 1 []], Constr 0 [Constr 1 [I 31536499], Constr 1 []]]"
      build_spending_ctx "$datum" "$(build_txinfo "List []" "$vrange")"
      ;;
    count_signatures_in_test)
      local datum="Constr 0 [B #$S0, B #$S1, B #$S2, I 2]"
      local sigs="List [B #$S0, B #$S1]"
      local redeemer="Constr 0 [I 1, I 1, I 0]"
      build_spending_ctx "$datum" "$(build_txinfo "$sigs")" "$redeemer"
      ;;
    *)
      echo "unknown benchmark case: $1" >&2
      exit 1
      ;;
  esac
}

case_file() {
  case "$1" in
    always_accept) echo "test/contracts/always_accept.cabol" ;;
    vesting) echo "test/contracts/vesting.cabol" ;;
    time_validation_test) echo "test/contracts/time_validation_test.cabol" ;;
    count_signatures_in_test) echo "test/contracts/count_signatures_in_test.cabol" ;;
    *) exit 1 ;;
  esac
}

run_one() {
  local name="$1" opt="$2"
  local src out arg result cpu mem
  src=$(case_file "$name")
  out="$TMPDIR/${name}.${opt}.uplc"
  if ! dune exec --no-build cabol -- compile "$src" -o "$out" -O "${opt#O}" >"$TMPDIR/compile.log" 2>&1; then
    echo "failed to compile benchmark case: $name $opt" >&2
    cat "$TMPDIR/compile.log" >&2
    exit 1
  fi
  arg=$(case_ctx "$name")
  # DEF-G-11: guard the assignment so a pluc failure reports the case
  # instead of dying on errexit with no context.
  if ! result=$("$PLUC" "$out" --arg "$arg" --costs-stdout 2>&1); then
    echo "benchmark case pluc run failed: $name $opt" >&2
    exit 1
  fi
  if ! grep -q '(con unit ())' <<< "$result"; then
    echo "benchmark case failed: $name $opt" >&2
    echo "$result" >&2
    exit 1
  fi
  cpu=$(grep -oE 'cpu: [0-9]+' <<< "$result" | head -1 | awk '{print $2}')
  mem=$(grep -oE 'mem: [0-9]+' <<< "$result" | head -1 | awk '{print $2}')
  printf "%-26s %-3s %12s %12s\n" "$name" "$opt" "$cpu" "$mem"
}

CASES=(always_accept vesting time_validation_test count_signatures_in_test)
OPTS=(O0 O1 O3)

CURRENT=$(mktemp)
{
  printf "%-26s %-3s %12s %12s\n" "contract" "opt" "cpu" "mem"
  printf "%-26s %-3s %12s %12s\n" "--------" "---" "---" "---"
  for c in "${CASES[@]}"; do
    for o in "${OPTS[@]}"; do
      run_one "$c" "$o"
    done
  done
} | tee "$CURRENT"

if [ "$MODE" = "--save" ]; then
  mkdir -p "$(dirname "$BASELINE")"
  cp "$CURRENT" "$BASELINE"
  echo "Wrote $BASELINE"
fi
