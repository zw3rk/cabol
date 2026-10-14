"""Controller orchestration tests. Mock receipts never qualify a live gate."""
import importlib.util
import json
import os
from pathlib import Path
import tempfile
import subprocess
import copy
import time
from types import SimpleNamespace
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location("acceptance", ROOT / "scripts/test/midnight_product_acceptance.py")
driver = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(driver)

# Independent v2 report examples, held only in disposable validator tests.
# These are not product attestations and are never passed to execute()/run().
READS = {"board-initial": "board", "board-after-vacant-rejection": "board",
         "board-posted": "board", "board-after-rejections": "board", "board-cleared": "board",
         "board-after-unknown": "board", "scalar-initial": "scalar", "scalar-updated": "scalar",
         "scalar-after-rejection": "scalar"}
OPERATIONS = [("board", "deploy"), ("board", "post"), ("board", "clear"), ("scalar", "deploy"), ("scalar", "set")]
OBSERVATIONS = ("board-deploy-status", "board-deploy-resume-1", "board-deploy-resume-2")


def gate_fixture(mode, network):
    pins = {"runtime": driver.PINS.copy(), "zkirVersion": "2.1.0", "zkirSha256": "f" * 64, "irMinor": 0,
            "serializer": {"kind": "cabol-ocaml", "format": "ir-source-v2", "major": 2, "minor": 0,
                           "revision": "b3551952593f44e82308ca4802bfb849453ea199"}}
    steps = {family + "-" + suffix: 0 for family in ("board", "scalar")
             for suffix in ("source-check", "compile", "recompile", "bundle-check")}
    steps["scalar-tamper"] = 3
    steps.update({"scalar-failed-rebuild": 2, "scalar-preserved-check": 0, "scalar-relocated-check": 0})
    packages = {"board": ("d" if network == "devnet" else "5") * 64,
                "scalar": ("e" if network == "devnet" else "6") * 64}
    addresses = {"board": "1" * 64, "scalar": "2" * 64}
    value = {"format": driver.FORMAT, "version": driver.REPORT_VERSION, "status": "pass", "runId": str(driver.uuid.uuid4()),
             "mode": mode, "networkId": network, "evidenceKind": "installed-product", "pins": pins,
             "installedCli": "/nix/store/fixture/bin/cabol", "installedCliSha256": "a" * 64,
             "sources": {"board": "b" * 64, "scalar": "c" * 64}, "packages": packages,
             "startedEpochSeconds": int(time.time()) - 1, "finishedEpochSeconds": int(time.time()), "elapsedSeconds": 1,
             "proofs": [], "transactions": [], "reads": [], "observations": [], "prerequisites": [],
             "artifacts": {family: {"compilerName": "CABOL", "compilerVersion": "cabol-0.1.0",
                 "executorName": "test-executor", "executorVersion": "1", "executorSha256": "7" * 64,
                 "publicProfileSha256": ("8" if network == "devnet" else "9") * 64} for family in packages}}
    required = {"offline": [], "replay": [("offline", network)],
                "devnet": [("offline", "devnet"), ("replay", "devnet")],
                "preprod": [("offline", "preprod"), ("replay", "preprod"), ("devnet", "devnet")]}
    value["prerequisites"] = [{"mode": m, "networkId": n, "sha256": "a" * 64} for m, n in required[mode]]
    if mode != "offline":
        steps.update({"empty-replay-rejected": 2, "board-prove": 0, "scalar-prove": 0})
        steps.update({"board-vacant-replay-rejected": 5, "board-post-proof-check": 0, "scalar-post-proof-check": 0})
        value["proofs"] = [{"family": family, "proofVerified": True, "packageDigest": packages[family],
                            "proofCount": 2 if family == "board" else 1, "scenarioCount": 1,
                            "circuits": ["post_message", "clear_message"] if family == "board" else ["set_counter"],
                            "evidenceRef": str(driver.uuid.uuid4())} for family in packages]
    if mode in ("devnet", "preprod"):
        steps.update({family + "-" + step: 0 for family, step in OPERATIONS})
        steps.update({step: 0 for step in READS})
        steps.update({"board-describe": 0, "scalar-describe": 0, "board-vacant-clear": 5,
                      "board-occupied-post": 5, "board-wrong-secret": 5, "board-unknown-entry": 2, "scalar-bad-argument": 2})
        steps.update({step: 0 for step in OBSERVATIONS})
        value["transactions"] = [{"family": f, "step": s, "status": "success", "blockHeight": i,
                                  "contractAddress": addresses[f], "packageDigest": packages[f],
                                  "operationId": str(driver.uuid.uuid4()), "txId": f"{i + 1:064x}",
                                  "txHash": f"{i + 101:064x}", "blockHash": "f" * 64}
                                 for i, (f, s) in enumerate(OPERATIONS)]
        value["reads"] = [{"family": f, "step": s, "contractAddress": addresses[f], "packageDigest": packages[f],
                           "ledgerAssertionsPassed": True, "verifierKeysCheckedByInstalledRead": True,
                           "privateProvidersUnavailable": True} for s, f in READS.items()]
    value["steps"] = [{"step": s, "passed": True, "exitCode": code, "expectedExitCode": code,
                       "ownedProcessGroupStopped": True} for s, code in steps.items()]
    for receipt in value["transactions"]:
        next(row for row in value["steps"] if row["step"] == receipt["family"] + "-" + receipt["step"])["operationId"] = receipt["operationId"]
    if value["transactions"]:
        fixture_observations(value)
    return value


