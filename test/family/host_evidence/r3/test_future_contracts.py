"""Executable contracts for deferred Dune evidence.

These are deliberately expected failures until H2 records Dune ownership and
visibility.  The assertions name the exact fields required by that future
contract instead of accepting a generic context marker.
"""
from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
DUNE = ROOT / "test/family/host_evidence/dune"


def emit(relative: str) -> dict:
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "bundle.json"
        result = subprocess.run(
            [str(PRODUCER), "generate", str(ROOT), str(report), relative],
            capture_output=True, text=True, timeout=10)
        if result.returncode:
            raise AssertionError(result.stderr)
        import json
        return json.loads(report.read_text())['hosts'][0]


EXPECTED = {
    "test/family/host_evidence/dune/dir_collision_a/a.ml": {
        "owner": "collision_a", "wrapped": True, "visibility": "public",
        "flags": [], "generated": False, "installed_client": False,
    },
    "test/family/host_evidence/dune/dir_collision_b/b.ml": {
        "owner": "collision_b", "wrapped": False, "visibility": "public",
        "flags": [], "generated": False, "installed_client": False,
    },
    "test/family/host_evidence/dune/private.ml": {
        "owner": None, "wrapped": False,
        "visibility": {"exported": ["visible"], "hidden": ["hidden"]},
        "flags": [], "generated": False, "installed_client": False,
    },
    "test/family/host_evidence/dune/context/generated_input.ml": {
        "owner": None, "wrapped": False, "visibility": "public",
        "flags": [], "generated": True, "installed_client": False,
    },
    "test/family/host_evidence/dune/context/installed_client.ml": {
        "owner": None, "wrapped": False, "visibility": "public",
        "flags": [], "generated": False, "installed_client": True,
    },
}


class FutureDuneContracts(unittest.TestCase):
    @unittest.expectedFailure
    def test_exact_ownership_visibility_wrapper_flags_and_installed_client(self):
        for relative, expected in EXPECTED.items():
            with self.subTest(relative=relative):
                host = emit(relative)
                self.assertEqual(host.get("dune_context"), expected)


if __name__ == "__main__":
    unittest.main()
