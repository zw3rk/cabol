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


def main() -> int:
    assert DIAGNOSTIC_SCHEMA == "cabol.family.diagnostic/v1"
    assert validate_diagnostic_span(
        {
            "line_start": 1,
            "column_start": 1,
            "line_end": 1,
            "column_end": 1,
        }
    )
    assert not validate_diagnostic_span(
        {
            "line_start": 0,
            "column_start": 1,
            "line_end": 1,
            "column_end": 1,
        }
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
    assert ok, reason

    bad = dict(good)
    bad["diagnostic"] = {"schema": DIAGNOSTIC_SCHEMA, "code": "X", "span": {}}
    ok, reason = validate_l4_facts(bad)
    assert not ok and "span" in reason

    print("family diagnostic protocol boundary: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
