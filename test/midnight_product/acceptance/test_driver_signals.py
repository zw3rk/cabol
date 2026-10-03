"""Bounded source/mock controls: these reports never qualify an installed gate."""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
import unittest

import test_driver as fixtures

driver = fixtures.driver
OPERATION = "11111111-1111-4111-8111-111111111111"
ENV = {"PATH": "/usr/bin:/bin", "LANG": "C", "LC_ALL": "C"}


def wait_file(path, seconds=4):
    deadline = time.monotonic() + seconds
    while not path.exists():
        if time.monotonic() >= deadline:
            raise AssertionError("Mock rendezvous timed out: " + path.name)
        time.sleep(0.005)


def absent(group):
    try:
        os.killpg(group, 0)
        return False
    except ProcessLookupError:
        return True
    except PermissionError:
        return False


def fixture_main(place, point, entry):
    """Run real entry/run/command paths with one owned Python mock only."""
    from types import SimpleNamespace
    args = SimpleNamespace(mode="offline", network="devnet", output=str(place / "report.json"),
                           command_timeout=5, total_timeout=10)
    actual_spawn, actual_write = driver.subprocess.Popen, driver.write_json
    previous = {sig: signal.getsignal(sig) for sig in (signal.SIGTERM, signal.SIGINT)}

    def rendezvous(name):
        (place / name).touch()
        wait_file(place / (name + "-release"))

    child_source = '''import os,signal,sys,time
from pathlib import Path
place=Path(sys.argv[1])
def stop(signum,frame):
 (place/'cleaning').touch()
 if sys.argv[2]=='cleanup':
  deadline=time.monotonic()+3
  while not (place/'cleaning-release').exists() and time.monotonic()<deadline:time.sleep(.005)
 raise SystemExit(0)
signal.signal(signal.SIGTERM,stop)
print('Operation: 11111111-1111-4111-8111-111111111111',file=sys.stderr,flush=True)
(place/'ready').touch()
if sys.argv[2] in ('normal','publish-before','publish-after','publish-dump'):print('{}',flush=True)
else:time.sleep(20)
'''

    def spawn(_argv, **kwargs):
        child = actual_spawn([sys.executable, "-B", "-c", child_source, str(place), point], **kwargs)
        owned_pending = place / "owned.tmp"
        owned_pending.write_text(str(child.pid))
        owned_pending.replace(place / "owned")
        wait_file(place / "ready")
        if point == "spawn":
            rendezvous("spawn")
        return child

    def write(path, value):
        if path == Path(args.output) and point == "publish-before":
            rendezvous("publishing")
        actual_write(path, value)
        if path == Path(args.output) and point == "publish-after":
            rendezvous("publishing")

    actual_dump = driver.json.dump

    def dump(value, stream, **kwargs):
        # Signal after serialization has begun, not just before opening a file.
        if point == "publish-dump" and str(stream.name) == args.output and not (place / "publishing").exists():
            rendezvous("publishing")
        return actual_dump(value, stream, **kwargs)

    class MockAcceptance(driver.Acceptance):
        def __init__(self, parsed):
            super().__init__(parsed, mocked=True)

        def execute(self):
            self.binary = Path(sys.executable)
            self.work = self.state = place
            self.profile_path = place / "unused-profile"
            self.env = ENV
            self.report = fixtures.gate_fixture("offline", "devnet")
            self.report.update(status="fail", evidenceKind="mock-orchestration", steps=[])
            # Known operation identity must survive even before any pipe read.
            self.command("board-source-check", ["transaction", OPERATION])
            self.report["steps"].extend(fixtures.gate_fixture("offline", "devnet")["steps"][1:])

    driver.subprocess.Popen = spawn
    driver.write_json = write
    driver.json.dump = dump
    driver.Acceptance = MockAcceptance
    driver.parser = lambda: SimpleNamespace(parse_args=lambda: args)
    if entry == "main":
        result = driver.main()
    elif entry == "command":
        gate = MockAcceptance(args)
        try:
            gate.execute()
            gate.report["status"] = "pass"
        except (driver.GateError, KeyboardInterrupt):
            gate.report["status"] = "fail"
        actual_write(Path(args.output), gate.report)
        result = 0 if gate.report["status"] == "pass" else 1
    else:
        report = MockAcceptance(args).run()
        assert report == json.loads(Path(args.output).read_text()), "Returned and published reports differ"
        result = 0 if report["status"] == "pass" else 1
    (place / "restored").write_text(json.dumps(all(signal.getsignal(sig) == prior for sig, prior in previous.items())))
    return result


