#!/usr/bin/env python3
"""F10: user-Data rows are identical across the five locked fixtures.

Usage:
  check_unchecked_user_rows.py MATRIX.json --reference REF --case ID [--case ID ...]

Exits 0 iff every user-subject row (scripts/cost/guard.py row_subject)
has the same verdict in every case, and every case has the same user
rows. Ledger and purpose rows are not compared: those classes may
change verdicts and kinds on their own subjects, and fault-guards may
change a reject kind from check to evaluator fault.

Under D2 (user decision 2026-11-05) a default-level reject row may
arrive as an evaluator fault instead of the named check, per frontend,
so a same-verdict reject row whose kind moves between check and
evaluator is tolerated (reported, not a failure). Rows compiled below
O3 stay strict: the allowance needs default/O3 emission on both sides,
read off each case's recorded compile command (shared with guard's D2
compare). Accept to reject (or the reverse) always fails.
"""

import argparse
import json
import sys

sys.path.insert(0, "scripts")

from cost.guard import _argv_opts_below_o3, row_subject  # noqa: E402


def load_matrix(path):
    try:
        with open(path, encoding="utf-8") as handle:
            document = json.load(handle)
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        detail = " ".join(str(exc).split())
        raise SystemExit(f"{path}: no usable matrix ({detail}); "
                         "a previous step may have failed") from exc
    cases = document.get("cases") if isinstance(document, dict) else None
    if not isinstance(cases, list):
        raise SystemExit(f"{path}: no cases list")
    by_id = {}
    for case in cases:
        if isinstance(case, dict) and "case_id" in case:
            by_id[case["case_id"]] = case
    return by_id


def user_rows(case):
    rows = case.get("rows") if isinstance(case, dict) else None
    if not isinstance(rows, list):
        raise SystemExit("case has no rows list")
    out = {}
    for row in rows:
        if not isinstance(row, dict):
            continue
        name = row.get("name")
        if not name or row_subject(name) != "user":
            continue
        out[name] = (row.get("verdict"), row.get("reject_kind"))
    return out


def strict_below_o3(reference, case):
    """True when either side compiled below O3: no D2 kind tolerance."""
    return _argv_opts_below_o3(reference.get("compile_argv")) or (
        _argv_opts_below_o3(case.get("compile_argv"))
    )


def d2_tolerated(left, right):
    """Same reject verdict, kind within check/evaluator (D2 rule)."""
    verdict, kind = left
    other_verdict, other_kind = right
    return (
        verdict == other_verdict == "reject"
        and kind in ("check", "evaluator")
        and other_kind in ("check", "evaluator")
        and kind != other_kind
    )


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("matrix")
    parser.add_argument("--reference", required=True)
    parser.add_argument("--case", action="append", required=True, dest="cases")
    args = parser.parse_args(argv)
    cases = load_matrix(args.matrix)
    missing = [c for c in [args.reference] + args.cases if c not in cases]
    if missing:
        raise SystemExit(f"missing cases: {', '.join(missing)}")
    reference = user_rows(cases[args.reference])
    failures = 0
    tolerated = 0
    for case_id in args.cases:
        if case_id == args.reference:
            continue
        other = user_rows(cases[case_id])
        strict = strict_below_o3(cases[args.reference], cases[case_id])
        for name in sorted(set(reference) | set(other)):
            left, right = reference.get(name), other.get(name)
            if left == right:
                continue
            if (
                not strict
                and left is not None
                and right is not None
                and d2_tolerated(left, right)
            ):
                tolerated += 1
                print(f"d2-tolerated {case_id} {name}: {left} -> {right}")
                continue
            failures += 1
            print(f"{case_id} {name}: {left} -> {right}")
    if failures:
        print(f"{failures} differing user rows")
        return 1
    if tolerated:
        print(f"{tolerated} D2 kind moves tolerated")
    print(f"{len(reference)} user rows identical across {len(args.cases)} cases")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
