"""Bounded source/mock controls for scripts/test/midnight_family_installed.py.

These reports never qualify an installed gate: every CLI here is a disposable
mock executable under a temp dir, and every report lands in a temp dir. Each
test calls the real driver entry points (import driver, parse_args/main, run)
with real subprocess invocations in owned process groups.

Run cleanenv from the workspace root:
  env -i PATH="$PATH" python3 -m unittest discover \
    -s test/midnight_family/installed_driver -p 'test_*.py'
"""
import hashlib
import importlib.util
import json
import os
import signal
import stat
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import patch

TEST_DIR = Path(__file__).resolve().parent
ROOT = TEST_DIR.parents[2]
SPEC = importlib.util.spec_from_file_location(
    "midnight_family_installed",
    ROOT / "scripts/test/midnight_family_installed.py")
driver = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(driver)

MOCK = """#!/usr/bin/env python3
import json, os, sys, time
from pathlib import Path
here = Path(__file__).resolve()
with (here.parent / (here.name + ".argv.log")).open("a") as fh:
    fh.write(json.dumps(sys.argv[1:]) + "\\n")
(here.parent / (here.name + ".pid")).write_text(str(os.getpid()))
leaked = [k for k in os.environ if k.startswith("CABOL_") or "SECRET" in k
          or "TOKEN" in k or "PASSWORD" in k or k.startswith("AWS_")]
if "PATH" not in os.environ or leaked:
    (here.parent / (here.name + ".env.violation")).write_text(
        json.dumps({"keys": sorted(os.environ.keys()), "leaked": leaked}))
    sys.exit(42)
fault_file = here.parent / (here.name + ".fault")
fault = fault_file.read_text().strip() if fault_file.exists() else ""
if sys.argv[1] == "--help":
    if fault == "help-nonzero":
        sys.exit(1)
    if fault == "slow-help":
        time.sleep(30)
    if fault == "help-empty":
        sys.exit(0)
    print("mock-cli help 0.0.0-mock")
    sys.exit(0)
if sys.argv[1] == "version":
    if fault == "version-nonzero":
        sys.exit(1)
    if fault == "slow-version":
        time.sleep(30)
    print("mock-cli 0.0.0-mock")
    sys.exit(0)
if fault == "check-nonzero":
    print(json.dumps({"format": "cabol-source-check", "version": 1,
                      "ok": False,
                      "error": {"code": "MIDNIGHT-PRODUCT-INPUT"}}))
    sys.exit(3)
if fault == "check-timeout":
    time.sleep(30)
if fault == "wrong-target":
    print(json.dumps({"sourceChecked": True, "target": "CARDANO-UPLC-V3",
                      "proofVerified": "not-requested"}))
    sys.exit(0)
if fault == "unchecked":
    print(json.dumps({"sourceChecked": False,
                      "target": "MIDNIGHT-ZKIR-V1",
                      "proofVerified": "not-requested"}))
    sys.exit(0)
if fault == "unparseable":
    print("not json")
    sys.exit(0)
if fault == "truthy-string":
    print(json.dumps({"sourceChecked": "yes",
                      "target": "MIDNIGHT-ZKIR-V1",
                      "proofVerified": "not-requested"}))
    sys.exit(0)
if fault == "truthy-one":
    print(json.dumps({"sourceChecked": 1, "target": "MIDNIGHT-ZKIR-V1",
                      "proofVerified": "not-requested"}))
    sys.exit(0)
if fault == "nonzero-list":
    print(json.dumps([1, 2]))
    sys.exit(3)
if fault == "nonzero-scalar":
    print(json.dumps(5))
    sys.exit(3)
if fault == "nonzero-error-string":
    print(json.dumps({"error": "boom"}))
    sys.exit(3)
if fault == "nonzero-error-list":
    print(json.dumps({"error": ["x"]}))
    sys.exit(3)
print(json.dumps({"sourceChecked": True, "target": "MIDNIGHT-ZKIR-V1",
                  "proofVerified": "not-requested"}))
sys.exit(0)
"""

NAMES = ["cabol", "adabasic", "pascard", "karda", "cardalog"]


