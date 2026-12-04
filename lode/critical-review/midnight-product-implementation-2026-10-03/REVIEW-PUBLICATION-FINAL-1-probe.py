"""Fresh review probes; source/mock only, no product or existing-test edits."""
import ast
import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PREFIX = "REVIEW-PUBLICATION-FINAL-1"
ENV = {"PATH": "/usr/bin:/bin", "LANG": "C", "LC_ALL": "C"}
OPERATION = "11111111-1111-4111-8111-111111111111"
EARLIER = b"Earlier evidence must remain byte-identical.\n"


def wait_file(path, seconds=4):
    end = time.monotonic() + seconds
    while not path.exists():
        if time.monotonic() >= end:
            raise AssertionError("review rendezvous timeout: " + path.name)
        time.sleep(0.003)


def absent(group):
    try:
        os.killpg(group, 0)
        return False
    except ProcessLookupError:
        return True


def fixture(place, variant, fault, entry):
    sys.path.insert(0, str(ROOT / "test/midnight_product/acceptance"))
    import test_driver
    m = test_driver.driver
    if variant == "before":
        baseline = json.loads((HERE / (PREFIX + "-input.json")).read_text())["baselineWriterSource"]
        tree = ast.parse(baseline)
        definition = next(x for x in tree.body if isinstance(x, ast.FunctionDef) and x.name == "write_json")
        exec(compile(ast.Module(body=[definition], type_ignores=[]), "pre-fix-write_json", "exec"), m.__dict__)
    output = place / "report.json"
    args = SimpleNamespace(mode="offline", network="devnet", output=str(output), command_timeout=5, total_timeout=10)
    actual_spawn, actual_open, actual_dump = m.subprocess.Popen, Path.open, m.json.dump
    serialized = False
    instances = []

    def prior(_sig, _frame):
        pass

    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, prior)
    previous = {sig: signal.getsignal(sig) for sig in (signal.SIGTERM, signal.SIGINT)}

    def pause():
        # This read forces visibility of complete valid JSON before the failure.
        saved = json.loads(output.read_text())
        m.validate_gate_report(saved, evidence_kind="mock-orchestration")
        (place / "boundary").touch()
        wait_file(place / "release")

    class Proxy:
        def __init__(self, stream):
            self.stream = stream

        def __getattr__(self, key):
            return getattr(self.stream, key)

        def __enter__(self):
            return self

        def __exit__(self, *args):
            result = self.stream.__exit__(*args)
            if fault == "close":
                pause()
                raise OSError(5, "review injected close I/O error")
            return result

        def write(self, text):
            if fault == "newline" and serialized and text == "\n":
                self.stream.flush()
                pause()
                raise OSError(28, "review injected final newline ENOSPC")
            return self.stream.write(text)

    def open_file(path, *args, **kwargs):
        if path == output and args and args[0] == "x":
            if fault == "collision":
                with actual_open(path, "wb") as stream:
                    stream.write(EARLIER)
            return Proxy(actual_open(path, *args, **kwargs))
        return actual_open(path, *args, **kwargs)

    def dump(value, stream, **kwargs):
        nonlocal serialized
        result = actual_dump(value, stream, **kwargs)
        if str(stream.name) == str(output):
            serialized = True
        return result

    child_code = "import sys; print('Operation: " + OPERATION + "',file=sys.stderr,flush=True);print('{}',flush=True)"

    def spawn(_argv, **kwargs):
        proc = actual_spawn([sys.executable, "-B", "-c", child_code], **kwargs)
        pid_tmp = place / "owned.tmp"
        pid_tmp.write_text(str(proc.pid))
        pid_tmp.replace(place / "owned")
        return proc

    class Gate(m.Acceptance):
        def __init__(self, parsed):
            super().__init__(parsed, mocked=True)
            instances.append(self)

        def execute(self):
            self.binary = Path(sys.executable)
            self.work = self.state = place
            self.profile_path = place / "unused-profile"
            self.env = ENV
            self.report = test_driver.gate_fixture("offline", "devnet")
            self.report.update(status="fail", evidenceKind="mock-orchestration", steps=[])
            self.command("board-source-check", ["transaction", OPERATION])
            self.report["steps"].extend(test_driver.gate_fixture("offline", "devnet")["steps"][1:])

    m.subprocess.Popen = spawn
    m.json.dump = dump
    Path.open = open_file
    m.Acceptance = Gate
    m.parser = lambda: SimpleNamespace(parse_args=lambda: args)
    result = {}
    try:
        if entry == "main":
            result["code"] = m.main()
        else:
            returned = Gate(args).run()
            result["code"] = 0 if returned["status"] == "pass" else 1
            result["returnedEqualsSaved"] = returned == json.loads(output.read_text())
    except BaseException as error:
        result["exception"] = type(error).__name__
        result["errno"] = getattr(error, "errno", None)
    finally:
        m.json.dump, Path.open = actual_dump, actual_open
        result["restored"] = all(signal.getsignal(sig) == handler for sig, handler in previous.items())
        result["contextReset"] = m._termination.get() is None
        result["reportStatuses"] = [gate.report["status"] for gate in instances]
        result["operationIds"] = [step.get("operationId") for gate in instances for step in gate.report["steps"]]
        result["outputExists"] = output.exists()
        result["passAdmitted"] = False
        if output.exists():
            result["mode"] = oct(output.stat().st_mode & 0o777)
            result["earlierBytesPreserved"] = output.read_bytes() == EARLIER
            try:
                m.validate_gate_report(json.loads(output.read_text()), evidence_kind="mock-orchestration")
                result["passAdmitted"] = True
            except (m.GateError, ValueError):
                pass
        (place / "result.json").write_text(json.dumps(result))


