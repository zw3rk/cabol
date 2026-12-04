#!/usr/bin/env python3
"""Seal a retained Blaster proof run without trusting its caller's result."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

import blaster_provenance

REPO = Path(
    os.environ.get("CABOL_BLASTER_REPO_ROOT", Path(__file__).resolve().parent.parent)
).resolve()
EVIDENCE = REPO / "test" / "blaster_evidence"
FIXTURE_ID = re.compile(r"[a-z0-9][a-z0-9-]{0,127}\Z")


def sha256_bytes(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def resolve_cabol(fixture_id: str, override: Path | None) -> Path | None:
    if override is not None:
        return override
    text = (REPO / "scripts" / "cardano_ctf_mappings.sh").read_text(encoding="utf-8")
    match = re.search(r"cat <<'EOF'\n(.*?)EOF", text, re.S)
    if match is None:
        return None
    for line in match.group(1).splitlines():
        parts = line.strip().split("|")
        if len(parts) == 3 and parts[0] == fixture_id:
            return REPO / "test" / "contracts" / parts[2]
    return None


def stored_path(path: Path) -> str:
    resolved = path.resolve(strict=True)
    try:
        return str(resolved.relative_to(REPO))
    except ValueError:
        return str(resolved)


def json_bytes(payload: dict) -> bytes:
    return (json.dumps(payload, indent=2, sort_keys=True) + "\n").encode("utf-8")


def atomic_publish(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    temporary_path = Path(temporary)
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_path, path)
    finally:
        try:
            temporary_path.unlink()
        except FileNotFoundError:
            pass


def publish_content_addressed(path: Path, data: bytes) -> None:
    if path.exists():
        if not path.is_file() or path.read_bytes() != data:
            raise blaster_provenance.ProvenanceError(
                f"content-address collision at {path}"
            )
        return
    atomic_publish(path, data)


def sealed_axiom_check(args: argparse.Namespace) -> dict:
    """Seal the CLI-supplied axiom evidence (interfaces-freeze v1.1 §2).

    The writer accepts the axiom evidence as sealed inputs and publishes the
    receipt ONCE, complete; it never post-edits a published receipt. Missing
    or malformed inputs are refused — a Valid receipt always carries a
    complete axiomCheck.
    """
    missing = [
        flag
        for flag, value in (
            ("--axiom-log", args.axiom_log),
            ("--declaration-set-digest", args.declaration_set_digest),
            ("--policy-version", args.policy_version),
        )
        if value is None
    ]
    if missing:
        raise blaster_provenance.ProvenanceError(
            "Valid receipts require sealed axiom inputs: " + ", ".join(missing)
        )
    if (
        not isinstance(args.declaration_set_digest, str)
        or blaster_provenance.HEX_SHA256.fullmatch(
            args.declaration_set_digest
        )
        is None
    ):
        raise blaster_provenance.ProvenanceError(
            "--declaration-set-digest must be a SHA-256 hex digest"
        )
    policy_version = args.policy_version
    if (
        not isinstance(policy_version, str)
        or not policy_version
        or len(policy_version.encode("utf-8")) > 256
    ):
        raise blaster_provenance.ProvenanceError(
            "--policy-version must be a non-empty bounded string"
        )
    axiom_log = args.axiom_log
    if not axiom_log.is_file() or axiom_log.is_symlink():
        raise blaster_provenance.ProvenanceError(
            f"--axiom-log is not a regular file: {axiom_log}"
        )
    log_path = stored_path(axiom_log)
    if Path(log_path).is_absolute() or ".." in Path(log_path).parts:
        raise blaster_provenance.ProvenanceError(
            "--axiom-log must live inside the repository (repo-relative)"
        )
    return {
        "policyVersion": policy_version,
        "logPath": log_path,
        "declarationSetDigest": args.declaration_set_digest,
        "outcome": "pass",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("fixture_id", help="e.g. bank-00-core-invariant")
    parser.add_argument(
        "--result",
        required=True,
        choices=["Valid", "timeout", "error", "Falsified"],
        help="Expected result only; the retained log and completion derive it",
    )
    parser.add_argument(
        "--runner-exit",
        required=True,
        type=int,
        help="Exit status returned by the proof runner",
    )
    parser.add_argument("--log", required=True, type=Path)
    parser.add_argument("--wall-clock-seconds", type=float, default=None)
    parser.add_argument("--cabol", type=Path)
    parser.add_argument("--note", default="")
    parser.add_argument(
        "--axiom-log",
        type=Path,
        help="Retained theorem-role axiom check log (Valid receipts only)",
    )
    parser.add_argument(
        "--declaration-set-digest",
        help="SHA-256 of the expected #print axioms declaration set "
        "(Valid receipts only)",
    )
    parser.add_argument(
        "--policy-version",
        help="Axiom policy version sealed into the receipt, e.g. "
        "cabol.blaster.axiom-policy/v2 (Valid receipts only)",
    )
    args = parser.parse_args()

    if FIXTURE_ID.fullmatch(args.fixture_id) is None:
        print("FAIL: malformed fixture id", file=sys.stderr)
        return 1
    if len(args.note.encode("utf-8")) > 4096:
        print("FAIL: note exceeds size limit", file=sys.stderr)
        return 1
    if args.runner_exit < 0 or args.runner_exit > 255:
        print("FAIL: runner exit must be from 0 through 255", file=sys.stderr)
        return 1
    cabol = resolve_cabol(args.fixture_id, args.cabol)
    if cabol is None or not cabol.is_file():
        print(f"FAIL: cannot resolve cabol for {args.fixture_id}", file=sys.stderr)
        return 1
    cabol = cabol.resolve()

    try:
        provenance, completion = blaster_provenance.parse_proof_log(
            args.log, require_completion=False
        )
        blaster_provenance.verify_live_provenance(provenance, repo=REPO)
        if completion is not None:
            if args.runner_exit != 0:
                raise blaster_provenance.ProvenanceError(
                    "proof completion conflicts with nonzero runner exit"
                )
            blaster_provenance.verify_live_completion(
                completion, provenance=provenance, repo=REPO
            )
            derived_result = "Valid"
        else:
            derived_result = blaster_provenance.derive_failed_log_outcome(
                args.log, runner_exit=args.runner_exit
            )
            if args.result == "Valid":
                raise blaster_provenance.ProvenanceError(
                    "caller requested Valid but the same log has no proof completion"
                )
        if args.result != derived_result:
            raise blaster_provenance.ProvenanceError(
                f"caller result {args.result} conflicts with derived {derived_result}"
            )
    except blaster_provenance.ProvenanceError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1

    stamped_source = Path(provenance["source"]["path"])
    if not stamped_source.is_absolute():
        stamped_source = REPO / stamped_source
    if stamped_source.resolve() != cabol:
        print("FAIL: stamped source path does not match receipt CABOL source", file=sys.stderr)
        return 1

    try:
        log_digest = blaster_provenance.sha256_bounded_file(
            args.log,
            max_bytes=blaster_provenance.MAX_LOG_BYTES,
            purpose="proof log",
        )
    except blaster_provenance.ProvenanceError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    recorded_at = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    common = {
        "id": args.fixture_id,
        "result": derived_result,
        "runnerExit": args.runner_exit,
        # DEF-G-11: stored_path falls back to the absolute path when the
        # cabol tree is outside REPO instead of raising ValueError.
        "cabol": stored_path(cabol),
        "cabolHash": provenance["source"]["sha256"],
        "wallClockSeconds": args.wall_clock_seconds,
        "logPath": stored_path(args.log),
        "logDigest": log_digest,
        "digest": log_digest,
        "sealedProvenanceDigest": blaster_provenance.provenance_digest(provenance),
        "sealedProvenance": provenance,
        "recordedAt": recorded_at,
        "note": args.note,
        "formalMethodsOnly": True,
    }
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    canonical = EVIDENCE / f"{args.fixture_id}.json"

    try:
        if derived_result == "Valid":
            assert completion is not None
            # interfaces-freeze v1.1 §2: the receipt is published once,
            # complete, with the sealed axiom inputs and the tool identity.
            payload = {
                "schemaVersion": 3,
                "evidenceFormat": "proof-run-v3",
                **common,
                "sealedCompletionDigest": blaster_provenance.completion_digest(
                    completion
                ),
                "sealedCompletion": completion,
                "toolIdentity": provenance["toolIdentity"],
                "toolIdentityDigest": completion["toolIdentityDigest"],
                "theoremRole": "product-final",
                "axiomCheck": sealed_axiom_check(args),
            }
            if canonical.exists():
                old = canonical.read_bytes()
                archive = (
                    EVIDENCE
                    / "archive"
                    / args.fixture_id
                    / f"{sha256_bytes(old)}.json"
                )
                publish_content_addressed(archive, old)
            atomic_publish(canonical, json_bytes(payload))
            print(f"ok: atomically wrote {canonical.relative_to(REPO)} result=Valid")
        else:
            payload = {
                "schemaVersion": 1,
                "evidenceFormat": "proof-attempt-v1",
                **common,
            }
            data = json_bytes(payload)
            attempt = (
                EVIDENCE
                / "attempts"
                / args.fixture_id
                / f"{sha256_bytes(data)}.json"
            )
            publish_content_addressed(attempt, data)
            print(
                f"ok: archived failed attempt {attempt.relative_to(REPO)} "
                f"result={derived_result}; canonical receipt unchanged"
            )
    except (OSError, blaster_provenance.ProvenanceError) as exc:
        print(f"FAIL: cannot publish evidence receipt: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
