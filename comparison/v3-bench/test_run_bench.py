#!/usr/bin/env python3
"""Focused regressions for run_bench.py's exit-status contract and the
Plutarch pin. No compiler builds, no pluc evaluation of real contracts:
cells are constructed directly, missing-tool paths use temp dirs, and the
two CLI cases use a fake pluc with an empty Plutarch prebuilt dir.

Run: python3 -m unittest test_run_bench -v   (from this directory)
"""

import json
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


class ExternalCompilerPinTest(unittest.TestCase):
    def test_aiken_refuses_wrong_or_unknown_version_when_selected(self):
        with mock.patch.object(run_bench.shutil, "which", return_value="/bin/aiken"):
            run_bench.verify_compilers({"aiken"}, {"aiken": "aiken v1.1.24+unknown"})
            for old in ("", "aiken v1.1.17+unknown", "aiken v1.1.240"):
                with self.subTest(version=old), self.assertRaisesRegex(ValueError, "Aiken"):
                    run_bench.verify_compilers({"aiken"}, {"aiken": old})
            run_bench.verify_compilers({"cabol"}, {"aiken": "aiken v1.1.17"})

    def test_pebble_requires_matching_cli_and_language_versions(self):
        with mock.patch.object(run_bench, "pebble_bin", return_value="/bin/pebble"):
            for cli, language in (("0.7.1", "0.7.1"), ("0.6.3", "0.7.1"), ("0.7.1", "0.6.3")):
                version = f"pebble-cli version:  {cli}\npebble language version: {language}"
                with self.subTest(cli=cli, language=language), mock.patch.object(
                        run_bench, "_probe_version", return_value=version):
                    env = {}
                    if cli == language:
                        run_bench.verify_compilers({"pebble"}, env)
                        self.assertEqual(env["pebble"], version)
                    else:
                        with self.assertRaisesRegex(ValueError, "pebble"):
                            run_bench.verify_compilers({"pebble"}, env)


