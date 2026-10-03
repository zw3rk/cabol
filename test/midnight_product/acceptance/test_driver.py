"""Controller orchestration tests. Mock receipts never qualify a live gate."""
import importlib.util
import json
import os
from pathlib import Path
import tempfile
import subprocess
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location("acceptance", ROOT / "scripts/test/midnight_product_acceptance.py")
driver = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(driver)


class DriverTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix="acceptance $() literal ")
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name).resolve()
        self.store = self.root / "store"
        self.binary = self.store / "installed/bin/cabol"
        self.binary.parent.mkdir(parents=True)
        mock = Path(__file__).with_name("mock_cli.py").read_text()
        self.binary.write_text("#!" + os.sys.executable + "\n" + mock)
        self.binary.chmod(0o700)
        self.profile = self.root / "profile.json"
        profile = json.loads((ROOT / "test/midnight_product/fixtures/profile-preprod-v1.json").read_text())
        profile["networkId"] = "devnet"
        profile["zkir"]["path"] = str(self.binary)
        profile["zkir"]["sha256"] = driver.digest(self.binary)
        profile["wallet"] = {"seedFile": str(self.root / "unread seed"), "passwordFile": str(self.root / "unread password")}
        self.profile.write_text(json.dumps(profile))
        for name in ("witness", "wrong-witness", "board-scenarios", "scalar-scenarios"):
            (self.root / name).write_text("{}")
        self.args = driver.parser().parse_args([
            "--mode", "offline", "--network", "devnet", "--installed-cli", str(self.binary),
            "--profile", str(self.profile), "--state-dir", str(self.root / "state"),
            "--board-source", str(ROOT / "examples/midnight/privacy_bulletin_board.cabol"),
            "--scalar-source", str(ROOT / "test/midnight_product/lifecycle/fixtures/scalar-ledger.cabol"),
            "--witness-config", str(self.root / "witness"),
            "--wrong-witness-config", str(self.root / "wrong-witness"),
            "--scenarios", str(self.root / "board-scenarios"),
            "--scalar-scenarios", str(self.root / "scalar-scenarios"),
            "--output", str(self.root / "evidence.json"), "--command-timeout", "2", "--total-timeout", "30"])
        self.patch = patch.object(driver, "STORE", self.store)
        self.patch.start()
        self.addCleanup(self.patch.stop)

    def run_gate(self, mode="offline", fault=None):
        self.args.output = str(self.root / ("evidence-" + str(len(list(self.root.glob("evidence*")))) + ".json"))
        self.args.mode = mode
        self.args.live = mode in ("devnet", "preprod")
        if fault:
            (self.binary.parent / "fault").write_text(fault)
        gate = driver.Acceptance(self.args, mocked=True)
        # Mock gates have their own prerequisite tests; never enable production
        # admission with fabricated prerequisite files.
        with patch.object(gate, "prerequisites", return_value=None):
            return gate.run()

    def test_offline_compiles_repeats_checks_and_tampers_without_deploy(self):
        report = self.run_gate()
        self.assertEqual(report["status"], "pass", report.get("failure"))
        self.assertEqual(report["evidenceKind"], "mock-orchestration")
        labels = [step["step"] for step in report["steps"]]
        self.assertIn("scalar-tamper", labels)
        self.assertFalse(any("deploy" in label or "prove" in label for label in labels))
        self.assertEqual(set(report["packages"]), {"board", "scalar"})

    def test_replay_checks_both_proofs_without_submission(self):
        report = self.run_gate("replay")
        self.assertEqual(report["status"], "pass")
        self.assertEqual(len(report["proofs"]), 2)
        self.assertFalse(report["transactions"])

    def test_live_same_generic_calls_and_ledger_assertions(self):
        report = self.run_gate("devnet")
        self.assertEqual(report["status"], "pass")
        self.assertEqual(len(report["transactions"]), 5)
        self.assertEqual(len(report["reads"]), 9)
        self.assertTrue(all(row["verifierKeysCheckedByInstalledRead"] for row in report["reads"]))
        labels = [step["step"] for step in report["steps"]]
        for label in ("board-vacant-clear", "board-occupied-post", "board-wrong-secret", "scalar-bad-argument"):
            self.assertIn(label, labels)

    def test_rejects_wrong_ledger_and_unconfirmed_receipt(self):
        for fault in ("wrong-ledger", "missing-block", "pending", "wrong-keys", "bad-proof"):
            with self.subTest(fault=fault):
                report = self.run_gate("devnet" if fault != "bad-proof" else "replay", fault)
                self.assertEqual(report["status"], "fail")

    def test_rejects_unexpected_success_for_negative(self):
        report = self.run_gate("devnet", "negative-success")
        self.assertEqual(report["status"], "fail")

    def test_no_raw_output_or_inherited_environment_in_evidence(self):
        with patch.dict(os.environ, {"CABOL_MIDNIGHT_RUNTIME_RUNNER": "private-needle", "NODE_OPTIONS": "private-needle"}):
            report = self.run_gate("devnet", "noisy")
        self.assertEqual(report["status"], "pass")
        self.assertNotIn("private-needle", json.dumps(report))
        self.assertNotIn("private-needle", Path(self.args.output).read_text())

    def test_timeout_is_bounded_and_records_failure(self):
        self.args.command_timeout = 1
        report = self.run_gate(fault="hang")
        self.assertEqual(report["status"], "fail")
        self.assertIn("deadline", report["failure"])
        self.assertLess(report["elapsedSeconds"], 5)
        self.assertTrue(report["steps"][0]["ownedProcessGroupStopped"])
        self.assertEqual(report["steps"][0]["operationId"], "11111111-1111-4111-8111-111111111111")
        child_file = next((self.root / "state/acceptance").glob("*/owned-child-pid"))
        self.assertEqual(child_file.with_name("separate-session-cleaned").read_text(), "yes")
        status = subprocess.run(["/bin/ps", "-o", "stat=", "-p", child_file.read_text()],
                                capture_output=True, text=True, timeout=2).stdout.strip()
        self.assertTrue(not status or status.startswith("Z"), "Owned child survived its gate deadline")

    def test_timeout_also_stops_same_group_orphan(self):
        self.args.command_timeout = 1
        report = self.run_gate(fault="orphan")
        self.assertEqual(report["status"], "fail")
        self.assertTrue(report["steps"][0]["ownedProcessGroupStopped"])
        child_file = next((self.root / "state/acceptance").glob("*/owned-child-pid"))
        status = subprocess.run(["/bin/ps", "-o", "stat=", "-p", child_file.read_text()],
                                capture_output=True, text=True, timeout=2).stdout.strip()
        self.assertTrue(not status or status.startswith("Z"), "Owned orphan survived its gate deadline")

    def test_install_path_and_live_opt_in_fail_before_subprocess(self):
        self.args.installed_cli = str(ROOT / "_build/default/src/cabol.exe")
        report = driver.Acceptance(self.args, mocked=True).run()
        self.assertEqual(report["status"], "fail")
        self.assertFalse(report["steps"])
        self.args.installed_cli = str(self.binary)
        self.args.mode = "devnet"
        self.args.live = False
        self.args.output = str(self.root / "second.json")
        report = driver.Acceptance(self.args, mocked=True).run()
        self.assertEqual(report["status"], "fail")
        self.assertFalse(report["steps"])

    def test_mock_evidence_cannot_qualify_real_prerequisite(self):
        report = self.run_gate()
        self.args.mode = "replay"
        self.args.prerequisite = [self.args.output]
        gate = driver.Acceptance(self.args)
        gate.prepare()
        with self.assertRaises(driver.GateError):
            gate.prerequisites()

    def test_malformed_profile_and_duplicate_result_do_not_leak(self):
        report = self.run_gate(fault="duplicate-json")
        self.assertEqual(report["status"], "fail")
        self.assertEqual(report["failure"], "Duplicate JSON field")
        profile = json.loads(self.profile.read_text())
        profile["serializer"]["private-needle"] = "private-needle"
        self.profile.write_text(json.dumps(profile))
        report = self.run_gate()
        self.assertEqual(report["status"], "fail")
        self.assertNotIn("private-needle", json.dumps(report))

    def test_prerequisites_bind_source_pins_network_age_and_complete_steps(self):
        report = self.run_gate()
        # This is a validator fixture in a disposable directory. It is never
        # emitted as evidence of a real acceptance run or passed to live code.
        report["evidenceKind"] = "installed-product"
        candidate = self.root / "validator-only.json"
        candidate.write_text(json.dumps(report))
        self.args.mode = "replay"
        self.args.prerequisite = [str(candidate)]
        gate = driver.Acceptance(self.args)
        gate.prepare()
        gate.prerequisites()
        for key, value in (("networkId", "preprod"), ("finishedEpochSeconds", 1),
                           ("sources", {}), ("pins", {}), ("steps", []), ("status", "fail")):
            broken = dict(report, **{key: value})
            candidate.write_text(json.dumps(broken))
            with self.subTest(field=key), self.assertRaises(driver.GateError):
                gate.prerequisites()

    def test_ledger_match_is_lossless_and_requires_all_fields(self):
        rows = [{"compactName": "counter", "value": {"kind": "uint", "decimal": "18446744073709551615"}}]
        driver.assert_ledger(rows, {"counter": {"kind": "uint", "decimal": "18446744073709551615"}})
        for bad in ([], rows + rows, [{"compactName": "counter", "value": {"kind": "uint", "decimal": 18446744073709551615}}]):
            with self.assertRaises(driver.GateError):
                driver.assert_ledger(bad, {"counter": {"kind": "uint", "decimal": "18446744073709551615"}})

    def test_public_tool_cache_is_explicit_and_outside_checkout(self):
        cache = self.root / "public-cache"
        cache.mkdir()
        with patch.dict(os.environ, {"XDG_CACHE_HOME": "private-needle"}):
            gate = driver.Acceptance(self.args, mocked=True)
            gate.prepare()
            self.assertNotIn("XDG_CACHE_HOME", gate.env)
            self.args.public_tool_cache = str(cache)
            gate = driver.Acceptance(self.args, mocked=True)
            gate.prepare()
            self.assertEqual(gate.env["XDG_CACHE_HOME"], str(cache))
        self.args.public_tool_cache = str(ROOT)
        with self.assertRaises(driver.GateError):
            driver.Acceptance(self.args, mocked=True).prepare()


if __name__ == "__main__":
    unittest.main()
