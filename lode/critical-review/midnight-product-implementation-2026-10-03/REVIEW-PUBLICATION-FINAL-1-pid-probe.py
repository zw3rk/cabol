"""Deterministic existence/content race, with an atomic-publication control."""
import json
from pathlib import Path
import sys
import tempfile
import threading
import time
import traceback

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "test/midnight_product/acceptance"))
import test_driver_signals as mocks


def exercise(atomic):
    with tempfile.TemporaryDirectory(prefix="review pid publication ") as tmp:
        place = Path(tmp)
        target = place / "owned"
        pending = place / "owned.tmp"
        watched = pending if atomic else target
        opened = threading.Event()
        release = threading.Event()
        actual_open = Path.open
        errors = []

        class PausedStream:
            def __init__(self, stream):
                self.stream = stream

            def __enter__(self):
                return self

            def __exit__(self, *args):
                return self.stream.__exit__(*args)

            def write(self, data):
                opened.set()
                if not release.wait(4):
                    raise AssertionError("review barrier expired")
                return self.stream.write(data)

        def intercept(path, *args, **kwargs):
            stream = actual_open(path, *args, **kwargs)
            mode = args[0] if args else kwargs.get("mode", "r")
            return PausedStream(stream) if path == watched and mode == "w" else stream

        def writer():
            try:
                # This calls the real Path.write_text used by the fixture.
                watched.write_text("12345")
                if atomic:
                    pending.replace(target)
            except BaseException:
                errors.append(traceback.format_exc())

        Path.open = intercept
        thread = threading.Thread(target=writer)
        try:
            thread.start()
            assert opened.wait(4), "writer did not reach the controlled window"
            record = {"atomic": atomic, "beforeReleaseExists": target.exists(),
                      "beforeReleaseStagedBytes": watched.read_bytes().decode()}
            if atomic:
                assert not target.exists(), "reader must not observe partially written owned marker"
            else:
                mocks.wait_file(target)
                record["waitFileReturnedWhileContentEmpty"] = True
                record["readErrors"] = []
                for stage in ("first-read", "teardown-read"):
                    try:
                        int(target.read_text())
                    except ValueError:
                        record["readErrors"].append({"stage": stage, "traceback": traceback.format_exc()})
                assert len(record["readErrors"]) == 2
            release.set()
            thread.join(4)
            assert not thread.is_alive() and not errors, errors
            mocks.wait_file(target)
            record["afterPublicationParsedPid"] = int(target.read_text())
            assert record["afterPublicationParsedPid"] == 12345
            record["checksPass"] = True
            return record
        finally:
            release.set()
            thread.join(4)
            Path.open = actual_open


started = time.monotonic()
result = {"pairedCases": [exercise(False), exercise(True)],
          "method": "Pause the actual Path.write_text after exclusive watched stream open and before its content write. Exercise the unchanged wait_file and int(read_text) sequence twice while paused, then compare closed sibling-file replacement. No process or signal is needed; synthetic PID is never used as a process identifier.",
          "elapsedSeconds": time.monotonic() - started}
(HERE / "REVIEW-PUBLICATION-FINAL-1-pid-probe.json").write_text(json.dumps(result, indent=2) + "\n")
print(json.dumps(result, indent=2))
