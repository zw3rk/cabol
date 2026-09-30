#!/usr/bin/env python3
"""Official pinned-Nix tool identity + Make wiring (integration, nix-required).

WO-G2FIX Lane C (P2-1 corrective, 2026-09-30): this regression was the one
genuinely nix-dependent test in ``test_blaster_evidence_freshness.py`` — it
resolves the current flake's ``.#blaster-proof-tools`` output live via
``nix path-info`` — and moved here so the freshness suite is hermetic
(freeze §7: nix-requiring checks live under ``test-blaster-fast-integration``).

Invocation: ``make test-blaster-fast-integration`` realizes
``.#blaster-proof-tools`` once and then runs this script; running it without
the realized proof tools fails closed on the resolution itself.
"""
from __future__ import annotations

import functools
import sys
import unittest
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

import blaster_provenance


@functools.cache
def official_proof_tool() -> tuple[Path, dict]:
    root = blaster_provenance.current_official_proof_tools(SCRIPT_DIR.parent)
    return root, blaster_provenance.resolve_official_proof_tool(
        repo=SCRIPT_DIR.parent,
        proof_tools_root=root,
        lake_path=root / "bin/lake",
    )


class BlasterEvidenceFreshnessNixTests(unittest.TestCase):
    def test_official_nix_tool_identity_and_make_wiring_are_accepted(self) -> None:
        root, identity = official_proof_tool()
        self.assertEqual("nix-flake", identity["authority"])
        self.assertEqual(str(root), identity["proofToolsPath"])
        self.assertEqual(str(root / "bin/lake"), identity["lakePath"])
        blaster_provenance.verify_live_proof_tool(identity)
        makefile = (SCRIPT_DIR.parent / "Makefile").read_text(encoding="utf-8")
        self.assertIn(
            'BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake"',
            makefile,
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
