#!/usr/bin/env python3
"""Rebuild the tracked CardaLog occurrence authority from the pinned R4 census."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("report", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    report = json.loads(args.report.read_text(encoding="utf-8"))
    entries = report["sink_occurrence_manifest"]["entries"]
    authority = {
        "schema": "cabol.cardalog-consumer-occurrences.v1",
        "census_commit": report["census_commit"],
        "source_report_sha256": hashlib.sha256(args.report.read_bytes()).hexdigest(),
        "sink_registry": report["consumer_sink_registry"],
        "occurrences": entries,
    }
    args.output.write_text(
        json.dumps(authority, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
