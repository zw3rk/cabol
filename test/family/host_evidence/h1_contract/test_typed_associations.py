"""Compiler identity equality and distinct source-token namespace controls."""
from pathlib import Path
import tempfile
import unittest
import copy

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
        import json
        from stage2_controls import validate_import_references, command
        observed = observe_source(self.probe, HERE / "syntax/import_references.ml", self.scratch)
        config = json.loads((HERE / "stage2_authority.json").read_bytes())
        imported = {name: json.loads(command([self.probe, "imports", row["cmi"]["path"]], self.scratch)) for name, row in config["imports"].items()}
        facts = json.loads((HERE / "stage2_import_decisions.json").read_bytes())
        validate_import_references(observed, imported, facts)
        imported["Map"]["unit_name"] = "Map"
        with self.assertRaisesRegex(ValueError, "COMPILED_IMPORT_NAME"):
            validate_import_references(observed, imported, facts)

    def test_existential_annotation_requires_every_reviewed_compiler_copy(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        arguments = ("structure/5/binding/0/rhs/body/binding/0/constraint/type", "Ptyp_constr", "a", "Ttyp_constr")
        use = selected_typed_use(observed, *arguments, field="type", multiplicity=2)
        self.assertEqual(use["declaration"], {"source": "pattern_additions.ml", "span": [256,257,False]})
        self.assertEqual(sum(row == {"kind":"type","name":"a","source":"pattern_additions.ml","span":[256,257,False]}
                             for row in use["environment"]), 2)
        indexes = [i for i, row in enumerate(observed["typed"]) if row["constructor"] == "Ttyp_constr" and row["token"] == [282,283,False]]
        self.assertEqual(len(indexes), 2)
        dropped = copy.deepcopy(observed)
        dropped["typed"].pop(indexes[-1])
        with self.assertRaisesRegex(ValueError, "TYPED_ASSOCIATION"):
            selected_typed_use(dropped, *arguments, field="type", multiplicity=2)
        changed_second = copy.deepcopy(observed)
        changed_second["typed"][indexes[-1]]["declaration"]["span"] = [0,36,False]
        with self.assertRaisesRegex(ValueError, "TYPED_COPIES_DISAGREE"):
            selected_typed_use(changed_second, *arguments, field="type", multiplicity=2)

    def test_existential_binding_is_associated_by_type_identity(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        use = selected_typed_use(observed, "structure/5/binding/0/rhs/parameter/0/pattern/argument/type", "Ptyp_constr", "a", "Ttyp_constr", field="type")
        self.assertEqual(use["binding_occurrences"], [
            {"namespace":"type","name":"a","source":"pattern_additions.ml","span":[256,257,False]}])

    def test_independent_core_type_coverage_detects_omitted_constraint(self):
        from stage2_controls import validate_parse_inventory
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        validate_parse_inventory(observed["parse"])
        dropped = copy.deepcopy(observed["parse"])
        victim = {"constructor":"Ptyp_constr","span":[282,283,False],"metadata":False}
        self.assertIn(victim, dropped["addressed_coverage"])
        dropped["addressed_coverage"].remove(victim)
        with self.assertRaisesRegex(ValueError, "INDEPENDENT_AST_COVERAGE"):
            validate_parse_inventory(dropped)

    def test_both_value_binding_coercion_children_have_real_addresses(self):
        from stage2_controls import validate_parse_inventory
        observed = observe_source(self.probe, HERE / "syntax/binding_constraints.ml", self.scratch)
        validate_parse_inventory(observed["parse"])
        paths = {node["path"]: node["constructor"] for node in observed["parse"]["nodes"]}
        self.assertEqual(paths["structure/1/binding/0/constraint/type"], "Ptyp_constr")
        self.assertEqual(paths["structure/2/binding/0/constraint/coercion"], "Ptyp_constr")
        self.assertEqual(paths["structure/3/binding/0/constraint/ground"], "Ptyp_variant")
        self.assertEqual(paths["structure/3/binding/0/constraint/coercion"], "Ptyp_constr")
        self.assertNotIn("structure/2/binding/0/constraint/ground", paths)


if __name__ == "__main__":
    unittest.main()
