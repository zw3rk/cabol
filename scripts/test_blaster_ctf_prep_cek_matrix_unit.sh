#!/usr/bin/env bash
# Verify the sealed prepared-CEK matrix without compiling any Lean project.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MATRIX="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.tsv"
EXECUTOR="$REPO_ROOT/test/blaster_prep_cek/run_ctf_matrix.sh"
FAKE_DRIVER="$REPO_ROOT/test/blaster_prep_cek/fake_ctf_driver.sh"
PRODUCT="$SCRIPT_DIR/test_blaster_ctf_prep_cek_matrix.sh"
MAPPINGS="$SCRIPT_DIR/cardano_ctf_mappings.sh"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

for path in "$MATRIX" "$EXECUTOR" "$FAKE_DRIVER" "$PRODUCT" "$MAPPINGS"; do
  [ -r "$path" ] || fail "required matrix test input is missing: $path"
done
[ -x "$EXECUTOR" ] && [ -x "$FAKE_DRIVER" ] && [ -x "$PRODUCT" ] ||
  fail "matrix test executables are not executable"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

labels="$workdir/matrix.labels"
mapped="$workdir/mapped.labels"
record="$workdir/matrix.actual"
: > "$record"
cut -f1 "$MATRIX" > "$labels"
# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$MAPPINGS"
cardano_ctf_mappings | cut -d '|' -f1 > "$mapped"
diff -u "$mapped" "$labels" || fail "matrix labels/order differ from all 24 committed CTF mappings"

[ "$(wc -l < "$MATRIX" | tr -d ' ')" -eq 24 ] || fail "matrix TSV must have exactly 24 rows"
[ "$(awk -F '\t' '$2 == "plain" && $3 == "1200" { n++ } END { print n+0 }' "$MATRIX")" -eq 19 ] || fail "unexpected plain/1200 row count"
[ "$(awk -F '\t' '$2 == "legacy-list" && $3 == "1200" { n++ } END { print n+0 }' "$MATRIX")" -eq 2 ] || fail "unexpected legacy-list/1200 row count"
grep -Fqx $'ctf-07-multisig-treasury-v2\tlegacy-list\t3600' "$MATRIX" || fail "CTF-07 profile or cap drifted"
grep -Fqx $'bank-04-lifecycle\tlegacy-list-data-only\t1200' "$MATRIX" || fail "bank-04 profile or cap drifted"
grep -Fqx $'bank-13-almost-there\tplain\t3600' "$MATRIX" || fail "bank-13 profile or cap drifted"

BLASTER_NIX_DEPS=/sealed/nix-deps \
LAKE=/sealed/proof-tools/bin/lake \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$record" \
  >"$workdir/executor.stdout" 2>"$workdir/executor.stderr"

if grep -Fq 'prepared-CEK product matrix complete' "$workdir/executor.stdout" "$workdir/executor.stderr"; then
  fail "unit executor printed the official product completion claim"
fi
[ "$(wc -l < "$record" | tr -d ' ')" -eq 24 ] || fail "fake driver did not execute 24 rows"

expected_targets=CabolBlaster.Prepared,CabolBlaster.Obligations,CabolBlaster.Theorems,CabolBlaster.Diagnostics
awk -F '\t' \
  -v cabol="$REPO_ROOT/_build/default/src/cabol.exe" \
  -v runner="$REPO_ROOT/scripts/run_blaster_manifest.sh" \
  -v targets="$expected_targets" '
  $6 != "0" || $7 != "1" || $8 != cabol || $9 != runner ||
  $10 != targets || $11 != "3" || $12 != "10000" || $13 != "10" ||
  $14 != "unset" { bad=1 }
  END { exit bad }
' "$record" || fail "fake driver observed an unsealed product control"

[ "$(awk -F '\t' '$2 == "plain" && $3 == "1200" && $4 == "unset" && $5 == "unset" { n++ } END { print n+0 }' "$record")" -eq 19 ] || fail "plain profile leaked legacy variables"
grep -Fqx $'ctf-07-multisig-treasury-v2\tlegacy-list\t3600\t1\tunset\t0\t1\t'"$REPO_ROOT/_build/default/src/cabol.exe"$'\t'"$REPO_ROOT/scripts/run_blaster_manifest.sh"$'\t'"$expected_targets"$'\t3\t10000\t10\tunset' "$record" || fail "CTF-07 sealed environment drifted"
grep -Fqx $'bank-04-lifecycle\tlegacy-list-data-only\t1200\t1\t1\t0\t1\t'"$REPO_ROOT/_build/default/src/cabol.exe"$'\t'"$REPO_ROOT/scripts/run_blaster_manifest.sh"$'\t'"$expected_targets"$'\t3\t10000\t10\tunset' "$record" || fail "bank-04 sealed environment drifted"

for name in \
  BLASTER_CTF_MATRIX_DRIVER BLASTER_CTF_MATRIX_TIMEOUT_SECONDS \
  BLASTER_LAKE_TIMEOUT_SECONDS BLASTER_LAKE_PREP_CEK_PATCH CABOL \
  BLASTER_MANIFEST_RUNNER BLASTER_CTF_CASES BLASTER_CTF_TARGETS \
  BLASTER_CTF_OPTIMIZATION_LEVEL BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT BLASTER_CTF_WORKDIR BLASTER_CTF_KEEP_WORKDIR; do
  if env "$name=poison" "$PRODUCT" >"$workdir/reject.stdout" 2>"$workdir/reject.stderr"; then
    fail "official product matrix accepted forbidden override: $name"
  fi
  grep -Fq "rejects inherited override: $name" "$workdir/reject.stderr" ||
    fail "official product matrix rejected $name for an unexpected reason"
done

printf '✓ sealed exact 24-row matrix, caps, paths, controls, and environment isolation\n'
