#!/usr/bin/env python3
"""Qualify one mapped bytes32/Uint64 map read-modify-write contract via the real SDK.

The source path, entry names, keys, and values come from a supplied cases file.
The driver uses the public frontend check/compile commands, production package
descriptor bridge, production runtime loader, real Midnight SDK prover, and
strict local ledger verification. All SDK payloads and witnesses stay in a
fresh mode-0700 directory outside Git checkouts; the public report contains
identity and outcomes only. No chain submission or audit-registry enrollment.
"""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
RUNTIME_SCRIPT = ROOT / "scripts/test/midnight_composition_runtime.mjs"
CASES_FORMAT = "cabol-midnight-composition-cases"
CASES_VERSION = 1
CAPABILITY_ID = "c2-map-rmw-bytes32-uint64-v1"
CAPABILITY_HEADER = {"id": CAPABILITY_ID, "cell": 0, "keyWidth": 32, "valueWidth": 8}
QUERY_SHAPES = {"initialize": "insert-present-read", "credit": "credit-present-read",
                "debit": "debit-present-read", "read": "present-read"}
MAX_UINT64 = 2**64 - 1
MAX_COMMAND_SECONDS = 240
MAX_TOTAL_SECONDS = 1800


class DriverError(RuntimeError):
    pass


def _infra():
    path = ROOT / "scripts/test/midnight_map_family_native.py"
    spec = importlib.util.spec_from_file_location("midnight_map_family_native", path)
    if spec is None or spec.loader is None:
        raise DriverError("existing map-family runtime helpers are unavailable")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def clean_execution_env(infra, private_dir: Path) -> dict[str, str]:
    """Keep the established clean CABOL environment and isolate credentials."""
    env = infra.clean_env()
    secret_markers = ("SECRET", "TOKEN", "PASSWORD", "PASSWD", "CREDENTIAL", "API_KEY",
                      "BLOCKFROST", "MNEMONIC", "PRIVATE_KEY", "WALLET", "OAUTH", "JWT", "COOKIE")
    for key in list(env):
        upper = key.upper()
        if (key.startswith(("AWS_", "MIDNIGHT_", "NODE_", "NPM_", "YARN_", "PNPM_")) or "PROXY" in upper
                or any(marker in upper for marker in secret_markers)):
            env.pop(key, None)
    for name in ("xdg-config", "xdg-cache", "tmp"):
        (private_dir / name).mkdir(mode=0o700)
    # Preserve the real home for public upstream proving parameters. Explicit
    # product state/profile paths keep this run independent of ambient state.
    env["CABOL_MIDNIGHT_STATE_DIR"] = str(private_dir / "state")
    env["TMPDIR"] = str(private_dir / "tmp")
    env["XDG_CONFIG_HOME"] = str(private_dir / "xdg-config")
    env["XDG_CACHE_HOME"] = str(private_dir / "xdg-cache")
    env["CABOL_MIDNIGHT_MAP_READS"] = "1"
    return env


def _uint(value: object, name: str) -> int:
    if not isinstance(value, str) or re.fullmatch(r"[0-9]+", value) is None:
        raise DriverError(f"{name} must be a decimal Uint64 string")
    parsed = int(value)
    if parsed > MAX_UINT64:
        raise DriverError(f"{name} must fit Uint64")
    return parsed


def _hex32(value: object, name: str) -> str:
    if not isinstance(value, str) or re.fullmatch(r"[0-9a-fA-F]{64}", value) is None:
        raise DriverError(f"{name} must be a hex string")
    try:
        raw = bytes.fromhex(value)
    except ValueError:
        raise DriverError(f"{name} must be valid hex") from None
    if len(raw) != 32:
        raise DriverError(f"{name} must be exactly 32 bytes")
    return value.lower()


