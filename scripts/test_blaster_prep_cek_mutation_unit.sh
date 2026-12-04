#!/usr/bin/env bash
# Check strict classification of prepared-CEK mutant build results.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CHECKER="$SCRIPT_DIR/check_blaster_prep_cek_mutant_result.sh"
MANIFEST="$SCRIPT_DIR/../test/blaster_prep_cek/mutants.tsv"
THEOREM=cell_integer_subtract_prop_eq_oracle
TARGET=CabolBlaster.PrepCekDifferential

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -x "$CHECKER" ] || fail "prepared-CEK mutant-result checker is missing"
[ -r "$MANIFEST" ] || fail "prepared-CEK mutant manifest is missing"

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

split_theorem=cell_data_unmap_prop_eq_oracle
split_error=cell_data_unmap_prop_eq_oracle_positive
split_row=$(awk -F '\t' '$1 == "data-tag-map-is-list" { print; count++ } END { if (count != 1) exit 1 }' "$MANIFEST") ||
  fail "mutant manifest lacks one exact Data-tag row"
[ "$(awk -F '\t' '{ print NF }' <<<"$split_row")" -eq 6 ] ||
  fail "Data-tag mutant row does not separate theorem and split-case error"
[ "$(cut -f5 <<<"$split_row")" = "$split_theorem" ] ||
  fail "Data-tag mutant row names the wrong enclosing theorem"
[ "$(cut -f6 <<<"$split_row")" = "$split_error" ] ||
  fail "Data-tag mutant row names the wrong first split-case error"

split_log="$workdir/split.log"
printf '%s\n' \
  'info: CabolBlaster/PrepCekDifferential.lean:1:0: [cabol-prep-cek] specialized fuel=128' \
  "error: CabolBlaster/PrepCekDifferential.lean:229:18: $split_error" \
  >"$split_log"
"$CHECKER" 1 "$TARGET" "$split_error" "$split_log"
if "$CHECKER" 1 "$TARGET" "$split_theorem" "$split_log" >/dev/null 2>&1; then
  fail "mutant-result checker accepted the enclosing theorem in place of the first split-case error"
fi

printf '✓ mutant-result controls pin split cases and reject timeouts, signals, infrastructure, and wrong theorems\n'
