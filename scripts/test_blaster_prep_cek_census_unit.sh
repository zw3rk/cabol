#!/usr/bin/env bash
# Kill semantic-fixture census row and fixture mismatches without compiling CABOL.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CHECKER="$SCRIPT_DIR/check_blaster_prep_cek_census.py"
FIXTURES="$REPO_ROOT/test/blaster_prep_cek/fixtures"
COVERAGE="$REPO_ROOT/test/blaster_prep_cek/coverage.tsv"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -r "$CHECKER" ] || fail "prepared-CEK census checker is missing"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

cp -R "$FIXTURES" "$workdir/fixtures"
cp "$COVERAGE" "$workdir/coverage.tsv"

python3 "$CHECKER" --fixtures-only "$workdir/fixtures" "$workdir/coverage.tsv"

python3 - "$workdir/coverage.tsv" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
old = "integer-add\tterm:Apply,term:Const,term:Builtin,builtin:addInteger"
new = "integer-add\tterm:Apply,term:Const,term:Builtin,builtin:subtractInteger"
if text.count(old) != 1:
    raise SystemExit("integer-add coverage control anchor changed")
path.write_text(text.replace(old, new), encoding="utf-8")
PY
if python3 "$CHECKER" --fixtures-only "$workdir/fixtures" "$workdir/coverage.tsv" \
    >"$workdir/row.stdout" 2>"$workdir/row.stderr"; then
  fail "census checker accepted a killed per-row primitive mapping"
fi
grep -Fq 'fixture coverage mismatch for integer-add' "$workdir/row.stderr" ||
  fail "row mismatch control failed for an unexpected reason"

cp "$COVERAGE" "$workdir/coverage.tsv"
rm -- "$workdir/fixtures/integer-add.uplc"
if python3 "$CHECKER" --fixtures-only "$workdir/fixtures" "$workdir/coverage.tsv" \
    >"$workdir/fixture.stdout" 2>"$workdir/fixture.stderr"; then
  fail "census checker accepted a killed semantic fixture"
fi
grep -Fq 'coverage rows and semantic fixtures differ' "$workdir/fixture.stderr" ||
  fail "fixture mismatch control failed for an unexpected reason"

printf '✓ census controls kill per-row primitive and row/fixture mismatches\n'
