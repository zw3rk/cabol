#!/usr/bin/env python3
"""Controller-owned diagnostic protocol checks (no FE package edits)."""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_family_contract_coverage import (
    DIAGNOSTIC_SCHEMA,
    L4_FACTS_SCHEMA,
    validate_diagnostic_span,
    validate_l4_facts,
)


def expect(condition: bool, message: str) -> None:
    # DEF-G-11: explicit checks — bare asserts vanish under `python -O` and
    # the suite would pass vacuously.
    if not condition:
        print(f"FAIL: {message}", file=sys.stderr)
        raise SystemExit(1)


def main() -> int:
    expect(
        DIAGNOSTIC_SCHEMA == "cabol.family.diagnostic/v1",
        "diagnostic schema constant drifted",
    )
    expect(
        validate_diagnostic_span(
            {
                "line_start": 1,
                "column_start": 1,
                "line_end": 1,
                "column_end": 1,
            }
        ),
        "valid span was rejected",
    )
    expect(
        not validate_diagnostic_span(
            {
                "line_start": 0,
                "column_start": 1,
                "line_end": 1,
                "column_end": 1,
            }
        ),
        "zero line_start span was accepted",
    )

    good = {
        "schema": L4_FACTS_SCHEMA,
        "publication_input_root": "a" * 64,
        "reproducibility_root": "b" * 64,
        "route_enrolled": True,
        "publication_provenance": "exact_public_route_v1",
        "diagnostic": {
            "schema": DIAGNOSTIC_SCHEMA,
            "code": "PASC-E1001",
            "span": {
                "line_start": 1,
                "column_start": 1,
                "line_end": 1,
                "column_end": 1,
            },
        },
    }
    ok, reason = validate_l4_facts(good)
    expect(ok, f"valid L4 facts rejected: {reason}")

    bad = dict(good)
    bad["diagnostic"] = {"schema": DIAGNOSTIC_SCHEMA, "code": "X", "span": {}}
    ok, reason = validate_l4_facts(bad)
    expect(not ok and "span" in reason, f"bad L4 facts accepted: ok={ok} reason={reason}")

    print("family diagnostic protocol boundary: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
