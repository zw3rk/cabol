"""Mock orchestration only; no compiler, native build, proof or SDK is run."""
import importlib.util
import json
import os
import signal
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

from test_sdk_gate import install_signal_fixture, probe_entry_signals

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location("compatibility", ROOT / "scripts/test/midnight_product_compatibility.py")
gate = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(gate)

PREFIX = "2026-10-03T01:02:03+00:00 00 "
PATHS = ["Midnight backend:41:selected $() `literal`", "Midnight backend:52:group:9:one",
         "Midnight backend:52:group:17:two", "Midnight backend:99:unselected"]
LEAVES = (("selected $() `literal`",),)
GROUPS = ("group",)


def log(paths=PATHS, selected=PATHS[:3]):
    rows = ["I: Start testing.", "I: Summary:"]
    rows += ["I: Test " + path + " is successful." if path in selected else
             "W: Skip test " + path + ": Test disabled." for path in paths]
    rows += [f"I: Ran: {len(paths)} tests in: 0.01 seconds.", f"I: Cases: {len(paths)}.",
             f"I: Tried: {len(paths)}.", "I: Errors: 0.", "I: Failures: 0.",
             f"I: Skip: {len(paths) - len(selected)}.", "I: Todo: 0.", "I: Timeout: 0."]
    return ("\n".join(PREFIX + row for row in rows) + "\n").encode()


class SelectionTests(unittest.TestCase):
    def select(self, paths=PATHS):
        return gate.select_tests("\n".join(paths).encode(), LEAVES, GROUPS)

    def test_stable_labels_resolve_current_indices_and_all_group_leaves(self):
        self.assertEqual(self.select(), (PATHS, PATHS[:3]))
        moved = [p.replace(":41:", ":8:").replace(":52:", ":100:") for p in PATHS]
        self.assertEqual(self.select(moved), (moved, moved[:3]))

    def test_nested_leaf_is_exact(self):
        self.assertEqual(gate.select_tests("\n".join(PATHS).encode(), (("group", "one"),), ()),
                         (PATHS, [PATHS[1]]))

    def test_missing_ambiguous_duplicate_or_noisy_listing_is_rejected(self):
        for paths in (PATHS[1:], [PATHS[0], PATHS[-1]], PATHS + [PATHS[0]],
                      PATHS + [PATHS[0].replace(":41:", ":42:")],
                      PATHS + [PATHS[1].replace(":52:", ":53:")], PATHS + ["noise"], []):
            with self.subTest(paths=paths), self.assertRaises(gate.GateError):
                self.select(paths)

    def test_configured_sources_are_existing_named_cases_and_groups(self):
        source = (ROOT / "test/test_midnight.ml").read_text()
        for labels in gate.LEAVES:
            self.assertIn('"' + labels[-1] + '"', source)
        for label in gate.GROUPS:
            self.assertIn('"' + label + '"', source)


