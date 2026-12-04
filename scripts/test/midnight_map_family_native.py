#!/usr/bin/env python3
"""Generalized authentic C1 map source-to-SDK/proof qualification, five languages.

Each language is supplied by a --cases mapping (fixture source, frontend CLI,
entry/cell names, keys, values) -- never by hardcoded fixture names. Per
language the driver runs the reviewed production flow: public source check,
native compile, production descriptor validation, runtime flag-off refusal,
then the real native SDK cycle (empty read, empty/nonempty absent-key
preparation-only refusals with unchanged state, wrong-width/overflow input
controls, two proved SDK calls with strict local ledger verification, public
readback of 171205 and, where the mapping enables it, of max Uint64).

Requires a prepared local profile, an installed Midnight SDK runtime, built
frontend CLIs, and a running local proof server. All tool output and runtime
state stay in a fresh 0700 directory outside every checkout with mode-0600
files; stdout and the public report carry identities and counts only -- no
witness values, no SDK payloads, no raw errors. Nothing is submitted to a
chain. Family bundles are never compared against the audit bundle and are
never enrolled into any audit registry by this driver.

Capability handling is production-derived, never a fixed-name registry: the
exact header (id c1-map-bytes32-uint64-v1, cell 0, key 32, value 8) is
enforced, while circuit rows are actual per-bundle identities from the
validated ABI/exec. Entry/cell names are arbitrary and linked strictly by
sourceName; the chosen insert row must carry queryShape insert-present-read
and the read row present-read. Proof-service identity uses the existing
proof_service_qualification validator with an actual endpoint probe: exact
mode (default) refuses any version/profile mismatch and only records
nativeProofQualified when strict proofs and full service identity both hold;
compatibility mode records the mismatch explicitly without qualifying it.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import signal
import stat
import subprocess
import sys
import time
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_SCRIPT = ROOT / "scripts/test/midnight_map_family_runtime.mjs"

CAPABILITY_ID = "c1-map-bytes32-uint64-v1"
CAPABILITY_CELL = 0
CAPABILITY_KEY_WIDTH = 32
CAPABILITY_VALUE_WIDTH = 8
REQUIRED_QUERY_SHAPES = {"insert": "insert-present-read", "read": "present-read"}
CAPABILITY_HEADER = {
    "id": CAPABILITY_ID, "cell": CAPABILITY_CELL,
    "keyWidth": CAPABILITY_KEY_WIDTH, "valueWidth": CAPABILITY_VALUE_WIDTH,
    "requiredQueryShapes": dict(REQUIRED_QUERY_SHAPES),
}
CASES_FORMAT = "cabol-midnight-map-family-cases"
CASES_VERSION = 1
MAX_COMMAND_SECONDS = 240
MAX_TOTAL_SECONDS = 1800
READBACK_VALUE = "171205"
MAX_UINT64_VALUE = "18446744073709551615"
OVERFLOW_UINT64_VALUE = "18446744073709551616"
NARROW_KEY_HEX = "00"

ACTIVE_CHILD: subprocess.Popen[bytes] | None = None

NIX_STORE_ROOT = Path("/nix/store")


class DriverError(RuntimeError):
    pass


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def ensure_outside_checkouts(path: Path, label: str) -> None:
    for parent in (path, *path.parents):
        if (parent / ".git").exists():
            raise DriverError(f"{label} must be outside every Git checkout")


def safe_label(label: str) -> str:
    return "".join(ch if ch.isalnum() or ch in "-_" else "_" for ch in label)


def write_private(path: Path, value: object) -> None:
    data = (json.dumps(value, sort_keys=True, separators=(",", ":")) + "\n").encode()
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "wb") as output:
        output.write(data)
        output.flush()
        os.fsync(output.fileno())


def prepare_private_dir(path: Path) -> Path:
    requested = path.expanduser()
    if requested.exists() and requested.is_symlink():
        raise DriverError("Private directory must not be a symlink")
    resolved = requested.resolve()
    ensure_outside_checkouts(resolved, "Private directory")
    if resolved.exists():
        if not resolved.is_dir() or any(resolved.iterdir()):
            raise DriverError("Private directory must be a new or empty real directory")
    else:
        resolved.mkdir(parents=True, mode=0o700)
    resolved.chmod(0o700)
    if stat.S_IMODE(resolved.stat().st_mode) != 0o700:
        raise DriverError("Private directory must have mode 0700")
    return resolved


def group_alive(pgid: int) -> bool:
    try:
        os.killpg(pgid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


def is_nix_store_path(path: Path) -> bool:
    """True when a path lives under /nix/store.

    A /nix/store path is immutable by store claim once materialised
    (read-only); ordinary derivations may be input-addressed rather than
    content-addressed, so the flag records the store location only and
    claims nothing about how the bytes were built.
    """
    return NIX_STORE_ROOT in path.parents


# Production runtime modules imported by the harness runtime, resolved
# against the installed runtime root (flat top-level *.mjs). The harness
# script hash never stands in for these: production identity is the
# resolved runtime-root path plus these per-module digests.
REQUIRED_RUNTIME_MODULES = frozenset({
    "loader.mjs", "config.mjs", "call.mjs", "witnesses.mjs",
    "wallet.mjs", "read.mjs", "prove.mjs",
})


def runtime_root_identity(runtime_root: Path, *, label: str = "runtime root") -> dict:
    """Pin the resolved production runtime root and its flat *.mjs modules.

    Records the resolved real path (the reliable immutable Nix-store-root
    identity when under /nix/store), the store-location flag, and the
    sha256 of every flat top-level production *.mjs module. Refuses a
    missing root or any missing required module. Reads bytes fresh on
    every call so tampered modules cannot pass as recorded ones.
    """
    try:
        resolved = runtime_root.resolve(strict=True)
    except OSError:
        raise DriverError(f"{label} path is missing: {runtime_root}") from None
    if not resolved.is_dir():
        raise DriverError(f"{label} path is not a directory: {resolved}")
    names = sorted(path.name for path in resolved.glob("*.mjs") if path.is_file())
    if not names:
        raise DriverError(f"{label} has no production runtime modules: {resolved}")
    missing = sorted(REQUIRED_RUNTIME_MODULES - set(names))
    if missing:
        raise DriverError(f"{label} is missing runtime modules: {', '.join(missing)}")
    modules = {name: sha256(resolved / name) for name in names}
    return {"runtimeRoot": str(resolved),
            "nixStoreImmutable": is_nix_store_path(resolved),
            "moduleCount": len(names),
            "modules": modules}


def executable_identity(declared: Path, *, label: str) -> dict:
    """Identify the exact bytes that will be executed for one tool.

    Records the declared (invoked) spelling, the resolved real path (the
    underlying binary when the declared path is a symlink or wrapper link),
    and the sha256 of the resolved bytes, plus whether the resolved path is
    under /nix/store (immutable by store claim once materialised).
    No build provenance is claimed: a wrapper
    script's internal exec target is not chased, only the invoked bytes are
    pinned. The digest is read fresh on every call, so a rebuilt or tampered
    binary cannot pass as a previously recorded one.
    """
    try:
        resolved = declared.resolve(strict=True)
    except OSError:
        raise DriverError(f"{label} tool path is missing: {declared}") from None
    if not resolved.is_file():
        raise DriverError(f"{label} tool path is not a file: {resolved}")
    try:
        invoked = str(declared.relative_to(ROOT))
    except ValueError:
        invoked = str(declared)
    return {"invoked": invoked, "realpath": str(resolved),
            "sha256": sha256(resolved),
            "nixStoreImmutable": is_nix_store_path(resolved)}


# killpg may raise ProcessLookupError (group already gone) or
# PermissionError (group observable but beyond our signaling control, e.g. a
# reaped-but-uncollected group member under a restrictive supervisor). Both
# mean there is nothing further to signal; neither may mask the real error.
_SIGNAL_GONE: tuple[type[OSError], ...] = (ProcessLookupError, PermissionError)


def terminate_group(process: subprocess.Popen[bytes], grace: float = 5.0) -> None:
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except _SIGNAL_GONE:
        pass
    if process.poll() is None:
        try:
            process.communicate(timeout=grace)
        except subprocess.TimeoutExpired:
            pass
    # The leader may exit on TERM while an owned grandchild that ignores
    # TERM keeps our process group alive; a bare communicate return would
    # leak it. Inspect the owned group after the grace period and KILL
    # whatever survives, bounded.
    if group_alive(process.pid):
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except _SIGNAL_GONE:
            pass
        if process.poll() is None:
            try:
                process.communicate(timeout=2)
            except subprocess.TimeoutExpired:
                pass
    # A freshly KILLed group can read as alive until the supervisor collects
    # its members; wait boundedly for that collection, then return either
    # way. This never raises: leftover state is observable via group_alive.
    deadline = time.monotonic() + 1.0
    while group_alive(process.pid) and time.monotonic() < deadline:
        time.sleep(0.05)


def handle_signal(signum: int, _frame: object) -> None:
    if ACTIVE_CHILD is not None:
        terminate_group(ACTIVE_CHILD)
    raise SystemExit(128 + signum)


def run_command(label: str, argv: list[object], *, cwd: Path, env: dict[str, str],
                timeout: int, private_dir: Path) -> dict:
    """Run one bounded tool step in its own process group; capture privately."""
    global ACTIVE_CHILD
    command = [str(item) for item in argv]
    started = time.monotonic()
    process = subprocess.Popen(command, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               start_new_session=True)
    ACTIVE_CHILD = process
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        terminate_group(process)
        raise DriverError(f"{label} exceeded its {timeout}s deadline") from None
    except BaseException:
        terminate_group(process)
        raise
    finally:
        if group_alive(process.pid):
            terminate_group(process)
        ACTIVE_CHILD = None
    elapsed = time.monotonic() - started
    for suffix, data in (("stdout", stdout), ("stderr", stderr)):
        target = private_dir / f"{safe_label(label)}.{suffix}.log"
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as output:
            output.write(data)
    if process.returncode != 0:
        raise DriverError(f"{label} failed with exit code {process.returncode}; "
                          "private logs are in the 0700 run directory")
    try:
        result = json.loads(stdout)
    except (UnicodeDecodeError, json.JSONDecodeError):
        raise DriverError(f"{label} did not return valid JSON; "
                          "private logs are in the 0700 run directory") from None
    if not isinstance(result, dict):
        raise DriverError(f"{label} returned a non-object JSON value")
    result["_elapsedSeconds"] = round(elapsed, 3)
    return result


def clean_env() -> dict[str, str]:
    """Scrub secret-bearing CABOL state, then apply only the map opt-in."""
    env = {key: value for key, value in os.environ.items()
           if not (key.startswith("CABOL_MIDNIGHT_") or key.startswith("CABOL_PRIVACY_"))}
    env["CABOL_MIDNIGHT_MAP_READS"] = "1"
    return env


def parse_hex32(value: object, field: str) -> bytes:
    if not isinstance(value, str):
        raise DriverError(f"cases mapping field {field} must be a hex string")
    try:
        raw = bytes.fromhex(value)
    except ValueError:
        raise DriverError(f"cases mapping field {field} is not valid hex") from None
    if len(raw) != 32:
        raise DriverError(f"cases mapping field {field} must be exactly 32 bytes")
    return raw


def parse_uint64(value: object, field: str) -> int:
    if not isinstance(value, str) or not value.isdigit():
        raise DriverError(f"cases mapping field {field} must be a decimal Uint64 string")
    number = int(value)
    if not 0 <= number <= 2**64 - 1:
        raise DriverError(f"cases mapping field {field} is outside the full unsigned64 range")
    return number


def check_manifest_capability_header(manifest_cap: object) -> list[dict]:
    """Validate the exact production-derived header; return actual circuit rows.

    The header (id/cell/widths) is exact. Circuit rows are actual per-bundle
    identities from the validated ABI/exec: each row carries its real
    compactName plus a loader-derived queryShape. Names are never pinned here;
    the runtime enforces the chosen rows' shapes against the derived value.
    """
    if not isinstance(manifest_cap, dict):
        raise DriverError("bundle mapCapability must be an object")
    if (manifest_cap.get("id") != CAPABILITY_ID
            or manifest_cap.get("cell") != CAPABILITY_CELL
            or manifest_cap.get("keyWidth") != CAPABILITY_KEY_WIDTH
            or manifest_cap.get("valueWidth") != CAPABILITY_VALUE_WIDTH):
        raise DriverError("bundle mapCapability header differs from the C1 subset")
    circuits = manifest_cap.get("circuits")
    if not isinstance(circuits, list) or not circuits:
        raise DriverError("bundle mapCapability must list at least one actual circuit")
    for row in circuits:
        if (not isinstance(row, dict) or not isinstance(row.get("compactName"), str)
                or not row["compactName"]
                or row.get("queryShape") not in ("present-read", "insert-present-read")):
            raise DriverError("bundle mapCapability carries a malformed actual circuit row")
    names = [row["compactName"] for row in circuits]
    if len(set(names)) != len(names):
        raise DriverError("bundle mapCapability lists a duplicate circuit")
    return circuits


def shape_of(circuits: list[dict], compact_name: str) -> str | None:
    for row in circuits:
        if row.get("compactName") == compact_name:
            return row.get("queryShape")  # type: ignore[return-value]
    return None


def validate_runtime_report(sdk: dict, mapping: dict, *, package_digest: str) -> dict:
    """Validate the loader-derived runtime report against the cases mapping.

    Returns the derived capability plus selected actual source pins. Refuses
    swapped/wrong query shapes, mapping/selected-entry mismatches, missing
    refusals, weak proofs, wrong readback, or any chain submission.
    """
    if (sdk.get("format") != "cabol-midnight-map-family-runtime" or sdk.get("version") != 1
            or sdk.get("packageDigest") != package_digest):
        raise DriverError("SDK response is not for the exact compiled package")
    derived = sdk.get("derivedCapability")
    circuits = check_manifest_capability_header(derived)
    selected = sdk.get("selectedEntries")
    if not isinstance(selected, dict):
        raise DriverError("SDK response omits loader-produced selected entries")
    for key in ("cell", "insert", "read"):
        if not isinstance(selected.get(key), dict):
            raise DriverError(f"SDK response omits selected {key} metadata")
    if (selected["cell"].get("sourceName") != mapping["cell"]
            or selected["insert"].get("sourceName") != mapping["entries"]["insert"]
            or selected["read"].get("sourceName") != mapping["entries"]["read"]):
        raise DriverError("SDK selected entries do not match the cases mapping")
    if (selected["insert"].get("queryShape") != REQUIRED_QUERY_SHAPES["insert"]
            or selected["read"].get("queryShape") != REQUIRED_QUERY_SHAPES["read"]):
        raise DriverError("SDK selected entries carry the wrong loader-derived query shape")
    if shape_of(circuits, selected["insert"].get("compactName")) != REQUIRED_QUERY_SHAPES["insert"]:
        raise DriverError("derived capability disagrees on the insert query shape")
    if shape_of(circuits, selected["read"].get("compactName")) != REQUIRED_QUERY_SHAPES["read"]:
        raise DriverError("derived capability disagrees on the read query shape")
    accepted = sdk.get("acceptedCalls")
    expected_prefix = [mapping["entries"]["insert"], mapping["entries"]["read"]]
    if not isinstance(accepted, list) or accepted[:2] != expected_prefix:
        raise DriverError("SDK accepted calls do not follow the mapped insert/read order")
    if sdk.get("proofCount") != len(accepted) or sdk.get("proofCount") < 2:
        raise DriverError("SDK response did not confirm two proved calls")
    readback = sdk.get("publicReadbackEntries")
    if (sdk.get("localLedgerVerified") is not True
            or sdk.get("emptyStateRead") is not True
            or sdk.get("absentRefusalEmpty", {}).get("refused") is not True
            or sdk.get("absentRefusalEmpty", {}).get("stateUnchanged") is not True
            or sdk.get("absentRefusalNonempty", {}).get("refused") is not True
            or sdk.get("absentRefusalNonempty", {}).get("stateUnchanged") is not True
            or sdk.get("inputRefusals") != {"narrowKey": True, "overflowValue": True}
            or sdk.get("publicReadback") is not True
            or not isinstance(readback, dict)
            or readback.get(mapping["keys"]["primary"]) != READBACK_VALUE
            or (readback.get(mapping["keys"]["max64"]) != MAX_UINT64_VALUE
                if mapping["includeMax64"] else False)
            or sdk.get("readbackProvenance") != "strict-local-sdk-ledger-state"
            or sdk.get("chainSubmitted") is not False):
        raise DriverError("SDK response did not confirm the C1 family cycle")
    return {"derivedCapability": derived, "selectedEntries": selected}


def load_proof_service_validator():
    """Load the existing proof-service validator API (no secrets, no env)."""
    import importlib.util

    validator_path = ROOT / "scripts/midnight/proof_service_qualification.py"
    spec = importlib.util.spec_from_file_location(
        "proof_service_qualification", validator_path)
    if spec is None or spec.loader is None:
        raise DriverError("proof-service validator module is unavailable")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def load_cases(path: Path) -> list[dict]:
    """Validate the supplied cases mapping; fixture names are data, never code."""
    try:
        document = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise DriverError(f"cases file is not readable JSON: {error}") from None
    if not isinstance(document, dict) or document.get("format") != CASES_FORMAT:
        raise DriverError(f"cases file must use format {CASES_FORMAT!r}")
    if document.get("version") != CASES_VERSION:
        raise DriverError(f"cases file must use version {CASES_VERSION}")
    entries = document.get("languages")
    if not isinstance(entries, list) or not entries:
        raise DriverError("cases file must list at least one language")
    seen: set[str] = set()
    validated: list[dict] = []
    for row in entries:
        if not isinstance(row, dict):
            raise DriverError("each cases entry must be an object")
        frontend = row.get("frontend")
        source = row.get("source")
        cli = row.get("cli")
        mapping = row.get("mapping")
        if not isinstance(frontend, str) or not frontend or frontend in seen:
            raise DriverError("each cases entry needs a unique non-empty frontend name")
        seen.add(frontend)
        if not isinstance(source, str) or not source:
            raise DriverError(f"{frontend}: cases entry needs a fixture source path")
        if not isinstance(cli, str) or not cli:
            raise DriverError(f"{frontend}: cases entry needs a frontend CLI path")
        if not isinstance(mapping, dict):
            raise DriverError(f"{frontend}: cases entry needs a mapping object")
        names = mapping.get("entries")
        if (not isinstance(mapping.get("cell"), str) or not mapping["cell"]
                or not isinstance(names, dict)
                or not isinstance(names.get("insert"), str) or not names["insert"]
                or not isinstance(names.get("read"), str) or not names["read"]):
            raise DriverError(f"{frontend}: mapping needs a cell and insert/read entry names")
        keys = mapping.get("keys")
        if not isinstance(keys, dict):
            raise DriverError(f"{frontend}: mapping needs a keys object")
        primary = parse_hex32(keys.get("primary"), f"{frontend}.keys.primary")
        absent = parse_hex32(keys.get("absent"), f"{frontend}.keys.absent")
        if primary == absent:
            raise DriverError(f"{frontend}: absent key must differ from the primary key")
        include_max = mapping.get("includeMax64", False)
        if not isinstance(include_max, bool):
            raise DriverError(f"{frontend}: mapping includeMax64 must be a boolean")
        max_key = None
        if include_max:
            max_key = parse_hex32(keys.get("max64"), f"{frontend}.keys.max64")
            if max_key in (primary, absent):
                raise DriverError(f"{frontend}: max64 key must be distinct")
        values = mapping.get("values")
        if not isinstance(values, dict):
            raise DriverError(f"{frontend}: mapping needs a values object")
        if values.get("readback") != READBACK_VALUE:
            raise DriverError(f"{frontend}: mapping values.readback must be {READBACK_VALUE}")
        parse_uint64(values.get("readback"), f"{frontend}.values.readback")
        if values.get("max", MAX_UINT64_VALUE) != MAX_UINT64_VALUE:
            raise DriverError(f"{frontend}: mapping values.max must be 2^64-1")
        parse_uint64(values.get("max", MAX_UINT64_VALUE), f"{frontend}.values.max")
        # Static control vectors: the driver refuses these before any proving.
        if len(bytes.fromhex(NARROW_KEY_HEX)) == 32:
            raise DriverError("internal error: narrow control key is not narrow")
        parse_overflow = int(OVERFLOW_UINT64_VALUE)
        if parse_overflow <= 2**64 - 1:
            raise DriverError("internal error: overflow control value is in range")
        validated.append({"frontend": frontend, "source": source, "cli": cli,
                          "mapping": {"cell": mapping["cell"],
                                      "entries": {"insert": names["insert"], "read": names["read"]},
                                      "keys": {"primary": keys["primary"].lower(),
                                               "absent": keys["absent"].lower(),
                                               **({"max64": keys["max64"].lower()}
                                                  if include_max else {})},
                                      "values": {"readback": READBACK_VALUE,
                                                 "max": values.get("max", MAX_UINT64_VALUE)},
                                      "includeMax64": include_max}})
    return validated


def parser() -> argparse.ArgumentParser:
    result = argparse.ArgumentParser(description=__doc__)
    result.add_argument("--cases", type=Path, required=True,
                        help="supplied cases mapping JSON (fixture sources, CLIs, names)")
    result.add_argument("--profile", type=Path,
                        help="local proof profile (required unless --validate-only)")
    result.add_argument("--runtime-root", type=Path,
                        help="installed Midnight SDK runtime root (required unless --validate-only)")
    result.add_argument("--descriptor-checker", type=Path,
                        help="production Direct_package_check bridge (required unless --validate-only)")
    result.add_argument("--private-dir", type=Path,
                        help="new or empty 0700 directory outside every checkout")
    result.add_argument("--report", type=Path,
                        help="public JSON report path outside the private directory")
    result.add_argument("--language", action="append", dest="languages",
                        help="run only this frontend (repeatable); default runs all cases")
    result.add_argument("--validate-only", action="store_true",
                        help="check the cases mapping and control vectors without tools or server")
    result.add_argument("--mode", choices=("exact", "compatibility"), default="exact",
                        help="exact rejects any proof-server/profile mismatch; "
                             "compatibility records it explicitly without qualifying")
    result.add_argument("--build-info", type=Path, default=None,
                        help="optional proof-server build-info JSON for the validator")
    result.add_argument("--command-timeout", type=int, default=240)
    result.add_argument("--total-timeout", type=int, default=1400)
    return result


def check_local_endpoint(profile_data: dict) -> str:
    endpoint = profile_data.get("endpoints", {}).get("proofServer")
    if not isinstance(endpoint, str) or not endpoint.startswith(("http://", "https://")):
        raise DriverError("Profile must declare a proof-server endpoint")
    if urlsplit(endpoint).hostname not in {"localhost", "127.0.0.1", "::1"}:
        raise DriverError("Profile proof-server endpoint must be local")
    return endpoint


def qualify_language(frontend: str, source: Path, cli: Path, mapping: dict, *,
                     profile: Path, runtime_root: Path, runtime_node: Path,
                     descriptor_checker: Path, env: dict[str, str],
                     private_dir: Path, step_timeout: object,
                     cli_identity: dict | None = None) -> dict:
    """Run one supplied language through check/compile/descriptor/SDK proofs."""
    if not cli.is_file() or not os.access(cli, os.X_OK):
        raise DriverError(f"Missing frontend CLI executable for {frontend}")
    if cli_identity is None:
        cli_identity = executable_identity(cli, label=f"{frontend} CLI")
    bundle = private_dir / f"bundle-{frontend}"
    if bundle.exists():
        raise DriverError(f"Refusing to overwrite existing output for {frontend}")
    mapping_path = private_dir / f"mapping-{frontend}.json"
    write_private(mapping_path, mapping)
    sdk_work = private_dir / f"sdk-{frontend}"
    sdk_work.mkdir(mode=0o700)
    sdk_work.chmod(0o700)
    # Preserve the repository-relative parser filename: absolute input spelling
    # changes located ABI bytes only.
    source_arg = str(source.relative_to(ROOT)) if source.is_relative_to(ROOT) else str(source)

    print(f"{frontend}: source check started", flush=True)
    checked = run_command(f"{frontend}-check", [cli, "check", source_arg, "--json"],
                          cwd=ROOT, env=env, timeout=step_timeout(),
                          private_dir=private_dir)
    if checked.get("sourceChecked") is not True:
        raise DriverError(f"{frontend} source-check response did not confirm checked source")
    print(f"{frontend}: public compilation started", flush=True)
    compiled = run_command(f"{frontend}-compile",
                           [cli, "compile", source_arg, "-o", str(bundle),
                            "--profile", str(profile),
                            "--timeout", str(min(120, step_timeout())), "--json"],
                           cwd=ROOT, env=env, timeout=step_timeout(),
                           private_dir=private_dir)
    if (compiled.get("artifactReady") is not True
            or compiled.get("deploymentReady") is not True
            or compiled.get("proofVerified") != "not-requested"):
        raise DriverError(f"{frontend} compile response did not report a ready, unproved bundle")
    manifest = json.loads((bundle / "manifest.json").read_text())
    check_manifest_capability_header(manifest.get("mapCapability"))
    source_digest = sha256(source)
    if manifest.get("sourceDigestSha256") != source_digest:
        raise DriverError(f"{frontend} bundle source digest differs from the supplied fixture")
    abi = json.loads((bundle / "contract.midnight-abi.json").read_text())
    if abi.get("frontendProvenance", {}).get("frontend") != frontend:
        raise DriverError(f"{frontend} ABI frontend provenance is inconsistent")

    print(f"{frontend}: production descriptor check started", flush=True)
    descriptor = run_command(f"{frontend}-descriptor", [descriptor_checker, str(bundle)],
                             cwd=ROOT, env=env, timeout=step_timeout(),
                             private_dir=private_dir)
    if (descriptor.get("format") != "cabol-midnight-validated-bundle"
            or descriptor.get("packageDigest") != compiled.get("packageDigest")
            or descriptor.get("manifest") != manifest):
        raise DriverError(f"{frontend} validated descriptor is not the exact compiled package")
    check_manifest_capability_header(descriptor.get("manifest", {}).get("mapCapability"))
    descriptor_log = private_dir / f"{safe_label(frontend + '-descriptor')}.stdout.log"

    print(f"{frontend}: runtime opt-in gate started", flush=True)
    flag_off_env = {key: value for key, value in env.items()
                    if key != "CABOL_MIDNIGHT_MAP_READS"}
    gate = run_command(f"{frontend}-flag-off",
                       [runtime_node, RUNTIME_SCRIPT, str(bundle), str(runtime_root),
                        str(sdk_work), str(mapping_path), str(descriptor_log),
                        str(profile), "--runtime-flag-off"],
                       cwd=ROOT, env=flag_off_env, timeout=step_timeout(),
                       private_dir=private_dir)
    if (gate.get("format") != "cabol-midnight-map-family-runtime-gate"
            or gate.get("refused") is not True
            or gate.get("errorCode") != "MIDNIGHT-PRODUCT-INPUT"
            or gate.get("sdkProviderInitialized") is not False
            or gate.get("sdkImportStarted") is not False):
        raise DriverError(f"{frontend} runtime map flag refusal did not occur "
                          "before provider initialization")
    print(f"{frontend}: SDK cycle and proofs started", flush=True)
    sdk = run_command(f"{frontend}-sdk",
                      [runtime_node, RUNTIME_SCRIPT, str(bundle), str(runtime_root),
                       str(sdk_work), str(mapping_path), str(descriptor_log), str(profile)],
                      cwd=ROOT, env=env, timeout=step_timeout(),
                      private_dir=private_dir)
    pins = validate_runtime_report(sdk, mapping, package_digest=compiled.get("packageDigest"))
    print(f"{frontend}: source check, compile, SDK cycle, and proofs passed", flush=True)
    return {
        "frontend": frontend,
        "source": str(source.relative_to(ROOT)) if source.is_relative_to(ROOT) else str(source),
        "sourceSha256": source_digest,
        "cli": str(cli.relative_to(ROOT)) if cli.is_relative_to(ROOT) else str(cli),
        # Actual invoked CLI bytes: a Git HEAD alone cannot identify a
        # stale CLI, so each row pins the executed digest, the resolved
        # underlying path, and the Nix-store immutability flag.
        "cliSha256": cli_identity["sha256"],
        "cliRealpath": cli_identity["realpath"],
        "cliNixStoreImmutable": cli_identity["nixStoreImmutable"],
        "sourceChecked": True,
        "packageDigest": compiled.get("packageDigest"),
        "derivedCapability": pins["derivedCapability"],
        "selectedEntries": pins["selectedEntries"],
        "acceptedCalls": sdk.get("acceptedCalls"),
        "acceptedCircuits": sdk.get("acceptedCircuits"),
        "proofCount": sdk.get("proofCount"),
        "absentRefusals": {"empty": True, "nonempty": True, "stateUnchanged": True},
        "publicReadbackEntries": sdk.get("publicReadbackEntries"),
    }


def main() -> int:
    os.umask(0o077)
    args = parser().parse_args()
    if not 1 <= args.command_timeout <= MAX_COMMAND_SECONDS:
        raise DriverError(f"--command-timeout must be between 1 and {MAX_COMMAND_SECONDS}")
    if not 1 <= args.total_timeout <= MAX_TOTAL_SECONDS:
        raise DriverError(f"--total-timeout must be between 1 and {MAX_TOTAL_SECONDS}")
    cases = load_cases(args.cases.expanduser().resolve(strict=True))
    if args.validate_only:
        # Source-only mapping validation: no tools, no profile, no server.
        summary = {"format": "cabol-midnight-map-family-cases-validation", "version": 1,
                   "capabilityHeader": CAPABILITY_HEADER,
                   "languages": [{"frontend": row["frontend"],
                                  "cell": row["mapping"]["cell"],
                                  "entries": row["mapping"]["entries"],
                                  "keyBytes": 32, "readbackValue": READBACK_VALUE,
                                  "includeMax64": row["mapping"]["includeMax64"]} for row in cases],
                   "controls": {"narrowKeyHex": NARROW_KEY_HEX,
                                "overflowValue": OVERFLOW_UINT64_VALUE,
                                "absentKeysDistinct": True}}
        print(json.dumps(summary, separators=(",", ":")))
        return 0
    for required in ("profile", "runtime_root", "descriptor_checker", "private_dir", "report"):
        if getattr(args, required) is None:
            raise DriverError(f"--{required.replace('_', '-')} is required without --validate-only")
    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)
    profile = args.profile.expanduser().resolve(strict=True)
    profile_data = json.loads(profile.read_text())
    endpoint = check_local_endpoint(profile_data)
    runtime_root = args.runtime_root.expanduser().resolve(strict=True)
    runtime_node = runtime_root / "node"
    if (not runtime_root.is_dir() or not runtime_node.is_file()
            or not os.access(runtime_node, os.X_OK)):
        raise DriverError("Runtime root must be a directory with a pinned node executable")
    descriptor_checker = args.descriptor_checker.expanduser().resolve(strict=True)
    if not descriptor_checker.is_file() or not os.access(descriptor_checker, os.X_OK):
        raise DriverError("Descriptor checker must be an executable production bridge")
    if not RUNTIME_SCRIPT.is_file():
        raise DriverError("Map-family runtime script is missing from scripts/test")
    private_dir = prepare_private_dir(args.private_dir)
    report_path = args.report.expanduser().resolve()
    if report_path == private_dir or private_dir in report_path.parents:
        raise DriverError("Public report must be outside the private directory")
    if report_path.exists():
        raise DriverError("Refusing to overwrite an existing public report")
    selected = cases
    if args.languages:
        wanted = set(args.languages)
        unknown = wanted - {row["frontend"] for row in cases}
        if unknown:
            raise DriverError(f"Unknown frontend in --language: {sorted(unknown)}")
        if len(wanted) != len(args.languages):
            raise DriverError("--language may select each frontend only once")
        selected = [row for row in cases if row["frontend"] in wanted]
    validator = load_proof_service_validator()
    try:
        observed_version = validator.fetch_version(endpoint, timeout=5)
    except Exception:
        raise DriverError("Could not read the configured local proof-server version") from None
    build_info = None
    if args.build_info is not None:
        try:
            build_info = json.loads(args.build_info.expanduser().resolve(strict=True).read_text())
        except (OSError, json.JSONDecodeError) as error:
            raise DriverError(f"build-info file is not readable JSON: {error}") from None
    # Full profile pins plus endpoint-probe identity via the existing validator
    # API. Caller-supplied versions never qualify; only an actual probe does.
    # No env secrets are inherited: clean_env scrubbed them before this point.
    service_report = validator.qualify(observed_version, profile_data,
                                       build_info=build_info,
                                       observed_provenance="endpoint-probe")
    service_identity_matched = bool(service_report.get("serviceIdentityMatched"))
    if args.mode == "exact" and service_report.get("status") != "identity-matched":
        raise DriverError(
            f"exact qualification refused: proof-service status "
            f"{service_report.get('status')} "
            f"(observed={service_report.get('observedVersion')!r} "
            f"profile={service_report.get('profilePin')!r}); "
            "rerun with --mode compatibility to record it explicitly")
    deadline = time.monotonic() + args.total_timeout

    def step_timeout() -> int:
        remaining = int(deadline - time.monotonic())
        if remaining <= 0:
            raise DriverError("Overall validation deadline exceeded")
        return min(args.command_timeout, remaining)

    env = clean_env()
    env["CABOL_MIDNIGHT_RUNTIME_ROOT"] = str(runtime_root)
    node_identity = executable_identity(runtime_node, label="runtime node")
    descriptor_identity = executable_identity(descriptor_checker,
                                              label="descriptor checker")
    runtime_production = runtime_root_identity(runtime_root)
    try:
        runtime_script_rel = str(RUNTIME_SCRIPT.relative_to(ROOT))
    except ValueError:
        runtime_script_rel = str(RUNTIME_SCRIPT)
    rows = []
    for row in selected:
        source = (ROOT / row["source"]).resolve(strict=True)
        cli_identity = executable_identity(ROOT / row["cli"],
                                           label=f"{row['frontend']} CLI")
        cli = Path(cli_identity["realpath"])
        rows.append(qualify_language(row["frontend"], source, cli, row["mapping"],
                                     profile=profile, runtime_root=runtime_root,
                                     runtime_node=runtime_node,
                                     descriptor_checker=descriptor_checker, env=env,
                                     private_dir=private_dir, step_timeout=step_timeout,
                                     cli_identity=cli_identity))
    proofs_ok = all(row.get("proofCount", 0) >= 2 for row in rows) and bool(rows)
    native_proof_qualified = bool(proofs_ok and service_identity_matched)
    report = {
        "format": "cabol-midnight-map-family-native-validation", "version": 1,
        "candidate": subprocess.check_output(["git", "rev-parse", "HEAD"],
                                             cwd=ROOT, text=True).strip(),
        "capabilityHeader": CAPABILITY_HEADER,
        "mode": args.mode,
        "proofServer": {"observedVersion": service_report.get("observedVersion"),
                        "profileVersion": service_report.get("profilePin"),
                        "observedProvenance": service_report.get("observedProvenance"),
                        "status": service_report.get("status"),
                        "serviceIdentityMatched": service_identity_matched,
                        "nativeProofQualified": native_proof_qualified,
                        "expectedImage": service_report.get("expectedImage"),
                        "profilePins": service_report.get("profilePins"),
                        "profileChecks": service_report.get("checks"),
                        "notes": service_report.get("notes")},
        "runtime": {"nodeSha256": node_identity["sha256"],
                    "nodeRealpath": node_identity["realpath"],
                    "nodeNixStoreImmutable": node_identity["nixStoreImmutable"],
                    "descriptorCheckerSha256": descriptor_identity["sha256"],
                    "descriptorCheckerRealpath": descriptor_identity["realpath"],
                    "descriptorCheckerNixStoreImmutable":
                        descriptor_identity["nixStoreImmutable"],
                    "runtimeScript": runtime_script_rel,
                    "runtimeScriptSha256": sha256(RUNTIME_SCRIPT),
                    "runtimeScriptRole": "test-harness-only",
                    "runtimeRoot": runtime_production["runtimeRoot"],
                    "runtimeRootNixStoreImmutable":
                        runtime_production["nixStoreImmutable"],
                    "runtimeModuleCount": runtime_production["moduleCount"],
                    "runtimeModules": runtime_production["modules"]},
        "languages": rows,
        "limits": {"chainSubmission": "not-requested",
                   "auditEnrollment": "not-performed",
                   "crossSourceDigestEquality": "never-asserted",
                   "privateStateAndWitnessValues": "kept outside the public report"},
    }
    report_path.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(report_path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(fd, "w") as stream:
        json.dump(report, stream, indent=2)
        stream.write("\n")
        stream.flush()
        os.fsync(stream.fileno())
    print(json.dumps({"format": report["format"], "version": 1,
                      "languages": [row["frontend"] for row in rows],
                      "proofCounts": {row["frontend"]: row["proofCount"] for row in rows}},
                     separators=(",", ":")))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except DriverError as error:
        print(f"map-family validation failed: {error}", file=sys.stderr)
        raise SystemExit(1) from None
