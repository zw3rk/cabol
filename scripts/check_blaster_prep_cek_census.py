#!/usr/bin/env python3
"""Check exact product and per-fixture prepared-CEK UPLC coverage."""

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

from __future__ import annotations

import difflib
from pathlib import Path
import re
import sys


TERM_ORDER = [
    "Apply", "Var", "Lam", "Const", "Delay", "Force", "Builtin", "Error",
    "Constr", "Case",
]
PAREN_TERMS = {
    "lam": "Lam",
    "delay": "Delay",
    "force": "Force",
    "builtin": "Builtin",
    "con": "Const",
    "error": "Error",
    "constr": "Constr",
    "case": "Case",
}
TOKEN = re.compile(
    r'--[^\n]*(?:\n|$)|\s+|[()\[\]]|"(?:\\.|[^"\\])*"|[^\s()\[\]]+'
)


def tokens(text: str) -> list[str]:
    result: list[str] = []
    for match in TOKEN.finditer(text):
        token = match.group(0)
        if token.isspace() or token.startswith("--"):
            continue
        result.append(token)
    return result


class Parser:
    def __init__(self, stream: list[str], path: Path):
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
            raise ValueError(
                f"{self.path}: expected {expected!r}, got {actual!r}"
            )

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
                    raise ValueError(
                        f"{self.path}: mismatched delimiter {token!r}"
                    )
                stack.pop()

    def term(self) -> None:
        token = self.take()
        if token == "[":
            self.forms.add("Apply")
            count = 0
            while True:
                # DEF-G-11: truncated UPLC must surface as the caller's
                # caught ValueError, not an escaping IndexError.
                if self.pos >= len(self.stream):
                    raise ValueError(f"{self.path}: truncated application")
                if self.stream[self.pos] == "]":
                    break
                self.term()
                count += 1
            self.expect("]")
            if count < 2:
                raise ValueError(
                    f"{self.path}: application has fewer than two terms"
                )
            return
        if token == "(":
            head = self.take()
            form = PAREN_TERMS.get(head)
            if form is None:
                raise ValueError(
                    f"{self.path}: unmapped parenthesized term handler {head!r}"
                )
            self.forms.add(form)
            if head == "lam":
                self.take()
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
            elif head == "con":
                # Constant payload is data, not terms: keep it opaque so
                # bracketed data literals cannot masquerade as terms.
                self.skip_group_body()
            elif head in {"constr", "case"}:
                if head == "constr":
                    if not re.fullmatch(r"[0-9]+", self.take()):
                        raise ValueError(f"{self.path}: expected natural constructor tag")
                else:
                    self.term()  # required scrutinee
                while self.pos < len(self.stream) and self.stream[self.pos] != ")":
                    self.term()
                self.expect(")")
            else:
                raise ValueError(f"{self.path}: no census traversal for {head!r}")
            return
        if token in (")", "]"):
            raise ValueError(f"{self.path}: unexpected delimiter {token!r}")
        self.forms.add("Var")

    def program(self) -> None:
        self.expect("(")
        self.expect("program")
        self.take()
        self.term()
        self.expect(")")
        if self.pos != len(self.stream):
            raise ValueError(f"{self.path}: trailing tokens after program")


def parse_program(path: Path) -> tuple[set[str], set[str]]:
    parser = Parser(tokens(path.read_text(encoding="utf-8")), path)
    parser.program()
    return parser.forms, parser.builtins


def canonical_primitives(
    forms: set[str], builtins: set[str]
) -> tuple[str, ...]:
    return tuple(
        [f"term:{name}" for name in TERM_ORDER if name in forms]
        + [f"builtin:{name}" for name in sorted(builtins)]
    )


def parse_coverage(path: Path) -> dict[str, tuple[str, ...]]:
    rows: dict[str, tuple[str, ...]] = {}
    for line_no, raw in enumerate(
        path.read_text(encoding="utf-8").splitlines(), 1
    ):
        parts = raw.split("\t")
        if len(parts) not in (1, 2) or not parts[0]:
            raise SystemExit(f"{path}:{line_no}: malformed coverage row")
        cell = parts[0]
        if cell in rows:
            raise SystemExit(f"{path}:{line_no}: duplicate coverage ID {cell}")
        primitives = tuple(filter(None, parts[1].split(","))) if len(parts) == 2 else ()
        if len(primitives) != len(set(primitives)):
            raise SystemExit(f"{path}:{line_no}: duplicate primitive for {cell}")
        for primitive in primitives:
            kind, sep, name = primitive.partition(":")
            if not sep or kind not in ("builtin", "term") or not name:
                raise SystemExit(
                    f"{path}:{line_no}: invalid primitive {primitive}"
                )
        rows[cell] = primitives
    return rows


