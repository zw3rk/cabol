"""Fresh compiler controls for the finite compiled support-unit closure."""
import copy
import json
from pathlib import Path
import tempfile
import unittest

import stage2_controls
from source_oracle import HERE, ROOT
from stage2_authority import PIN, load_source_authority


SUPPORT_UNITS = {
    "CamlinternalFormatBasics", "Stdlib__Either", "Stdlib__Int32", "Stdlib__Obj",
    "Stdlib__Printexc", "Stdlib__Seq", "Stdlib__Uchar",
}


class CompilationInputControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-compilation-inputs-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = stage2_controls.compile_probe(cls.scratch)
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.imported = {item.name: cls.read_interface(item.cmi.path) for item in cls.authority.imports}
        cls.observed = stage2_controls.observe_source(cls.probe, HERE / "syntax/import_references.ml", cls.scratch)
        cls.interface = cls.read_interface(next(cls.scratch.glob("import_references-*/*.cmi")))

    @classmethod
    def read_interface(cls, path):
        return json.loads(stage2_controls.command([cls.probe, "imports", path], cls.scratch))

    def supports(self):
        self.assertTrue(hasattr(self.authority, "support_units"), "compiled support-unit pins are missing")
        self.assertEqual({unit.name for unit in self.authority.support_units}, SUPPORT_UNITS)
        return {unit.name: self.read_interface(unit.cmi.path) for unit in self.authority.support_units}

    def test_support_units_are_pinned_separately_from_source_imports(self):
        support = self.supports()
        self.assertEqual(set(self.imported), {"Stdlib", "Map", "Set", "String", "Int", "Effect", "List"})
        self.assertTrue(self.authority.unchanged())
        self.assertEqual({row["unit_name"] for row in support.values()}, SUPPORT_UNITS)

    def test_complete_fresh_cmi_cmt_closure_is_accepted(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        units = compiled_unit_index(self.imported, support)
        validate_compilation_imports(self.observed["compilation"], self.interface, units)
        actual = {row["unit_name"] for row in self.observed["compilation"]["imports"]}
        self.assertEqual(actual - {self.interface["unit_name"]}, set(units))
        self.assertTrue(any(row["interface_digest"] is None for row in self.imported["Stdlib"]["imports"]))

    def test_each_missing_support_pin_and_wrong_digest_is_refused(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        for name in sorted(SUPPORT_UNITS):
            missing = copy.deepcopy(support)
            del missing[name]
            with self.subTest(unit=name, mutation="missing"), self.assertRaisesRegex(ValueError, "^UNPINNED_COMPILER_IMPORT: .*" + name + "$"):
                compiled_unit_index(self.imported, missing)
            wrong = copy.deepcopy(self.observed["compilation"])
            next(row for row in wrong["imports"] if row["unit_name"] == name)["interface_digest"] = "0" * 32
            with self.subTest(unit=name, mutation="digest"), self.assertRaisesRegex(ValueError, "^COMPILATION_IMPORT_DIGEST: " + name + "$"):
                validate_compilation_imports(wrong, self.interface, compiled_unit_index(self.imported, support))

    def test_cmt_self_entry_is_bound_to_the_emitted_interface(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        units = compiled_unit_index(self.imported, support)
        wrong = copy.deepcopy(self.observed["compilation"])
        wrong["unit_name"] = "Other_unit"
        with self.assertRaisesRegex(ValueError, "^COMPILATION_UNIT_IDENTITY$"):
            validate_compilation_imports(wrong, self.interface, units)
        wrong = copy.deepcopy(self.observed["compilation"])
        next(row for row in wrong["imports"] if row["unit_name"] == wrong["unit_name"])["interface_digest"] = "0" * 32
        with self.assertRaisesRegex(ValueError, "^COMPILATION_SELF_DIGEST$"):
            validate_compilation_imports(wrong, self.interface, units)

    def test_support_labels_and_cmi_dependency_digests_remain_exact(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index
        wrong = copy.deepcopy(support)
        wrong["Stdlib__Seq"] = copy.deepcopy(wrong["Stdlib__Either"])
        with self.assertRaisesRegex(ValueError, "^SUPPORT_UNIT_IDENTITY: Stdlib__Seq$"):
            compiled_unit_index(self.imported, wrong)
        wrong = copy.deepcopy(support)
        next(row for row in wrong["Stdlib__Seq"]["imports"] if row["unit_name"] == "Stdlib__Either")["interface_digest"] = "0" * 32
        with self.assertRaisesRegex(ValueError, "^CMI_IMPORT_DIGEST: Stdlib__Seq -> Stdlib__Either$"):
            compiled_unit_index(self.imported, wrong)

    def test_missing_duplicate_null_and_undeclared_imports_are_refused(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        units = compiled_unit_index(self.imported, support)
        for mutation, diagnostic in (
            ("missing", "COMPILATION_IMPORT_INVENTORY"), ("duplicate", "DUPLICATE_COMPILER_IMPORT"),
            ("null", "COMPILER_IMPORT_DIGEST_REQUIRED"), ("foreign", "UNPINNED_COMPILER_IMPORT"),
        ):
            wrong = copy.deepcopy(self.observed["compilation"])
            if mutation == "missing": wrong["imports"] = [row for row in wrong["imports"] if row["unit_name"] != "Stdlib__Either"]
            elif mutation == "duplicate": wrong["imports"].append(copy.deepcopy(wrong["imports"][0]))
            elif mutation == "null": wrong["imports"][0]["interface_digest"] = None
            else: wrong["imports"].append({"unit_name": "Foreign_unit", "interface_digest": "0" * 32})
            with self.subTest(mutation=mutation), self.assertRaisesRegex(ValueError, "^" + diagnostic):
                validate_compilation_imports(wrong, self.interface, units)

    def test_coherent_omission_cannot_shrink_dependency_closure(self):
        support = self.supports()
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        units = compiled_unit_index(self.imported, support)
        wrong = copy.deepcopy(self.observed["compilation"])
        interface = copy.deepcopy(self.interface)
        for value in (wrong, interface):
            value["imports"] = [row for row in value["imports"] if row["unit_name"] != "CamlinternalFormatBasics"]
        with self.assertRaisesRegex(ValueError, "^COMPILATION_IMPORT_CLOSURE: .*CamlinternalFormatBasics$"):
            validate_compilation_imports(wrong, interface, units)


if __name__ == "__main__":
    unittest.main()
