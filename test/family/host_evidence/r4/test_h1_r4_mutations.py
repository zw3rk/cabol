"""Independent H1 R4 schema probes for both validators."""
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


def upper_digest(value: str) -> str:
    return value.translate(str.maketrans("abcdef", "ABCDEF"))


def declared_type_offset(host: dict) -> None:
    host["declarations"][0]["declared_type"] = copy.deepcopy(
        host["nodes"][0]["node"])
    host["declarations"][0]["declared_type"]["span"]["start_byte"] = False


def obligation_offset(host: dict) -> None:
    host["obligations"][0]["node"]["span"]["start_byte"] = False


def resolution_offset(host: dict) -> None:
    application = host["applications"][0]
    expression = copy.deepcopy(application["callee"])
    expression["span"]["start_byte"] = False
    application["callee_resolution"] = {
        "kind": "needs_value", "expression": expression, "references": []}


def imported_path_index(host: dict) -> None:
    host["declarations"][0]["origin"] = {
        "kind": "imported_signature", "package": "a" * 64,
        "signature_digest": "b" * 64,
        "signature_path": [{"kind": "element", "name": "x", "index": False}],
    }


def uppercase_declaration_duplicate(host: dict) -> None:
    duplicate = copy.deepcopy(host["declarations"][0])
    duplicate["id"] = upper_digest(duplicate["id"])
    host["declarations"].append(duplicate)


def uppercase_obligation_duplicate(host: dict) -> None:
    duplicate = copy.deepcopy(host["obligations"][0])
    duplicate["id"] = upper_digest(duplicate["id"])
    host["obligations"].append(duplicate)


def uppercase_occurrence_duplicate(host: dict) -> None:
    duplicate = copy.deepcopy(host["pattern_occurrences"][1])
    duplicate["id"] = upper_digest(host["pattern_occurrences"][0]["id"])
    host["pattern_occurrences"].append(duplicate)


MUTATIONS = (
    ("boolean-declared-type-offset", declared_type_offset),
    ("boolean-obligation-offset", obligation_offset),
    ("boolean-resolution-offset", resolution_offset),
    ("boolean-imported-path-index", imported_path_index),
    ("logical-binding-container", lambda h: h["pattern_occurrences"][0].update(
        logical_binding=[])),
    ("namespace-container", lambda h: h["pattern_occurrences"][0].update(
        namespace=[])),
    ("obligation-kind-container", lambda h: h["obligations"][0].update(
        kind={})),
    ("uppercase-declaration-duplicate", uppercase_declaration_duplicate),
    ("uppercase-obligation-duplicate", uppercase_obligation_duplicate),
    ("uppercase-occurrence-duplicate", uppercase_occurrence_duplicate),
    ("empty-declaration-name", lambda h: h["declarations"][0].update(name="")),
    ("empty-source-name-occurrences", lambda h: h["declarations"][0][
        "origin"].update(name_occurrences=[])),
)


class H1R4Mutations(unittest.TestCase):
    def test_each_r4_mutation_rejects_in_python_and_public_checker(self) -> None:
        for name, mutation in MUTATIONS:
            with self.subTest(mutation=name):
                value = generated()
                mutation(value["hosts"][0])
                with self.assertRaises(ValueError, msg=name):
                    strict_bundle(value)
                with tempfile.TemporaryDirectory() as directory:
                    report = Path(directory) / "bundle.json"
                    report.write_bytes(canonical(value))
                    result = subprocess.run(
                        [str(PRODUCER), "check", str(ROOT), str(report), RELATIVE],
                        capture_output=True, text=True, timeout=10)
                    self.assertNotEqual(result.returncode, 0, name)


if __name__ == "__main__":
    unittest.main()
