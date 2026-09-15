"""H1 R3 mutation matrix.

Every mutation is checked by the Python contract and the public OCaml
checker.  The matrix is deliberately source independent: it only changes
the wire object produced by the real producer.
"""
from __future__ import annotations

import copy
import hashlib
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


def declaration_nonhex(host: dict) -> None:
    declaration = host["declarations"][0]
    old = declaration["id"]
    declaration["id"] = "g" * 64
    for occurrence in host["pattern_occurrences"]:
        if occurrence["logical_binding"] == old:
            occurrence["logical_binding"] = declaration["id"]


def obligation_nonhex(host: dict) -> None:
    obligation = host["obligations"][0]
    old = obligation["id"]
    obligation["id"] = "g" * 64
    for application in host["applications"]:
        resolution = application["callee_resolution"]
        if resolution.get("context_obligation") == old:
            resolution["context_obligation"] = obligation["id"]


def duplicate_position(host: dict) -> None:
    application = next(a for a in host["applications"] if len(a["arguments"]) >= 2)
    application["arguments"][1]["position"] = 0


def needs_value(host: dict, **fields: object) -> None:
    application = host["applications"][0]
    application["callee_resolution"] = {"kind": "needs_value", **fields}


def needs_context(host: dict, **fields: object) -> None:
    application = host["applications"][0]
    application["callee_resolution"] = {"kind": "needs_context", **fields}


def blocker(host: dict, **fields: object) -> None:
    application = host["applications"][0]
    application["callee_resolution"] = {"kind": "analysis_blocker", **fields}


def mutate_source_origin_package(host: dict) -> None:
    host["declarations"][0]["origin"]["package"] = {"complete": True}


def mutate_source_origin_signature(host: dict) -> None:
    host["declarations"][0]["origin"].update(
        signature_digest="f" * 64, signature_path=[])


def mutate_bad_import_package(host: dict) -> None:
    host["declarations"][0]["origin"] = {
        "kind": "imported_signature", "package": "not-a-digest",
        "signature_digest": "f" * 64, "signature_path": [],
    }


def mutate_nonhex_occurrence(host: dict) -> None:
    host["pattern_occurrences"][0]["id"] = "g" * 64


def mutate_nonhex_binding_group(host: dict) -> None:
    host["declarations"][0]["binding_group"] = "g" * 64


def mutate_obligation_nonhex_append(host: dict) -> None:
    obligation = copy.deepcopy(host["obligations"][0])
    obligation["id"] = "g" * 64
    host["obligations"].append(obligation)


def mutate_duplicate_occurrence(host: dict) -> None:
    host["pattern_occurrences"][1]["id"] = host["pattern_occurrences"][0]["id"]


def mutate_duplicate_obligation(host: dict) -> None:
    host["obligations"].append(copy.deepcopy(host["obligations"][0]))


def mutate_duplicate_declaration(host: dict) -> None:
    host["declarations"].append(copy.deepcopy(host["declarations"][0]))


def mutate_duplicate_child(host: dict) -> None:
    children = host["nodes"][0]["children"]
    children.append(copy.deepcopy(children[0]))


def mutate_bad_declared_type(host: dict) -> None:
    declared = copy.deepcopy(host["nodes"][0]["node"])
    declared["constructor"] = "invented"
    host["declarations"][0]["declared_type"] = declared


def mutate_bad_obligation_constructor(host: dict) -> None:
    host["obligations"][0]["node"]["constructor"] = "invented"


def mutate_bad_occurrence_constructor(host: dict) -> None:
    host["pattern_occurrences"][0]["node"]["constructor"] = "invented"


def mutate_bad_callee_constructor(host: dict) -> None:
    host["applications"][0]["callee"]["constructor"] = "invented"


def mutate_application_orphan(host: dict) -> None:
    host["applications"][0]["node"]["path"] = [
        {"kind": "field", "name": "absent"}]


def mutate_obligation_orphan(host: dict) -> None:
    host["obligations"][0]["node"]["path"] = [
        {"kind": "field", "name": "absent"}]


def mutate_blocker_orphan(host: dict) -> None:
    blocker(host, occurrence={
        **copy.deepcopy(host["applications"][0]["callee"]),
        "path": [{"kind": "field", "name": "absent"}],
    }, feature="pending")


