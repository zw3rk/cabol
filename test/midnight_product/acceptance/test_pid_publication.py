"""Exercise the real signal-fixture producer while its PID write is paused."""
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


def fixture_main(place, pause, entry):
    actual_open, actual_spawn = Path.open, subprocess.Popen

    def spawn(*args, **kwargs):
        child = actual_spawn(*args, **kwargs)
        # Independent ownership record is closed before the watched producer
        # opens its marker. Never parse a partially written marker for cleanup.
        (place / "captured").write_text(str(child.pid))
        return child

    def open_file(path, *args, **kwargs):
        stream = actual_open(path, *args, **kwargs)
        mode = args[0] if args else kwargs.get("mode", "r")
        if pause and path.parent == place and path.name in ("owned", "owned.tmp") and mode == "w":
            (place / "opened").touch()
            mocks.wait_file(place / "release")
        return stream

    Path.open = open_file
    mocks.driver.subprocess.Popen = spawn
    try:
        return mocks.fixture_main(place, "normal", entry)
    finally:
        Path.open = actual_open
        mocks.driver.subprocess.Popen = actual_spawn


class PidPublicationTests(unittest.TestCase):
    def exercise(self, pause, entry):
        with tempfile.TemporaryDirectory(prefix="mock pid publication ") as tmp:
            place = Path(tmp).resolve()
            process = subprocess.Popen([sys.executable, "-B", str(Path(__file__).resolve()),
                                        "--fixture", str(place), str(int(pause)), entry],
                                       env=mocks.ENV, start_new_session=True,
                                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            owned = None
            try:
                visible_while_paused = False
                if pause:
                    mocks.wait_file(place / "opened")
                    owned = int((place / "captured").read_text())
                    visible_while_paused = (place / "owned").exists()
                    # Record the failing reader observation before allowing the
                    # actual producer and its owned cleanup to finish normally.
                    partial = (place / "owned").read_text() if visible_while_paused else None
                    (place / "release").touch()
                stdout, stderr = process.communicate(timeout=8)
                self.assertEqual(process.returncode, 0, (stdout + stderr).decode())
                self.assertEqual(stderr, b"")
                owned = int((place / "captured").read_text())
                mocks.wait_file(place / "owned")
                self.assertEqual(int((place / "owned").read_text()), owned)
                self.assertFalse((place / "owned.tmp").exists())
                self.assertTrue(mocks.absent(owned), "Captured owned mock group survived")
                self.assertTrue(json.loads((place / "restored").read_text()))
                report = json.loads((place / "report.json").read_text())
                mocks.driver.validate_gate_report(report, evidence_kind="mock-orchestration")
                if pause:
                    self.assertFalse(visible_while_paused,
                                     "Reader observed unfinished owned marker: " + repr(partial))
            finally:
                (place / "release").touch()
                if process.poll() is None:
                    os.killpg(process.pid, signal.SIGKILL)
                process.communicate(timeout=2)
                if owned is None and (place / "captured").exists():
                    owned = int((place / "captured").read_text())
                if owned is not None and not mocks.absent(owned):
                    os.killpg(owned, signal.SIGKILL)

    def test_normal_actual_producer_publishes_complete_owned_pid(self):
        for entry in ("main", "run"):
            with self.subTest(entry=entry):
                self.exercise(False, entry)

    def test_paused_actual_producer_hides_unfinished_owned_pid(self):
        for entry in ("main", "run"):
            with self.subTest(entry=entry):
                self.exercise(True, entry)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--fixture":
        raise SystemExit(fixture_main(Path(sys.argv[2]), bool(int(sys.argv[3])), sys.argv[4]))
    unittest.main()
