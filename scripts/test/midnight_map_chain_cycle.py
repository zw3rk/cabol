#!/usr/bin/env python3
"""Bounded live C1 map cycle through the installed CABOL product CLI.

The driver never builds or calls SDK methods directly. It checks an existing
validated bundle, deploys it through ``cabol``, observes confirmed receipts,
then exercises absent/present map calls and verifies public ledger readback.
Network writes require explicit ``--live``. Raw CLI output is held in memory;
reports contain only public identities, fixed result classifications and chain
receipt fields.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import selectors
import signal
import stat
import subprocess
import sys
import time
import uuid

STORE = Path("/nix/store")
LIMIT = 2 * 1024 * 1024
COMMAND_TIMEOUT_MAX = 1800
TOTAL_TIMEOUT_MAX = 7200
RUNTIME_PINS = {"nodeMajor": 24, "compactRuntime": "0.16.0", "compactJs": "2.5.0",
                "midnightJs": "4.0.4", "walletFacade": "3.0.0", "proofServer": "8.0.3"}
SERIALIZER = {"kind": "cabol-ocaml", "format": "ir-source-v2", "major": 2, "minor": 0,
              "revision": "b3551952593f44e82308ca4802bfb849453ea199"}
CAPABILITY = {"id": "c1-map-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8}
FORMAT = "cabol-midnight-map-chain-cycle"
VERSION = 1
ACTIVE: subprocess.Popen[bytes] | None = None
INTERRUPTED = False


class DriverError(Exception):
    def __init__(self, classification: str, reason: str):
        super().__init__(reason)
        self.classification = classification
        self.reason = reason


def require(condition: bool, classification: str, reason: str) -> None:
    if not condition:
        raise DriverError(classification, reason)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "SETUP", "duplicate-json-field")
        result[key] = value
    return result


def load_json(path: Path):
    require(path.is_file() and path.stat().st_size <= LIMIT, "SETUP", "json-file-missing-or-large")
    try:
        return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
    except (OSError, UnicodeError, json.JSONDecodeError):
        raise DriverError("SETUP", "json-file-invalid") from None


def digest_json(value) -> str:
    encoded = json.dumps(value, sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(encoded).hexdigest()


def is_hex(value, minimum=64, maximum=256) -> bool:
    return isinstance(value, str) and minimum <= len(value) <= maximum and len(value) % 2 == 0 and re.fullmatch(r"[a-fA-F0-9]+", value) is not None


def parse_key(value: str, field: str) -> str:
    require(isinstance(value, str) and re.fullmatch(r"[a-fA-F0-9]{64}", value) is not None,
            "INPUT", field + "-must-be-32-byte-hex")
    return value.lower()


def parse_uint64(value: str) -> str:
    require(isinstance(value, str) and re.fullmatch(r"(?:0|[1-9][0-9]*)", value) is not None,
            "INPUT", "value-must-be-canonical-uint64-decimal")
    require(int(value) <= 2**64 - 1, "INPUT", "value-exceeds-uint64")
    return value


def is_inside_checkout(path: Path) -> bool:
    return any((parent / ".git").exists() for parent in (path, *path.parents))


def fresh_directory(raw: str, label: str) -> Path:
    given = Path(raw).expanduser()
    require(given.is_absolute(), "INPUT", label + "-must-be-absolute")
    require(not given.is_symlink(), "INPUT", label + "-must-not-be-symlink")
    path = given.resolve()
    require(not is_inside_checkout(path), "INPUT", label + "-must-be-outside-checkout")
    if path.exists():
        require(path.is_dir() and not any(path.iterdir()), "INPUT", label + "-must-be-new-or-empty")
    else:
        path.mkdir(parents=True, mode=0o700)
    path.chmod(0o700)
    require(stat.S_IMODE(path.stat().st_mode) == 0o700, "INPUT", label + "-must-have-mode-0700")
    return path


def stop_group(process: subprocess.Popen[bytes], grace: float = 1.0) -> bool:
    # The process may have exited while a child still owns this session.  Do
    # not use communicate() as the grace-period wait: it can return as soon as
    # the leader exits (or hang on inherited pipes), neither of which says the
    # process group has stopped.
    if getattr(process, "_cabol_group_stopped", False):
        return True
    pgid = process.pid
    try:
        os.killpg(pgid, signal.SIGTERM)
    except ProcessLookupError:
        process._cabol_group_stopped = True
        return True
    except PermissionError:
        return False

    deadline = time.monotonic() + max(0.0, grace)
    while time.monotonic() < deadline:
        process.poll()  # reap the leader; never wait on pipes held by descendants
        time.sleep(min(0.02, max(0.0, deadline - time.monotonic())))

    # Signal the group unconditionally after grace. Some platforms report
    # EPERM for signal 0 against an exited group leader, so do not probe first.
    try:
        os.killpg(pgid, signal.SIGKILL)
    except ProcessLookupError:
        process._cabol_group_stopped = True
    except PermissionError:
        return False

    try:
        process.wait(timeout=2)
    except subprocess.TimeoutExpired:
        return False
    # A successful group SIGKILL can precede descendant exit/reaping. Keep
    # checking the owned group for a bounded interval; EPERM is inconclusive,
    # never evidence that cleanup completed.
    reap_deadline = time.monotonic() + 2.0
    while True:
        try:
            os.killpg(pgid, 0)
        except ProcessLookupError:
            process._cabol_group_stopped = True
            return True
        except PermissionError:
            pass
        if time.monotonic() >= reap_deadline:
            return False
        time.sleep(0.02)


def signal_handler(signum, _frame):
    global INTERRUPTED
    INTERRUPTED = True
    if ACTIVE is not None:
        stop_group(ACTIVE)
    raise SystemExit(128 + signum)


def run_cli(label: str, argv: list[str], *, env: dict[str, str], cwd: Path,
            deadline: float, timeout: int = 600, expected: int = 0) -> tuple[dict, int]:
    global ACTIVE
    require(not INTERRUPTED, "ENVIRONMENT", "interrupted")
    remaining = deadline - time.monotonic()
    require(remaining > 0, "ENVIRONMENT", "total-deadline-exceeded")
    child = subprocess.Popen(argv, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             start_new_session=True)
    ACTIVE = child
    out = bytearray()
    err = bytearray()
    selector = selectors.DefaultSelector()
    start = time.monotonic()
    try:
        selector.register(child.stdout, selectors.EVENT_READ, out)
        selector.register(child.stderr, selectors.EVENT_READ, err)
        cutoff = min(deadline, start + timeout)
        while selector.get_map() or child.poll() is None:
            require(not INTERRUPTED, "ENVIRONMENT", "interrupted")
            require(time.monotonic() < cutoff, "ENVIRONMENT", label + "-deadline-exceeded")
            for key, _ in selector.select(0.2):
                chunk = os.read(key.fileobj.fileno(), 65536)
                if chunk:
                    key.data.extend(chunk)
                    require(len(out) + len(err) <= LIMIT, "ENVIRONMENT", label + "-output-too-large")
                else:
                    selector.unregister(key.fileobj)
        code = child.wait()
    except BaseException:
        stop_group(child)
        raise
    finally:
        stopped = stop_group(child)
        selector.close()
        if child.stdout is not None:
            child.stdout.close()
        if child.stderr is not None:
            child.stderr.close()
        ACTIVE = None
        require(stopped, "ENVIRONMENT", label + "-process-group-not-stopped")
    try:
        parsed = json.loads(out, object_pairs_hook=unique_object)
    except (UnicodeDecodeError, json.JSONDecodeError):
        raise DriverError("ENVIRONMENT", label + "-invalid-json-result") from None
    require(isinstance(parsed, dict), "ENVIRONMENT", label + "-result-not-object")
    if code != expected:
        error = parsed.get("error")
        error_code = error.get("code") if isinstance(error, dict) else None
        classification = {
            "MIDNIGHT-PRODUCT-REJECT": "REJECT",
            "MIDNIGHT-PRODUCT-INPUT": "INPUT",
            "MIDNIGHT-PRODUCT-PACKAGE": "SETUP",
            "MIDNIGHT-PRODUCT-ENVIRONMENT": "ENVIRONMENT",
            "MIDNIGHT-PRODUCT-CHAIN": "CHAIN",
            "MIDNIGHT-PRODUCT-PENDING": "ENVIRONMENT",
            "MIDNIGHT-PRODUCT-RESERVED": "ENVIRONMENT",
        }.get(error_code, "ENVIRONMENT")
        raise DriverError(classification, label + "-unexpected-cli-outcome")
    if expected == 0:
        require(parsed.get("format") != "cabol-midnight-product-result" or parsed.get("ok") is not False,
                "ENVIRONMENT", label + "-unexpected-product-error")
        return parsed, code
    error = parsed.get("error")
    require(parsed.get("format") == "cabol-midnight-product-result" and parsed.get("version") == 1 and
            parsed.get("ok") is False and isinstance(error, dict) and error.get("exitCode") == expected,
            "ENVIRONMENT", label + "-error-envelope-mismatch")
    if expected == 2:
        require("operationId" not in parsed, "ENVIRONMENT", label + "-input-error-created-operation")
    return {"errorCode": error.get("code"), "exitCode": error.get("exitCode")}, code


def common_args(args) -> list[str]:
    # All product CLI calls receive explicit network/profile/state and JSON.
    return ["--profile", str(args.profile_path), "--network", args.network,
            "--state-dir", str(args.state_path), "--timeout", str(args.command_timeout), "--json"]


def source_check_args(cli: Path, source: Path, base: list[str]) -> list[str]:
    return [str(cli), "check", str(source), *base]


def is_c1_map_row(row: dict) -> bool:
    """Check the emitted declaration ABI boundary, not just a capability label."""
    if (row.get("storage") != "ledger" or
            row.get("compactType") != "Map<Bytes<32>, Uint<64>>" or
            row.get("boundaryKind") != "map" or
            row.get("mapOf") != {"key_type": "BYTESTRING", "value_type": "INTEGER"}):
        return False
    if row.get("fieldPayloadRequired") is not False:
        return False
    if any(row.get(name) is not None for name in (
            "occursCount", "exactByteLength", "byteLengthPolicy", "minimumInteger",
            "vectorElementType", "vectorElementKind")):
        return False
    if (row.get("usage") == "DATA" or row.get("returnUsage") == "DATA" or
            row.get("fieldPayloadKind") == "raw-data" or
            row.get("returnFieldPayloadKind") == "raw-data"):
        return False
    boundary = row.get("mapBoundary")
    if not isinstance(boundary, dict) or set(boundary) != {"key", "value"}:
        return False
    key, value = boundary["key"], boundary["value"]
    return (
        isinstance(key, dict) and key.get("mapType") == "BYTESTRING" and
        key.get("compactType") == "Bytes<32>" and key.get("exactByteLength") == 32 and
        key.get("boundaryKind") == "bytes" and key.get("byteLengthPolicy") == "exact" and
        key.get("fieldPayloadRequired") is False and
        isinstance(value, dict) and value.get("mapType") == "INTEGER" and
        value.get("compactType") == "Uint<64>" and value.get("boundaryKind") == "uint" and
        value.get("minimumInteger") == 0 and value.get("exactByteLength") is None and
        value.get("byteLengthPolicy") is None and value.get("fieldPayloadRequired") is False
    )


def declaration_abi(abi: dict) -> dict:
    declaration = abi.get("declarationAbi")
    require(abi.get("format") == "cabol-midnight-abi" and abi.get("version") == 1 and
            abi.get("target") == "MIDNIGHT-ZKIR-V1" and
            abi.get("abiVersion") == "cabol-midnight-abi-v1" and
            abi.get("abiSchemaVersion") == 3 and isinstance(declaration, dict) and
            declaration.get("version") == 3 and
            declaration.get("abiVersion") == "cabol-midnight-abi-v1",
            "SETUP", "bundle-abi-invalid")
    return declaration


def validate_bundle(args, env, deadline) -> tuple[dict, dict, dict]:
    package, _ = run_cli("bundle-check", [str(args.cli), "check", str(args.bundle), "--json"],
                         env=env, cwd=args.private_path, deadline=deadline)
    manifest = load_json(args.bundle / "manifest.json")
    abi = load_json(args.bundle / "contract.midnight-abi.json")
    require(package.get("format") == "cabol-bundle-check" and package.get("artifactReady") is True and
            package.get("deploymentReady") is True and package.get("proofVerified") == "not-requested",
            "SETUP", "bundle-not-deployment-ready")
    manifest_digest = sha256(args.bundle / "manifest.json")
    require(package.get("packageDigest") == manifest_digest, "SETUP", "bundle-digest-mismatch")
    capability = manifest.get("mapCapability")
    require(isinstance(capability, dict) and all(capability.get(k) == v for k, v in CAPABILITY.items()) and
            isinstance(capability.get("circuits"), list), "SETUP", "map-capability-not-admitted")
    for circuit in capability["circuits"]:
        require(isinstance(circuit, dict) and isinstance(circuit.get("compactName"), str) and
                circuit.get("queryShape") in ("present-read", "insert-present-read"),
                "SETUP", "map-capability-circuit-row-invalid")
    circuit_names = [row["compactName"] for row in capability["circuits"]]
    require(len(circuit_names) == len(set(circuit_names)), "SETUP", "map-capability-circuit-duplicate")
    declaration = declaration_abi(abi)
    storage = declaration.get("storage")
    entries = declaration.get("entries")
    require(isinstance(storage, list) and isinstance(entries, list), "SETUP", "bundle-abi-rows-missing")
    map_rows = [row for row in storage if isinstance(row, dict) and
                (row.get("boundaryKind") == "map" or row.get("mapOf") is not None or
                 isinstance(row.get("compactType"), str) and row["compactType"].startswith("Map<"))]
    ledger_rows = [row for row in storage if isinstance(row, dict) and row.get("storage") == "ledger"]
    require(len(map_rows) == len(ledger_rows) == 1 and ledger_rows[0] == map_rows[0],
            "SETUP", "bundle-must-have-exactly-one-map-cell")
    cells = [row for row in storage if isinstance(row, dict) and row.get("sourceName") == args.cell]
    insert = [row for row in entries if isinstance(row, dict) and row.get("sourceName") == args.insert_entry]
    read = [row for row in entries if isinstance(row, dict) and row.get("sourceName") == args.read_entry]
    require(len(cells) == len(insert) == len(read) == 1 and insert[0] != read[0],
            "INPUT", "mapping-does-not-identify-unique-abi-rows")
    cell = cells[0]
    require(is_c1_map_row(cell),
            "SETUP", "mapped-cell-is-not-c1-map")
    shapes = {row["compactName"]: row["queryShape"] for row in capability["circuits"]}
    require(shapes.get(insert[0].get("compactName")) == "insert-present-read" and
            shapes.get(read[0].get("compactName")) == "present-read",
            "SETUP", "mapped-entry-query-shapes-invalid")
    return package, manifest, {"cell": cell, "insert": insert[0], "read": read[0]}


def read_ledger(result: dict, *, network: str, address: str, package_digest: str,
                cell_name: str) -> list[dict]:
    require(result.get("networkId") == network and result.get("contractAddress") == address and
            result.get("packageDigest") == package_digest, "ENVIRONMENT", "public-read-identity-mismatch")
    rows = result.get("ledger")
    require(isinstance(rows, list), "ENVIRONMENT", "public-read-ledger-missing")
    matches = [row for row in rows if isinstance(row, dict) and row.get("sourceName") == cell_name]
    value = matches[0].get("value") if len(matches) == 1 else None
    require(isinstance(value, dict) and value.get("kind") == "map" and
            isinstance(value.get("entries"), list), "ENVIRONMENT", "public-map-cell-missing")
    entries = value["entries"]
    previous = None
    normalized = []
    for row in entries:
        require(isinstance(row, dict), "ENVIRONMENT", "public-map-row-invalid")
        key = row.get("key")
        value = row.get("value")
        require(isinstance(key, dict) and isinstance(value, dict),
                "ENVIRONMENT", "public-map-entry-invalid")
        require(key.get("kind") == "bytes" and is_hex(key.get("hex"), 64, 64) and
                value.get("kind") == "uint" and isinstance(value.get("decimal"), str) and
                re.fullmatch(r"(?:0|[1-9][0-9]*)", value["decimal"]) is not None and
                int(value["decimal"]) <= 2**64 - 1, "ENVIRONMENT", "public-map-entry-invalid")
        normalized_key = key["hex"].lower()
        require(previous is None or previous < normalized_key, "ENVIRONMENT", "public-map-entries-not-strictly-sorted")
        previous = normalized_key
        normalized.append({"key": normalized_key, "value": value["decimal"]})
    return normalized


def confirmed(result: dict, *, network: str, address: str | None = None) -> dict:
    receipt = result.get("receipt")
    require(result.get("phase") == "reconciled" and result.get("status") == "success" and
            result.get("exitCode") == 0 and isinstance(receipt, dict) and receipt.get("status") == "success",
            "ENVIRONMENT", "transaction-not-confirmed-success")
    contract = result.get("contractAddress")
    require(is_hex(contract) and (address is None or contract.lower() == address.lower()),
            "ENVIRONMENT", "transaction-contract-address-mismatch")
    require(isinstance(result.get("operationId"), str) and re.fullmatch(r"[A-Za-z0-9-]{1,128}", result["operationId"]),
            "ENVIRONMENT", "transaction-operation-id-missing")
    require(is_hex(result.get("txId")) and result.get("txId") == receipt.get("txId") and
            is_hex(receipt.get("txHash")) and is_hex(receipt.get("blockHash")) and
            type(receipt.get("blockHeight")) is int and 0 <= receipt["blockHeight"] <= 2**53 - 1,
            "ENVIRONMENT", "transaction-receipt-invalid")
    return {"operationId": result["operationId"], "contractAddress": contract,
            "txId": result["txId"], "txHash": receipt["txHash"],
            "blockHash": receipt["blockHash"], "blockHeight": receipt["blockHeight"],
            "status": receipt["status"]}


def report_json(path: Path, value: dict) -> None:
    require(not path.exists(), "INPUT", "report-path-already-exists")
    path.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            json.dump(value, stream, indent=2, sort_keys=True)
            stream.write("\n")
            stream.flush()
            os.fsync(stream.fileno())
    except BaseException:
        path.unlink(missing_ok=True)
        raise


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--live", action="store_true", help="Explicitly authorize deployment and contract writes")
    p.add_argument("--cli", type=Path, required=True, help="Installed immutable-store cabol executable")
    p.add_argument("--runtime-runner", type=Path, required=True, help="Pinned installed product runtime runner")
    p.add_argument("--profile", type=Path, required=True)
    p.add_argument("--network", choices=("devnet", "preprod"), required=True)
    p.add_argument("--state-directory", type=Path, required=True, help="Fresh private product state directory")
    p.add_argument("--private-dir", type=Path, required=True, help="Fresh private command scratch directory")
    p.add_argument("--report", type=Path, required=True, help="New public evidence report path")
    p.add_argument("--bundle", type=Path, required=True, help="Already compiled product bundle")
    p.add_argument("--source", type=Path, help="Optional source file for an installed source check")
    p.add_argument("--cell", required=True, help="Exact ABI sourceName for the map cell")
    p.add_argument("--insert-entry", required=True, help="Exact ABI sourceName for disclosed insert/read entry")
    p.add_argument("--read-entry", required=True, help="Exact ABI sourceName for read-only entry")
    p.add_argument("--key-hex", required=True, help="Primary 32-byte map key in hex")
    p.add_argument("--absent-key-hex", required=True, help="Distinct absent 32-byte map key in hex")
    p.add_argument("--value", required=True, help="Uint64 decimal value to disclose on insertion")
    p.add_argument("--command-timeout", type=int, default=600)
    p.add_argument("--total-timeout", type=int, default=3600)
    return p


def run(args) -> dict:
    require(args.live, "INPUT", "live-flag-required")
    require(1 <= args.command_timeout <= COMMAND_TIMEOUT_MAX and
            args.command_timeout <= args.total_timeout <= TOTAL_TIMEOUT_MAX,
            "INPUT", "invalid-command-or-total-deadline")
    args.cli = args.cli.resolve(strict=True)
    args.runtime_runner = args.runtime_runner.resolve(strict=True)
    require(args.cli.is_relative_to(STORE) and args.cli.name == "cabol" and args.cli.parent.name == "bin" and
            os.access(args.cli, os.X_OK), "SETUP", "cli-must-be-installed-nix-store-cabol")
    require(args.runtime_runner.is_relative_to(STORE) and args.runtime_runner.is_file() and
            os.access(args.runtime_runner, os.X_OK), "SETUP", "runtime-runner-must-be-installed")
    args.profile_path = args.profile.resolve(strict=True)
    args.bundle = args.bundle.resolve(strict=True)
    require(args.bundle.is_dir() and not args.bundle.is_symlink(), "SETUP", "bundle-must-be-real-directory")
    args.state_path = fresh_directory(str(args.state_directory), "state-directory")
    args.private_path = fresh_directory(str(args.private_dir), "private-dir")
    require(not (args.state_path == args.private_path or args.state_path in args.private_path.parents or
                 args.private_path in args.state_path.parents), "INPUT", "state-and-private-directories-must-be-separate")
    args.report = args.report.expanduser().absolute()
    require(not args.report.exists() and not is_inside_checkout(args.report.parent.resolve()),
            "INPUT", "report-must-be-new-and-outside-checkout")
    require(args.report not in (args.state_path, args.private_path) and
            args.state_path not in args.report.parents and args.private_path not in args.report.parents,
            "INPUT", "report-must-be-separate-from-private-state")
    args.cell = args.cell.strip()
    args.insert_entry = args.insert_entry.strip()
    args.read_entry = args.read_entry.strip()
    require(all((args.cell, args.insert_entry, args.read_entry)) and args.insert_entry != args.read_entry,
            "INPUT", "source-name-mapping-invalid")
    key_hex = parse_key(args.key_hex, "key-hex")
    absent_hex = parse_key(args.absent_key_hex, "absent-key-hex")
    require(key_hex != absent_hex, "INPUT", "primary-and-absent-keys-must-differ")
    value = parse_uint64(args.value)
    require(value == "171205", "INPUT", "cycle-value-must-be-171205")
    profile = load_json(args.profile_path)
    require(profile.get("format") == "cabol-midnight-profile" and profile.get("version") == 1 and
            profile.get("networkId") == args.network and profile.get("runtime") == RUNTIME_PINS,
            "SETUP", "profile-network-or-runtime-pins-invalid")
    zkir = profile.get("zkir")
    require(isinstance(zkir, dict) and zkir.get("version") == "2.1.0" and
            isinstance(zkir.get("sha256"), str) and re.fullmatch(r"[a-f0-9]{64}", zkir["sha256"]) and
            Path(zkir.get("path", "")).is_absolute(), "SETUP", "profile-zkir-pin-invalid")
    zkir_path = Path(zkir["path"]).resolve(strict=True)
    require(zkir_path.is_relative_to(STORE) and sha256(zkir_path) == zkir["sha256"],
            "SETUP", "profile-zkir-digest-mismatch")
    serializer = profile.get("serializer") or {}
    require(profile.get("irMinor") == 0 and isinstance(serializer, dict) and
            serializer.get("kind") == "cabol-ocaml" and serializer.get("format") == "ir-source-v2" and
            serializer.get("major") == 2 and serializer.get("minor") == 0 and
            serializer.get("revision", SERIALIZER["revision"]) == SERIALIZER["revision"],
            "SETUP", "profile-serializer-pin-invalid")
    require(args.runtime_runner.is_relative_to(STORE), "SETUP", "runtime-runner-root-invalid")
    profile_pins = {"networkId": args.network, "runtime": RUNTIME_PINS,
                    "zkirVersion": zkir["version"], "zkirSha256": zkir["sha256"],
                    "serializer": SERIALIZER, "irMinor": profile.get("irMinor")}
    report = {"format": FORMAT, "version": VERSION, "runId": str(uuid.uuid4()),
              "status": "fail", "classification": "SETUP", "networkId": args.network,
              "installedCliSha256": sha256(args.cli), "runtimeRunnerSha256": sha256(args.runtime_runner),
              "profilePinsSha256": digest_json(profile_pins), "bundleManifestSha256": sha256(args.bundle / "manifest.json"),
              "sourceSha256": sha256(args.source.resolve(strict=True)) if args.source else None,
              "mapping": {"cell": args.cell, "insertEntry": args.insert_entry, "readEntry": args.read_entry},
              "transactions": [], "observations": [], "outcomes": []}
    env = {"PATH": "/usr/bin:/bin", "HOME": str(args.private_path / "home"),
           "TMPDIR": str(args.private_path), "LANG": "C", "LC_ALL": "C",
           "CABOL_MIDNIGHT_MAP_READS": "1", "CABOL_MIDNIGHT_RUNTIME_RUNNER": str(args.runtime_runner)}
    (args.private_path / "home").mkdir(mode=0o700)
    deadline = time.monotonic() + args.total_timeout
    base = common_args(args)

    def invoke(label, argv, *, expected=0):
        return run_cli(label, argv, env=env, cwd=args.private_path, deadline=deadline,
                       timeout=args.command_timeout, expected=expected)

    source_check = None
    try:
        if args.source:
            source = args.source.resolve(strict=True)
            source_check, _ = invoke("source-check", source_check_args(args.cli, source, base))
            require(source_check.get("format") == "cabol-source-check" and
                    source_check.get("target") == "MIDNIGHT-ZKIR-V1" and
                    source_check.get("sourceChecked") is True and source_check.get("artifactReady") is False,
                    "SETUP", "installed-source-check-invalid")
        bundle_check, manifest, _ = validate_bundle(args, env, deadline)
        pinned = manifest.get("profile")
        require(isinstance(pinned, dict) and pinned.get("networkId") == args.network and
                pinned.get("runtime") == RUNTIME_PINS and pinned.get("irMinor") == profile.get("irMinor") and
                isinstance(pinned.get("zkir"), dict) and
                pinned.get("zkir", {}).get("sha256") == zkir.get("sha256") and
                pinned.get("serializer") == SERIALIZER,
                "SETUP", "bundle-profile-pins-mismatch")
        if args.source:
            require(manifest.get("sourceDigestSha256") == report["sourceSha256"],
                    "SETUP", "bundle-source-digest-mismatch")
        report["packageDigest"] = bundle_check["packageDigest"]
        report["sourceCheckPassed"] = source_check is not None
        address_result, _ = invoke("deploy", [str(args.cli), "deploy", str(args.bundle), *base])
        deployment = confirmed(address_result, network=args.network)
        address = deployment["contractAddress"]

        def add_transaction(step, receipt):
            previous = report["transactions"]
            require(all(row["txId"] != receipt["txId"] and row["txHash"] != receipt["txHash"] and
                        row["blockHeight"] <= receipt["blockHeight"] for row in previous),
                    "ENVIRONMENT", "duplicate-or-decreasing-transaction-receipt")
            previous.append({"step": step, **receipt})

        add_transaction("deploy", deployment)

        def observe(receipt):
            op_id = receipt["operationId"]
            first, _ = invoke("transaction-status", [str(args.cli), "transaction", op_id, "status", *base])
            second, _ = invoke("transaction-resume", [str(args.cli), "transaction", op_id, "resume", *base])
            confirmed(first, network=args.network, address=address)
            confirmed(second, network=args.network, address=address)
            require(first == second and confirmed(first, network=args.network, address=address) == receipt,
                    "ENVIRONMENT", "transaction-observation-not-idempotent")
            report["observations"].append({"operationId": op_id, "statusPhase": first["phase"],
                                           "resumePhase": second["phase"], "sameReceipt": True})
        observe(deployment)

        def public_read(label):
            result, _ = invoke(label, [str(args.cli), "contract", address, "--read", *base])
            rows = read_ledger(result, network=args.network, address=address,
                               package_digest=bundle_check["packageDigest"], cell_name=args.cell)
            return rows

        empty = public_read("read-empty")
        require(empty == [], "SETUP", "fresh-deployment-map-not-empty")
        report["outcomes"].append({"step": "read-empty", "classification": "CONFIRMED_EMPTY"})

        def reject_call(label, entry, values):
            result, _ = invoke(label, [str(args.cli), "contract", address, entry, *values, *base], expected=5)
            require(result == {"errorCode": "MIDNIGHT-PRODUCT-REJECT", "exitCode": 5},
                    "ENVIRONMENT", label + "-was-not-contract-reject")
            report["outcomes"].append({"step": label, "classification": "REJECT", "exitCode": 5})

        reject_call("absent-read-empty", args.read_entry, ["hex:" + key_hex])
        require(public_read("read-after-empty-reject") == empty, "ENVIRONMENT", "empty-reject-changed-public-map")
        report["outcomes"].append({"step": "empty-reject-state", "classification": "UNCHANGED"})

        for label, entry, values in (
            ("narrow-key-input", args.insert_entry, ["hex:00", value]),
            ("overflow-value-input", args.insert_entry, ["hex:" + key_hex, "18446744073709551616"]),
        ):
            result, _ = invoke(label, [str(args.cli), "contract", address, entry, *values, *base], expected=2)
            require(result == {"errorCode": "MIDNIGHT-PRODUCT-INPUT", "exitCode": 2},
                    "ENVIRONMENT", label + "-did-not-fail-as-input")
            report["outcomes"].append({"step": label, "classification": "INPUT", "exitCode": 2,
                                       "transactionSubmitted": False})
        require(public_read("read-after-input-controls") == empty, "ENVIRONMENT", "input-control-changed-public-map")

        inserted, _ = invoke("insert", [str(args.cli), "contract", address, args.insert_entry,
                                         "hex:" + key_hex, value, *base])
        insertion = confirmed(inserted, network=args.network, address=address)
        add_transaction("insert", insertion)
        observe(insertion)
        expected = [{"key": key_hex, "value": value}]
        require(public_read("read-after-insert") == expected, "ENVIRONMENT", "insert-readback-mismatch")
        report["outcomes"].append({"step": "read-after-insert", "classification": "CONFIRMED_PRESENT"})

        reject_call("absent-read-nonempty", args.read_entry, ["hex:" + absent_hex])
        require(public_read("read-after-nonempty-reject") == expected,
                "ENVIRONMENT", "nonempty-reject-changed-public-map")
        report["outcomes"].append({"step": "nonempty-reject-state", "classification": "UNCHANGED"})

        read_call, _ = invoke("read-present-call", [str(args.cli), "contract", address,
                                                     args.read_entry, "hex:" + key_hex, *base])
        present = confirmed(read_call, network=args.network, address=address)
        add_transaction("read-present-call", present)
        observe(present)
        final = public_read("final-public-ledger-read")
        require(final == expected, "ENVIRONMENT", "final-public-map-readback-mismatch")
        report["outcomes"].append({"step": "final-public-ledger-read", "classification": "VERIFIED",
                                   "entryCount": len(final), "valueMatches": True})
        report.update(status="pass", classification="PASS", contractAddress=address,
                      finishedEpochSeconds=int(time.time()))
        return report
    except DriverError as error:
        report["classification"] = error.classification
        report["failure"] = error.reason
        report["finishedEpochSeconds"] = int(time.time())
        return report


def main(argv=None) -> int:
    args = parser().parse_args(argv)
    previous = {sig: signal.getsignal(sig) for sig in (signal.SIGTERM, signal.SIGINT)}
    for sig in previous:
        signal.signal(sig, signal_handler)
    try:
        result = run(args)
        report_json(args.report.expanduser().absolute(), result)
        print(f"map cycle: {result['status']} ({result['classification']})", flush=True)
        return 0 if result["status"] == "pass" else 1
    except DriverError as error:
        safe = {"format": FORMAT, "version": VERSION, "status": "fail",
                "classification": error.classification, "failure": error.reason}
        try:
            report_json(args.report.expanduser().absolute(), safe)
        except (DriverError, OSError):
            pass
        print(f"map cycle: failed ({error.classification})", file=sys.stderr, flush=True)
        return 2
    except (OSError, ValueError, TypeError):
        print("map cycle: failed (SETUP)", file=sys.stderr, flush=True)
        return 2
    finally:
        for sig, handler in previous.items():
            signal.signal(sig, handler)


if __name__ == "__main__":
    raise SystemExit(main())
