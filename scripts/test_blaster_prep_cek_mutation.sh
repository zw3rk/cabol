#!/usr/bin/env bash
# Prove that the upstream-oracle gate rejects a compiling semantic mutant.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
BASE_PATCH="$SCRIPT_DIR/blaster_prep_cek.patch"
SEMANTICS="$SCRIPT_DIR/test_blaster_prep_cek_semantics.sh"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -r "$BASE_PATCH" ] || fail "specialized CEK patch is not readable: $BASE_PATCH"
[ -x "$SEMANTICS" ] || fail "semantic differential runner is not executable: $SEMANTICS"

old='``PlutusCore.Integer.subtractInteger false'
new='``PlutusCore.Integer.addInteger false'
count=$(grep -Fc -- "$old" "$BASE_PATCH" || true)
[ "$count" -eq 1 ] || fail "expected one subtraction dispatch in the CEK patch, found $count"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mutant="$workdir/blaster_prep_cek-subtract-is-add.patch"
log="$workdir/mutant.log"
sed "s/$old/$new/" "$BASE_PATCH" > "$mutant"

grep -Fq -- "$new" "$mutant" || fail "failed to create subtraction-to-addition mutant"
git apply --numstat "$mutant" >/dev/null || fail "mutated CEK patch is not a valid unified diff"

set +e
BLASTER_LAKE_PREP_CEK_PATCH="$mutant" "$SEMANTICS" >"$log" 2>&1
status=$?
set -e

if [ "$status" -eq 0 ]; then
  sed -n '1,240p' "$log" >&2
  fail "subtraction-to-addition semantic mutant survived the oracle gate"
fi

if grep -Fq -- "patch did not apply cleanly" "$log"; then
  sed -n '1,240p' "$log" >&2
  fail "semantic mutant died before compilation because its patch did not apply"
fi
grep -Fq -- "enabled #prep_uplc specialized CEK preparation" "$log" || {
  sed -n '1,240p' "$log" >&2
  fail "semantic mutant did not reach specialized CEK preparation"
}
grep -Fq -- "PrepCekDifferential.lean" "$log" || {
  sed -n '1,240p' "$log" >&2
  fail "semantic mutant did not reach the differential Lean module"
}
grep -Fq -- 'appliedPrepCekSubtract.prop ()' "$log" || {
  sed -n '1,240p' "$log" >&2
  fail "semantic mutant did not reach the specialized prop comparison"
}
grep -Fq -- 'Tactic `rfl` failed' "$log" || {
  sed -n '1,240p' "$log" >&2
  fail "semantic mutant failed for an unexpected reason"
}

printf '✓ upstream CEK oracle killed subtraction-to-addition mutant\n'