def load_cases(path: Path) -> dict:
    try:
        doc = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise DriverError(f"cases file is not readable JSON: {error}") from None
    if not isinstance(doc, dict) or doc.get("format") != CASES_FORMAT or doc.get("version") != CASES_VERSION:
        raise DriverError("cases file has an unsupported format or version")
    frontend, source, cli, mapping = (doc.get(k) for k in ("frontend", "source", "cli", "mapping"))
    if not all(isinstance(v, str) and v for v in (frontend, source, cli)) or not isinstance(mapping, dict):
        raise DriverError("cases needs frontend, source, CLI, and mapping")
    entries = mapping.get("entries")
    if not isinstance(mapping.get("cell"), str) or not mapping["cell"] or not isinstance(entries, dict):
        raise DriverError("mapping needs a cell and entries object")
    for key in QUERY_SHAPES:
        if not isinstance(entries.get(key), str) or not entries[key]:
            raise DriverError(f"mapping needs entry {key!r}")
    if set(entries) != set(QUERY_SHAPES):
        raise DriverError("mapping must name exactly initialize, credit, debit, and read entries")
    if len(set(entries.values())) != 4:
        raise DriverError("initialize, credit, debit, and read entries must be distinct")
    keys = mapping.get("keys")
    if not isinstance(keys, dict):
        raise DriverError("mapping needs a keys object")
    normalized_keys = {key: _hex32(keys.get(key), f"keys.{key}")
                       for key in ("primary", "absent", "zero", "maximum")}
    if len(set(normalized_keys.values())) != len(normalized_keys):
        raise DriverError("primary, absent, zero-boundary, and maximum-boundary keys must be distinct")
    values = mapping.get("values")
    if not isinstance(values, dict):
        raise DriverError("mapping needs values object")
    parsed = {key: _uint(values.get(key), f"values.{key}")
              for key in ("initial", "credit", "debit", "final")}
    if parsed["initial"] != 171205 or parsed["credit"] != 7 or parsed["debit"] != 5 or parsed["final"] != 171207:
        raise DriverError("the discriminating cycle must be 171205 + 7 - 5 = 171207")
    if parsed["initial"] + parsed["credit"] - parsed["debit"] != parsed["final"]:
        raise DriverError("mapped cycle values do not compose")
    return {"frontend": frontend, "source": source, "cli": cli,
            "mapping": {"cell": mapping["cell"], "entries": dict(entries),
                        "keys": normalized_keys,
                        "values": {key: str(value) for key, value in parsed.items()}}}


def check_capability(capability: object) -> list[dict]:
    if not isinstance(capability, dict) or any(capability.get(k) != v for k, v in CAPABILITY_HEADER.items()):
        raise DriverError("derived capability header differs from C2 bytes32/Uint64 map")
    circuits = capability.get("circuits")
    if not isinstance(circuits, list) or len(circuits) != 4:
        raise DriverError("derived capability must carry the four mapped operation circuits")
    by_name: dict[str, dict] = {}
    for row in circuits:
        if (not isinstance(row, dict) or not isinstance(row.get("compactName"), str)
                or not row["compactName"] or row.get("queryShape") not in set(QUERY_SHAPES.values())):
            raise DriverError("derived capability has a malformed circuit row")
        if row["compactName"] in by_name:
            raise DriverError("derived capability repeats a circuit identity")
        by_name[row["compactName"]] = row
    # The runtime report ties each real source entry to its ABI compact name;
    # this function checks the same operation shape set without guessing names.
    if {row["queryShape"] for row in circuits} != set(QUERY_SHAPES.values()):
        raise DriverError("derived capability must carry one circuit for each mapped operation shape")
    return circuits


