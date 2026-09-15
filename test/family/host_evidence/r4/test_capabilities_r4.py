"""Fifteen independent capability contracts with exact wire assertions."""
from __future__ import annotations

import copy
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"

import sys
sys.path.insert(0, str(ROOT / "scripts/host_evidence"))
from contract import canonical, load_strict_json, strict_bundle


def emit(relative: str) -> dict:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        result = subprocess.run(
            [str(PRODUCER), "generate", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)
        if result.returncode:
            raise AssertionError(result.stderr)
        return load_strict_json(str(report))


# The first five and the final three are currently emitted by the producer.
# The remaining capabilities are explicit future contracts and stay red until
# their H2/Dune records exist.
CASES = {
    "scope_entry_exit": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                          ("scope.Enter", "scope.Exit"), True),
    "binding_groups": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                        ("nonrecursive_group", "recursive_group"), True),
    "ordered_defaults": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                          ("parameter.default", "Pparam_val"), True),
    "patterns": ("test/family/host_evidence/syntax/pattern_matrix.ml",
                 ("Ppat_variant", "Ppat_alias", "Ppat_or", "Ppat_tuple",
                  "Ppat_record", "Ppat_construct"), False),
    "guards_letop_loops": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                            ("case", "Pexp_letop", "Pexp_for"), False),
    "modules_opens": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                       ("Pmod_structure", "Pmod_functor", "Pexp_open", "Pstr_open"), True),
    "module_views": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                      ("alias_capture", "include_view", "constrained_export"), True),
    "namespaces": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                    ("value", "type", "module", "module_type", "constructor",
                     "record_label"), True),
    "externals_signatures": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                              ("Pstr_primitive", "Psig_value", "nested_signature"), True),
    "functor_declarations": ("test/family/host_evidence/syntax/functor_applications.ml",
                              ("module_expr", "functor_unit"), False),
    "classes_objects": ("test/family/host_evidence/syntax/classes_objects.ml",
                         ("Pexp_object", "class_expr", "class_type"), False),
    "metadata_extensions": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                             ("attribute",), False),
    "applications": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                      ("Pexp_apply", "Pexp_field"), False),
    "dune_contexts": ("test/family/host_evidence/dune/dir_collision_a/a.ml",
                       ("dune.owner", "dune.visibility", "dune.wrapper",
                        "dune.flags", "dune.installed_client"), True),
    "projection_callee": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                           ("Pexp_field",), False),
}


def check_wire_identity(host: dict) -> None:
    host_id = host["host_id"]
    for entry in host["nodes"]:
        node = entry["node"]
        assert node["host"] == host_id
        assert isinstance(node["path"], list)
        assert node["span"]["start_byte"] <= node["span"]["end_byte"]
    for declaration in host["declarations"]:
        assert declaration["origin"]["kind"] in {"source", "imported_signature"}


def check_application_vectors(host: dict, projection_only: bool = False) -> None:
    vectors = {tuple((arg["position"], arg["label"])
                     for arg in app["arguments"]) for app in host["applications"]}
    if projection_only:
        projections = [app for app in host["applications"]
                       if app["callee"]["constructor"] == "Pexp_field"]
        assert len(projections) == 1
        assert [(a["position"], a["label"])
                for a in projections[0]["arguments"]] == [(0, "")]
    else:
        assert ((0, ""), (1, "")) in vectors
        assert ((0, "~f"), (1, "")) in vectors
        assert ((0, "~pos"), (1, "~len"), (2, "")) in vectors


def positive(case: str) -> None:
    relative, constructors, _ = CASES[case]
    host = emit(relative)["hosts"][0]
    check_wire_identity(host)
    actual = {entry["node"]["constructor"] for entry in host["nodes"]}
    for constructor in constructors:
        assert constructor in actual, (case, constructor)
    if case == "applications":
        check_application_vectors(host)
    elif case == "projection_callee":
        check_application_vectors(host, projection_only=True)


def negative(case: str) -> None:
    relative, constructors, _ = CASES[case]
    value = emit(relative)
    host = value["hosts"][0]
    target = next((entry for entry in host["nodes"]
                   if entry["node"]["constructor"] in constructors), None)
    if target is None:
        raise AssertionError(f"missing positive target for {case}")
    host["nodes"].remove(target)
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        report.write_bytes(canonical(value))
        with_context = subprocess.run(
            [str(PRODUCER), "check", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)
    try:
        strict_bundle(value)
    except ValueError:
        pass
    else:
        raise AssertionError(f"Python accepted deleted {case} record")
    assert with_context.returncode != 0, case


class CapabilityContractsR4(unittest.TestCase):
    pass


def add_case_tests(case: str, _, future: bool) -> None:
    positive_test = lambda self: positive(case)
    positive_test.__name__ = f"test_positive_{case}"
    negative_test = lambda self: negative(case)
    negative_test.__name__ = f"test_negative_{case}"
    # The namespace positive remains a future producer contract, but its
    # deletion check is already a valid strict-rejection contract: the
    # selected module-type node is covered by the current closure checks.
    if future:
        positive_test = unittest.expectedFailure(positive_test)
    if future and case != "namespaces":
        negative_test = unittest.expectedFailure(negative_test)
    setattr(CapabilityContractsR4, positive_test.__name__, positive_test)
    setattr(CapabilityContractsR4, negative_test.__name__, negative_test)


for _case, (_fixture, _constructors, _future) in CASES.items():
    add_case_tests(_case, _constructors, _future)


if __name__ == "__main__":
    unittest.main()
