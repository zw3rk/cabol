"""Independent source controls. Run explicitly; these never invoke Dune."""
from pathlib import Path
import tempfile
import unittest

from stage2_controls import compile_probe, observe_source, selected_typed_use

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


class ModuleCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-modules-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_alias_capture_and_rebinding_have_distinct_typed_targets(self):
        observed = observe_source(self.probe, HERE / "syntax/open_order.ml", self.scratch)
        captured = selected_typed_use(observed, "structure/15/binding/0/rhs", "Pexp_ident", "Captured.x", "Texp_ident")
        rebound = selected_typed_use(observed, "structure/16/binding/0/rhs", "Pexp_ident", "Early.x", "Texp_ident")
        self.assertNotEqual(captured["declaration"], rebound["declaration"])
        self.assertEqual(captured["declaration"]["span"], [36, 37, False])

    def test_module_and_module_type_uses_have_independent_descriptors(self):
        observed = observe_source(self.probe, HERE / "syntax/module_views.ml", self.scratch)
        module = selected_typed_use(observed, "structure/3/module/body/expression", "Pmod_ident", "Base", "Tmod_ident")
        module_type = selected_typed_use(observed, "structure/3/module/body/type", "Pmty_ident", "Visible", "Tmty_ident", field="module_type")
        self.assertNotEqual(module["declaration"], module_type["declaration"])

    def test_interface_has_real_signature_addresses_and_cmti_observations(self):
        observed = observe_source(self.probe, HERE / "syntax/signature_views.mli", self.scratch)
        self.assertIn("Psig_recmodule", {n["constructor"] for n in observed["parse"]["nodes"]})
        selected_typed_use(observed, "signature/8/module/type", "Pmty_ident", "Opened", "Tmty_ident", field="module_type")


class ClassCompilerControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-class-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_methods_can_use_later_instance_variables(self):
        observed = observe_source(self.probe, HERE / "syntax/class_scopes.ml", self.scratch)
        use = selected_typed_use(observed, "structure/2/class/0/body/body/body/body/field/2/value/expression",
                                 "Pexp_ident", "later", "Texp_instvar")
        self.assertEqual(use["namespace"], "instance_variable")

    def test_initializer_self_is_a_valid_use(self):
        observed = observe_source(self.probe, HERE / "syntax/present_initializer_self.ml", self.scratch)
        selected_typed_use(observed, "structure/0/class/0/body/body/field/1/expression/argument/0",
                           "Pexp_ident", "self", "Texp_ident")


if __name__ == "__main__":
    unittest.main()