def validate_runtime_report(report: dict, mapping: dict, package_digest: str) -> dict:
    expected_calls = [mapping["entries"][name] for name in (
        "initialize", "credit", "debit", "read",
        "initialize", "credit", "debit", "debit",
        "initialize", "credit", "debit", "credit")]
    if (report.get("format") != "cabol-midnight-composition-runtime" or report.get("version") != 1
            or report.get("packageDigest") != package_digest):
        raise DriverError("SDK response is not for the exact compiled package")
    circuits = check_capability(report.get("derivedCapability"))
    selected = report.get("selectedEntries")
    if not isinstance(selected, dict):
        raise DriverError("SDK response omits selected loader entries")
    for role, name in mapping["entries"].items():
        item = selected.get(role)
        if (not isinstance(item, dict) or item.get("sourceName") != name
                or item.get("queryShape") != QUERY_SHAPES[role]):
            raise DriverError(f"SDK selected {role} entry does not match source mapping and derived shape")
        if not any(row["compactName"] == item.get("compactName") and row["queryShape"] == QUERY_SHAPES[role]
                   for row in circuits):
            raise DriverError(f"SDK {role} circuit is not in the derived capability")
    if (report.get("acceptedCalls") != expected_calls or report.get("acceptedProofCount") != len(expected_calls)
            or report.get("proofCount") != len(expected_calls) + 1
            or report.get("localLedgerVerified") is not True or report.get("chainSubmitted") is not False
            or report.get("strictNativeProofVerification") is not True):
        raise DriverError("SDK response does not confirm the expected strictly verified proof sequence")
    native = report.get("nativeContractProofVerification", {})
    if (native.get("backend") != "official-native-ledger-8.0.3"
            or native.get("verifiedTransactions") != len(expected_calls) + 1
            or native.get("swappedAmountProofRejected") is not True):
        raise DriverError("SDK response omits genuine native contract proof verification")
    expected_controls = {"absentReadBeforeSeed": True, "absentCreditBeforeSeed": True,
                         "absentDebitBeforeSeed": True, "absentReadAfterSeed": True,
                         "absentCreditAfterSeed": True, "absentDebitAfterSeed": True,
                         "absentCreditZeroBeforeSeed": True, "absentDebitZeroBeforeSeed": True,
                         "absentCreditZeroAfterSeed": True, "absentDebitZeroAfterSeed": True,
                         "underflowZeroMinusOne": True, "overflowMaximumPlusOne": True,
                         "allRejectedBeforeProof": True, "allStateUnchanged": True}
    if report.get("refusals") != expected_controls:
        raise DriverError("SDK response omits a pre-proof refusal or unchanged-state control")
    readbacks = report.get("readbackEntries")
    values = mapping["values"]
    keys = mapping["keys"]
    if (not isinstance(readbacks, dict) or readbacks.get(keys["primary"]) != values["final"]
            or readbacks.get(keys["zero"]) != "0" or readbacks.get(keys["maximum"]) != str(MAX_UINT64)
            or report.get("publicReadbackProvenance") != "strict-local-sdk-ledger-state"):
        raise DriverError("SDK public readback does not confirm exact zero/max/final Uint64 values")
    adversarial = report.get("adversarialControls", {})
    if (adversarial.get("staleStateTransactionApplyRejected") is not True
            or adversarial.get("crossAmountProofRejected") is not True
            or adversarial.get("absentKeyReadRejected") is not True
            or adversarial.get("alternateAmountResult") != "171213"
            or adversarial.get("alternateAmountProofStrictlyVerified") is not True
            or adversarial.get("fullWidthZeroPlusMaximum") is not True
            or adversarial.get("fullWidthMaximumMinusMaximum") is not True
            or adversarial.get("fullWidthMaximumPlusZero") is not True
            or adversarial.get("fullWidthZeroMinusZero") is not True):
        raise DriverError("SDK response omits actual stale-state, amount-binding, or full-width arithmetic controls")
    return {"derivedCapability": report["derivedCapability"], "selectedEntries": selected}


