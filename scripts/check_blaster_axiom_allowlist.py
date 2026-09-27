#!/usr/bin/env python3
"""Static axiom / closer allowlist for deep-pin and product-path Lean modules.

This is a structural gate that runs without Lake. It fails when shipped product
finals reintroduce tautology `blaster` closers or `sorry`/`admit`/`axiom` in
the product theorem modules.

Live `#print axioms` under Lake is optional (see --olean-print when available).

Allowlist policy (product / pattern finals):
  - no bare `blaster` tactic (with or without `(`) after comment strip, except
    documented NC modules that may only use `blaster … (solve-result: 2)`
  - no `sorry` / `admit` / bare `axiom ` declarations
  - prop_spec Iff may use decide/native_decide; document TCB separately

Exit 0 if clean, 1 if violations.
"""
from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path


# Bare tactic use: `blaster` as a word (with or without following `(`).
FORBIDDEN_BLASTER = re.compile(r"\bblaster\b")
# NC-allowed form: blaster (…) that includes solve-result: 2 (expect non-Valid).
NC_BLASTER_OK = re.compile(
    r"\bblaster\b(?:(?!\bblaster\b).)*?\(solve-result:\s*2\)",
    re.S,
)
# DEF-G-04: no ^ anchor — term-mode `theorem t : P := sorry` and match-arm
# sorries are indented arbitrarily or mid-line; word boundaries suffice.
SORRY = re.compile(r"\b(sorry|admit)\b", re.M)
AXIOM_DECL = re.compile(r"^\s*axiom\s+\w+", re.M)


@dataclass(frozen=True)
class Target:
    rel: str
    # If True, any bare/paren blaster fails. If False, only non-NC blaster fails.
    forbid_all_blaster: bool = True


def _deep_pin_targets() -> list[Target]:
    banks = ("01", "04", "05", "07", "08", "09", "10")
    files = (
        "PinnedConversion.lean",
        "PreparedDeep.lean",
        "PreparedComposed.lean",  # optional single-prep pin composition (bank-09+)
        "PropSpecDeep.lean",
        "PropSpecDeepNC.lean",
        "TheoremsDeep.lean",
        "Refinement.lean",  # optional Obligations→model refinement (bank-09+)
    )
    out: list[Target] = []
    for bank in banks:
        for fname in files:
            # PropSpecDeepNC is still a final-ish module: constructive NC only,
            # no blaster closers (current corpus uses prop_spec counterexamples).
            out.append(
                Target(f"test/blaster_bank{bank}_deep_pin/{fname}", True)
            )
    return out


TARGETS: list[Target] = [
    Target("test/blaster_product_path/ProductPathDemo.lean", True),
    # Demo NC may use blaster with solve-result: 2 only (expect undetermined).
    Target("test/blaster_product_path/ProductPathDemoNC.lean", False),
] + _deep_pin_targets()


def strip_lean_comments(text: str) -> str:
    """Remove Lean line (`--`) and nested block (`/- … -/`) comments."""
    out: list[str] = []
    i = 0
    n = len(text)
    block_depth = 0
    while i < n:
        if block_depth > 0:
            if text.startswith("/-", i):
                block_depth += 1
                i += 2
                continue
            if text.startswith("-/", i):
                block_depth -= 1
                i += 2
                continue
            i += 1
            continue
        if text.startswith("/-", i):
            block_depth = 1
            i += 2
            continue
        if text.startswith("--", i):
            nl = text.find("\n", i)
            if nl < 0:
                break
            out.append("\n")
            i = nl + 1
            continue
        out.append(text[i])
        i += 1
    return "".join(out)


def _line_at(text: str, pos: int) -> str:
    line_start = text.rfind("\n", 0, pos) + 1
    line_end = text.find("\n", pos)
    if line_end < 0:
        line_end = len(text)
    return text[line_start:line_end]


def check_file(path: Path, forbid_all_blaster: bool = True) -> list[str]:
    if not path.is_file():
        return [f"missing {path}"]
    raw = path.read_text(encoding="utf-8")
    text = strip_lean_comments(raw)
    errs: list[str] = []

    # Collect NC-allowed blaster spans so we can skip those matches.
    nc_spans: list[tuple[int, int]] = []
    if not forbid_all_blaster:
        for m in NC_BLASTER_OK.finditer(text):
            nc_spans.append((m.start(), m.end()))

    def in_nc(pos: int) -> bool:
        return any(a <= pos < b for a, b in nc_spans)

    for m in FORBIDDEN_BLASTER.finditer(text):
        if not forbid_all_blaster and in_nc(m.start()):
            continue
        line = _line_at(text, m.start())
        errs.append(
            f"{path}: blaster tactic forbidden in product/pattern finals: {line.strip()}"
        )
    for m in SORRY.finditer(text):
        errs.append(f"{path}:{text[: m.start()].count(chr(10)) + 1}: sorry/admit")
    for m in AXIOM_DECL.finditer(text):
        errs.append(
            f"{path}:{text[: m.start()].count(chr(10)) + 1}: axiom declaration"
        )
    return errs


