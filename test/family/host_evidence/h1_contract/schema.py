"""Strict Stage 1 profile of the future H1 schema, not the product wire format.

Only the variants used by the two registered subjects are admitted. Later-stage
records must be empty; no generic payload or apparent complete-context fallback
exists. JSON, structural identity/graph checks, and semantics are separate.
"""
from dataclasses import dataclass
import json
import re

from identities import SCHEMA, RECIPES, canonical, record_identity

TABLES = ("physical_sources", "hosts", "nodes", "declarations", "imports",
          "binding_groups", "scopes", "events", "environments", "views",
          "exposures", "references", "applications", "obligations",
          "support_inputs", "stanzas", "build_contexts", "units", "artifacts",
          "derivations", "contexts", "export_queries")
NAMESPACES = ("value", "module", "module_type", "type", "constructor",
              "record_label", "class", "class_type", "instance_variable", "method")


@dataclass(frozen=True)
class Certificate:
    """Validated snapshot. Callers receive fresh wire values, never mutable state."""
    raw: bytes

    def wire(self):
        return load_contract_json(self.raw)

    def table(self, name):
        return self.wire()[name]


def load_contract_json(raw_bytes):
    if type(raw_bytes) is not bytes:
        raise ValueError("JSON_BYTES_REQUIRED")

    def pairs(items):
        result = {}
        for key, value in items:
            if key in result:
                raise ValueError("DUPLICATE_JSON_KEY: " + key)
            result[key] = value
        return result

    def constant(value):
        raise ValueError("INVALID_JSON_CONSTANT: " + value)

    try:
        return json.loads(raw_bytes.decode("utf-8"), object_pairs_hook=pairs,
                          parse_constant=constant)
    except (UnicodeError, json.JSONDecodeError) as error:
        raise ValueError("INVALID_JSON") from error


def exact(value, fields):
    if type(value) is not dict or set(value) != set(fields):
        raise ValueError("EXACT_FIELDS_REQUIRED")


def string(value):
    if type(value) is not str or not value or "\x00" in value:
        raise ValueError("STRING_REQUIRED")


def enum(*values):
    def check(value):
        if type(value) is not str or value not in values:
            raise ValueError("INVALID_ENUM")
    return check


def integer(value):
    if type(value) is not int or value < 0:
        raise ValueError("NONNEGATIVE_INT_REQUIRED")


def boolean(value):
    if type(value) is not bool:
        raise ValueError("BOOL_REQUIRED")


def digest(value, length=64):
    if type(value) is not str or not re.fullmatch("[0-9a-f]{%d}" % length, value):
        raise ValueError("INVALID_DIGEST")


def path(value):
    string(value)
    if value.startswith("/") or any(part in ("", ".", "..") for part in value.split("/")):
        raise ValueError("RELATIVE_PATH_REQUIRED")


def sequence(check, unique=False):
    def validate(value):
        if type(value) is not list:
            raise ValueError("LIST_REQUIRED")
        for item in value:
            check(item)
        if unique and len({canonical(item) for item in value}) != len(value):
            raise ValueError("DUPLICATE_LIST_MEMBER")
    return validate


def fields(**spec):
    def validate(value):
        exact(value, spec)
        for name, check in spec.items():
            check(value[name])
    return validate


def variant(**variants):
    def validate(value):
        if type(value) is not dict or type(value.get("kind")) is not str:
            raise ValueError("TAGGED_VARIANT_REQUIRED")
        kind = value["kind"]
        if kind not in variants:
            raise ValueError("UNSUPPORTED_STAGE1_VARIANT")
        fields(kind=enum(kind), **variants[kind])(value)
    return validate


def span(value):
    fields(start_byte=integer, end_byte=integer, ghost=boolean)(value)
    if value["end_byte"] < value["start_byte"]:
        raise ValueError("INVALID_SPAN")


