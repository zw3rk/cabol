#!/usr/bin/env python3
"""Serial installed-product gates; live submission needs --live explicitly.

Every invocation compiles fresh bundles outside a checkout. State, journals and
encrypted proof evidence persist under --state-dir. Only allowlisted public
facts reach --output; raw child output is never saved or displayed. Gate order:
offline -> replay -> devnet; preprod needs its own offline/replay plus devnet.
Supply each earlier JSON report with --prerequisite. Reports are local evidence,
not signed attestations: keep them under the controller's custody.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import argparse
from contextlib import contextmanager
from contextvars import ContextVar
import hashlib
import json
import math
import os
from pathlib import Path
import re
import selectors
import shutil
import signal
import subprocess
import sys
import time
from urllib.parse import urlsplit
import uuid

STORE = Path("/nix/store")
LIMIT = 2 * 1024 * 1024
PINS = {"nodeMajor": 24, "compactRuntime": "0.16.0", "compactJs": "2.5.0",
        "midnightJs": "4.0.4", "walletFacade": "3.0.0", "proofServer": "8.0.3"}
FORMAT = "cabol-midnight-product-acceptance"
REPORT_VERSION = 2
OBSERVATION_STEPS = ("board-deploy-status", "board-deploy-resume-1", "board-deploy-resume-2")
SERIALIZER = {"kind": "cabol-ocaml", "format": "ir-source-v2", "major": 2, "minor": 0,
              "revision": "b3551952593f44e82308ca4802bfb849453ea199"}
READ_FAMILIES = {"board-initial": "board", "board-after-vacant-rejection": "board", "board-posted": "board",
                 "board-after-rejections": "board", "board-cleared": "board", "board-after-unknown": "board",
                 "scalar-initial": "scalar", "scalar-updated": "scalar", "scalar-after-rejection": "scalar"}
RECEIPT_ORDER = [("board", "deploy"), ("board", "post"), ("board", "clear"), ("scalar", "deploy"), ("scalar", "set")]
PROOF_CIRCUITS = {"board": {"post_message", "clear_message"}, "scalar": {"set_counter"}}


class GateError(Exception):
    """Messages are fixed diagnostics; never include user or provider data."""


def require(condition, message):
    if not condition:
        raise GateError(message)


# Nested gate/command calls must share cancellation while owning one set of
# process-wide handlers. The context value exists only for that bounded scope.
_termination = ContextVar("midnight_gate_termination", default=None)


@contextmanager
def termination_guard(on_interrupt=None):
    existing = _termination.get()
    if existing is not None:
        try:
            yield existing
        finally:
            if on_interrupt is not None:
                try:
                    existing()
                except GateError:
                    on_interrupt()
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
        try:
            if interrupted and on_interrupt is not None:
                on_interrupt()
        finally:
            for sig, handler in previous.items():
                signal.signal(sig, handler)
            _termination.reset(token)


def digest(path):
    value = hashlib.sha256()
    with open(path, "rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            value.update(block)
    return value.hexdigest()


def load_json(path):
    require(path.stat().st_size <= LIMIT, "JSON input exceeds limit")
    return json.loads(path.read_text(), object_pairs_hook=unique_object)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "Duplicate JSON field")
        result[key] = value
    return result


def write_json(path, value):
    # Acquire ownership before the cleanup scope: a failed exclusive open must
    # never remove earlier evidence. A late newline/close failure can leave
    # complete pass JSON, so retract our file on any unsuccessful finalization.
    stream = path.open("x", encoding="utf-8")
    try:
        with stream:
            os.chmod(path, 0o600)
            json.dump(value, stream, indent=2, sort_keys=True)
            stream.write("\n")
    except BaseException:
        path.unlink()
        raise


def is_hex(value, length=64):
    return isinstance(value, str) and re.fullmatch(r"[a-fA-F0-9]{%d}" % length, value) is not None


def checked_uuid(value):
    try:
        require(isinstance(value, str) and str(uuid.UUID(value)) == value, "Invalid operation identifier")
    except ValueError:
        raise GateError("Invalid operation identifier") from None
    return value


def required_prerequisites(mode, network):
    return {"offline": set(), "replay": {("offline", network)},
            "devnet": {("offline", "devnet"), ("replay", "devnet")},
            "preprod": {("offline", "preprod"), ("replay", "preprod"), ("devnet", "devnet")}}[mode]


def gate_steps_v2(mode):
    """V2 adds installed coverage: 12 offline, 18 replay, 42 live steps."""
    steps = {family + "-" + suffix: 0 for family in ("board", "scalar")
             for suffix in ("source-check", "compile", "recompile", "bundle-check")}
    steps["scalar-tamper"] = 3
    steps.update({"scalar-failed-rebuild": 2, "scalar-preserved-check": 0, "scalar-relocated-check": 0})
    if mode != "offline":
        steps.update({"empty-replay-rejected": 2, "board-prove": 0, "scalar-prove": 0})
        steps.update({"board-vacant-replay-rejected": 5, "board-post-proof-check": 0, "scalar-post-proof-check": 0})
    if mode in ("devnet", "preprod"):
        steps.update({family + "-" + step: 0 for family, step in RECEIPT_ORDER})
        steps.update({step: 0 for step in READ_FAMILIES})
        steps.update({"board-describe": 0, "scalar-describe": 0, "board-vacant-clear": 5,
                      "board-occupied-post": 5, "board-wrong-secret": 5, "board-unknown-entry": 2, "scalar-bad-argument": 2})
        steps.update({step: 0 for step in OBSERVATION_STEPS})
    return steps


def index_rows(rows, fields, expected):
    require(isinstance(rows, list) and len(rows) == len(expected), "Gate evidence row count mismatch")
    indexed = {}
    for row in rows:
        require(isinstance(row, dict) and all(isinstance(row.get(field), str) for field in fields),
                "Malformed gate evidence row")
        key = tuple(row[field] for field in fields)
        require(key not in indexed, "Duplicate gate evidence row")
        indexed[key] = row
    require(set(indexed) == set(expected), "Gate evidence coverage mismatch")
    return indexed


def validate_gate_report(report, *, evidence_kind="installed-product"):
    """Validate the complete v2 gate, for both admission and final publication.

    This checks consistency of controller-held evidence, not authenticity.
    Mock reports can be validated by tests, but never admitted as prerequisites.
    """
    require(isinstance(report, dict) and report.get("format") == FORMAT and
            type(report.get("version")) is int and report["version"] == REPORT_VERSION and
            report.get("status") == "pass" and report.get("evidenceKind") == evidence_kind,
            "Report is not a successful supported gate")
    mode, network = report.get("mode"), report.get("networkId")
    require(mode in ("offline", "replay", "devnet", "preprod") and network in ("devnet", "preprod") and
            (mode not in ("devnet", "preprod") or mode == network), "Gate mode and network mismatch")
    checked_uuid(report.get("runId"))
    require(all(type(report.get(key)) is int and report[key] > 0 for key in ("startedEpochSeconds", "finishedEpochSeconds")) and
            report["startedEpochSeconds"] <= report["finishedEpochSeconds"] and
            type(report.get("elapsedSeconds")) in (int, float) and math.isfinite(report["elapsedSeconds"]) and report["elapsedSeconds"] >= 0,
            "Invalid gate timestamps")
    installed = report.get("installedCli")
    require(isinstance(installed, str) and Path(installed).is_relative_to(STORE) and
            Path(installed).name == "cabol" and Path(installed).parent.name == "bin" and
            ".." not in Path(installed).parts and is_hex(report.get("installedCliSha256")), "Invalid installed compiler identity")
    for field in ("sources", "packages"):
        require(isinstance(report.get(field), dict) and set(report[field]) == set(PROOF_CIRCUITS) and
                all(is_hex(value) for value in report[field].values()), "Missing source or package identities")
    pins = report.get("pins")
    require(isinstance(pins, dict) and is_hex(pins.get("zkirSha256")) and type(pins.get("irMinor")) is int and
            pins == {"runtime": PINS, "zkirVersion": "2.1.0", "zkirSha256": pins.get("zkirSha256"),
                     "irMinor": 0, "serializer": SERIALIZER}, "Invalid public compatibility pins")
    artifacts = report.get("artifacts")
    require(isinstance(artifacts, dict) and set(artifacts) == set(PROOF_CIRCUITS), "Missing artifact identities")
    names = ("compilerName", "compilerVersion", "executorName", "executorVersion")
    for row in artifacts.values():
        require(isinstance(row, dict) and set(row) == {*names, "executorSha256", "publicProfileSha256"} and
                all(isinstance(row.get(key), str) and re.fullmatch(r"[A-Za-z0-9._-]{1,100}", row[key]) for key in names) and
                is_hex(row.get("executorSha256")) and is_hex(row.get("publicProfileSha256")), "Incomplete artifact identity")
    require(artifacts["board"] == artifacts["scalar"], "Family compiler, executor or public profile identities differ")
    prerequisite_rows = index_rows(report.get("prerequisites"), ("mode", "networkId"), required_prerequisites(mode, network))
    require(all(is_hex(row.get("sha256")) for row in prerequisite_rows.values()), "Missing prerequisite evidence identity")
    expected_steps = gate_steps_v2(mode)
    steps = index_rows(report.get("steps"), ("step",), {(step,) for step in expected_steps})
    command_ids = set()
    for (step,), row in steps.items():
        require(row.get("passed") is True and row.get("ownedProcessGroupStopped") is True and
                all(type(row.get(key)) is int and row[key] == expected_steps[step] for key in ("exitCode", "expectedExitCode")),
                "Gate command outcome mismatch")
        if "operationId" in row:
            operation_id = checked_uuid(row["operationId"])
            if step not in OBSERVATION_STEPS:
                require(operation_id not in command_ids, "Duplicate command operation identifier")
                command_ids.add(operation_id)
    proofs = index_rows(report.get("proofs"), ("family",), set() if mode == "offline" else {(family,) for family in PROOF_CIRCUITS})
    evidence_refs = set()
    for (family,), row in proofs.items():
        circuits = row.get("circuits")
        require(isinstance(circuits, list) and all(isinstance(circuit, str) for circuit in circuits) and
                len(circuits) == len(PROOF_CIRCUITS[family]) and set(circuits) == PROOF_CIRCUITS[family] and
                row.get("proofVerified") is True and row.get("packageDigest") == report["packages"][family] and
                type(row.get("scenarioCount")) is int and type(row.get("proofCount")) is int and
                1 <= row["scenarioCount"] <= row["proofCount"] <= 2**53 - 1 and
                row["proofCount"] >= len(PROOF_CIRCUITS[family]), "Incomplete or unbound proof evidence")
        evidence_ref = checked_uuid(row.get("evidenceRef"))
        require(evidence_ref not in evidence_refs, "Duplicate proof evidence reference")
        evidence_refs.add(evidence_ref)
    live = mode in ("devnet", "preprod")
    receipts = index_rows(report.get("transactions"), ("family", "step"), RECEIPT_ORDER if live else [])
    require(list(receipts) == (RECEIPT_ORDER if live else []), "Transaction evidence order mismatch")
    addresses, tx_ids, tx_hashes, operation_ids = {}, set(), set(), set()
    height = 0
    for (family, step), row in receipts.items():
        operation_id = checked_uuid(row.get("operationId"))
        require(row.get("status") == "success" and is_hex(row.get("contractAddress")) and
                row.get("packageDigest") == report["packages"][family] and
                type(row.get("blockHeight")) is int and height <= row["blockHeight"] <= 2**53 - 1 and
                all(isinstance(row.get(key), str) and re.fullmatch(r"[a-fA-F0-9]{32,256}", row[key])
                    for key in ("txId", "txHash", "blockHash")), "Incomplete confirmed transaction evidence")
        if step == "deploy":
            addresses[family] = row["contractAddress"].lower()
        require(row["contractAddress"].lower() == addresses[family] and row["txId"].lower() not in tx_ids and
                row["txHash"].lower() not in tx_hashes and operation_id not in operation_ids and
                steps[(family + "-" + step,)].get("operationId") == operation_id,
                "Incoherent transaction or operation identity")
        tx_ids.add(row["txId"].lower())
        tx_hashes.add(row["txHash"].lower())
        operation_ids.add(operation_id)
        height = row["blockHeight"]
    require(not live or len(set(addresses.values())) == 2, "Family deployments share an address")
    observations = index_rows(report.get("observations"), ("step",), {(step,) for step in OBSERVATION_STEPS} if live else set())
    for (step,), row in observations.items():
        deployment = receipts[("board", "deploy")]
        require(row.get("operationId") == deployment["operationId"] == steps[(step,)].get("operationId") and
                row.get("contractAddress") == deployment["contractAddress"] and row.get("phase") == "reconciled" and
                type(row.get("exitCode")) is int and row["exitCode"] == 0 and row.get("privateProvidersUnavailable") is True and
                isinstance(row.get("receipt"), dict) and type(row["receipt"].get("blockHeight")) is int and
                row.get("receipt") == {key: deployment[key] for key in ("status", "txId", "txHash", "blockHash", "blockHeight")},
                "Deployment observation changed the confirmed operation")
    reads = index_rows(report.get("reads"), ("step", "family"), READ_FAMILIES.items() if live else [])
    for (_, family), row in reads.items():
        require(is_hex(row.get("contractAddress")) and row["contractAddress"].lower() == addresses[family] and
                row.get("packageDigest") == report["packages"][family] and
                all(row.get(key) is True for key in ("ledgerAssertionsPassed", "verifierKeysCheckedByInstalledRead", "privateProvidersUnavailable")),
                "Incomplete or unbound public read evidence")


def stop_owned_process(process):
    """Let the installed CLI clean up the separate sessions it owns first.

    The driver owns only the CLI process group. It must not enumerate or signal
    unrelated descendants. The compiler/bridge owns its tool/runtime sessions.
    """
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            pass
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    process.wait(timeout=2)
    deadline = time.monotonic() + 1
    while True:
        try:
            os.killpg(process.pid, 0)
        except ProcessLookupError:
            return True
        if time.monotonic() >= deadline:
            return False
        time.sleep(0.02)


def assert_ledger(rows, expected):
    require(isinstance(rows, list), "Missing public ledger")
    fields = {}
    for row in rows:
        require(isinstance(row, dict) and isinstance(row.get("compactName"), str), "Malformed public ledger")
        require(row["compactName"] not in fields, "Duplicate public ledger field")
        fields[row["compactName"]] = row.get("value")
    require(set(fields) == set(expected), "Public ledger field set mismatch")
    for name, value in expected.items():
        if value == "nonzero-key":
            actual = fields[name]
            require(isinstance(actual, dict) and actual.get("kind") == "bytes" and
                    is_hex(actual.get("hex")) and int(actual["hex"], 16) != 0,
                    "Author public key assertion failed")
        else:
            require(fields[name] == value, "Public ledger value assertion failed")


def parser():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--mode", required=True, choices=("offline", "replay", "devnet", "preprod"))
    p.add_argument("--live", action="store_true", help="Authorize deployment and contract writes in this invocation")
    for name in ("installed-cli", "profile", "state-dir", "board-source", "scalar-source", "output"):
        p.add_argument("--" + name, required=True)
    p.add_argument("--network", required=True, choices=("devnet", "preprod"))
    for name in ("witness-config", "wrong-witness-config", "scenarios", "scalar-scenarios"):
        p.add_argument("--" + name)
    p.add_argument("--prerequisite", action="append", default=[], help="Earlier public gate JSON; repeat for each gate")
    p.add_argument("--command-timeout", type=int, default=1800)
    p.add_argument("--total-timeout", type=int, default=14400)
    p.add_argument("--max-evidence-age", type=int, default=86400)
    p.add_argument("--public-tool-cache", help="Existing absolute XDG cache for public ZKIR SRS; never a bundle or spike path")
    return p


def decode_command_output(stdout, exit_code, expected, bare_address):
    if bare_address and exit_code != 0:
        require(not stdout, "Unsuccessful bare deployment wrote stdout")
    require(exit_code == expected, "Unexpected command exit code")
    if bare_address:
        if exit_code:
            return None
        require(re.fullmatch(rb"[a-fA-F0-9]{64}\n", stdout) is not None, "Bare deployment output is not one exact address line")
        return stdout[:-1].decode("ascii")
    try:
        value = json.loads(stdout, object_pairs_hook=unique_object)
    except ValueError:
        raise GateError("CLI output is not valid JSON") from None
    require(isinstance(value, dict), "CLI result is not a JSON object")
    if expected:
        require(value.get("format") == "cabol-midnight-product-result" and value.get("version") == 1 and
                value.get("ok") is False and value.get("error", {}).get("exitCode") == expected,
                "Negative command did not return the expected error envelope")
    return value


class Acceptance:
    def __init__(self, args, *, mocked=False):
        self.args = args
        self.mocked = mocked  # Test injection only; not exposed by the CLI.
        self.start = time.monotonic()
        self.report = {"format": FORMAT, "version": REPORT_VERSION, "runId": str(uuid.uuid4()),
                       "mode": args.mode, "networkId": args.network, "status": "fail",
                       "evidenceKind": "mock-orchestration" if mocked else "installed-product",
                       "startedEpochSeconds": int(time.time()), "steps": [], "packages": {},
                       "proofs": [], "transactions": [], "reads": [], "observations": [], "prerequisites": [], "artifacts": {}}

    def prepare(self):
        a = self.args
        require(1 <= a.command_timeout <= 86400 and 1 <= a.total_timeout <= 86400 and
                1 <= a.max_evidence_age <= 604800, "Invalid deadline or evidence age")
        require(a.live == (a.mode in ("devnet", "preprod")), "Live modes require explicit --live; offline modes forbid it")
        require(a.mode not in ("devnet", "preprod") or a.mode == a.network, "Gate and network disagree")
        self.binary = Path(a.installed_cli).resolve(strict=True)
        require(self.binary.is_relative_to(STORE) and self.binary.name == "cabol" and
                self.binary.parent.name == "bin" and os.access(self.binary, os.X_OK),
                "Use the current installed Nix cabol executable")
        self.report["installedCliSha256"] = digest(self.binary)
        # Immutable store path is public and distinguishes installed revisions.
        self.report["installedCli"] = str(self.binary)
        self.profile_path = Path(a.profile).resolve(strict=True)
        self.profile = load_json(self.profile_path)
        require(self.profile.get("format") == "cabol-midnight-profile" and self.profile.get("version") == 1 and
                self.profile.get("networkId") == a.network and self.profile.get("runtime") == PINS,
                "Profile identity or runtime pins mismatch")
        zkir = self.profile.get("zkir", {})
        require(zkir.get("version") == "2.1.0" and is_hex(zkir.get("sha256")), "Missing pinned ZKIR identity")
        tool = Path(zkir.get("path", "")).resolve(strict=True)
        require(tool.is_relative_to(STORE) and digest(tool) == zkir["sha256"], "ZKIR must match installed tool digest")
        serializer = SERIALIZER
        supplied_serializer = dict(self.profile.get("serializer", {}))
        supplied_serializer.setdefault("revision", serializer["revision"])
        require(self.profile.get("irMinor") == 0 and supplied_serializer == serializer,
            "Unsupported serializer pins")
        self.report["pins"] = {"runtime": PINS, "zkirVersion": "2.1.0", "zkirSha256": zkir["sha256"],
                               "irMinor": 0, "serializer": serializer}
        if a.mode != "offline":
            endpoint = urlsplit(self.profile.get("endpoints", {}).get("proofServer", ""))
            require(endpoint.scheme == "http" and endpoint.hostname in ("127.0.0.1", "localhost", "::1") and
                    not endpoint.username and not endpoint.password, "A local prover is required")
            for name in ("witness_config", "scenarios", "scalar_scenarios"):
                require(getattr(a, name) is not None and Path(getattr(a, name)).is_file(), "Missing replay input reference")
            require(Path(self.profile.get("wallet", {}).get("passwordFile", "")).is_absolute(), "Missing storage password reference")
        if a.live:
            require(a.wrong_witness_config is not None and Path(a.wrong_witness_config).is_file(), "Missing wrong-secret witness reference")
            require(Path(self.profile.get("wallet", {}).get("seedFile", "")).is_absolute(), "Missing wallet seed reference")
        self.sources = {name: Path(getattr(a, name + "_source")).resolve(strict=True) for name in ("board", "scalar")}
        self.report["sources"] = {name: digest(path) for name, path in self.sources.items()}
        self.state = Path(a.state_dir).resolve()
        self.state.mkdir(parents=True, exist_ok=True, mode=0o700)
        require(self.state.stat().st_mode & 0o077 == 0, "State directory must be private")
        # An existing parent checkout is disallowed, including a worktree .git file.
        require(not any((p / ".git").exists() for p in (self.state, *self.state.parents)), "State and working directory must be outside a checkout")
        self.work = self.state / "acceptance" / self.report["runId"]
        self.work.mkdir(parents=True, mode=0o700)
        (self.work / "home").mkdir(mode=0o700)
        self.env = {"PATH": "/usr/bin:/bin", "HOME": str(self.work / "home"),
                    "TMPDIR": str(self.work), "LANG": "C", "LC_ALL": "C"}
        if a.public_tool_cache:
            cache_input = Path(a.public_tool_cache)
            require(cache_input.is_absolute(), "Public tool cache must be absolute")
            cache = cache_input.resolve(strict=True)
            require(cache.is_dir() and not any((p / ".git").exists() for p in (cache, *cache.parents)),
                    "Public tool cache must be an existing directory outside a checkout")
            # Pass only the explicit reference. Never inspect/cache-copy data or
            # inherit an unrelated XDG path from the controller environment.
            self.env["XDG_CACHE_HOME"] = str(cache)
        self.report["existingPublicToolCache"] = bool(a.public_tool_cache)
        # Deliberately unusable private dependencies prove public operations do
        # not need wallet unlock, witness code, or a live proof endpoint.
        readonly = json.loads(json.dumps(self.profile))
        readonly["wallet"] = {"seedFile": str(self.work / "unavailable-seed"),
                              "passwordFile": str(self.work / "unavailable-password")}
        readonly["endpoints"]["proofServer"] = "http://127.0.0.1:1"
        readonly.setdefault("credentials", {}).pop("proofServer", None)
        self.readonly = self.work / "readonly-profile.json"
        write_json(self.readonly, readonly)

    def prerequisites(self):
        required = required_prerequisites(self.args.mode, self.args.network)
        found = set()
        for name in self.args.prerequisite:
            path = Path(name).resolve(strict=True)
            report = load_json(path)
            validate_gate_report(report)
            require(all(report[key] == self.report[key] for key in
                        ("installedCliSha256", "installedCli", "sources", "pins")),
                    "Prerequisite compiler, source or profile pins differ")
            age = int(time.time()) - report["finishedEpochSeconds"]
            require(0 <= age <= self.args.max_evidence_age, "Prerequisite evidence is stale or future dated")
            pair = (report["mode"], report["networkId"])
            require(pair in required and pair not in found, "Unexpected or duplicate prerequisite")
            found.add(pair)
            self.report["prerequisites"].append({"mode": pair[0], "networkId": pair[1], "sha256": digest(path)})
        require(found == required, "Required earlier gate evidence missing")

    def command(self, label, argv, *, expected=0, readonly=False, witness=None, bare_address=False):
        with termination_guard() as checkpoint:
            return self._command(label, argv, expected, readonly, witness, bare_address, checkpoint)

    def _command(self, label, argv, expected, readonly, witness, bare_address, checkpoint):
        checkpoint()
        a = self.args
        remaining = a.total_timeout - (time.monotonic() - self.start)
        require(remaining > 0, "Acceptance total deadline exceeded")
        seconds = min(a.command_timeout, max(1, math.ceil(remaining)))
        common = ["--profile", str(self.readonly if readonly else self.profile_path),
                  "--network", a.network, "--state-dir", str(self.state), "--timeout", str(seconds)]
        if not bare_address:
            common.append("--json")
        if readonly:
            common += ["--witness-config", str(self.work / "unavailable-witness")]
        elif witness:
            common += ["--witness-config", str(Path(witness).resolve())]
        started = time.monotonic()
        row = {"step": label, "expectedExitCode": expected}
        if argv[0] == "transaction":
            row["operationId"] = checked_uuid(argv[1])
        self.report["steps"].append(row)
        print("acceptance: " + label + " started", flush=True)
        process = subprocess.Popen([str(self.binary), *argv, *common], cwd=self.work, env=self.env,
                                   stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                   start_new_session=True)
        stdout = bytearray()
        stderr = bytearray()
        selector = selectors.DefaultSelector()
        deadline = started + min(seconds + 2, remaining)
        pulse = started
        try:
            selector.register(process.stdout, selectors.EVENT_READ, stdout)
            selector.register(process.stderr, selectors.EVENT_READ, stderr)
            while selector.get_map() or process.poll() is None:
                checkpoint()
                now = time.monotonic()
                require(now < deadline, "Command deadline exceeded; inspect persistent journal before retry")
                if now - pulse >= 10:
                    print("acceptance: " + label + " running", flush=True)
                    pulse = now
                for key, _ in selector.select(min(0.2, max(0, deadline - now))):
                    chunk = os.read(key.fileobj.fileno(), 65536)
                    if chunk:
                        key.data.extend(chunk)
                        require(len(stdout) + len(stderr) <= LIMIT, "Command output exceeds limit")
                    else:
                        selector.unregister(key.fileobj)
            checkpoint()
            row["exitCode"] = process.wait()
            value = decode_command_output(stdout, row["exitCode"], expected, bare_address)
            row["passed"] = True
            return value
        finally:
            # The CLI has its own bridge/tool cleanup handlers. SIGTERM it and
            # allow those handlers to run before the bounded group fallback.
            stopped = stop_owned_process(process)
            selector.close()
            process.stdout.close()
            process.stderr.close()
            ids = re.findall(rb"(?:^|\n)Operation: ([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})(?:\n|$)", stderr)
            if ids:
                row["operationId"] = ids[-1].decode("ascii")
            row["elapsedSeconds"] = round(time.monotonic() - started, 3)
            row["ownedProcessGroupStopped"] = stopped
            print("acceptance: " + label + (" passed" if row.get("passed") else " failed"), flush=True)
            require(stopped, "Owned CLI process group did not stop within cleanup deadline")

    def bundle(self, family):
        bundle = self.work / (family + " bundle $ literal")
        source = self.command(family + "-source-check", ["check", str(self.sources[family])], readonly=True)
        require(source.get("format") == "cabol-source-check" and source.get("version") == 1 and
                source.get("sourceChecked") is True and source.get("artifactReady") is False and
                source.get("proofVerified") == "not-requested", "Source check result mismatch")
        for suffix in ("compile", "recompile"):
            result = self.command(family + "-" + suffix, ["compile", str(self.sources[family]), "-o", str(bundle)])
            self.check_bundle_report(result)
            if suffix == "recompile":
                require(result["packageDigest"] == self.report["packages"][family], "Repeat compilation changed package identity")
            self.report["packages"][family] = result["packageDigest"]
        self.verify_bundle(family, bundle, family + "-bundle-check")
        return bundle

    def verify_bundle(self, family, bundle, label):
        result = self.command(label, ["check", str(bundle)], readonly=True)
        self.check_bundle_report(result)
        require(result["packageDigest"] == digest(bundle / "manifest.json") == self.report["packages"][family], "Bundle manifest identity mismatch")
        manifest = load_json(bundle / "manifest.json")
        require(manifest.get("sourceDigestSha256") == self.report["sources"][family], "Manifest source digest mismatch")
        pinned = manifest.get("profile", {})
        require(pinned.get("networkId") == self.args.network and pinned.get("runtime") == PINS and
                pinned.get("serializer") == self.report["pins"]["serializer"] and
                pinned.get("zkir", {}).get("sha256") == self.report["pins"]["zkirSha256"], "Manifest profile pins mismatch")
        versions = {}
        for component in ("compiler", "executor"):
            for key in ("name", "version"):
                value = manifest.get(component, {}).get(key)
                require(isinstance(value, str) and re.fullmatch(r"[A-Za-z0-9._-]{1,100}", value), "Missing compiler or executor version")
                versions[component + key.title()] = value
        require(is_hex(manifest["executor"].get("digestSha256")), "Missing executor template digest")
        identity = {**versions, "executorSha256": manifest["executor"]["digestSha256"],
            "publicProfileSha256": hashlib.sha256(json.dumps(pinned, sort_keys=True, separators=(",", ":")).encode()).hexdigest()}
        require(family not in self.report["artifacts"] or self.report["artifacts"][family] == identity,
                "Bundle artifact identity changed")
        self.report["artifacts"][family] = identity

    @staticmethod
    def check_bundle_report(result):
        require(result.get("format") == "cabol-bundle-check" and result.get("version") == 1 and
                is_hex(result.get("packageDigest")) and result.get("artifactReady") is True and
                result.get("deploymentReady") is True and result.get("proofVerified") == "not-requested" and
                result.get("chainOutcome") == "not-requested", "Bundle readiness result mismatch")

    def replay(self, family, bundle):
        scenarios = self.args.scenarios if family == "board" else self.args.scalar_scenarios
        result = self.command(family + "-prove", ["check", str(bundle), "--prove", str(Path(scenarios).resolve())],
                              witness=self.args.witness_config if family == "board" else None)
        required_circuits = {"post_message", "clear_message"} if family == "board" else {"set_counter"}
        require(result.get("format") == "cabol-midnight-proof-attestation" and result.get("version") == 1 and
                result.get("proofVerified") is True and result.get("networkId") == self.args.network and
                result.get("packageDigest") == self.report["packages"][family] and
                set(result.get("circuits", [])) == required_circuits and
                type(result.get("scenarioCount")) is int and result["scenarioCount"] > 0 and
                type(result.get("proofCount")) is int and result["proofCount"] >= len(required_circuits),
                "Proof attestation is missing verified bound scenarios")
        self.report["proofs"].append({"family": family, "packageDigest": result["packageDigest"],
            "proofVerified": True, "circuits": sorted(required_circuits), "scenarioCount": result["scenarioCount"],
            "proofCount": result["proofCount"], "evidenceRef": checked_uuid(result.get("evidenceRef"))})

    def confirmed(self, family, label, result, address=None):
        receipt = result.get("receipt", {})
        require(result.get("phase") == "reconciled" and result.get("status") == "success" and
                result.get("exitCode") == 0 and receipt.get("status") == "success", "Transaction is not confirmed and reconciled")
        require(is_hex(result.get("contractAddress")) and (address is None or result["contractAddress"] == address), "Transaction contract address mismatch")
        for key in ("txId", "txHash", "blockHash"):
            require(isinstance(receipt.get(key), str) and re.fullmatch(r"[a-fA-F0-9]{32,256}", receipt[key]), "Missing chain receipt identity")
        require(result.get("txId") == receipt["txId"] and type(receipt.get("blockHeight")) is int and receipt["blockHeight"] >= 0,
                "Missing indexer block height or mismatched transaction ID")
        require(all(row["txId"] != receipt["txId"] and row["txHash"] != receipt["txHash"] and
                    row["blockHeight"] <= receipt["blockHeight"] for row in self.report["transactions"]),
                "Duplicate transaction or decreasing indexer height")
        self.report["transactions"].append({"family": family, "step": label, "operationId": checked_uuid(result.get("operationId")),
            "contractAddress": result["contractAddress"], "packageDigest": self.report["packages"][family],
            **{key: receipt[key] for key in ("txId", "txHash", "blockHash", "blockHeight", "status")}})
        return result["contractAddress"]

    def read(self, family, address, label, expected):
        result = self.command(label, ["contract", address, "--read"], readonly=True)
        require(result.get("networkId") == self.args.network and result.get("contractAddress") == address and
                result.get("packageDigest") == self.report["packages"][family], "Read package or network identity mismatch")
        assert_ledger(result.get("ledger"), expected)
        self.report["reads"].append({"step": label, "family": family, "contractAddress": address,
            "packageDigest": result["packageDigest"], "ledgerAssertionsPassed": True,
            "verifierKeysCheckedByInstalledRead": True, "privateProvidersUnavailable": True})
        return {row["compactName"]: row["value"] for row in result["ledger"]}

    def observe_board_deployment(self, address, operation_id):
        first = None
        for step, action in zip(OBSERVATION_STEPS, ("status", "resume", "resume")):
            result = self.command(step, ["transaction", operation_id, action], readonly=True)
            require(result.get("operationId") == operation_id, "Observed deployment operation ID changed")
            if first is None:
                self.confirmed("board", "deploy", result, address)
                first = result
            else:
                require(json.dumps(result, sort_keys=True) == json.dumps(first, sort_keys=True),
                        "Resume changed the complete deployment result")
            receipt = self.report["transactions"][-1]
            self.report["observations"].append({"step": step, "operationId": operation_id, "contractAddress": address,
                "phase": "reconciled", "exitCode": 0, "privateProvidersUnavailable": True,
                "receipt": {key: receipt[key] for key in ("status", "txId", "txHash", "blockHash", "blockHeight")}})

    def cycle(self, family, bundle):
        witness = self.args.witness_config if family == "board" else None
        result = self.command(family + "-deploy", ["deploy", str(bundle)], witness=witness, bare_address=family == "board")
        if family == "board":
            address = result
            operation_id = checked_uuid(self.report["steps"][-1].get("operationId"))
            self.observe_board_deployment(address, operation_id)
        else:
            address = self.confirmed(family, "deploy", result)
        description = self.command(family + "-describe", ["contract", address, "--describe"], readonly=True)
        require(description.get("packageDigest") == self.report["packages"][family] and
                description.get("networkId") == self.args.network, "Describe identity mismatch")
        def call(label, name, values=(), expected=0, override=None):
            result = self.command(family + "-" + label, ["contract", address, name, *values],
                                  expected=expected, witness=override or witness)
            if expected == 0:
                self.confirmed(family, label, result, address)
        if family == "board":
            vacant = {"board_status": {"kind": "uint", "decimal": "0"},
                      "current_message": {"kind": "bytes", "hex": "00" * 64},
                      "author_public_key": {"kind": "bytes", "hex": "00" * 32}}
            occupied = {"board_status": {"kind": "uint", "decimal": "1"},
                        "current_message": {"kind": "bytes", "hex": b"HELLO FROM CABOL".hex().ljust(128, "0")},
                        "author_public_key": "nonzero-key"}
            self.read(family, address, "board-initial", vacant)
            call("vacant-clear", "CLEAR-MESSAGE", expected=5)
            self.read(family, address, "board-after-vacant-rejection", vacant)
            call("post", "POST-MESSAGE", ["hex:" + occupied["current_message"]["hex"]])
            occupied = self.read(family, address, "board-posted", occupied)
            call("occupied-post", "POST-MESSAGE", ["ANOTHER MESSAGE"], expected=5)
            call("wrong-secret", "CLEAR-MESSAGE", expected=5, override=self.args.wrong_witness_config)
            self.read(family, address, "board-after-rejections", occupied)
            call("clear", "CLEAR-MESSAGE")
            self.read(family, address, "board-cleared", vacant)
            call("unknown-entry", "NO-SUCH-ENTRY", expected=2)
            self.read(family, address, "board-after-unknown", vacant)
        else:
            initial = {"counter": {"kind": "uint", "decimal": "0"}}
            updated = {"counter": {"kind": "uint", "decimal": "18446744073709551615"}}
            self.read(family, address, "scalar-initial", initial)
            call("set", "SET-COUNTER", ["18446744073709551615"])
            self.read(family, address, "scalar-updated", updated)
            call("bad-argument", "SET-COUNTER", ["18446744073709551616"], expected=2)
            self.read(family, address, "scalar-after-rejection", updated)

    def execute(self):
        self.prepare()
        self.prerequisites()
        bundles = {family: self.bundle(family) for family in ("board", "scalar")}
        # Preservation failure is syntactic, before publication; native/tool
        # interruption is covered separately by compiler lifecycle unit tests.
        invalid = self.work / "invalid-rebuild.cabol"
        invalid.write_text("THIS IS NOT A CABOL PROGRAM.\n")
        self.command("scalar-failed-rebuild", ["compile", str(invalid), "-o", str(bundles["scalar"])], expected=2)
        self.verify_bundle("scalar", bundles["scalar"], "scalar-preserved-check")
        relocated = self.work / "scalar relocated $(literal) `path`"
        shutil.copytree(bundles["scalar"], relocated)
        self.verify_bundle("scalar", relocated, "scalar-relocated-check")
        bundles["scalar"] = relocated
        if self.args.mode != "offline":
            empty = self.work / "empty-scenarios.json"
            write_json(empty, {"format": "cabol-midnight-proof-scenarios", "version": 1, "scenarios": []})
            self.command("empty-replay-rejected", ["check", str(bundles["scalar"]), "--prove", str(empty)], expected=2)
            vacant = self.work / "vacant-clear-scenarios.json"
            board_scenarios = load_json(Path(self.args.scenarios).resolve(strict=True))
            require(board_scenarios.get("format") == "cabol-midnight-proof-scenarios" and
                    board_scenarios.get("version") == 1 and isinstance(board_scenarios.get("scenarios"), list) and
                    bool(board_scenarios["scenarios"]), "Missing valid board scenario for vacant replay")
            witness_state = board_scenarios["scenarios"][0].get("privateState")
            require(isinstance(witness_state, dict) and bool(witness_state),
                    "Board scenario has no private witness state for vacant replay")
            write_json(vacant, {"format": "cabol-midnight-proof-scenarios", "version": 1,
                "scenarios": [{"privateState": witness_state,
                               "calls": [{"entrypoint": "CLEAR-MESSAGE", "arguments": []}]}]})
            self.command("board-vacant-replay-rejected", ["check", str(bundles["board"]), "--prove", str(vacant)],
                         expected=5, witness=self.args.witness_config)
            for family, bundle in bundles.items():
                self.replay(family, bundle)
                self.verify_bundle(family, bundle, family + "-post-proof-check")
        if self.args.live:
            for family, bundle in bundles.items():
                self.cycle(family, bundle)
        # Explicit relocation/tamper fixtures are public copies, never a product
        # repair. Keep both good originals and the relocated bundle for later SDK
        # checks; corrupt only this separate negative fixture.
        tampered = self.work / "scalar tamper $(literal) `path`"
        shutil.copytree(bundles["scalar"], tampered)
        executor = tampered / "contract/index.js"
        require(executor.is_file() and not executor.is_symlink(), "Missing generated executor")
        with executor.open("ab") as stream:
            stream.write(b"\n// acceptance tamper\n")
        self.command("scalar-tamper", ["check", str(tampered)], expected=3, readonly=True)

    def run(self):
        output = Path(self.args.output).resolve()
        # Never overwrite evidence from an earlier invocation.
        require(not output.exists() and output.parent.is_dir(), "Evidence output must be a new file in an existing directory")
        published = False

        def interrupted():
            was_pass = self.report["status"] == "pass"
            if was_pass or "failure" not in self.report:
                self.report.update(status="fail", failure="Acceptance interrupted; persistent state retained")
            if published and was_pass:
                # Only this invocation's successful exclusive write can be
                # retracted. Keep handlers nonthrowing through republication.
                output.unlink()
                write_json(output, self.report)

        try:
            with termination_guard(on_interrupt=interrupted) as checkpoint:
                try:
                    checkpoint()
                    self.execute()
                    checkpoint()
                    candidate = {**self.report, "status": "pass", "finishedEpochSeconds": int(time.time()),
                                 "elapsedSeconds": round(time.monotonic() - self.start, 3)}
                    validate_gate_report(candidate, evidence_kind="mock-orchestration" if self.mocked else "installed-product")
                    checkpoint()
                    self.report = candidate
                except GateError as error:
                    self.report.update(status="fail", failure=str(error))
                except (OSError, ValueError, TypeError, KeyError, AttributeError, subprocess.SubprocessError):
                    self.report.update(status="fail", failure="Acceptance input, prerequisite or CLI result is invalid")
                except KeyboardInterrupt:
                    interrupted()
                self.report["elapsedSeconds"] = round(time.monotonic() - self.start, 3)
                self.report["finishedEpochSeconds"] = int(time.time())
                write_json(output, self.report)
                published = True
                checkpoint()
        except GateError:
            # The protected exit hook has already made interrupted publication
            # failure-only; normal input errors are handled inside the scope.
            pass
        return self.report


def main():
    args = parser().parse_args()
    try:
        report = Acceptance(args).run()
        print("acceptance: " + report["status"], flush=True)
        return 0 if report["status"] == "pass" else 1
    except (GateError, OSError, ValueError):
        print("acceptance: cannot initialize or publish evidence", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