def run_case(variant, fault, entry, sig):
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="review publication owned ") as tmp:
        place = Path(tmp).resolve()
        if fault == "preexisting":
            (place / "report.json").write_bytes(EARLIER)
        argv = [sys.executable, "-B", str(Path(__file__).resolve()), "--fixture", str(place), variant, fault, entry]
        proc = subprocess.Popen(argv, env=ENV, start_new_session=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        group = None
        try:
            if fault in ("newline", "close"):
                wait_file(place / "boundary")
                if sig is not None:
                    proc.send_signal(sig)
                (place / "release").touch()
            stdout, stderr = proc.communicate(timeout=8)
            result = json.loads((place / "result.json").read_text())
            if (place / "owned").exists():
                group = int((place / "owned").read_text())
            checks = {"fixtureExitZero": proc.returncode == 0, "restored": result["restored"],
                      "contextReset": result["contextReset"], "ownedGroupAbsent": group is None or absent(group)}
            if fault == "normal":
                checks.update(codeZero=result.get("code") == 0, admissible=result["passAdmitted"], private=result["mode"] == "0o600")
                if entry == "run":
                    checks["returnSavedEqual"] = result["returnedEqualsSaved"]
            else:
                checks["failurePropagated"] = result.get("code") == 1 if entry == "main" else result.get("exception") in ("OSError", "FileExistsError", "GateError")
                if fault in ("preexisting", "collision"):
                    checks["preserved"] = result["earlierBytesPreserved"]
                else:
                    checks["expectedRegressionOrFix"] = result["passAdmitted"] == (variant == "before")
                    if variant == "after":
                        checks["outputAbsent"] = not result["outputExists"]
                    if sig is not None:
                        checks["signalObserved"] = result["reportStatuses"] == ["fail"]
            checks["executionOwnership"] = group is None if fault == "preexisting" else group is not None and OPERATION in result["operationIds"]
            record = {"variant": variant, "fault": fault, "entry": entry, "signal": None if sig is None else sig.name,
                      "argv": argv, "elapsedSeconds": time.monotonic() - started, "fixtureExit": proc.returncode,
                      "stdout": stdout.decode(), "stderr": stderr.decode(), "ownedGroup": group,
                      "result": result, "checks": checks, "allChecksPass": all(checks.values())}
            print(json.dumps({k: record[k] for k in ("variant", "fault", "entry", "signal", "allChecksPass")}), flush=True)
            return record
        finally:
            if proc.poll() is None:
                os.killpg(proc.pid, signal.SIGKILL)
            proc.communicate(timeout=2)
            if group is None and (place / "owned").exists():
                group = int((place / "owned").read_text())
            if group is not None and not absent(group):
                os.killpg(group, signal.SIGKILL)


def main():
    cases = []
    started = time.monotonic()
    for variant in ("before", "after"):
        for entry in ("run", "main"):
            for fault in ("normal", "preexisting", "collision"):
                cases.append(run_case(variant, fault, entry, None))
            for fault in ("newline", "close"):
                for sig in (None, signal.SIGTERM, signal.SIGINT):
                    cases.append(run_case(variant, fault, entry, sig))
    groups = {str(case["ownedGroup"]): absent(case["ownedGroup"]) for case in cases if case["ownedGroup"] is not None}
    result = {"cases": cases, "elapsedSeconds": time.monotonic() - started,
              "knownGroupAudit": groups, "allChecksPass": all(c["allChecksPass"] for c in cases) and all(groups.values())}
    (HERE / (PREFIX + "-probes.json")).write_text(json.dumps(result, indent=2) + "\n")
    return 0 if result["allChecksPass"] else 1


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--fixture":
        fixture(Path(sys.argv[2]), *sys.argv[3:])
    else:
        raise SystemExit(main())
