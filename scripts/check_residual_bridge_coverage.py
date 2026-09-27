#!/usr/bin/env python3
"""Fail-loud residual Data-builtin coverage against the bridge library.

Usage:
  scripts/check_residual_bridge_coverage.py \\
      --manifest path/to/cabol-residual-bridges.json \\
      --census path/to/residual-census.txt

Census format (from PropBodyInspect / residual census):
  lines like:  104\\tPlutusCore.UPLC.Term.BuiltinFun.UnConstrData
  or:          UnConstrData 104

Exit 0 if every residual Data builtin with nonzero count has a bridge.
Exit 1 if any required residual builtin lacks a bridge (fail-loud).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

BUILTIN_ALIASES = {
    "UnConstrData": "UnConstrData",
    "UnMapData": "UnMapData",
    "UnListData": "UnListData",
    "UnIData": "UnIData",
    "UnBData": "UnBData",
    "EqualsData": "EqualsData",
    "EqualsInteger": "EqualsInteger",
    "HeadList": "HeadList",
    "TailList": "TailList",
    "NullList": "NullList",
    "FstPair": "FstPair",
    "SndPair": "SndPair",
    "IfThenElse": "IfThenElse",
    "AddInteger": "AddInteger",
    "SubtractInteger": "SubtractInteger",
    "LessThanInteger": "LessThanInteger",
    "toData": "toData",
    "lovelaceOf": "lovelaceOf",
    "valueOf": "valueOf",
}

# Builtins that MUST have bridges when present in residual (product policy).
CRITICAL = {
    "UnConstrData",
    "EqualsData",
    "UnMapData",
    "UnListData",
    "UnIData",
    "UnBData",
}


def parse_census(path: Path) -> Counter:
    counts: Counter = Counter()
    text = path.read_text()
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or line.startswith("---"):
            continue
        # "104\t....BuiltinFun.UnConstrData" or "104 UnConstrData"
        m = re.match(r"^(\d+)\s+(\S+)$", line)
        if not m:
            m = re.match(r"^(\d+)\t(\S+)$", line)
        if not m:
            # "UnConstrData: 104" / "UnConstrData 104"
            m2 = re.match(r"^(\w+)\s*[:=]?\s*(\d+)\s*$", line)
            if m2:
                name, n = m2.group(1), int(m2.group(2))
                for k, v in BUILTIN_ALIASES.items():
                    if k.lower() in name.lower():
                        counts[v] += n
                        break
            continue
        n, name = int(m.group(1)), m.group(2)
        # DEF-G-11: count each name once — if the alias loop matched, the
        # toData/lovelaceOf/valueOf marker checks below must not add the same
        # occurrences again.
        alias_matched = False
        for k, v in BUILTIN_ALIASES.items():
            if name.endswith(k) or name == k or k in name:
                counts[v] += n
                alias_matched = True
                break
        if alias_matched:
            continue
        if "toData" in name or name.endswith("IsData.toData"):
            counts["toData"] += n
        if "lovelaceOf" in name:
            counts["lovelaceOf"] += n
        if "valueOf" in name:
            counts["valueOf"] += n
    return counts


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--manifest", type=Path, required=True)
    ap.add_argument("--census", type=Path, required=True)
    ap.add_argument(
        "--allow-missing",
        action="append",
        default=[],
        help="Builtin name allowed without bridge (escape hatch; prefer none)",
    )
    args = ap.parse_args()

    manifest = json.loads(args.manifest.read_text())
    bridged = {b["builtin"] for b in manifest.get("bridges", [])}
    # Always treat base unConstr lemmas as covering UnConstrData even if only listed once
    for b in manifest.get("bridges", []):
        bridged.add(b["builtin"])

    counts = parse_census(args.census)
    missing = []
    for builtin, n in sorted(counts.items()):
        if n <= 0:
            continue
        if builtin not in CRITICAL and builtin not in manifest.get(
            "required_residual_builtins", []
        ):
            # informational only for non-critical
            if builtin not in bridged:
                print(f"info: residual {builtin} x{n} has no dedicated bridge (non-critical)")
            continue
        if builtin in args.allow_missing:
            print(f"warn: allowing missing bridge for {builtin} x{n}")
            continue
        if builtin not in bridged:
            missing.append((builtin, n))

    if missing:
        print("FAIL: residual Data builtins without bridges:", file=sys.stderr)
        for b, n in missing:
            print(f"  - {b} (count={n})", file=sys.stderr)
        print(
            "Add a bridge lemma and register it in cabol-residual-bridges.json",
            file=sys.stderr,
        )
        sys.exit(1)

    print("ok: residual critical builtins covered by bridge library")
    for b, n in sorted(counts.items()):
        if n > 0:
            flag = "bridged" if b in bridged else "info"
            print(f"  {flag}: {b} x{n}")
    sys.exit(0)


if __name__ == "__main__":
    main()
