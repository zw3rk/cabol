"""Frozen Milestone A wire contract and domain-separated identity rules.

This module has no producer dependency.  It is used by the red fixtures to
make missing records and schema drift observable before the OCaml producer is
written.
"""
from __future__ import annotations

from dataclasses import dataclass
import hashlib
import json
from typing import Any, Literal

SCHEMA = "host-evidence-v1"
Edge = tuple[Literal["field"], str] | tuple[Literal["element"], str, int]


def edge_key(edge: Edge) -> str:
    if edge[0] == "field":
        return f"field:{edge[1]}"
    return f"element:{edge[1]}:{edge[2]}"


def path_key(path: tuple[Edge, ...]) -> str:
    return "/".join(map(edge_key, path))


def _enc(value: str) -> bytes:
    raw = value.encode("utf-8")
    return str(len(raw)).encode("ascii") + b":" + raw


def digest(domain: str, *parts: str) -> str:
    payload = b"".join((_enc(SCHEMA), _enc(domain), *(_enc(p) for p in parts)))
    return hashlib.sha256(payload).hexdigest()


@dataclass(frozen=True)
class Span:
    start_byte: int
    end_byte: int
    ghost: bool


@dataclass(frozen=True)
class NodeRef:
    host: str
    path: tuple[Edge, ...]
    constructor: str
    span: Span

    @property
    def key(self) -> str:
        return f"{self.host}:{path_key(self.path)}"


@dataclass(frozen=True)
class SourceRef:
    repo_path: str
    git_mode: str
    git_oid: str
    sha256: str
    bytes: int


@dataclass(frozen=True)
class SchemaDeclaration:
    id: str
    namespace: str
    name: str
    binding_group: str
    owner_node: NodeRef
    name_occurrences: tuple[NodeRef, ...]
    declared_type: NodeRef | None


def host_identity(source: SourceRef) -> str:
    return digest("host", source.repo_path, source.git_mode, source.git_oid,
                  source.sha256, str(source.bytes))


def node_identity(host: str, node: NodeRef) -> str:
    s = node.span
    return digest("node", host, path_key(node.path), node.constructor,
                  str(s.start_byte), str(s.end_byte), str(s.ghost).lower())


def declaration_identity(host: str, namespace: str, owner: NodeRef,
                         role: str, occurrences: tuple[NodeRef, ...]) -> str:
    return digest("declaration", host, namespace, path_key(owner.path), role,
                  "|".join(path_key(x.path) for x in occurrences))


def occurrence_identity(host: str, node: NodeRef, name: str, role: str) -> str:
    return digest("occurrence", host, path_key(node.path), name, role)


def strict_object(value: Any, allowed: frozenset[str], where: str) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise ValueError(f"{where}: object required")
    unknown = sorted(set(value) - allowed)
    if unknown:
        raise ValueError(f"{where}: unknown field {unknown[0]}")
    return value


def canonical(value: Any) -> bytes:
    return (json.dumps(value, sort_keys=True, separators=(",", ":"),
                       ensure_ascii=False) + "\n").encode("utf-8")


def load_strict_json(path: str) -> Any:
    def pairs(items: list[tuple[str, Any]]) -> dict[str, Any]:
        result: dict[str, Any] = {}
        for key, value in items:
            if key in result:
                raise ValueError(f"duplicate object key {key}")
            result[key] = value
        return result
    with open(path, encoding="utf-8") as stream:
        return json.load(stream, object_pairs_hook=pairs)


