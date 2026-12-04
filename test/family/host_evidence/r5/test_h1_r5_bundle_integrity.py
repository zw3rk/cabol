"""R5 bundle integrity tests for every decoded host.

The public checker must validate all decoded hosts before selecting the host
whose source is being reconstructed.  Each malformed second-host report is
therefore checked twice: once with the first host selected and once with the
malformed host selected.  The latter is the selected-host control.
"""
from __future__ import annotations

import copy
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
FIRST = "test/family/host_evidence/syntax/applications_and_metadata.ml"
SECOND = "test/family/host_evidence/syntax/complete_surface.ml"

import sys
sys.path.insert(0, str(ROOT / "scripts/host_evidence"))
from contract import canonical, load_strict_json, strict_bundle


def generated_two_hosts() -> dict:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        result = subprocess.run(
            [str(PRODUCER), "generate", str(ROOT), str(report), FIRST, SECOND],
            capture_output=True, text=True, timeout=10)
        if result.returncode:
            raise AssertionError(result.stderr)
        return load_strict_json(str(report))


def check_public(value: dict, relative: str) -> subprocess.CompletedProcess[str]:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        report.write_bytes(canonical(value))
        return subprocess.run(
            [str(PRODUCER), "check", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)


def assert_python_rejects(value: dict) -> None:
    with unittest.TestCase().assertRaises(ValueError):
        strict_bundle(value)


def assert_both_public_selections_reject(test: unittest.TestCase,
                                         value: dict) -> None:
    # Both calls must happen even when the first assertion fails.  This keeps
    # selected and unselected observations independent.
    first = check_public(value, FIRST)
    second = check_public(value, SECOND)
    test.assertNotEqual(first.returncode, 0, first.stderr)
    test.assertNotEqual(second.returncode, 0, second.stderr)


def mutate_second(value: dict, mutation) -> dict:
    changed = copy.deepcopy(value)
    mutation(changed["hosts"][1])
    return changed


SECOND_HOST_MUTATIONS = {
    "duplicate_declaration": lambda host: host["declarations"].append(
        copy.deepcopy(host["declarations"][0])),
    "duplicate_obligation": lambda host: host["obligations"].append(
        copy.deepcopy(host["obligations"][0])),
    "duplicate_occurrence": lambda host: host["pattern_occurrences"][1].update(
        id=host["pattern_occurrences"][0]["id"]),
    "duplicate_child_edge": lambda host: host["nodes"][0]["children"].append(
        copy.deepcopy(host["nodes"][0]["children"][0])),
    "duplicate_syntax_node": lambda host: host["nodes"].append(
        copy.deepcopy(host["nodes"][0])),
    "orphan_logical_binding": lambda host: host["pattern_occurrences"][0].update(
        logical_binding="f" * 64),
    "orphan_obligation_node": lambda host: host["obligations"][0]["node"].update(
        path=[{"kind": "field", "name": "absent"}]),
    "forged_obligation_constructor": lambda host: host["obligations"][0]["node"].update(
        constructor="invented"),
    "out_of_bounds_obligation": lambda host: host["obligations"][0]["node"]["span"].update(
        end_byte=host["source"]["bytes"] + 1),
    "noncontiguous_argument_position": lambda host: host["applications"][0]["arguments"][0].update(
        position=4),
    "duplicate_application": lambda host: host["applications"].append(
        copy.deepcopy(host["applications"][0])),
}


class R5BundleIntegrity(unittest.TestCase):
    def test_two_host_selected_controls_are_valid(self):
        value = generated_two_hosts()
        self.assertEqual(check_public(value, FIRST).returncode, 0)
        self.assertEqual(check_public(value, SECOND).returncode, 0)

    def test_empty_node_constructor_rejects_in_both_validators(self):
        value = generated_two_hosts()
        value["hosts"][0]["nodes"][0]["node"]["constructor"] = ""
        assert_python_rejects(value)
        result = check_public(value, FIRST)
        self.assertNotEqual(result.returncode, 0, result.stderr)


def add_second_host_mutation_test(name: str, mutation) -> None:
    def test(self: R5BundleIntegrity) -> None:
        value = mutate_second(generated_two_hosts(), mutation)
        assert_python_rejects(value)
        assert_both_public_selections_reject(self, value)

    test.__name__ = f"test_{name}_rejects_selected_and_unselected"
    setattr(R5BundleIntegrity, test.__name__, test)


for _name, _mutation in SECOND_HOST_MUTATIONS.items():
    add_second_host_mutation_test(_name, _mutation)


if __name__ == "__main__":
    unittest.main()
