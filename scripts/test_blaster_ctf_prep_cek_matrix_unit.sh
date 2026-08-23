#!/usr/bin/env bash
# Verify the prepared-CEK product matrix without compiling any Lean project.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MATRIX="$SCRIPT_DIR/test_blaster_ctf_prep_cek_matrix.sh"
EXPECTED="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.expected"

if [ "${CABOL_BLASTER_MATRIX_FAKE_DRIVER:-0}" = 1 ]; then
  case ${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}:${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY-unset} in
    unset:unset) profile=plain ;;
    1:unset) profile=legacy-list ;;
    1:1) profile=legacy-list-data-only ;;
    *) profile=invalid ;;
  esac
  printf '%s|%s|%s|%s|%s|%s|%s\n' \
    "${BLASTER_CTF_CASES-unset}" \
    "$profile" \
    "${BLASTER_LAKE_TIMEOUT_SECONDS-unset}" \
    "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}" \
    "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY-unset}" \
    "${BLASTER_LAKE_REUSE-unset}" \
    "${BLASTER_LAKE_PREP_CEK-unset}" >> "$CABOL_BLASTER_MATRIX_RECORD"
  exit 0
fi

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -x "$MATRIX" ] || fail "matrix runner is not executable: $MATRIX"
[ -r "$EXPECTED" ] || fail "matrix golden is not readable: $EXPECTED"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

record="$workdir/matrix.actual"
: > "$record"

# Poison both profile variables. Plain and legacy-list rows must remove the
# variables that do not belong to their recorded profile.
BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=poison \
BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY=poison \
CABOL_BLASTER_MATRIX_FAKE_DRIVER=1 \
CABOL_BLASTER_MATRIX_RECORD="$record" \
BLASTER_CTF_MATRIX_DRIVER="$0" \
  "$MATRIX" >"$workdir/matrix.stdout" 2>"$workdir/matrix.stderr"

diff -u "$EXPECTED" "$record" || fail "prepared-CEK matrix differs from its exact 24-row golden"

[ "$(wc -l < "$record" | tr -d ' ')" -eq 24 ] || fail "prepared-CEK matrix did not execute 24 rows"
[ "$(grep -Fc '|plain|1200|unset|unset|0|1' "$record")" -eq 19 ] || fail "unexpected plain/1200 row count"
[ "$(grep -Fc '|legacy-list|1200|1|unset|0|1' "$record")" -eq 2 ] || fail "unexpected legacy-list/1200 row count"
grep -Fqx 'ctf-07-multisig-treasury-v2|legacy-list|3600|1|unset|0|1' "$record" || fail "CTF-07 profile or cap drifted"
grep -Fqx 'bank-04-lifecycle|legacy-list-data-only|1200|1|1|0|1' "$record" || fail "bank-04 profile or cap drifted"
grep -Fqx 'bank-13-almost-there|plain|3600|unset|unset|0|1' "$record" || fail "bank-13 profile or cap drifted"

printf '✓ exact 24-row prepared-CEK matrix profiles, caps, and environment isolation\n'
