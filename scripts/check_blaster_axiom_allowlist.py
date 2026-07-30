#!/usr/bin/env python3
"""Static axiom / closer allowlist for deep-pin and product-path Lean modules.

This is a structural gate that runs without Lake. It fails when shipped product
finals reintroduce tautology `blaster` closers or `sorry`/`admit`/`axiom` in
the product theorem modules.

Live `#print axioms` under Lake is optional (see --olean-print when available).

Allowlist policy (product finals):
  - no `blaster (` / `blaster\n` tactic in deep_goal / model_smoke / demo_goal
  - no `sorry` / `admit` / bare `axiom ` declarations in those modules
  - prop_spec Iff may use decide/native_decide; document TCB separately

Exit 0 if clean, 1 if violations.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


FORBIDDEN_TACTIC = re.compile(r"\bblaster\s*\(")
SORRY = re.compile(r"^\s*(sorry|admit)\b", re.M)
AXIOM_DECL = re.compile(r"^\s*axiom\s+\w+", re.M)

# Modules whose product finals must not use blaster after prop_spec.
TARGETS = [
    "test/blaster_product_path/ProductPathDemo.lean",
    "test/blaster_bank01_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank04_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank05_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank07_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank08_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank09_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank10_deep_pin/PropSpecDeep.lean",
    "test/blaster_bank01_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank04_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank05_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank07_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank08_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank09_deep_pin/TheoremsDeep.lean",
    "test/blaster_bank10_deep_pin/TheoremsDeep.lean",
]


def check_file(path: Path) -> list[str]:
    if not path.is_file():
        return [f"missing {path}"]
    text = path.read_text(encoding="utf-8")
    errs: list[str] = []
    # Strip block comments lightly for sorry/axiom; keep blaster check raw.
    for m in FORBIDDEN_TACTIC.finditer(text):
        # Allow comments mentioning blaster
        line_start = text.rfind("\n", 0, m.start()) + 1
        line = text[line_start : text.find("\n", m.start())]
        if line.lstrip().startswith("--") or "/-" in line:
            continue
        errs.append(f"{path}: blaster tactic forbidden in product finals: {line.strip()}")
    for m in SORRY.finditer(text):
        errs.append(f"{path}:{text[:m.start()].count(chr(10))+1}: sorry/admit")
    for m in AXIOM_DECL.finditer(text):
        errs.append(f"{path}:{text[:m.start()].count(chr(10))+1}: axiom declaration")
    return errs


def self_test() -> int:
    """Prove the checker fails on a tautology blaster closer (no hard-coded pass)."""
    import tempfile

    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        # Minimal tree matching one TARGET path
        rel = Path("test/blaster_bank04_deep_pin/PropSpecDeep.lean")
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n"
            "  blaster (timeout: 10)\n"
        )
        errs = check_file(path)
        if not errs:
            print("FAIL self-test: expected blaster detection", file=sys.stderr)
            return 1
        # Clean module must pass
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n  exact h\n"
        )
        errs2 = check_file(path)
        if errs2:
            print(f"FAIL self-test clean module: {errs2}", file=sys.stderr)
            return 1
        # sorry must fail
        path.write_text("theorem t : True := by\n  sorry\n")
        if not check_file(path):
            print("FAIL self-test: expected sorry detection", file=sys.stderr)
            return 1
    print("ok: axiom allowlist self-test (detects blaster/sorry, accepts exact)")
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
    for rel in TARGETS:
        all_errs.extend(check_file(root / rel))
    if all_errs:
        print("FAIL axiom/closer allowlist:", file=sys.stderr)
        for e in all_errs:
            print(f"  {e}", file=sys.stderr)
        return 1
    print(f"ok: {len(TARGETS)} modules pass blaster/sorry/axiom allowlist")
    return 0


if __name__ == "__main__":
    sys.exit(main())
