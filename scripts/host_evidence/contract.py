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


def strict_bundle(value: Any) -> dict[str, Any]:
    root = strict_object(value, frozenset({"schema", "hosts"}), "$")
    if root.get("schema") != "host-evidence-bundle-v1":
        raise ValueError("$.schema: unsupported schema")
    if not isinstance(root["hosts"], list):
        raise ValueError("$.hosts: list required")
    seen: set[str] = set()
    for i, host in enumerate(root["hosts"]):
        item = strict_object(host, frozenset({"schema", "source", "host_id",
                                               "nodes", "pattern_occurrences",
                                               "declarations", "applications",
                                               "obligations"}), f"$.hosts[{i}]")
        hid = item.get("host_id")
        if not isinstance(hid, str) or hid in seen:
            raise ValueError(f"$.hosts[{i}].host_id: duplicate or invalid id")
        seen.add(hid)
        for name in ("nodes", "pattern_occurrences", "declarations",
                     "applications", "obligations"):
            if not isinstance(item[name], list):
                raise ValueError(f"$.hosts[{i}].{name}: list required")
    return root
