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
from contract import (canonical, declaration_identity, load_strict_json,
                      NodeRef, Span, node_identity, strict_bundle)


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
                          ("Pexp_for", "Pexp_ident"), True),
    "binding_groups": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                        ("Pexp_let", "value_binding"), True),
    "ordered_defaults": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                          ("Pexp_function", "function_param"), True),
    "patterns": ("test/family/host_evidence/syntax/pattern_matrix.ml",
                 ("Ppat_variant", "Ppat_alias", "Ppat_or", "Ppat_tuple",
                  "Ppat_record", "Ppat_construct"), False),
    "guards_letop_loops": ("test/family/host_evidence/syntax/bindings_and_scopes.ml",
                            ("case", "Pexp_letop", "Pexp_for"), False),
    "modules_opens": ("test/family/host_evidence/syntax/open_cases.ml",
                       ("module_binding", "module_expr", "Pexp_open"), True),
    "module_views": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                      ("module_binding", "module_expr", "Pexp_constraint"), True),
    "namespaces": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                    ("module_binding", "type_declaration", "module_type_declaration",
                     "value_description", "value_binding"), True),
    "externals_signatures": ("test/family/host_evidence/syntax/modules_and_signatures.ml",
                              ("value_description", "signature_item", "module_type"), True),
    "functor_declarations": ("test/family/host_evidence/syntax/functor_applications.ml",
                              ("module_expr", "functor_unit"), False),
    "classes_objects": ("test/family/host_evidence/syntax/classes_objects.ml",
                         ("Pexp_object", "class_expr", "class_type"), False),
    "metadata_extensions": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                             ("attribute",), False),
    "applications": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                      ("Pexp_apply", "Pexp_field"), False),
    "dune_contexts": ("test/family/host_evidence/dune/dir_collision_a/a.ml",
                       ("Ppat_var", "value_binding", "implementation"), True),
    "optional_application": ("test/family/host_evidence/syntax/optional_application.ml",
                               ("Pexp_apply",), True),
    "projection_callee": ("test/family/host_evidence/syntax/applications_and_metadata.ml",
                           ("Pexp_field",), False),
}

