"""Stage 1 identity recipes. Identity never substitutes for source authentication.

Nodes omit child backreferences, groups omit their member declarations, and
references omit the decision. Units use the design's ownership key, including
the observed library compilation group (not the generic label "library"). This
keeps distinct library groups distinct even under a wrong-owner attack. All omitted
fields still have exact structural and independent semantic checks.
"""
import hashlib
import json

SCHEMA = "host-evidence-h1-contract-v1"
RECIPES = {
    "physical_sources": ("repo_path", "git_mode", "git_oid", "sha256", "bytes"),
    "hosts": ("source_id", "kind"),
    "nodes": ("host", "path", "constructor", "span"),
    "binding_groups": ("owner", "recursive"),
    "declarations": ("namespace", "name", "origin", "binding_group", "role", "declared_type"),
    "scopes": ("kind", "parent", "introducer", "region"),
    "events": ("node", "scope", "ordinal", "action"),
    "contexts": ("kind",),  # Tagged fields are added below, never discarded.
    "environments": ("context_id", "scope_id", "ordered_delta_ids"),
    "references": ("occurrence", "occurrence_field", "token_span", "longident",
                   "namespace", "lexical_scope", "environment"),
    "support_inputs": ("source_id", "role", "workspace_mount_path"),
    "stanzas": ("input_id", "sexp_path", "span", "constructor", "fields_digest"),
    "build_contexts": ("workspace_inputs", "context_name", "profile", "toolchain_id"),
    "units": ("build_context_id", "owning_stanza", "compilation_group", "source_unit_name"),
    "artifacts": ("logical_root", "relative_path", "bytes", "sha256", "mode", "origin"),
    "imports": ("source_module_name", "compiled_unit_name", "compiler_interface_digest", "source_interface", "compiled_interface", "toolchain_id", "descriptor_digest"),
    "views": ("owner",),  # Membership is separately authenticated, avoiding cycles.
    "exposures": ("kind",),  # Exact fields for each source variant are below.
    "applications": ("occurrence",),
    "obligations": ("occurrence", "kind", "reason"),
    "export_queries": ("view", "namespace", "name"),
}


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"),
                      ensure_ascii=True, allow_nan=False).encode("ascii")


def identity(domain, value):
    return hashlib.sha256(SCHEMA.encode() + b"\0" + domain.encode("ascii")
                          + b"\0" + canonical(value)).hexdigest()


def record_identity(table, row):
    fields = RECIPES[table]
    if table == "contexts":
        fields = {"StandaloneSource": ("kind", "host", "toolchain_id"),
                  "DuneUnit": ("kind", "unit_id")}[row["kind"]]
    elif table == "exposures":
        fields = {"Direct": ("kind", "declaration"),
                  "Alias": ("kind", "alias_declaration", "captured_target"),
                  "Included": ("kind", "include_node", "target"),
                  "Constrained": ("kind", "constraint_node", "signature_declaration", "implementation"),
                  "Functor": ("kind", "application_node", "result_signature_declaration", "substitution")}[row["kind"]]
    return identity(table, {key: row[key] for key in fields})


def record(table, **fields):
    return {"id": record_identity(table, fields), **fields}
