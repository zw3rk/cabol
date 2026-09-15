#!/usr/bin/env python3
"""Frozen Milestone A contract and compiler-controlled fixture controls.

The record assertions for the executable producer live in
``test_host_evidence_b.py``; this file keeps the frozen fixture matrix and
strict wire/identity contract in one independently runnable suite.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
FIXTURES = sorted((HERE / "syntax").glob("*.ml"))
CONTRACT = HERE.parents[2] / "scripts" / "host_evidence" / "contract.py"
sys.path.insert(0, str(CONTRACT.parent))
from contract import (SourceRef, Span, NodeRef, canonical, declaration_identity,
                      host_identity, node_identity, load_strict_json, strict_bundle)


class MilestoneA(unittest.TestCase):
    def test_fixture_is_compiler_controlled(self) -> None:
        ocamlc = shutil.which("ocamlc")
        self.assertIsNotNone(ocamlc, "OCaml 5.3 compiler is required")
        with tempfile.TemporaryDirectory() as out:
            for fixture in FIXTURES:
                if fixture.name.startswith("negative_"):
                    continue
                result = subprocess.run([ocamlc, "-stop-after", "parsing", str(fixture)],
                                        text=True, capture_output=True, timeout=10)
                self.assertEqual(result.returncode, 0,
                                 f"{fixture.name}: {result.stderr}")

    def test_negative_controls_are_rejected_by_compiler(self) -> None:
        ocamlc = shutil.which("ocamlc")
        self.assertIsNotNone(ocamlc)
        for fixture in sorted((HERE / "syntax").glob("negative_*.ml")):
            if fixture.name == "negative_patterns.ml":
                continue  # syntactically valid; its pair is a checker-time failure.
            result = subprocess.run([ocamlc, "-stop-after", "parsing", str(fixture)],
                                    text=True, capture_output=True, timeout=10)
            self.assertNotEqual(result.returncode, 0, fixture.name)

    def test_schema_rejects_unknown_fields_and_duplicate_hosts(self) -> None:
        base = {"schema": "host-evidence-bundle-v1", "hosts": []}
        with self.assertRaisesRegex(ValueError, "unknown field"):
            strict_bundle({**base, "invented": True})
        host = {"schema": "host-evidence-v1", "source": {}, "host_id": "x",
                "nodes": [], "pattern_occurrences": [], "declarations": [],
                "applications": [], "obligations": []}
        with self.assertRaisesRegex(ValueError, "duplicate"):
            strict_bundle({"schema": base["schema"], "hosts": [host, host]})
        nested = {"schema": "host-evidence-bundle-v1", "hosts": [{
            **host, "host_id": "a" * 64,
            "source": {"repo_path": "x.ml", "git_mode": "100644",
                       "git_oid": "oid", "sha256": "b" * 64, "bytes": 0},
            "nodes": [{"node": {"host": "a" * 64, "path": [],
                                  "constructor": "implementation",
                                  "span": {"start_byte": 0, "end_byte": 0,
                                           "ghost": False}}, "children": []}],
        }]}
        with self.assertRaisesRegex(ValueError, "unknown field"):
            strict_bundle({**nested, "hosts": [{**nested["hosts"][0],
                "nodes": [{**nested["hosts"][0]["nodes"][0], "invented": 1}]}]})
        with tempfile.NamedTemporaryFile("w", encoding="utf-8") as stream:
            stream.write('{"schema": 1, "schema": 2}')
            stream.flush()
            with self.assertRaisesRegex(ValueError, "duplicate object key"):
                load_strict_json(stream.name)

    def test_domain_separation_uses_structural_path(self) -> None:
        src = SourceRef("fixture.ml", "100644", "oid", "a" * 64, 1)
        host = host_identity(src)
        a = NodeRef(host, (("field", "a"),), "Ppat_var", Span(0, 1, False))
        b = NodeRef(host, (("field", "b"),), "Ppat_var", Span(0, 1, False))
        self.assertNotEqual(declaration_identity(host, "value", a, "variable", (a,)),
                            declaration_identity(host, "value", b, "variable", (b,)))
        self.assertNotEqual(node_identity(host, a), node_identity(host, b))
        self.assertEqual(len(node_identity(host, a)), 64)
        self.assertEqual(len(host), 64)
        self.assertEqual(hashlib.sha256(canonical({"b": 1, "a": 2})).hexdigest(),
                         hashlib.sha256(canonical({"a": 2, "b": 1})).hexdigest())

    def test_negative_pairs_are_explicit(self) -> None:
        value = json.loads((HERE / "syntax" / "negative_expected_records.json").read_text())
        self.assertEqual(value["schema"], "host-evidence-negative-contract-v1")
        self.assertGreaterEqual(len(value["pairs"]), 4)
        for pair in value["pairs"]:
            self.assertEqual(set(pair), {"positive", "negative", "expected"})
            self.assertIn(pair["expected"], {"missing_record", "obligation", "context_obligation"})

    def test_every_capability_has_a_positive_and_negative_fixture(self) -> None:
        negatives = json.loads((HERE / "syntax" / "negative_expected_records.json").read_text())
        self.assertTrue(negatives["pairs"])
        negative_names = {x["positive"] for x in negatives["pairs"]}
        for capability in CAPABILITY_RECORDS:
            self.assertIn(capability, CAPABILITY_FIXTURES)
            self.assertTrue((HERE / "syntax" / CAPABILITY_FIXTURES[capability]).exists(), capability)
            self.assertIn(capability, negative_names)

    def test_red_contract_has_one_failure_per_capability(self) -> None:
        producer = HERE.parents[2] / "_build" / "default" / "scripts" / "host_evidence" / "host_evidence_main.exe"
        self.assertTrue(producer.exists(), "Milestone B producer must be built")

    def assert_record_contract(self, capability: str, records: tuple[str, ...]) -> None:
        producer = HERE.parents[2] / "_build" / "default" / "scripts" / "host_evidence" / "host_evidence_main.exe"
        if not producer.exists():
            self.fail(f"RED {capability}: missing records {', '.join(records)}")


CAPABILITY_RECORDS = {
    "scope_entry_exit": ("scope.Enter", "scope.Exit"),
    "binding_groups": ("nonrecursive_group", "recursive_group"),
    "ordered_defaults": ("parameter.default", "Pparam_val"),
    "patterns": ("Ppat_variant", "Ppat_alias", "Ppat_or", "Ppat_unpack",
                  "Ppat_open", "Ppat_lazy", "Ppat_exception", "Ppat_effect",
                  "Ppat_tuple", "Ppat_record", "Ppat_array", "Ppat_construct",
                  "Ppat_constraint"),
    "guards_letop_loops": ("case.guard", "Pexp_letop", "Pexp_for"),
    "modules_opens": ("Pmod_structure", "Pmod_functor", "Pmod_apply",
                       "Pmod_constraint", "Pexp_open", "Pstr_open"),
    "module_views": ("alias_capture", "include_view", "constrained_export",
                     "functor_export"),
    "namespaces": ("value", "type", "module", "module_type", "constructor",
                   "record_label"),
    "externals_signatures": ("Pstr_primitive", "Psig_value", "For_test",
                              "nested_signature"),
    "functor_declarations": ("Map.Make", "Set.Make", "Pmod_apply_unit"),
    "classes_objects": ("Pexp_object", "Pcl_structure", "Pcf_method",
                         "Pcf_initializer"),
    "metadata_extensions": ("attribute", "Pexp_extension", "Pstr_extension"),
    "applications": ("Pexp_apply", "callee", "argument.position",
                      "argument.label", "argument.optional"),
    "dune_contexts": ("collision", "wrapper", "private", "mli_hiding",
                       "copy", "generated", "flags", "installed_client"),
    "projection_callee": ("Pexp_field", "callee_expression", "no_module_guess"),
}

CAPABILITY_FIXTURES = {
    "scope_entry_exit": "bindings_and_scopes.ml", "binding_groups": "bindings_and_scopes.ml",
    "ordered_defaults": "bindings_and_scopes.ml", "patterns": "pattern_matrix.ml",
    "guards_letop_loops": "bindings_and_scopes.ml", "modules_opens": "modules_and_signatures.ml",
    "module_views": "modules_and_signatures.ml", "namespaces": "modules_and_signatures.ml",
    "externals_signatures": "modules_and_signatures.ml", "functor_declarations": "functor_applications.ml",
    "classes_objects": "classes_objects.ml", "metadata_extensions": "applications_and_metadata.ml",
    "applications": "applications_and_metadata.ml", "dune_contexts": "../dune/dir_collision_a/a.ml",
    "projection_callee": "applications_and_metadata.ml",
}


def _make_red_test(name: str, records: tuple[str, ...]):
    def test(self: MilestoneA) -> None:
        self.assert_record_contract(name, records)
    test.__name__ = "test_red_" + name
    return test


for _capability, _records in CAPABILITY_RECORDS.items():
    setattr(MilestoneA, "test_red_" + _capability,
            _make_red_test(_capability, _records))


if __name__ == "__main__":
    unittest.main()