def strict_bundle(value: Any) -> dict[str, Any]:
    root = strict_object(value, frozenset({"schema", "hosts"}), "$")
    if root.get("schema") != "host-evidence-bundle-v1":
        raise ValueError("$.schema: unsupported schema")
    if not isinstance(root.get("hosts"), list):
        raise ValueError("$.hosts: list required")

    namespaces = frozenset({"value", "module", "module_type", "type",
                             "constructor", "record_label", "class",
                             "class_type", "instance_variable", "method"})

    def digest_field(name: str, item: dict[str, Any]) -> str:
        value = item.get(name)
        if (not isinstance(value, str) or len(value) != 64
                or any(c not in "0123456789abcdef" for c in value)):
            raise ValueError(f"{name} must be a SHA-256 digest")
        return value

    def is_digest(value: Any) -> bool:
        return (isinstance(value, str) and len(value) == 64
                and all(c in "0123456789abcdef" for c in value))

    def digest_value(name: str, value: Any) -> str:
        if (not isinstance(value, str) or len(value) != 64
                or any(c not in "0123456789abcdef" for c in value)):
            raise ValueError(f"{name} must be a SHA-256 digest")
        return value

    def required(item: dict[str, Any], names: frozenset[str], where: str) -> None:
        missing = sorted(names - set(item))
        if missing:
            raise ValueError(f"{where}: missing field {missing[0]}")

    def edge(value: Any, where: str) -> Edge:
        item = strict_object(value, frozenset({"kind", "name", "index"}), where)
        required(item, frozenset({"kind", "name"}), where)
        if item["kind"] == "field":
            if set(item) != {"kind", "name"} or not isinstance(item["name"], str):
                raise ValueError(f"{where}: invalid field edge")
            return ("field", item["name"])
        if item["kind"] == "element":
            if (set(item) != {"kind", "name", "index"}
                    or not isinstance(item["name"], str)
                    or type(item["index"]) is not int
                    or item["index"] < 0):
                raise ValueError(f"{where}: invalid element edge")
            return ("element", item["name"], item["index"])
        raise ValueError(f"{where}.kind: invalid value")

    def node(value: Any, where: str) -> tuple[dict[str, Any], NodeRef]:
        item = strict_object(value, frozenset({"host", "path", "constructor", "span"}), where)
        required(item, frozenset({"host", "path", "constructor", "span"}), where)
        if (not isinstance(item["host"], str)
                or len(item["host"]) != 64
                or any(c not in "0123456789abcdef" for c in item["host"])):
            raise ValueError(f"{where}.host: full SHA-256 required")
        if not isinstance(item["path"], list):
            raise ValueError(f"{where}.path: list required")
        edges = tuple(edge(x, f"{where}.path[{i}]")
                      for i, x in enumerate(item["path"]))
        span = strict_object(item["span"],
                             frozenset({"start_byte", "end_byte", "ghost"}),
                             f"{where}.span")
        required(span, frozenset({"start_byte", "end_byte", "ghost"}),
                 f"{where}.span")
        if (type(span["start_byte"]) is not int
                or type(span["end_byte"]) is not int
                or span["start_byte"] < 0
                or span["end_byte"] < span["start_byte"]
                or not isinstance(span["ghost"], bool)):
            raise ValueError(f"{where}.span: invalid span")
        if not isinstance(item["constructor"], str) or not item["constructor"]:
            raise ValueError(f"{where}.constructor: non-empty string required")
        ref = NodeRef(item["host"], edges, item["constructor"],
                      Span(span["start_byte"], span["end_byte"], span["ghost"]))
        return item, ref

    def table(value: Any, where: str, fields: frozenset[str]) -> list[dict[str, Any]]:
        if not isinstance(value, list):
            raise ValueError(f"{where}: list required")
        result = []
        for i, item in enumerate(value):
            result.append(strict_object(item, fields, f"{where}[{i}]"))
        return result

    host_ids: set[str] = set()
    for i, host in enumerate(root["hosts"]):
        where = f"$.hosts[{i}]"
        item = strict_object(host, frozenset({"schema", "source", "host_id",
                                               "nodes", "pattern_occurrences",
                                               "declarations", "applications",
                                               "obligations"}), where)
        required(item, frozenset({"schema", "source", "host_id", "nodes",
                                  "pattern_occurrences", "declarations",
                                  "applications", "obligations"}), where)
        if item["schema"] != SCHEMA:
            raise ValueError(f"{where}.schema: unsupported schema")
        hid = item["host_id"]
        if (not is_digest(hid) or hid in host_ids):
            raise ValueError(f"{where}.host_id: duplicate or invalid id")
        host_ids.add(hid)
        source = strict_object(item["source"], frozenset({"repo_path", "git_mode",
            "git_oid", "sha256", "bytes"}), f"{where}.source")
        required(source, frozenset({"repo_path", "git_mode", "git_oid",
                                    "sha256", "bytes"}), f"{where}.source")
        if (not all(isinstance(source[k], str) for k in
                    ("repo_path", "git_mode", "git_oid", "sha256"))
                or type(source["bytes"]) is not int
                or source["bytes"] < 0
                or source["git_mode"] not in {"100644", "100755"}
                or len(source["git_oid"]) != 40
                or any(c not in "0123456789abcdef" for c in source["git_oid"])
                or len(source["sha256"]) != 64
                or any(c not in "0123456789abcdef" for c in source["sha256"])):
            raise ValueError(f"{where}.source: invalid trusted source")
        nodes = table(item["nodes"], f"{where}.nodes", frozenset({"node", "children"}))
        node_by_key: dict[str, tuple[dict[str, Any], NodeRef]] = {}
        node_digest: dict[str, str] = {}
        for j, entry in enumerate(nodes):
            required(entry, frozenset({"node", "children"}),
                     f"{where}.nodes[{j}]")
            node_item, ref = node(entry["node"], f"{where}.nodes[{j}].node")
            if ref.host != hid:
                raise ValueError(f"{where}.nodes[{j}].node.host: host mismatch")
            if ref.span.end_byte > source["bytes"]:
                raise ValueError(f"{where}.nodes[{j}].node.span: outside source")
            key = ref.key
            if key in node_by_key:
                raise ValueError(f"{where}.nodes[{j}]: duplicate node")
            node_by_key[key] = (node_item, ref)
            node_digest[key] = node_identity(hid, ref)
        def checked_ref(value: Any, where_ref: str) -> NodeRef:
            _, ref = node(value, where_ref)
            if ref.span.end_byte > source["bytes"]:
                raise ValueError(f"{where_ref}.span: outside source")
            stored = node_by_key.get(ref.key)
            if stored is None:
                raise ValueError(f"{where_ref}: orphan reference")
            _, expected_ref = stored
            if (ref.constructor != expected_ref.constructor or ref.span != expected_ref.span):
                raise ValueError(f"{where_ref}: reference facts mismatch")
            return ref
        for j, entry in enumerate(nodes):
            _, parent = node_by_key[NodeRef(entry["node"]["host"],
                tuple(edge(x, f"{where}.nodes[{j}].node.path")
                      for x in entry["node"]["path"]),
                entry["node"]["constructor"],
                Span(entry["node"]["span"]["start_byte"],
                     entry["node"]["span"]["end_byte"],
                     entry["node"]["span"]["ghost"])).key]
            children = table(entry["children"], f"{where}.nodes[{j}].children",
                             frozenset({"edge", "child"}))
            seen_child_edges: set[Edge] = set()
            for k, child in enumerate(children):
                required(child, frozenset({"edge", "child"}),
                         f"{where}.nodes[{j}].children[{k}]")
                child_edge = edge(child["edge"],

                                   f"{where}.nodes[{j}].children[{k}].edge")
                if child_edge in seen_child_edges:
                    raise ValueError(f"{where}.nodes[{j}].children: duplicate edge")
                seen_child_edges.add(child_edge)
                child_id = child["child"]
                # DEF-G-11: lowercase only — node_digest values are lowercase
                # digests, so accepting uppercase here would surface later as
                # a confusing "child identity mismatch".
                if (not isinstance(child_id, str) or len(child_id) != 64
                        or any(c not in "0123456789abcdef" for c in child_id)):
                    raise ValueError(f"{where}.nodes[{j}].children[{k}].child: full lowercase ID required")
                child_key = NodeRef(hid, parent.path + (child_edge,), "",
                                    Span(0, 0, False)).key
                if child_key not in node_by_key:
                    raise ValueError(f"{where}.nodes[{j}].children[{k}]: orphan child")
                if child_id != node_digest[child_key]:
                    raise ValueError(f"{where}.nodes[{j}].children[{k}]: child identity mismatch")

        occurrence_ids: set[str] = set()
        occurrences = table(item["pattern_occurrences"], f"{where}.pattern_occurrences",
                            frozenset({"id", "node", "name", "namespace", "role", "logical_binding"}))
        occurrence_nodes: list[tuple[dict[str, Any], NodeRef]] = []
        for j, occurrence in enumerate(occurrences):
            required(occurrence, frozenset({"id", "node", "name", "namespace",
                                            "role", "logical_binding"}),
                     f"{where}.pattern_occurrences[{j}]")
            oid = occurrence["id"]
            if (not is_digest(oid) or oid in occurrence_ids):
                raise ValueError(f"{where}.pattern_occurrences[{j}].id: duplicate or invalid id")
            occurrence_ids.add(oid)
            if not isinstance(occurrence["name"], str) or not isinstance(occurrence["role"], str):
                raise ValueError(f"{where}.pattern_occurrences[{j}]: invalid text")
            if (not isinstance(occurrence["namespace"], str)
                    or occurrence["namespace"] not in namespaces):
                raise ValueError(f"{where}.pattern_occurrences[{j}].namespace: invalid value")
            if not is_digest(occurrence["logical_binding"]):
                raise ValueError(f"{where}.pattern_occurrences[{j}].logical_binding: full ID required")
            occurrence_nodes.append((occurrence, checked_ref(occurrence["node"],
                                         f"{where}.pattern_occurrences[{j}].node")))

        declaration_ids: set[str] = set()
        declarations = table(item["declarations"], f"{where}.declarations",
                             frozenset({"id", "namespace", "name", "origin",
                                        "binding_group", "declared_type"}))
        for j, declaration in enumerate(declarations):
            required(declaration, frozenset({"id", "namespace", "name", "origin",
                                             "binding_group", "declared_type"}),
                     f"{where}.declarations[{j}]")
        declaration_nodes: list[tuple[dict[str, Any], NodeRef, list[NodeRef]]] = []
        for j, declaration in enumerate(declarations):
            did = declaration["id"]
            if not is_digest(did) or did in declaration_ids:
                raise ValueError(f"{where}.declarations[{j}].id: duplicate or invalid id")
            declaration_ids.add(did)
            if (not isinstance(declaration["namespace"], str)
                    or declaration["namespace"] not in namespaces):
                raise ValueError(f"{where}.declarations[{j}].namespace: invalid value")
            if not isinstance(declaration["name"], str) or not declaration["name"]:
                raise ValueError(f"{where}.declarations[{j}].name: non-empty string required")
            if not is_digest(declaration["binding_group"]):
                raise ValueError(f"{where}.declarations[{j}].binding_group: full ID required")
            origin = strict_object(declaration["origin"], frozenset({"kind", "owner_node",
                "name_occurrences", "package", "signature_digest", "signature_path"}),
                f"{where}.declarations[{j}].origin")
            kind = origin.get("kind")
            if kind == "source":
                if set(origin) != {"kind", "owner_node", "name_occurrences"}:
                    raise ValueError(f"{where}.declarations[{j}].origin: invalid source fields")
                required(origin, frozenset({"kind", "owner_node", "name_occurrences"}),
                         f"{where}.declarations[{j}].origin")
                owner = checked_ref(origin["owner_node"],
                    f"{where}.declarations[{j}].origin.owner_node")
                names = origin["name_occurrences"]
                if not isinstance(names, list) or not names:
                    raise ValueError(f"{where}.declarations[{j}].origin.name_occurrences: non-empty list required")
                name_refs = [checked_ref(n, f"{where}.declarations[{j}].origin.name_occurrences[{k}]")
                             for k, n in enumerate(names)]
            elif kind == "imported_signature":
                if set(origin) != {"kind", "package", "signature_digest",
                                   "signature_path"}:
                    raise ValueError(f"{where}.declarations[{j}].origin: invalid imported-signature fields")
                required(origin, frozenset({"kind", "package", "signature_digest",
                                            "signature_path"}),
                         f"{where}.declarations[{j}].origin")
                if not is_digest(origin["package"]):
                    raise ValueError(f"{where}.declarations[{j}].origin.package: full digest required")
                digest_field("signature_digest", {"signature_digest": origin["signature_digest"]})
                path_of = origin["signature_path"]
                if not isinstance(path_of, list):
                    raise ValueError(f"{where}.declarations[{j}].origin.signature_path: list required")
                for k, edge_value in enumerate(path_of):
                    edge(edge_value, f"{where}.declarations[{j}].origin.signature_path[{k}]")
                owner = None
                name_refs = []
            else:
                raise ValueError(f"{where}.declarations[{j}].origin.kind: invalid value")
            declared = declaration["declared_type"]
            if declared is not None:
                checked_ref(declared, f"{where}.declarations[{j}].declared_type")
            declaration_nodes.append((declaration, owner, name_refs))

        for j, occurrence in enumerate(occurrences):
            if occurrence["logical_binding"] not in declaration_ids:
                raise ValueError(f"{where}.pattern_occurrences[{j}].logical_binding: orphan reference")
            if occurrence_nodes[j][1].key not in node_by_key:
                raise ValueError(f"{where}.pattern_occurrences[{j}].node: orphan reference")
        for j, (_, owner, names) in enumerate(declaration_nodes):
            if owner is not None and owner.key not in node_by_key:
                raise ValueError(f"{where}.declarations[{j}].origin.owner_node: orphan reference")
            for name in names:
                if name.key not in node_by_key:
                    raise ValueError(f"{where}.declarations[{j}].origin.name_occurrences: orphan reference")

        applications = table(item["applications"], f"{where}.applications",
                             frozenset({"node", "callee", "arguments", "environment",
                                        "callee_resolution"}))
        application_nodes: set[str] = set()
        for j, application in enumerate(applications):
            required(application, frozenset({"node", "callee", "arguments",
                                             "environment", "callee_resolution"}),
                     f"{where}.applications[{j}]")
            app_node = checked_ref(application["node"], f"{where}.applications[{j}].node")
            if not is_digest(application["environment"]):
                raise ValueError(f"{where}.applications[{j}].environment: full ID required")
            if app_node.key in application_nodes:
                raise ValueError(f"{where}.applications[{j}].node: duplicate reference")
            application_nodes.add(app_node.key)
            for label, key in (("callee", "callee"),):
                checked_ref(application[key], f"{where}.applications[{j}].{label}")
            args = table(application["arguments"], f"{where}.applications[{j}].arguments",
                         frozenset({"position", "label", "expression"}))
            positions = []
            for k, argument in enumerate(args):
                required(argument, frozenset({"position", "label", "expression"}),
                         f"{where}.applications[{j}].arguments[{k}]")
                if (type(argument["position"]) is not int
                        or argument["position"] < 0
                        or not isinstance(argument["label"], str)):
                    raise ValueError(f"{where}.applications[{j}].arguments[{k}]: invalid argument")
                positions.append(argument["position"])
                checked_ref(argument["expression"],
                            f"{where}.applications[{j}].arguments[{k}].expression")
            if positions != list(range(len(positions))):
                raise ValueError(f"{where}.applications[{j}].arguments: non-contiguous positions")
            resolution = strict_object(application["callee_resolution"],
                frozenset({"kind", "expression", "references", "context_obligation",
                           "occurrence", "feature"}),
                f"{where}.applications[{j}].callee_resolution")
            required(resolution, frozenset({"kind"}),
                     f"{where}.applications[{j}].callee_resolution")
            kind = resolution.get("kind")
            if kind == "needs_context":
                if set(resolution) != {"kind", "context_obligation"}:
                    raise ValueError(f"{where}.applications[{j}].callee_resolution: invalid needs_context fields")
                required(resolution, frozenset({"kind", "context_obligation"}),
                         f"{where}.applications[{j}].callee_resolution")
                digest_field("context_obligation", resolution)
            elif kind == "needs_value":
                if set(resolution) != {"kind", "expression", "references"}:
                    raise ValueError(f"{where}.applications[{j}].callee_resolution: invalid needs_value fields")
                required(resolution, frozenset({"kind", "expression", "references"}),
                         f"{where}.applications[{j}].callee_resolution")
                checked_ref(resolution["expression"],
                            f"{where}.applications[{j}].callee_resolution.expression")
                refs = resolution["references"]
                if not isinstance(refs, list):
                    raise ValueError(f"{where}.applications[{j}].callee_resolution.references: list required")
                for reference in refs:
                    digest_value("reference", reference)
                    if reference not in declaration_ids:
                        raise ValueError(f"{where}.applications[{j}].callee_resolution.references: orphan reference")
            elif kind == "analysis_blocker":
                if set(resolution) != {"kind", "occurrence", "feature"}:
                    raise ValueError(f"{where}.applications[{j}].callee_resolution: invalid analysis_blocker fields")
                required(resolution, frozenset({"kind", "occurrence", "feature"}),
                         f"{where}.applications[{j}].callee_resolution")
                if not isinstance(resolution["feature"], str):
                    raise ValueError(f"{where}.applications[{j}].callee_resolution.feature: string required")
                checked_ref(resolution["occurrence"],
                            f"{where}.applications[{j}].callee_resolution.occurrence")
            else:
                raise ValueError(f"{where}.applications[{j}].callee_resolution.kind: invalid value")

        obligation_ids: set[str] = set()
        obligations = table(item["obligations"], f"{where}.obligations",
                            frozenset({"id", "node", "kind", "detail"}))
        for j, obligation in enumerate(obligations):
            required(obligation, frozenset({"id", "node", "kind", "detail"}),
                     f"{where}.obligations[{j}]")
            oid = obligation["id"]
            if not is_digest(oid) or oid in obligation_ids:
                raise ValueError(f"{where}.obligations[{j}].id: duplicate or invalid id")
            obligation_ids.add(oid)
            checked_ref(obligation["node"], f"{where}.obligations[{j}].node")
            if (not isinstance(obligation["kind"], str)
                    or obligation["kind"] not in {"lexical-resolution"}):
                raise ValueError(f"{where}.obligations[{j}].kind: invalid value")
            if not isinstance(obligation["detail"], str):
                raise ValueError(f"{where}.obligations[{j}].detail: string required")
        for j, application in enumerate(applications):
            resolution = application["callee_resolution"]
            if resolution.get("kind") == "needs_context" and resolution["context_obligation"] not in obligation_ids:
                raise ValueError(f"{where}.applications[{j}].callee_resolution: orphan obligation")
    return root