def self_test() -> int:
    """Prove the checker fails on bare blaster, blaster(, axiom in PinnedConversion;
    accepts exact; ignores commented blaster; allows NC solve-result: 2 only."""
    import tempfile

    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        rel = Path("test/blaster_bank04_deep_pin/PropSpecDeep.lean")
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)

        # 1) Parenthesized blaster must fail
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n"
            "  blaster (timeout: 10)\n"
        )
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected blaster ( detection", file=sys.stderr)
            return 1

        # 2) Bare blaster (no paren) must fail
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n  blaster\n"
        )
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected bare blaster detection", file=sys.stderr)
            return 1

        # 3) Clean exact must pass
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n  exact h\n"
        )
        errs2 = check_file(path, forbid_all_blaster=True)
        if errs2:
            print(f"FAIL self-test clean module: {errs2}", file=sys.stderr)
            return 1

        # 4) sorry must fail
        path.write_text("theorem t : True := by\n  sorry\n")
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected sorry detection", file=sys.stderr)
            return 1

        # 4b) DEF-G-04: term-mode sorry (mid-line, not at line start) must fail
        path.write_text("theorem t : True := sorry\n")
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected term-mode sorry detection", file=sys.stderr)
            return 1

        # 5) Comment-only blaster must pass (strip comments)
        path.write_text(
            "theorem t (h : True) : True := by\n"
            "  -- blaster (timeout: 10)\n"
            "  exact h\n"
            "/- blaster (timeout: 99) -/\n"
        )
        if check_file(path, forbid_all_blaster=True):
            print(
                "FAIL self-test: commented blaster should be ignored after strip",
                file=sys.stderr,
            )
            return 1

        # 6) axiom in PinnedConversion path must fail
        pin_rel = Path("test/blaster_bank04_deep_pin/PinnedConversion.lean")
        pin_path = root / pin_rel
        pin_path.parent.mkdir(parents=True, exist_ok=True)
        pin_path.write_text("axiom sneaky : True\ntheorem t : True := sneaky\n")
        if not check_file(pin_path, forbid_all_blaster=True):
            print(
                "FAIL self-test: expected axiom detection in PinnedConversion",
                file=sys.stderr,
            )
            return 1

        # 7) bare axiom-free PinnedConversion passes
        pin_path.write_text("def pin : Nat := 0\n")
        if check_file(pin_path, forbid_all_blaster=True):
            print(
                "FAIL self-test: clean PinnedConversion should pass",
                file=sys.stderr,
            )
            return 1

        # 8) NC module: solve-result: 2 allowed; bare blaster / solve-result: 1 not
        nc = root / "nc.lean"
        nc.write_text(
            "theorem t : True := by\n"
            "  blaster (verbose: 1) (timeout: 10) (solve-result: 2)\n"
        )
        if check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: NC solve-result: 2 should be allowed",
                file=sys.stderr,
            )
            return 1
        nc.write_text(
            "theorem t : True := by\n"
            "  blaster (verbose: 1) (timeout: 10) (solve-result: 1)\n"
        )
        if not check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: NC solve-result: 1 must be forbidden",
                file=sys.stderr,
            )
            return 1
        nc.write_text("theorem t : True := by\n  blaster\n")
        if not check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: bare blaster in NC module must be forbidden",
                file=sys.stderr,
            )
            return 1

    print(
        "ok: axiom allowlist self-test "
        "(bare blaster, blaster(, comment strip, PinnedConversion axiom, "
        "NC solve-result:2, exact)"
    )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
    )
    ap.add_argument(
        "--self-test",
        action="store_true",
        help="Run negative/positive unit checks on the detector itself",
    )
    args = ap.parse_args()
    if args.self_test:
        return self_test()
    root: Path = args.repo_root
    all_errs: list[str] = []
    scanned = 0
    for t in TARGETS:
        p = root / t.rel
        if not p.is_file():
            bank_dir = p.parent
            # Optional stages only if the bank directory itself is missing.
            optional_names = (
                "PinnedConversion.lean",
                "PreparedDeep.lean",
                "PreparedComposed.lean",
                "PropSpecDeepNC.lean",
                "Refinement.lean",
            )
            if any(t.rel.endswith(n) for n in optional_names):
                # Optional stage: skip if bank dir missing OR file simply not shipped.
                if not bank_dir.is_dir() or not p.is_file():
                    continue
            all_errs.append(f"missing {t.rel}")
            continue
        scanned += 1
        all_errs.extend(check_file(p, forbid_all_blaster=t.forbid_all_blaster))
    if all_errs:
        print("FAIL axiom/closer allowlist:", file=sys.stderr)
        for e in all_errs:
            print(f"  {e}", file=sys.stderr)
        return 1
    print(
        f"ok: {scanned} modules pass blaster/sorry/axiom allowlist "
        f"({len(TARGETS)} targets; comments stripped)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
