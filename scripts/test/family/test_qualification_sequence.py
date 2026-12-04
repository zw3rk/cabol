#!/usr/bin/env python3
"""Pure checks for sequencing frozen policy bytes; no accepted facts."""
import copy
import unittest
import run_qualification_candidate as runner


class SequenceTests(unittest.TestCase):
    def test_only_downstream_observation_binding_may_change(self):
        frozen = {"schema": "neutral-preview-fixture", "status": "UNACCEPTED",
                  "files": [{"path": "neutral.SPEC", "bytes": 3, "sha256": "a" * 64}],
                  "r3_sha256": "b" * 64, "proposed_rows": [], "observations_sha256": "c" * 64}
        bound = dict(frozen, observations_sha256="d" * 64)
        runner.validate_preview_binding(frozen, bound)
        for key in ("files", "r3_sha256", "proposed_rows", "status", "schema"):
            changed = copy.deepcopy(bound)
            changed[key] = "changed"
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, "frozen proposed"):
                runner.validate_preview_binding(frozen, changed)
        with self.assertRaisesRegex(ValueError, "field sets"):
            runner.validate_preview_binding(frozen, dict(bound, unknown=True))

    def test_complete_d123_suite_keeps_one_owner(self):
        source = (runner.law.ROOT / "test/family/test_live_d123_composition.ml").read_text()
        self.assertEqual(1, source.count("Qualification_producer.from_environment"))
        self.assertIn('"all forty profiles two generations"', source)
        code = runner.Path(runner.__file__).read_text()
        self.assertNotIn('"-only-test"', code)
        self.assertIn('[exporter, "-runner", "sequential"], root, 1800)', code)


if __name__ == "__main__":
    unittest.main()
