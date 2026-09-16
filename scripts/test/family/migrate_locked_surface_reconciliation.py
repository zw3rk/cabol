#!/usr/bin/env python3
"""Deterministically migrate an explicit v1 reconciliation record to v2."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import sys

import locked_surface_occurrence_schema as schema


def migrate(record: object, legacy_bytes: bytes | None = None) -> dict[str, object]:
    if not isinstance(record, dict):
        raise ValueError("input reconciliation must be an object")
    source_schema = record.get("schema")
    if source_schema == schema.RECONCILIATION_SCHEMA:
        nested = record.get("reconciliation")
        if any(key in record for key in ("v1", "legacy_outcome", "outcome", "consumers", "assemblies", "sink_registry")) or (isinstance(nested, dict) and "outcome" in nested):
            raise ValueError("conflicting v1/v2 reconciliation records")
        # A v2 record is immutable input to this tool.  Rewriting it would
        # make a migration receipt ambiguous and could hide conflicting facts.
        return json.loads(json.dumps(record, sort_keys=True, allow_nan=False))
    if source_schema != "cabol.family.reconciliation/v1":
        raise ValueError("migration accepts only cabol.family.reconciliation/v1")
    nested = record.get("reconciliation")
    if "outcomes" in record or "occurrences" in record or (isinstance(nested, dict) and nested.get("schema") == schema.RECONCILIATION_SCHEMA):
        raise ValueError("conflicting v1/v2 reconciliation records")
    return schema.migrate_v1_record(record, legacy_bytes)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(argv)
    try:
        raw = args.input.read_bytes()
        if args.output.exists() and os.path.samefile(args.input, args.output):
            raise ValueError("input and output must not alias")
        record = schema.loads_json(raw.decode("utf-8"))
        converted = migrate(record, raw)
        encoded = (json.dumps(converted, indent=2, sort_keys=True, allow_nan=False) + "\n").encode("utf-8")
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_bytes(encoded)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, RecursionError, ValueError) as error:
        print(f"migration failed: {error}", file=sys.stderr)
        return 2
    print(f"migrated {args.input} -> {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
