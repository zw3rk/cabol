"""Actual supervisor/worker CLI with a subprocess-only publication test double.

The child uses --lightweight. Only its unittest loader is replaced, so the real
CLI parsing, destination forwarding, supervision and publication code all run.
No compiler, Dune control, semantic suite or expectation file is involved.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent


class CliEvidenceDestination(unittest.TestCase):
    def invoke(self, root, destination, *, expect_worker=True):
        self.assertNotIn("H1_CLI_BOUNDARY_CHILD", os.environ,
                         "CLI dependency stub did not load; refuse recursive probes")
        hooks = root / "hooks"
        hooks.mkdir()
        (hooks / "sitecustomize.py").write_text('''import json, os, sys, unittest
from pathlib import Path
from evidence_store import EvidenceFile, publish_bundle
root = Path(os.environ["H1_CLI_BOUNDARY_CHILD"])
kind = "worker" if "--_worker" in sys.argv else "supervisor"
(root / (kind + ".json")).write_text(json.dumps({"pid": os.getpid(), "ppid": os.getppid(), "argv": sys.argv}))
class PublicationProbe(unittest.TestCase):
    def runTest(self):
        destination = Path(os.environ["H1_STAGE1_EVIDENCE_DIR"])
        (root / "worker-destination").write_text(str(destination))
        publish_bundle(destination, {"receipt.json": EvidenceFile(b'{"kind":"cli-test-double"}\\n')})
unittest.defaultTestLoader.loadTestsFromNames = lambda *args, **kwargs: unittest.TestSuite([PublicationProbe()])
''')
        environment = os.environ.copy()
        environment["PYTHONPATH"] = os.pathsep.join((str(hooks), str(HERE)))
        environment["H1_CLI_BOUNDARY_CHILD"] = str(root)
        result = subprocess.run([sys.executable, "-B", str(HERE / "run.py"),
                                 "--lightweight", "--evidence-dir", str(destination)],
                                env=environment, cwd=root, capture_output=True, text=True, timeout=15)
        supervisor = json.loads((root / "supervisor.json").read_bytes())
        if not expect_worker:
            self.assertFalse((root / "worker.json").exists())
            return result, None
        worker = json.loads((root / "worker.json").read_bytes())
        self.assertNotEqual(worker["pid"], supervisor["pid"])
        self.assertEqual(worker["ppid"], supervisor["pid"])
        self.assertIn("--_worker", worker["argv"])
        self.assertNotIn("--_worker", supervisor["argv"])
        return result, (root / "worker-destination").read_text()

    def test_empty_dot_or_dotdot_final_components_are_rejected_before_worker(self):
        for value in ("", ".", "..", "new/.", "new/..", "new/"):
            with self.subTest(value=value), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary).resolve()
                result, _ = self.invoke(root, value, expect_worker=False)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertIn("final component", result.stderr)
                self.assertFalse(os.path.lexists(root / "new"))

    def test_new_ordinary_destination_publishes_through_the_cli(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary).resolve()
            destination = root / "new-evidence"
            result, received = self.invoke(root, destination)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual(received, str(destination))
            self.assertEqual(json.loads((destination / "receipt.json").read_bytes()), {"kind": "cli-test-double"})

    def test_dangling_final_symlink_is_refused_by_the_cli_worker(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary).resolve()
            destination, target = root / "evidence-link", root / "absent-target"
            destination.symlink_to(target, target_is_directory=True)
            result, received = self.invoke(root, destination)
            self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
            self.assertIn("FileExistsError", result.stderr)
            self.assertEqual(received, str(destination))
            self.assertTrue(destination.is_symlink())
            self.assertEqual(destination.readlink(), target)
            self.assertFalse(os.path.lexists(target))
            self.assertEqual(list(root.glob(".*.staging-*")), [])


if __name__ == "__main__":
    unittest.main()
