#!/usr/bin/env python3
"""Negative qualification tests for the OX-D04 provenance gate."""

from __future__ import annotations

import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from types import ModuleType
from typing import Callable


ROOT = Path(__file__).resolve().parents[3]
VERIFIER = (
    ROOT
    / "lode/critical-review/ox-d04-live-chain-conformance-2026-09-02"
    / "verify_provenance.py"
)
CERTIFICATION = VERIFIER.parent / "evidence/mithril-certify-v2.jsonl"


def load_verifier() -> ModuleType:
    spec = importlib.util.spec_from_file_location("ox_d04_verifier", VERIFIER)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"cannot load provenance verifier: {VERIFIER}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def optimized_probe(mutation: str) -> subprocess.CompletedProcess[str]:
    source = f"""
import importlib.util
from pathlib import Path

path = Path({str(VERIFIER)!r})
spec = importlib.util.spec_from_file_location("ox_d04_optimized", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
{mutation}
module.verify()
"""
    environment = os.environ.copy()
    environment["PYTHONOPTIMIZE"] = "1"
    return subprocess.run(
        [sys.executable, "-O", "-c", source],
        check=False,
        capture_output=True,
        env=environment,
        text=True,
    )


def require_optimized_rejection(label: str, mutation: str) -> str | None:
    result = optimized_probe(mutation)
    if result.returncode != 0:
        return None
    return f"python -O accepted corrupted {label} pins"


def certification_records() -> list[dict[str, object]]:
    return [json.loads(line) for line in CERTIFICATION.read_text().splitlines()]


def require_certificate_rejection(
    label: str, mutate: Callable[[list[object]], None]
) -> str | None:
    records = certification_records()
    results = [record for record in records if "certified_transactions" in record]
    if len(results) != 1:
        raise RuntimeError("test fixture must contain one certification result")
    certified = results[0]["certified_transactions"]
    if not isinstance(certified, list) or len(certified) != 9:
        raise RuntimeError("test fixture must contain nine certification rows")
    mutate(certified)
    with tempfile.TemporaryDirectory(prefix="cabol-d04-cert-negative-") as directory:
        evidence = Path(directory)
        (evidence / "mithril-certify-v2.jsonl").write_text(
            "".join(json.dumps(record) + "\n" for record in records)
        )
        verifier = load_verifier()
        verifier.EVIDENCE = evidence
        try:
            verifier.load_certification()
        except (AssertionError, KeyError, TypeError, ValueError):
            return None
    return f"certificate loader accepted {label}"


def duplicate_tenth_row(rows: list[object]) -> None:
    rows.append(dict(rows[0]))


def duplicate_with_nine_rows(rows: list[object]) -> None:
    rows[-1] = dict(rows[0])


def main() -> int:
    failures = [
        require_optimized_rejection(
            "RAW_TRANSACTIONS",
            'module.RAW_TRANSACTIONS = {key: (length, "00" * 32) '
            "for key, (length, _digest) in module.RAW_TRANSACTIONS.items()}",
        ),
        require_optimized_rejection(
            "SIGNED_INCLUSIONS",
            "module.SIGNED_INCLUSIONS = {key: ('00' * 32, 0, 0) "
            "for key in module.SIGNED_INCLUSIONS}",
        ),
        require_optimized_rejection(
            "CONTEXT_FIXTURES",
            'module.CONTEXT_FIXTURES = {key: (length, "00" * 32) '
            "for key, (length, _digest) in module.CONTEXT_FIXTURES.items()}",
        ),
        require_optimized_rejection(
            "OFFICIAL_BLOCKS",
            "module.OFFICIAL_BLOCKS = {key: ('00' * 32, 0, 0, '00' * 32, index) "
            "for key, (_hash, _number, _slot, _tx, index) in "
            "module.OFFICIAL_BLOCKS.items()}",
        ),
        require_certificate_rejection("ten certification rows", duplicate_tenth_row),
        require_certificate_rejection(
            "nine rows with a duplicate transaction hash", duplicate_with_nine_rows
        ),
    ]
    failures = [failure for failure in failures if failure is not None]
    if failures:
        for failure in failures:
            print(f"OX-D04 qualification failure: {failure}", file=sys.stderr)
        return 1
    print("OX-D04 optimized-mode and certificate negative checks: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
