#!/usr/bin/env python3
"""Regression tests for conditional CABOL residual equation lemmas."""

from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parent.parent
PATCHER = REPO_ROOT / "scripts" / "patch_blaster_residual_eq_lemmas.py"
FRAGMENT = REPO_ROOT / "scripts" / "cabol_residual_eq_lemmas.lean.fragment"
RELATIVE_PREPROCESS = Path("PlutusCore/PlutusCore/UPLC/PreProcess.lean")
DEFINITION = "@[irreducible] def cabolContinueValue"
LEMMA = "theorem cabolContinueValue_eq"


class ResidualEquationLemmaPatchTest(unittest.TestCase):
    def make_packages(self, body: str) -> tuple[Path, tempfile.TemporaryDirectory[str]]:
        scratch = tempfile.TemporaryDirectory()
        packages = Path(scratch.name)
        preprocess = packages / RELATIVE_PREPROCESS
        preprocess.parent.mkdir(parents=True)
        preprocess.write_text(body, encoding="utf-8")
        return packages, scratch

    def run_patcher(self, packages: Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["python3", str(PATCHER), str(packages)],
            check=True,
            capture_output=True,
            text=True,
        )

    def test_skips_lemmas_when_residual_definitions_are_absent(self) -> None:
        packages, scratch = self.make_packages(
            "namespace PlutusCore.UPLC.PreProcess\n"
            "end PlutusCore.UPLC.PreProcess\n"
        )
        self.addCleanup(scratch.cleanup)

        result = self.run_patcher(packages)
        text = (packages / RELATIVE_PREPROCESS).read_text(encoding="utf-8")

        self.assertIn("skip", result.stdout)
        self.assertNotIn(LEMMA, text)

    def test_repairs_orphan_lemmas_when_definitions_are_absent(self) -> None:
        fragment = FRAGMENT.read_text(encoding="utf-8").replace(
            "namespace PlutusCore.UPLC.PreProcess\n", ""
        ).replace("end PlutusCore.UPLC.PreProcess\n", "")
        packages, scratch = self.make_packages(
            "namespace PlutusCore.UPLC.PreProcess\n"
            + fragment
            + "\nend PlutusCore.UPLC.PreProcess\n"
        )
        self.addCleanup(scratch.cleanup)

        result = self.run_patcher(packages)
        text = (packages / RELATIVE_PREPROCESS).read_text(encoding="utf-8")

        self.assertIn("removed orphan", result.stdout)
        self.assertNotIn(LEMMA, text)

    def test_appends_once_when_residual_definitions_exist(self) -> None:
        packages, scratch = self.make_packages(
            "namespace PlutusCore.UPLC.PreProcess\n"
            f"{DEFINITION} (remaining : Nat) := remaining\n"
            "end PlutusCore.UPLC.PreProcess\n"
        )
        self.addCleanup(scratch.cleanup)

        self.run_patcher(packages)
        self.run_patcher(packages)
        text = (packages / RELATIVE_PREPROCESS).read_text(encoding="utf-8")

        self.assertEqual(text.count(LEMMA), 1)


if __name__ == "__main__":
    unittest.main()
