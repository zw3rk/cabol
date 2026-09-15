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


class NegativePatternsFuture(unittest.TestCase):
    @unittest.expectedFailure
    def test_producer_reports_typing_refusal(self):
        with tempfile.TemporaryDirectory() as directory:
            result = subprocess.run(
                [str(PRODUCER), "generate", str(ROOT),
                 str(Path(directory) / "bundle.json"), RELATIVE],
                capture_output=True, text=True, timeout=10)
            self.assertNotEqual(result.returncode, 0)

    @unittest.expectedFailure
    def test_checker_reports_typing_refusal(self):
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "bundle.json"
            # Generate the control independently.  The checker call must not
            # depend on the producer accepting the negative source.
            generated = subprocess.run(
                [str(PRODUCER), "generate", str(ROOT), str(report), CONTROL],
                capture_output=True, text=True, timeout=10)
            self.assertEqual(generated.returncode, 0, generated.stderr)
            checked = subprocess.run(
                [str(PRODUCER), "check", str(ROOT), str(report), RELATIVE],
                capture_output=True, text=True, timeout=10)
            self.assertNotEqual(checked.returncode, 0)
            self.assertIn("typing", checked.stderr.lower())


if __name__ == "__main__":
    unittest.main()
