#!/usr/bin/env python3
"""Structural checker for map_oracle_vm harness output.

Validates shape and outcome classes only. It never contains expected field
vectors or transcript bytes: any hand-filled expectation would be a
fabrication. Real byte equality is established by re-execution against the
pinned upstream revision, not by this script.

Usage: python3 check_map_oracle.py <harness-output.json> [--cases cases.json]
Exit 0 when the output is structurally valid and every case passed.
Exit 2 on any structural or outcome failure.
"""
import json
import sys

PIN_LEDGER = "b3551952593f44e82308ca4802bfb849453ea199"
PIN_VM = "midnight-onchain-vm 3.1.0"


def fail(msg):
    print(f"MAP-ORACLE-CHECK-FAIL: {msg}", file=sys.stderr)
    return 2


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    out_path = sys.argv[1]
    cases_path = None
    if "--cases" in sys.argv:
        cases_path = sys.argv[sys.argv.index("--cases") + 1]
    with open(out_path) as f:
        out = json.load(f)
    if out.get("ledgerRevision") != PIN_LEDGER:
        return fail(f"ledgerRevision {out.get('ledgerRevision')!r} != pinned {PIN_LEDGER}")
    if out.get("onchainVm") != PIN_VM:
        return fail(f"onchainVm {out.get('onchainVm')!r} != pinned {PIN_VM}")
    if "INITIAL_COST_MODEL" not in str(out.get("gasConvention", "")):
        return fail("gasConvention must name INITIAL_COST_MODEL")
    if out.get("cabolEncoder") is None or "not imported" not in str(out.get("cabolEncoder")):
        return fail("output must attest the CABOL encoder was not imported")
    cases = out.get("cases")
    if not isinstance(cases, list) or not cases:
        return fail("cases must be a non-empty list")
    by_name = {}
    for c in cases:
        name = c.get("name")
        if not name:
            return fail("case without a name")
        if name in by_name:
            return fail(f"duplicate case {name}")
        by_name[name] = c
        # Every emitted row is an executed program: the second-insert row
        # carries its own program/fields/outcome from THAT execution.
        if not isinstance(c.get("fieldsHex"), list) or not c["fieldsHex"]:
            return fail(f"case {name}: fieldsHex must be a non-empty list")
        if (
            "operations" not in c
            or not isinstance(c["operations"], list)
            or not c["operations"]
        ):
            return fail(f"case {name}: operations must be a non-empty list")
        outcome = c.get("outcome", "")
        if outcome != "ok" and not outcome.startswith("err:"):
            return fail(f"case {name}: outcome {outcome!r} not in ok/err:<Variant>")
        if outcome == "err:OutOfGas":
            # Only the distinctly flagged tiny-limit resource control may
            # report OutOfGas. Unbounded runs must never report it.
            if c.get("gasControl") != "tiny-limit" or c.get("expectOk") is not False:
                return fail(
                    f"case {name}: OutOfGas outside the flagged tiny-limit "
                    "control is a defect, not a verdict"
                )
        if c.get("passed") is not True:
            return fail(f"case {name}: passed is not true")
    if cases_path:
        with open(cases_path) as f:
            matrix = json.load(f)
        for req in matrix.get("requiredCases", []):
            name = req["name"]
            if name not in by_name:
                return fail(f"required case {name} missing from output")
            got_ok = by_name[name]["outcome"] == "ok"
            if got_ok != req["expectOk"]:
                return fail(
                    f"case {name}: outcome class mismatch "
                    f"(got ok={got_ok}, want ok={req['expectOk']})"
                )
    if out.get("allPassed") is not True:
        return fail("allPassed is not true")
    print(f"MAP-ORACLE-CHECK-OK: {len(cases)} cases, outcome classes match matrix")
    return 0


if __name__ == "__main__":
    sys.exit(main())
