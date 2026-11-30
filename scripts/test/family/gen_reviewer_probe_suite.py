#!/usr/bin/env python3
"""Generate the tracked reviewer-probe regression rows for lane 90 r40.

Reads the r40 probe inventory (every reviewer probe from review-r22
through review-r39: txid, width, slice, key-slot, fault, R1/W001,
own-txid, cast, dispatch) plus the probe sources under the controller
tree, verifies each source sha256 against the inventory, and emits a
tracked OCaml module with one row per probe: the source text and the
expected outcome at check, default, and -O1 (``compile`` or
``refuse:CODE``).

The emitted module is self-contained (sources inline, no file reads at
test time) so the regression suite runs inside the dune sandbox via
``make test-karda``.

Usage:
  python3 scripts/test/family/gen_reviewer_probe_suite.py \
    --inventory <path to inventory.tsv> \
    --reviews <controller l90-karda dir> \
    --out test/karda/test_karda_reviewer_probe_rows.ml
"""

import argparse
import csv
import hashlib
import os
import sys


def ocaml_escape(data: bytes) -> str:
    out = []
    for byte in data:
        c = chr(byte)
        if c == "\\":
            out.append("\\\\")
        elif c == '"':
            out.append('\\"')
        elif c == "\n":
            out.append("\\n")
        elif c == "\r":
            out.append("\\r")
        elif c == "\t":
            out.append("\\t")
        elif 32 <= byte <= 126:
            out.append(c)
        else:
            out.append("\\%03d" % byte)
    return "".join(out)


def parse_expectation(value: str, where: str) -> str:
    if value == "compile":
        return "Compile"
    if value.startswith("refuse:"):
        code = value[len("refuse:") :]
        if not code:
            raise ValueError(f"{where}: empty refusal code")
        return f'(Refuse "{code}")'
    raise ValueError(f"{where}: unknown expectation {value!r}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--inventory", required=True)
    ap.add_argument("--reviews", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--overrides", default=None)
    args = ap.parse_args()

    with open(args.inventory, newline="") as fh:
        rows = list(csv.DictReader(fh, delimiter="\t"))

    overrides = {}
    if args.overrides:
        with open(args.overrides, newline="") as fh:
            for row in csv.DictReader(fh, delimiter="\t"):
                overrides[row["id"]] = row
    required = {
        "round",
        "subdir",
        "name",
        "sha256",
        "r40_expected_check",
        "r40_expected_default",
        "r40_expected_o1",
    }
    missing_cols = required - set(rows[0].keys())
    if missing_cols:
        raise SystemExit(f"inventory missing columns: {sorted(missing_cols)}")

    chunks = []
    used_overrides = set()
    for row in rows:
        where = f"{row['round']}/{row['subdir']}/{row['name']}"
        path = os.path.join(
            args.reviews, f"review-{row['round']}", row["subdir"], row["name"]
        )
        with open(path, "rb") as fh:
            data = fh.read()
        digest = hashlib.sha256(data).hexdigest()
        if digest != row["sha256"]:
            raise SystemExit(
                f"{where}: sha256 mismatch: file {digest} != inventory "
                f"{row['sha256']}"
            )
        exp_check = parse_expectation(row["r40_expected_check"], where + " check")
        exp_default = parse_expectation(
            row["r40_expected_default"], where + " default"
        )
        exp_o1 = parse_expectation(row["r40_expected_o1"], where + " o1")
        comment = ""
        if where in overrides:
            used_overrides.add(where)
            ov = overrides[where]
            exp_check = parse_expectation(ov["check"], where + " override check")
            exp_default = parse_expectation(
                ov["default"], where + " override default"
            )
            exp_o1 = parse_expectation(ov["o1"], where + " override o1")
            if (
                exp_check
                == parse_expectation(row["r40_expected_check"], where)
                and exp_default
                == parse_expectation(row["r40_expected_default"], where)
                and exp_o1 == parse_expectation(row["r40_expected_o1"], where)
            ):
                raise SystemExit(f"{where}: override matches inventory; drop it")
            comment = " (* OVERRIDE: " + " ".join(ov["rationale"].split()) + " *)"
        chunks.append(
            "  { id = \"%s\";\n    source = \"%s\";\n    check = %s;\n    default = %s;\n    o1 = %s }%s"
            % (
                where,
                ocaml_escape(data),
                exp_check,
                exp_default,
                exp_o1,
                comment,
            )
        )

    unused = sorted(set(overrides) - used_overrides)
    if unused:
        raise SystemExit(f"overrides without inventory rows: {unused}")
    print(f"applied {len(used_overrides)} expectation overrides")

    lines = []
    lines.append("(* GENERATED by scripts/test/family/gen_reviewer_probe_suite.py.")
    lines.append("   Do not edit: regenerate from the r40 probe inventory.")
    lines.append("")
    lines.append("   One row per reviewer probe from review-r22 through review-r39")
    lines.append("   (txid, width, slice, key-slot, fault, R1/W001, own-txid,")
    lines.append("   cast, dispatch): the probe source plus the expected")
    lines.append("   outcome at check, default, and -O1. *)")
    lines.append("")
    lines.append("type expectation = Compile | Refuse of string")
    lines.append("")
    lines.append("type row = {")
    lines.append("  id : string;")
    lines.append("  source : string;")
    lines.append("  check : expectation;")
    lines.append("  default : expectation;")
    lines.append("  o1 : expectation;")
    lines.append("}")
    lines.append("")
    lines.append("let rows : row list =")
    lines.append("  [")
    lines.append(";\n".join(chunks))
    lines.append("  ]")
    lines.append("")
    lines.append(f"let row_count = {len(chunks)}")
    lines.append("")

    with open(args.out, "w") as fh:
        fh.write("\n".join(lines))
    print(f"wrote {args.out}: {len(chunks)} rows")
    return 0


if __name__ == "__main__":
    sys.exit(main())
