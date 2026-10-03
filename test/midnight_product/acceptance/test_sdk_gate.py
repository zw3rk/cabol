"""SDK gate orchestration only: executable fixtures never import an SDK."""
import contextlib
import copy
import importlib.util
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

from test_driver import gate_fixture

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location("sdk_gate", ROOT / "scripts/test/midnight_product_sdk.py")
sdk = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(sdk)
GOOD_TAP = "TAP version 13\n" + "".join(f"ok {n} - fixture\n" for n in range(1, 7)) + "1..6\n# tests 6\n# pass 6\n# fail 0\n# cancelled 0\n# skipped 0\n# todo 0\n"


class SdkGateTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="sdk gate $() `literal` ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.repo = self.root / "checkout"
        (self.repo / ".git").mkdir(parents=True)
        self.store = self.root / "store"
        self.runtime = self.store / "runtime"
        self.runtime_root = self.runtime / "share/cabol/midnight"
        self.runtime_root.mkdir(parents=True)
        for name in ("loader.mjs", "runner.mjs"):
            source = self.repo / "runtime/midnight" / name
            source.parent.mkdir(parents=True, exist_ok=True)
            source.write_text("// source fixture\n")
            (self.runtime_root / name).write_bytes(source.read_bytes())
        for name in ("fs-ext.js", "build/Release/fs_ext.node"):
            path = self.runtime_root / "node_modules/fs-ext" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("native prerequisite fixture, never imported")
        for relative in ("test/midnight_product/runtime/test-lock-loader.mjs",
                         "test/midnight_product/deploy/sdk-prepare.test.mjs",
                         "test/midnight_product/contract-ops/sdk-offline.test.mjs",
                         "test/midnight_product/runtime/sdk-local-outcome.test.mjs"):
            path = self.repo / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("// fixture path only\n")
        self.cli = self.store / "compiler/bin/cabol"
        self.cli.parent.mkdir(parents=True)
        self.cli.write_text("#!" + sys.executable + "\n" + '''import hashlib,json,os,sys
from pathlib import Path
bundle=Path(sys.argv[2])
assert sys.argv[1]=='check' and sys.argv[3:]==['--json']
assert not any((p/'.git').exists() for p in (Path.cwd(),*Path.cwd().parents))
if (bundle/'bad').exists(): sys.exit(3)
assert not any(name in os.environ for name in ('NODE_OPTIONS','NODE_PATH','WALLET_SEED'))
result={'format':'cabol-bundle-check','version':1,'packageDigest':hashlib.sha256((bundle/'manifest.json').read_bytes()).hexdigest(),'artifactReady':True,'deploymentReady':True,'proofVerified':'not-requested','chainOutcome':'not-requested'}
if (bundle/'check-fault').exists(): result.update(json.loads((bundle/'check-fault').read_text()))
print(json.dumps(result))
''')
        self.cli.chmod(0o700)
        self.node = self.store / "node/bin/node"
        self.node.parent.mkdir(parents=True)
        self.node.write_text("#!" + sys.executable + "\n" + '''import json,os,sys,time
from pathlib import Path
root=Path(sys.argv[0]).parent.parent
(root/'started').write_text(str(os.getpid()))
(root/'invocation').write_text(json.dumps({'argv':sys.argv[1:],'env':dict(os.environ)}))
fault=(root/'fault').read_text() if (root/'fault').exists() else ''
if fault=='timeout': time.sleep(20)
if fault=='overflow': print('x'*(3*1024*1024)); time.sleep(20)
print('private-needle',file=sys.stderr)
print((root/'tap').read_text())
sys.exit(1 if fault=='exit' else 0)
''')
        self.node.chmod(0o700)
        (self.node.parent.parent / "tap").write_text(GOOD_TAP)
        (self.runtime_root / "node").symlink_to(self.node)
        self.state = self.root / "state"
        self.state.mkdir(mode=0o700)
        self.report = gate_fixture("offline", "devnet")
        self.report.update(installedCli=str(self.cli), installedCliSha256=sdk.acceptance.digest(self.cli))
        self.workspace = self.state / "acceptance" / self.report["runId"]
        self.workspace.mkdir(parents=True)
        for family in ("board", "scalar"):
            bundle = self.workspace / (family + " bundle $ literal")
            bundle.mkdir()
            (bundle / "manifest.json").write_text(json.dumps({"sourceDigestSha256": self.report["sources"][family]}))
            self.report["packages"][family] = sdk.acceptance.digest(bundle / "manifest.json")
        self.evidence = self.root / "offline.json"
        self.evidence.write_text(json.dumps(self.report))
        self.args = sdk.parser().parse_args(["--runtime-output", str(self.runtime), "--installed-cli", str(self.cli),
            "--state-dir", str(self.state), "--offline-evidence", str(self.evidence), "--timeout", "10"])
        for target, name, value in ((sdk, "ROOT", self.repo), (sdk.acceptance, "STORE", self.store)):
            patcher = patch.object(target, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def invoke(self):
        output = io.StringIO()
        try:
            with contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
                sdk.run(self.args)
        finally:
            self.assertNotIn("private-needle", output.getvalue())

    def assert_preflight_rejected(self):
        with self.assertRaises(sdk.acceptance.GateError):
            self.invoke()
        self.assertFalse((self.node.parent.parent / "started").exists())

    def test_six_pass_zero_skip_and_minimal_literal_argument_transport(self):
        with patch.dict(os.environ, {"NODE_OPTIONS": "private-needle", "NODE_PATH": "private-needle", "WALLET_SEED": "private-needle"}):
            self.invoke()
        invocation = json.loads((self.node.parent.parent / "invocation").read_text())
        self.assertEqual(invocation["argv"], ['--import', './test/midnight_product/runtime/test-lock-loader.mjs',
            '--test', '--test-reporter=tap', '--test-concurrency=1', 'test/midnight_product/deploy/sdk-prepare.test.mjs',
            'test/midnight_product/contract-ops/sdk-offline.test.mjs', 'test/midnight_product/runtime/sdk-local-outcome.test.mjs'])
        self.assertNotIn("private-needle", json.dumps(invocation))
        self.assertEqual(invocation["env"]["CABOL_MIDNIGHT_BOARD_BUNDLE"], str(self.workspace / "board bundle $ literal"))
        self.assertEqual(invocation["env"]["CABOL_MIDNIGHT_SCALAR_BUNDLE"], str(self.workspace / "scalar bundle $ literal"))

    def test_tap_skip_fail_cancel_missing_duplicate_and_exit_rejected(self):
        sdk.validate_tap(GOOD_TAP.encode(), 0)
        for key, value in (("pass 6", "pass 5"), ("skipped 0", "skipped 1"), ("fail 0", "fail 1"),
                           ("cancelled 0", "cancelled 1"), ("tests 6", "tests 5"), ("todo 0", "todo 1")):
            with self.subTest(key=key), self.assertRaises(sdk.acceptance.GateError):
                sdk.validate_tap(GOOD_TAP.replace(key, value).encode(), 0)
        for value in ("", GOOD_TAP + "# skipped 0\n", GOOD_TAP.replace("ok 1", "not ok 1"), GOOD_TAP.replace("1..6", "1..4")):
            with self.assertRaises(sdk.acceptance.GateError):
                sdk.validate_tap(value.encode(), 0)
        with self.assertRaises(sdk.acceptance.GateError):
            sdk.validate_tap(GOOD_TAP.encode(), 1)

    def test_node_skip_failure_output_limit_and_private_diagnostics(self):
        for fault, tap in (("", GOOD_TAP.replace("# skipped 0", "# skipped 1")),
                           ("exit", GOOD_TAP), ("overflow", GOOD_TAP)):
            (self.node.parent.parent / "fault").write_text(fault)
            (self.node.parent.parent / "tap").write_text(tap)
            with self.subTest(fault=fault), self.assertRaises(sdk.acceptance.GateError):
                self.invoke()
            pid = int((self.node.parent.parent / "started").read_text())
            with self.assertRaises(ProcessLookupError):
                os.killpg(pid, 0)

    def test_authoritative_check_readiness_and_package_binding_rejected(self):
        fault = self.workspace / "board bundle $ literal/check-fault"
        for key, value in (("artifactReady", False), ("deploymentReady", False),
                           ("proofVerified", "verified"), ("packageDigest", "0" * 64)):
            fault.write_text(json.dumps({key: value}))
            with self.subTest(key=key):
                self.assert_preflight_rejected()

    def test_report_mock_stale_wrong_binary_and_version_rejected(self):
        for key, value in (("evidenceKind", "mock-orchestration"), ("version", 1),
                           ("finishedEpochSeconds", 1), ("finishedEpochSeconds", int(time.time()) + 1000), ("installedCliSha256", "0" * 64), ("mode", "replay")):
            broken = copy.deepcopy(self.report)
            broken[key] = value
            self.evidence.write_text(json.dumps(broken))
            with self.subTest(key=key):
                self.assert_preflight_rejected()

    def test_runtime_source_mismatch_or_missing_native_dependency_rejected(self):
        loader = self.runtime_root / "loader.mjs"
        original = loader.read_bytes()
        loader.write_text("// stale runtime")
        self.assert_preflight_rejected()
        loader.write_bytes(original)
        (self.runtime_root / "node_modules/fs-ext/build/Release/fs_ext.node").unlink()
        self.assert_preflight_rejected()

    def test_bundle_digest_source_missing_or_authoritative_check_failure_rejected(self):
        bundle = self.workspace / "board bundle $ literal"
        manifest = bundle / "manifest.json"
        original = manifest.read_bytes()
        manifest.write_text('{}')
        self.assert_preflight_rejected()
        self.report["packages"]["board"] = sdk.acceptance.digest(manifest)
        self.evidence.write_text(json.dumps(self.report))
        self.assert_preflight_rejected()  # Correct bytes, wrong source binding.
        manifest.write_bytes(original)
        self.report["packages"]["board"] = sdk.acceptance.digest(manifest)
        self.evidence.write_text(json.dumps(self.report))
        (bundle / "bad").touch()
        self.assert_preflight_rejected()
        manifest.unlink()
        self.assert_preflight_rejected()

    def test_bundle_path_escape_and_nonprivate_state_rejected(self):
        scalar = self.workspace / "scalar bundle $ literal"
        moved = self.root / "outside-bundle"
        scalar.rename(moved)
        scalar.symlink_to(moved, target_is_directory=True)
        self.assert_preflight_rejected()
        scalar.unlink()
        moved.rename(scalar)
        self.state.chmod(0o755)
        self.assert_preflight_rejected()

    def test_node_deadline_stops_owned_process(self):
        (self.node.parent.parent / "fault").write_text("timeout")
        with self.assertRaises(sdk.acceptance.GateError):
            sdk.command([str(self.node)], self.root, {}, time.monotonic() - 1)
        self.assertFalse((self.node.parent.parent / "started").exists())
        start = time.monotonic()
        with self.assertRaises(sdk.acceptance.GateError):
            sdk.command([str(self.node)], self.root, {"PATH": "/usr/bin:/bin"}, start + 1)
        self.assertLess(time.monotonic() - start, 8)
        pid = int((self.node.parent.parent / "started").read_text())
        with self.assertRaises(ProcessLookupError):
            os.killpg(pid, 0)


if __name__ == '__main__':
    unittest.main()
