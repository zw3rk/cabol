#!/usr/bin/env python3
"""Focused regressions for run_bench.py's exit-status contract and the
Plutarch pin. No compiler builds, no pluc evaluation of real contracts:
cells are constructed directly, missing-tool paths use temp dirs, and the
two CLI cases use a fake pluc with an empty Plutarch prebuilt dir.

Run: python3 -m unittest test_run_bench -v   (from this directory)
"""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parents[1] / "scripts"))

import run_bench  # noqa: E402

PIN = "84f02d544c10d67084c8a0e304758ec8cfbc5dd7"


def cell(status="ok", results=None, note=""):
    c = run_bench.Cell("plutarch", "vesting", status=status, note=note)
    c.results = results if results is not None else [{"name": "v1", "ok": True}]
    return c


class ExitContractTest(unittest.TestCase):
    def test_strict_passes_complete_matching_cells(self):
        self.assertEqual(run_bench.exit_code([cell(), cell()]), 0)
        self.assertEqual(run_bench.cell_failures([cell()]), [])

    def test_strict_fails_on_missing_cells(self):
        for status in ("not-built", "missing-source", "compile-error",
                       "not-expressible", "measure-error"):
            with self.subTest(status=status):
                self.assertEqual(run_bench.exit_code([cell(status=status, results=[])]), 1)

    def test_strict_fails_on_wrong_verdict(self):
        bad = cell(results=[{"name": "v1", "ok": True}, {"name": "v2", "ok": False}])
        self.assertEqual(run_bench.exit_code([bad]), 1)
        self.assertIn("wrong verdicts", run_bench.cell_failures([bad])[0])

    def test_strict_fails_on_empty_denominator(self):
        self.assertEqual(run_bench.exit_code([cell(results=[])]), 1)

    def test_partial_tolerates_missing_but_not_wrong_verdicts(self):
        missing = cell(status="not-built", results=[])
        self.assertEqual(run_bench.exit_code([missing], allow_partial=True), 0)
        self.assertEqual(
            run_bench.exit_code([missing, cell(status="not-expressible", results=[])],
                                allow_partial=True), 0)
        bad = cell(results=[{"name": "v1", "ok": False}])
        self.assertEqual(run_bench.exit_code([bad], allow_partial=True), 1)
        self.assertEqual(
            run_bench.exit_code([cell(status="measure-error", results=[])],
                                allow_partial=True), 1)
        self.assertEqual(run_bench.exit_code([cell(results=[])], allow_partial=True), 1)


class MissingCompilerTest(unittest.TestCase):
    def test_compile_sibling_missing_exe_is_not_built_not_traceback(self):
        lang = run_bench.LANG_BY_KEY["cabol"]
        with tempfile.TemporaryDirectory() as td:
            out = Path(td)
            with mock.patch.object(run_bench, "sibling_exe",
                                   return_value=out / "nope.exe"):
                c = run_bench.compile_sibling(lang, "auction", out, 1, None)
            self.assertEqual(c.status, "not-built")
            self.assertIn("nope.exe", c.note)
            self.assertEqual(run_bench.exit_code([c]), 1)
            self.assertEqual(run_bench.exit_code([c], allow_partial=True), 0)

    def test_load_prebuilt_missing_uplc_is_not_built(self):
        with tempfile.TemporaryDirectory() as td:
            with mock.patch.dict(os.environ, {"PLUTARCH_OUT": td}):
                c = run_bench.load_prebuilt("plutarch", "vesting")
            self.assertEqual(c.status, "not-built")

    def test_timed_missing_tool_is_failed_proc(self):
        proc, _ = run_bench.timed(["definitely-not-a-real-tool-xyz"], HERE)
        self.assertNotEqual(proc.returncode, 0)
        self.assertIn(b"tool not found", proc.stderr)


