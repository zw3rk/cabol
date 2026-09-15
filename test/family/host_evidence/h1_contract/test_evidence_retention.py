"""Lightweight filesystem faults; these doubles make no compiler-evidence claim."""
import json
import os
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
                    self.assertFalse(os.path.lexists(destination))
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
            self.assertFalse(os.path.lexists(destination))
            self.assertEqual(list(root.glob(".evidence.staging-*")), [])
            retain_controls(self.authority, observations, destination)
            self.assertEqual((destination / "files/unit.cmi").read_bytes(), b"schema-only-output")

    def test_destination_created_during_staging_is_preserved(self):
        original_write = Path.write_bytes
        for kind in ("empty-directory", "directory", "symlink"):
            with self.subTest(kind=kind), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                observations = self.controls(root)
                destination = root / "evidence"
                prior = root / "prior"
                prior.mkdir()
                (prior / "existing").write_bytes(b"preserve existing evidence")

                def race(path, data):
                    result = original_write(path, data)
                    if path.name == "receipt.json":
                        if kind == "symlink":
                            destination.symlink_to(prior, target_is_directory=True)
                        else:
                            destination.mkdir()
                            if kind == "directory":
                                original_write(destination / "existing", b"preserve existing evidence")
                    return result

                with patch.object(Path, "write_bytes", race), self.assertRaises(FileExistsError):
                    retain_controls(self.authority, observations, destination)
                if kind == "empty-directory":
                    self.assertEqual(list(destination.iterdir()), [])
                else:
                    self.assertEqual(list(destination.iterdir()), [destination / "existing"])
                    self.assertEqual((destination / "existing").read_bytes(), b"preserve existing evidence")
                self.assertEqual(destination.is_symlink(), kind == "symlink")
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

    def test_native_boundary_preserves_errno_and_has_no_unsafe_fallback(self):
        import ctypes
        import errno
        import os
        from types import SimpleNamespace
        import evidence_store
        for platform, symbol, at_fdcwd, flags in (("darwin", "renameatx_np", -2, 4),
                                                 ("linux", "renameat2", -100, 1)):
            calls = []
            class NativeRefusal:
                def __call__(self, *args):
                    calls.append(args)
                    ctypes.set_errno(errno.EEXIST)
                    return -1
            native = NativeRefusal()
            library = SimpleNamespace(**{symbol: native})
            with self.subTest(platform=platform), patch.object(evidence_store.sys, "platform", platform), patch.object(evidence_store.ctypes, "CDLL", return_value=library), self.assertRaises(FileExistsError):
                evidence_store.rename_directory_exclusively(Path("stage"), Path("final"))
            self.assertEqual(calls, [(at_fdcwd, os.fsencode("stage"), at_fdcwd, os.fsencode("final"), flags)])
            self.assertEqual(native.argtypes, [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint])
            self.assertIs(native.restype, ctypes.c_int)
        with patch.object(evidence_store.sys, "platform", "unsupported"), self.assertRaises(OSError) as error:
            evidence_store.rename_directory_exclusively(Path("stage"), Path("final"))
        self.assertEqual(error.exception.errno, errno.ENOTSUP)
        with patch.object(evidence_store.sys, "platform", "linux"), patch.object(evidence_store.ctypes, "CDLL", return_value=SimpleNamespace()), self.assertRaises(OSError) as error:
            evidence_store.rename_directory_exclusively(Path("stage"), Path("final"))
        self.assertEqual(error.exception.errno, errno.ENOTSUP)


if __name__ == "__main__":
    unittest.main()