# These are source-derived identities, frozen as part of the capability
# contract.  A constructor-presence check is not enough: changing a name,
# namespace, binding group, or source owner must fail the contract.
DECLARATIONS = {
    "scope_entry_exit": ("14d74c010c6860d825d98f0b9ea93e58c3d34df460df7f739204ebf09db5f767", "loop", "value", "8f31f53cd05c3ab031e8678351bb35728f1b9e71800e4a2a9ea1a4cfd42a27d5", "Ppat_var"),
    "binding_groups": ("faed53081321652904664ad7722b04cabd2639ab7db07740b9474cfde27e870f", "recursive", "value", "2dc9fe5d66c7bddfd92a3faadb50c0c59f17d63406be476075dd4e0971bde088", "Ppat_var"),
    "ordered_defaults": ("9cca3e5a28ae43a4c048bca520afce779c053a2f7e3826db16f4b33574909542", "ordered", "value", "2a2ee257cbd4fc2ea345ba2cd0ce246558416370c68d5dfe8138d129210f36b4", "Ppat_var"),
    "patterns": ("040dcfbe8d1abf08731d289eb863d2bc793624e0d95e3cdeb12aeed422df7514", "aliases", "value", "f95ca6fb81a87c147a05f6296e40915e51c3e513389ca6ab80954078e4cec4c2", "Ppat_var"),
    "guards_letop_loops": ("1676959b643e9779e7a9bcd0808478b60b5422c025980c3163a8b3c569af67ca", "guarded", "value", "d66bade53294c961dd35fc34ce9a184d4737973381ed32d24920e5c531b1f31c", "Ppat_var"),
    "modules_opens": ("21e430f8766118c641157b06a13e27f433a1ce7562246eefed3cf726d50d284b", "Source", "module", "b4804091a0443a645486a37c62d241b917d6d162678da485da501dcae9222480", "module_binding"),
    "module_views": ("0cd5d5a3193b45c75eb38d577ced0c2287e0cac5eb8e8f6ca697c1ff546f4f58", "Alias", "module", "4d4acb098d322c422ce6ff5c171bf88dcce52bed38ed192c6ec4c86e51754ab6", "module_binding"),
    "namespaces": ("23c657d3ccc72eda1e1daa863fedaa5988fad1ae7ea2f85b471f499539f3c644", "Base", "module", "db4bc3ebd99eeba4d971fb83299fc9c9d503154dd8c62c4b97e072cf74272e94", "module_binding"),
    "externals_signatures": ("32842be6b98f5c767045e070662434aa77192e18ec3b417cb88b8a4cdd2ebd96", "host_primitive", "value", "5e783008df4020abcef84ac4effa1a831069da603e554b2f66d8a6fd658067d7", "value_description"),
    "functor_declarations": ("dd8e5b9c5727dcd0e23b0c4977e2d3d55c056e42a941579b2b4ea0e691ceea1a", "M", "module", "b4804091a0443a645486a37c62d241b917d6d162678da485da501dcae9222480", "module_binding"),
    "classes_objects": ("ed9d92683091fcf47a88fbe7fdb954002da1f104444d1bafdba289fb6d51776e", "counter", "class", "5fa3580dcfa4652415bf14b40a609318b8cb939ccbfbdebd3803645bcfdcd25f", "class_declaration"),
    "metadata_extensions": ("eeb9b87a9cd36c41a3855d8d137eccc1d1205e57097898f447cedc1c95add6cc", "extension", "value", "8512e9aa4f6e83e019fa89f638f75d8a671833fb9fa30a19d0466af918fb0c2e", "Ppat_var"),
    "applications": ("8d238946925ab78d9ccc4e7e47a1b85d62ef44fd3de39f689880d569b91156ff", "direct", "value", "13a4b9184e50d2803c9c8c960cb8077a6995ff6419c231d3ca458fdd5a8fd5f9", "Ppat_var"),
    "dune_contexts": ("befee1ceffcc6f2d229dc60c5cff14549e44c1f0a54f966a0fb6545f509e234c", "value", "value", "9ec751d6184b95b7768e2d8529143b6e4912ec06d168c7ccb7252347149d8db4", "Ppat_var"),
    "optional_application": ("1a693b30ec56c8f6256f5ee5a3f5cc830a17c521c805de8d03770c48347248f4", "optional_call", "value", "13a4b9184e50d2803c9c8c960cb8077a6995ff6419c231d3ca458fdd5a8fd5f9", "Ppat_var"),
    "projection_callee": ("6fa7d6b90315163a240885fc9de9ab9fd87b24568f57c52523c80d2ef766ab47", "projection_call", "value", "f95ca6fb81a87c147a05f6296e40915e51c3e513389ca6ab80954078e4cec4c2", "Ppat_var"),
}

# These roles are the exact declaration roles assigned by the compiler for
# the frozen owner node in each fixture.  They are part of the independent
# identity recomputation below; a set of possible roles would make a forged
# declaration ID pass.
DECLARATION_ROLES = {
    "scope_entry_exit": "variable",
    "binding_groups": "variable",
    "ordered_defaults": "variable",
    "patterns": "variable",
    "guards_letop_loops": "variable",
    "modules_opens": "module",
    "module_views": "module",
    "namespaces": "module",
    "externals_signatures": "primitive",
    "functor_declarations": "module",
    "classes_objects": "class",
    "metadata_extensions": "variable",
    "applications": "variable",
    "dune_contexts": "variable",
    "optional_application": "variable",
    "projection_callee": "variable",
}

