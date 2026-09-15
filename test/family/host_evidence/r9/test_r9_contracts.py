#!/usr/bin/env python3
"""R9 executable H1 contract oracles (red checkpoint)."""
from __future__ import annotations

import copy
import hashlib
import json
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
import sys
sys.path.insert(0, str(ROOT / "scripts/host_evidence"))
from contract import SourceRef, host_identity, strict_bundle
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
SOURCE = "test/family/host_evidence/syntax/applications_and_metadata.ml"


class R9Contracts(unittest.TestCase):
    def test_semantic_negative_must_not_be_accepted_by_public_checker(self):
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "report.json"
            subprocess.run([str(PRODUCER), "generate", str(ROOT), str(report), SOURCE], check=True)
            value = json.loads(report.read_text())
            direct = next(d for d in value["hosts"][0]["declarations"] if d["name"] == "direct")
            direct["name"] = "forged"
            report.write_text(json.dumps(value))
            host = value["hosts"][0]
            with self.assertRaises(AssertionError):
                capability_reference(host, SOURCE, "direct")

    def test_complete_dune_certificate_is_schema_valid(self):
        certificate = dune_certificate()
        strict_certificate(certificate)

    def test_dune_one_fact_negatives_are_schema_valid_and_rejected(self):
        positive = dune_certificate()
        strict_certificate(positive)
        for field in ("wrapper", "private_module", "interface_exports", "flags"):
            negative = copy.deepcopy(positive)
            negative[field] = (not negative[field] if isinstance(negative[field], bool)
                               else ["forged"])
            strict_certificate(negative)
            with self.assertRaises(AssertionError):
                assert_same_certificate(negative, positive)

    def test_source_derived_reference_facts_cover_scope_and_namespaces(self):
        controls = (("applications_and_metadata.ml", "direct", "value"),
                    ("bindings_and_scopes.ml", "first", "value"),
                    ("bindings_and_scopes.ml", "loop", "value"),
                    ("modules_and_signatures.ml", "Base", "module"),
                    ("modules_and_signatures.ml", "Alias", "module"))
        for fixture, name, namespace in controls:
            with tempfile.TemporaryDirectory() as directory:
                report = Path(directory) / "report.json"
                relative = f"test/family/host_evidence/syntax/{fixture}"
                subprocess.run([str(PRODUCER), "generate", str(ROOT), str(report), relative], check=True)
                host = json.loads(report.read_text())["hosts"][0]
                strict_bundle({"schema": "host-evidence-bundle-v1", "hosts": [host]})
                capability_reference(host, relative, name, namespace)

    def test_certificate_rejects_unknown_null_and_wrong_types(self):
        positive = dune_certificate()
        for mutation in (lambda x: x.update(extra=True),
                          lambda x: x.update(unit=None),
                          lambda x: x.update(flags="-w"),
                          lambda x: x["copy"].update(output=None),
                          lambda x: x["installed_command"].update(argv=True)):
            candidate = copy.deepcopy(positive)
            mutation(candidate)
            with self.assertRaises(ValueError):
                strict_certificate(candidate)

    def test_checker_meta_contract_rejects_accept_all_and_accepts_rejector(self):
        positive = dune_certificate()
        negatives = []
        for field in ("wrapper", "private_module", "interface_exports", "flags"):
            n = copy.deepcopy(positive)
            n[field] = (not n[field] if isinstance(n[field], bool) else ["forged"])
            strict_certificate(n)
            negatives.append(n)
        with self.assertRaises(AssertionError):
            run_checker_meta(positive, negatives, lambda _: True)
        run_checker_meta(positive, negatives, lambda value: value == positive)


REQUIRED = {"schema", "source", "source_identity", "unit", "unit_identity", "stanza",
            "stanza_identity", "support_input", "support_identity", "wrapper",
            "private_module", "interface_exports", "copy", "generated", "flags",
            "installed_command"}


