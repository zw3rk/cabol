"""Strict, contract-only H1 certificate decoder."""
from __future__ import annotations
import json
from typing import Any

TABLES = ("physical_sources", "hosts", "nodes", "declarations", "imports",
          "binding_groups", "scopes", "events", "environments", "views",
          "exposures", "references", "applications", "obligations",
          "support_inputs", "stanzas", "build_contexts", "units", "artifacts",
          "derivations", "contexts", "export_queries")
ROOT = {"schema", "authority_ref", "toolchain_ref", *TABLES}

def load_contract_json(raw: bytes) -> object:
    def pairs(items):
        out = {}
        for key, value in items:
            if key in out: raise ValueError(f"duplicate object key: {key}")
            out[key] = value
        return out
    return json.loads(raw, object_pairs_hook=pairs)

def _digest(value: Any, where: str) -> None:
    if type(value) is not str or len(value) != 64 or any(c not in "0123456789abcdef" for c in value):
        raise ValueError(f"{where}: digest required")

def strict_contract(value: object) -> dict:
    if not isinstance(value, dict) or set(value) != ROOT:
        raise ValueError("certificate: exact envelope fields required")
    if value["schema"] != "host-evidence-h1-contract-v1": raise ValueError("schema")
    _digest(value["authority_ref"], "authority_ref"); _digest(value["toolchain_ref"], "toolchain_ref")
    ids = set()
    for table in TABLES:
        if type(value[table]) is not list: raise ValueError(f"{table}: list required")
        for row in value[table]:
            if not isinstance(row, dict) or set(row) - {"id", "kind", "data"}:
                raise ValueError(f"{table}: tagged record required")
            if set(row) != {"id", "kind", "data"} or not isinstance(row["kind"], str) or not isinstance(row["data"], dict):
                raise ValueError(f"{table}: invalid tagged record")
            _digest(row["id"], f"{table}.id")
            if row["id"] in ids: raise ValueError(f"duplicate record id: {row['id']}")
            ids.add(row["id"])
    return value