class OptLevelTest(unittest.TestCase):
    FAMILY = ("cabol", "pascard", "adabasic", "karda", "cardalog")

    def test_family_keys_are_exactly_the_five_sibling_languages(self):
        self.assertEqual(run_bench.CABOL_FAMILY_KEYS, self.FAMILY)
        for key in self.FAMILY:
            self.assertIn(key, run_bench.LANG_BY_KEY)

    def test_default_argv_unchanged_no_opt_flag(self):
        for key in self.FAMILY:
            with self.subTest(lang=key):
                argv = run_bench.sibling_compile_argv(
                    "/bin/x", "src.in", "out.uplc")
                self.assertEqual(argv, ["/bin/x", "compile", "src.in", "-o", "out.uplc"])
                self.assertNotIn("-O", argv)
        self.assertEqual(run_bench.cabol_family_compile_command(None),
                         "<exe> compile SRC -o OUT.uplc")

    def test_explicit_levels_insert_opt_flag_for_all_family(self):
        for level in (1, 3):
            for key in self.FAMILY:
                with self.subTest(level=level, lang=key):
                    argv = run_bench.sibling_compile_argv(
                        "/bin/x", "src.in", "out.uplc", level)
                    self.assertEqual(
                        argv, ["/bin/x", "compile", "src.in",
                               "-O", str(level), "-o", "out.uplc"])
            self.assertEqual(run_bench.cabol_family_compile_command(level),
                             f"<exe> compile SRC -O{level} -o OUT.uplc")

    def test_other_levels_rejected(self):
        for bad in (0, 2, 4, -1):
            with self.subTest(level=bad):
                with self.assertRaises(ValueError):
                    run_bench.sibling_compile_argv("/bin/x", "s", "o", bad)
                with self.assertRaises(ValueError):
                    run_bench.validate_opt_level(bad)

    def _compile_with_fake_timed(self, opt_level):
        lang = run_bench.LANG_BY_KEY["cabol"]
        captured = []

        def fake_timed(argv, cwd, timeout=300):
            captured.append(list(argv))
            Path(argv[-1]).write_text("(program 1.0.0 (con unit (con unit)))\n")
            return run_bench._Proc(0, b"", b""), 0.01

        with tempfile.TemporaryDirectory() as td:
            out = Path(td)
            exe = out / "cabol"
            exe.write_text("")
            with mock.patch.object(run_bench, "sibling_exe", return_value=exe), \
                    mock.patch.object(run_bench, "timed", fake_timed):
                c = run_bench.compile_sibling(lang, "auction", out, 1, None,
                                              opt_level=opt_level)
            return c, captured, out

    def test_compile_sibling_passes_flag_and_records_command(self):
        for level in (1, 3):
            with self.subTest(level=level):
                c, captured, out = self._compile_with_fake_timed(level)
                self.assertEqual(c.status, "ok")
                self.assertEqual(len(captured), 1)
                argv = captured[0]
                self.assertEqual(argv[1], "compile")
                self.assertIn("-O", argv)
                self.assertEqual(argv[argv.index("-O") + 1], str(level))
                self.assertEqual(argv[-2:], ["-o", str(out / "cabol-auction.uplc")])
                self.assertEqual(c.compile_command, argv)

    def test_compile_sibling_default_records_nothing(self):
        c, captured, _out = self._compile_with_fake_timed(None)
        self.assertEqual(c.status, "ok")
        self.assertNotIn("-O", captured[0])
        self.assertFalse(hasattr(c, "compile_command"))

    def _fake_pluc(self, td):
        fake = Path(td) / "pluc"
        fake.write_text("#!/bin/sh\necho 'pluc-fake 0'\n")
        fake.chmod(0o755)
        return fake

    def test_env_info_metadata_only_when_selected(self):
        with tempfile.TemporaryDirectory() as td:
            fake = self._fake_pluc(td)
            default = run_bench.env_info(str(fake))
            self.assertNotIn("opt_level", default)
            self.assertNotIn("cabol_family_compile_command", default)
            for level in (1, 3):
                env = run_bench.env_info(str(fake), opt_level=level)
                self.assertEqual(env["opt_level"], level)
                self.assertEqual(env["opt_level_applies_to"], list(self.FAMILY))
                self.assertIn(f"-O{level}", env["cabol_family_compile_command"])
            with self.assertRaises(ValueError):
                run_bench.env_info(str(fake), opt_level=2)

    def _report_env(self, **extra):
        env = {
            "git_head": "deadbeef", "host": "test host",
            "pluc_version": "pluc-fake 0", "pluc_path": "/fake/pluc",
            "pluc_sha256": "0" * 64, "pluc_pinned_store": False,
            "aiken": "aiken-fake", "cpus": 1, "loadavg_start": [0.0, 0.0, 0.0],
            "loadavg_end": [0.0, 0.0, 0.0],
            "params": {"path": "/fake/protocol-parameters.json",
                       "sha256": "1" * 64, "txFeePerByte": "44",
                       "priceMemory": "0.0577", "priceSteps": "0.0000721"},
        }
        env.update(extra)
        return env

    def test_build_report_reflects_selection_and_default(self):
        c = run_bench.Cell("cabol", "auction", status="ok")
        c.flat_bytes, c.witness_bytes = 10, 12
        c.uplc_sha256 = "ab" * 32
        c.results = [{"name": "A1", "expected": "accept", "verdict": "accept",
                      "reject_kind": None, "cpu": 100, "memory": 50,
                      "diagnostic": "", "ok": True}]
        default = run_bench.build_report([c], self._report_env(), 1)
        self.assertIn("default `-O3` (`<exe> compile SRC -o OUT.uplc`)", default)
        self.assertNotIn("--opt-level", default)
        selected = run_bench.build_report(
            [c], self._report_env(opt_level=1), 1, opt_level=1)
        self.assertIn("explicitly selected `-O1`", selected)
        self.assertIn("`<exe> compile SRC -O1 -o OUT.uplc`", selected)
        self.assertIn("--opt-level 1", selected)
        via_env_only = run_bench.build_report([c], self._report_env(opt_level=3), 1)
        self.assertIn("explicitly selected `-O3`", via_env_only)


