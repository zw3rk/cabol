"""Explicit future H3 completeness probes kept outside H1 acceptance."""
from __future__ import annotations

import copy
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
RELATIVE = "test/family/host_evidence/syntax/applications_and_metadata.ml"

import sys
sys.path.insert(0, str(ROOT / "scripts/host_evidence"))
from contract import canonical, load_strict_json, strict_bundle


def generated() -> dict:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        result = subprocess.run(
            [str(PRODUCER), "generate", str(ROOT), str(report), RELATIVE],
            capture_output=True, text=True, timeout=10)
        if result.returncode:
            raise AssertionError(result.stderr)
        return load_strict_json(str(report))


def public_accepts(value: dict) -> bool:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        report.write_bytes(canonical(value))
        result = subprocess.run(
            [str(PRODUCER), "check", str(ROOT), str(report), RELATIVE],
            capture_output=True, text=True, timeout=10)
        return result.returncode == 0


def observations(value: dict) -> tuple[bool, bool]:
    """Run both validators before asserting either H3 expectation."""
    try:
        strict_bundle(value)
    except ValueError:
        python_rejects = True
    else:
        python_rejects = False
    public_rejects = not public_accepts(value)
    return python_rejects, public_rejects


class H3Future(unittest.TestCase):
    @unittest.expectedFailure
    def test_labelled_argument_deletion_remains_future(self):
        value = generated()
        application = next(a for a in value["hosts"][0]["applications"]
                            if any(x["label"].startswith("~")
                                   for x in a["arguments"]))
        application["arguments"] = [x for x in application["arguments"]
                                     if not x["label"].startswith("~")]
        for position, argument in enumerate(application["arguments"]):
            argument["position"] = position
        python_rejects, public_rejects = observations(value)
        self.assertTrue(python_rejects)
        self.assertTrue(public_rejects)

    @unittest.expectedFailure
    def test_existing_application_node_substitution_remains_future(self):
        value = generated()
        application = value["hosts"][0]["applications"][0]
        application["node"] = copy.deepcopy(application["callee"])
        python_rejects, public_rejects = observations(value)
        self.assertTrue(python_rejects)
        self.assertTrue(public_rejects)

    @unittest.expectedFailure
    def test_obligation_deletion_with_relabelled_resolution_remains_future(self):
        value = generated()
        host = value["hosts"][0]
        host["obligations"] = []
        for application in host["applications"]:
            application["callee_resolution"] = {
                "kind": "needs_value",
                "expression": copy.deepcopy(application["callee"]),
                "references": [],
            }
        python_rejects, public_rejects = observations(value)
        self.assertTrue(python_rejects)
        self.assertTrue(public_rejects)

    @unittest.expectedFailure
    def test_application_deletion_remains_future_for_python_contract(self):
        value = generated()
        value["hosts"][0]["applications"] = []
        python_rejects, public_rejects = observations(value)
        self.assertTrue(python_rejects)
        self.assertTrue(public_rejects)


if __name__ == "__main__":
    unittest.main()
