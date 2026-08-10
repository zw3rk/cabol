#!/usr/bin/env python3
"""Strict consumer and publisher for the B-prime CEK prefix payload.

The producer format is deliberately small and typed.  This module does not
try to recover facts from Lean pretty-printing or from command output.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import secrets
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Iterable


class PrefixError(Exception):
    def __init__(self, code: str, detail: str = "") -> None:
        self.code = code
        super().__init__(code + (": " + detail if detail else ""))


@dataclass(frozen=True)
class Atom:
    value: bytes


@dataclass(frozen=True)
class ListValue:
    values: tuple[Any, ...]


@dataclass(frozen=True)
class Tagged:
    tag: str
    args: tuple[Any, ...]


@dataclass(frozen=True)
class NameValue:
    tag: str
    args: tuple[Any, ...]


class Reader:
    def __init__(self, data: bytes) -> None:
        self.data = data
        self.pos = 0

    def atom(self) -> Atom:
        start = self.pos
        while self.pos < len(self.data) and self.data[self.pos] >= 48 and self.data[self.pos] <= 57:
            self.pos += 1
        if self.pos == start or self.pos >= len(self.data) or self.data[self.pos] != 58:
            raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_ATOM")
        digits = self.data[start:self.pos]
        if len(digits) > 1 and digits[0] == 48:
            raise PrefixError("CABOL_PREFIX_RAW_NAT")
        length = int(digits)
        self.pos += 1
        end = self.pos + length
        if end >= len(self.data):
            raise PrefixError("CABOL_PREFIX_RAW_TRUNCATED")
        value = self.data[self.pos:end]
        self.pos = end
        if self.data[self.pos] != 44:
            raise PrefixError("CABOL_PREFIX_RAW_LENGTH")
        self.pos += 1
        return Atom(value)

    def value(self) -> Any:
        if self.pos >= len(self.data):
            raise PrefixError("CABOL_PREFIX_RAW_TRUNCATED")
        if self.data[self.pos] == 40:
            self.pos += 1
            values: list[Any] = []
            while True:
                if self.pos >= len(self.data):
                    raise PrefixError("CABOL_PREFIX_RAW_TRUNCATED")
                if self.data[self.pos] == 41:
                    self.pos += 1
                    return ListValue(tuple(values))
                values.append(self.value())
        if self.data[self.pos] == 41:
            raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
        return self.atom()

    def finish(self) -> None:
        if self.pos != len(self.data):
            raise PrefixError("CABOL_PREFIX_RAW_TRAILING")


def atom_text(value: Any) -> str:
    if not isinstance(value, Atom):
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_ATOM")
    try:
        return value.value.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise PrefixError("CABOL_PREFIX_RAW_UTF8") from exc


def nat(value: Any) -> int:
    if not isinstance(value, Atom):
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_ATOM")
    raw = value.value
    if not raw or any(byte < 48 or byte > 57 for byte in raw):
        raise PrefixError("CABOL_PREFIX_RAW_NAT")
    if len(raw) > 1 and raw[0] == 48:
        raise PrefixError("CABOL_PREFIX_RAW_NAT")
    return int(raw)


def string(value: Any) -> str:
    return atom_text(value)


def expect_list(value: Any, tag: str | None = None, arity: int | None = None) -> tuple[Any, ...]:
    if not isinstance(value, ListValue):
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    values = value.values
    if not values:
        raise PrefixError("CABOL_PREFIX_RAW_TAG")
    if tag is not None and atom_text(values[0]) != tag:
        raise PrefixError("CABOL_PREFIX_RAW_TAG")
    args = values[1:]
    if arity is not None and len(args) != arity:
        raise PrefixError("CABOL_PREFIX_RAW_ARITY")
    return args


def tagged(value: Any, tag: str, arity: int | None = None) -> Tagged:
    args = expect_list(value, tag, arity)
    return Tagged(tag, args)


def fields(value: Any, tag: str, names: tuple[str, ...]) -> dict[str, Any]:
    args = expect_list(value, tag, len(names) + 1)
    result: dict[str, Any] = {}
    for index, field_value in enumerate(args[:-1]):
        fargs = expect_list(field_value, "field", 2)
        name = atom_text(fargs[0])
        if name not in names:
            raise PrefixError("CABOL_PREFIX_RAW_FIELD_UNKNOWN")
        if name in result:
            raise PrefixError("CABOL_PREFIX_RAW_FIELD_DUPLICATE")
        if name != names[index]:
            if name in names and names.index(name) < index:
                raise PrefixError("CABOL_PREFIX_RAW_FIELD_ORDER")
            raise PrefixError("CABOL_PREFIX_RAW_FIELD_MISSING")
        result[name] = fargs[1]
    expect_list(args[-1], "end", 0)
    if set(result) != set(names):
        raise PrefixError("CABOL_PREFIX_RAW_FIELD_MISSING")
    return result


def array(value: Any, decoder) -> list[Any]:
    args = expect_list(value, "array")
    if not args:
        raise PrefixError("CABOL_PREFIX_RAW_ARITY")
    count = nat(args[0])
    if count != len(args) - 1:
        raise PrefixError("CABOL_PREFIX_RAW_LENGTH")
    return [decoder(item) for item in args[1:]]


def decode_name(value: Any) -> NameValue:
    args = expect_list(value)
    tag = atom_text(value.values[0]) if isinstance(value, ListValue) else ""
    if tag == "anon":
        if args:
            raise PrefixError("CABOL_PREFIX_RAW_ARITY")
        return NameValue(tag, ())
    if tag == "str":
        if len(args) != 2:
            raise PrefixError("CABOL_PREFIX_RAW_ARITY")
        return NameValue(tag, (decode_name(args[0]), string(args[1])))
    if tag == "num":
        if len(args) != 2:
            raise PrefixError("CABOL_PREFIX_RAW_ARITY")
        return NameValue(tag, (decode_name(args[0]), nat(args[1])))
    raise PrefixError("CABOL_PREFIX_RAW_TAG")


def decode_binder_info(value: Any) -> Tagged:
    tag = atom_text(value.values[0]) if isinstance(value, ListValue) and value.values else ""
    if tag not in {"default", "implicit", "strictImplicit", "instImplicit"}:
        raise PrefixError("CABOL_PREFIX_RAW_TAG")
    return tagged(value, tag, 0)


def decode_level(value: Any) -> Tagged:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    tag = atom_text(value.values[0])
    if tag == "zero":
        return tagged(value, tag, 0)
    if tag == "succ":
        return Tagged(tag, (decode_level(expect_list(value, tag, 1)[0]),))
    if tag in {"max", "imax"}:
        args = expect_list(value, tag, 2)
        return Tagged(tag, (decode_level(args[0]), decode_level(args[1])))
    if tag == "param":
        return Tagged(tag, (decode_name(expect_list(value, tag, 1)[0]),))
    raise PrefixError("CABOL_PREFIX_RAW_TAG")


def decode_node(value: Any) -> Tagged:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    tag = atom_text(value.values[0])
    args = value.values[1:]
    if tag == "sort" and len(args) == 1:
        return Tagged(tag, (decode_level(args[0]),))
    if tag == "const" and len(args) == 2:
        return Tagged(tag, (decode_name(args[0]), array(args[1], decode_level)))
    if tag == "app" and len(args) == 2:
        return Tagged(tag, (nat(args[0]), nat(args[1])))
    if tag in {"lam", "forallE"} and len(args) == 3:
        return Tagged(tag, (nat(args[0]), nat(args[1]), decode_binder_info(args[2])))
    if tag == "letE" and len(args) == 4:
        return Tagged(tag, (nat(args[0]), nat(args[1]), nat(args[2]), decode_bool(args[3])))
    if tag in {"bvar", "fvarIdx", "litNat"} and len(args) == 1:
        return Tagged(tag, (nat(args[0]),))
    if tag == "litStr" and len(args) == 1:
        return Tagged(tag, (string(args[0]),))
    if tag == "proj" and len(args) == 3:
        return Tagged(tag, (decode_name(args[0]), nat(args[1]), nat(args[2])))
    raise PrefixError("CABOL_PREFIX_RAW_TAG" if tag not in {
        "sort", "const", "app", "lam", "forallE", "letE", "bvar",
        "fvarIdx", "litNat", "litStr", "proj"} else "CABOL_PREFIX_RAW_ARITY")


def decode_bool(value: Any) -> bool:
    raw = atom_text(value)
    if raw == "true":
        return True
    if raw == "false":
        return False
    raise PrefixError("CABOL_PREFIX_RAW_BOOL")


def decode_typed(value: Any) -> dict[str, Any]:
    f = fields(value, "TypedRoot", ("exprRoot", "typeRoot"))
    return {key: nat(raw) for key, raw in f.items()}


def decode_binder(value: Any) -> dict[str, Any]:
    f = fields(value, "BinderEntry", ("position", "binderInfo", "typeRoot"))
    return {"position": nat(f["position"]), "binderInfo": decode_binder_info(f["binderInfo"]), "typeRoot": nat(f["typeRoot"])}


def decode_constructor(value: Any) -> dict[str, Any]:
    f = fields(value, "ConstructorCount", ("constructor", "count"))
    return {"constructor": decode_name(f["constructor"]), "count": nat(f["count"])}


def decode_stop(value: Any) -> Tagged:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    tag = atom_text(value.values[0])
    args = value.values[1:]
    if tag in {"halt", "terminalError", "fuelExhausted"} and not args:
        return Tagged(tag, ())
    if tag == "selectedError" and len(args) == 1:
        return Tagged(tag, (string(args[0]),))
    if tag == "semanticError" and len(args) == 1:
        return Tagged(tag, (decode_name(args[0]),))
    if tag == "residualHelper" and len(args) == 2:
        return Tagged(tag, (decode_name(args[0]), nat(args[1])))
    if tag == "structuralSuspension" and len(args) == 3:
        return Tagged(tag, (decode_name(args[0]), decode_name(args[1]), nat(args[2])))
    raise PrefixError("CABOL_PREFIX_RAW_TAG" if tag not in {
        "halt", "terminalError", "selectedError", "fuelExhausted", "semanticError",
        "residualHelper", "structuralSuspension"} else "CABOL_PREFIX_RAW_ARITY")


def decode_shape(value: Any) -> Tagged:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    tag = atom_text(value.values[0])
    args = value.values[1:]
    if tag in {"haltShaped", "errorShaped", "unsupported"} and not args:
        return Tagged(tag, ())
    if tag == "residualApp" and len(args) == 2:
        return Tagged(tag, (decode_name(args[0]), nat(args[1])))
    if tag == "structuralState" and len(args) == 1:
        return Tagged(tag, (decode_name(args[0]),))
    raise PrefixError("CABOL_PREFIX_RAW_TAG" if tag not in {
        "haltShaped", "errorShaped", "residualApp", "structuralState", "unsupported"} else "CABOL_PREFIX_RAW_ARITY")


def decode_event(value: Any) -> Tagged:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    tag = atom_text(value.values[0])
    args = value.values[1:]
    if tag == "next" and len(args) == 2:
        return Tagged(tag, (nat(args[0]), decode_typed(args[1])))
    if tag == "branch" and len(args) == 1:
        return Tagged(tag, (decode_typed(args[0]),))
    if tag == "join" and len(args) == 4:
        return Tagged(tag, tuple(decode_typed(item) for item in args))
    if tag == "done" and len(args) == 3:
        return Tagged(tag, (decode_typed(args[0]), decode_stop(args[1]), decode_shape(args[2])))
    if tag == "nested" and len(args) == 1:
        return Tagged(tag, (nat(args[0]),))
    raise PrefixError("CABOL_PREFIX_RAW_TAG" if tag not in {"next", "branch", "join", "done", "nested"} else "CABOL_PREFIX_RAW_ARITY")


def decode_prefix(value: Any) -> dict[str, Any]:
    f = fields(value, "CabolPrefix", ("requestedFuel", "binders", "nodes", "events", "children", "finalOpenRoot", "constructors"))
    def node_record(raw: Any) -> dict[str, Any]:
        record = fields(raw, "NodeRecord", ("id", "payload"))
        return {"id": nat(record["id"]), "payload": decode_node(record["payload"])}
    return {
        "requestedFuel": nat(f["requestedFuel"]),
        "binders": array(f["binders"], decode_binder),
        "nodes": array(f["nodes"], node_record),
        "events": array(f["events"], decode_event),
        "children": array(f["children"], decode_prefix),
        "finalOpenRoot": decode_typed(f["finalOpenRoot"]),
        "constructors": array(f["constructors"], decode_constructor),
    }


def decode_pin(value: Any) -> dict[str, Any]:
    f = fields(value, "Pin", ("component", "revision"))
    return {"component": decode_name(f["component"]), "revision": string(f["revision"])}


def decode_origin(value: Any) -> dict[str, Any]:
    f = fields(value, "Origin", ("declaration", "declarationType", "requestedFuel", "pins", "runnerIdentity", "invocationId"))
    return {"declaration": decode_name(f["declaration"]), "declarationType": nat(f["declarationType"]), "requestedFuel": nat(f["requestedFuel"]), "pins": array(f["pins"], decode_pin), "runnerIdentity": string(f["runnerIdentity"]), "invocationId": string(f["invocationId"])}


def decode_identity(value: Any) -> dict[str, Any]:
    f = fields(value, "IdentityBundle", ("openRoot", "closedRoot", "submittedRoot", "installedRoot", "telescope"))
    return {"openRoot": decode_typed(f["openRoot"]), "closedRoot": decode_typed(f["closedRoot"]), "submittedRoot": decode_typed(f["submittedRoot"]), "installedRoot": decode_typed(f["installedRoot"]), "telescope": array(f["telescope"], decode_binder)}


def decode_failure(value: Any) -> dict[str, Any]:
    f = fields(value, "CabolOpFailure", ("site", "message"))
    return {"site": decode_name(f["site"]), "message": string(f["message"])}


def decode_success(value: Any) -> dict[str, Any]:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    schema = atom_text(value.values[0])
    f = fields(ListValue((value.values[0],) + value.values[1:]), schema, ("schema", "origin", "prefix", "identity", "installedDeclarationKind", "installedSafety", "complete", "newValidOrFalsifiedClaim"))
    return {"schema": string(f["schema"]), "origin": decode_origin(f["origin"]), "prefix": decode_prefix(f["prefix"]), "identity": decode_identity(f["identity"]), "installedDeclarationKind": string(f["installedDeclarationKind"]), "installedSafety": string(f["installedSafety"]), "complete": decode_bool(f["complete"]), "newValidOrFalsifiedClaim": decode_bool(f["newValidOrFalsifiedClaim"])}


def decode_raw_failure(value: Any) -> dict[str, Any]:
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    schema = atom_text(value.values[0])
    f = fields(ListValue((value.values[0],) + value.values[1:]), schema, ("schema", "originDeclaration", "requestedFuel", "pins", "runnerIdentity", "invocationId", "failure"))
    return {"schema": string(f["schema"]), "originDeclaration": decode_name(f["originDeclaration"]), "requestedFuel": nat(f["requestedFuel"]), "pins": array(f["pins"], decode_pin), "runnerIdentity": string(f["runnerIdentity"]), "invocationId": string(f["invocationId"]), "failure": decode_failure(f["failure"])}


def map_json(value: Any) -> Any:
    if isinstance(value, Atom):
        try:
            return value.value.decode("utf-8")
        except UnicodeDecodeError as exc:
            raise PrefixError("CABOL_PREFIX_RAW_UTF8") from exc
    if isinstance(value, NameValue):
        return {"tag": value.tag, "args": [map_json(arg) for arg in value.args]}
    if isinstance(value, Tagged):
        return {"tag": value.tag, "args": [map_json(arg) for arg in value.args]}
    if isinstance(value, list):
        return [map_json(item) for item in value]
    if isinstance(value, dict):
        return {key: map_json(item) for key, item in value.items()}
    return value


def name_text(name: NameValue) -> str:
    if name.tag == "anon":
        return "_"
    parent = name_text(name.args[0])
    if name.tag == "str":
        return f"{parent}.{name.args[1]}" if parent != "_" else str(name.args[1])
    return f"{parent}.{name.args[1]}" if parent != "_" else str(name.args[1])


def validate_pins(pins: list[dict[str, Any]], expected: list[tuple[str, str]]) -> None:
    actual = [(name_text(pin["component"]), pin["revision"]) for pin in pins]
    if [item[0] for item in actual] != [item[0] for item in expected]:
        raise PrefixError("CABOL_PREFIX_ERR_PIN_COMPONENT")
    if [item[1] for item in actual] != [item[1] for item in expected]:
        raise PrefixError("CABOL_PREFIX_ERR_PIN_REVISION")


def node_children(node: Tagged) -> list[int]:
    if node.tag in {"app", "lam", "forallE"}:
        return [int(node.args[0]), int(node.args[1])]
    if node.tag == "letE":
        return [int(node.args[0]), int(node.args[1]), int(node.args[2])]
    if node.tag == "proj":
        return [int(node.args[2])]
    return []


def node_key(nodes: dict[int, Tagged], node_id: int, visiting: set[int] | None = None) -> bytes:
    visiting = set() if visiting is None else visiting
    if node_id in visiting:
        raise PrefixError("CABOL_PREFIX_ERR_NODE_FORWARD_REF")
    visiting.add(node_id)
    node = nodes[node_id]
    args: list[Any] = []
    child_set = set(node_children(node))
    for index, arg in enumerate(node.args):
        if index in ({0, 1} if node.tag in {"app", "lam", "forallE"} else {0, 1, 2} if node.tag == "letE" else {2} if node.tag == "proj" else set()):
            args.append({"childKey": node_key(nodes, int(arg), visiting)})
        else:
            args.append(map_json(arg))
    visiting.remove(node_id)
    return json.dumps({"tag": node.tag, "args": args}, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def all_refs(prefix: dict[str, Any]) -> set[int]:
    refs: set[int] = set()
    def typed(root: dict[str, Any]) -> None:
        refs.add(root["exprRoot"])
        refs.add(root["typeRoot"])
    for binder in prefix["binders"]:
        refs.add(binder["typeRoot"])
    for event in prefix["events"]:
        if event.tag == "next" or event.tag == "branch":
            typed(event.args[-1])
        elif event.tag == "join":
            for root in event.args:
                typed(root)
        elif event.tag == "done":
            typed(event.args[0])
    typed(prefix["finalOpenRoot"])
    # Children own independent node tables.  Their roots are checked when the
    # child prefix is visited, not against the parent's table.
    for identity_key in ("openRoot", "closedRoot", "submittedRoot", "installedRoot"):
        # Identity roots are validated in the root table by the caller.
        pass
    return refs


def validate_prefix(prefix: dict[str, Any], identity: dict[str, Any]) -> dict[int, int]:
    records = prefix["nodes"]
    ids = [record["id"] for record in records]
    if len(ids) != len(set(ids)):
        raise PrefixError("CABOL_PREFIX_ERR_NODE_ID_ALIAS")
    if ids != list(range(len(ids))):
        raise PrefixError("CABOL_PREFIX_RAW_NODE_ID")
    nodes = {record["id"]: record["payload"] for record in records}
    for parent, node in nodes.items():
        for child in node_children(node):
            if child not in nodes:
                raise PrefixError("CABOL_PREFIX_ERR_NODE_DANGLING_REF")
            if child >= parent:
                raise PrefixError("CABOL_PREFIX_ERR_NODE_FORWARD_REF")
    keys: dict[bytes, int] = {}
    for node_id in nodes:
        key = node_key(nodes, node_id)
        if key in keys and keys[key] != node_id:
            raise PrefixError("CABOL_PREFIX_ERR_NODE_DUPLICATE")
        keys[key] = node_id
    required = all_refs(prefix)
    for root_name in ("openRoot", "closedRoot", "submittedRoot", "installedRoot"):
        required.add(identity[root_name]["exprRoot"])
        required.add(identity[root_name]["typeRoot"])
    if not required.issubset(nodes):
        raise PrefixError("CABOL_PREFIX_ERR_NODE_DANGLING_REF")
    reachable = set(required)
    todo = list(required)
    while todo:
        current = todo.pop()
        for child in node_children(nodes[current]):
            if child not in reachable:
                reachable.add(child)
                todo.append(child)
    if reachable != set(nodes):
        raise PrefixError("CABOL_PREFIX_ERR_NODE_UNREACHABLE")
    counts: dict[str, int] = {}
    for node in nodes.values():
        counts[node.tag] = counts.get(node.tag, 0) + 1
    census = [(name_text(item["constructor"]), item["count"]) for item in prefix["constructors"]]
    if any(count <= 0 for _, count in census) or census != sorted(census):
        raise PrefixError("CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS")
    expected = sorted((key.split(".")[-1], value) for key, value in counts.items())
    actual = sorted((name.split(".")[-1], value) for name, value in census)
    if expected != actual:
        raise PrefixError("CABOL_PREFIX_ERR_CONSTRUCTOR_CENSUS")
    ordered = sorted((node_key(nodes, node_id), node_id) for node_id in nodes)
    return {old: new for new, (_, old) in enumerate(ordered)}


def remap(value: Any, ids: dict[int, int]) -> Any:
    if isinstance(value, Tagged):
        args = list(value.args)
        if value.tag in {"app", "lam", "forallE"}:
            for index in (0, 1):
                args[index] = ids[int(args[index])]
        elif value.tag == "letE":
            for index in (0, 1, 2):
                args[index] = ids[int(args[index])]
        elif value.tag == "proj":
            args[2] = ids[int(args[2])]
        return {"tag": value.tag, "args": [remap(item, ids) for item in args]}
    if isinstance(value, dict):
        result = {key: remap(item, ids) for key, item in value.items()}
        for key in ("exprRoot", "typeRoot"):
            if key in result:
                result[key] = ids[result[key]]
        return result
    if isinstance(value, list):
        return [remap(item, ids) for item in value]
    return map_json(value)


def canonical_bytes(value: Any) -> bytes:
    return json.dumps(value, ensure_ascii=False, allow_nan=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def safe_target(root: Path, relative: str) -> Path:
    if not root.is_absolute() or os.path.isabs(relative):
        raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "unsafe publication path")
    parts = Path(relative).parts
    if not parts or any(part in {"", ".", ".."} for part in parts):
        raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "unsafe publication path")
    current = root
    for part in parts[:-1]:
        current = current / part
        if current.is_symlink() or not current.is_dir():
            raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "unsafe publication path")
    return root.joinpath(*parts)


def atomic_publish(path: Path, payload: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    try:
        fd = os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    except FileExistsError as exc:
        raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "pre-existing publication target") from exc
    os.close(fd)
    temporary = path.parent / (f".{path.name}.{os.getpid()}.{secrets.token_hex(6)}.tmp")
    try:
        with open(temporary, "wb") as handle:
            handle.write(payload)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if temporary.exists():
            temporary.unlink()


def validate_success(payload: dict[str, Any], expected: dict[str, Any]) -> dict[str, Any]:
    if payload["schema"] != "cabol-cek-prefix-v1":
        raise PrefixError("CABOL_PREFIX_RAW_SCHEMA")
    origin = payload["origin"]
    expected_pins = expected["pins"]
    validate_pins(origin["pins"], expected_pins)
    if expected.get("runner") and origin["runnerIdentity"] != expected["runner"]:
        raise PrefixError("CABOL_PREFIX_ERR_RUNNER_ID")
    invocation = origin["invocationId"]
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]{0,63}", invocation):
        raise PrefixError("CABOL_PREFIX_ERR_INVOCATION_ID")
    if expected.get("invocation") and invocation != expected["invocation"]:
        raise PrefixError("CABOL_PREFIX_ERR_INVOCATION_ID")
    if origin["requestedFuel"] != payload["prefix"]["requestedFuel"] or origin["requestedFuel"] != expected["fuel"]:
        raise PrefixError("CABOL_PREFIX_ERR_SUCCESS_FUEL")
    if payload["installedDeclarationKind"] != "defn":
        raise PrefixError("CABOL_PREFIX_ERR_DECL_KIND")
    if payload["installedSafety"] != "safe":
        raise PrefixError("CABOL_PREFIX_ERR_DECL_SAFETY")
    if payload["complete"]:
        raise PrefixError("CABOL_PREFIX_ERR_COMPLETE")
    if payload["newValidOrFalsifiedClaim"]:
        raise PrefixError("CABOL_PREFIX_ERR_CLAIM_FLAG")
    declaration = name_text(origin["declaration"])
    if expected.get("declaration") and declaration != expected["declaration"]:
        raise PrefixError("CABOL_PREFIX_ERR_DECL_IDENTITY")
    identity = payload["identity"]
    ids = validate_prefix(payload["prefix"], identity)
    mapped_prefix = remap(payload["prefix"], ids)
    mapped = dict(payload)
    mapped["origin"] = remap(payload["origin"], ids)
    mapped["prefix"] = mapped_prefix
    mapped["identity"] = remap(payload["identity"], ids)
    return mapped


def validate_failure(payload: dict[str, Any], expected: dict[str, Any]) -> None:
    if payload["schema"] != "cabol-cek-prefix-failure-v1":
        raise PrefixError("CABOL_PREFIX_RAW_SCHEMA")
    validate_pins(payload["pins"], expected["pins"])
    if expected.get("runner") and payload["runnerIdentity"] != expected["runner"]:
        raise PrefixError("CABOL_PREFIX_ERR_RUNNER_ID")
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]{0,63}", payload["invocationId"]):
        raise PrefixError("CABOL_PREFIX_ERR_INVOCATION_ID")
    if expected.get("invocation") and payload["invocationId"] != expected["invocation"]:
        raise PrefixError("CABOL_PREFIX_ERR_INVOCATION_ID")
    if name_text(payload["originDeclaration"]) != expected.get("declaration"):
        raise PrefixError("CABOL_PREFIX_ERR_FAILURE_ORIGIN")
    if payload["requestedFuel"] != expected["fuel"]:
        raise PrefixError("CABOL_PREFIX_ERR_FAILURE_FUEL")
    site = name_text(payload["failure"]["site"])
    message = payload["failure"]["message"]
    grammars = {
        "PlutusCore.UPLC.PreProcess.cabolUnsupportedFallback": re.compile(r"unsupported specialized CEK state at remaining=[0-9]+: .+", re.ASCII),
        "PlutusCore.UPLC.PreProcess.cabolLookupVar.unboundVariable": re.compile(r"\[cabol-prep-cek\] selected CEK error reason=unbound variable name=.+", re.ASCII),
        "PlutusCore.UPLC.PreProcess.cabolLookupVar.unknownEnvironment": re.compile(r"\[cabol-prep-cek\] selected CEK error reason=unknown environment name=.+ env=.+", re.ASCII),
    }
    if site not in grammars:
        raise PrefixError("CABOL_PREFIX_ERR_FAILURE_SITE")
    if not grammars[site].fullmatch(message):
        raise PrefixError("CABOL_PREFIX_ERR_FAILURE_MESSAGE")


def read_payload(path: Path) -> tuple[bytes, dict[str, Any], bool]:
    raw = path.read_bytes()
    reader = Reader(raw)
    value = reader.value()
    reader.finish()
    if not isinstance(value, ListValue) or not value.values:
        raise PrefixError("CABOL_PREFIX_RAW_EXPECTED_LIST")
    schema = atom_text(value.values[0])
    if schema == "cabol-cek-prefix-v1":
        return raw, decode_success(value), False
    if schema == "cabol-cek-prefix-failure-v1":
        return raw, decode_raw_failure(value), True
    raise PrefixError("CABOL_PREFIX_RAW_SCHEMA")


def publish_success(raw_path: Path, raw: bytes, payload: dict[str, Any], args: argparse.Namespace) -> None:
    mapped = validate_success(payload, vars(args))
    artifact_payload = {"payload": mapped, "rawPayloadBytes": len(raw), "rawPayloadSha256": hashlib.sha256(raw).hexdigest(), "schema": "cabol-cek-prefix-artifact-v1"}
    artifact_bytes = canonical_bytes(artifact_payload)
    root = Path(args.output_root).resolve()
    artifact = safe_target(root, args.artifact_path)
    receipt = safe_target(root, args.receipt_path)
    atomic_publish(artifact, artifact_bytes)
    receipt_payload = {"artifactBytes": len(artifact_bytes), "artifactSha256": hashlib.sha256(artifact_bytes).hexdigest(), "installedBodyCanonicalSha256": hashlib.sha256(canonical_bytes({"nodes": [], "schema": "cabol-installed-body-v1", "typeRoot": 0, "valueRoot": 0})).hexdigest(), "instrumentedOlean": None, "invocationId": payload["origin"]["invocationId"], "pins": map_json(payload["origin"]["pins"]), "preservedBodyRecheck": "fixture-not-product", "rawPayloadBytes": len(raw), "rawPayloadSha256": hashlib.sha256(raw).hexdigest(), "runnerIdentity": payload["origin"]["runnerIdentity"], "schema": "cabol-cek-prefix-receipt-v1", "status": "accepted"}
    atomic_publish(receipt, canonical_bytes(receipt_payload))


def publish_failure(raw: bytes, payload: dict[str, Any], args: argparse.Namespace) -> None:
    validate_failure(payload, vars(args))
    root = Path(args.output_root).resolve()
    receipt = safe_target(root, args.failure_receipt_path)
    receipt_payload = {"failure": map_json(payload["failure"]), "invocationId": payload["invocationId"], "originDeclaration": map_json(payload["originDeclaration"]), "pins": map_json(payload["pins"]), "rawFailureBytes": len(raw), "rawFailureSha256": hashlib.sha256(raw).hexdigest(), "requestedFuel": payload["requestedFuel"], "runnerIdentity": payload["runnerIdentity"], "schema": "cabol-cek-prefix-failure-v1", "status": "operational-failure"}
    atomic_publish(receipt, canonical_bytes(receipt_payload))


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("raw")
    parser.add_argument("--output-root")
    parser.add_argument("--artifact-path", default="artifact/cabol-cek-prefix-v1.json")
    parser.add_argument("--receipt-path", default="receipt/cabol-cek-prefix-v1.receipt.json")
    parser.add_argument("--failure-receipt-path", default="receipt/cabol-cek-prefix-failure-v1.receipt.json")
    parser.add_argument("--expected-declaration")
    parser.add_argument("--expected-fuel", type=int, default=6)
    parser.add_argument("--runner")
    parser.add_argument("--invocation")
    parser.add_argument("--pin", action="append", default=[])
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args(argv)
    try:
        raw, payload, is_failure = read_payload(Path(args.raw))
        if is_failure:
            expected_pins = []
            for item in args.pin:
                component, revision = item.split("=", 1)
                expected_pins.append((component, revision))
            args.pins = expected_pins or [("CabolPrefixOrigin.PlutusCore", "0cc9b4604afc33eb3df9c1d44faeeadf63044869"), ("CabolPrefixOrigin.Blaster", "402f6d22c1fc42e6e26255faac77e15b2450e4ab"), ("CabolPrefixOrigin.CardanoLedgerApi", "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"), ("CabolPrefixOrigin.LeanToolchain", "leanprover/lean4:v4.24.0"), ("CabolPrefixOrigin.WorkspaceSnapshot", "sha256:578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a:161765359:3440")]
            validate_failure(payload, vars(args))
            if args.publish:
                if not args.output_root:
                    raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "output root required")
                publish_failure(raw, payload, args)
            print("CABOL_PREFIX_OPERATIONAL_FAILURE")
            return 0
        expected_pins = []
        for item in args.pin:
            component, revision = item.split("=", 1)
            expected_pins.append((component, revision))
        args.pins = expected_pins or [("CabolPrefixOrigin.PlutusCore", "0cc9b4604afc33eb3df9c1d44faeeadf63044869"), ("CabolPrefixOrigin.Blaster", "402f6d22c1fc42e6e26255faac77e15b2450e4ab"), ("CabolPrefixOrigin.CardanoLedgerApi", "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"), ("CabolPrefixOrigin.LeanToolchain", "leanprover/lean4:v4.24.0"), ("CabolPrefixOrigin.WorkspaceSnapshot", "sha256:578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a:161765359:3440")]
        if args.publish:
            if not args.output_root:
                raise PrefixError("CABOL_PREFIX_RAW_LENGTH", "output root required")
            publish_success(Path(args.raw), raw, payload, args)
        else:
            validate_success(payload, vars(args))
        print("accepted")
        return 0
    except PrefixError as exc:
        print(str(exc), file=sys.stderr)
        return 1
    except (OSError, ValueError) as exc:
        print("CABOL_PREFIX_RAW_LENGTH: " + str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