def parser() -> argparse.ArgumentParser:
    result = argparse.ArgumentParser(description=__doc__)
    result.add_argument("--cases", type=Path, required=True)
    result.add_argument("--profile", type=Path)
    result.add_argument("--runtime-root", type=Path)
    result.add_argument("--descriptor-checker", type=Path)
    result.add_argument("--native-verifier", type=Path)
    result.add_argument("--private-dir", type=Path)
    result.add_argument("--report", type=Path)
    result.add_argument("--build-info", type=Path)
    result.add_argument("--mode", choices=("exact", "compatibility"), default="exact")
    result.add_argument("--command-timeout", type=int, default=240)
    result.add_argument("--total-timeout", type=int, default=1400)
    result.add_argument("--validate-only", action="store_true")
    return result


def main() -> int:
    os.umask(0o077)
    args = parser().parse_args()
    if not 1 <= args.command_timeout <= MAX_COMMAND_SECONDS or not 1 <= args.total_timeout <= MAX_TOTAL_SECONDS:
        raise DriverError("command/total timeout is outside the supported bounded range")
    case = load_cases(args.cases.expanduser().resolve(strict=True))
    if args.validate_only:
        print(json.dumps({"format": "cabol-midnight-composition-cases-validation", "version": 1,
                          "frontend": case["frontend"], "entries": case["mapping"]["entries"],
                          "capabilityHeader": CAPABILITY_HEADER, "acceptedProofsRequired": 12,
                          "totalProofsRequired": 13,
                          "rejectionsBeforeProof": 12, "chainSubmitted": False}, separators=(",", ":")))
        return 0
    for key in ("profile", "runtime_root", "descriptor_checker", "native_verifier", "private_dir", "report"):
        if getattr(args, key) is None:
            raise DriverError(f"--{key.replace('_', '-')} is required without --validate-only")
    infra = _infra()
    profile = args.profile.expanduser().resolve(strict=True)
    profile_data = json.loads(profile.read_text())
    endpoint = infra.check_local_endpoint(profile_data)
    runtime_root = args.runtime_root.expanduser().resolve(strict=True)
    runtime_node = runtime_root / "node"
    descriptor = args.descriptor_checker.expanduser().resolve(strict=True)
    native_verifier = args.native_verifier.expanduser().resolve(strict=True)
    if not runtime_node.is_file() or not os.access(runtime_node, os.X_OK):
        raise DriverError("Runtime root must contain its executable pinned node")
    if not descriptor.is_file() or not os.access(descriptor, os.X_OK):
        raise DriverError("Descriptor checker must be an executable production bridge")
    if not native_verifier.is_file() or not os.access(native_verifier, os.X_OK):
        raise DriverError("Native verifier must be an executable feature-enabled official ledger bridge")
    private_dir = infra.prepare_private_dir(args.private_dir)
    report_path = args.report.expanduser().resolve()
    if report_path == private_dir or private_dir in report_path.parents or report_path.exists():
        raise DriverError("Public report must be outside the new private directory and not exist")
    if infra.urlsplit(endpoint).hostname not in {"localhost", "127.0.0.1", "::1"}:
        raise DriverError("Proof-server endpoint must be loopback")
    validator = infra.load_proof_service_validator()
    try:
        observed = validator.fetch_version(endpoint, timeout=5)
    except Exception:
        raise DriverError("Could not read configured local proof-server version") from None
    build_info = None
    if args.build_info is not None:
        try:
            build_info = json.loads(args.build_info.expanduser().resolve(strict=True).read_text())
        except (OSError, json.JSONDecodeError):
            raise DriverError("proof-server build-info is not readable JSON") from None
    service = validator.qualify(observed, profile_data, build_info=build_info,
                                observed_provenance="endpoint-probe")
    service_matched = service.get("serviceIdentityMatched") is True
    if args.mode == "exact" and service.get("status") != "identity-matched":
        raise DriverError(f"exact qualification refused: proof service status {service.get('status')}")
    deadline = time.monotonic() + args.total_timeout

    def step_timeout() -> int:
        remaining = int(deadline - time.monotonic())
        if remaining <= 0:
            raise DriverError("Overall qualification deadline exceeded")
        return min(args.command_timeout, remaining)

    env = clean_execution_env(infra, private_dir)
    env["CABOL_MIDNIGHT_RUNTIME_ROOT"] = str(runtime_root)
    cli = infra.executable_identity(ROOT / case["cli"], label="frontend CLI")
    node = infra.executable_identity(runtime_node, label="runtime node")
    descriptor_id = infra.executable_identity(descriptor, label="descriptor checker")
    verifier_id = infra.executable_identity(native_verifier, label="native verifier")
    runtime_id = infra.runtime_root_identity(runtime_root)
    source = (ROOT / case["source"]).resolve(strict=True)
    if not source.is_relative_to(ROOT):
        raise DriverError("Mapped source must resolve inside this checkout")
    mapping = case["mapping"]
    mapping_path = private_dir / "composition-mapping.json"
    infra.write_private(mapping_path, mapping)
    bundle = private_dir / "composition-bundle"
    sdk_dir = private_dir / "composition-sdk"
    sdk_dir.mkdir(mode=0o700)
    sdk_dir.chmod(0o700)
    source_arg = str(source.relative_to(ROOT))

    print("composition: source check", flush=True)
    check_argv = [ROOT / case["cli"], "check", source_arg, "--json"]
    checked = infra.run_command("source-check", check_argv,
                                cwd=ROOT, env=env, timeout=step_timeout(), private_dir=private_dir)
    if checked.get("sourceChecked") is not True:
        raise DriverError("public source check did not confirm the fixture")
    print("composition: public compile", flush=True)
    compile_argv = [ROOT / case["cli"], "compile", source_arg, "-o", bundle,
                    "--profile", profile, "--timeout", str(min(120, step_timeout())), "--json"]
    compiled = infra.run_command("compile", compile_argv,
                                 cwd=ROOT, env=env, timeout=step_timeout(), private_dir=private_dir)
    if compiled.get("artifactReady") is not True or compiled.get("deploymentReady") is not True \
            or compiled.get("proofVerified") != "not-requested":
        raise DriverError("compile response did not confirm an unproved ready package")
    manifest = json.loads((bundle / "manifest.json").read_text())
    if manifest.get("sourceDigestSha256") != sha256(source):
        raise DriverError("compiled package source digest does not match the mapped source")
        check_capability(manifest.get("mapCapability"))
    abi = json.loads((bundle / "contract.midnight-abi.json").read_text())
    if abi.get("frontendProvenance", {}).get("frontend") != case["frontend"]:
        raise DriverError("compiled ABI frontend provenance differs from the cases mapping")
    print("composition: production descriptor validation", flush=True)
    descriptor_argv = [descriptor, str(bundle)]
    checked_bundle = infra.run_command("descriptor", descriptor_argv, cwd=ROOT, env=env,
                                       timeout=step_timeout(), private_dir=private_dir)
    if (checked_bundle.get("format") != "cabol-midnight-validated-bundle"
            or checked_bundle.get("packageDigest") != compiled.get("packageDigest")
            or checked_bundle.get("manifest") != manifest):
        raise DriverError("production descriptor is not the exact compiled package")
    descriptor_log = private_dir / "descriptor.stdout.log"
    print("composition: runtime flag-off gate", flush=True)
    flag_env = {key: value for key, value in env.items() if key != "CABOL_MIDNIGHT_MAP_READS"}
    gate_argv = [runtime_node, RUNTIME_SCRIPT, str(bundle), str(runtime_root),
                 str(sdk_dir), str(mapping_path), str(descriptor_log), str(profile), str(native_verifier), "--runtime-flag-off"]
    gate = infra.run_command("flag-off", gate_argv, cwd=ROOT, env=flag_env,
                             timeout=step_timeout(), private_dir=private_dir)
    if (gate.get("refused") is not True or gate.get("sdkProviderInitialized") is not False
            or gate.get("sdkImportStarted") is not False):
        raise DriverError("runtime feature-off gate did not refuse before SDK/provider initialization")
    print("composition: SDK proofs and strict local ledger scenarios", flush=True)
    runtime_argv = [runtime_node, RUNTIME_SCRIPT, str(bundle), str(runtime_root),
                    str(sdk_dir), str(mapping_path), str(descriptor_log), str(profile), str(native_verifier)]
    runtime = infra.run_command("sdk-scenarios", runtime_argv,
                                cwd=ROOT, env=env, timeout=step_timeout(), private_dir=private_dir)
    selected = validate_runtime_report(runtime, mapping, compiled.get("packageDigest"))
    public = {"format": "cabol-midnight-composition-native-qualification", "version": 1,
              "candidate": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
              "capabilityHeader": CAPABILITY_HEADER,
              "proofServer": {"observedVersion": service.get("observedVersion"),
                              "profileVersion": service.get("profilePin"),
                              "status": service.get("status"),
                              "serviceIdentityMatched": service_matched,
                              "nativeProofQualified": service_matched and runtime.get(
                                  "nativeContractProofVerification", {}).get("verifiedTransactions") == 13,
                              "observedProvenance": service.get("observedProvenance"),
                              "profileChecks": service.get("checks")},
              "source": {"path": case["source"], "sha256": sha256(source),
                         "frontend": case["frontend"], "cli": case["cli"],
                         "cliSha256": cli["sha256"], "cliRealpath": cli["realpath"]},
              "packageDigest": compiled.get("packageDigest"),
              "derivedCapability": selected["derivedCapability"],
              "selectedEntries": selected["selectedEntries"],
              "acceptedCalls": runtime.get("acceptedCalls"), "proofCount": runtime.get("proofCount"),
              "acceptedProofCount": runtime.get("acceptedProofCount"),
              "nativeContractProofVerification": runtime.get("nativeContractProofVerification"),
              "refusals": runtime.get("refusals"), "adversarialControls": runtime.get("adversarialControls"),
              "readbackEntries": runtime.get("readbackEntries"),
              "localLedgerVerified": runtime.get("localLedgerVerified"), "chainSubmitted": False,
              "runtime": {"nodeSha256": node["sha256"], "nodeRealpath": node["realpath"],
                          "descriptorCheckerSha256": descriptor_id["sha256"],
                          "descriptorCheckerRealpath": descriptor_id["realpath"],
                          "nativeVerifierSha256": verifier_id["sha256"],
                          "nativeVerifierRealpath": verifier_id["realpath"],
                          "runtimeRoot": runtime_id["runtimeRoot"],
                          "runtimeModules": runtime_id["modules"],
                          "harnessSha256": sha256(RUNTIME_SCRIPT)},
              "executedCommands": [{"label": label, "argv": [str(item) for item in argv]}
                                    for label, argv in (("source-check", check_argv),
                                                        ("compile", compile_argv),
                                                        ("descriptor", descriptor_argv),
                                                        ("runtime-flag-off", gate_argv),
                                                        ("sdk-scenarios", runtime_argv))],
              "privateData": "witnesses and raw SDK/proof payloads remain in the mode-0700 run directory",
              "executionEnvironment": "credential and proxy variables removed; HOME and XDG/TMP isolated",
              "auditRegistryEnrollment": False}
    report_path.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(report_path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(fd, "w") as stream:
        json.dump(public, stream, indent=2)
        stream.write("\n")
        stream.flush()
        os.fsync(stream.fileno())
    print(json.dumps({"format": public["format"], "frontend": case["frontend"],
                      "proofCount": public["proofCount"], "chainSubmitted": False}, separators=(",", ":")))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except DriverError as error:
        print(f"composition qualification failed: {error}", file=sys.stderr)
        raise SystemExit(1) from None