def write_mock(bin_dir, name, fault=""):
    cli = bin_dir / name
    cli.write_text(MOCK)
    cli.chmod(cli.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    if fault:
        (bin_dir / (name + ".fault")).write_text(fault)
    return cli


def make_roots(place, faults=None, missing=()):
    faults = faults or {}
    install = place / "install"
    bin_dir = install / "bin"
    bin_dir.mkdir(parents=True)
    for name in NAMES:
        if name in missing:
            continue
        write_mock(bin_dir, name, faults.get(name, ""))
    runtime = place / "runtime"
    share = runtime / "share/cabol/midnight"
    share.mkdir(parents=True)
    (share / "node").write_text("mock-node")
    (share / "runner.mjs").write_text("// mock runner")
    (runtime / "bin").mkdir(parents=True)
    (runtime / "bin/cabol-midnight-runtime").write_text("mock-runtime")
    return install, runtime


def argv_logs(bin_dir):
    lines = []
    for name in NAMES:
        log = bin_dir / (name + ".argv.log")
        if log.exists():
            lines.extend(json.loads(line) for line in log.read_text().splitlines())
    return lines


def assert_no_invocations(test_case, bin_dir):
    test_case.assertEqual(argv_logs(bin_dir), [])


def wait_dead(pid, seconds=5):
    deadline = time.monotonic() + seconds
    while True:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            return True
        if time.monotonic() >= deadline:
            return False
        time.sleep(0.01)


class PassTests(unittest.TestCase):
    def test_pass_reports_actual_hashes_and_clean_readonly_argv(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-pass-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place)
            report_path = place / "report.json"
            with patch.dict(os.environ, {"CABOL_MIDNIGHT_INJECTED": "must-not-leak",
                                         "SECRET_TOKEN": "must-not-leak"}):
                code = driver.main(["--install-root", str(install),
                                    "--runtime-root", str(runtime),
                                    "--report", str(report_path),
                                    "--timeout", "10"])
            self.assertEqual(code, 0)
            report = json.loads(report_path.read_text())
            self.assertEqual(report["version"], 4)
            self.assertEqual(len(report["languages"]), 5)
            for row in report["languages"]:
                self.assertEqual(row["status"], "pass")
                self.assertEqual(row["checkReturncode"], 0)
                if row["frontend"] == "cabol":
                    self.assertEqual(row["probeKind"], "help")
                    self.assertEqual(row["helpReturncode"], 0)
                    self.assertTrue(row["helpLine"])
                    self.assertNotIn("versionReturncode", row)
                    self.assertNotIn("versionLine", row)
                else:
                    self.assertEqual(row["probeKind"], "version")
                    self.assertEqual(row["versionReturncode"], 0)
                    self.assertTrue(row["versionLine"])
                    self.assertNotIn("helpReturncode", row)
                    self.assertNotIn("helpLine", row)
                cli = Path(row["cli"])
                self.assertEqual(row["cliSha256"],
                                 hashlib.sha256(cli.read_bytes()).hexdigest())
                source = ROOT / row["source"]
                self.assertEqual(row["sourceSha256"],
                                 hashlib.sha256(source.read_bytes()).hexdigest())
            for argv in argv_logs(install / "bin"):
                self.assertTrue(argv == ["version"] or argv == ["--help"] or
                                (len(argv) == 3 and argv[0] == "check" and
                                 argv[2] == "--json"), argv)
                for token in argv:
                    self.assertFalse(token.startswith("--prove"), token)
                    self.assertFalse(token.startswith("--profile"), token)
                    self.assertFalse(token.startswith("--state-dir"), token)
                    self.assertFalse(token.startswith("--server"), token)
            self.assertEqual(list((install / "bin").glob("*.env.violation")), [])
            self.assertEqual(report["limits"]["proof"], "not-requested")
            self.assertEqual(report["mapCases"]["status"], "not-requested")


class MissingCliTests(unittest.TestCase):
    def test_missing_cli_recorded_without_invocation(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-missing-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place, missing=("cardalog",))
            report_path = place / "report.json"
            code = driver.main(["--install-root", str(install),
                                "--runtime-root", str(runtime),
                                "--report", str(report_path),
                                "--timeout", "10"])
            self.assertEqual(code, 1)
            report = json.loads(report_path.read_text())
            row = next(r for r in report["languages"] if r["frontend"] == "cardalog")
            self.assertEqual(row["status"], "missing-cli")
            self.assertIsNone(row["cliSha256"])
            self.assertFalse((install / "bin/cardalog.argv.log").exists())


class VersionTests(unittest.TestCase):
    def test_version_nonzero_is_version_failed(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-version-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place, faults={"karda": "version-nonzero"})
            report_path = place / "report.json"
            code = driver.main(["--install-root", str(install),
                                "--runtime-root", str(runtime),
                                "--report", str(report_path),
                                "--timeout", "10"])
            self.assertEqual(code, 1)
            report = json.loads(report_path.read_text())
            row = next(r for r in report["languages"] if r["frontend"] == "karda")
            self.assertEqual(row["status"], "version-failed")
            self.assertEqual(row["versionReturncode"], 1)
            self.assertNotIn("versionLine", row)


class CabolHelpProbeTests(unittest.TestCase):
    """Actual CABOL public route: --help identity, never version.

    CABOL supports neither `version` (exit 1, No input file) nor
    `--version` (unknown option, exit 2), so the driver probes
    `cabol --help` (exit 0 verified) alongside the real hash/Nix path
    and Boolean source check. The help probe is recorded honestly as
    help (probeKind/helpReturncode/helpLine), never as a version.
    """

    def run_probe(self, place, faults=None):
        install, runtime = make_roots(place, faults=faults)
        report_path = place / "report.json"
        code = driver.main(["--install-root", str(install),
                            "--runtime-root", str(runtime),
                            "--report", str(report_path),
                            "--timeout", "10"])
        return code, json.loads(report_path.read_text()), install

    def test_cabol_uses_help_others_use_version(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-cabolhelp-") as tmp:
            code, report, install = self.run_probe(Path(tmp))
            self.assertEqual(code, 0)
            by_name = {r["frontend"]: r for r in report["languages"]}
            cabol = by_name["cabol"]
            self.assertEqual(cabol["probeKind"], "help")
            self.assertEqual(cabol["helpReturncode"], 0)
            self.assertTrue(cabol["helpLine"])
            self.assertNotIn("versionReturncode", cabol)
            self.assertNotIn("versionLine", cabol)
            self.assertEqual(cabol["invocations"], 2)
            for name in ("adabasic", "pascard", "karda", "cardalog"):
                self.assertEqual(by_name[name]["probeKind"], "version",
                                 name)
                self.assertNotIn("helpReturncode", by_name[name])
            bin_dir = install / "bin"
            cabol_log = [json.loads(line) for line in
                         (bin_dir / "cabol.argv.log").read_text().splitlines()]
            self.assertIn(["--help"], cabol_log)
            self.assertNotIn(["version"], cabol_log)
            for name in ("adabasic", "pascard", "karda", "cardalog"):
                log = [json.loads(line) for line in
                       (bin_dir / (name + ".argv.log")).read_text().splitlines()]
                self.assertIn(["version"], log)
                self.assertNotIn(["--help"], log)

    def test_cabol_help_nonzero_counts_one_and_skips_check(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-cabolhelp-") as tmp:
            code, report, install = self.run_probe(
                Path(tmp), faults={"cabol": "help-nonzero"})
            self.assertEqual(code, 1)
            by_name = {r["frontend"]: r for r in report["languages"]}
            cabol = by_name["cabol"]
            self.assertEqual(cabol["status"], "help-failed")
            self.assertEqual(cabol["helpReturncode"], 1)
            self.assertNotIn("helpLine", cabol)
            self.assertEqual(cabol["invocations"], 1)
            self.assertEqual(report["limits"]["invocations"], 9)
            cabol_log = [json.loads(line) for line in
                         (install / "bin/cabol.argv.log").read_text().splitlines()]
            self.assertEqual(cabol_log, [["--help"]])

    def test_cabol_help_timeout_kills_owned_group(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-cabolhelp-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place, faults={"cabol": "slow-help"})
            report_path = place / "report.json"
            start = time.monotonic()
            code = driver.main(["--install-root", str(install),
                                "--runtime-root", str(runtime),
                                "--report", str(report_path),
                                "--timeout", "3"])
            elapsed = time.monotonic() - start
            self.assertEqual(code, 1)
            self.assertLess(elapsed, 25)
            report = json.loads(report_path.read_text())
            cabol = next(r for r in report["languages"]
                         if r["frontend"] == "cabol")
            self.assertEqual(cabol["status"], "help-timeout")
            self.assertIsNone(cabol["helpReturncode"])
            self.assertEqual(cabol["invocations"], 1)
            pid = int((install / "bin/cabol.pid").read_text().strip())
            self.assertTrue(wait_dead(pid), "Owned mock group survived timeout")


class CheckResultTests(unittest.TestCase):
    def run_probe(self, place, faults):
        install, runtime = make_roots(place, faults=faults)
        report_path = place / "report.json"
        code = driver.main(["--install-root", str(install),
                            "--runtime-root", str(runtime),
                            "--report", str(report_path),
                            "--timeout", "10"])
        return code, json.loads(report_path.read_text())

    def test_check_nonzero_records_error_code(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-nonzero-") as tmp:
            code, report = self.run_probe(Path(tmp), {"pascard": "check-nonzero"})
            self.assertEqual(code, 1)
            row = next(r for r in report["languages"] if r["frontend"] == "pascard")
            self.assertEqual(row["status"], "check-nonzero")
            self.assertEqual(row["checkReturncode"], 3)
            self.assertEqual(row["errorCode"], "MIDNIGHT-PRODUCT-INPUT")

    def test_wrong_target_and_unchecked_are_unexpected(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-unexpected-") as tmp:
            code, report = self.run_probe(
                Path(tmp), {"pascard": "wrong-target", "karda": "unchecked"})
            self.assertEqual(code, 1)
            by_name = {r["frontend"]: r for r in report["languages"]}
            self.assertEqual(by_name["pascard"]["status"], "unexpected-check")
            self.assertEqual(by_name["karda"]["status"], "unexpected-check")

    def test_unparseable_check_output(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-unparse-") as tmp:
            code, report = self.run_probe(Path(tmp), {"adabasic": "unparseable"})
            self.assertEqual(code, 1)
            row = next(r for r in report["languages"] if r["frontend"] == "adabasic")
            self.assertEqual(row["status"], "unparseable-check")


class TimeoutTests(unittest.TestCase):
    def test_check_timeout_kills_owned_group(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-timeout-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place, faults={"karda": "check-timeout"})
            report_path = place / "report.json"
            start = time.monotonic()
            code = driver.main(["--install-root", str(install),
                                "--runtime-root", str(runtime),
                                "--report", str(report_path),
                                "--timeout", "3"])
            elapsed = time.monotonic() - start
            self.assertEqual(code, 1)
            self.assertLess(elapsed, 25)
            report = json.loads(report_path.read_text())
            row = next(r for r in report["languages"] if r["frontend"] == "karda")
            self.assertEqual(row["status"], "check-timeout")
            self.assertIsNone(row["checkReturncode"])
            pid = int((install / "bin/karda.pid").read_text().strip())
            self.assertTrue(wait_dead(pid), "Owned mock group survived timeout")

    def test_timeout_bounds_reject_without_invocation(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-bounds-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place)
            report_path = place / "report.json"
            base = ["--install-root", str(install),
                    "--runtime-root", str(runtime),
                    "--report", str(report_path)]
            for bad in ("0", "-5", "121", "999999", "abc"):
                with self.subTest(timeout=bad):
                    with self.assertRaises(SystemExit) as caught:
                        driver.main(base + ["--timeout", bad])
                    self.assertEqual(caught.exception.code, 2)
            with self.assertRaises(SystemExit) as caught:
                driver.main(base + ["--timeout", "120"])
            self.assertEqual(caught.exception.code, 2)
            assert_no_invocations(self, install / "bin")

    def test_timeout_within_total_budget_parses(self):
        options = driver.parse_args(["--install-root", "/r/i",
                                     "--runtime-root", "/r/r",
                                     "--report", "/r/o.json",
                                     "--timeout", "80"])
        self.assertEqual(options.timeout, 80)


class HashTests(unittest.TestCase):
    def test_tampered_cli_changes_reported_hash(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-hash-") as tmp:
            place = Path(tmp)
            install, runtime = make_roots(place)
            first_path = place / "first.json"
            self.assertEqual(driver.main(["--install-root", str(install),
                                          "--runtime-root", str(runtime),
                                          "--report", str(first_path),
                                          "--timeout", "10"]), 0)
            first = {r["frontend"]: r["cliSha256"]
                     for r in json.loads(first_path.read_text())["languages"]}
            with (install / "bin/karda").open("ab") as handle:
                handle.write(b"# tamper")
            second_path = place / "second.json"
            self.assertEqual(driver.main(["--install-root", str(install),
                                          "--runtime-root", str(runtime),
                                          "--report", str(second_path),
                                          "--timeout", "10"]), 0)
            second = {r["frontend"]: r["cliSha256"]
                      for r in json.loads(second_path.read_text())["languages"]}
            self.assertNotEqual(first["karda"], second["karda"])
            for name in NAMES:
                if name != "karda":
                    self.assertEqual(first[name], second[name])


class MapCasesTests(unittest.TestCase):
    def run_probe(self, place, extra, env_extra=None):
        install, runtime = make_roots(place)
        report_path = place / "report.json"
        with patch.dict(os.environ, env_extra or {}):
            code = driver.main(["--install-root", str(install),
                                "--runtime-root", str(runtime),
                                "--report", str(report_path),
                                "--timeout", "10"] + extra)
        return code, json.loads(report_path.read_text())

    def test_map_refused_without_exact_flag(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-mapref-") as tmp:
            place = Path(tmp)
            cases = place / "cases.json"
            cases.write_text('[{"entry": "read_balance"}]')
            code, report = self.run_probe(
                place, ["--map-cases", str(cases)],
                {"CABOL_MIDNIGHT_MAP_READS": "wrong"})
            self.assertEqual(code, 0)
            self.assertEqual(report["mapCases"]["status"],
                             "refused-without-exact-map-flag")
            self.assertEqual(report["mapCases"]["invocations"], 0)

    def test_map_deferred_with_exact_flag(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-mapdef-") as tmp:
            place = Path(tmp)
            entries = [{"entry": "read_balance"}, {"entry": "insert_and_read"}]
            cases = place / "cases.json"
            cases.write_text(json.dumps(entries))
            code, report = self.run_probe(
                place, ["--map-cases", str(cases)],
                {"CABOL_MIDNIGHT_MAP_READS": "1"})
            self.assertEqual(code, 0)
            self.assertEqual(report["mapCases"]["status"],
                             "deferred-pending-root-qualification")
            self.assertEqual(report["mapCases"]["cases"], 2)
            self.assertEqual(report["mapCases"]["sha256"],
                             hashlib.sha256(cases.read_bytes()).hexdigest())
            self.assertEqual(report["mapCases"]["invocations"], 0)

    def test_map_invalid_with_exact_flag(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-mapbad-") as tmp:
            place = Path(tmp)
            cases = place / "cases.json"
            cases.write_text('{"not": "a list"}')
            code, report = self.run_probe(
                place, ["--map-cases", str(cases)],
                {"CABOL_MIDNIGHT_MAP_READS": "1"})
            self.assertEqual(code, 1)
            self.assertEqual(report["mapCases"]["status"], "map-cases-invalid")


class StrictSourceCheckedTests(unittest.TestCase):
    def run_probe(self, place, faults):
        install, runtime = make_roots(place, faults=faults)
        report_path = place / "report.json"
        code = driver.main(["--install-root", str(install),
                            "--runtime-root", str(runtime),
                            "--report", str(report_path),
                            "--timeout", "10"])
        return code, json.loads(report_path.read_text())

    def test_truthy_string_source_checked_is_unexpected(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-truthy-") as tmp:
            code, report = self.run_probe(
                Path(tmp), {"cabol": "truthy-string"})
            self.assertEqual(code, 1)
            row = next(r for r in report["languages"]
                       if r["frontend"] == "cabol")
            self.assertEqual(row["status"], "unexpected-check")
            self.assertIs(row["sourceChecked"], False)

    def test_truthy_number_source_checked_is_unexpected(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-truthy-") as tmp:
            code, report = self.run_probe(Path(tmp), {"karda": "truthy-one"})
            self.assertEqual(code, 1)
            row = next(r for r in report["languages"] if r["frontend"] == "karda")
            self.assertEqual(row["status"], "unexpected-check")
            self.assertIs(row["sourceChecked"], False)


class MalformedNonzeroTests(unittest.TestCase):
    def run_probe(self, place, faults):
        install, runtime = make_roots(place, faults=faults)
        report_path = place / "report.json"
        code = driver.main(["--install-root", str(install),
                            "--runtime-root", str(runtime),
                            "--report", str(report_path),
                            "--timeout", "10"])
        return code, json.loads(report_path.read_text())

    def test_nonzero_list_scalar_and_nonobject_error_record_failure(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-malformed-") as tmp:
            place = Path(tmp)
            code, report = self.run_probe(place, {
                "cabol": "nonzero-list",
                "adabasic": "nonzero-scalar",
                "pascard": "nonzero-error-string",
                "karda": "nonzero-error-list",
            })
            self.assertEqual(code, 1)
            by_name = {r["frontend"]: r for r in report["languages"]}
            for name in ("cabol", "adabasic", "pascard", "karda"):
                with self.subTest(frontend=name):
                    self.assertEqual(by_name[name]["status"], "check-nonzero")
                    self.assertNotIn("errorCode", by_name[name])


class InvocationCountTests(unittest.TestCase):
    def run_probe(self, place, faults=None, missing=()):
        install, runtime = make_roots(place, faults=faults, missing=missing)
        report_path = place / "report.json"
        code = driver.main(["--install-root", str(install),
                            "--runtime-root", str(runtime),
                            "--report", str(report_path),
                            "--timeout", "10"])
        return code, json.loads(report_path.read_text())

    def test_all_pass_counts_two_runs_each(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-invoc-") as tmp:
            code, report = self.run_probe(Path(tmp))
            self.assertEqual(code, 0)
            self.assertEqual(report["limits"]["invocations"], 10)
            for row in report["languages"]:
                self.assertEqual(row["invocations"], 2, row["frontend"])

    def test_version_failure_counts_only_one_run(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-invoc-") as tmp:
            code, report = self.run_probe(
                Path(tmp), faults={"karda": "version-nonzero"})
            self.assertEqual(code, 1)
            self.assertEqual(report["limits"]["invocations"], 9)
            by_name = {r["frontend"]: r for r in report["languages"]}
            self.assertEqual(by_name["karda"]["invocations"], 1)
            for name in ("cabol", "adabasic", "pascard", "cardalog"):
                self.assertEqual(by_name[name]["invocations"], 2, name)

    def test_missing_cli_counts_zero_runs(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-invoc-") as tmp:
            code, report = self.run_probe(Path(tmp), missing=("cardalog",))
            self.assertEqual(code, 1)
            self.assertEqual(report["limits"]["invocations"], 8)
            row = next(r for r in report["languages"]
                       if r["frontend"] == "cardalog")
            self.assertEqual(row["invocations"], 0)


TERM_IGNORING_SLEEPER = """#!/usr/bin/env python3
import os
import signal
import time
from pathlib import Path
Path(__file__).with_name("sleeper.pid").write_text(str(os.getpid()))
signal.signal(signal.SIGTERM, signal.SIG_IGN)
time.sleep(60)
"""

EARLY_EXIT_SPAWNER = """#!/usr/bin/env python3
import signal
import subprocess
import sys
signal.signal(signal.SIGTERM, signal.SIG_IGN)
subprocess.Popen(
    [sys.executable, "-c",
     "import signal, time; "
     "signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(60)"],
    stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL)
sys.exit(0)
"""


SIGTERM_SPAWNER = """#!/usr/bin/env python3
import signal
import subprocess
import sys
import time
from pathlib import Path
signal.signal(signal.SIGTERM, signal.SIG_IGN)
grandchild = subprocess.Popen(
    [sys.executable, "-c",
     "import signal, time; "
     "signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(60)"],
    stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL)
(Path(__file__).with_name("sigterm-grandchild.pid")).write_text(
    str(grandchild.pid))
time.sleep(60)
"""

VICTIM = """#!/usr/bin/env python3
import importlib.util
import sys
spec = importlib.util.spec_from_file_location(
    "midnight_family_installed", sys.argv[1])
victim_driver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(victim_driver)
victim_driver.run([sys.argv[2]], timeout=60)
"""


def write_executable(path, text):
    path.write_text(text)
    path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return path


def wait_group_dead(pid, seconds=10):
    """Poll until the owned group is gone; SIGKILL delivery is async."""
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if not driver.group_alive(pid):
            return True
        time.sleep(0.05)
    return not driver.group_alive(pid)


class LiveProcessTests(unittest.TestCase):
    def test_run_timeout_kills_term_ignoring_child(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-live-") as tmp:
            place = Path(tmp)
            sleeper = write_executable(place / "sleeper", TERM_IGNORING_SLEEPER)
            code, _, _ = driver.run([str(sleeper)], timeout=2)
            self.assertIsNone(code)
            pid = int((place / "sleeper.pid").read_text().strip())
            self.assertTrue(wait_group_dead(pid),
                            "TERM-ignoring owned child survived timeout")

    def test_leader_exit_early_grandchild_reaped(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-live-") as tmp:
            place = Path(tmp)
            spawner = write_executable(place / "spawner", EARLY_EXIT_SPAWNER)
            seen = []
            real_popen = driver.subprocess.Popen

            class RecPopen(real_popen):
                def __init__(self, *args, **kwargs):
                    super().__init__(*args, **kwargs)
                    seen.append(self.pid)

            with patch.object(driver.subprocess, "Popen", RecPopen):
                code, _, _ = driver.run([str(spawner)], timeout=30)
            self.assertEqual(code, 0)
            self.assertTrue(seen)
            for pid in seen:
                self.assertTrue(
                    wait_group_dead(pid),
                    "TERM-ignoring grandchild survived early leader exit")

    def test_outer_interruption_cleans_owned_group(self):
        with tempfile.TemporaryDirectory(prefix="installed-driver-live-"):
            seen = []
            real_popen = driver.subprocess.Popen

            class RecPopen(real_popen):
                def __init__(self, *args, **kwargs):
                    super().__init__(*args, **kwargs)
                    seen.append(self.pid)

                def communicate(self, *args, **kwargs):
                    raise KeyboardInterrupt("simulated outer interruption")

            with patch.object(driver.subprocess, "Popen", RecPopen):
                with self.assertRaises(KeyboardInterrupt):
                    driver.run([sys.executable, "-c",
                                "import time; time.sleep(60)"], timeout=30)
            self.assertTrue(seen)
            for pid in seen:
                self.assertTrue(wait_group_dead(pid),
                                "owned group orphaned by outer interruption")


class SigtermLifecycleTests(unittest.TestCase):
    def test_os_sigterm_cleans_term_ignoring_grandchild(self):
        """Real OS SIGTERM to a live driver process must not orphan jobs.

        A victim process runs driver.run() against a mock CLI that spawns
        a TERM-ignoring grandchild and sleeps. Sending the victim a real
        SIGTERM (not a faked KeyboardInterrupt) must leave the victim dead
        by signal and the grandchild's owned group gone. Before the
        driver's bounded SIGTERM handler this fails: default SIGTERM
        disposition kills the victim instantly and the grandchild sleeps
        on, orphaned.
        """
        with tempfile.TemporaryDirectory(prefix="installed-driver-sigterm-") as tmp:
            place = Path(tmp)
            spawner = write_executable(place / "spawner", SIGTERM_SPAWNER)
            victim = write_executable(place / "victim", VICTIM)
            driver_path = str(ROOT / "scripts/test/midnight_family_installed.py")
            proc = subprocess.Popen(
                [sys.executable, str(victim), driver_path, str(spawner)],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                start_new_session=True,
                env={"PATH": os.environ.get("PATH", "/usr/bin:/bin")})
            grandchild_pid = None
            pgid = None
            try:
                pid_file = place / "sigterm-grandchild.pid"
                deadline = time.monotonic() + 20
                while not pid_file.exists() and time.monotonic() < deadline:
                    if proc.poll() is not None:
                        break
                    time.sleep(0.05)
                self.assertTrue(pid_file.exists(),
                                "mock grandchild never started under victim")
                grandchild_pid = int(pid_file.read_text().strip())
                try:
                    pgid = os.getpgid(grandchild_pid)
                except ProcessLookupError:
                    self.fail("mock grandchild died before SIGTERM")
                os.kill(proc.pid, signal.SIGTERM)
                try:
                    proc.communicate(timeout=30)
                except subprocess.TimeoutExpired:
                    self.fail("victim survived OS SIGTERM")
                self.assertEqual(proc.returncode, -signal.SIGTERM,
                                 "victim did not die by SIGTERM")
                self.assertTrue(wait_group_dead(pgid, seconds=10),
                                "TERM-ignoring grandchild survived driver SIGTERM")
            finally:
                if proc.poll() is None:
                    try:
                        os.kill(proc.pid, signal.SIGKILL)
                    except OSError:
                        pass
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                else:
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                if pgid is not None and driver.group_alive(pgid):
                    try:
                        os.killpg(pgid, signal.SIGKILL)
                    except OSError:
                        pass


SPAWN_WINDOW_VICTIM = """#!/usr/bin/env python3
import importlib.util
import os
import signal
import sys
import time
from pathlib import Path
spec = importlib.util.spec_from_file_location(
    "midnight_family_installed", sys.argv[1])
victim_driver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(victim_driver)
real_popen = victim_driver.subprocess.Popen
target = Path(sys.argv[2])
grandchild_marker = target.with_name("sigterm-grandchild.pid")

class SelfTermPopen(real_popen):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Still inside Popen: run() has not published ownership yet. Wait
        # for the TERM-ignoring grandchild to be fully started so the
        # cleanup assertion is meaningful, then deliver a real OS SIGTERM
        # to self while still in the Popen-to-register orphan window.
        deadline = time.monotonic() + 20
        while not grandchild_marker.exists() and time.monotonic() < deadline:
            time.sleep(0.05)
        try:
            os.kill(os.getpid(), signal.SIGTERM)
        except OSError:
            pass

victim_driver.subprocess.Popen = SelfTermPopen
victim_driver.run([sys.argv[2]], timeout=60)
"""

LOCK_HOLD_VICTIM = """#!/usr/bin/env python3
import importlib.util
import os
import signal
import sys
from pathlib import Path
spec = importlib.util.spec_from_file_location(
    "midnight_family_installed", sys.argv[1])
victim_driver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(victim_driver)
marker = Path(sys.argv[2])
victim_driver._SIGTERM_PENDING = False
victim_driver._ACTIVE_PGID = None
signal.signal(signal.SIGTERM, victim_driver._sigterm_cleanup_handler)
victim_driver._ACTIVE_LOCK.acquire()
try:
    os.kill(os.getpid(), signal.SIGTERM)
    marker.write_text("survived-handler-returned")
finally:
    try:
        victim_driver._ACTIVE_LOCK.release()
    except Exception:
        pass
sys.exit(0 if victim_driver._SIGTERM_PENDING else 2)
"""


class SpawnWindowLifecycleTests(unittest.TestCase):
    def test_sigterm_inside_spawn_window_no_orphan(self):
        """Real SIGTERM between Popen return and registration must not orphan.

        The victim patches Popen to SIGTERM itself immediately after the
        child is spawned but before run() publishes ownership. A handler
        that kills itself synchronously (or that only snapshots pre-spawn
        state) dies before registration and orphans the TERM-ignoring
        grandchild. The pending-flag discipline must reap the new child in
        run()'s finally and still die by signal.
        """
        with tempfile.TemporaryDirectory(prefix="installed-driver-spawnwin-") as tmp:
            place = Path(tmp)
            spawner = write_executable(place / "spawner", SIGTERM_SPAWNER)
            victim = write_executable(place / "spawn_victim", SPAWN_WINDOW_VICTIM)
            driver_path = str(ROOT / "scripts/test/midnight_family_installed.py")
            proc = subprocess.Popen(
                [sys.executable, str(victim), driver_path, str(spawner)],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                start_new_session=True,
                env={"PATH": os.environ.get("PATH", "/usr/bin:/bin")})
            pgid = None
            try:
                pid_file = place / "sigterm-grandchild.pid"
                deadline = time.monotonic() + 20
                while not pid_file.exists() and time.monotonic() < deadline:
                    if proc.poll() is not None:
                        break
                    time.sleep(0.05)
                self.assertTrue(pid_file.exists(),
                                "mock grandchild never started under victim")
                grandchild_pid = int(pid_file.read_text().strip())
                try:
                    pgid = os.getpgid(grandchild_pid)
                except ProcessLookupError:
                    self.fail("mock grandchild died before spawn-window SIGTERM")
                try:
                    proc.communicate(timeout=30)
                except subprocess.TimeoutExpired:
                    self.fail("spawn-window victim survived self-SIGTERM")
                self.assertEqual(proc.returncode, -signal.SIGTERM,
                                 "spawn-window victim did not die by SIGTERM")
                self.assertTrue(wait_group_dead(pgid, seconds=10),
                                "grandchild orphaned by SIGTERM in spawn window")
            finally:
                if proc.poll() is None:
                    try:
                        os.kill(proc.pid, signal.SIGKILL)
                    except OSError:
                        pass
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                else:
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                if pgid is not None and driver.group_alive(pgid):
                    try:
                        os.killpg(pgid, signal.SIGKILL)
                    except OSError:
                        pass


HANDLER_INSTALL_VICTIM = """#!/usr/bin/env python3
import importlib.util
import os
import signal
import sys
import time
spec = importlib.util.spec_from_file_location(
    "midnight_family_installed", sys.argv[1])
victim_driver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(victim_driver)
real_signal_fn = signal.signal
armed = []
def watching_signal(signum, handler):
    result = real_signal_fn(signum, handler)
    if (signum == signal.SIGTERM
            and handler is victim_driver._sigterm_cleanup_handler
            and not armed):
        armed.append(True)
        # Real OS SIGTERM immediately after handler installation, before
        # run() has spawned any child. Spin until the production handler
        # has actually recorded it, so delivery provably precedes run()'s
        # per-run state handling. Old ordering (state reset after install)
        # then erases the record and the victim runs the child to
        # completion instead of dying; reset before install preserves it,
        # so the victim reaps the new child and still dies by signal.
        try:
            os.kill(os.getpid(), signal.SIGTERM)
        except OSError:
            pass
        deadline = time.monotonic() + 10
        while (not victim_driver._SIGTERM_PENDING
               and time.monotonic() < deadline):
            time.sleep(0.01)
    return result
victim_driver.signal.signal = watching_signal
# Record every spawned child pid: with the record preserved, run() may
# terminate the new group before the mock even starts, so the test
# identifies the owned group from this log rather than from mock output.
real_popen_fn = victim_driver.subprocess.Popen
child_log = sys.argv[3]
class RecPopen(real_popen_fn):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        try:
            with open(child_log, "a") as fh:
                fh.write(str(self.pid) + "\\n")
        except OSError:
            pass
victim_driver.subprocess.Popen = RecPopen
victim_driver.run([sys.argv[2]], timeout=60)
"""


class LockHeldLifecycleTests(unittest.TestCase):
    def test_sigterm_while_register_lock_held_no_deadlock(self):
        """Real SIGTERM while _ACTIVE_LOCK is held must not deadlock.

        The victim holds the non-reentrant register lock and delivers a
        real OS SIGTERM to itself with the production handler installed. A
        handler that acquires the same lock deadlocks (victim waits for the
        handler, handler waits for the lock); the lock-free handler records
        pending and returns so the victim exits promptly.
        """
        with tempfile.TemporaryDirectory(prefix="installed-driver-lockheld-") as tmp:
            place = Path(tmp)
            victim = write_executable(place / "lock_victim", LOCK_HOLD_VICTIM)
            marker = place / "lock-survived"
            driver_path = str(ROOT / "scripts/test/midnight_family_installed.py")
            proc = subprocess.Popen(
                [sys.executable, str(victim), driver_path, str(marker)],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                start_new_session=True,
                env={"PATH": os.environ.get("PATH", "/usr/bin:/bin")})
            try:
                try:
                    _, _ = proc.communicate(timeout=15)
                except subprocess.TimeoutExpired:
                    self.fail("handler deadlocked while register lock held")
                self.assertEqual(proc.returncode, 0,
                                 "lock-held victim did not record pending SIGTERM")
                self.assertTrue(marker.exists(),
                                "handler did not return while lock held")
            finally:
                if proc.poll() is None:
                    try:
                        os.kill(proc.pid, signal.SIGKILL)
                    except OSError:
                        pass
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass


class HandlerInstallLifecycleTests(unittest.TestCase):
    def test_sigterm_immediately_after_handler_install_no_orphan(self):
        """Real SIGTERM right after handler install must not be erased.

        The victim delivers a real OS SIGTERM to itself immediately after
        run() installs the production handler (before any child exists)
        and waits until the handler has recorded it. If run() resets its
        per-run state after installing the handler, that record is erased:
        the victim then runs the child to completion and exits normally.
        With state initialized before installation, the record survives,
        the new TERM-ignoring grandchild is reaped, and the victim still
        dies by signal.
        """
        with tempfile.TemporaryDirectory(prefix="installed-driver-installwin-") as tmp:
            place = Path(tmp)
            spawner = write_executable(place / "spawner", SIGTERM_SPAWNER)
            victim = write_executable(place / "install_victim",
                                      HANDLER_INSTALL_VICTIM)
            child_log = place / "spawned-pids.log"
            driver_path = str(ROOT / "scripts/test/midnight_family_installed.py")
            proc = subprocess.Popen(
                [sys.executable, str(victim), driver_path, str(spawner),
                 str(child_log)],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                start_new_session=True,
                env={"PATH": os.environ.get("PATH", "/usr/bin:/bin")})
            pgids = []
            try:
                deadline = time.monotonic() + 20
                while time.monotonic() < deadline:
                    if child_log.exists() and child_log.read_text().strip():
                        break
                    if proc.poll() is not None:
                        break
                    time.sleep(0.05)
                self.assertTrue(child_log.exists()
                                and child_log.read_text().strip(),
                                "victim spawned no child under test")
                for line in child_log.read_text().splitlines():
                    try:
                        pgids.append(os.getpgid(int(line.strip())))
                    except (ProcessLookupError, ValueError):
                        pass
                try:
                    proc.communicate(timeout=30)
                except subprocess.TimeoutExpired:
                    self.fail("install-window victim survived self-SIGTERM")
                self.assertEqual(proc.returncode, -signal.SIGTERM,
                                 "victim did not die by SIGTERM for signal "
                                 "right after handler install")
                for pgid in pgids:
                    self.assertTrue(wait_group_dead(pgid, seconds=10),
                                    "owned group orphaned by SIGTERM in "
                                    "install window")
            finally:
                if proc.poll() is None:
                    try:
                        os.kill(proc.pid, signal.SIGKILL)
                    except OSError:
                        pass
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                else:
                    try:
                        proc.communicate(timeout=10)
                    except Exception:
                        pass
                for pgid in pgids:
                    if driver.group_alive(pgid):
                        try:
                            os.killpg(pgid, signal.SIGKILL)
                        except OSError:
                            pass


if __name__ == "__main__":
    unittest.main()