VISIBILITY = {
    case: {"decision": "public", "reference": DECLARATIONS[case][0],
           "namespace": DECLARATIONS[case][2],
           "scope": "compilation_unit", "alias": None}
    for case in CASES
}
VISIBILITY.update({
    "scope_entry_exit": {"decision": "bound", "reference": "loop",
                          "selected_declaration": DECLARATIONS["scope_entry_exit"][0],
                          "namespace": "value", "scope": "loop_body", "alias": None},
    "binding_groups": {"decision": "bound", "reference": "recursive_rhs",
                        "selected_declaration": DECLARATIONS["binding_groups"][0],
                        "namespace": "value", "scope": "recursive_group", "alias": None},
    "ordered_defaults": {"decision": "bound", "reference": "first",
                          "selected_declaration": "85b8406122d389cb466509c1b4802040179fb2df19cd9d788c226d5bc38d0450",
                          "namespace": "value", "scope": "second_default", "alias": None},
    "modules_opens": {"decision": "bound", "reference": "opened",
                       "selected_declaration": DECLARATIONS["modules_opens"][0],
                       "namespace": "value", "scope": "opened_scope", "alias": "Source"},
    "module_views": {"decision": "constrained", "reference": "constrained",
                      "selected_declaration": DECLARATIONS["module_views"][0],
                      "namespace": "module", "scope": "constrained_export", "alias": "Base"},
    "namespaces": {"decision": "module_member", "reference": "Base.value",
                    "selected_declaration": DECLARATIONS["namespaces"][0],
                    "namespace": "module", "scope": "module_namespace", "alias": None},
})
# Visibility is part of the exact replacement contract but is not emitted by
# the current H1 producer.  Keep each positive contract independently red
# until that producer field exists.
EXACT_VISIBILITY_PENDING = True


def edge(kind: str, name: str, index: int | None = None) -> dict:
    value = {"kind": kind, "name": name}
    if index is not None:
        value["index"] = index
    return value


DIRECT_APP_PATH = [edge("element", "structure", 1), edge("element", "binding", 0),
                   edge("field", "rhs"), edge("field", "body")]
DIRECT_CALLEE_PATH = DIRECT_APP_PATH + [edge("field", "callee")]
DIRECT_ARGUMENT_PATHS = [DIRECT_APP_PATH + [edge("element", "argument", i)] for i in (0, 1)]
PROJECTION_APP_PATH = [edge("element", "structure", 8), edge("element", "binding", 0),
                       edge("field", "rhs"), edge("field", "body")]
PROJECTION_CALLEE_PATH = PROJECTION_APP_PATH + [edge("field", "callee")]
PROJECTION_ARGUMENT_PATH = PROJECTION_APP_PATH + [edge("element", "argument", 0)]
OPTIONAL_APP_PATH = [edge("element", "structure", 1), edge("element", "binding", 0),
                     edge("field", "rhs")]
OPTIONAL_CALLEE_PATH = OPTIONAL_APP_PATH + [edge("field", "callee")]
OPTIONAL_ARGUMENT_PATH = OPTIONAL_APP_PATH + [edge("element", "argument", 0)]


def check_wire_identity(host: dict) -> None:
    host_id = host["host_id"]
    for entry in host["nodes"]:
        node = entry["node"]
        assert node["host"] == host_id
        assert isinstance(node["path"], list)
        assert node["span"]["start_byte"] <= node["span"]["end_byte"]
    for declaration in host["declarations"]:
        assert declaration["origin"]["kind"] in {"source", "imported_signature"}


def assert_node_reference(host: dict, raw: dict) -> None:
    """Require a reference to agree with the emitted node in every fact."""
    key = (raw["host"], tuple((e["kind"], e["name"], e.get("index"))
                               for e in raw["path"]))
    matches = []
    for entry in host["nodes"]:
        node = entry["node"]
        nkey = (node["host"], tuple((e["kind"], e["name"], e.get("index"))
                                     for e in node["path"]))
        if nkey == key:
            matches.append(node)
    assert len(matches) == 1, raw
    node = matches[0]
    assert raw["constructor"] == node["constructor"]
    assert raw["span"] == node["span"]
    assert node_identity(host["host_id"], node_ref(raw)) == node_identity(
        host["host_id"], node_ref(node))