def check_fixtures(
    fixture_dir: Path, coverage_path: Path
) -> tuple[set[str], set[str]]:
    paths = sorted(fixture_dir.glob("*.uplc"))
    coverage = parse_coverage(coverage_path)
    fixture_ids = {path.stem for path in paths}
    coverage_ids = set(coverage)
    if fixture_ids != coverage_ids:
        raise SystemExit(
            "coverage rows and semantic fixtures differ: "
            f"missing_rows={sorted(fixture_ids - coverage_ids)} "
            f"missing_fixtures={sorted(coverage_ids - fixture_ids)}"
        )
    if len(paths) != 51:
        raise SystemExit(
            f"expected 51 semantic UPLC fixtures, found {len(paths)}"
        )

    union_forms: set[str] = set()
    union_builtins: set[str] = set()
    for path in paths:
        forms, builtins = parse_program(path)
        actual = canonical_primitives(forms, builtins)
        expected = coverage[path.stem]
        if actual != expected:
            raise SystemExit(
                f"fixture coverage mismatch for {path.stem}: "
                f"expected={list(expected)!r} actual={list(actual)!r}"
            )
        union_forms.update(forms)
        union_builtins.update(builtins)
    return union_forms, union_builtins


def check_product(product_dir: Path, golden_path: Path) -> tuple[set[str], set[str]]:
    paths = sorted(product_dir.glob("*.uplc"))
    if len(paths) != 24:
        raise SystemExit(f"expected 24 generated UPLC files, found {len(paths)}")
    forms: set[str] = set()
    builtins: set[str] = set()
    for path in paths:
        path_forms, path_builtins = parse_program(path)
        forms.update(path_forms)
        builtins.update(path_builtins)

    actual_lines = [f"sources\t{len(paths)}"]
    actual_lines.extend(f"builtin\t{name}" for name in sorted(builtins))
    actual_lines.extend(f"term\t{name}" for name in TERM_ORDER if name in forms)
    actual = "\n".join(actual_lines) + "\n"
    expected = golden_path.read_text(encoding="utf-8")
    if actual != expected:
        sys.stderr.writelines(
            difflib.unified_diff(
                expected.splitlines(True),
                actual.splitlines(True),
                fromfile=str(golden_path),
                tofile="generated-census",
            )
        )
        raise SystemExit("generated prepared-CEK census differs from golden")
    return forms, builtins


def main(argv: list[str]) -> None:
    if len(argv) == 4 and argv[1] == "--fixtures-only":
        check_fixtures(Path(argv[2]), Path(argv[3]))
        return
    if len(argv) != 5:
        raise SystemExit(
            "usage: check_blaster_prep_cek_census.py "
            "PRODUCT_DIR FIXTURE_DIR GOLDEN COVERAGE\n"
            "   or: check_blaster_prep_cek_census.py "
            "--fixtures-only FIXTURE_DIR COVERAGE"
        )

    product_forms, product_builtins = check_product(
        Path(argv[1]), Path(argv[3])
    )
    fixture_forms, fixture_builtins = check_fixtures(
        Path(argv[2]), Path(argv[4])
    )
    # Keep regression witnesses for the two list primitives displaced by
    # native cases, plus mkPairData for the PairData dispatch witness.
    expected_builtins = product_builtins | {"mkNilData", "nullList", "mkPairData"}
    if fixture_forms != product_forms or fixture_builtins != expected_builtins:
        raise SystemExit(
            "semantic fixture union differs from generated product census: "
            f"missing_terms={sorted(product_forms - fixture_forms)} "
            f"extra_terms={sorted(fixture_forms - product_forms)} "
            f"missing_builtins={sorted(expected_builtins - fixture_builtins)} "
            f"extra_builtins={sorted(fixture_builtins - expected_builtins)}"
        )


if __name__ == "__main__":
    main(sys.argv)
