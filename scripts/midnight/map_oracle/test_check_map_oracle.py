#!/usr/bin/env python3
"""Focused rejection tests for check_map_oracle.py.

Pins the three false-success probes the reviewer found against the old
class-only checker: none of them may pass anymore. Uses only the committed
fixtures/cases.json matrix and temp harness outputs; no CABOL encoder, no
upstream run, no private material.
"""

import copy
import json
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
CHECKER = os.path.join(HERE, "check_map_oracle.py")
MATRIX = os.path.join(HERE, "fixtures", "cases.json")

TOP = {
    "oracle": "test-shape-only",
    "ledgerRevision": "b3551952593f44e82308ca4802bfb849453ea199",
    "onchainVm": "midnight-onchain-vm 3.1.0",
    "gasConvention": "onchain_vm::cost_model::INITIAL_COST_MODEL, gas_limit None (measured)",
    "fieldEncoding": "canonical hexadecimal unsigned field elements",
    "cabolEncoder": "not imported; no CABOL-expected outputs used",
    "allPassed": True,
}

# (name, outcome, expectOk, gasControl-or-None) mirroring the actual
# 12-case pinned execution.
ROWS = [
    ("c1-insert-ascending-max", "ok", True, None),
    ("c1-read-ascending-max", "ok", True, None),
    ("c1-second-insert-descending-171205", "ok", True, None),
    ("c1-read-descending-171205", "ok", True, None),
    ("c1-reread-ascending-max", "ok", True, None),
    ("gas-reread-measured-limit", "ok", True, "measured-limit"),
    ("gas-tiny-limit-out-of-gas", "err:OutOfGas", False, "tiny-limit"),
    ("c1-read-wrong-claim-43-for-42", "err:ReadMismatch", False, None),
    ("c1-read-vs-wrong-value-state", "err:ReadMismatch", False, None),
    ("c1-read-vs-absent-key-state", "err:ExpectedCell", False, None),
    ("c1-read-wrong-cell-index-1", "err:TypeError", False, None),
    ("c1-read-wrong-op-order", "err:Decode", False, None),
]


def make_valid():
    out = copy.deepcopy(TOP)
    out["cases"] = []
    for name, outcome, expect_ok, gas in ROWS:
        case = {
            "name": name,
            "operations": [{"op": "shape-only"}],
            "fieldsHex": ["0x1"],
            "outcome": outcome,
            "expectOk": expect_ok,
            "passed": True,
            "detail": {"shape": "only"},
            "note": "shape-only test row",
        }
        if gas is not None:
            case["gasControl"] = gas
        out["cases"].append(case)
    return out


def run_checker(out):
    with tempfile.NamedTemporaryFile(
        mode="w", suffix=".json", delete=False
    ) as tmp:
        json.dump(out, tmp)
        tmp_path = tmp.name
    try:
        proc = subprocess.run(
            [sys.executable, CHECKER, tmp_path, "--cases", MATRIX],
            capture_output=True,
            text=True,
            timeout=60,
        )
        return proc.returncode
    finally:
        os.unlink(tmp_path)


class TestCheckMapOracle(unittest.TestCase):
    def test_valid_shape_passes(self):
        self.assertEqual(run_checker(make_valid()), 0)

    def test_wrongclaim_outofgas_smuggle_fails(self):
        """Probe 1: wrong-claim row rewritten as err:OutOfGas + tiny flag."""
        out = make_valid()
        for c in out["cases"]:
            if c["name"] == "c1-read-wrong-claim-43-for-42":
                c["outcome"] = "err:OutOfGas"
                c["gasControl"] = "tiny-limit"
        self.assertEqual(run_checker(out), 2)

    def test_wrongclaim_unrelated_error_fails(self):
        """Probe 2: wrong-claim row rewritten with an unrelated variant."""
        out = make_valid()
        for c in out["cases"]:
            if c["name"] == "c1-read-wrong-claim-43-for-42":
                c["outcome"] = "err:UnrelatedSetupError"
        self.assertEqual(run_checker(out), 2)

    def test_missing_gas_rows_fails(self):
        """Probe 3: both gas control rows removed."""
        out = make_valid()
        out["cases"] = [
            c
            for c in out["cases"]
            if c["name"]
            not in ("gas-reread-measured-limit", "gas-tiny-limit-out-of-gas")
        ]
        self.assertEqual(run_checker(out), 2)


if __name__ == "__main__":
    unittest.main()