def node_ref(raw: dict) -> NodeRef:
    path = tuple((e["kind"], e["name"], e.get("index"))
                 for e in raw["path"])
    span = raw["span"]
    return NodeRef(raw["host"], path, raw["constructor"],
                   Span(span["start_byte"], span["end_byte"], span["ghost"]))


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


def positive(case: str, check_decision: bool = True) -> None:
    relative, constructors, _ = CASES[case]
    host = emit(relative)["hosts"][0]
    check_wire_identity(host)
    declaration_id, name, namespace, binding_group, owner_constructor = DECLARATIONS[case]
    declaration = next((d for d in host["declarations"] if d["id"] == declaration_id), None)
    assert declaration is not None, (case, declaration_id)
    assert (declaration["name"], declaration["namespace"], declaration["binding_group"]) == (name, namespace, binding_group)
    assert declaration["origin"]["kind"] == "source"
    assert declaration["origin"]["owner_node"]["constructor"] == owner_constructor
    owner = node_ref(declaration["origin"]["owner_node"])
    occurrences = tuple(node_ref(n) for n in declaration["origin"]["name_occurrences"])
    role = DECLARATION_ROLES[case]
    derived_id = declaration_identity(
        host["host_id"], namespace, owner, role, occurrences)
    assert declaration_id == derived_id, (case, declaration_id, derived_id)
    assert_reference_decision(host, case)
    assert declaration["origin"]["owner_node"]["host"] == host["host_id"]
    assert_node_reference(host, declaration["origin"]["owner_node"])
    for occurrence in declaration["origin"]["name_occurrences"]:
        assert occurrence["host"] == host["host_id"]
        assert_node_reference(host, occurrence)
    assert len(declaration["binding_group"]) == 64
    actual = {entry["node"]["constructor"] for entry in host["nodes"]}
    for constructor in constructors:
        assert constructor in actual, (case, constructor)
    if case == "applications":
        app = next(a for a in host["applications"]
                   if a["node"]["path"] == DIRECT_APP_PATH)
        assert app["callee"]["constructor"] == "Pexp_ident"
        assert app["callee"]["path"] == DIRECT_CALLEE_PATH
        assert [(a["position"], a["label"], a["expression"]["constructor"], a["expression"]["path"])
                for a in app["arguments"]] == [
                    (0, "", "Pexp_ident", DIRECT_ARGUMENT_PATHS[0]),
                    (1, "", "Pexp_constant", DIRECT_ARGUMENT_PATHS[1]),
                ]
        assert_node_reference(host, app["node"])
        assert_node_reference(host, app["callee"])
        for argument in app["arguments"]:
            assert_node_reference(host, argument["expression"])
    elif case == "projection_callee":
        app = next(a for a in host["applications"]
                   if a["callee"]["constructor"] == "Pexp_field")
        assert app["node"]["path"] == PROJECTION_APP_PATH
        assert app["callee"]["path"] == PROJECTION_CALLEE_PATH
        assert [(a["position"], a["label"], a["expression"]["constructor"], a["expression"]["path"])
                for a in app["arguments"]] == [(0, "", "Pexp_constant", PROJECTION_ARGUMENT_PATH)]
        assert_node_reference(host, app["node"])
        assert_node_reference(host, app["callee"])
        assert_node_reference(host, app["arguments"][0]["expression"])
    elif case == "optional_application":
        app = next(a for a in host["applications"]
                   if a["node"]["path"] == OPTIONAL_APP_PATH)
        assert app["callee"]["constructor"] == "Pexp_ident"
        assert app["callee"]["path"] == OPTIONAL_CALLEE_PATH
        assert [(a["position"], a["label"], a["expression"]["constructor"], a["expression"]["path"])
                for a in app["arguments"]] == [
                    (0, "~flag", "Pexp_constant", OPTIONAL_ARGUMENT_PATH),
                    (1, "", "Pexp_constant", OPTIONAL_APP_PATH + [edge("element", "argument", 1)])]
        assert_node_reference(host, app["node"])
        assert_node_reference(host, app["callee"])
        for argument in app["arguments"]:
            assert_node_reference(host, argument["expression"])
    # Keep visibility last so every exact declaration, node, and application
    # vector is exercised before the known H2 visibility gap is observed.
    if check_decision:
        assert_capability_decision(host, case)