MUTATIONS: tuple[tuple[str, object], ...] = (
    ("unknown-root", lambda bundle: bundle.update(complete=True)),
    ("unknown-host-schema", lambda host: host.update(schema="invented")),
    ("unknown-environment", lambda host: host["applications"][0].update(
        environment={"complete": True})),
    ("missing-environment", lambda host: host["applications"][0].pop(
        "environment")),
    ("missing-declared-type", lambda host: host["declarations"][0].pop(
        "declared_type")),
    ("source-origin-cross-variant-package", mutate_source_origin_package),
    ("source-origin-cross-variant-signature", mutate_source_origin_signature),
    ("source-origin-invalid-imported-package", mutate_bad_import_package),
    ("nonhex-occurrence-id", mutate_nonhex_occurrence),
    ("nonhex-declaration-id-coherent-links", declaration_nonhex),
    ("nonhex-binding-group", mutate_nonhex_binding_group),
    ("nonhex-obligation-id-coherent-links", obligation_nonhex),
    ("nonhex-unreferenced-obligation-id", mutate_obligation_nonhex_append),
    ("needs-value-orphan-id", lambda host: needs_value(
        host, expression=copy.deepcopy(host["applications"][0]["callee"]),
        references=["f" * 64])),
    ("needs-context-orphan-id", lambda host: needs_context(
        host, context_obligation="f" * 64)),
    ("needs-value-forged-expression", lambda host: needs_value(
        host, expression={**copy.deepcopy(host["applications"][0]["callee"]),
                           "constructor": "invented"}, references=[])),
    ("analysis-blocker-orphan-occurrence", mutate_blocker_orphan),
    ("cross-variant-needs-context-expression", lambda host: needs_context(
        host, expression={"complete": True})),
    ("unknown-resolution-variant", lambda host: host["applications"][0].update(
        callee_resolution={"kind": "invented"})),
    ("obligation-forged-constructor", mutate_bad_obligation_constructor),
    ("obligation-out-of-bounds", lambda host: host["obligations"][0]["node"]
        ["span"].update(end_byte=host["source"]["bytes"] + 1)),
    ("obligation-orphan-path", mutate_obligation_orphan),
    ("occurrence-forged-constructor", mutate_bad_occurrence_constructor),
    ("occurrence-foreign-host", lambda host: host["pattern_occurrences"][0][
        "node"].update(host="f" * 64)),
    ("occurrence-orphan-logical-binding", lambda host: host[
        "pattern_occurrences"][0].update(logical_binding="f" * 64)),
    ("duplicate-occurrence-id", mutate_duplicate_occurrence),
    ("duplicate-obligation-id", mutate_duplicate_obligation),
    ("duplicate-argument-position", duplicate_position),
    ("boolean-argument-position", lambda host: host["applications"][0][
        "arguments"][0].update(position=False)),
    ("missing-syntax-children", lambda host: host["nodes"][0].pop("children")),
    ("missing-occurrence-role", lambda host: host["pattern_occurrences"][0].pop(
        "role")),
    ("missing-obligation-detail", lambda host: host["obligations"][0].pop(
        "detail")),
    ("duplicate-declaration", mutate_duplicate_declaration),
    ("duplicate-child", mutate_duplicate_child),
    ("declared-type-forged-constructor", mutate_bad_declared_type),
    ("callee-forged-constructor", mutate_bad_callee_constructor),
    ("application-orphan-node", mutate_application_orphan),
    ("argument-out-of-bounds", lambda host: host["applications"][0][
        "arguments"][0]["expression"]["span"].update(
            end_byte=host["source"]["bytes"] + 1)),
    ("unknown-obligation-kind", lambda host: host["obligations"][0].update(
        kind="invented")),
)


class H1R3Mutations(unittest.TestCase):
    def assert_pair_rejects(self, name: str, mutation: object) -> None:
        value = generated()
        if name == "unknown-root":
            mutation(value)
        else:
            mutation(value["hosts"][0])
        with self.assertRaises(ValueError, msg=name):
            strict_bundle(value)
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "bundle.json"
            report.write_bytes(canonical(value))
            before = hashlib.sha256(report.read_bytes()).digest()
            result = subprocess.run(
                [str(PRODUCER), "check", str(ROOT), str(report), RELATIVE],
                capture_output=True, text=True, timeout=10)
            self.assertNotEqual(result.returncode, 0, name)
            self.assertEqual(before, hashlib.sha256(report.read_bytes()).digest(),
                             f"checker rewrote {name}")

    def test_all_h1_mutations_reject_in_both_validators(self) -> None:
        self.assertEqual(len(MUTATIONS), 39)
        for name, mutation in MUTATIONS:
            with self.subTest(mutation=name):
                self.assert_pair_rejects(name, mutation)


if __name__ == "__main__":
    unittest.main()
