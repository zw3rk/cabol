"""Compiler predefined identities cannot be inferred from names or tags."""
import json
from pathlib import Path
import tempfile
import unittest

from source_oracle import HERE
from stage2_controls import OCAMLC, command, compile_probe, observe_source


class PredefinedControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-predef-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_complete_catalogue_and_precise_locations(self):
        catalogue = json.loads(command([self.probe, "predefined"], self.scratch))
        self.assertEqual(len(catalogue), 39)
        self.assertEqual(sorted(row["descriptor"]["kind"] for row in catalogue),
                         ["Constructor"] * 7 + ["Exception"] * 13 + ["Type"] * 19)
        self.assertEqual(len({(r["key"]["namespace"], r["key"]["name"]) for r in catalogue}), 39)
        for row in catalogue:
            self.assertTrue(row["ident"]["is_predef"])
            self.assertEqual(row["uid"], {"kind": "Predef", "name": row["key"]["name"]})
            self.assertEqual(row["location"], {"source": "_none_", "span": [-1, -1, True]})

    def test_typed_identity_survives_type_directed_shadowing(self):
        observed = observe_source(self.probe, HERE / "syntax/predefined_controls.ml", self.scratch)
        some = [r for r in observed["typed"] if r["constructor"] == "Tpat_construct" and r["name"] == "Some"]
        self.assertEqual([r["identity"]["uid"]["kind"] for r in some], ["Predef", "Item", "Predef"])
        self.assertEqual([r["identity"]["predefined_key"] for r in some],
                         [{"namespace": "constructor", "name": "Some"}, None,
                          {"namespace": "constructor", "name": "Some"}])
        raised, = [r for r in observed["typed"] if r["constructor"] == "Tpat_construct" and r["name"] == "Raised"]
        self.assertEqual(raised["identity"]["uid"]["kind"], "Item")
        self.assertIsNone(raised["identity"]["predefined_key"])

    def test_imported_list_constructor_is_not_the_bare_predefined_constructor(self):
        observed = observe_source(self.probe, HERE.parent / "syntax/pattern_matrix.ml", self.scratch)
        use, = [r for r in observed["typed"] if r["constructor"] == "Tpat_construct" and r["token"] == [1084,1086,False]]
        self.assertEqual(use["identity"]["uid"], {"kind": "Item", "unit": "Stdlib__List", "index": 2, "from": "interface"})
        self.assertIsNone(use["identity"]["predefined_key"])
        self.assertEqual(use["identity"]["parent_uid"], {"kind": "Item", "unit": "Stdlib__List", "index": 0, "from": "interface"})
        self.assertEqual(use["declaration"], {"source": "list.mli", "span": [1965,1987,False]})
        raw = json.loads(command([self.probe, "imports", OCAMLC.parent.parent / "lib/ocaml/stdlib__List.cmi"], self.scratch))
        descriptor, = [r for r in raw["descriptors"] if r["path"] == "signature/0/constructor/1"]
        self.assertEqual(descriptor["identity"]["uid"], use["identity"]["uid"])
        self.assertEqual(descriptor["identity"]["parent_uid"], use["identity"]["parent_uid"])

    def test_predefined_compiles_without_standard_library_or_imports(self):
        source = self.scratch / "no_stdlib.ml"
        source.write_text("let f (x : int option) = match x with Some n -> n | None -> 0\n")
        command([OCAMLC, "-nopervasives", "-nostdlib", "-bin-annot", "-c", source.name], self.scratch)
        for operation, suffix in (("imports", ".cmi"), ("compilation", ".cmt")):
            raw = json.loads(command([self.probe, operation, source.with_suffix(suffix)], self.scratch))
            self.assertEqual([row["unit_name"] for row in raw["imports"]], ["No_stdlib"])
        typed = json.loads(command([self.probe, "typed", source.with_suffix(".cmt")], self.scratch))
        for row in typed:
            if row["namespace"] in ("type", "constructor"):
                self.assertEqual(row["identity"]["uid"]["kind"], "Predef")

    def test_effect_extensions_are_not_labelled_exception_types(self):
        observed = observe_source(self.probe, HERE.parent / "syntax/pattern_matrix.ml", self.scratch)
        effect, = [r for r in observed["typed"] if r["constructor"] == "Tpat_construct" and r["name"] == "Read"]
        self.assertEqual(effect["identity"]["descriptor"]["kind"], "ExtensionConstructor")
        self.assertIsNone(effect["identity"]["predefined_key"])


if __name__ == "__main__":
    unittest.main()
