#!/usr/bin/env bash
# Accept only a verified named Lean theorem failure from one semantic mutant.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ "$#" -eq 4 ] || fail "usage: $0 STATUS TARGET THEOREM LOG"
status=$1
target=$2
theorem=$3
log=$4

[ -r "$log" ] || fail "mutant log is not readable: $log"
[ "$status" = 1 ] ||
  fail "mutant build ended with non-theorem status $status"

case "$target" in
  CabolBlaster.PrepCekDifferential) module=PrepCekDifferential ;;
  CabolBlaster.LegacyDifferential) module=LegacyDifferential ;;
  *) fail "mutant result names forbidden target: $target" ;;
esac
case "$theorem" in
  cell_[A-Za-z0-9_]*|legacy_[A-Za-z0-9_]*) ;;
  *) fail "mutant result names invalid theorem: $theorem" ;;
esac

grep -Fq -- '[cabol-prep-cek] specialized fuel=128' "$log" ||
  fail "mutant did not reach specialized CEK preparation"

if grep -Eqi \
    'TIMED OUT|Terminated|Killed|caught signal|signal [0-9]+|out of memory|no space left|I/O error' \
    "$log"; then
  fail "mutant log contains timeout, signal, or infrastructure evidence"
fi

first_error=$(grep -m1 -E '^error:' "$log" || true)
expected_suffix=": $theorem"
case "$first_error" in
  *"/$module.lean:"*"$expected_suffix") ;;
  *"$module.lean:"*"$expected_suffix") ;;
  *) fail "mutant first Lean error is not its named oracle theorem" ;;
esac

if grep -Eq \
    'patch did not apply|unknown (constant|identifier)|unexpected token|invalid field' \
    "$log"; then
  fail "mutant log contains structural or proof-integrity failure"
fi

exit 0