class ResultTests(unittest.TestCase):
    def test_deselection_is_reported_separately_from_success(self):
        gate.validate_results(log(), 0, PATHS, PATHS[:3])
        gate.validate_results(log(PATHS, PATHS), 0, PATHS, PATHS)

    def test_runtime_nonzero_fails_even_with_success_log(self):
        with self.assertRaises(gate.GateError):
            gate.validate_results(log(), 1, PATHS, PATHS[:3])

    def test_selected_skip_failure_error_timeout_todo_or_absence_fails(self):
        good = log()
        success = ("I: Test " + PATHS[0] + " is successful.").encode()
        for status in ("W: Skip test " + PATHS[0] + ": unavailable.",
                       "W: Skip test " + PATHS[0] + ": Test disabled.",
                       "E: Test " + PATHS[0] + " has failed.",
                       "E: Test " + PATHS[0] + " exited with an error.",
                       "E: Test " + PATHS[0] + " timed out after 1.0s",
                       "W: TODO test " + PATHS[0] + ": pending.", ""):
            with self.subTest(status=status), self.assertRaises(gate.GateError):
                gate.validate_results(good.replace(success, status.encode()), 0, PATHS, PATHS[:3])

    def test_wrong_totals_duplicates_extra_success_and_truncation_fail(self):
        good = log()
        for bad in (good.replace(b"I: Skip: 1.", b"I: Skip: 0."),
                    good.replace(b"I: Cases: 4.", b"I: Cases: 3."),
                    good.replace(b"I: Tried: 4.", b"I: Tried: 3."),
                    good.replace(b"I: Errors: 0.", b"I: Errors: 1."),
                    good.replace(b"I: Failures: 0.", b"I: Failures: 1."),
                    good.replace(b"I: Todo: 0.", b"I: Todo: 1."),
                    good.replace(b"I: Timeout: 0.", b"I: Timeout: 1."),
                    good.replace(b"I: Ran: 4 tests", b"I: Ran: 3 tests"),
                    good + good, good.replace(b"I: Summary:", b"I: no summary"),
                    good.replace(PATHS[1].encode(), PATHS[0].encode()),
                    log(PATHS, PATHS), good[:-25]):
            with self.subTest(bad=bad), self.assertRaises(gate.GateError):
                gate.validate_results(bad, 0, PATHS, PATHS[:3])

    def test_noisy_output_cannot_turn_failure_into_success(self):
        noisy = b"noise and private mock marker\nOK\n" + log() + b"diagnostic noise\n"
        gate.validate_results(noisy, 0, PATHS, PATHS[:3])
        with self.assertRaises(gate.GateError):
            gate.validate_results(b"OK\nRan: 4 tests in: 0.01 seconds.\n", 0, PATHS, PATHS[:3])


class MockProcessTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="compatibility $() `literal` ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.binary = self.root / "mock OUnit $() runner"
        self.binary.write_text("#!" + sys.executable + "\n" + '''# Marked mock: never executes a compiler or proof tool.
import json,os,sys,time
from pathlib import Path
root=Path(sys.argv[0]).parent
with (root/'argv.jsonl').open('a') as stream: stream.write(json.dumps(sys.argv[1:])+'\\n')
assert not any(key in os.environ for key in ('WALLET_SEED','NODE_OPTIONS','OUNIT_ONLY_TEST','CABOL_MIDNIGHT_COMPACT_TOOL'))
assert Path(os.environ['HOME']).is_dir() and Path(os.environ['TMPDIR']).is_dir()
fault=(root/'fault').read_text() if (root/'fault').exists() else ''
if fault=='timeout':
    (root/'pid').write_text(str(os.getpid()))
    time.sleep(20)
if fault=='overflow':
    print('x'*(3*1024*1024),flush=True)
    time.sleep(20)
if '-list-test' in sys.argv:
    print((root/'listing').read_text(),end='')
    sys.exit(1 if fault=='list-exit' else 0)
assert '-runner' in sys.argv and sys.argv[sys.argv.index('-runner')+1]=='sequential'
assert '-verbose' in sys.argv and sys.argv[sys.argv.index('-verbose')+1]=='true'
assert [sys.argv[i+1] for i,a in enumerate(sys.argv) if a=='-only-test']==json.loads((root/'selected').read_text())
print('private mock stderr marker',file=sys.stderr)
sys.stdout.buffer.write((root/'results').read_bytes())
sys.exit(1 if fault=='run-exit' else 0)
''')
        self.binary.chmod(0o700)
        (self.root / "listing").write_text("\n".join(PATHS) + "\n")
        (self.root / "selected").write_text(json.dumps(PATHS[:3]))
        (self.root / "results").write_bytes(log())

    def run_gate(self, timeout=5):
        with patch.object(gate, "LEAVES", LEAVES), patch.object(gate, "GROUPS", GROUPS):
            return gate.run(self.binary, timeout)

    def test_literal_argv_minimal_environment_and_truthful_counts(self):
        with patch.dict(os.environ, {"WALLET_SEED": "mock-only", "NODE_OPTIONS": "mock-only",
                                   "OUNIT_ONLY_TEST": "mock-only", "CABOL_MIDNIGHT_COMPACT_TOOL": "mock-only"}):
            with patch.object(gate.sdk, "command", wraps=gate.sdk.command) as command:
                self.assertEqual(self.run_gate(), (3, 1))
            self.assertEqual(command.call_args_list[0].args[3], command.call_args_list[1].args[3])
            for call in command.call_args_list:
                self.assertEqual(set(call.args[2]), {"PATH", "HOME", "TMPDIR", "LANG", "LC_ALL"})
        calls = [json.loads(line) for line in (self.root / "argv.jsonl").read_text().splitlines()]
        self.assertEqual(calls[0], ["-list-test"])
        self.assertIn(PATHS[0], calls[1])
        self.assertIn("-no-output-file", calls[1])
        self.assertIn("-no-cache-filename", calls[1])

    def test_missing_selection_stops_before_run(self):
        (self.root / "listing").write_text(PATHS[-1] + "\n")
        with self.assertRaises(gate.GateError):
            self.run_gate()
        self.assertEqual(len((self.root / "argv.jsonl").read_text().splitlines()), 1)

    def test_process_failures_and_selected_skip_are_rejected(self):
        for fault in ("list-exit", "run-exit"):
            (self.root / "fault").write_text(fault)
            with self.subTest(fault=fault), self.assertRaises(gate.GateError):
                self.run_gate()
        (self.root / "fault").unlink()
        (self.root / "results").write_bytes(log(PATHS, PATHS[1:3]))
        with self.assertRaises(gate.GateError):
            self.run_gate()

    def test_deadline_and_noisy_overflow_stop_owned_child(self):
        for fault in ("timeout", "overflow"):
            (self.root / "fault").write_text(fault)
            start = time.monotonic()
            with self.subTest(fault=fault), self.assertRaises(gate.GateError):
                self.run_gate(timeout=1)
            self.assertLess(time.monotonic() - start, 8)
        pid = int((self.root / "pid").read_text())
        with self.assertRaises(ProcessLookupError):
            os.kill(pid, 0)

    def test_expired_deadline_never_launches(self):
        with patch.object(gate.sdk.subprocess, "Popen") as launch:
            with self.assertRaises(gate.GateError):
                gate.sdk.command([str(self.binary)], self.root, {"PATH": os.environ["PATH"]},
                                 time.monotonic() - 1)
            launch.assert_not_called()

    def test_timeout_leaves_unrelated_owned_fixture_running(self):
        unrelated = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(20)"],
                                     env={"PATH": os.environ["PATH"]}, start_new_session=True)
        try:
            (self.root / "fault").write_text("timeout")
            with self.assertRaises(gate.GateError):
                self.run_gate(timeout=1)
            self.assertIsNone(unrelated.poll())
        finally:
            unrelated.terminate()
            unrelated.wait(timeout=5)

    def test_invalid_timeout_never_launches(self):
        for value in (0, -1, True, float('inf')):
            with self.subTest(value=value), self.assertRaises(gate.GateError):
                self.run_gate(value)
        self.assertFalse((self.root / "argv.jsonl").exists())

    def entry_argv(self):
        code = """import importlib.util,json,sys
spec=importlib.util.spec_from_file_location('gate',sys.argv[1]); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.LEAVES=tuple(tuple(row) for row in json.loads(sys.argv[2])); m.GROUPS=tuple(json.loads(sys.argv[3]))
sys.argv=sys.argv[:1]+sys.argv[4:]
raise SystemExit(m.main())
"""
        return [sys.executable, '-B', '-c', code, str(ROOT / 'scripts/test/midnight_product_compatibility.py'),
                json.dumps(LEAVES), json.dumps(GROUPS), '--binary', str(self.binary), '--timeout', '10']

    def test_entry_normal_completion_leaves_no_owned_group(self):
        install_signal_fixture(self.binary, self.root)
        probe_entry_signals(self, self.entry_argv(), self.root)

    def test_entry_sigterm_sigint_and_repeated_signals_unwind_cleanup(self):
        install_signal_fixture(self.binary, self.root)
        for signum in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=signum):
                probe_entry_signals(self, self.entry_argv(), self.root, signum)

    def test_cli_failure_does_not_publish_child_output(self):
        # The default real selection is absent from this marked mock listing.
        result = subprocess.run([sys.executable, str(ROOT / "scripts/test/midnight_product_compatibility.py"),
                                 "--binary", str(self.binary), "--timeout", "5"],
                                capture_output=True, text=True, timeout=10,
                                env={"PATH": os.environ["PATH"]})
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("private mock", result.stdout + result.stderr)
        self.assertIn("compatibility gate failed", result.stderr)


if __name__ == "__main__":
    unittest.main()
