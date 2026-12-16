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

python3 - "$CHECKER" "$workdir" <<'PY'
import importlib.util
from pathlib import Path
import sys

checker_path, workdir = Path(sys.argv[1]), Path(sys.argv[2])
spec = importlib.util.spec_from_file_location("census_checker", checker_path)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

def census(name, text):
    path = workdir / name
    path.write_text(text, encoding="utf-8")
    return mod.parse_program(path)

# Terms nested in (case scrutinee branches...) and (constr tag args...)
# must be traversed, not skipped as an opaque group.
forms, builtins = census(
    "case-constr.uplc",
    "(program 1.1.0 (case (constr 0 (builtin addInteger) [(builtin headList) x])"
    " (lam a (builtin nullList)) (error)))\n",
)
assert forms == {"Case", "Constr", "Builtin", "Apply", "Var", "Lam", "Error"}, forms
assert builtins == {"addInteger", "headList", "nullList"}, builtins

forms, builtins = census(
    "constr-args.uplc",
    "(program 1.1.0 (constr 7 (con integer 1) [x (builtin tailList)]))\n",
)
assert forms == {"Constr", "Const", "Apply", "Var", "Builtin"}, forms
assert builtins == {"tailList"}, builtins

# Nullary constr and branchless case are legal terms.
forms, _ = census("nullary.uplc", "(program 1.1.0 (case (constr 0)))\n")
assert forms == {"Case", "Constr"}, forms

# String literals and comments are not terms, and a (con ...) data
# payload stays opaque even when it looks like terms.
forms, builtins = census(
    "opaque.uplc",
    '-- (builtin nope) [(builtin nope2) y]\n'
    '(program 1.1.0 [(con string "(builtin fake) [x x]")'
    ' (con data (Constr 0 [(builtin alsoFake)]))])\n',
)
assert forms == {"Apply", "Const"}, forms
assert builtins == set(), builtins
print("✓ census traverses case/constr terms and ignores literals/comments/data")
PY

printf '✓ census controls kill per-row primitive and row/fixture mismatches\n'