edge = variant(Field={"name": enum("pattern", "rhs", "name", "identifier", "alias", "body", "default",
    "guard", "callee", "receiver", "value", "expression", "type", "module", "module_type", "class",
    "class_type", "self", "manifest", "parameter", "payload", "extension", "constructor", "argument",
    "left", "right", "effect", "continuation", "condition", "then", "else", "first", "second", "lower", "upper",
    "base", "from", "to", "constraint", "coercion_from", "coercion_to", "domain", "range", "result", "functor",
    "formal", "actual", "open", "include", "inherit", "method", "variable", "label", "operator", "exception", "scrutinee")},
               Element={"name": enum("structure", "binding", "parameter", "case", "element", "argument", "field",
    "constructor", "type", "signature", "class", "class_type", "module", "operator", "existential", "constraint",
    "attribute", "row", "univar"), "index": integer})
edges = sequence(edge)


def specs(ref):
    result = {
        "physical_sources": dict(repo_path=path, git_mode=enum("100644", "100755"),
                                 git_oid=lambda v: digest(v, 40), sha256=digest, bytes=integer),
        "hosts": dict(source_id=ref("physical_sources"), kind=enum("implementation", "interface")),
        "nodes": dict(host=ref("hosts"), path=edges,
                      constructor=enum("Pstr_value", "Ppat_var", "Pexp_ident", "Pexp_constant"),
                      span=span, children=sequence(fields(edge_path=edges, target=ref("nodes")), True)),
        "binding_groups": dict(owner=ref("nodes"), recursive=boolean,
                               declarations=sequence(ref("declarations"), True)),
        "declarations": dict(namespace=enum(*NAMESPACES), name=string,
                             origin=variant(source={"owner": ref("nodes"), "names": sequence(fields(
                                 owner=ref("nodes"), field_path=edges, span=span, decoded_name=string), True)}),
                             binding_group=ref("binding_groups"), role=enum("let"),
                             declared_type=variant(Int={})),
        "scopes": dict(kind=enum("compilation_unit"), parent=variant(Root={}, Parent={"scope_id": ref("scopes")}),
                       introducer=ref("nodes"), region=fields(entry_node=ref("nodes"), child_role=edges,
                                                                          exit_node=ref("nodes"))),
        "events": dict(node=ref("nodes"), scope=ref("scopes"), ordinal=integer,
                       action=variant(BindGroup={"group_id": ref("binding_groups")})),
        "contexts": None,
        "environments": dict(context_id=ref("contexts"), scope_id=ref("scopes"),
                             ordered_delta_ids=sequence(ref("events"), True)),
        "references": dict(occurrence=ref("nodes"), occurrence_field=edges, token_span=span,
                           longident=variant(Lident={"name": string}), namespace=enum(*NAMESPACES),
                           lexical_scope=ref("scopes"), environment=ref("environments"),
                           result=variant(Bound={"target": ref("declarations"), "proof": sequence(variant(
                               LexicalBinding={"event_id": ref("events"), "declaration_id": ref("declarations")}))})),
        "support_inputs": dict(source_id=ref("physical_sources"),
                               role=enum("project", "workspace", "dune", "source", "probe"),
                               workspace_mount_path=path),
        "stanzas": dict(input_id=ref("support_inputs"), sexp_path=sequence(integer), span=span,
                        constructor=enum("library"), fields_digest=digest),
        "build_contexts": dict(workspace_inputs=sequence(ref("support_inputs"), True),
                               context_name=enum("default"), profile=enum("dev"), toolchain_id=digest),
        "units": dict(build_context_id=ref("build_contexts"), owning_stanza=ref("stanzas"),
                      compilation_group=variant(Library={"name": string}), source_unit_name=string, compiled_unit_name=string,
                      implementation_artifact=ref("artifacts"), output_artifact=ref("artifacts"),
                      interface=variant(NoInterface={}), library_name=string,
                      public_library_name=variant(NoPublicName={}), wrapped=boolean,
                      private_module=boolean, internal_visibility=enum("library")),
        "artifacts": dict(logical_root=enum("source", "build"), relative_path=path, bytes=integer,
                          sha256=digest, mode=enum("100644", "100755"),
                          origin=variant(Physical={"source_id": ref("physical_sources")},
                                         Compiled={"stanza_id": ref("stanzas"), "source_id": ref("physical_sources")})),
    }
    from source_schema import source_specs
    return source_specs(result, ref, NAMESPACES)