class DriverSignalTests(unittest.TestCase):
    def exercise(self, point, sig=None, *, entry="main", outer=False):
        with tempfile.TemporaryDirectory(prefix="mock acceptance signals ") as tmp:
            place = Path(tmp).resolve()
            unrelated = subprocess.Popen([sys.executable, "-B", "-c", "import time;time.sleep(30)"],
                                         env=ENV, start_new_session=True, stdout=subprocess.DEVNULL,
                                         stderr=subprocess.DEVNULL)
            command = [sys.executable, "-B", str(Path(__file__).resolve()), "--fixture", str(place), point, entry]
            if outer:
                import shutil
                timeout = shutil.which("timeout")
                self.assertIsNotNone(timeout)
                command = [timeout, "--kill-after=5s", "1", *command]
            process = subprocess.Popen(command, env=ENV, start_new_session=True,
                                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            owned = None
            try:
                wait_file(place / "owned")
                owned = int((place / "owned").read_text())
                wait_file(place / "ready")
                if sig is not None:
                    if point == "spawn":
                        wait_file(place / "spawn")
                        process.send_signal(sig)
                        (place / "spawn-release").touch()
                    elif point.startswith("publish"):
                        wait_file(place / "publishing")
                        process.send_signal(sig)
                        (place / "publishing-release").touch()
                    else:
                        # Wait until the driver has read stderr. The child stays
                        # live until the external signal, not a fixture deadline.
                        time.sleep(0.05)
                        process.send_signal(sig)
                        if point == "cleanup":
                            wait_file(place / "cleaning")
                            for _ in range(3):
                                process.send_signal(sig)
                                time.sleep(0.01)
                            (place / "cleaning-release").touch()
                stdout, stderr = process.communicate(timeout=8)
                self.assertEqual(stderr, b"", stderr.decode())
                group_absent = absent(owned)
                self.assertTrue(group_absent, "Owned mock group survived: " + str(owned))
                self.assertIsNone(unrelated.poll(), "Unrelated mock was stopped")
                self.assertEqual(process.returncode, 124 if outer else (0 if point == "normal" else 1),
                                 (stdout + stderr).decode())
                report = json.loads((place / "report.json").read_text())
                self.assertEqual(report["evidenceKind"], "mock-orchestration")
                self.assertEqual(report["status"], "pass" if point == "normal" else "fail")
                self.assertEqual(report["steps"][0]["operationId"], OPERATION)
                self.assertTrue(report["steps"][0]["ownedProcessGroupStopped"])
                self.assertTrue(json.loads((place / "restored").read_text()), "Prior handlers were not restored")
                if point == "normal":
                    driver.validate_gate_report(report, evidence_kind="mock-orchestration")
                else:
                    with self.assertRaises(driver.GateError):
                        driver.validate_gate_report(report, evidence_kind="mock-orchestration")
            finally:
                if process.poll() is None:
                    os.killpg(process.pid, signal.SIGKILL)
                process.communicate(timeout=2)
                unrelated.terminate()
                unrelated.wait(timeout=2)
                if owned is None and (place / "owned").exists():
                    owned = int((place / "owned").read_text())
                if owned is not None and not absent(owned):
                    os.killpg(owned, signal.SIGKILL)
                    deadline = time.monotonic() + 2
                    while not absent(owned) and time.monotonic() < deadline:
                        time.sleep(0.01)
                    self.assertTrue(absent(owned), "Fixture cleanup failed")

    def test_normal_completion_and_prior_handlers(self):
        for entry in ("main", "run", "command"):
            with self.subTest(entry=entry):
                self.exercise("normal", entry=entry)

    def test_external_term_and_int_stop_owned_group(self):
        for sig in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=sig):
                self.exercise("running", sig)

    def test_spawn_registration_window(self):
        for sig in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=sig):
                self.exercise("spawn", sig)

    def test_repeated_signals_during_owned_cleanup(self):
        for sig in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=sig):
                self.exercise("cleanup", sig)

    def test_publication_windows_never_pass(self):
        for point in ("publish-before", "publish-dump", "publish-after"):
            for sig in (signal.SIGTERM, signal.SIGINT):
                with self.subTest(point=point, signal=sig):
                    self.exercise(point, sig)

    def test_direct_run_signal_restores_handlers(self):
        for sig in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=sig):
                self.exercise("spawn", sig, entry="run")

    def test_direct_command_signal_restores_handlers(self):
        for sig in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=sig):
                self.exercise("spawn", sig, entry="command")

    def test_outer_timeout_stops_owned_group(self):
        self.exercise("outer", outer=True)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--fixture":
        raise SystemExit(fixture_main(Path(sys.argv[2]), sys.argv[3], sys.argv[4]))
    unittest.main()
