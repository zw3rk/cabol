"""Regression checkpoint for the three independent 9b boundary defects."""
import tempfile
import unittest
from pathlib import Path

from checker_contract import Accepted, run_checker_contract
from schema import TABLES, strict_contract
from source_oracle import load_authority

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]


class BoundaryRegressions(unittest.TestCase):
    def test_unresolved_git_pin_is_not_authority(self):
        with self.assertRaises(ValueError):
            load_authority(ROOT, "not-a-git-commit", HERE / "fixtures.json")

    def test_host_identity_and_source_foreign_key_are_checked(self):
        candidate = {"schema": "host-evidence-h1-contract-v1",
                     "authority_ref": "a" * 64, "toolchain_ref": "b" * 64,
                     **{table: [] for table in TABLES}}
        candidate["hosts"] = [{"id": "c" * 64, "source_id": "d" * 64,
                               "kind": "implementation"}]
        with self.assertRaises(ValueError):
            strict_contract(candidate)

    def test_accepted_subject_is_part_of_the_protocol(self):
        # This old-shaped case reaches the unchecked 9b acceptance branch.
        cases = [{"positive": True, "candidate": {}, "selection": "direct"}]
        with self.assertRaises((AssertionError, TypeError, ValueError)):
            run_checker_contract(lambda *_: Accepted("wrong"), None, None, cases)


if __name__ == "__main__":
    unittest.main()