def strict_contract(value):
    exact(value, {"schema", "authority_ref", "toolchain_ref", *TABLES})
    enum(SCHEMA)(value["schema"])
    digest(value["authority_ref"])
    digest(value["toolchain_ref"])
    tables = {}
    seen = set()
    for table in TABLES:
        sequence(lambda row: None)(value[table])
        tables[table] = {}
        if table not in RECIPES and value[table]:
            raise ValueError("UNSUPPORTED_STAGE1_TABLE: " + table)
        for row in value[table]:
            if type(row) is not dict or "id" not in row:
                raise ValueError("RECORD_REQUIRED")
            digest(row["id"])
            if row["id"] in seen:
                raise ValueError("DUPLICATE_ID")
            seen.add(row["id"])
            tables[table][row["id"]] = row

    def ref(table):
        def validate(ident):
            digest(ident)
            if ident not in tables[table]:
                raise ValueError("FOREIGN_KEY: " + table)
        return validate

    validators = specs(ref)
    for table, records in tables.items():
        for row in records.values():
            if table == "contexts":
                variant(StandaloneSource={"id": digest, "host": ref("hosts"), "toolchain_id": digest},
                        DuneUnit={"id": digest, "unit_id": ref("units")})(row)
            elif table == "exposures":
                from source_schema import exposure_spec
                exposure_spec(ref)(row)
            else:
                fields(id=digest, **validators[table])(row)
            if record_identity(table, row) != row["id"]:
                raise ValueError("IDENTITY_MISMATCH: " + table)

    def source_for_node(node_id):
        host = tables["hosts"][tables["nodes"][node_id]["host"]]
        return tables["physical_sources"][host["source_id"]]

    def bounded(location, length):
        if location["end_byte"] > length:
            raise ValueError("SPAN_OUT_OF_BOUNDS")

    for node in value["nodes"]:
        bounded(node["span"], source_for_node(node["id"])["bytes"])
        for child in node["children"]:
            target = tables["nodes"][child["target"]]
            if target["host"] != node["host"] or target["path"] != node["path"] + child["edge_path"]:
                raise ValueError("CHILD_ADDRESS_MISMATCH")
    for declaration in value["declarations"]:
        if declaration["origin"]["kind"] == "source":
            for name in declaration["origin"]["names"]:
                bounded(name["span"], source_for_node(name["owner"])["bytes"])
        elif declaration["origin"]["kind"] == "imported_signature":
            imported = tables["imports"][declaration["origin"]["import_id"]]
            anchor = declaration["origin"]["descriptor"]["installed_source"]
            if anchor["kind"] == "SourceAnchor":
                bounded(anchor["span"], imported["source_interface"]["bytes"])
                bounded(anchor["name_span"], imported["source_interface"]["bytes"])
    for reference in value["references"]:
        bounded(reference["token_span"], source_for_node(reference["occurrence"])["bytes"])
    for stanza in value["stanzas"]:
        support = tables["support_inputs"][stanza["input_id"]]
        bounded(stanza["span"], tables["physical_sources"][support["source_id"]]["bytes"])
    for scope in value["scopes"]:
        visited = set()
        current = scope
        while True:
            if current["id"] in visited:
                raise ValueError("SCOPE_CYCLE")
            visited.add(current["id"])
            if current["parent"]["kind"] == "Root":
                break
            current = tables["scopes"][current["parent"]["scope_id"]]
    return Certificate(canonical(value))


def selected_subject(cert, selection):
    digest(selection)
    if not any(row["id"] == selection for table in ("references", "physical_sources")
               for row in cert.table(table)):
        raise ValueError("SELECTED_SUBJECT_MISSING")