class CheckModeTest(unittest.TestCase):
    FAMILY = ("cabol", "pascard", "adabasic", "karda", "cardalog")
    FLAG = ("--unchecked=ledger-context,fault-guards,purpose,payload-shape,"
            "purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds")

    def test_unchecked_flag_names_all_nine_classes(self):
        self.assertEqual(run_bench.UNCHECKED_FLAG, self.FLAG)
        self.assertEqual(run_bench.UNCHECKED_CLASSES, (
            "ledger-context", "fault-guards", "purpose", "payload-shape",
            "purpose-tag", "scriptinfo-payload", "txinfo-arity",
            "txoutref-walk", "field-kinds"))

    def test_checked_argv_unchanged(self):
        for key in self.FAMILY:
            with self.subTest(lang=key):
                argv = run_bench.sibling_compile_argv(
                    "/bin/x", "src.in", "out.uplc", 3)
                self.assertEqual(
                    argv, ["/bin/x", "compile", "src.in", "-O", "3", "-o", "out.uplc"])
                self.assertFalse(any(a.startswith("--unchecked") for a in argv))
        self.assertEqual(run_bench.cabol_family_compile_command(3),
                         "<exe> compile SRC -O3 -o OUT.uplc")

    def test_unchecked_argv_for_all_family(self):
        for key in self.FAMILY:
            with self.subTest(lang=key):
                argv = run_bench.sibling_compile_argv(
                    "/bin/x", "src.in", "out.uplc", 3, check_mode="unchecked")
                self.assertIn(self.FLAG, argv)
                self.assertEqual(argv[-2:], ["-o", "out.uplc"])
        self.assertEqual(
            run_bench.cabol_family_compile_command(3, "unchecked"),
            f"<exe> compile SRC {self.FLAG} -O3 -o OUT.uplc")
        self.assertEqual(
            run_bench.cabol_family_compile_command(None, "unchecked"),
            f"<exe> compile SRC {self.FLAG} -o OUT.uplc")

    def test_bad_check_mode_rejected(self):
        for bad in ("all", "none", "", 3):
            with self.subTest(mode=bad):
                with self.assertRaises(ValueError):
                    run_bench.validate_check_mode(bad)
                with self.assertRaises(ValueError):
                    run_bench.sibling_compile_argv(
                        "/bin/x", "s", "o", 3, check_mode=bad)

    def _compile_with_fake_timed(self, check_mode):
        lang = run_bench.LANG_BY_KEY["cabol"]
        captured = []

        def fake_timed(argv, cwd, timeout=300):
            captured.append(list(argv))
            Path(argv[-1]).write_text("(program 1.0.0 (con unit (con unit)))\n")
            return run_bench._Proc(0, b"", b""), 0.01

        with tempfile.TemporaryDirectory() as td:
            out = Path(td)
            exe = out / "cabol"
            exe.write_text("")
            with mock.patch.object(run_bench, "sibling_exe", return_value=exe), \
                    mock.patch.object(run_bench, "timed", fake_timed):
                c = run_bench.compile_sibling(lang, "auction", out, 1, None,
                                              opt_level=3, check_mode=check_mode)
            return c, captured

    def test_compile_sibling_unchecked_records_command_and_mode(self):
        c, captured = self._compile_with_fake_timed("unchecked")
        self.assertEqual(c.status, "ok")
        self.assertIn(self.FLAG, captured[0])
        self.assertEqual(c.compile_command, captured[0])
        self.assertEqual(c.check_mode, "unchecked")

    def test_compile_sibling_checked_records_no_mode(self):
        c, captured = self._compile_with_fake_timed("checked")
        self.assertEqual(c.status, "ok")
        self.assertFalse(any(a.startswith("--unchecked") for a in captured[0]))
        self.assertFalse(hasattr(c, "check_mode"))

    def test_env_info_metadata_only_when_unchecked(self):
        with tempfile.TemporaryDirectory() as td:
            fake = Path(td) / "pluc"
            fake.write_text("#!/bin/sh\necho 'pluc-fake 0'\n")
            fake.chmod(0o755)
            default = run_bench.env_info(str(fake), opt_level=3)
            self.assertNotIn("check_mode", default)
            self.assertNotIn("--unchecked", default["cabol_family_compile_command"])
            env = run_bench.env_info(str(fake), opt_level=3, check_mode="unchecked")
            self.assertEqual(env["check_mode"], "unchecked")
            self.assertEqual(env["check_mode_applies_to"], list(self.FAMILY))
            self.assertEqual(env["unchecked_flag"], self.FLAG)
            self.assertIn(self.FLAG, env["cabol_family_compile_command"])
            with self.assertRaises(ValueError):
                run_bench.env_info(str(fake), opt_level=3, check_mode="all")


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

    def test_cli_opt_level_recorded_in_env_when_selected(self):
        with tempfile.TemporaryDirectory() as td:
            proc = self._run_cli(td, ["--opt-level", "1", "--allow-partial"])
            self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
            env = json.loads((Path(td) / "results.json").read_text())["env"]
            self.assertEqual(env["opt_level"], 1)
            self.assertEqual(env["opt_level_applies_to"],
                             ["cabol", "pascard", "adabasic", "karda", "cardalog"])
            self.assertIn("-O1", env["cabol_family_compile_command"])

    def test_cli_default_env_has_no_opt_level(self):
        with tempfile.TemporaryDirectory() as td:
            proc = self._run_cli(td, ["--allow-partial"])
            self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
            env = json.loads((Path(td) / "results.json").read_text())["env"]
            self.assertNotIn("opt_level", env)
            self.assertNotIn("cabol_family_compile_command", env)

    def test_cli_opt_level_rejects_other_values(self):
        for bad in ("0", "2"):
            with self.subTest(level=bad):
                proc = subprocess.run(
                    [sys.executable, str(HERE / "run_bench.py"),
                     "--opt-level", bad],
                    capture_output=True, text=True, timeout=60)
                self.assertEqual(proc.returncode, 2, proc.stdout + proc.stderr)
                self.assertIn("invalid choice", proc.stderr)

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
