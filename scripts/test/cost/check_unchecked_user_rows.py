#!/usr/bin/env python3
"""F10: user-Data rows are identical across the five locked fixtures.

Usage:
  check_unchecked_user_rows.py MATRIX.json --reference REF --case ID [--case ID ...]

Exits 0 iff every user-subject row (scripts/cost/guard.py row_subject)
has the same verdict and reject kind in every case, and every case has
the same user rows. Ledger and purpose rows are not compared: those
classes may change verdicts and kinds on their own subjects, and
fault-guards may change a reject kind from check to evaluator fault.
"""

import argparse
import json
import sys

sys.path.insert(0, "scripts")

from cost.guard import row_subject  # noqa: E402


def load_matrix(path):
    with open(path, encoding="utf-8") as handle:
        document = json.load(handle)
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
    for case_id in args.cases:
        if case_id == args.reference:
            continue
        other = user_rows(cases[case_id])
        for name in sorted(set(reference) | set(other)):
            left, right = reference.get(name), other.get(name)
            if left != right:
                failures += 1
                print(f"{case_id} {name}: {left} -> {right}")
    if failures:
        print(f"{failures} differing user rows")
        return 1
    print(f"{len(reference)} user rows identical across {len(args.cases)} cases")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
