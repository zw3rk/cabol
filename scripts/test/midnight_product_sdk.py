#!/usr/bin/env python3
"""Require six SDK composition tests using fresh, checked installed bundles.

Offline acceptance reports are trusted controller-local evidence, not signed
attestations. Neither raw SDK output nor private child environment is published.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import argparse
from contextlib import contextmanager
from contextvars import ContextVar
import importlib.util
import json
import os
from pathlib import Path
import re
import selectors
import signal
import subprocess
import tempfile
import time

_SPEC = importlib.util.spec_from_file_location("acceptance", Path(__file__).with_name("midnight_product_acceptance.py"))
acceptance = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(acceptance)
ROOT = Path(__file__).resolve().parents[2]
TESTS = ("test/midnight_product/deploy/sdk-prepare.test.mjs",
         "test/midnight_product/contract-ops/sdk-offline.test.mjs",
         "test/midnight_product/runtime/sdk-local-outcome.test.mjs")
LOADER = "test/midnight_product/runtime/test-lock-loader.mjs"
require = acceptance.require
# Nested gate/command calls must share cancellation while owning one set of
# process-wide handlers. The context value exists only for that bounded scope.
_termination = ContextVar("midnight_gate_termination", default=None)


@contextmanager
def termination_guard():
    existing = _termination.get()
    if existing is not None:
        yield existing
        return
    interrupted = False

    def receive(signum, frame):
        nonlocal interrupted
        # Never raise asynchronously: Popen registration and cleanup must finish,
        # even when another SIGTERM/SIGINT arrives during the cleanup grace.
        interrupted = True

    def checkpoint():
        require(not interrupted, "Gate interrupted by external signal")

    previous = {}
    token = _termination.set(checkpoint)
    try:
        for sig in (signal.SIGTERM, signal.SIGINT):
            previous[sig] = signal.getsignal(sig)
            signal.signal(sig, receive)
        yield checkpoint
        checkpoint()
    finally:
        for sig, handler in previous.items():
            signal.signal(sig, handler)
        _termination.reset(token)


def parser():
    result = argparse.ArgumentParser(description=__doc__)
    for name in ("runtime-output", "installed-cli", "state-dir", "offline-evidence"):
        result.add_argument("--" + name, required=True)
    result.add_argument("--timeout", type=int, default=180,
                        help="Total gate deadline in seconds; owned process cleanup has at most six extra seconds")
    return result


def outside_checkout(path):
    return not any((parent / ".git").exists() for parent in (path, *path.parents))


def store_path(path, *, executable=False):
    resolved = Path(path).resolve(strict=True)
    require(resolved.is_relative_to(acceptance.STORE) and resolved != acceptance.STORE,
            "Runtime prerequisite is not in the Nix store")
    if executable:
        require(resolved.is_file() and os.access(resolved, os.X_OK), "Missing installed executable")
    return resolved


def validate_tap(output, returncode):
    require(returncode == 0, "SDK test process failed")
    text = output.decode("utf-8", errors="strict")
    for name, count in (("tests", 6), ("pass", 6), ("fail", 0), ("cancelled", 0), ("skipped", 0), ("todo", 0)):
        require(re.findall(r"^# " + name + r" (\d+)\s*$", text, re.MULTILINE) == [str(count)],
                "SDK test totals are missing, duplicated, failed or skipped")
    require(re.findall(r"^1\.\.(\d+)\s*$", text, re.MULTILINE) == ["6"] and
            re.findall(r"^ok (\d+)(?: - .*|)\s*$", text, re.MULTILINE) == [str(n) for n in range(1, 7)] and
            not re.search(r"^\s*not ok\b|^\s*ok\b[^\n]*#\s*(?:SKIP|TODO)\b", text, re.MULTILINE | re.IGNORECASE),
            "SDK test plan or results mismatch")


def command(argv, cwd, env, deadline):
    """Capture bounded output privately; terminate only our owned subprocess."""
    with termination_guard() as checkpoint:
        return _command(argv, cwd, env, deadline, checkpoint)


def _command(argv, cwd, env, deadline, checkpoint):
    checkpoint()
    require(time.monotonic() < deadline, "SDK gate deadline exceeded")
    process = subprocess.Popen(argv, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
    captured = {"stdout": bytearray(), "stderr": bytearray()}
    next_progress = time.monotonic() + 10
    try:
        with selectors.DefaultSelector() as selector:
            for name, stream in (("stdout", process.stdout), ("stderr", process.stderr)):
                os.set_blocking(stream.fileno(), False)
                selector.register(stream, selectors.EVENT_READ, name)
            while selector.get_map() or process.poll() is None:
                checkpoint()
                require(time.monotonic() < deadline, "SDK gate deadline exceeded")
                for key, _ in selector.select(min(0.2, max(0, deadline - time.monotonic()))):
                    block = os.read(key.fileobj.fileno(), 65536)
                    if block:
                        captured[key.data].extend(block)
                        require(sum(map(len, captured.values())) <= acceptance.LIMIT, "SDK gate output limit exceeded")
                    else:
                        selector.unregister(key.fileobj)
                if time.monotonic() >= next_progress:
                    print("SDK gate: command still running", flush=True)
                    next_progress = time.monotonic() + 10
        return bytes(captured["stdout"]), process.wait(timeout=max(0.01, deadline - time.monotonic()))
    finally:
        stopped = acceptance.stop_owned_process(process)
        process.stdout.close()
        process.stderr.close()
        require(stopped, "SDK gate owned process group did not stop")


def _run(args):
    require(type(args.timeout) is int and args.timeout > 0, "SDK gate timeout must be positive")
    deadline = time.monotonic() + args.timeout
    report = acceptance.load_json(Path(args.offline_evidence))
    acceptance.validate_gate_report(report)
    require(report["mode"] == "offline" and 0 <= int(time.time()) - report["finishedEpochSeconds"] <= 86400,
            "SDK gate requires fresh installed offline evidence")
    cli = store_path(args.installed_cli, executable=True)
    require(str(cli) == report["installedCli"] and acceptance.digest(cli) == report["installedCliSha256"],
            "Installed compiler identity does not match offline evidence")
    state = Path(args.state_dir).resolve(strict=True)
    require(state.is_dir() and state.stat().st_mode & 0o777 == 0o700 and state.stat().st_uid == os.getuid() and
            outside_checkout(state), "SDK gate state must be private and outside a checkout")
    workspace = (state / "acceptance" / report["runId"]).resolve(strict=True)
    require(workspace.is_dir() and workspace.is_relative_to(state) and workspace != state and outside_checkout(workspace),
            "SDK gate workspace escapes private state")
    bundles = {}
    for family in ("board", "scalar"):
        bundle = (workspace / (family + " bundle $ literal")).resolve(strict=True)
        require(bundle.is_dir() and bundle.is_relative_to(workspace) and bundle != workspace and outside_checkout(bundle),
                "SDK fixture escapes run workspace")
        manifest = bundle / "manifest.json"
        require(manifest.resolve(strict=True).is_relative_to(bundle) and
                acceptance.digest(manifest) == report["packages"][family], "SDK fixture manifest identity mismatch")
        metadata = acceptance.load_json(manifest)
        require(isinstance(metadata, dict) and metadata.get("sourceDigestSha256") == report["sources"][family],
                "SDK fixture source identity mismatch")
        bundles[family] = bundle
    runtime = store_path(args.runtime_output) / "share/cabol/midnight"
    runtime = store_path(runtime)
    require(runtime.is_dir(), "Missing installed runtime")
    sources = {path.name: path for path in (ROOT / "runtime/midnight").glob("*.mjs")}
    installed = {path.name: path for path in runtime.glob("*.mjs")}
    require(sources and "loader.mjs" in sources and sources.keys() == installed.keys(), "Installed runtime file set mismatch")
    for name, source in sources.items():
        require(acceptance.digest(source) == acceptance.digest(store_path(installed[name])),
                "Installed runtime does not match current source")
    node = store_path(runtime / "node", executable=True)
    lock = store_path(runtime / "node_modules/fs-ext/fs-ext.js")
    native_lock = store_path(runtime / "node_modules/fs-ext/build/Release/fs_ext.node")
    require(lock.is_file() and native_lock.is_file(), "Missing native lock dependency")
    require(all((ROOT / path).is_file() for path in (*TESTS, LOADER)), "Missing mandatory SDK test fixture")
    with tempfile.TemporaryDirectory(prefix="sdk gate ", dir=workspace) as private:
        sandbox = Path(private)
        home, temp = sandbox / "home", sandbox / "tmp"
        home.mkdir(mode=0o700)
        temp.mkdir(mode=0o700)
        env = {"PATH": "/usr/bin:/bin", "HOME": str(home), "TMPDIR": str(temp), "LANG": "C", "LC_ALL": "C"}
        # Both authoritative checks finish before Node can import any package.
        for family, bundle in bundles.items():
            print("SDK gate: checking " + family + " bundle", flush=True)
            output, code = command([str(cli), "check", str(bundle), "--json"], sandbox, env, deadline)
            checked = acceptance.decode_command_output(output, code, 0, False)
            acceptance.Acceptance.check_bundle_report(checked)
            require(checked["packageDigest"] == report["packages"][family], "Checked SDK fixture identity mismatch")
        env.update({"CABOL_TEST_RUNTIME_ROOT": str(runtime), "CABOL_TEST_DEPLOY_FIXTURE": str(bundles["board"]),
                    "CABOL_TEST_LOCK_MODULE": str(lock), "CABOL_TEST_SDK_ROOT": str(runtime / "node_modules"),
                    "CABOL_MIDNIGHT_SDK_ROOT": str(runtime)})
        for family, bundle in bundles.items():
            for kind in ("BUNDLE", "ASSETS"):
                env["CABOL_MIDNIGHT_" + family.upper() + "_" + kind] = str(bundle)
        print("SDK gate: running six composition tests", flush=True)
        output, code = command([str(node), "--import", "./" + LOADER, "--test", "--test-reporter=tap",
                                "--test-concurrency=1", *TESTS], ROOT, env, deadline)
        validate_tap(output, code)
    require(time.monotonic() < deadline, "SDK gate deadline exceeded")
    print("SDK gate: 6 passed, 0 failed, 0 skipped", flush=True)


def run(args):
    try:
        with termination_guard():
            _run(args)
    except acceptance.GateError:
        raise
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError):
        raise acceptance.GateError("SDK gate prerequisite or command output is invalid") from None


if __name__ == "__main__":
    try:
        run(parser().parse_args())
    except acceptance.GateError as error:
        print("SDK gate failed: " + str(error), flush=True)
        raise SystemExit(1)
