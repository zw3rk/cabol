#!/usr/bin/env python3
"""Run one ordinary, opt-in C1 CABOL map package through the public path.

Private CLI output and runtime evidence stay in a fresh outside-checkout 0700
directory. This invokes two local proof-server calls; it never submits to a
wallet or chain. Public readback is from the strict local SDK ledger state.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import signal
import shutil
import stat
import subprocess
import sys
import time


ROOT = Path(__file__).resolve().parents[2]
CAPABILITY = {
    "id": "c1-map-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8,
    "circuits": [
        {"compactName": "insert_and_read", "queryShape": "insert-present-read"},
        {"compactName": "read_balance", "queryShape": "present-read"},
    ],
}
ACTIVE_CHILD: subprocess.Popen[bytes] | None = None
WALL_DEADLINE: float | None = None


class QualificationError(RuntimeError):
    pass


def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def private_dir(path: Path) -> Path:
    requested = path.expanduser()
    if requested.is_symlink():
        raise QualificationError("private directory must not be a symlink")
    resolved = requested.resolve()
    if any((parent / ".git").exists() for parent in (resolved, *resolved.parents)):
        raise QualificationError("private directory must be outside every checkout")
    if resolved.exists():
        if not resolved.is_dir() or any(resolved.iterdir()):
            raise QualificationError("private directory must be new or empty")
    else:
        resolved.mkdir(parents=True, mode=0o700)
    resolved.chmod(0o700)
    if stat.S_IMODE(resolved.stat().st_mode) != 0o700:
        raise QualificationError("private directory mode must be 0700")
    return resolved


def group_exists(pgid: int) -> bool:
    try:
        os.killpg(pgid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


def stop_owned_group(process: subprocess.Popen[bytes], grace: float = 5.0) -> None:
    """Stop only the isolated session created for this exact child PID."""
    pgid = process.pid
    if group_exists(pgid):
        try:
            os.killpg(pgid, signal.SIGTERM)
        except ProcessLookupError:
            pass
    try:
        process.communicate(timeout=grace)
    except subprocess.TimeoutExpired:
        pass
    if group_exists(pgid):
        try:
            os.killpg(pgid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    try:
        process.wait(timeout=2)
    except subprocess.TimeoutExpired:
        pass


def handle_signal(signum: int, _frame: object) -> None:
    if ACTIVE_CHILD is not None:
        stop_owned_group(ACTIVE_CHILD)
    raise SystemExit(128 + signum)


def run(label: str, argv: list[str], *, env: dict[str, str], cwd: Path,
        private: Path, expected: int = 0, expected_error_code: str | None = None,
        expected_stderr: str | None = None, timeout: int = 240) -> dict | None:
    global ACTIVE_CHILD
    if WALL_DEADLINE is None:
        raise QualificationError("overall deadline was not initialized")
    remaining = WALL_DEADLINE - time.monotonic()
    if remaining <= 0:
        raise QualificationError("overall qualification deadline exceeded")
    timeout = min(timeout, max(1, int(remaining)))
    process = subprocess.Popen(argv, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               start_new_session=True)
    ACTIVE_CHILD = process
    timed_out = False
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        timed_out = True
        stop_owned_group(process)
        stdout, stderr = process.communicate()
    except BaseException:
        stop_owned_group(process)
        raise
    finally:
        # Even a successful CLI can leave an owned subprocess in its session.
        if group_exists(process.pid):
            stop_owned_group(process)
        ACTIVE_CHILD = None
    for suffix, data in (("stdout", stdout), ("stderr", stderr)):
        target = private / f"{label}.{suffix}.log"
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
    if timed_out:
        raise QualificationError(f"{label} exceeded its {timeout}s deadline; see private logs") from None
    if process.returncode != expected:
        raise QualificationError(f"{label} returned {process.returncode}, expected {expected}; see private logs")
    if expected:
        if expected_error_code is None:
            return None
        try:
            error_result = json.loads(stdout)
        except (UnicodeDecodeError, json.JSONDecodeError):
            raise QualificationError(f"{label} did not return structured JSON refusal; see private logs") from None
        error = error_result.get("error") if isinstance(error_result, dict) else None
        if (error_result.get("format") != "cabol-midnight-product-result" or
                error_result.get("version") != 1 or error_result.get("ok") is not False or
                not isinstance(error, dict) or error.get("code") != expected_error_code or
                error.get("exitCode") != expected):
            raise QualificationError(f"{label} returned the wrong structured refusal; see private logs")
        if expected_stderr is not None and expected_stderr.encode() not in stderr:
            raise QualificationError(f"{label} omitted its expected diagnostic; see private logs")
        return error_result
    try:
        value = json.loads(stdout)
    except (UnicodeDecodeError, json.JSONDecodeError):
        raise QualificationError(f"{label} did not return JSON; see private logs") from None
    if not isinstance(value, dict):
        raise QualificationError(f"{label} returned a non-object JSON value")
    return value


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--cli", type=Path, required=True)
    parser.add_argument("--runtime-root", type=Path, required=True)
    parser.add_argument("--descriptor-checker", type=Path, required=True,
                        help="test-only executable calling Direct_package_check.check")
    parser.add_argument("--profile", type=Path, required=True)
    parser.add_argument("--audit-root", type=Path, required=True)
    parser.add_argument("--private-dir", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--timeout", type=int, default=240)
    parser.add_argument("--total-timeout", type=int, default=1200)
    return parser.parse_args()


def main() -> int:
    global WALL_DEADLINE
    os.umask(0o077)
    args = parse_args()
    if not 1 <= args.timeout <= 240:
        raise QualificationError("--timeout must be between 1 and 240 seconds")
    if not 1 <= args.total_timeout <= 1800:
        raise QualificationError("--total-timeout must be between 1 and 1800 seconds")
    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)
    source = args.source.expanduser().resolve(strict=True)
    # Preserve the repository-relative parser filename used by the captured
    # reference. Absolute input spelling changes located ABI bytes only.
    source_cli = str(source.relative_to(ROOT)) if source.is_relative_to(ROOT) else str(source)
    cli = args.cli.expanduser().resolve(strict=True)
    runtime = args.runtime_root.expanduser().resolve(strict=True)
    descriptor_checker = args.descriptor_checker.expanduser().resolve(strict=True)
    profile = args.profile.expanduser().resolve(strict=True)
    audit = args.audit_root.expanduser().resolve(strict=True)
    private = private_dir(args.private_dir)
    report = args.report.expanduser().resolve()
    if report.exists() or private == report or private in report.parents:
        raise QualificationError("public report must be a new path outside the private directory")
    if (not cli.is_file() or not os.access(cli, os.X_OK) or
            not descriptor_checker.is_file() or not os.access(descriptor_checker, os.X_OK)):
        raise QualificationError("CLI and production descriptor checker must be executable files")
    if not runtime.is_dir() or not profile.is_file() or not audit.is_dir():
        raise QualificationError("runtime root, profile, or audit root is missing")
    audit_manifest_path = audit / "audit-manifest.json"
    if not audit_manifest_path.is_file():
        raise QualificationError("audit root is missing audit-manifest.json")
    audit_manifest = json.loads(audit_manifest_path.read_text())
    if audit_manifest.get("source", {}).get("sha256") != digest(source):
        raise QualificationError("audit source digest differs from the ordinary source")

    WALL_DEADLINE = time.monotonic() + args.total_timeout
    env = os.environ.copy()
    env["CABOL_MIDNIGHT_MAP_READS"] = "1"
    env["CABOL_MIDNIGHT_RUNTIME_ROOT"] = str(runtime)
    # The ordinary public validator must refuse the private audit directory.
    run("audit-bundle-refusal", [str(cli), "check", str(audit), "--json"], env=env,
        cwd=ROOT, private=private, expected=3, expected_error_code="MIDNIGHT-PRODUCT-PACKAGE",
        timeout=args.timeout)
    flag_off_env = env.copy()
    flag_off_env.pop("CABOL_MIDNIGHT_MAP_READS", None)
    run("flag-off-source-refusal", [str(cli), "check", source_cli, "--json"],
        env=flag_off_env, cwd=ROOT, private=private, expected=2,
        expected_error_code="MIDNIGHT-PRODUCT-INPUT",
        expected_stderr="Map promotion requires CABOL_MIDNIGHT_MAP_READS=1", timeout=args.timeout)
    malformed_flag_env = env.copy()
    malformed_flag_env["CABOL_MIDNIGHT_MAP_READS"] = "true"
    run("malformed-flag-source-refusal", [str(cli), "check", source_cli, "--json"],
        env=malformed_flag_env, cwd=ROOT, private=private, expected=2,
        expected_error_code="MIDNIGHT-PRODUCT-INPUT",
        expected_stderr="Map promotion requires CABOL_MIDNIGHT_MAP_READS=1", timeout=args.timeout)
    checked_source = run("source-check", [str(cli), "check", source_cli, "--json"],
        env=env, cwd=ROOT, private=private, timeout=args.timeout)
    if checked_source.get("sourceChecked") is not True:
        raise QualificationError("ordinary source check did not confirm source")
    output_bundle = private / "ordinary-c1-bundle"
    compiled = run("compile", [str(cli), "compile", source_cli, "-o", str(output_bundle),
        "--profile", str(profile), "--timeout", str(args.timeout), "--json"],
        env=env, cwd=ROOT, private=private, timeout=args.timeout)
    if compiled.get("artifactReady") is not True or compiled.get("deploymentReady") is not True:
        raise QualificationError("ordinary compiler did not produce a ready deployable package")
    ordinary_manifest = json.loads((output_bundle / "manifest.json").read_text())
    if ordinary_manifest.get("mapCapability") != CAPABILITY:
        raise QualificationError("ordinary package mapCapability differs from the enrolled C1 subset")
    if ordinary_manifest.get("sourceDigestSha256") != digest(source):
        raise QualificationError("ordinary bundle source digest differs from source")
    audit_files = {row.get("path"): row.get("sha256") for row in audit_manifest.get("artifacts", [])}
    ordinary_files = {row.get("path"): row.get("sha256") for row in ordinary_manifest.get("files", [])}
    for artifact in ("contract.midnight-abi.json", "contract.midnight-exec.json",
                     "contract/index.js", "zkir/insert_and_read.bzkir", "zkir/read_balance.bzkir"):
        if audit_files.get(artifact) != ordinary_files.get(artifact):
            raise QualificationError(f"ordinary artifact differs from the C1 audit artifact: {artifact}")
    audit_circuits = {row.get("compactName") for row in audit_manifest.get("circuits", [])}
    if audit_circuits != {"insert_and_read", "read_balance"}:
        raise QualificationError("audit manifest does not enroll the exact C1 circuit pair")
    checked_bundle = run("ordinary-bundle-check", [str(cli), "check", str(output_bundle), "--json"],
        env=env, cwd=ROOT, private=private, timeout=args.timeout)
    if checked_bundle.get("packageDigest") != compiled.get("packageDigest"):
        raise QualificationError("ordinary checked package identity differs from compiler result")

    malformed = private / "malformed-capability-bundle"
    shutil.copytree(output_bundle, malformed)
    manifest_path = malformed / "manifest.json"
    malformed_manifest = json.loads(manifest_path.read_text())
    malformed_manifest["mapCapability"] = {**CAPABILITY, "valueWidth": 4}
    manifest_path.write_text(json.dumps(malformed_manifest, separators=(",", ":")) + "\n")
    run("malformed-capability-refusal", [str(cli), "check", str(malformed), "--json"],
        env=env, cwd=ROOT, private=private, expected=3,
        expected_error_code="MIDNIGHT-PRODUCT-PACKAGE", timeout=args.timeout)

    descriptor_value = run("production-descriptor-check", [str(descriptor_checker), str(output_bundle)],
        env=env, cwd=ROOT, private=private, timeout=args.timeout)
    if (descriptor_value.get("format") != "cabol-midnight-validated-bundle" or
            descriptor_value.get("packageDigest") != checked_bundle.get("packageDigest") or
            descriptor_value.get("manifest") != ordinary_manifest):
        raise QualificationError("validated descriptor is not the exact ordinary checked package")
    if descriptor_value.get("manifest", {}).get("mapCapability") != CAPABILITY:
        raise QualificationError("validated descriptor omitted the enrolled map capability")
    descriptor = private / "production-descriptor-check.stdout.log"

    node = runtime / "node"
    if not node.is_file() or not os.access(node, os.X_OK):
        raise QualificationError("runtime root has no pinned node executable")
    runtime_gate = run("runtime-flag-off-refusal", [str(node), str(ROOT / "scripts/test/midnight_c1_public_runtime.mjs"),
        str(output_bundle), str(runtime), str(private), str(descriptor), str(profile), "--runtime-flag-off"],
        env=flag_off_env, cwd=ROOT, private=private, expected=0, timeout=args.timeout)
    if (runtime_gate.get("format") != "cabol-midnight-c1-runtime-gate" or
            runtime_gate.get("refused") is not True or
            runtime_gate.get("errorCode") != "MIDNIGHT-PRODUCT-INPUT" or
            runtime_gate.get("sdkProviderInitialized") is not False or
            runtime_gate.get("sdkImportStarted") is not False):
        raise QualificationError("runtime map flag refusal did not occur before provider initialization")
    result = run("ordinary-sdk-cycle", [str(node), str(ROOT / "scripts/test/midnight_c1_public_runtime.mjs"),
        str(output_bundle), str(runtime), str(private), str(descriptor), str(profile)],
        env=env, cwd=ROOT, private=private, timeout=args.timeout)
    if (result.get("packageDigest") != checked_bundle.get("packageDigest") or
            result.get("acceptedCalls") != ["insert_and_read", "read_balance"] or
            result.get("proofCount") != 2 or result.get("localLedgerVerified") is not True or
            result.get("emptyStateRead") is not True or result.get("publicReadback") is not True or
            result.get("chainSubmitted") is not False):
        raise QualificationError("ordinary SDK result did not confirm the C1 public cycle")

    output = {"format": "cabol-midnight-c1-public-qualification", "version": 1,
        "source": source.name, "sourceSha256": digest(source),
        "cliSha256": digest(cli), "runtimeNodeSha256": digest(node),
        "descriptorCheckerSha256": digest(descriptor_checker),
        "packageDigest": checked_bundle["packageDigest"],
        "mapCapability": CAPABILITY, "acceptedCircuits": result["acceptedCalls"],
        "proofCount": result["proofCount"], "localLedgerVerified": True,
        "emptyStateRead": True, "publicReadback": True,
        "readbackProvenance": "strict-local-sdk-ledger-state", "chainSubmitted": False}
    report.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(report, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(fd, "w") as stream:
        json.dump(output, stream, indent=2)
        stream.write("\n")
        stream.flush()
        os.fsync(stream.fileno())
    print(json.dumps(output, separators=(",", ":")))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (QualificationError, OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(f"C1 qualification failed: {error}", file=sys.stderr)
        raise SystemExit(1) from None