class PlutarchPinTest(unittest.TestCase):
    # haskell.nix fixed-output hash of the fetched tree at PIN (see
    # contracts/plutarch/VENDOR.md): without a `--sha256:` line per stanza
    # the Nix shell plans via an eval-time fetchGit that restricted/pure
    # evaluation refuses.
    SRC_SHA256 = "07n97ji79rnxnjpbfq69q9hpff9k1b13d9gn4mgbpjghg8mza7gg"

    def test_cabal_project_pins_exact_rev_via_source_repository(self):
        text = (HERE / "contracts" / "plutarch" / "cabal.project").read_text()
        self.assertEqual(text.count(f"tag: {PIN}"), 3)
        self.assertIn("source-repository-package", text)
        self.assertNotIn("./vendor", text)
        self.assertNotIn("vendor/plutarch-plutus", text)

    def test_cabal_project_pins_source_repo_sha256_per_stanza(self):
        text = (HERE / "contracts" / "plutarch" / "cabal.project").read_text()
        self.assertEqual(text.count(f"--sha256: {self.SRC_SHA256}"), 3)
        build = (HERE / "contracts" / "plutarch" / "build.sh").read_text()
        self.assertIn(self.SRC_SHA256, build)
        vendor = (HERE / "contracts" / "plutarch" / "VENDOR.md").read_text()
        self.assertIn(self.SRC_SHA256, vendor)

    def test_vendor_md_documents_pin_and_mit_licence(self):
        text = (HERE / "contracts" / "plutarch" / "VENDOR.md").read_text()
        self.assertIn(PIN, text)
        self.assertIn("MIT", text)
        self.assertIn("plutarch-ledger-api", text)

    def test_build_sh_fails_closed_on_pin_and_needs_no_vendor(self):
        text = (HERE / "contracts" / "plutarch" / "build.sh").read_text()
        self.assertIn(PIN, text)
        self.assertNotIn("cp -R cabal.project plutarch-bench.cabal LICENSE.md src app vendor", text)


class CliTest(unittest.TestCase):
    """End-to-end negative CLI cases with a fake pluc and no prebuilt UPLC.
    Results go to a temp file via --results-json; saved results untouched."""

    def _run_cli(self, td, extra):
        fake_pluc = Path(td) / "pluc"
        fake_pluc.write_text("#!/bin/sh\necho 'pluc-fake 0'\n")
        fake_pluc.chmod(0o755)
        empty_out = Path(td) / "plutarch-out"
        empty_out.mkdir()
        env = dict(os.environ, PLUTARCH_OUT=str(empty_out))
        # Keep PATH minimal-ish but with python's deps intact; aiken absent is fine.
        cmd = [sys.executable, str(HERE / "run_bench.py"),
               "--lang", "plutarch", "--workload", "vesting", "--runs", "1",
               "--pluc", str(fake_pluc), "--allow-unpinned-pluc",
               "--out", str(Path(td) / "out"),
               "--results-json", str(Path(td) / "results.json")] + extra
        return subprocess.run(cmd, capture_output=True, text=True, timeout=120, env=env)

    def test_cli_strict_fails_on_missing_selected_cell(self):
        with tempfile.TemporaryDirectory() as td:
            proc = self._run_cli(td, [])
            self.assertEqual(proc.returncode, 1, proc.stdout + proc.stderr)
            self.assertIn("not-built", proc.stdout + proc.stderr)
            self.assertTrue((Path(td) / "results.json").is_file())

    def test_cli_allow_partial_tolerates_missing_cell(self):
        with tempfile.TemporaryDirectory() as td:
            proc = self._run_cli(td, ["--allow-partial"])
            self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
            self.assertIn("not-built", proc.stdout + proc.stderr)

    def test_cli_missing_pluc_is_setup_failure_2(self):
        with tempfile.TemporaryDirectory() as td:
            cmd = [sys.executable, str(HERE / "run_bench.py"),
                   "--lang", "plutarch", "--pluc", str(Path(td) / "no-pluc"),
                   "--allow-unpinned-pluc", "--out", str(Path(td) / "out"),
                   "--results-json", str(Path(td) / "results.json")]
            proc = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
            self.assertEqual(proc.returncode, 2, proc.stdout + proc.stderr)


if __name__ == "__main__":
    unittest.main()
