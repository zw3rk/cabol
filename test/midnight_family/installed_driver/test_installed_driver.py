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
import stat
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
            self.assertEqual(report["version"], 2)
            self.assertEqual(len(report["languages"]), 5)
            for row in report["languages"]:
                self.assertEqual(row["status"], "pass")
                self.assertEqual(row["versionReturncode"], 0)
                self.assertTrue(row["versionLine"])
                self.assertEqual(row["checkReturncode"], 0)
                cli = Path(row["cli"])
                self.assertEqual(row["cliSha256"],
                                 hashlib.sha256(cli.read_bytes()).hexdigest())
                source = ROOT / row["source"]
                self.assertEqual(row["sourceSha256"],
                                 hashlib.sha256(source.read_bytes()).hexdigest())
            for argv in argv_logs(install / "bin"):
                self.assertTrue(argv == ["version"] or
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


if __name__ == "__main__":
    unittest.main()
