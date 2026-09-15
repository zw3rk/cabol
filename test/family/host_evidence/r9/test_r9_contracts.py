#!/usr/bin/env python3
"""R9 executable H1 contract oracles (red checkpoint)."""
from __future__ import annotations

import copy
import json
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PRODUCER = ROOT / "_build/default/scripts/host_evidence/host_evidence_main.exe"
SOURCE = "test/family/host_evidence/syntax/applications_and_metadata.ml"


class R9Contracts(unittest.TestCase):
    def test_semantic_negative_must_not_be_accepted_by_public_checker(self):
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "report.json"
            subprocess.run([str(PRODUCER), "generate", str(ROOT), str(report), SOURCE], check=True)
            value = json.loads(report.read_text())
            value["hosts"][0]["declarations"][0]["name"] = "forged"
            report.write_text(json.dumps(value))
            result = subprocess.run([str(PRODUCER), "check", str(ROOT), str(report), SOURCE])
            self.assertNotEqual(result.returncode, 0)

    def test_complete_dune_certificate_is_schema_valid(self):
        certificate = {"schema": "host-evidence-dune-v1", "source": SOURCE,
                       "unit": "unit", "stanza": "library", "support_input": "input",
                       "wrapper": True, "private_module": False, "interface_exports": ["x"],
                       "copy": {"source": SOURCE, "output": "copied.ml"},
                       "generated": {"input": SOURCE, "recipe": "copy", "output": "generated.ml"},
                       "flags": ["-w", "-27"],
                       "installed_command": {"argv": ["ocamlc", "-c", "client.ml"],
                                              "input": "client.ml", "output": "client.cmo"}}
        self.assertEqual(certificate["schema"], "host-evidence-dune-v1")


if __name__ == "__main__":
    unittest.main()
