"""SDK gate orchestration only: executable fixtures never import an SDK."""
import contextlib
import copy
import importlib.util
import io
import json
import os
import signal
import shutil
import subprocess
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


def install_signal_fixture(binary, root):
    """Wrap only a disposable Python mock; never launch an SDK or native tool."""
    first, body = binary.read_text().split("\n", 1)
    prefix = """import os,signal,sys,time
from pathlib import Path
signal_root=Path(%r)
def finish_mock(signum, frame):
    (signal_root/'signal-cleanup').touch()
    time.sleep(0.7)
    raise SystemExit(0)
signal.signal(signal.SIGTERM, finish_mock)
(signal_root/'signal-ready').write_text(str(os.getpid()))
if (signal_root/'signal-mode').read_text()=='external':
    print('PRIVATE_SIGNAL_FIXTURE',file=sys.stderr,flush=True)
    while True: time.sleep(0.1)
""" % str(root)
    binary.write_text(first + "\n" + prefix + body)


def probe_entry_signals(case, argv, root, signum=None):
    """Exercise a real helper entry path with marked mock executables only."""
    for name in ('signal-ready', 'signal-cleanup'):
        (root / name).unlink(missing_ok=True)
    (root / 'signal-mode').write_text('external' if signum else 'normal')
    child_pid = None
    parent = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                              env={'PATH': '/usr/bin:/bin'}, start_new_session=True)
    unrelated = subprocess.Popen([sys.executable, '-B', '-c', 'import time; time.sleep(20)'],
                                 env={'PATH': '/usr/bin:/bin'}, start_new_session=True)
    try:
        deadline = time.monotonic() + 10
        while not (root / 'signal-ready').exists() and time.monotonic() < deadline:
            case.assertIsNone(parent.poll(), 'helper exited before marked mock startup')
            time.sleep(0.02)
        child_pid = int((root / 'signal-ready').read_text())
        started = time.monotonic()
        if signum:
            parent.send_signal(signum)
            # A child acknowledgement establishes that repeated signals arrive
            # during cleanup, not merely before its first polling checkpoint.
            while not (root / 'signal-cleanup').exists() and parent.poll() is None and time.monotonic() - started < 4:
                time.sleep(0.01)
            for repeated in (signal.SIGINT, signal.SIGTERM, signal.SIGINT):
                if parent.poll() is None:
                    parent.send_signal(repeated)
                time.sleep(0.04)
        out, err = parent.communicate(timeout=8)
        case.assertLess(time.monotonic() - started, 5, 'cleanup exceeded outer kill-after grace')
        with case.assertRaises(ProcessLookupError, msg='owned process group survived external termination'):
            os.killpg(child_pid, 0)
        case.assertEqual(parent.returncode, 1 if signum else 0)
        if signum:
            case.assertTrue((root / 'signal-cleanup').exists(), 'graceful cleanup was bypassed')
        case.assertNotIn(b'PRIVATE_SIGNAL_FIXTURE', out + err)
        case.assertNotIn(b'Traceback', out + err)
        case.assertIsNone(unrelated.poll(), 'unrelated mock was signalled')
    finally:
        # RED runs deliberately demonstrate an orphan. Reap only recorded groups.
        if parent.poll() is None:
            parent.kill()
        parent.communicate(timeout=5)
        if child_pid:
            try:
                os.killpg(child_pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
        unrelated.terminate()
        unrelated.wait(timeout=5)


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

    def entry_argv(self):
        code = """import importlib.util,sys
from pathlib import Path
spec=importlib.util.spec_from_file_location('sdk',sys.argv[1]); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.ROOT=Path(sys.argv[2]); m.acceptance.STORE=Path(sys.argv[3])
try: m.run(m.parser().parse_args(sys.argv[4:]))
except m.acceptance.GateError:
    print('SDK gate failed: external termination',file=sys.stderr)
    raise SystemExit(1)
"""
        return [sys.executable, '-B', '-c', code, str(ROOT / 'scripts/test/midnight_product_sdk.py'),
                str(self.repo), str(self.store), '--runtime-output', str(self.runtime), '--installed-cli', str(self.cli),
                '--state-dir', str(self.state), '--offline-evidence', str(self.evidence), '--timeout', '10']

    def test_entry_normal_completion_leaves_no_owned_group(self):
        install_signal_fixture(self.node, self.root)
        probe_entry_signals(self, self.entry_argv(), self.root)

    def test_entry_sigterm_sigint_and_repeated_signals_unwind_cleanup(self):
        install_signal_fixture(self.node, self.root)
        for signum in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=signum):
                probe_entry_signals(self, self.entry_argv(), self.root, signum)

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


class SignalGuardTests(unittest.TestCase):
    def test_library_scopes_restore_previous_handlers_on_success_and_failure(self):
        previous = {sig: signal.getsignal(sig) for sig in (signal.SIGTERM, signal.SIGINT)}
        marker = lambda signum, frame: None
        try:
            for sig in previous:
                signal.signal(sig, marker)
            with sdk.termination_guard():
                with sdk.termination_guard():
                    self.assertIsNot(signal.getsignal(signal.SIGTERM), marker)
            for sig in previous:
                self.assertIs(signal.getsignal(sig), marker)
            with self.assertRaises(sdk.acceptance.GateError):
                with sdk.termination_guard():
                    os.kill(os.getpid(), signal.SIGTERM)
                    os.kill(os.getpid(), signal.SIGINT)
            for sig in previous:
                self.assertIs(signal.getsignal(sig), marker)
            with self.assertRaisesRegex(RuntimeError, 'mock error'):
                with sdk.termination_guard():
                    raise RuntimeError('mock error')
            for sig in previous:
                self.assertIs(signal.getsignal(sig), marker)
        finally:
            for sig, handler in previous.items():
                signal.signal(sig, handler)

    def test_equal_outer_and_inner_ten_second_deadlines_leave_no_owned_group(self):
        with tempfile.TemporaryDirectory(prefix='signal outer mock ') as root:
            marker = Path(root) / 'pid'
            code = """import importlib.util,sys,time
from pathlib import Path
spec=importlib.util.spec_from_file_location('sdk',sys.argv[1]); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
child="import os,sys,time; from pathlib import Path; Path(sys.argv[1]).write_text(str(os.getpid())); time.sleep(30)"
try: m.command([sys.executable,'-B','-c',child,sys.argv[2]],Path.cwd(),{'PATH':'/usr/bin:/bin'},time.monotonic()+10)
except m.acceptance.GateError: print('SDK gate failed: external termination'); raise SystemExit(1)
"""
            timeout = shutil.which('timeout')
            self.assertIsNotNone(timeout, 'bounded test runner requires timeout')
            started = time.monotonic()
            try:
                result = subprocess.run([timeout, '--kill-after=5s', '10', sys.executable, '-B', '-c', code,
                                         str(ROOT / 'scripts/test/midnight_product_sdk.py'), str(marker)],
                                        env={'PATH': '/usr/bin:/bin'}, capture_output=True, timeout=18)
                self.assertEqual(result.returncode, 124)
                self.assertLess(time.monotonic() - started, 15)
                with self.assertRaises(ProcessLookupError):
                    os.killpg(int(marker.read_text()), 0)
                self.assertNotIn(b'Traceback', result.stdout + result.stderr)
            finally:
                if marker.exists():
                    try:
                        os.killpg(int(marker.read_text()), signal.SIGKILL)
                    except ProcessLookupError:
                        pass


if __name__ == '__main__':
    unittest.main()
