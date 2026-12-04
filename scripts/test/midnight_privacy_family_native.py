#!/usr/bin/env python3
"""Bounded source-to-SDK/proof validation for the privacy family fixtures.

Requires a prepared profile, installed Midnight SDK runtime, and local proof
server. Secrets and all scenario/configuration files stay under a fresh 0700
directory outside every checkout; stdout and the public report contain no
witness values.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import secrets
import signal
import stat
import subprocess
import time
from urllib.parse import urlsplit
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[2]
CASES = {
    "cabol": {
        "source": "examples/midnight/privacy_bulletin_board.cabol",
        "cli": "_build/default/src/cabol.exe",
        "extension": "cabol",
        "mapping": {
            "entrypoints": {"post": "POST-MESSAGE", "clear": "CLEAR-MESSAGE"},
            "cells": {"status": "BOARD-STATUS", "message": "CURRENT-MESSAGE",
                      "author": "AUTHOR-PUBLIC-KEY"},
            "status": {"vacant": {"kind": "uint", "decimal": "0"},
                       "occupied": {"kind": "uint", "decimal": "1"}},
            "rejectCodes": {"vacantClear": "BB-CLEAR-001", "occupiedPost": "BB-POST-001",
                             "wrongAuthorClear": "BB-AUTH-001"},
        },
    },
    "adabasic": {
        "source": "test/midnight_family/fixtures/privacy_bulletin_board.abas",
        "cli": "_build/default/src/adabasic/adabasic_main.exe", "extension": "abas",
        "mapping": {
            "entrypoints": {"post": "PostMessage", "clear": "ClearMessage"},
            "cells": {"status": "BoardStatus", "message": "CurrentMessage", "author": "AuthorKey"},
            "status": {"vacant": {"kind": "boolean", "value": False},
                       "occupied": {"kind": "boolean", "value": True}},
            "rejectCodes": {"vacantClear": "ABAS-PRIVACY-REJECT",
                             "occupiedPost": "ABAS-PRIVACY-REJECT",
                             "wrongAuthorClear": "ABAS-PRIVACY-REQUIRE"},
        },
    },
    "pascard": {
        "source": "test/midnight_family/fixtures/privacy_bulletin_board.pas",
        "cli": "_build/default/src/pascard/pascard_main.exe", "extension": "pas",
        "mapping": {
            "entrypoints": {"post": "post", "clear": "clear"},
            "cells": {"status": "boardStatus", "message": "currentMessage", "author": "authorKey"},
            "status": {"vacant": {"kind": "boolean", "value": False},
                       "occupied": {"kind": "boolean", "value": True}},
            "rejectCodes": {"vacantClear": "PASCARD-PRIVACY-REQUIRE",
                             "occupiedPost": "PASCARD-PRIVACY-REQUIRE",
                             "wrongAuthorClear": "PASCARD-PRIVACY-REQUIRE"},
        },
    },
    "karda": {
        "source": "test/midnight_family/fixtures/privacy_bulletin_board.karda",
        "cli": "_build/default/src/karda/karda_main.exe", "extension": "karda",
        "mapping": {
            "entrypoints": {"post": "post", "clear": "clear"},
            "cells": {"status": "status", "message": "message", "author": "author"},
            "status": {"vacant": {"kind": "boolean", "value": False},
                       "occupied": {"kind": "boolean", "value": True}},
            "rejectCodes": {"vacantClear": "BB-CLEAR-001", "occupiedPost": "BB-POST-001",
                             "wrongAuthorClear": "BB-AUTH-001"},
        },
    },
    "cardalog": {
        "source": "test/midnight_family/fixtures/privacy_bulletin_board.clog",
        "cli": "_build/default/src/cardalog/cardalog_main.exe", "extension": "clog",
        "mapping": {
            "entrypoints": {"post": "post_message", "clear": "clear_message"},
            "cells": {"status": "board_status", "message": "current_message", "author": "author_key"},
            "status": {"vacant": {"kind": "boolean", "value": False},
                       "occupied": {"kind": "boolean", "value": True}},
            "rejectCodes": {"vacantClear": "CARDALOG-RELATION-FAILURE",
                             "occupiedPost": "CARDALOG-RELATION-FAILURE",
                             "wrongAuthorClear": "BB-AUTH-001"},
        },
    },
}

MAX_COMMAND_SECONDS = 240
MAX_TOTAL_SECONDS = 1500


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


def write_private(path: Path, value: object) -> None:
    data = (json.dumps(value, sort_keys=True, separators=(",", ":")) + "\n").encode()
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "wb") as output:
        output.write(data)
        output.flush()
        os.fsync(output.fileno())


def terminate_group(process: subprocess.Popen[bytes], grace: float = 5.0) -> None:
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        process.communicate(timeout=grace)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.communicate(timeout=2)


def run_command(label: str, argv: list[object], *, cwd: Path, env: dict[str, str],
                timeout: int, private_dir: Path) -> dict:
    command = [str(item) for item in argv]
    started = time.monotonic()
    process = subprocess.Popen(command, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               start_new_session=True)
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        terminate_group(process)
        raise DriverError(f"{label} exceeded its {timeout}s deadline") from None
    except BaseException:
        terminate_group(process)
        raise
    elapsed = time.monotonic() - started
    # Keep potentially value-bearing tool output private even on failure.
    safe_label = "".join(ch if ch.isalnum() or ch in "-_" else "_" for ch in label)
    for suffix, data in (("stdout", stdout), ("stderr", stderr)):
        path = private_dir / f"{safe_label}.{suffix}.log"
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as output:
            output.write(data)
    if process.returncode != 0:
        raise DriverError(f"{label} failed with exit code {process.returncode}; private logs are in the 0700 run directory")
    try:
        result = json.loads(stdout)
    except (UnicodeDecodeError, json.JSONDecodeError):
        raise DriverError(f"{label} did not return valid JSON; private logs are in the 0700 run directory") from None
    if not isinstance(result, dict):
        raise DriverError(f"{label} returned a non-object JSON value")
    result["_elapsedSeconds"] = round(elapsed, 3)
    return result


def prepare_private_dir(path: Path) -> Path:
    requested = path.expanduser()
    if requested.exists() and requested.is_symlink():
        raise DriverError("Private directory must not be a symlink")
    path = requested.resolve()
    ensure_outside_checkouts(path, "Private directory")
    if path.exists():
        if path.is_symlink() or not path.is_dir() or any(path.iterdir()):
            raise DriverError("Private directory must be a new or empty real directory")
    else:
        path.mkdir(parents=True, mode=0o700)
    path.chmod(0o700)
    if stat.S_IMODE(path.stat().st_mode) != 0o700:
        raise DriverError("Private directory must have mode 0700")
    return path


def build_calls(mapping: dict, secret_hex: str) -> tuple[dict, dict]:
    message = bytearray(64)
    sample = b"MIDNIGHT PRIVACY CHECK"
    message[:len(sample)] = sample
    private_state = {"secretKey": {"kind": "bytes", "hex": secret_hex}}
    scenarios = {
        "format": "cabol-midnight-proof-scenarios", "version": 1,
        "scenarios": [{"privateState": private_state, "calls": [
            {"entrypoint": mapping["entrypoints"]["post"],
             "arguments": [{"kind": "bytes", "hex": bytes(message).hex()}]},
            {"entrypoint": mapping["entrypoints"]["clear"], "arguments": []},
        ]}],
    }
    witness = {
        "format": "cabol-midnight-witness-config", "version": 1,
        "callbacks": {"get_local_witness": {
            "kind": "state-field", "path": ["secretKey"],
            "type": {"kind": "bytes", "length": 32},
        }},
    }
    return scenarios, witness


def parser() -> argparse.ArgumentParser:
    result = argparse.ArgumentParser(description=__doc__)
    result.add_argument("--profile", type=Path, required=True)
    result.add_argument("--runtime-root", type=Path, required=True)
    result.add_argument("--private-dir", type=Path, required=True,
                        help="new or empty 0700 directory outside every checkout")
    result.add_argument("--report", type=Path, required=True,
                        help="public JSON report path outside the private directory")
    result.add_argument("--language", choices=tuple(CASES), action="append",
                        help="run only this family (repeatable); default runs all five")
    result.add_argument("--command-timeout", type=int, default=180)
    result.add_argument("--total-timeout", type=int, default=1200)
    return result


def main() -> int:
    args = parser().parse_args()
    if not 1 <= args.command_timeout <= MAX_COMMAND_SECONDS:
        raise DriverError(f"--command-timeout must be between 1 and {MAX_COMMAND_SECONDS}")
    if not 1 <= args.total_timeout <= MAX_TOTAL_SECONDS:
        raise DriverError(f"--total-timeout must be between 1 and {MAX_TOTAL_SECONDS}")
    selected = args.language or list(CASES)
    if len(set(selected)) != len(selected):
        raise DriverError("--language may select each family only once")
    selected = [name for name in CASES if name in selected]
    profile = args.profile.expanduser().resolve(strict=True)
    if not profile.is_file():
        raise DriverError("Profile must be a regular file")
    profile_data = json.loads(profile.read_text())
    endpoint = profile_data.get("endpoints", {}).get("proofServer")
    if not isinstance(endpoint, str) or not endpoint.startswith(("http://", "https://")):
        raise DriverError("Profile must declare a proof-server endpoint")
    if urlsplit(endpoint).hostname not in {"localhost", "127.0.0.1", "::1"}:
        raise DriverError("Profile proof-server endpoint must be local")
    runtime_root = args.runtime_root.expanduser().resolve(strict=True)
    if not runtime_root.is_dir():
        raise DriverError("Runtime root must be a directory")
    runtime_runner = runtime_root.parents[2] / "bin/cabol-midnight-runtime"
    if not runtime_runner.is_file() or not os.access(runtime_runner, os.X_OK):
        raise DriverError("Runtime root must belong to an installed executable runtime")
    private_dir = prepare_private_dir(args.private_dir)
    report_path = args.report.expanduser().resolve()
    if report_path == private_dir or private_dir in report_path.parents:
        raise DriverError("Public report must be outside the private directory")
    if report_path.exists():
        raise DriverError("Refusing to overwrite an existing public report")

    started = time.monotonic()
    deadline = started + args.total_timeout
    profile_version = profile_data.get("runtime", {}).get("proofServer")
    try:
        observed_version = urlopen(endpoint.rstrip("/") + "/version", timeout=5).read().decode().strip()
    except Exception:
        raise DriverError("Could not read the configured local proof-server version") from None
    rows = []
    env = os.environ.copy()
    env["CABOL_MIDNIGHT_RUNTIME_RUNNER"] = str(runtime_runner)
    try:
        for language in selected:
            author_secret = secrets.token_bytes(32)
            wrong_secret = secrets.token_bytes(32)
            while secrets.compare_digest(author_secret, wrong_secret):
                wrong_secret = secrets.token_bytes(32)
            author_hex, wrong_hex = author_secret.hex(), wrong_secret.hex()
            del author_secret, wrong_secret
            env["CABOL_PRIVACY_AUTHOR_SECRET_HEX"] = author_hex
            env["CABOL_PRIVACY_WRONG_SECRET_HEX"] = wrong_hex
            spec = CASES[language]
            source = (ROOT / spec["source"]).resolve(strict=True)
            cli = (ROOT / spec["cli"]).resolve(strict=True)
            if not cli.is_file():
                raise DriverError(f"Missing frontend CLI executable for {language}")
            bundle = private_dir / f"bundle-{language}"
            if bundle.exists():
                raise DriverError(f"Refusing to overwrite existing output for {language}")
            mapping_path = private_dir / f"mapping-{language}.json"
            scenario_path = private_dir / f"scenarios-{language}.json"
            witness_path = private_dir / f"witness-{language}.json"
            write_private(mapping_path, spec["mapping"])
            scenarios, witness = build_calls(spec["mapping"], author_hex)
            write_private(scenario_path, scenarios)
            write_private(witness_path, witness)
            def step_timeout() -> int:
                remaining = int(deadline - time.monotonic())
                if remaining <= 0:
                    raise DriverError("Overall validation deadline exceeded")
                return min(args.command_timeout, remaining)

            print(f"{language}: source check started", flush=True)
            checked = run_command(f"{language}-check", [cli, "check", source, "--json"],
                                  cwd=ROOT, env=env, timeout=step_timeout(),
                                  private_dir=private_dir)
            if checked.get("sourceChecked") is not True:
                raise DriverError(f"{language} source-check response did not confirm checked source")
            print(f"{language}: public compilation started", flush=True)
            compiled = run_command(f"{language}-compile", [cli, "compile", source, "-o", bundle,
                "--profile", profile, "--timeout", min(120, step_timeout()), "--json"],
                cwd=ROOT, env=env, timeout=step_timeout(),
                private_dir=private_dir)
            if (compiled.get("artifactReady") is not True
                    or compiled.get("deploymentReady") is not True
                    or compiled.get("proofVerified") != "not-requested"):
                raise DriverError(f"{language} compile response did not report a ready, unproved bundle")
            print(f"{language}: SDK state cycle started", flush=True)
            sdk = run_command(f"{language}-sdk", [runtime_root / "node", ROOT / "scripts/test/midnight_privacy_runtime.mjs",
                bundle, runtime_root, private_dir / f"sdk-{language}", mapping_path],
                cwd=ROOT, env=env, timeout=step_timeout(),
                private_dir=private_dir)
            if (sdk.get("format") != "cabol-midnight-privacy-sdk-cycle"
                    or sdk.get("proofVerified") is not False
                    or sdk.get("chainSubmitted") is not False
                    or sdk.get("counts") != {"witnessCalls": 3, "acceptedCalls": 2, "refusedCalls": 3}):
                raise DriverError(f"{language} SDK response did not confirm the isolated five-step cycle")
            print(f"{language}: proof verification started", flush=True)
            proof = run_command(f"{language}-proof", [ROOT / "_build/default/src/cabol.exe", "check", bundle,
                "--prove", scenario_path, "--profile", profile, "--witness-config", witness_path,
                "--state-dir", private_dir / f"proof-state-{language}",
                "--timeout", min(120, step_timeout()), "--json"],
                cwd=ROOT, env=env, timeout=step_timeout(),
                private_dir=private_dir)
            if proof.get("proofVerified") is not True or proof.get("proofCount") != 2:
                raise DriverError(f"{language} proof response did not attest both verified calls")
            if proof.get("packageDigest") != compiled.get("packageDigest"):
                raise DriverError(f"{language} proof package digest differs from compilation")
            abi = json.loads((bundle / "contract.midnight-abi.json").read_text())
            manifest = json.loads((bundle / "manifest.json").read_text())
            source_digest = sha256(source)
            if manifest.get("sourceDigestSha256") != source_digest:
                raise DriverError(f"{language} bundle source digest differs from the original fixture")
            if abi.get("frontendProvenance", {}).get("frontend") != language:
                raise DriverError(f"{language} ABI frontend provenance is inconsistent")
            rows.append({
                "frontend": language,
                "source": source.relative_to(ROOT).as_posix(),
                "sourceSha256": source_digest,
                "sourceChecked": checked.get("sourceChecked") is True,
                "packageDigest": compiled.get("packageDigest"),
                "proof": {key: proof.get(key) for key in
                          ("proofVerified", "proofCount", "scenarioCount", "packageDigest", "networkId")},
                "sdk": {"format": sdk.get("format"), "outcomes": sdk.get("outcomes"),
                        "counts": sdk.get("counts"), "network": sdk.get("network"),
                        "proofVerified": sdk.get("proofVerified"), "chainSubmitted": sdk.get("chainSubmitted")},
            })
            print(f"{language}: source check, compile, SDK cycle, and two proofs passed", flush=True)
    finally:
        env.pop("CABOL_PRIVACY_AUTHOR_SECRET_HEX", None)
        env.pop("CABOL_PRIVACY_WRONG_SECRET_HEX", None)
        author_hex = wrong_hex = ""

    report = {
        "format": "cabol-midnight-privacy-family-native-validation", "version": 1,
        "candidate": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "proofServer": {"observedVersion": observed_version, "profileVersion": profile_version,
                        "qualification": "local-compatibility-probe", "profileVersionQualified": False},
        "languages": rows,
        "limits": {"chainSubmission": "not-requested", "privacyMapProductAdmission": "not-claimed",
                   "privateStateAndWitnessValues": "kept outside the public report"},
    }
    report_path.parent.mkdir(parents=True, exist_ok=True)
    data = (json.dumps(report, indent=2) + "\n").encode()
    fd = os.open(report_path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(fd, "wb") as output:
        output.write(data)
        output.flush()
        os.fsync(output.fileno())
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except DriverError as error:
        print(f"privacy-family validation failed: {error}", file=os.sys.stderr)
        raise SystemExit(1) from None