def strict_certificate(value: object) -> None:
    if not isinstance(value, dict) or set(value) != REQUIRED:
        raise ValueError("invalid certificate fields")
    if value["schema"] != "host-evidence-dune-v1":
        raise ValueError("invalid certificate schema")
    for field in ("source", "unit", "stanza", "support_input", "source_identity",
                  "unit_identity", "stanza_identity", "support_identity"):
        if not isinstance(value[field], str) or not value[field]:
            raise ValueError(f"{field}: non-empty string required")
    for field in ("source_identity", "unit_identity", "stanza_identity", "support_identity"):
        if len(value[field]) != 64 or any(c not in "0123456789abcdef" for c in value[field]):
            raise ValueError(f"{field}: SHA-256 digest required")
    if type(value["wrapper"]) is not bool or type(value["private_module"]) is not bool:
        raise ValueError("boolean provenance required")
    if (not isinstance(value["interface_exports"], list)
            or not all(isinstance(x, str) and x for x in value["interface_exports"])
            or not isinstance(value["flags"], list)
            or not all(isinstance(x, str) and x for x in value["flags"])):
        raise ValueError("list provenance required")
    for field in ("copy", "generated", "installed_command"):
        if not isinstance(value[field], dict):
            raise ValueError(f"{field}: object required")
    if set(value["copy"]) != {"source", "output"}:
        raise ValueError("copy fields")
    if set(value["generated"]) != {"input", "recipe", "output"}:
        raise ValueError("generated fields")
    if set(value["installed_command"]) != {"argv", "input", "output"}:
        raise ValueError("command fields")
    for obj in (value["copy"], value["generated"]):
        if not all(isinstance(x, str) and x for x in obj.values()):
            raise ValueError("nested provenance required")
    command = value["installed_command"]
    if (not isinstance(command["argv"], list)
            or not command["argv"] or not all(isinstance(x, str) and x for x in command["argv"])
            or not all(isinstance(command[x], str) and command[x] for x in ("input", "output"))):
        raise ValueError("command provenance required")


def dune_certificate() -> dict:
    source = SOURCE
    return {"schema": "host-evidence-dune-v1", "source": source,
            "source_identity": hashlib.sha256(source.encode()).hexdigest(),
            "unit": "host_evidence_fixture", "unit_identity": hashlib.sha256(b"host_evidence_fixture").hexdigest(),
            "stanza": "library", "stanza_identity": hashlib.sha256(b"library").hexdigest(),
            "support_input": source, "support_identity": hashlib.sha256(source.encode()).hexdigest(),
            "wrapper": True, "private_module": False,
            "interface_exports": ["visible"], "copy": {"source": source, "output": "copied.ml"},
            "generated": {"input": source, "recipe": "copy input to output", "output": "generated.ml"},
            "flags": ["-w", "-27"],
            "installed_command": {"argv": ["ocamlc", "-c", "client.ml"],
                                   "input": "client.ml", "output": "client.cmo"}}


def assert_same_certificate(actual: dict, expected: dict) -> None:
    assert actual == expected


def run_checker_meta(positive: dict, negatives: list[dict], checker) -> None:
    assert checker(positive)
    assert all(not checker(value) for value in negatives)


def capability_reference(host: dict, relative: str, name: str, namespace: str = "value") -> None:
    source = (ROOT / relative).read_bytes()
    source_ref = host["source"]
    assert source_ref["bytes"] == len(source)
    assert source_ref["sha256"] == hashlib.sha256(source).hexdigest()
    assert host["host_id"] == host_identity(SourceRef(
        source_ref["repo_path"], source_ref["git_mode"], source_ref["git_oid"],
        source_ref["sha256"], source_ref["bytes"]))
    declarations = [d for d in host["declarations"] if d["name"] == name]
    assert declarations
    declaration = declarations[0]
    origin = declaration["origin"]
    assert origin["owner_node"]["host"] == host["host_id"]
    for occurrence in origin["name_occurrences"]:
        span = occurrence["span"]
        assert source[span["start_byte"]:span["end_byte"]].decode() == name
        assert occurrence["constructor"] == "identifier"
    assert declaration["namespace"] == namespace


if __name__ == "__main__":
    unittest.main()
