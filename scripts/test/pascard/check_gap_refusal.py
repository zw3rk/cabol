#!/usr/bin/env python3
"""Refusal gate for RECORDED-GAP PasCard units (lane 88 r31, N1).

A gap unit ships no artifact: its .pascard must REFUSE to compile with
the current toolchain. This is the behavioral backstop behind the
static gap-claim sweep in check_corpus_records.py — if a gap file ever
starts compiling (re-pin, toolchain drift, guard deletion), this gate
fails on the unit instead of letting the static text checks pass.

For every unit whose live class (coverage.jsonl [r27_class]) is
RECORDED-GAP, run `pascard compile FILE -o OUT` and require:
  - nonzero exit, AND
  - no output file written.

Any unit that compiles (exit 0) or leaves an artifact behind fails.

Usage:
    PASCARD_BIN=_build/default/src/pascard/pascard_main.exe \
      python3 scripts/test/pascard/check_gap_refusal.py [--only CU-013,...]

Measure: refusal on the unit's own tracked .pascard with the tree's
current compiler. Runs from the repo root.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
CORPUS = REPO / "corpus-idiomatic/cardano-2026-08-29"


def find_cli() -> str:
    env = os.environ.get("PASCARD_BIN", "")
    if env:
        return env
    for cand in (
        REPO / "_build/default/src/pascard/pascard_main.exe",
        REPO / "_build/install/default/bin/pascard",
    ):
        if cand.exists():
            return str(cand)
    raise SystemExit(
        "no pascard CLI found: set PASCARD_BIN or build it (make pascard)")


def gap_units(only: str) -> list[tuple[str, Path]]:
    cov = [
        json.loads(line)
        for line in (CORPUS / "coverage.jsonl").read_text().splitlines()
        if line.strip()
    ]
    sel = {s.strip() for s in only.split(",") if s.strip()} if only else set()
    out = []
    for r in cov:
        if r.get("language") != "pascard":
            continue
        if not r.get("artifact", "").endswith(".pascard"):
            continue
        if r.get("r27_class") != "RECORDED-GAP":
            continue
        short = r["artifact"].split("/")[-2]
        unit = short.split("-")[0] + "-" + short.split("-")[1]
        if sel and unit not in sel and short not in sel:
            continue
        out.append((unit, REPO / r["artifact"]))
    return sorted(out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--only", default="",
                    help="comma-separated CU-NNN subset (bite proof)")
    ap.add_argument("--timeout", type=int, default=120)
    args = ap.parse_args()
    cli = find_cli()
    units = gap_units(args.only)
    if not units:
        print("no RECORDED-GAP units selected")
        return 2
    bad: list[str] = []
    with tempfile.TemporaryDirectory(prefix="gap-refusal-") as tmp:
        for unit, art in units:
            if not art.exists():
                bad.append("%s: artifact missing %s" % (unit, art))
                continue
            outp = Path(tmp) / (unit + ".uplc")
            try:
                p = subprocess.run(
                    [cli, "compile", str(art), "-o", str(outp)],
                    capture_output=True, text=True, timeout=args.timeout)
            except subprocess.TimeoutExpired:
                bad.append("%s: compile timed out (refusal expected fast)"
                           % unit)
                continue
            if p.returncode == 0:
                bad.append("%s: COMPILES (exit 0) — gap no longer refuses"
                           % unit)
            elif outp.exists():
                bad.append("%s: refused (exit %d) but wrote %s"
                           % (unit, p.returncode, outp.name))
    print("gap refusal: %d units, %d failures" % (len(units), len(bad)))
    for b in bad:
        print("  FAIL " + b)
    if bad:
        return 1
    print("PASS: every RECORDED-GAP unit refuses to compile, no artifact written")
    return 0


if __name__ == "__main__":
    sys.exit(main())