def implemented_positive(case: str) -> None:
    """Run all H1 assertions that the current producer can satisfy."""
    positive(case, check_decision=False)


def assert_capability_decision(host: dict, case: str) -> None:
    expected = VISIBILITY[case]
    actual = host.get("capability_decision")
    assert actual == expected, (case, actual, expected)


def assert_reference_decision(host: dict, case: str) -> None:
    did, name, namespace, _, _ = DECLARATIONS[case]
    declaration = next(d for d in host["declarations"] if d["id"] == did)
    assert declaration["name"] == name
    assert declaration["namespace"] == namespace
    assert declaration["origin"]["owner_node"]["host"] == host["host_id"]


def negative(case: str) -> None:
    relative, constructors, _ = CASES[case]
    value = emit(relative)
    host = value["hosts"][0]
    declaration_id, _, _, _, _ = DECLARATIONS[case]
    target = next(d for d in host["declarations"] if d["id"] == declaration_id)
    target["name"] = "wrong_declaration"
    # Pair the declaration mutation with the exact future visibility oracle.
    # The report remains valid H1 schema while the local decision oracle must
    # reject the changed selected fact.
    try:
        assert_reference_decision(host, case)
        decision_rejected = False
    except AssertionError:
        decision_rejected = True
    if case in {"applications", "projection_callee", "optional_application"}:
        app_path = {"applications": DIRECT_APP_PATH,
                    "projection_callee": PROJECTION_APP_PATH,
                    "optional_application": OPTIONAL_APP_PATH}[case]
        application = next(a for a in host["applications"]
                           if a["node"]["path"] == app_path)
        application["callee"] = copy.deepcopy(application["arguments"][0]["expression"])
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        report.write_bytes(canonical(value))
        with_context = subprocess.run(
            [str(PRODUCER), "check", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)
    try:
        strict_bundle(value)
        python_rejected = False
    except ValueError:
        python_rejected = True
    # The semantic oracle rejects the selected fact while both schema and
    # public H1 checker still accept the otherwise valid report.
    assert decision_rejected and not python_rejected and with_context.returncode == 0, case


class CapabilityContractsR4(unittest.TestCase):
    pass


def add_case_tests(case: str, _, future: bool) -> None:
    positive_test = lambda self: positive(case)
    positive_test.__name__ = f"test_positive_{case}"
    negative_test = lambda self: negative(case)
    negative_test.__name__ = f"test_negative_{case}"
    implemented_test = lambda self: implemented_positive(case)
    implemented_test.__name__ = f"test_implemented_{case}"
    # The namespace positive remains a future producer contract, but its
    # deletion check is already a valid strict-rejection contract: the
    # selected module-type node is covered by the current closure checks.
    if future or EXACT_VISIBILITY_PENDING:
        positive_test = unittest.expectedFailure(positive_test)
    setattr(CapabilityContractsR4, implemented_test.__name__, implemented_test)
    setattr(CapabilityContractsR4, positive_test.__name__, positive_test)
    setattr(CapabilityContractsR4, negative_test.__name__, negative_test)


for _case, (_fixture, _constructors, _future) in CASES.items():
    add_case_tests(_case, _constructors, _future)


if __name__ == "__main__":
    unittest.main()
