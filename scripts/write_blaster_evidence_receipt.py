#!/usr/bin/env python3
"""Write a fingerprinted evidence receipt under test/blaster_evidence/<id>.json.

Formal methods only — records Valid/timeout/error for product proof gates.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
EVIDENCE = REPO / "test" / "blaster_evidence"


def sha256_file(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def sha256_text(s: str) -> str:
    return hashlib.sha256(s.encode()).hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("fixture_id", help="e.g. bank-00-core-invariant")
    ap.add_argument("--result", required=True, choices=["Valid", "timeout", "error", "Falsified", "not-run"])
    ap.add_argument("--log", type=Path, help="Path to proof log (hashed into digest)")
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

    log_digest = None
    if args.log and args.log.is_file():
        log_digest = sha256_file(args.log)

    payload = {
        "id": args.fixture_id,
        "result": args.result,
        "cabol": str(cabol.relative_to(REPO)),
        "cabolHash": sha256_file(cabol),
        "wallClockSeconds": args.wall_clock_seconds,
        "logDigest": log_digest,
        "digest": log_digest or sha256_text(f"{args.fixture_id}:{args.result}:{sha256_file(cabol)}"),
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
