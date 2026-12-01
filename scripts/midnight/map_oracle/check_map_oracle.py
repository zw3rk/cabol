#!/usr/bin/env python3
"""Structural checker for map_oracle_vm harness output.

Validates shape and outcome classes only. It never contains expected field
vectors or transcript bytes: any hand-filled expectation would be a
fabrication. Real byte equality is established by re-execution against the
pinned upstream revision, not by this script.

Negative expectErr pins are the exact upstream error variants observed at
pinned revision b355195 (ReadMismatch x2, ExpectedCell, TypeError, Decode);
OutOfGas is a resource control pinned to the exact tiny-limit row only.

Usage: python3 check_map_oracle.py <harness-output.json> [--cases cases.json]
Exit 0 when the output is structurally valid and every case passed.
Exit 2 on any structural or outcome failure.
"""
import json
import sys

PIN_LEDGER = "b3551952593f44e82308ca4802bfb849453ea199"
PIN_VM = "midnight-onchain-vm 3.1.0"

# Exact resource-control pins: names, flags, and outcomes are fixed.
PIN_TINY_NAME = "gas-tiny-limit-out-of-gas"
PIN_MEASURED_NAME = "gas-reread-measured-limit"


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
            # report OutOfGas. Unbounded runs must never report it, and no
            # semantic negative may masquerade as a resource failure.
            if c.get("gasControl") != "tiny-limit" or c.get("expectOk") is not False:
                return fail(
                    f"case {name}: OutOfGas outside the flagged tiny-limit "
                    "control is a defect, not a verdict"
                )
        if c.get("passed") is not True:
            return fail(f"case {name}: passed is not true")
    # Exact resource-control pins: the tiny row exists under its exact name
    # with expectOk false, and the measured row under its exact name with
    # expectOk true. Renames or flag flips fail here even if the matrix were
    # bypassed.
    tiny = by_name.get(PIN_TINY_NAME)
    if tiny is None:
        return fail(f"resource control {PIN_TINY_NAME} missing from output")
    if tiny.get("expectOk") is not False:
        return fail(f"{PIN_TINY_NAME}: expectOk must be exactly false")
    if tiny.get("gasControl") != "tiny-limit":
        return fail(f"{PIN_TINY_NAME}: gasControl must be exactly tiny-limit")
    if tiny.get("outcome") != "err:OutOfGas":
        return fail(f"{PIN_TINY_NAME}: outcome must be exactly err:OutOfGas")
    measured = by_name.get(PIN_MEASURED_NAME)
    if measured is None:
        return fail(f"resource control {PIN_MEASURED_NAME} missing from output")
    if measured.get("expectOk") is not True:
        return fail(f"{PIN_MEASURED_NAME}: expectOk must be exactly true")
    if measured.get("gasControl") != "measured-limit":
        return fail(f"{PIN_MEASURED_NAME}: gasControl must be exactly measured-limit")
    if measured.get("outcome") != "ok":
        return fail(f"{PIN_MEASURED_NAME}: outcome must be exactly ok")
    if cases_path:
        with open(cases_path) as f:
            matrix = json.load(f)
        for req in matrix.get("requiredCases", []):
            name = req["name"]
            if name not in by_name:
                return fail(f"required case {name} missing from output")
            got = by_name[name]
            # The row's own expectOk flag must match the matrix; flipping
            # the flag to smuggle a different outcome class fails here.
            if got.get("expectOk") is not req["expectOk"]:
                return fail(
                    f"case {name}: expectOk flag mismatch "
                    f"(got {got.get('expectOk')!r}, want {req['expectOk']!r})"
                )
            got_ok = got["outcome"] == "ok"
            if got_ok != req["expectOk"]:
                return fail(
                    f"case {name}: outcome class mismatch "
                    f"(got ok={got_ok}, want ok={req['expectOk']})"
                )
            # Pinned error variant: a semantic negative reporting any other
            # variant (OutOfGas, an unrelated error, or a renamed flag) fails.
            if "expectErr" in req:
                want = f"err:{req['expectErr']}"
                if got.get("outcome") != want:
                    return fail(
                        f"case {name}: error variant mismatch "
                        f"(got {got.get('outcome')!r}, want {want!r})"
                    )
            elif req["expectOk"] is True and got.get("outcome") != "ok":
                return fail(f"case {name}: positive outcome must be exactly ok")
            # Gas-flag pin: rows without a matrix gasControl must not carry
            # one; only the enrolled control rows may report gasControl.
            if "gasControl" in req:
                if got.get("gasControl") != req["gasControl"]:
                    return fail(
                        f"case {name}: gasControl mismatch "
                        f"(got {got.get('gasControl')!r}, want {req['gasControl']!r})"
                    )
            elif got.get("gasControl") is not None:
                return fail(
                    f"case {name}: unexpected gasControl flag "
                    f"{got.get('gasControl')!r} on a non-control row"
                )
    if out.get("allPassed") is not True:
        return fail("allPassed is not true")
    print(f"MAP-ORACLE-CHECK-OK: {len(cases)} cases, outcome classes match matrix")
    return 0


if __name__ == "__main__":
    sys.exit(main())
