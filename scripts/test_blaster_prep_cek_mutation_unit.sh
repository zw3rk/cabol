#!/usr/bin/env bash
# Check strict classification of prepared-CEK mutant build results.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CHECKER="$SCRIPT_DIR/check_blaster_prep_cek_mutant_result.sh"
THEOREM=cell_integer_subtract_prop_eq_oracle
TARGET=CabolBlaster.PrepCekDifferential

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -x "$CHECKER" ] || fail "prepared-CEK mutant-result checker is missing"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

good="$workdir/good.log"
printf '%s\n' \
  'info: CabolBlaster/PrepCekDifferential.lean:1:0: [cabol-prep-cek] specialized fuel=128' \
  "error: CabolBlaster/PrepCekDifferential.lean:110:0: $THEOREM" \
  >"$good"
"$CHECKER" 1 "$TARGET" "$THEOREM" "$good"

for status in 0 2 124 130 137 143; do
  if "$CHECKER" "$status" "$TARGET" "$THEOREM" "$good" >/dev/null 2>&1; then
    fail "mutant-result checker accepted infrastructure/signal status $status"
  fi
done

timeout_log="$workdir/timeout.log"
cp "$good" "$timeout_log"
printf '%s\n' '[run_lake_timeout] TIMED OUT after 300s' >>"$timeout_log"
if "$CHECKER" 1 "$TARGET" "$THEOREM" "$timeout_log" >/dev/null 2>&1; then
  fail "mutant-result checker accepted a spoofed theorem failure with timeout evidence"
fi

wrong="$workdir/wrong.log"
printf '%s\n' \
  'info: CabolBlaster/PrepCekDifferential.lean:1:0: [cabol-prep-cek] specialized fuel=128' \
  'error: CabolBlaster/PrepCekDifferential.lean:40:0: cell_core_lam_app_var_const_prop_eq_oracle' \
  >"$wrong"
if "$CHECKER" 1 "$TARGET" "$THEOREM" "$wrong" >/dev/null 2>&1; then
  fail "mutant-result checker accepted an unrelated theorem failure"
fi

printf '✓ mutant-result controls reject timeouts, signals, infrastructure, and wrong theorems\n'
