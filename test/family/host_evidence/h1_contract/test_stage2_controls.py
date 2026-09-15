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


if __name__ == "__main__":
    unittest.main()
