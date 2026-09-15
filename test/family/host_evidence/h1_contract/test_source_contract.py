"""Only the registered Stage 1 direct-use decision, not the source matrix."""
import json
import unittest

from checker_contract import Accepted, Rejected
from mutations import assert_one_fact_change, mutate_fact, relink
from schema import strict_contract
from source_oracle import check_source
from test_support import session


class SourceContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s = session()
        cls.subject = cls.s.authority.config()["subjects"][0]

    def check(self, certificate):
        return check_source(self.s.authority, self.s.observations, certificate, self.subject["subject_id"])

    def test_direct_reference_positive_and_one_fact_negative(self):
        subject, fact = self.subject["subject_id"], self.subject["fact_id"]
        self.assertEqual(self.check(self.s.positive), Accepted(subject, (fact,)))
        mutant = mutate_fact(self.s.positive, "S1-SOURCE-WRONG-TARGET")
        assert_one_fact_change(self.s.positive, mutant, "S1-SOURCE-WRONG-TARGET")
        self.assertEqual(self.check(mutant), Rejected("semantic", "WRONG_REFERENCE_TARGET", subject, fact))

    def test_observation_is_real_use_and_compiler_target(self):
        typed = json.loads(self.s.observations.typed)
        self.assertEqual(typed, {"name": "direct", "target": "direct", "token": [44, 50, False], "declaration": [4, 10, False], "environment": [
            {"name": "direct", "declaration": [4, 10, False]},
            {"name": "other", "declaration": [19, 24, False]}]})
        self.assertNotEqual(typed["token"], typed["declaration"])
        self.assertTrue(any("compiler_probe" in command.argv[0] and "typed" in command.argv for command in self.s.observations.commands))
        self.assertFalse(any("host_evidence_main" in arg for command in self.s.observations.commands for arg in command.argv))

    def test_selected_typed_environment_is_required_and_exact(self):
        from dataclasses import replace
        from identities import canonical
        subject, fact = self.subject["subject_id"], self.subject["fact_id"]
        for change in ("missing", "extra"):
            typed = json.loads(self.s.observations.typed)
            if change == "missing":
                del typed["environment"]
            else:
                typed["environment"].append({"name": "selected", "declaration": [33, 41, False]})
            observations = replace(self.s.observations, typed=canonical(typed))
            self.assertEqual(check_source(self.s.authority, observations, self.s.positive, subject),
                             Rejected("semantic", "SOURCE_CONTROL_MISMATCH", subject, fact))

    def test_unselected_declaration_is_authenticated(self):
        wire = self.s.positive.wire()
        row = next(row for row in wire["declarations"] if row["name"] == "other")
        row["name"] = "forged"
        row["origin"]["names"][0]["decoded_name"] = "forged"
        forged = strict_contract(relink(wire))
        result = self.check(forged)
        self.assertEqual((result.phase, result.code), ("semantic", "SOURCE_FACT_MISMATCH"))

    def test_coherent_in_bounds_unselected_node_span_is_authenticated(self):
        wire = self.s.positive.wire()
        wire["nodes"][5]["span"]["start_byte"] = 26
        forged = strict_contract(relink(wire))
        self.assertEqual(self.check(forged).code, "SOURCE_FACT_MISMATCH")

    def test_required_nonselected_declaration_cannot_be_deleted(self):
        wire = self.s.positive.wire()
        other = next(row for row in wire["declarations"] if row["name"] == "other")
        wire["declarations"].remove(other)
        next(row for row in wire["binding_groups"] if row["id"] == other["binding_group"])["declarations"] = []
        forged = strict_contract(relink(wire))
        self.assertEqual(self.check(forged).code, "SOURCE_FACT_MISMATCH")

    def test_one_fact_guard_rejects_an_extra_semantic_change(self):
        mutant = mutate_fact(self.s.positive, "S1-SOURCE-WRONG-TARGET")
        wire = mutant.wire()
        wire["references"][0]["result"]["proof"] = []
        with self.assertRaises(AssertionError):
            assert_one_fact_change(self.s.positive, strict_contract(wire), "S1-SOURCE-WRONG-TARGET")

    def test_unknown_selection_is_a_separate_rejection(self):
        self.assertEqual(check_source(self.s.authority, self.s.observations, self.s.positive, "0" * 64),
                         Rejected("selection", "UNREGISTERED_FIXTURE", "0" * 64, "0" * 64))


if __name__ == "__main__":
    unittest.main()
