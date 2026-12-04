"""Focused semantic pairs over pinned source authority and fresh compiler data."""
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted, Rejected
from source_certificate import make_source_certificate
from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from source_semantics import check_source_certificate, decision_fact_id
from stage2_authority import PIN, load_source_authority


class SourceSemanticControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-semantic-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.observations = prepare_source_controls(cls.authority, Path(cls.temporary.name))
        cls.positive = make_source_certificate(cls.authority, cls.observations, "scope")
        cls.selection = cls.authority.source("scope").wire()["id"]

    def test_honest_complete_scope_inventory_is_accepted(self):
        decisions = json.loads(self.authority.source("scope_decisions").data)["references"]
        self.assertEqual(check_source_certificate(self.authority, self.observations, self.positive, self.selection),
                         Accepted(self.selection, tuple(sorted(decision_fact_id(self.selection, row[0]) for row in decisions))))

    def test_shadowed_outer_target_is_a_semantic_rejection(self):
        from source_mutations import mutate_source_fact, assert_source_one_fact
        mutant = mutate_source_fact(self.positive, "S2-SCOPE-SHADOWED-OUTER")
        assert_source_one_fact(self.positive, mutant, "S2-SCOPE-SHADOWED-OUTER")
        self.assertEqual(check_source_certificate(self.authority, self.observations, mutant, self.selection),
            Rejected("semantic", "WRONG_REFERENCE_TARGET", self.selection, decision_fact_id(self.selection, "scope.within")))

    def test_environment_and_proof_mutations_keep_the_target(self):
        from source_mutations import mutate_source_fact, assert_source_one_fact
        for mutation, code in (("S2-SCOPE-EARLY-ENVIRONMENT", "WRONG_SCOPE_ENVIRONMENT"),
                               ("S2-SCOPE-WRONG-PROOF-EVENT", "WRONG_LOOKUP_PROOF")):
            mutant = mutate_source_fact(self.positive, mutation)
            assert_source_one_fact(self.positive, mutant, mutation)
            with self.subTest(mutation=mutation):
                self.assertEqual(check_source_certificate(self.authority, self.observations, mutant, self.selection),
                    Rejected("semantic", code, self.selection, decision_fact_id(self.selection, "scope.within")))

    def test_exact_unlocated_cmi_origin_is_accepted(self):
        wire = self.positive.wire()
        stdlib = [row for row in wire["imports"] if row["source_module_name"] == "Stdlib"]
        self.assertEqual(len(stdlib), 1)
        declarations = [row for row in wire["declarations"] if row["origin"]["kind"] == "imported_signature"
                        and row["origin"]["import_id"] == stdlib[0]["id"]
                        and row["origin"]["signature_path"] == [{"kind": "Element", "name": "signature", "index": 4}]]
        self.assertEqual(len(declarations), 1)
        self.assertEqual(declarations[0]["origin"]["descriptor"], {
            "namespace": "constructor", "name": "Exit", "compiler_identity": {"kind": "Unobserved"},
            "location": {"kind": "CompilerUnlocated", "source_name": "_none_",
                         "span": {"start_byte": -1, "end_byte": -1, "ghost": True}},
            "installed_source": {"kind": "NotAssociated"}})
        self.test_honest_complete_scope_inventory_is_accepted()

    def test_unproved_installed_source_association_is_semantically_rejected(self):
        from source_mutations import mutate_source_fact, assert_source_one_fact
        mutant = mutate_source_fact(self.positive, "S2-IMPORT-FABRICATED-SOURCE-ANCHOR")
        assert_source_one_fact(self.positive, mutant, "S2-IMPORT-FABRICATED-SOURCE-ANCHOR")
        self.assertEqual(check_source_certificate(self.authority, self.observations, mutant, self.selection),
            Rejected("semantic", "SOURCE_FACT_MISMATCH", self.selection, decision_fact_id(self.selection, "source_inventory")))

    def test_table_permutations_preserve_the_exact_verdict(self):
        from schema import strict_contract
        wire = self.positive.wire()
        for rows in wire.values():
            if type(rows) is list:
                rows.reverse()
        self.assertEqual(check_source_certificate(self.authority, self.observations, strict_contract(wire), self.selection),
                         check_source_certificate(self.authority, self.observations, self.positive, self.selection))

    def test_source_module_and_compiled_unit_names_remain_distinct(self):
        imported = [row for row in self.positive.wire()["imports"] if row["source_module_name"] == "Map"]
        self.assertEqual(len(imported), 1)
        self.assertEqual(imported[0]["compiled_unit_name"], "Stdlib__Map")
        from source_mutations import mutate_source_fact, assert_source_one_fact
        negative = mutate_source_fact(self.positive, "S2-IMPORT-CONFLATED-UNIT")
        assert_source_one_fact(self.positive, negative, "S2-IMPORT-CONFLATED-UNIT")
        self.assertEqual(check_source_certificate(self.authority, self.observations, negative, self.selection),
            Rejected("semantic", "SOURCE_FACT_MISMATCH", self.selection, decision_fact_id(self.selection, "source_inventory")))


if __name__ == "__main__":
    unittest.main()