def fixture_observations(report):
    deployment = report["transactions"][0]
    report["observations"] = [{"step": step, "operationId": deployment["operationId"],
        "contractAddress": deployment["contractAddress"], "phase": "reconciled", "exitCode": 0,
        "privateProvidersUnavailable": True,
        "receipt": {key: deployment[key] for key in ("status", "txId", "txHash", "blockHash", "blockHeight")}} for step in OBSERVATIONS]
    for row in report["steps"]:
        if row["step"] in OBSERVATIONS:
            row["operationId"] = deployment["operationId"]


class PrerequisiteTests(unittest.TestCase):
    def test_bare_deployment_output_and_failure_stdout(self):
        address = "a" * 64
        self.assertEqual(driver.decode_command_output((address + "\n").encode(), 0, 0, True), address)
        for output in (address.encode(), (address + "\n\n").encode(), ("noise\n" + address + "\n").encode(),
                       json.dumps({"contractAddress": address}).encode(), b"invalid\n"):
            with self.subTest(output=output), self.assertRaises(driver.GateError):
                driver.decode_command_output(output, 0, 0, True)
        for code in (6, 7):
            self.assertIsNone(driver.decode_command_output(b"", code, code, True))
            with self.assertRaises(driver.GateError):
                driver.decode_command_output((address + "\n").encode(), code, code, True)
        error = {"format": "cabol-midnight-product-result", "version": 1, "ok": False, "error": {"exitCode": 2}}
        self.assertEqual(driver.decode_command_output(json.dumps(error).encode(), 2, 2, False), error)
        with self.assertRaises(driver.GateError):
            driver.decode_command_output(b"", 2, 2, False)

    def accepts(self, reports, mode="preprod", network="preprod"):
        with tempfile.TemporaryDirectory(prefix="validator-only-") as tmp:
            paths = [Path(tmp) / str(i) for i in range(len(reports))]
            for path, value in zip(paths, reports):
                path.write_text(json.dumps(value))
            args = SimpleNamespace(mode=mode, network=network, prerequisite=list(map(str, paths)), max_evidence_age=86400)
            gate = driver.Acceptance(args, mocked=True)
            identity = gate_fixture("offline", network)
            gate.report.update({key: identity[key] for key in ("installedCli", "installedCliSha256", "sources", "pins")})
            try:
                gate.prerequisites()
                return True
            except driver.GateError:
                return False

    def test_valid_complete_reports_for_each_admission_mode(self):
        for mode, network, reports in (
                ("offline", "devnet", []),
                ("replay", "devnet", [gate_fixture("offline", "devnet")]),
                ("devnet", "devnet", [gate_fixture("offline", "devnet"), gate_fixture("replay", "devnet")]),
                ("preprod", "preprod", [gate_fixture("offline", "preprod"), gate_fixture("replay", "preprod"), gate_fixture("devnet", "devnet")])):
            with self.subTest(mode=mode):
                self.assertTrue(self.accepts(reports, mode, network))

    def test_twelve_review_mutations_rejected_individually(self):
        reports = [gate_fixture("offline", "preprod"), gate_fixture("replay", "preprod"), gate_fixture("devnet", "devnet")]
        mutations = {
            "empty_board_circuits": lambda r: r[1]["proofs"][0].update(circuits=[]),
            "zero_scenarios": lambda r: r[1]["proofs"][0].update(scenarioCount=0),
            "one_board_proof": lambda r: r[1]["proofs"][0].update(proofCount=1),
            "duplicate_tx_id": lambda r: r[2]["transactions"][1].update(txId=r[2]["transactions"][0]["txId"]),
            "duplicate_tx_hash": lambda r: r[2]["transactions"][1].update(txHash=r[2]["transactions"][0]["txHash"]),
            "reversed_heights": lambda r: r[2]["transactions"][0].update(blockHeight=999),
            "wrong_tx_address": lambda r: r[2]["transactions"][1].update(contractAddress="2" * 64),
            "repeated_board_no_scalar_read": lambda r: r[2].update(reads=[copy.deepcopy(r[2]["reads"][0]) for _ in range(9)]),
            "wrong_read_address": lambda r: r[2]["reads"][0].update(contractAddress="2" * 64),
            "omitted_live_steps": lambda r: r[2].update(steps=[s for s in r[2]["steps"] if s["step"] not in
                {f + "-" + s for f, s in OPERATIONS} | set(READS) | {"board-describe", "scalar-describe"}]),
            "negative_exit_zero": lambda r: next(s for s in r[2]["steps"] if s["step"] == "board-wrong-secret").update(exitCode=0, expectedExitCode=0),
            "duplicate_step": lambda r: r[0]["steps"].append(copy.deepcopy(r[0]["steps"][0])),
        }
        self.assertTrue(self.accepts(reports))
        for name, mutate in mutations.items():
            changed = copy.deepcopy(reports)
            mutate(changed)
            with self.subTest(mutation=name):
                self.assertFalse(self.accepts(changed))

    def test_all_report_modes_and_protocol_allowed_equal_block_heights(self):
        for mode, network, count in (("offline", "devnet", 12), ("replay", "preprod", 18),
                                     ("devnet", "devnet", 42), ("preprod", "preprod", 42)):
            report = gate_fixture(mode, network)
            for row in report["transactions"]:
                row["blockHeight"] = 7  # Distinct transactions can share a block.
                row["txHash"] = row["txId"]  # No protocol-required inequality within a receipt.
            if report["transactions"]:
                fixture_observations(report)
            with self.subTest(mode=mode):
                self.assertEqual(len(report["steps"]), count)
                driver.validate_gate_report(report)

    def test_incomplete_identities_counts_modes_and_bindings_rejected(self):
        report = gate_fixture("preprod", "preprod")
        mutations = {
            "unsupported-version": lambda r: r.update(version=driver.REPORT_VERSION + 1),
            "historical-v1": lambda r: r.update(version=1),
            "boolean-version": lambda r: r.update(version=True),
            "wrong-network": lambda r: r.update(networkId="devnet"),
            "wrong-mode": lambda r: r.update(mode="offline"),
            "missing-artifacts": lambda r: r.pop("artifacts"),
            "compiler-mismatch": lambda r: r["artifacts"]["scalar"].update(compilerVersion="other"),
            "executor-mismatch": lambda r: r["artifacts"]["scalar"].update(executorSha256="0" * 64),
            "profile-mismatch": lambda r: r["artifacts"]["scalar"].update(publicProfileSha256="0" * 64),
            "bad-source-digest": lambda r: r["sources"].update(board="invalid"),
            "boolean-scenario-count": lambda r: r["proofs"][0].update(scenarioCount=True),
            "boolean-proof-count": lambda r: r["proofs"][1].update(proofCount=True),
            "proof-count-less-than-scenarios": lambda r: r["proofs"][0].update(scenarioCount=3),
            "duplicate-circuit": lambda r: r["proofs"][0]["circuits"].append("post_message"),
            "wrong-proof-package": lambda r: r["proofs"][0].update(packageDigest=r["packages"]["scalar"]),
            "duplicate-proof-ref": lambda r: r["proofs"][1].update(evidenceRef=r["proofs"][0]["evidenceRef"]),
            "bad-proof-ref": lambda r: r["proofs"][0].update(evidenceRef="invalid"),
            "duplicate-operation": lambda r: r["transactions"][1].update(operationId=r["transactions"][0]["operationId"]),
            "step-operation-mismatch": lambda r: next(s for s in r["steps"] if s["step"] == "board-post").update(operationId=str(driver.uuid.uuid4())),
            "missing-step-operation": lambda r: next(s for s in r["steps"] if s["step"] == "board-post").pop("operationId"),
            "reordered-receipts": lambda r: r["transactions"].reverse(),
            "boolean-height": lambda r: r["transactions"][0].update(blockHeight=True),
            "partial-receipt": lambda r: r["transactions"][0].update(status="partial"),
            "missing-blockhash": lambda r: r["transactions"][0].pop("blockHash"),
            "wrong-read-family": lambda r: r["reads"][0].update(family="scalar"),
            "unverified-read": lambda r: r["reads"][0].update(verifierKeysCheckedByInstalledRead=False),
            "missing-read": lambda r: r["reads"].pop(),
            "unknown-step": lambda r: r["steps"].append(dict(r["steps"][0], step="unknown")),
            "boolean-exit": lambda r: r["steps"][0].update(exitCode=False),
            "missing-prerequisite-summary": lambda r: r["prerequisites"].pop(),
            "missing-observation": lambda r: r["observations"].pop(),
            "changed-observed-id": lambda r: r["observations"][0].update(operationId=str(driver.uuid.uuid4())),
            "changed-observed-receipt": lambda r: r["observations"][0]["receipt"].update(blockHeight=9),
            "observation-private-access": lambda r: r["observations"][0].update(privateProvidersUnavailable=False),
        }
        for field in report["artifacts"]["board"]:
            mutations["missing-artifact-" + field] = lambda r, key=field: r["artifacts"]["board"].pop(key)
        driver.validate_gate_report(report)
        for name, mutate in mutations.items():
            changed = copy.deepcopy(report)
            mutate(changed)
            with self.subTest(mutation=name), self.assertRaises(driver.GateError):
                driver.validate_gate_report(changed)
        for mode in ("offline", "replay"):
            changed = gate_fixture(mode, "devnet")
            changed["transactions"] = report["transactions"]
            with self.subTest(nonlive=mode), self.assertRaises(driver.GateError):
                driver.validate_gate_report(changed)

    def test_final_publication_uses_the_same_validator(self):
        with tempfile.TemporaryDirectory(prefix="mock-publication-only-") as tmp:
            for incomplete in (False, True):
                args = SimpleNamespace(mode="preprod", network="preprod", output=str(Path(tmp) / str(incomplete)))
                gate = driver.Acceptance(args, mocked=True)
                gate.report = gate_fixture("preprod", "preprod")
                gate.report.update(status="fail", evidenceKind="mock-orchestration")
                if incomplete:
                    gate.report["steps"].pop()
                with patch.object(gate, "execute", return_value=None):
                    result = gate.run()
                self.assertEqual(result["status"], "fail" if incomplete else "pass")
                self.assertEqual(json.loads(Path(args.output).read_text())["status"], result["status"])
                with self.assertRaises(driver.GateError):
                    driver.validate_gate_report(result)  # Never admit a mock report.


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
        for name in ("witness", "wrong-witness"):
            (self.root / name).write_text("{}")
        private_state = {"secretKey": {"kind": "bytes", "hex": os.urandom(32).hex()}}
        (self.root / "board-scenarios").write_text(json.dumps({"format": "cabol-midnight-proof-scenarios", "version": 1,
            "scenarios": [{"privateState": private_state, "calls": [{"entrypoint": "POST-MESSAGE", "arguments": []}]}]}))
        (self.root / "scalar-scenarios").write_text(json.dumps({"format": "cabol-midnight-proof-scenarios", "version": 1,
            "scenarios": [{"privateState": {}, "calls": [{"entrypoint": "SET-COUNTER", "arguments": []}]}]}))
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
        def mock_prerequisites():
            gate.report["prerequisites"] = gate_fixture(mode, self.args.network)["prerequisites"]
        with patch.object(gate, "prerequisites", side_effect=mock_prerequisites):
            return gate.run()

    def test_offline_compiles_repeats_checks_and_tampers_without_deploy(self):
        report = self.run_gate()
        self.assertEqual(report["status"], "pass", report.get("failure"))
        self.assertEqual(report["evidenceKind"], "mock-orchestration")
        labels = [step["step"] for step in report["steps"]]
        self.assertIn("scalar-tamper", labels)
        self.assertFalse(any("deploy" in label or "prove" in label for label in labels))
        self.assertEqual(set(report["packages"]), {"board", "scalar"})
        work = self.root / "state/acceptance" / report["runId"]
        original = work / "scalar bundle $ literal"
        relocated = work / "scalar relocated $(literal) `path`"
        tampered = work / "scalar tamper $(literal) `path`"
        self.assertEqual((original / "contract/index.js").read_bytes(), (relocated / "contract/index.js").read_bytes())
        self.assertNotEqual((original / "contract/index.js").read_bytes(), (tampered / "contract/index.js").read_bytes())
        self.assertEqual(driver.digest(original / "manifest.json"), driver.digest(relocated / "manifest.json"))
        self.assertEqual(len(report["steps"]), 12)

    def test_replay_checks_both_proofs_without_submission(self):
        report = self.run_gate("replay")
        self.assertEqual(report["status"], "pass")
        self.assertEqual(len(report["proofs"]), 2)
        self.assertFalse(report["transactions"])
        self.assertEqual(len(report["steps"]), 18)
        work = self.root / "state/acceptance" / report["runId"]
        board_scenarios = json.loads((self.root / "board-scenarios").read_text())
        vacant = json.loads((work / "vacant-clear-scenarios.json").read_text())
        self.assertEqual(vacant["scenarios"][0]["privateState"], board_scenarios["scenarios"][0]["privateState"])
        for family in ("board", "scalar"):
            self.assertEqual(driver.digest(work / (family + " bundle $ literal") / "manifest.json"), report["packages"][family])

    def test_live_same_generic_calls_and_ledger_assertions(self):
        report = self.run_gate("devnet")
        self.assertEqual(report["status"], "pass")
        self.assertEqual(len(report["transactions"]), 5)
        self.assertEqual(len(report["reads"]), 9)
        self.assertEqual(len(report["steps"]), 42)
        self.assertEqual(len(report["observations"]), 3)
        self.assertEqual({row["operationId"] for row in report["observations"]}, {report["transactions"][0]["operationId"]})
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

    def test_bundle_preservation_and_observation_failures_are_rejected(self):
        for mode, fault, reason in (
                ("offline", "failed-rebuild-mutates", "Unexpected command exit code"),
                ("replay", "proof-mutates", "Unexpected command exit code"),
                ("devnet", "bare-wrong-address", "Transaction contract address mismatch"),
                ("devnet", "resume-mutates", "Resume changed the complete deployment result")):
            with self.subTest(fault=fault):
                report = self.run_gate(mode, fault)
                self.assertEqual(report["status"], "fail")
                self.assertEqual(report["failure"], reason)

    def test_bare_pending_and_failure_mock_stdout_stays_empty(self):
        gate = driver.Acceptance(self.args, mocked=True)
        gate.prepare()
        bundle = gate.bundle("board")
        for fault, code in (("pending", 7), ("bare-failure", 6)):
            (self.binary.parent / "fault").write_text(fault)
            result = gate.command("bare-negative-fixture", ["deploy", str(bundle)], expected=code,
                                  witness=self.args.witness_config, bare_address=True)
            self.assertIsNone(result)

    def test_no_raw_output_or_inherited_environment_in_evidence(self):
        with patch.dict(os.environ, {"CABOL_MIDNIGHT_RUNTIME_RUNNER": "private-needle", "NODE_OPTIONS": "private-needle"}):
            report = self.run_gate("devnet", "noisy")
        self.assertEqual(report["status"], "pass", report.get("failure"))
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
