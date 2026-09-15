#!/usr/bin/env python3
"""Milestone A red contract.

The suite exits non-zero until the Milestone B producer is present.  The
fixture compilation checks are independent and prove the controls are tiny
OCaml 5.3 sources rather than hand-written census data.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
FIXTURE = HERE / "syntax" / "complete_surface.ml"
CONTRACT = HERE.parents[2] / "scripts" / "host_evidence" / "contract.py"
sys.path.insert(0, str(CONTRACT.parent))
from contract import (SourceRef, Span, NodeRef, canonical, declaration_identity,
                      host_identity, strict_bundle)


class MilestoneA(unittest.TestCase):
    def test_fixture_is_compiler_controlled(self) -> None:
        ocamlc = shutil.which("ocamlc")
        self.assertIsNotNone(ocamlc, "OCaml 5.3 compiler is required")
        with tempfile.TemporaryDirectory() as out:
            result = subprocess.run([ocamlc, "-stop-after", "parsing", "-o",
                                     str(Path(out) / "fixture.cmo"), str(FIXTURE)],
                                    text=True, capture_output=True, timeout=10)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_schema_rejects_unknown_fields_and_duplicate_hosts(self) -> None:
        base = {"schema": "host-evidence-bundle-v1", "hosts": []}
        with self.assertRaisesRegex(ValueError, "unknown field"):
            strict_bundle({**base, "invented": True})
        host = {"schema": "host-evidence-v1", "source": {}, "host_id": "x",
                "nodes": [], "pattern_occurrences": [], "declarations": [],
                "applications": [], "obligations": []}
        with self.assertRaisesRegex(ValueError, "duplicate"):
            strict_bundle({"schema": base["schema"], "hosts": [host, host]})

    def test_domain_separation_uses_structural_path(self) -> None:
        src = SourceRef("fixture.ml", "100644", "oid", "a" * 64, 1)
        host = host_identity(src)
        a = NodeRef(host, (("field", "a"),), "Ppat_var", Span(0, 1, False))
        b = NodeRef(host, (("field", "b"),), "Ppat_var", Span(0, 1, False))
        self.assertNotEqual(declaration_identity(host, "value", a, "variable", (a,)),
                            declaration_identity(host, "value", b, "variable", (b,)))
        self.assertEqual(len(host), 64)
        self.assertEqual(hashlib.sha256(canonical({"b": 1, "a": 2})).hexdigest(),
                         hashlib.sha256(canonical({"a": 2, "b": 1})).hexdigest())

    def test_red_contract_reports_missing_records(self) -> None:
        expected = {"Pexp_apply", "Ppat_variant", "Ppat_alias", "Pexp_for"}
        producer = HERE.parents[2] / "scripts" / "host_evidence" / "host_evidence_main.exe"
        self.assertFalse(producer.exists(), "Milestone A must remain red before B")
        self.fail("RED contract: producer is absent; missing records: " + ", ".join(sorted(expected)))


if __name__ == "__main__":
    unittest.main()
