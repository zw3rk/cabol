"""Bounded package controls against manually authored source decisions."""
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted, Rejected
from source_oracle import HERE, ROOT
from stage2_authority import PIN, load_source_authority
from stage2_controls import compile_probe, observe_source, validate_reviewed_scope


class OrderedDefaultsControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-defaults-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)
        cls.observed = observe_source(cls.probe, HERE / "syntax/ordered_defaults.ml", cls.scratch)

    def test_all_defaults_body_and_after_environments_match_compiler(self):
        facts = json.loads((HERE / "stage2_defaults_decisions.json").read_bytes())
        validate_reviewed_scope(facts, self.observed)
        self.assertEqual(len(facts["references"]), 8)

    def test_default_cannot_select_its_own_new_parameter(self):
        facts = json.loads((HERE / "stage2_defaults_decisions.json").read_bytes())
        facts["references"][0][3] = "parameter_first"
        with self.assertRaisesRegex(ValueError, "REVIEWED_REFERENCE_TARGET: defaults.first"):
            validate_reviewed_scope(facts, self.observed)

    def test_pinned_certificate_and_shadowed_default_mutation(self):
        from source_controls import prepare_source_controls
        from source_certificate import make_source_certificate
        from source_semantics import check_source_certificate, decision_fact_id
        from source_mutations import mutate_source_fact, assert_source_one_fact
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        with tempfile.TemporaryDirectory(prefix="h1-stage2-defaults-pinned-") as tmp:
            observations = prepare_source_controls(authority, tmp)
            positive = make_source_certificate(authority, observations, "defaults")
            selection = authority.source("defaults").wire()["id"]
            decisions = json.loads(authority.source("defaults_decisions").data)["references"]
            expected = tuple(sorted(decision_fact_id(selection, row[0]) for row in decisions))
            self.assertEqual(check_source_certificate(authority, observations, positive, selection), Accepted(selection, expected))
            negative = mutate_source_fact(positive, "S2-DEFAULTS-SHADOWED-OUTER")
            assert_source_one_fact(positive, negative, "S2-DEFAULTS-SHADOWED-OUTER")
            self.assertEqual(check_source_certificate(authority, observations, negative, selection),
                Rejected("semantic", "WRONG_REFERENCE_TARGET", selection, decision_fact_id(selection, "defaults.second")))


class LetopControls(unittest.TestCase):
    def test_actual_operator_fields_and_simultaneous_rhs_environments(self):
        with tempfile.TemporaryDirectory(prefix="h1-stage2-letop-package-") as tmp:
            observed = observe_source(compile_probe(tmp), HERE / "syntax/letop_groups.ml", tmp)
            facts = json.loads((HERE / "stage2_letop_decisions.json").read_bytes())
            validate_reviewed_scope(facts, observed)
            self.assertEqual(len(facts["references"]), 10)
            self.assertEqual([r[6] for r in facts["references"] if r[5] == "binding_op"], ["operator", "operator"])
            facts["references"][5][3] = "inner_x"
            with self.assertRaisesRegex(ValueError, "REVIEWED_REFERENCE_TARGET: letop.rhs_x"):
                validate_reviewed_scope(facts, observed)

    def test_rhs_cannot_select_the_new_simultaneous_group(self):
        from source_controls import prepare_source_controls
        from source_certificate import make_source_certificate
        from source_semantics import check_source_certificate, decision_fact_id
        from source_mutations import mutate_source_fact, assert_source_one_fact
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        with tempfile.TemporaryDirectory(prefix="h1-stage2-letop-pinned-") as tmp:
            observations = prepare_source_controls(authority, tmp)
            positive = make_source_certificate(authority, observations, "letop")
            selection = authority.source("letop").wire()["id"]
            decisions = json.loads(authority.source("letop_decisions").data)["references"]
            expected = tuple(sorted(decision_fact_id(selection, row[0]) for row in decisions))
            self.assertEqual(check_source_certificate(authority, observations, positive, selection), Accepted(selection, expected))
            negative = mutate_source_fact(positive, "S2-LETOP-PREMATURE-BINDING")
            assert_source_one_fact(positive, negative, "S2-LETOP-PREMATURE-BINDING")
            self.assertEqual(check_source_certificate(authority, observations, negative, selection),
                Rejected("semantic", "WRONG_REFERENCE_TARGET", selection, decision_fact_id(selection, "letop.rhs_x")))


class CaseControls(unittest.TestCase):
    def test_match_try_and_function_case_environments_are_closed(self):
        with tempfile.TemporaryDirectory(prefix="h1-stage2-case-package-") as tmp:
            observed = observe_source(compile_probe(tmp), HERE / "syntax/case_groups.ml", tmp)
            facts = json.loads((HERE / "stage2_case_decisions.json").read_bytes())
            validate_reviewed_scope(facts, observed)
            self.assertEqual(len(facts["references"]), 14)
            facts["references"][3][3] = "match_first"
            with self.assertRaisesRegex(ValueError, "REVIEWED_REFERENCE_TARGET: cases.match_second"):
                validate_reviewed_scope(facts, observed)

    def test_sibling_case_binding_is_a_semantic_rejection(self):
        from source_controls import prepare_source_controls
        from source_certificate import make_source_certificate
        from source_semantics import check_source_certificate, decision_fact_id
        from source_mutations import mutate_source_fact, assert_source_one_fact
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        with tempfile.TemporaryDirectory(prefix="h1-stage2-case-pinned-") as tmp:
            observations = prepare_source_controls(authority, tmp)
            positive = make_source_certificate(authority, observations, "cases")
            selection = authority.source("cases").wire()["id"]
            decisions = json.loads(authority.source("case_decisions").data)["references"]
            self.assertEqual(check_source_certificate(authority, observations, positive, selection),
                             Accepted(selection, tuple(sorted(decision_fact_id(selection, row[0]) for row in decisions))))
            negative = mutate_source_fact(positive, "S2-CASE-SIBLING-BINDING")
            assert_source_one_fact(positive, negative, "S2-CASE-SIBLING-BINDING")
            self.assertEqual(check_source_certificate(authority, observations, negative, selection),
                Rejected("semantic", "WRONG_REFERENCE_TARGET", selection, decision_fact_id(selection, "cases.match_second")))


if __name__ == "__main__":
    unittest.main()
