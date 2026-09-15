"""Independent executable contracts for deferred Dune evidence."""
from __future__ import annotations

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"


def emit(relative: str) -> dict:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        result = subprocess.run(
            [str(PRODUCER), "generate", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)
        if result.returncode:
            raise AssertionError(result.stderr)
        return json.loads(report.read_text())["hosts"][0]


class FutureDuneContracts(unittest.TestCase):
    @unittest.expectedFailure
    def test_ownership_collision_a(self):
        self.assertEqual(emit("test/family/host_evidence/dune/dir_collision_a/a.ml")
                         .get("dune_context"),
                         {"owner": "collision_a", "wrapped": True})

    @unittest.expectedFailure
    def test_private_interface_visibility(self):
        self.assertEqual(emit("test/family/host_evidence/dune/private.ml")
                         .get("dune_context"),
                         {"exported": ["visible"], "hidden": ["hidden"]})

    @unittest.expectedFailure
    def test_copy_origin_installed_client_source(self):
        self.assertEqual(emit("test/family/host_evidence/dune/installed_client.ml")
                         .get("dune_context"),
                         {"copy_origin": "test/family/host_evidence/dune/installed_client.ml",
                          "destination": "context/installed_client.ml"})

    @unittest.expectedFailure
    def test_generated_input_is_not_generated_output(self):
        self.assertEqual(emit("test/family/host_evidence/dune/context/generated_input.ml")
                         .get("dune_context"),
                         {"generated": False, "rule_output": "generated.ml"})

    @unittest.expectedFailure
    def test_nonempty_compiler_flags(self):
        self.assertEqual(emit("test/family/host_evidence/dune/flags/flags.ml")
                         .get("dune_context"),
                         {"flags": ["-w", "-27"]})

    @unittest.expectedFailure
    def test_installed_client_contract(self):
        self.assertEqual(emit("test/family/host_evidence/dune/installed_client.ml")
                         .get("dune_context"),
                         {"installed_client": True, "command": "ocamlc"})


if __name__ == "__main__":
    unittest.main()
