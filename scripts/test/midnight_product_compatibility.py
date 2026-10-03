#!/usr/bin/env python3
"""Run the named, existing offline Midnight compatibility tests sequentially.

Build test/test_midnight.exe with bounded Dune -j1 before invoking this helper.
Names resolve against -list-test on every run; numeric OUnit indices are never
pins. This source gate does not qualify installed, proof or network acceptance.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import argparse
from collections import Counter
import importlib.util
import os
from pathlib import Path
import re
import sys
import tempfile
import time

# Reuse the existing bounded output capture and owned process-group cleanup.
_SPEC = importlib.util.spec_from_file_location("sdk_gate", Path(__file__).with_name("midnight_product_sdk.py"))
sdk = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(sdk)
GateError = sdk.acceptance.GateError
require = sdk.require
ROOT = Path(__file__).resolve().parents[2]
SUITE = "Midnight backend"
LEAVES = (
    ("flip default direct", "FLIP managed stays selectable"),
    ("backend mode selection is explicit",),
    ("artifacts are written",),
    ("managed route pure circuit compactc parity",),
    ("pure compact toolchain success without proof artifacts",),
    ("pure compact toolchain requires managed artifacts",),
    ("compact toolchain requires zkir circuit artifact",),
    ("compact toolchain requires contract-info metadata",),
    ("compact toolchain rejects empty required artifacts",),
    ("compact toolchain success without artifacts is error",),
    ("compact toolchain rejects stale language version",),
    ("compactc toolchain rejects stale language version",),
    ("official direct artifact lifecycle flags stale outputs",),
    ("single-circuit bulletin board verified official replay is coverage gated",),
    ("ocaml bzkir serializer matches golden",),
    ("ocaml bzkir serializer fails closed",),
)
GROUPS = (
    "replay/verifier schema freeze (MZK-J-01)",
    "machine failure surface inventory (MZK-N)",
    "machine failure schema pins (MZK-N)",
    "machine failure replay pins (MZK-N)",
)


def select_tests(output, leaves, groups):
    paths = output.decode("utf-8", errors="strict").splitlines()
    require(paths and len(paths) == len(set(paths)) and
            all(re.fullmatch(re.escape(SUITE) + r":\d+:.+", path) for path in paths),
            "Missing, duplicate or malformed OUnit test inventory")
    selected = set()
    for labels in leaves:
        pattern = re.escape(SUITE) + "".join(r":\d+:" + re.escape(label) for label in labels)
        found = [path for path in paths if re.fullmatch(pattern, path)]
        require(len(found) == 1, "Required compatibility leaf is missing or ambiguous")
        selected.update(found)
    for group in groups:
        pattern = re.compile(re.escape(SUITE) + r":\d+:" + re.escape(group) + r"(?=:\d+:)")
        found = [(path, pattern.match(path)) for path in paths if pattern.match(path)]
        require(found and len({match.group() for _, match in found}) == 1,
                "Required compatibility group is missing or ambiguous")
        selected.update(path for path, _ in found)
    chosen = [path for path in paths if path in selected]
    require(chosen and len({tuple(re.split(r":\d+:", path)) for path in chosen}) == len(chosen),
            "Selected compatibility names are empty or ambiguous")
    return paths, chosen


def validate_results(output, returncode, paths, selected):
    """Check OUnit 2 verbose results; its JUnit writer loses RSkip status.

    OUnit -only-test retains every deselected case as RSkip("Test disabled").
    Require each selected leaf's actual success and every deselection, followed
    by exact totals. An exit-zero runner with selected skips cannot pass.
    """
    require(returncode == 0, "Compatibility test process failed")
    text = output.decode("utf-8", errors="strict")
    records = re.findall(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\+00:00 \S+ ([IWE]: [^\n]*)$",
                         text, re.MULTILINE)
    require(records.count("I: Summary:") == 1, "Missing or duplicate OUnit result summary")
    summary = records[records.index("I: Summary:") + 1:]
    selected = set(selected)
    total, skipped = len(paths), len(paths) - len(selected)
    require(len(summary) == total + 8, "OUnit result count mismatch")
    expected = ["I: Test " + path + " is successful." if path in selected else
                "W: Skip test " + path + ": Test disabled." for path in paths]
    require(Counter(summary[:total]) == Counter(expected),
            "Selected OUnit tests failed, skipped, timed out or did not run")
    require(re.fullmatch(r"I: Ran: " + str(total) + r" tests in: \d+\.\d+ seconds\.", summary[total]) and
            summary[total + 1:] == [f"I: Cases: {total}.", f"I: Tried: {total}.",
                                    "I: Errors: 0.", "I: Failures: 0.", f"I: Skip: {skipped}.",
                                    "I: Todo: 0.", "I: Timeout: 0."],
            "OUnit result totals mismatch")


def run(binary, timeout):
    with sdk.termination_guard():
        return _run(binary, timeout)


def _run(binary, timeout):
    require(type(timeout) is int and timeout > 0, "Compatibility timeout must be a positive integer")
    deadline = time.monotonic() + timeout
    binary = Path(binary).resolve(strict=True)
    require(binary.is_file() and os.access(binary, os.X_OK), "Missing executable compatibility test binary")
    with tempfile.TemporaryDirectory(prefix="midnight-compatibility-") as private:
        home, temp = Path(private) / "home", Path(private) / "tmp"
        home.mkdir(mode=0o700)
        temp.mkdir(mode=0o700)
        env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "HOME": str(home),
               "TMPDIR": str(temp), "LANG": "C", "LC_ALL": "C"}
        output, code = sdk.command([str(binary), "-list-test"], ROOT, env, deadline)
        require(code == 0, "Compatibility test inventory process failed")
        paths, selected = select_tests(output, LEAVES, GROUPS)
        print(f"Compatibility gate: running {len(selected)} selected cases; "
              f"{len(paths) - len(selected)} deselected", flush=True)
        argv = [str(binary), "-runner", "sequential", "-verbose", "true",
                "-no-output-file", "-no-cache-filename"]
        for path in selected:
            argv.extend(["-only-test", path])
        output, code = sdk.command(argv, ROOT, env, deadline)
        validate_results(output, code, paths, selected)
        return len(selected), len(paths) - len(selected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", default="_build/default/test/test_midnight.exe")
    parser.add_argument("--timeout", type=int, default=900,
                        help="Total list/run deadline; owned cleanup may take up to six extra seconds")
    args = parser.parse_args()
    try:
        passed, deselected = run(args.binary, args.timeout)
    except (GateError, OSError, ValueError, UnicodeError):
        # Never copy child output or ambient environment into evidence.
        print("Midnight compatibility gate failed; no compatibility qualification recorded", file=sys.stderr)
        return 1
    print(f"Midnight compatibility: {passed} selected cases passed; {deselected} deselected (not passes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
