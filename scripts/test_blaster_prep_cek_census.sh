#!/usr/bin/env bash
# Generate and check the exact no-Lake prepared-CEK product census.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CABOL_LOCAL="$REPO_ROOT/_build/default/src/cabol.exe"
MAPPINGS="$SCRIPT_DIR/cardano_ctf_mappings.sh"
GOLDEN="$REPO_ROOT/test/blaster_prep_cek/census.expected"
COVERAGE="$REPO_ROOT/test/blaster_prep_cek/coverage.tsv"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

for name in CABOL BLASTER_CTF_MATRIX_TIMEOUT_SECONDS BLASTER_LAKE_TIMEOUT_SECONDS \
  BLASTER_CTF_OPTIMIZATION_LEVEL BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT BLASTER_CTF_WORKDIR BLASTER_CTF_KEEP_WORKDIR; do
  if env | grep -q "^${name}="; then
    fail "official prepared-CEK census rejects inherited override: $name"
  fi
done

[ -x "$CABOL_LOCAL" ] || fail "local cabol executable is missing: $CABOL_LOCAL"
[ -r "$MAPPINGS" ] || fail "CTF mappings are missing"
[ -r "$GOLDEN" ] || fail "census golden is missing"
[ -r "$COVERAGE" ] || fail "semantic coverage map is missing"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$MAPPINGS"
sources=0
while IFS='|' read -r label _upstream file; do
  src="$REPO_ROOT/test/contracts/$file"
  [ -s "$src" ] || fail "missing mapped CTF source: $src"
  "$CABOL_LOCAL" compile -O 3 "$src" -o "$workdir/$label.uplc" \
    >"$workdir/$label.compile.log" 2>&1 || {
      sed -n '1,160p' "$workdir/$label.compile.log" >&2
      fail "failed to compile mapped CTF source: $label"
    }
  sources=$((sources + 1))
done < <(cardano_ctf_mappings)
[ "$sources" -eq 24 ] || fail "compiled $sources mapped sources, expected 24"

python3 - "$workdir" "$GOLDEN" "$COVERAGE" <<'PY'
from __future__ import annotations

import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
golden_path = pathlib.Path(sys.argv[2])
coverage_path = pathlib.Path(sys.argv[3])

TERM_ORDER = ["Apply", "Var", "Lam", "Const", "Delay", "Force", "Builtin", "Error", "Constr", "Case"]
PAREN_TERMS = {"lam": "Lam", "delay": "Delay", "force": "Force", "builtin": "Builtin", "con": "Const", "error": "Error", "constr": "Constr", "case": "Case"}
TOKEN = re.compile(r'--[^\n]*(?:\n|$)|\s+|[()\[\]]|"(?:\\.|[^"\\])*"|[^\s()\[\]]+')


def tokens(text: str) -> list[str]:
    result = []
    for match in TOKEN.finditer(text):
        token = match.group(0)
        if token.isspace() or token.startswith("--"):
            continue
        result.append(token)
    return result


