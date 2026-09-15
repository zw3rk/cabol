"""Lightweight filesystem faults; these doubles make no compiler-evidence claim."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from source_oracle import (CapturedFile, CommandObservation, HERE, ROOT, PIN,
                           Observations, load_authority, retain_controls)


class EvidenceRetention(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.authority = load_authority(ROOT, PIN, HERE / "fixtures.json")

    def controls(self, root):
        scratch = root / "controls"
        scratch.mkdir()
        artifact = scratch / "unit.cmi"
        artifact.write_bytes(b"schema-only-output")
        command = CommandObservation(("test-double",), str(scratch), b"out", b"err", 0)
        return Observations(self.authority.authority_ref, scratch, b"[]", b"{}", b"[]",
                            (command,), (CapturedFile.capture(artifact),))

    def test_intermediate_and_receipt_write_failures_leave_no_published_evidence(self):
        original_write = Path.write_bytes
        for filename in ("unit.cmi", "receipt.json"):
            for after_write in (False, True):
                with self.subTest(file=filename, after_write=after_write), tempfile.TemporaryDirectory() as temporary:
                    root = Path(temporary)
                    observations = self.controls(root)
                    destination = root / "evidence"

                    def fail(path, data):
                        if path.name == filename:
                            if after_write:
                                original_write(path, data)
                            raise OSError("injected write or close failure")
                        return original_write(path, data)

                    with patch.object(Path, "write_bytes", fail), self.assertRaisesRegex(OSError, "injected"):
                        retain_controls(self.authority, observations, destination)
                    self.assertFalse(destination.exists())
                    self.assertEqual(list(root.glob(".evidence.staging-*")), [])
                    # Removing the fault must allow the same final destination.
                    retain_controls(self.authority, observations, destination)
                    self.assertEqual((destination / "files/unit.cmi").read_bytes(), b"schema-only-output")
                    self.assertEqual(json.loads((destination / "receipt.json").read_bytes())["stage"], 1)
                    self.assertEqual(list(root.glob(".evidence.staging-*")), [])

    def test_readback_rejects_a_silently_truncated_artifact(self):
        original_write = Path.write_bytes
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            observations = self.controls(root)
            destination = root / "evidence"
            def truncate(path, data):
                return original_write(path, data[:-1] if path.name == "unit.cmi" else data)
            with patch.object(Path, "write_bytes", truncate), self.assertRaisesRegex(ValueError, "EVIDENCE_BYTES_MISMATCH"):
                retain_controls(self.authority, observations, destination)
            self.assertFalse(destination.exists())
            self.assertEqual(list(root.glob(".evidence.staging-*")), [])
            retain_controls(self.authority, observations, destination)
            self.assertEqual((destination / "files/unit.cmi").read_bytes(), b"schema-only-output")

    def test_destination_created_during_staging_is_preserved(self):
        original_write = Path.write_bytes
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            observations = self.controls(root)
            destination = root / "evidence"

            def race(path, data):
                result = original_write(path, data)
                if path.name == "receipt.json":
                    destination.mkdir(exist_ok=True)
                    original_write(destination / "existing", b"preserve existing evidence")
                return result

            with patch.object(Path, "write_bytes", race), self.assertRaises(FileExistsError):
                retain_controls(self.authority, observations, destination)
            self.assertEqual(list(destination.iterdir()), [destination / "existing"])
            self.assertEqual((destination / "existing").read_bytes(), b"preserve existing evidence")
            self.assertEqual(list(root.glob(".evidence.staging-*")), [])

    def test_existing_empty_directory_or_dangling_symlink_is_not_replaced(self):
        for kind in ("directory", "symlink"):
            with self.subTest(kind=kind), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                observations = self.controls(root)
                destination = root / "evidence"
                if kind == "directory":
                    destination.mkdir()
                else:
                    destination.symlink_to(root / "absent-target", target_is_directory=True)
                with self.assertRaises(FileExistsError):
                    retain_controls(self.authority, observations, destination)
                if kind == "directory":
                    self.assertEqual(list(destination.iterdir()), [])
                else:
                    self.assertTrue(destination.is_symlink())
                    self.assertFalse((root / "absent-target").exists())
                self.assertEqual(list(root.glob(".evidence.staging-*")), [])


if __name__ == "__main__":
    unittest.main()
