"""Independent source controls. Run explicitly; these never invoke Dune."""
from pathlib import Path
import tempfile
import unittest
import json

from stage2_controls import compile_probe, observe_source, observe_absence, selected_typed_use, command, OCAMLC

HERE = Path(__file__).resolve().parent


class ScopeCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-scope-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)
        cls.observed = observe_source(cls.probe, HERE / "syntax/scope_cases.ml", cls.scratch)

    def test_inner_use_selects_inner_declaration_and_environment(self):
        use = selected_typed_use(self.observed, "structure/2/binding/0/rhs/body",
                                 "Pexp_ident", "x", "Texp_ident")
        self.assertEqual(use["declaration"]["span"], [43, 44, False])
        self.assertIn({"kind": "value", "name": "x", "span": [43, 44, False],
                       "source": "scope_cases.ml"}, use["environment"])

    def test_after_use_restores_outer_declaration_and_environment(self):
        use = selected_typed_use(self.observed, "structure/3/binding/0/rhs",
                                 "Pexp_ident", "x", "Texp_ident")
        self.assertEqual(use["declaration"]["span"], [4, 5, False])
        self.assertNotIn({"kind": "value", "name": "x", "span": [43, 44, False],
                          "source": "scope_cases.ml"}, use["environment"])

    def test_wrong_path_or_constructor_is_refused_without_name_fallback(self):
        for path, constructor in (("structure/999/binding/0/rhs", "Pexp_ident"),
                                  ("structure/3/binding/0/rhs", "Ppat_var")):
            with self.subTest(path=path, constructor=constructor), self.assertRaisesRegex(ValueError, "SOURCE_SELECTOR"):
                selected_typed_use(self.observed, path, constructor, "x", "Texp_ident")

    def test_independent_iterator_inventory_covers_the_addressed_tree(self):
        self.assertEqual(self.observed["parse"]["addressed_coverage"], self.observed["parse"]["iterator_coverage"])

    def test_all_reviewed_scope_targets_and_full_source_environments(self):
        from stage2_controls import validate_reviewed_scope
        facts = json.loads((HERE / "stage2_scope_decisions.json").read_bytes())
        validate_reviewed_scope(facts, self.observed)

    def test_wrong_reviewed_target_or_environment_is_a_control_contradiction(self):
        from stage2_controls import validate_reviewed_scope
        for part in ("target", "environment"):
            facts = json.loads((HERE / "stage2_scope_decisions.json").read_bytes())
            if part == "target":
                facts["references"][1][3] = "outer_x"
            else:
                facts["environments"]["within"] = ["outer_x", "before"]
            with self.subTest(part=part), self.assertRaisesRegex(ValueError, "REVIEWED_REFERENCE_TARGET|REVIEWED_ENVIRONMENT"):
                validate_reviewed_scope(facts, self.observed)


class PatternCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-pattern-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_or_arms_are_distinct_names_of_the_same_typed_binding(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        use = selected_typed_use(observed, "structure/7/binding/0/rhs/case/0/rhs",
                                 "Pexp_ident", "n", "Texp_ident")
        names = [r for r in observed["parse"]["names"] if r["owner"].startswith(
            "structure/7/binding/0/rhs/case/0/pattern/") and r["role"] == "binding"]
        self.assertEqual([r["name"] for r in names], ["n", "n"])
        self.assertNotEqual(names[0]["span"], names[1]["span"])
        self.assertEqual(use["declaration"]["span"], names[0]["span"])

    def test_wildcard_and_constant_patterns_introduce_no_names(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        names = [r for r in observed["parse"]["names"] if r["owner"].startswith(
            "structure/6/binding/0/rhs/case/") and r["role"] == "binding"]
        self.assertEqual(names, [])

    def test_letop_operator_occurrences_have_typed_controls_without_fake_applications(self):
        observed = observe_source(self.probe, HERE / "syntax/letop_groups.ml", self.scratch)
        for index, name in ((0, "let*"), (1, "and*")):
            use = selected_typed_use(observed, f"structure/4/binding/0/rhs/operator/{index}",
                                     "binding_op", name, "binding_op", field="operator")
            self.assertEqual(use["path"], name)
        self.assertEqual([a for a in observed["parse"]["applications"]
                          if a["path"].startswith("structure/4/")], [])

    def test_located_fields_have_real_containing_ast_nodes(self):
        for source in (HERE.parent / "syntax/pattern_matrix.ml", HERE / "syntax/pattern_additions.ml"):
            observed = observe_source(self.probe, source, self.scratch)
            nodes = {row["path"] for row in observed["parse"]["nodes"]}
            for name in observed["parse"]["names"]:
                with self.subTest(source=source.name, owner=name["owner"], field=name["field"]):
                    self.assertIn(name["owner"], nodes)


class ModuleCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-modules-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_alias_capture_and_rebinding_have_distinct_typed_targets(self):
        observed = observe_source(self.probe, HERE / "syntax/open_order.ml", self.scratch)
        captured = selected_typed_use(observed, "structure/14/module/body/structure/1/binding/0/rhs", "Pexp_ident", "Captured.x", "Texp_ident")
        rebound = selected_typed_use(observed, "structure/14/module/body/structure/2/binding/0/rhs", "Pexp_ident", "Early.x", "Texp_ident")
        self.assertNotEqual(captured["declaration"], rebound["declaration"])
        self.assertEqual(captured["declaration"]["span"], [36, 37, False])

    def test_module_and_module_type_uses_have_independent_descriptors(self):
        observed = observe_source(self.probe, HERE / "syntax/module_views.ml", self.scratch)
        module = selected_typed_use(observed, "structure/3/module/body/structure/0/module/body/expression", "Pmod_ident", "Base", "Tmod_ident")
        module_type = selected_typed_use(observed, "structure/3/module/body/structure/0/module/body/type", "Pmty_ident", "Visible", "Tmty_ident", field="module_type")
        self.assertNotEqual(module["declaration"], module_type["declaration"])

    def test_interface_has_real_signature_addresses_and_cmti_observations(self):
        observed = observe_source(self.probe, HERE / "syntax/signature_views.mli", self.scratch)
        self.assertIn("Psig_recmodule", {n["constructor"] for n in observed["parse"]["nodes"]})
        selected_typed_use(observed, "signature/8/module/type", "Pmty_ident", "Opened", "Tmty_ident", field="module_type")

    def test_original_duplicate_module_proposals_have_precise_compiler_refusals(self):
        for source, line, end, name in (("invalid_duplicate_open_modules.ml", 15, 35, "Early"),
                                        ("invalid_duplicate_restricted_modules.ml", 4, 34, "Restricted")):
            with self.subTest(source=source):
                observed = observe_absence(self.probe, HERE / "syntax" / source, self.scratch)
                self.assertEqual(observed["stderr"], f'File "{source}", line {line}, characters 0-{end}:\n'
                    f'Error: Multiple definition of the module name "{name}".\n'
                    '       Names must be unique in a given structure or signature.\n')


class ClassCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-class-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_methods_use_previously_declared_instance_variables(self):
        observed = observe_source(self.probe, HERE / "syntax/class_scopes.ml", self.scratch)
        use = selected_typed_use(observed, "structure/2/class/0/body/body/body/body/field/3/value/expression",
                                 "Pexp_ident", "later", "Texp_instvar")
        self.assertEqual(use["namespace"], "instance_variable")

    def test_later_instance_variable_is_absent_in_the_pinned_compiler(self):
        observed = observe_absence(self.probe, HERE / "syntax/absent_later_instance_variable.ml", self.scratch)
        self.assertIsNone(observed["typed"])
        self.assertEqual(observed["stderr"], 'File "absent_later_instance_variable.ml", line 9, characters 17-22:\nError: Unbound value "later"\n')

    def test_initializer_self_is_a_valid_use(self):
        observed = observe_source(self.probe, HERE / "syntax/present_initializer_self.ml", self.scratch)
        selected_typed_use(observed, "structure/0/class/0/body/field/1/expression/argument/0",
                           "Pexp_ident", "self", "Texp_ident")

    def test_field_value_initialization_cannot_use_self(self):
        observed = observe_absence(self.probe, HERE / "syntax/absent_field_self.ml", self.scratch)
        self.assertEqual(observed["stderr"], 'File "absent_field_self.ml", line 1, characters 42-46:\n'
                         'Error: The self variable "self"\n       cannot be accessed from the definition of an instance variable\n')


class ImportCompilerControls(unittest.TestCase):
    def test_actual_cmi_signature_descriptors_have_source_origins(self):
        with tempfile.TemporaryDirectory(prefix="h1-stage2-imports-") as temporary:
            root = Path(temporary)
            probe = compile_probe(root)
            library = OCAMLC.parent.parent / "lib/ocaml"
            for unit, cmi in (("Stdlib", "stdlib.cmi"), ("Stdlib__Map", "stdlib__Map.cmi"),
                              ("Stdlib__Set", "stdlib__Set.cmi"), ("Stdlib__String", "stdlib__String.cmi"),
                              ("Stdlib__Int", "stdlib__Int.cmi"), ("Stdlib__Effect", "stdlib__Effect.cmi")):
                with self.subTest(unit=unit):
                    observed = json.loads(command([probe, "imports", library / cmi], root))
                    self.assertEqual(observed["unit_name"], unit)
                    self.assertTrue(observed["descriptors"])
                    self.assertEqual(len({r["path"] for r in observed["descriptors"]}), len(observed["descriptors"]))
                    self.assertTrue(any(r["namespace"] == "value" and r["origin"]["source"].endswith(".mli")
                                        for r in observed["descriptors"]))


if __name__ == "__main__":
    unittest.main()