class Parser:
    def __init__(self, stream: list[str], path: pathlib.Path):
        self.stream = stream
        self.path = path
        self.pos = 0
        self.forms: set[str] = set()
        self.builtins: set[str] = set()

    def take(self) -> str:
        if self.pos >= len(self.stream):
            raise ValueError(f"{self.path}: unexpected end of input")
        token = self.stream[self.pos]
        self.pos += 1
        return token

    def expect(self, expected: str) -> None:
        actual = self.take()
        if actual != expected:
            raise ValueError(f"{self.path}: expected {expected!r}, got {actual!r}")

    def skip_group_body(self) -> None:
        stack = [")"]
        while stack:
            token = self.take()
            if token == "(":
                stack.append(")")
            elif token == "[":
                stack.append("]")
            elif token in (")", "]"):
                if token != stack[-1]:
                    raise ValueError(f"{self.path}: mismatched delimiter {token!r}")
                stack.pop()

    def term(self) -> None:
        token = self.take()
        if token == "[":
            self.forms.add("Apply")
            count = 0
            while self.stream[self.pos] != "]":
                self.term()
                count += 1
            self.expect("]")
            if count < 2:
                raise ValueError(f"{self.path}: application has fewer than two terms")
            return
        if token == "(":
            head = self.take()
            form = PAREN_TERMS.get(head)
            if form is None:
                raise ValueError(f"{self.path}: unmapped parenthesized term handler {head!r}")
            self.forms.add(form)
            if head == "lam":
                self.take()  # binder
                self.term()
                self.expect(")")
            elif head in ("delay", "force"):
                self.term()
                self.expect(")")
            elif head == "builtin":
                self.builtins.add(self.take())
                self.expect(")")
            elif head == "error":
                self.expect(")")
            else:
                # Constants and future Constr/Case forms can contain nested
                # delimiters. Their presence is still reported to the golden.
                self.skip_group_body()
            return
        if token in (")", "]"):
            raise ValueError(f"{self.path}: unexpected delimiter {token!r}")
        self.forms.add("Var")

    def program(self) -> None:
        self.expect("(")
        self.expect("program")
        self.take()  # version
        self.term()
        self.expect(")")
        if self.pos != len(self.stream):
            raise ValueError(f"{self.path}: trailing tokens after program")


builtins: set[str] = set()
forms: set[str] = set()
paths = sorted(root.glob("*.uplc"))
if len(paths) != 24:
    raise SystemExit(f"expected 24 generated UPLC files, found {len(paths)}")
for path in paths:
    parser = Parser(tokens(path.read_text(encoding="utf-8")), path)
    parser.program()
    builtins.update(parser.builtins)
    forms.update(parser.forms)

actual_lines = [f"sources\t{len(paths)}"]
actual_lines.extend(f"builtin\t{name}" for name in sorted(builtins))
actual_lines.extend(f"term\t{name}" for name in TERM_ORDER if name in forms)
actual = "\n".join(actual_lines) + "\n"
expected = golden_path.read_text(encoding="utf-8")
if actual != expected:
    import difflib
    sys.stderr.writelines(difflib.unified_diff(expected.splitlines(True), actual.splitlines(True), fromfile=str(golden_path), tofile="generated-census"))
    raise SystemExit("generated prepared-CEK census differs from golden")

cell_ids: set[str] = set()
mapped_builtins: set[str] = set()
mapped_terms: set[str] = set()
for line_no, raw in enumerate(coverage_path.read_text(encoding="utf-8").splitlines(), 1):
    parts = raw.split("\t")
    if len(parts) not in (1, 2) or not parts[0]:
        raise SystemExit(f"{coverage_path}:{line_no}: malformed coverage row")
    cell = parts[0]
    if cell in cell_ids:
        raise SystemExit(f"{coverage_path}:{line_no}: duplicate coverage ID {cell}")
    cell_ids.add(cell)
    primitives = parts[1] if len(parts) == 2 else ""
    for primitive in filter(None, primitives.split(",")):
        kind, sep, name = primitive.partition(":")
        if not sep or kind not in ("builtin", "term") or not name:
            raise SystemExit(f"{coverage_path}:{line_no}: invalid primitive {primitive}")
        (mapped_builtins if kind == "builtin" else mapped_terms).add(name)

if len(cell_ids) != 34:
    raise SystemExit(f"semantic coverage map has {len(cell_ids)} IDs, expected exactly 34")
if mapped_builtins != builtins:
    raise SystemExit(f"builtin coverage mismatch: missing={sorted(builtins-mapped_builtins)} extra={sorted(mapped_builtins-builtins)}")
if mapped_terms != forms:
    raise SystemExit(f"term coverage mismatch: missing={sorted(forms-mapped_terms)} extra={sorted(mapped_terms-forms)}")
PY

printf '✓ exact 24-source census: 25 builtins, 8 term forms, 34 coverage IDs\n'
