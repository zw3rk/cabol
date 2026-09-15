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
    def test_complete_pattern_authority_and_honest_certificates(self):
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        fixtures = authority.config()["fixtures"]
        self.assertEqual({key for key, row in fixtures.items() if row["mode"] in ("patterns", "pattern_blocker")},
                         PATTERN_FIXTURES)
        with tempfile.TemporaryDirectory(prefix="h1-pattern-certificate-") as tmp:
            observations = prepare_source_controls(authority, Path(tmp))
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
