"""Explicit compiler-only source observation preparation controls."""
from pathlib import Path
import tempfile
import unittest

from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from stage2_authority import PIN, load_source_authority


class SourceObservationControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-pinned-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.observations = prepare_source_controls(cls.authority, cls.scratch)

    def test_all_commands_and_raw_outputs_precede_any_candidate(self):
        observations = self.observations
        self.assertTrue(observations.unchanged())
        self.assertEqual(observations.authority_ref, self.authority.authority_ref)
        self.assertEqual(len(observations.imports), 7)
        self.assertTrue(observations.commands)
        self.assertTrue(all(command.returncode == 0 for command in observations.commands))
        self.assertFalse(any("dune" in Path(command.argv[0]).name for command in observations.commands))
        first = observations.fixture("scope")
        first["typed"].clear()
        self.assertTrue(observations.fixture("scope")["typed"])

    def test_later_output_change_is_detected_and_empty_scratch_is_required(self):
        output = self.scratch / "scope/scope_cases.cmt"
        before = output.read_bytes()
        try:
            output.write_bytes(before + b"tampered")
            self.assertFalse(self.observations.unchanged())
        finally:
            output.write_bytes(before)
        self.assertTrue(self.observations.unchanged())
        with self.assertRaisesRegex(ValueError, "FRESH_SCRATCH_REQUIRED"):
            prepare_source_controls(self.authority, self.scratch)


if __name__ == "__main__":
    unittest.main()
