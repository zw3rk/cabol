"""Separate future producer and checker contracts for negative patterns."""
from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
RELATIVE = "test/family/host_evidence/syntax/negative_patterns.ml"
CONTROL = "test/family/host_evidence/syntax/applications_and_metadata.ml"
SCHEMA_CANDIDATE = Path(__file__).parents[1] / "syntax" / "negative_patterns.bundle.json"
REFUSAL = 'Variable "x" must occur on both sides of this "|" pattern'


class NegativePatternsFuture(unittest.TestCase):
    @unittest.expectedFailure
    def test_producer_reports_typing_refusal(self):
        with tempfile.TemporaryDirectory() as directory:
            result = subprocess.run(
                [str(PRODUCER), "generate", str(ROOT),
                 str(Path(directory) / "bundle.json"), RELATIVE],
                capture_output=True, text=True, timeout=10)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(REFUSAL, result.stderr)

    @unittest.expectedFailure
    def test_checker_reports_typing_refusal(self):
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "bundle.json"
            report.write_bytes(SCHEMA_CANDIDATE.read_bytes())
            checked = subprocess.run(
                [str(PRODUCER), "check", str(ROOT), str(report), RELATIVE],
                capture_output=True, text=True, timeout=10)
            self.assertNotEqual(checked.returncode, 0)
            self.assertIn(REFUSAL, checked.stderr)


    def test_positive_control_is_independently_checkable(self):
        with tempfile.TemporaryDirectory() as directory:
            control = Path(directory) / "control.json"
            generated = subprocess.run(
                [str(PRODUCER), "generate", str(ROOT), str(control), CONTROL],
                capture_output=True, text=True, timeout=10)
            self.assertEqual(generated.returncode, 0, generated.stderr)
            checked = subprocess.run(
                [str(PRODUCER), "check", str(ROOT), str(control), CONTROL],
                capture_output=True, text=True, timeout=10)
            self.assertEqual(checked.returncode, 0, checked.stderr)


if __name__ == "__main__":
    unittest.main()
