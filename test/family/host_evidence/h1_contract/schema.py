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
RECORD_FIELDS = {
    "physical_sources": {"id","repo_path","git_mode","git_oid","sha256","bytes"},
    "hosts": {"id","source_id","kind"},
    "nodes": {"id","host","path","constructor","span","children"},
    "declarations": {"id","namespace","name","origin","binding_group","role","declared_type"},
    "scopes": {"id","kind","parent","introducer","region"},
    "environments": {"id","context_id","scope_id","ordered_event_ids"},
    "references": {"id","occurrence","occurrence_field","token_span","longident","namespace","lexical_scope","environment","result"},
    "stanzas": {"id","input_id","sexp_path","span","constructor","fields_digest"},
    "build_contexts": {"id","workspace_inputs","context_name","profile","toolchain_id"},
    "units": {"id","build_context_id","owning_stanza","compilation_group","source_unit_name","compiled_unit_name","implementation_artifact","interface","library_name","public_library_name","wrapped","private_module","internal_visibility","effective_flags_id"},
}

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
            if not isinstance(row, dict):
                raise ValueError(f"{table}: tagged record required")
            fields = RECORD_FIELDS.get(table, {"id", "kind", "data"})
            if set(row) != fields: raise ValueError(f"{table}: invalid tagged record")
            _digest(row["id"], f"{table}.id")
            if row["id"] in ids: raise ValueError(f"duplicate record id: {row['id']}")
            ids.add(row["id"])
            if table == "physical_sources":
                if row["git_mode"] not in {"100644","100755"} or type(row["bytes"]) is not int or row["bytes"] < 0: raise ValueError("physical source fields")
                _digest(row["sha256"], "physical source sha256")
                if type(row["repo_path"]) is not str or type(row["git_oid"]) is not str or len(row["git_oid"]) != 40: raise ValueError("physical source identity")
            if table == "hosts" and row["kind"] not in {"implementation","interface"}: raise ValueError("host kind")
            if table == "nodes":
                if not isinstance(row["path"], list) or not isinstance(row["constructor"], str) or not isinstance(row["span"], dict): raise ValueError("node fields")
                if type(row["span"].get("start_byte")) is not int or type(row["span"].get("end_byte")) is not int: raise ValueError("node span")
            if table == "declarations" and row["namespace"] not in {"value","module","module_type","type","constructor","record_label","class","class_type","instance_variable","method"}: raise ValueError("declaration namespace")
    return value
