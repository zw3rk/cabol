#!/usr/bin/env python3
"""Prepare and run bounded paired-SDK map proof qualification privately."""

from __future__ import annotations

import argparse
import copy
import hashlib
import json
import os
from pathlib import Path
import signal
import shutil
import subprocess
import sys
import time


DEFAULT_REPO = Path(__file__).resolve().parents[2]
DEFAULT_CONTROL = DEFAULT_REPO / "build/midnight-workflow-20261014"
KEY = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
VALUE = 171205
VALUE_BYTES = VALUE.to_bytes(8, "little").hex()
ACTIVE_CHILD: subprocess.Popen[str] | None = None
INTERRUPTED = False


def read_json(path: Path) -> dict:
    return json.loads(path.read_text())


def atomic_json(path: Path, document: object, mode: int = 0o600) -> None:
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(document, indent=2) + "\n")
    temporary.chmod(mode)
    os.replace(temporary, path)


def _group_exists(pgid: int) -> bool:
    try:
        os.killpg(pgid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


def _terminate_child_group(proc: subprocess.Popen[str], grace: float = 5.0) -> None:
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except ProcessLookupError:
        return
    deadline = time.monotonic() + grace
    while time.monotonic() < deadline and _group_exists(proc.pid):
        proc.poll()
        time.sleep(0.1)
    if _group_exists(proc.pid):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    try:
        proc.wait(timeout=grace)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()


def _signal_handler(signum: int, _frame: object) -> None:
    global INTERRUPTED
    INTERRUPTED = True
    if ACTIVE_CHILD is not None:
        _terminate_child_group(ACTIVE_CHILD)
    raise SystemExit(128 + signum)


def check_capture(path: Path, metadata: dict, key: str) -> bytes:
    row = metadata[key]
    data = path.read_bytes()
    if len(data) != row["size"] or hashlib.sha256(data).hexdigest() != row["sha256"]:
        raise RuntimeError(f"capture integrity mismatch: {key}")
    return data


def request_document(circuit: str, metadata: dict, abi: dict, check_path: str) -> dict:
    if metadata.get("circuit") != circuit or int(metadata["callValue"]) != VALUE:
        raise RuntimeError(f"capture metadata is not the enrolled {circuit}/171205 pair")
    if metadata["callArguments"]["accountKey"] != KEY:
        raise RuntimeError(f"capture key metadata is unexpected for {circuit}")
    if not metadata.get("checkObserved") or not metadata.get("proveOk") or not metadata.get("verifyOk"):
        raise RuntimeError(f"capture pair is not a completed SDK proof for {circuit}")

    input_circuits = abi["inputAdapterContract"]["circuits"]
    abi_circuit = next(row for row in input_circuits if row["compactName"] == circuit)
    snapshot = abi_circuit["ledgerSnapshots"]
    if len(snapshot) != 1 or snapshot[0]["compactName"] != "balances":
        raise RuntimeError(f"ABI does not describe the enrolled balances map for {circuit}")
    cells = metadata["ledgerLayout"]["cells"]
    if len(cells) != 1 or cells[0]["descriptor"] != metadata["ledgerLayout"]["mapDescriptor"]["id"]:
        raise RuntimeError(f"capture ledger layout is not the enrolled one-cell map for {circuit}")
    cell = int(cells[0]["index"])
    if metadata["ledgerLayout"]["mapDescriptor"]["compactType"] != "Map<Bytes<32>, Uint<64>>":
        raise RuntimeError(f"capture map descriptor type is unexpected for {circuit}")

    empty_map = {"bytes": "", "width": 1}
    key_value = {"bytes": KEY, "width": 32}
    balance_value = {"bytes": VALUE_BYTES, "width": 8}
    read_ops = [
        {"op": "dup", "n": 0},
        {"op": "idx", "cached": False, "pushPath": False, "path": [copy.deepcopy(empty_map)]},
        {"op": "idx", "cached": False, "pushPath": False, "path": [copy.deepcopy(key_value)]},
        {"op": "popeq", "cached": False, "result": copy.deepcopy(balance_value)},
    ]
    if circuit == "insert_and_read":
        ops = [
            {"op": "idx", "cached": False, "pushPath": True, "path": [copy.deepcopy(empty_map)]},
            {"op": "push", "storage": False, "value": copy.deepcopy(key_value)},
            {"op": "push", "storage": True, "value": copy.deepcopy(balance_value)},
            {"op": "ins", "cached": False, "n": 1},
            {"op": "ins", "cached": True, "n": 1},
            *read_ops,
        ]
        expected_entries = []
    elif circuit == "read_balance":
        ops = read_ops
        expected_entries = [{"key": KEY, "value": str(VALUE)}]
    else:
        raise RuntimeError(f"unrecognized enrolled circuit: {circuit}")

    public_entries = metadata["publicInitialState"]["entries"]
    if public_entries != expected_entries:
        raise RuntimeError(f"captured initial ledger state is not correct for {circuit}")
    arguments = {
        "accountKey": KEY,
        "claimedValue": str(VALUE),
    }
    if circuit == "insert_and_read":
        if int(metadata["callArguments"]["newBalance"]) != VALUE:
            raise RuntimeError("insert capture value differs from 171205")
        arguments["newBalance"] = str(VALUE)
    return {
        "format": "cabol-midnight-map-replay-input",
        "version": 2,
        "target": "MIDNIGHT-ZKIR-V1",
        "profile": "c1-bytes32-uint64-v1",
        "contract": "MAP-READ-JS",
        "circuit": circuit,
        "ledgerCellLayout": {"cell": cell, "keyWidth": 32, "valueWidth": 8},
        "ledgerLayout": [
            {"cell": cell, "compactName": "balances", "descriptor": cells[0]["descriptor"]}
        ],
        "transcriptOps": ops,
        "publicInitialState": {"entries": public_entries},
        "callArguments": arguments,
        "checkBodyPath": check_path,
    }


def prepare(args: argparse.Namespace) -> Path:
    repo = args.repo_root.resolve()
    control = args.control_dir.resolve()
    private_file = control / "private-dir.path"
    private_root = Path(args.private_dir).resolve() if args.private_dir else Path(private_file.read_text().strip()).resolve()
    if not private_root.is_dir():
        raise RuntimeError("configured private capture directory does not exist")
    if any((parent / ".git").exists() for parent in (private_root, *private_root.parents)):
        raise RuntimeError("private capture root must be outside every checkout")
    private_root.chmod(0o700)
    run_dir = Path(args.run_dir).resolve() if args.run_dir else private_root / "sdk-route-qualification"
    if not run_dir.is_relative_to(private_root):
        raise RuntimeError("qualification directory must stay beneath the private capture root")
    run_dir.mkdir(mode=0o700, parents=False, exist_ok=False)
    run_dir.chmod(0o700)

    abi = read_json(repo / "build/midnight-map-audit/contract.midnight-abi.json")
    source_cases: dict[str, dict] = {}
    for circuit in ("insert_and_read", "read_balance"):
        metadata = read_json(control / f"sdk-pair-{circuit}.json")
        capture_dir = private_root / f"sdk-bound-{circuit}"
        captures = {
            "check": check_capture(capture_dir / f"check-{circuit}.bin", metadata, "check"),
            "prove": check_capture(capture_dir / f"prove-{circuit}.bin", metadata, "prove"),
            "response": check_capture(capture_dir / f"response-{circuit}.bin", metadata, "response"),
        }
        case_dir = run_dir / "captures" / circuit
        case_dir.mkdir(mode=0o700, parents=True)
        for kind, data in captures.items():
            target = case_dir / f"{kind}-{circuit}.bin"
            target.write_bytes(data)
            target.chmod(0o600)
        request = request_document(circuit, metadata, abi, f"check-{circuit}.bin")
        source_cases[circuit] = {
            "request": request,
            "check": str(case_dir / f"check-{circuit}.bin"),
            "prove": str(case_dir / f"prove-{circuit}.bin"),
            "response": str(case_dir / f"response-{circuit}.bin"),
            "metadata": metadata,
            "capture_provenance": {
                key: {"sha256": metadata[key]["sha256"], "bytes": metadata[key]["size"]}
                for key in ("check", "prove", "response")
            },
        }

    cases: list[dict] = []

    def add_case(name: str, circuit: str, request: dict, *, body: str | None = None,
                 response: str | None = None, expect_code: str | None = None) -> None:
        case_dir = run_dir / name
        case_dir.mkdir(mode=0o700)
        source = source_cases[circuit]
        check_name = f"check-{circuit}.bin"
        shutil.copyfile(source["check"], case_dir / check_name)
        (case_dir / check_name).chmod(0o600)
        request["checkBodyPath"] = check_name
        atomic_json(case_dir / "request.json", request)
        if body == "malformed":
            malformed = case_dir / "malformed-prove-body.bin"
            malformed.write_bytes(b"not-a-tagged-sdk-prove-body")
            malformed.chmod(0o600)
            body_path = malformed
        else:
            body_path = Path(body) if body else Path(source["prove"])
        if response == "malformed":
            malformed_response = case_dir / "malformed-prove-reply.bin"
            malformed_response.write_bytes(b"not-a-tagged-sdk-proof-reply")
            malformed_response.chmod(0o600)
            response_path = malformed_response
        else:
            response_path = Path(response) if response else Path(source["response"])
        cases.append({
            "name": name,
            "circuit": circuit,
            "request": str(case_dir / "request.json"),
            "body": str(body_path),
            "response": str(response_path),
            "proof_output": str(case_dir / "proof-output.json"),
            "verification_output": str(case_dir / "verification-output.json"),
            "expected_code": expect_code,
        })

    for circuit in ("insert_and_read", "read_balance"):
        add_case(f"positive-{circuit}", circuit,
                 copy.deepcopy(source_cases[circuit]["request"]))

    read_request = copy.deepcopy(source_cases["read_balance"]["request"])

    cross = copy.deepcopy(read_request)
    add_case("cross-circuit-prove-pair", "read_balance", cross,
             body=source_cases["insert_and_read"]["prove"],
             response=source_cases["insert_and_read"]["response"],
             expect_code="map-sdkprove-pair-mismatch")
    add_case("valid-other-sdk-reply", "read_balance", copy.deepcopy(read_request),
             response=source_cases["insert_and_read"]["response"],
             expect_code="map-sdkproof-mismatch")
    add_case("malformed-prove-body", "read_balance", copy.deepcopy(read_request),
             body="malformed", expect_code="map-sdkprove-malformed")
    add_case("malformed-prove-reply", "read_balance", copy.deepcopy(read_request),
             response="malformed", expect_code="map-sdkreply-malformed")

    changed_claim = copy.deepcopy(read_request)
    changed_claim["callArguments"]["claimedValue"] = "171204"
    changed_claim["transcriptOps"][-1]["result"]["bytes"] = (171204).to_bytes(8, "little").hex()
    add_case("changed-claim", "read_balance", changed_claim, expect_code="map-program-mismatch")

    changed_key = copy.deepcopy(read_request)
    changed_key["callArguments"]["accountKey"] = "ab" * 32
    changed_key["transcriptOps"][-2]["path"][0]["bytes"] = "ab" * 32
    add_case("changed-key", "read_balance", changed_key, expect_code="map-program-mismatch")

    missing_state = copy.deepcopy(read_request)
    missing_state["publicInitialState"]["entries"] = []
    add_case("read-missing-state", "read_balance", missing_state,
             expect_code="map-replay-failed")

    wrong_state = copy.deepcopy(read_request)
    wrong_state["publicInitialState"]["entries"][0]["value"] = "171204"
    add_case("read-wrong-state-value", "read_balance", wrong_state,
             expect_code="map-replay-failed")

    indexes = {
        "insert_and_read": str(repo / "build/midnight-map-audit/proof_artifacts.json"),
        "read_balance": str(repo / "build/midnight-map-audit/proof_artifacts_read.json"),
    }
    for case in cases:
        case["proof_artifacts"] = indexes[case["circuit"]]
    manifest = {
        "format": "private-cabol-map-sdk-qualification-inputs",
        "version": 1,
        "source_candidate": subprocess.check_output(
            ["git", "-C", str(repo), "rev-parse", "HEAD"], text=True
        ).strip(),
        "cases": cases,
        "sdk_capture_provenance": {
            circuit: row["capture_provenance"] for circuit, row in source_cases.items()
        },
    }
    atomic_json(run_dir / "private-run-manifest.json", manifest)
    print(f"Prepared {len(cases)} bounded SDK route cases in private directory; raw captures and inputs are mode 0600.")
    print(f"Private run directory: {run_dir}")
    return run_dir


def error_code(stderr: str) -> str | None:
    try:
        return json.loads(stderr).get("code")
    except (json.JSONDecodeError, AttributeError):
        return None


def run(args: argparse.Namespace) -> Path:
    repo = args.repo_root.resolve()
    control = args.control_dir.resolve()
    run_dir = Path(args.run_dir).resolve()
    manifest = read_json(run_dir / "private-run-manifest.json")
    if manifest.get("format") != "private-cabol-map-sdk-qualification-inputs":
        raise RuntimeError("private run manifest has an unknown format")
    binary = Path(args.binary).resolve()
    if not binary.is_file():
        raise RuntimeError("proof adapter binary is missing")
    report_path = Path(args.report).resolve() if args.report else control / "sdk-route-qualification-results.json"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env["CABOL_MIDNIGHT_SRS_PARAMS"] = str(Path(args.params_dir).resolve())
    env["RUST_LOG"] = "info"
    results = []
    started = time.monotonic()
    for case in manifest["cases"]:
        if INTERRUPTED:
            raise InterruptedError("qualification interrupted")
        if time.monotonic() - started >= args.overall_timeout:
            raise TimeoutError("overall qualification deadline expired")
        proof = Path(case["proof_output"])
        verification = Path(case["verification_output"])
        if proof.exists() or verification.exists():
            raise RuntimeError(f"output path already exists for {case['name']}")
        remaining = args.overall_timeout - (time.monotonic() - started)
        timeout = min(args.case_timeout, remaining)
        command = [
            str(binary), "prove-map-sdk-and-verify", case["request"], case["proof_artifacts"],
            case["body"], case["response"], str(proof), str(verification),
        ]
        global ACTIVE_CHILD
        child = subprocess.Popen(
            command,
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            start_new_session=True,
        )
        ACTIVE_CHILD = child
        try:
            stdout, stderr = child.communicate(timeout=timeout)
        except subprocess.TimeoutExpired:
            _terminate_child_group(child)
            stdout, stderr = child.communicate()
            results.append({"case": case["name"], "outcome": "timeout", "outputs_absent": not proof.exists() and not verification.exists()})
            break
        except BaseException:
            _terminate_child_group(child)
            child.communicate()
            raise
        finally:
            ACTIVE_CHILD = None
        # Clean any descendants even if the adapter leader exited normally.
        _terminate_child_group(child)
        if case["expected_code"] is None:
            if child.returncode != 0:
                results.append({"case": case["name"], "outcome": "unexpected-refusal", "error_code": error_code(stderr), "outputs_absent": not proof.exists() and not verification.exists()})
                break
            try:
                summary = json.loads(stdout)
                proof_doc = read_json(proof)
                verify_doc = read_json(verification)
            except Exception:
                results.append({"case": case["name"], "outcome": "invalid-success-output", "outputs_present": proof.exists() and verification.exists()})
                break
            return_value = proof_doc.get("returnValue", {}).get("value", {}).get("bytesHex")
            digest_fields = (
                summary.get("proofDigestSha256"),
                summary.get("statementDigestSha256"),
                summary.get("zkirTextSha256"),
            )
            digests_valid = all(
                isinstance(value, str)
                and len(value) == 64
                and all(char in "0123456789abcdef" for char in value)
                for value in digest_fields
            )
            pi_skips = summary.get("piSkips")
            no_skipped_public_inputs = (
                isinstance(pi_skips, list)
                and all(item is None for item in pi_skips)
            )
            verified = (
                summary.get("format") == "cabol-midnight-map-run-summary"
                and summary.get("version") == 1
                and summary.get("verified") is True
                and summary.get("pairedCheckVerified") is True
                and summary.get("bindingSource") == "sdk-prove-payload"
                and summary.get("sdkProofVerified") is True
                and summary.get("bindingOverrideApplied") is True
                and no_skipped_public_inputs
                and summary.get("artifactsVerified") is True
                and summary.get("communicationsPreserved") is True
                and digests_valid
                and return_value == VALUE_BYTES
                and isinstance(proof_doc.get("proof"), str)
                and len(proof_doc["proof"]) > 0
                and verify_doc.get("verified") is True
            )
            if proof.exists():
                proof.chmod(0o600)
            if verification.exists():
                verification.chmod(0o600)
            results.append({
                "case": case["name"],
                "outcome": "passed" if verified else "invalid-success-claim",
                "verified": verified,
                "outputs_present": proof.exists() and verification.exists(),
                "proof_digest_sha256": summary.get("proofDigestSha256"),
                "statement_digest_sha256": summary.get("statementDigestSha256"),
                "paired_check_verified": summary.get("pairedCheckVerified") is True,
                "sdk_proof_verified": summary.get("sdkProofVerified") is True,
                "binding_override_applied": summary.get("bindingOverrideApplied") is True,
                "no_skipped_public_inputs": no_skipped_public_inputs,
                "artifacts_verified": summary.get("artifactsVerified") is True,
                "return_value_bytes_match": return_value == VALUE_BYTES,
            })
            if not verified:
                break
        else:
            code = error_code(stderr)
            absent = not proof.exists() and not verification.exists()
            passed = child.returncode != 0 and code == case["expected_code"] and absent
            results.append({"case": case["name"], "outcome": "passed" if passed else "unexpected-result", "error_code": code, "outputs_absent": absent})
            if not passed:
                break
        print(f"{case['name']}: {results[-1]['outcome']}", flush=True)

    succeeded = len(results) == len(manifest["cases"]) and all(row["outcome"] == "passed" for row in results)
    public_report = {
        "format": "cabol-midnight-map-sdk-qualification-results",
        "version": 1,
        "source_candidate": manifest["source_candidate"],
        "binary_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(),
        "case_count": len(manifest["cases"]),
        "completed_case_count": len(results),
        "passed": succeeded,
        "cases": results,
        "sdk_capture_provenance": manifest["sdk_capture_provenance"],
        "limits": {
            "proof_claim": "qualified only if both SDK-linked positive cases and every refusal control passes",
            "public_map_admission": "not tested by this audit route",
            "deployment": "not requested",
        },
    }
    atomic_json(report_path, public_report, 0o644)
    if not succeeded:
        raise RuntimeError(f"SDK route qualification did not pass; public summary: {report_path}")
    print(f"All {len(results)} SDK route qualification cases passed; public summary: {report_path}")
    return report_path


def main() -> int:
    os.umask(0o077)
    signal.signal(signal.SIGINT, _signal_handler)
    signal.signal(signal.SIGTERM, _signal_handler)
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    prep = sub.add_parser("prepare", help="create private requests and capture copies only")
    execution = sub.add_parser("run", help="run bounded SDK route positives and negative controls")
    for command in (prep, execution):
        command.add_argument("--repo-root", type=Path, default=DEFAULT_REPO)
        command.add_argument("--control-dir", type=Path, default=DEFAULT_CONTROL)
        command.add_argument("--private-dir", type=Path)
        command.add_argument("--run-dir", type=Path)
    prep.set_defaults(function=prepare)
    execution.add_argument("--binary", type=Path, required=True)
    execution.add_argument("--params-dir", type=Path, default=Path.home() / ".cache/midnight/zk-params")
    execution.add_argument("--case-timeout", type=int, default=600)
    execution.add_argument("--overall-timeout", type=int, default=3600)
    execution.add_argument("--report", type=Path, default=DEFAULT_CONTROL / "sdk-route-qualification-results-attempt3.json")
    execution.set_defaults(function=run)
    args = parser.parse_args()
    try:
        args.function(args)
    except Exception as error:
        print(f"qualification runner failed: {type(error).__name__}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
