"""The complete finite pattern inventory belongs to the source certificate."""
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted
from source_certificate import make_source_certificate
from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from source_semantics import check_source_certificate, decision_fact_id
from stage2_authority import PIN, load_source_authority


PATTERN_FIXTURES = {"pattern_matrix", "pattern_additions", "pattern_unpack_use",
                    "pattern_scope_leaks", "pattern_blocker"}


class PatternCertificateControls(unittest.TestCase):
    def test_pattern_constructor_and_no_binder_decisions_are_explicit(self):
        from source_schema import CONSTRUCTORS
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        covered = set()
        for key in PATTERN_FIXTURES:
            fixture = authority.config()["fixtures"][key]
            facts = json.loads(authority.source(fixture["witness"]).data)
            if key == "pattern_blocker":
                covered.update(n["constructor"] for n in facts["parse"]["nodes"] if n["path"] in facts["blockers"])
                continue
            for pattern in facts["patterns"]:
                covered.add(pattern["constructor"])
                self.assertIn("pattern:" + pattern["owner"], facts["decisions"])
                if pattern["constructor"] in ("Ppat_any", "Ppat_constant", "Ppat_interval", "Ppat_type"):
                    self.assertEqual(pattern["occurrences"], [])
        self.assertEqual(covered, {name for name in CONSTRUCTORS if name.startswith("Ppat_")})

    def test_complete_pattern_authority_and_honest_certificates(self):
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        fixtures = authority.config()["fixtures"]
        self.assertEqual({key for key, row in fixtures.items() if row["mode"] in ("patterns", "pattern_blocker")},
                         PATTERN_FIXTURES)
        with tempfile.TemporaryDirectory(prefix="h1-pattern-certificate-") as tmp:
            observations = prepare_source_controls(authority, Path(tmp))
            self.assertEqual(len(observations.pattern_refusals), 1)
            refusal = observations.pattern_refusals[0]
            self.assertEqual(refusal.returncode, 2)
            self.assertIn(b'Variable "x" must occur on both sides of this "|" pattern', refusal.stderr)
            for key in sorted(PATTERN_FIXTURES):
                with self.subTest(fixture=key):
                    certificate = make_source_certificate(authority, observations, key)
                    fixture = fixtures[key]
                    source = authority.source(fixture["source"]).wire()["id"]
                    facts = json.loads(authority.source(fixture["witness"]).data)
                    expected = tuple(sorted(decision_fact_id(source, decision) for decision in facts["decisions"]))
                    self.assertEqual(check_source_certificate(authority, observations, certificate, source),
                                     Accepted(source, expected))


if __name__ == "__main__":
    unittest.main()
