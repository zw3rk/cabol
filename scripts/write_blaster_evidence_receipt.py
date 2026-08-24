#!/usr/bin/env python3
"""Write a fingerprinted evidence receipt under test/blaster_evidence/<id>.json.

Formal methods only — records Valid/timeout/error for product proof gates.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

import blaster_provenance

REPO = Path(
    os.environ.get("CABOL_BLASTER_REPO_ROOT", Path(__file__).resolve().parent.parent)
).resolve()
EVIDENCE = REPO / "test" / "blaster_evidence"


def sha256_file(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("fixture_id", help="e.g. bank-00-core-invariant")
    ap.add_argument("--result", required=True, choices=["Valid", "timeout", "error", "Falsified", "not-run"])
    ap.add_argument(
        "--log",
        required=True,
        type=Path,
        help="Proof log containing exactly one post-generation provenance stamp",
    )
    ap.add_argument("--wall-clock-seconds", type=float, default=None)
    ap.add_argument("--cabol", type=Path, help="Override cabol source path")
    ap.add_argument("--note", default="")
    args = ap.parse_args()

    # Resolve cabol path from mappings
    cabol = args.cabol
    if cabol is None:
        text = (REPO / "scripts" / "cardano_ctf_mappings.sh").read_text()
        m = re.search(r"cat <<'EOF'\n(.*?)EOF", text, re.S)
        for line in m.group(1).splitlines():
            parts = line.strip().split("|")
            if len(parts) == 3 and parts[0] == args.fixture_id:
                cabol = REPO / "test" / "contracts" / parts[2]
                break
    if cabol is None or not cabol.is_file():
        print(f"FAIL: cannot resolve cabol for {args.fixture_id}", file=sys.stderr)
        return 1
    cabol = cabol.resolve()

    try:
        provenance = blaster_provenance.parse_log_stamp(args.log)
        blaster_provenance.verify_live_provenance(
            provenance, repo=REPO, require_generated=True
        )
    except blaster_provenance.ProvenanceError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1

    stamped_source = Path(provenance["source"]["path"])
    if not stamped_source.is_absolute():
        stamped_source = REPO / stamped_source
    if stamped_source.resolve() != cabol.resolve():
        print("FAIL: stamped source path does not match receipt CABOL source", file=sys.stderr)
        return 1

    log_digest = sha256_file(args.log)
    source_digest = provenance["source"]["sha256"]
    try:
        log_path = str(args.log.resolve().relative_to(REPO))
    except ValueError:
        log_path = str(args.log.resolve())

    payload = {
        "schemaVersion": 2,
        "evidenceFormat": "proof-run-v2",
        "id": args.fixture_id,
        "result": args.result,
        "cabol": str(cabol.relative_to(REPO)),
        "cabolHash": source_digest,
        "wallClockSeconds": args.wall_clock_seconds,
        "logPath": log_path,
        "logDigest": log_digest,
        "digest": log_digest,
        "sealedProvenanceDigest": blaster_provenance.provenance_digest(provenance),
        "sealedProvenance": provenance,
        "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "note": args.note,
        "formalMethodsOnly": True,
    }
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    out = EVIDENCE / f"{args.fixture_id}.json"
    out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(f"ok: wrote {out.relative_to(REPO)} result={args.result}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
