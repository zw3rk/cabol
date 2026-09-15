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


if __name__ == "__main__":
    unittest.main()
