#!/usr/bin/env python3
"""Static decode-walk split for one compiled UPLC program (lane 63).

Counts the builtins that make up ledger-context decode walks in a
compiled ``.uplc`` text artifact: ``unConstrData`` (record unwraps),
``fstPair``/``sndPair`` (pair projections), ``headList``/``tailList``/
``nullList``/``chooseList`` (list walks), ``chooseData`` (kind tests)
and ``error`` terms (reject leaves). Given several artifacts of one
program (e.g. pre-lane-61, HEAD default, HEAD ``--unchecked``), prints
one table with deltas against the first column, so the added checks'
share is visible without parsing UPLC.

Costs (fee/cpu/mem) are not computed here; join ``text_bytes`` with
``scripts/test/family/ledgershape_survey.py`` (valid row cpu/memory)
or ``scripts/cost/measure.py`` rows. Fee law: fee =
44*flat_bytes + 0.0577*mem + 0.0000721*cpu (bytes dominate).

Usage:
  python3 scripts/cost/walk_split.py \
    --col pre61=path/a.uplc --col head=path/b.uplc [--col nogate=path/c.uplc]

Only the fixed ``pluc`` on PATH-adjacent nix store path evaluates;
this script never evaluates, it only counts.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

WALK_BUILTINS = (
    "unConstrData",
    "fstPair",
    "sndPair",
    "headList",
    "tailList",
    "nullList",
    "chooseData",
    "chooseList",
)


def count_builtins(text: str) -> dict:
    counts = {}
    for name in WALK_BUILTINS:
        counts[name] = len(re.findall(r"\(builtin " + re.escape(name) + r"\)", text))
    counts["error"] = len(re.findall(r"\(error\)", text))
    return counts


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Static decode-walk split.")
    parser.add_argument(
        "--col",
        action="append",
        default=[],
        metavar="LABEL=PATH",
        help="One artifact column; repeat. Deltas print against the first.",
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    if not args.col:
        print("walk_split.py: need at least one --col LABEL=PATH", file=sys.stderr)
        return 2
    cols = []
    for spec in args.col:
        label, _, path = spec.partition("=")
        if not label or not path:
            print(f"walk_split.py: bad --col {spec!r}, want LABEL=PATH", file=sys.stderr)
            return 2
        text = Path(path).read_text(encoding="utf-8")
        cols.append((label, len(text.encode("utf-8")), count_builtins(text)))
    keys = ["text_bytes", *WALK_BUILTINS, "error"]
    rows = {k: [c[1] if k == "text_bytes" else c[2][k] for c in cols] for k in keys}
    width = max([10] + [len(label) for label, _, _ in cols])
    header = f"{'metric':<12}" + "".join(f"{label:>{width}}" for label, _, _ in cols)
    if len(cols) > 1:
        header += "".join(
            f"{'d(' + cols[i][0] + '-' + cols[0][0] + ')':>{width}}"
            for i in range(1, len(cols))
        )
    print(header)
    for k in keys:
        line = f"{k:<12}" + "".join(f"{v:>{width}}" for v in rows[k])
        if len(cols) > 1:
            line += "".join(f"{rows[k][i] - rows[k][0]:+{width}d}" for i in range(1, len(cols)))
        print(line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
