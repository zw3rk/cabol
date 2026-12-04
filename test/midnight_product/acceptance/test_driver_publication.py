"""Late writer failures must not publish admissible mock pass evidence."""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest

import test_driver_signals as mocks

driver = mocks.driver
EXISTING = b'preexisting evidence: must remain byte-identical\n'


def fixture_main(place, fault, entry):
    output = place / "report.json"
    actual_open, actual_dump = Path.open, driver.json.dump
    original_acceptance = driver.Acceptance
    instances = []
    armed = False

    class TrackedAcceptance(original_acceptance):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, **kwargs)
            instances.append(self)

    def pause():
        (place / "fault-ready").touch()
        mocks.wait_file(place / "fault-release")

    class FileProxy:
        def __init__(self, stream):
            self.stream = stream

        def __getattr__(self, name):
            return getattr(self.stream, name)

        def __enter__(self):
            return self

        def __exit__(self, *args):
            # Flush/close succeeds first: the resulting complete JSON really is
            # admissible unless the writer retracts its owned file on failure.
            result = self.stream.__exit__(*args)
            if fault == "close":
                pause()
                raise OSError(28, "mock final close failure")
            return result

        def write(self, text):
            if fault == "newline" and armed and text == "\n":
                pause()
                raise OSError(28, "mock no space for final newline")
            return self.stream.write(text)

    def open_file(path, *args, **kwargs):
        if path == output and args and args[0] == "x":
            if fault == "collision":
                with actual_open(path, "wb") as stream:
                    stream.write(EXISTING)
            return FileProxy(actual_open(path, *args, **kwargs))
        return actual_open(path, *args, **kwargs)

    def dump(value, stream, **kwargs):
        nonlocal armed
        result = actual_dump(value, stream, **kwargs)
        if str(stream.name) == str(output):
            armed = True  # Ignore json.dump's own formatting newlines.
        return result

    def previous_handler(_signum, _frame):
        pass

    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, previous_handler)
    previous = {sig: signal.getsignal(sig) for sig in (signal.SIGTERM, signal.SIGINT)}
    driver.Acceptance = TrackedAcceptance
    Path.open, driver.json.dump = open_file, dump
    result = {}
    try:
        result["code"] = mocks.fixture_main(place, "normal", entry)
    except (OSError, driver.GateError) as error:
        result["exception"] = type(error).__name__
    finally:
        Path.open, driver.json.dump = actual_open, actual_dump
        result["restored"] = all(signal.getsignal(sig) == prior for sig, prior in previous.items())
        result["contextReset"] = driver._termination.get() is None
        result["operationIds"] = [row.get("operationId") for gate in instances for row in gate.report["steps"]]
        (place / "result.json").write_text(json.dumps(result))


class PublicationTests(unittest.TestCase):
    def exercise(self, fault, entry, sig=None):
        with tempfile.TemporaryDirectory(prefix="mock publication fault ") as tmp:
            place = Path(tmp).resolve()
            output = place / "report.json"
            if fault == "preexisting":
                output.write_bytes(EXISTING)
            process = subprocess.Popen([sys.executable, "-B", str(Path(__file__).resolve()),
                                        "--fixture", str(place), fault, entry],
                                       env=mocks.ENV, start_new_session=True,
                                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            owned = None
            try:
                if fault in ("newline", "close"):
                    mocks.wait_file(place / "fault-ready")
                    if sig is not None:
                        process.send_signal(sig)
                    (place / "fault-release").touch()
                stdout, stderr = process.communicate(timeout=8)
                self.assertEqual(process.returncode, 0, (stdout + stderr).decode())
                result = json.loads((place / "result.json").read_text())
                self.assertTrue(result["restored"])
                self.assertTrue(result["contextReset"])
                if fault != "preexisting":
                    owned = int((place / "owned").read_text())
                    self.assertTrue(mocks.absent(owned), "Known owned group survived")
                    self.assertIn(mocks.OPERATION, result["operationIds"])
                else:
                    self.assertFalse((place / "owned").exists(), "Existing evidence must stop execution")
                if fault == "normal":
                    self.assertEqual(result["code"], 0)
                    report = json.loads(output.read_text())
                    driver.validate_gate_report(report, evidence_kind="mock-orchestration")
                    self.assertEqual(output.stat().st_mode & 0o777, 0o600)
                else:
                    if entry == "main":
                        self.assertEqual(result["code"], 1)
                    else:
                        self.assertIn(result["exception"], ("OSError", "FileExistsError", "GateError"))
                    if fault in ("preexisting", "collision"):
                        self.assertEqual(output.read_bytes(), EXISTING)
                    elif output.exists():
                        # A parseable complete pass is the precise regression.
                        report = json.loads(output.read_text())
                        with self.assertRaises(driver.GateError):
                            driver.validate_gate_report(report, evidence_kind="mock-orchestration")
            finally:
                if process.poll() is None:
                    os.killpg(process.pid, signal.SIGKILL)
                process.communicate(timeout=2)
                if owned is None and (place / "owned").exists():
                    owned = int((place / "owned").read_text())
                if owned is not None and not mocks.absent(owned):
                    os.killpg(owned, signal.SIGKILL)

    def test_normal_publication_is_private_and_admissible(self):
        for entry in ("main", "run"):
            with self.subTest(entry=entry):
                self.exercise("normal", entry)

    def test_final_newline_failure_never_leaves_admissible_pass(self):
        for entry in ("main", "run"):
            for sig in (None, signal.SIGTERM, signal.SIGINT):
                with self.subTest(entry=entry, signal=sig):
                    self.exercise("newline", entry, sig)

    def test_close_failure_never_leaves_admissible_pass(self):
        for entry in ("main", "run"):
            for sig in (None, signal.SIGTERM, signal.SIGINT):
                with self.subTest(entry=entry, signal=sig):
                    self.exercise("close", entry, sig)

    def test_existing_evidence_and_exclusive_open_collision_are_preserved(self):
        for fault in ("preexisting", "collision"):
            for entry in ("main", "run"):
                with self.subTest(fault=fault, entry=entry):
                    self.exercise(fault, entry)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--fixture":
        fixture_main(Path(sys.argv[2]), sys.argv[3], sys.argv[4])
    else:
        unittest.main()
