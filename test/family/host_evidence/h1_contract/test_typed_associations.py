"""Compiler identity equality and distinct source-token namespace controls."""
from pathlib import Path
import tempfile
import unittest

from source_oracle import HERE
from stage2_controls import compile_probe, observe_source, selected_typed_use


class TypedAssociations(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-associations-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_both_or_arms_are_equal_by_compiler_identity(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        use = selected_typed_use(observed, "structure/7/binding/0/rhs/case/0/rhs", "Pexp_ident", "n", "Texp_ident")
        self.assertEqual(use["binding_occurrences"], [
            {"namespace": "value", "name": "n", "source": "pattern_additions.ml", "span": [382,383,False]},
            {"namespace": "value", "name": "n", "source": "pattern_additions.ml", "span": [391,392,False]}])

    def test_shadowed_same_name_is_excluded_by_compiler_identity(self):
        observed = observe_source(self.probe, HERE / "syntax/scope_cases.ml", self.scratch)
        inner = selected_typed_use(observed, "structure/2/binding/0/rhs/body", "Pexp_ident", "x", "Texp_ident")
        outer = selected_typed_use(observed, "structure/3/binding/0/rhs", "Pexp_ident", "x", "Texp_ident")
        self.assertEqual(inner["binding_occurrences"], [
            {"namespace": "value", "name": "x", "source": "scope_cases.ml", "span": [43,44,False]}])
        self.assertEqual(outer["binding_occurrences"], [
            {"namespace": "value", "name": "x", "source": "scope_cases.ml", "span": [4,5,False]}])

    def test_record_label_and_receiver_have_distinct_compiler_descriptors(self):
        observed = observe_source(self.probe, HERE / "syntax/application_cases.ml", self.scratch)
        receiver = selected_typed_use(observed, "structure/14/binding/0/rhs/body/callee/receiver", "Pexp_ident", "direct", "Texp_ident")
        label = selected_typed_use(observed, "structure/14/binding/0/rhs/body/callee", "Pexp_field", "evaluate", "Texp_field", field="label")
        self.assertEqual(label["namespace"], "record_label")
        self.assertNotEqual(label["token"], receiver["token"])
        self.assertNotEqual(label["declaration"], receiver["declaration"])
        self.assertIsNone(label["path"])

    def test_import_references_bind_actual_compiled_interface_digests(self):
        from stage2_controls import validate_import_references
        from stage2_authority import PIN, load_source_authority
        from source_oracle import ROOT
        observed = observe_source(self.probe, HERE / "syntax/import_references.ml", self.scratch)
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        validate_import_references(observed, authority.imports, self.probe, self.scratch)


if __name__ == "__main__":
    unittest.main()
