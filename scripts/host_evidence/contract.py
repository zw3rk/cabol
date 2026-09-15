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
    if not isinstance(root["hosts"], list):
        raise ValueError("$.hosts: list required")
    seen: set[str] = set()
    def node(value: Any, where: str) -> None:
        item = strict_object(value, frozenset({"host", "path", "constructor", "span"}), where)
        if not isinstance(item["host"], str) or len(item["host"]) != 64:
            raise ValueError(f"{where}.host: full SHA-256 required")
        if not isinstance(item["path"], list):
            raise ValueError(f"{where}.path: list required")
        for j, edge in enumerate(item["path"]):
            edge = strict_object(edge, frozenset({"kind", "name", "index"}),
                                 f"{where}.path[{j}]")
            if edge.get("kind") == "field":
                if set(edge) != {"kind", "name"} or not isinstance(edge["name"], str):
                    raise ValueError(f"{where}.path[{j}]: invalid field edge")
            elif edge.get("kind") == "element":
                if set(edge) != {"kind", "name", "index"} or not isinstance(edge["name"], str) or not isinstance(edge["index"], int) or edge["index"] < 0:
                    raise ValueError(f"{where}.path[{j}]: invalid element edge")
            else:
                raise ValueError(f"{where}.path[{j}].kind: invalid value")
        span = strict_object(item["span"], frozenset({"start_byte", "end_byte", "ghost"}),
                             f"{where}.span")
        if not isinstance(span.get("start_byte"), int) or not isinstance(span.get("end_byte"), int) or span["start_byte"] < 0 or span["end_byte"] < span["start_byte"] or not isinstance(span.get("ghost"), bool):
            raise ValueError(f"{where}.span: invalid span")
        if not isinstance(item.get("constructor"), str) or not item["constructor"]:
            raise ValueError(f"{where}.constructor: non-empty string required")

    def table(value: Any, where: str, fields: frozenset[str]) -> list[Any]:
        if not isinstance(value, list):
            raise ValueError(f"{where}: list required")
        for i, item in enumerate(value):
            strict_object(item, fields, f"{where}[{i}]")
        return value

    for i, host in enumerate(root["hosts"]):
        item = strict_object(host, frozenset({"schema", "source", "host_id",
                                               "nodes", "pattern_occurrences",
                                               "declarations", "applications",
                                               "obligations"}), f"$.hosts[{i}]")
        hid = item.get("host_id")
        if not isinstance(hid, str) or len(hid) != 64 or hid in seen:
            raise ValueError(f"$.hosts[{i}].host_id: duplicate or invalid id")
        seen.add(hid)
        source = strict_object(item["source"], frozenset({"repo_path", "git_mode", "git_oid", "sha256", "bytes"}), f"$.hosts[{i}].source")
        if not all(isinstance(source.get(k), str) for k in ("repo_path", "git_mode", "git_oid", "sha256")) or not isinstance(source.get("bytes"), int) or source["bytes"] < 0 or len(source["sha256"]) != 64:
            raise ValueError(f"$.hosts[{i}].source: invalid trusted source")
        nodes = table(item["nodes"], f"$.hosts[{i}].nodes", frozenset({"node", "children"}))
        node_ids: set[str] = set()
        for j, entry in enumerate(nodes):
            node(entry["node"], f"$.hosts[{i}].nodes[{j}].node")
            key = entry["node"]["host"] + ":" + path_key(tuple(tuple(x.values()) for x in entry["node"]["path"]))
            if key in node_ids:
                raise ValueError(f"$.hosts[{i}].nodes[{j}]: duplicate node")
            node_ids.add(key)
            for k, child in enumerate(table(entry["children"], f"$.hosts[{i}].nodes[{j}].children", frozenset({"edge", "child"}))):
                edge = strict_object(child["edge"], frozenset({"kind", "name", "index"}), f"$.hosts[{i}].nodes[{j}].children[{k}].edge")
                if edge.get("kind") not in ("field", "element"):
                    raise ValueError(f"$.hosts[{i}].nodes[{j}].children[{k}].edge: invalid kind")
                if not isinstance(child["child"], str) or len(child["child"]) != 64:
                    raise ValueError(f"$.hosts[{i}].nodes[{j}].children[{k}].child: full ID required")
        for j, occurrence in enumerate(table(item["pattern_occurrences"], f"$.hosts[{i}].pattern_occurrences", frozenset({"id", "node", "name", "namespace", "role", "logical_binding"}))):
            if not isinstance(occurrence["id"], str) or len(occurrence["id"]) != 64 or not isinstance(occurrence["name"], str) or not isinstance(occurrence["namespace"], str) or not isinstance(occurrence["role"], str) or not isinstance(occurrence["logical_binding"], str):
                raise ValueError(f"$.hosts[{i}].pattern_occurrences[{j}]: invalid occurrence")
            node(occurrence["node"], f"$.hosts[{i}].pattern_occurrences[{j}].node")
        for j, declaration in enumerate(table(item["declarations"], f"$.hosts[{i}].declarations", frozenset({"id", "namespace", "name", "origin", "binding_group", "declared_type"}))):
            if not isinstance(declaration["id"], str) or len(declaration["id"]) != 64 or not isinstance(declaration["binding_group"], str) or len(declaration["binding_group"]) != 64:
                raise ValueError(f"$.hosts[{i}].declarations[{j}]: invalid identity")
            origin = strict_object(declaration["origin"], frozenset({"kind", "owner_node", "name_occurrences", "package", "signature_digest", "signature_path"}), f"$.hosts[{i}].declarations[{j}].origin")
            if origin.get("kind") == "source":
                node(origin["owner_node"], f"$.hosts[{i}].declarations[{j}].origin.owner_node")
                names = origin["name_occurrences"]
                if not isinstance(names, list):
                    raise ValueError(f"$.hosts[{i}].declarations[{j}].origin.name_occurrences: list required")
                for k, n in enumerate(names):
                    node(n, f"$.hosts[{i}].declarations[{j}].origin.name_occurrences[{k}]")
            elif origin.get("kind") != "imported_signature":
                raise ValueError(f"$.hosts[{i}].declarations[{j}].origin.kind: invalid value")
            if declaration["declared_type"] is not None:
                node(declaration["declared_type"], f"$.hosts[{i}].declarations[{j}].declared_type")
        for j, application in enumerate(table(item["applications"], f"$.hosts[{i}].applications", frozenset({"node", "callee", "arguments", "environment", "callee_resolution"}))):
            node(application["node"], f"$.hosts[{i}].applications[{j}].node")
            node(application["callee"], f"$.hosts[{i}].applications[{j}].callee")
            for k, argument in enumerate(table(application["arguments"], f"$.hosts[{i}].applications[{j}].arguments", frozenset({"position", "label", "expression"}))):
                if not isinstance(argument["position"], int) or not isinstance(argument["label"], str):
                    raise ValueError(f"$.hosts[{i}].applications[{j}].arguments[{k}]: invalid argument")
                node(argument["expression"], f"$.hosts[{i}].applications[{j}].arguments[{k}].expression")
            strict_object(application["callee_resolution"], frozenset({"kind", "expression", "references", "context_obligation", "occurrence", "feature"}), f"$.hosts[{i}].applications[{j}].callee_resolution")
        for j, obligation in enumerate(table(item["obligations"], f"$.hosts[{i}].obligations", frozenset({"id", "node", "kind", "detail"}))):
            node(obligation["node"], f"$.hosts[{i}].obligations[{j}].node")
            if not isinstance(obligation["id"], str) or len(obligation["id"]) != 64:
                raise ValueError(f"$.hosts[{i}].obligations[{j}].id: full ID required")
    return root
