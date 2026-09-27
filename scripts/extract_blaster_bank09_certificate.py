#!/usr/bin/env python3
"""Extract a bounded, untrusted structural decision-DAG certificate."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import tempfile
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
COMMITTED_ROOT_SCHEMA_VERSION = 2
TRACE_KIND = "bank09-normalized-residual-trace"
FIXTURE_ID = "bank-09-synthetic-dag"
SCOPE_ID = "bank09-representative-3x2-observation-congruence"
CONTRACT_PATH = "test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol"
PINNED_FIXTURE_PATH = "test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean"
CHECKER_SOURCE_PATH = "test/blaster_bank09_deep_pin/DecisionDagCore.lean"
COMMITTED_ROOT_PATH = "test/blaster_bank09_deep_pin/DecisionDagCommittedRoot.json"
MAX_RAW_TRACE_BYTES = 4 * 1024 * 1024
MAX_RAW_NODE_RECORDS = 2048
MAX_UNIQUE_NODES = 512
MAX_UNIQUE_BINDINGS = 128
OBSERVATIONS = (
    "bankInputs", "bankOutputs", "accountInputs", "accountOutputs",
    "accountInputTokens", "accountOutputTokens", "accountInputBalance",
    "accountOutputBalance", "attackerPayments",
)
OBSERVATION_TYPES = {
    "bankInputs": "integer", "bankOutputs": "integer",
    "accountInputs": "integer", "accountOutputs": "integer",
    "accountInputTokens": "integer", "accountOutputTokens": "integer",
    "accountInputBalance": "option-integer", "accountOutputBalance": "option-integer",
    "attackerPayments": "integer",
}
SEMANTIC_BOUNDARY = {
    "kind": "bank09-observation-congruence",
    "observations": list(OBSERVATIONS),
    "arrangement": {
        "inputs": ["bank", "bank", "account"],
        "outputs": ["bank-and-attacker-payment", "account"],
    },
    "connectionStatus": "untrusted-extractor-only",
}
OP_TYPES = {
    "int-add": ("integer", ("integer", "integer")),
    "int-sub": ("integer", ("integer", "integer")),
    "bool-and": ("boolean", ("boolean", "boolean")),
    "bool-or": ("boolean", ("boolean", "boolean")),
    "int-eq": ("boolean", ("integer", "integer")),
    "int-lt": ("boolean", ("integer", "integer")),
    "option-int-eq": ("boolean", ("option-integer", "option-integer")),
}
TERMINAL_VERDICTS = {"accept": "success", "reject": "failure"}


class CertificateError(ValueError):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise CertificateError(message)


def object_value(value: Any, label: str) -> dict[str, Any]:
    require(isinstance(value, dict), f"{label} must be an object")
    return value


def string_value(value: Any, label: str) -> str:
    require(isinstance(value, str) and value != "", f"{label} must be a non-empty string")
    return value


def integer_value(value: Any, label: str) -> int:
    require(isinstance(value, int) and not isinstance(value, bool), f"{label} must be an integer")
    return value


def exact_keys(value: dict[str, Any], expected: set[str], label: str) -> None:
    unknown = sorted(set(value) - expected)
    missing = sorted(expected - set(value))
    require(not unknown, f"{label} has unknown field(s): {', '.join(unknown)}")
    require(not missing, f"{label} is missing field(s): {', '.join(missing)}")


def canonical_json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=True, sort_keys=True, separators=(",", ":"))


def parse_json(raw: bytes, label: str) -> Any:
    def reject_duplicates(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        result: dict[str, Any] = {}
        for key, value in pairs:
            if key in result:
                raise CertificateError(f"duplicate JSON object key: {key}")
            result[key] = value
        return result
    try:
        return json.loads(raw.decode("utf-8"), object_pairs_hook=reject_duplicates)
    except CertificateError:
        raise
    except UnicodeDecodeError as exc:
        raise CertificateError(f"malformed {label} UTF-8") from exc
    except json.JSONDecodeError as exc:
        raise CertificateError(f"malformed {label} JSON: {exc.msg}") from exc
    except RecursionError as exc:
        raise CertificateError(f"malformed {label} JSON nesting") from exc


def repository_file(repo_root: Path, supplied: Any, label: str) -> tuple[str, Path]:
    text = string_value(supplied, label)
    path = Path(text)
    require(not path.is_absolute() and all(part not in {".", ".."} for part in path.parts),
            f"{label} must be repository-relative")
    root = repo_root.resolve()
    resolved = (root / path).resolve()
    try:
        relative = resolved.relative_to(root)
    except ValueError as exc:
        raise CertificateError(f"{label} is outside the repository") from exc
    require(resolved.is_file(), f"missing file for {label}: {text}")
    require(relative.as_posix() == path.as_posix(), f"{label} must use its canonical repository-relative path")
    return text, resolved


def file_sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def option_key(value: Any, label: str) -> str:
    obj = object_value(value, label)
    exact_keys(obj, {"some", "none"}, label)
    require(isinstance(obj["none"], bool), f"{label}.none must be Boolean")
    if obj["none"]:
        require(obj["some"] is None, f"{label}.some must be null when none is true")
        return "none"
    require(isinstance(obj["some"], int) and not isinstance(obj["some"], bool),
            f"{label}.some must be an integer")
    return f"some:{obj['some']}"


def children(node: dict[str, Any]) -> list[str]:
    if node["kind"] == "operation":
        return list(node["args"])
    if node["kind"] == "branch":
        return [node["predicate"], node["then"], node["else"]]
    return []


def validate_provenance(trace: dict[str, Any], trace_path: str, mode: str) -> dict[str, Any]:
    provenance = object_value(trace["provenance"], "provenance")
    exact_keys(provenance, {"kind", "artifactPath", "producer"}, "provenance")
    require(provenance["artifactPath"] == trace_path,
            "provenance artifact path does not match the supplied trace")
    require(not Path(provenance["artifactPath"]).is_absolute(),
            "provenance artifact path must be repository-relative")
    string_value(provenance["producer"], "provenance.producer")
    if mode != "synthetic-test":
        raise CertificateError("genuine normalized CEK residual trace producer/artifact unavailable")
    require(provenance["kind"] == "synthetic-test", "synthetic test mode requires synthetic-test provenance")
    return dict(provenance)


def validate_trace(trace_value: Any, trace_path: str, mode: str) -> tuple[dict[str, Any], dict[str, dict[str, Any]], str]:
    trace = object_value(trace_value, "trace")
    exact_keys(trace, {"schemaVersion", "traceKind", "fixtureId", "scopeId", "provenance",
                       "semanticBoundary", "root", "nodes"}, "trace")
    integer_value(trace["schemaVersion"], "trace.schemaVersion")
    require(trace["schemaVersion"] == SCHEMA_VERSION, "unsupported trace schemaVersion")
    require(trace["traceKind"] == TRACE_KIND, "unknown trace kind")
    require(trace["fixtureId"] == FIXTURE_ID, "fixture ID does not match the pinned fixture")
    require(trace["scopeId"] == SCOPE_ID, "scope mismatch")
    require(object_value(trace["semanticBoundary"], "semanticBoundary") == SEMANTIC_BOUNDARY,
            "semantic/scope boundary mismatch")
    validate_provenance(trace, trace_path, mode)
    root_id = string_value(trace["root"], "trace.root")
    nodes = trace["nodes"]
    require(isinstance(nodes, list), "trace.nodes must be an array")
    require(len(nodes) <= MAX_RAW_NODE_RECORDS,
            "raw trace node-record bound exceeded: more than 2048 node records")
    by_id: dict[str, dict[str, Any]] = {}
    for index, raw_node in enumerate(nodes):
        node = object_value(raw_node, f"trace.nodes[{index}]")
        node_id = string_value(node.get("id"), f"trace.nodes[{index}].id")
        require(node_id not in by_id, f"duplicate node ID: {node_id}")
        string_value(node.get("identity"), f"node {node_id}.identity")
        kind = string_value(node.get("kind"), f"node {node_id}.kind")
        if kind == "observation":
            exact_keys(node, {"id", "identity", "kind", "observation", "observationIndex"}, f"node {node_id}")
            observation = string_value(node["observation"], f"node {node_id}.observation")
            index_value = integer_value(node["observationIndex"], f"node {node_id}.observationIndex")
            require(0 <= index_value < len(OBSERVATIONS) and OBSERVATIONS[index_value] == observation,
                    f"semantic/scope observation identity mismatch at node {node_id}")
        elif kind == "constant":
            exact_keys(node, {"id", "identity", "kind", "type", "value"}, f"node {node_id}")
            require(node["type"] in {"integer", "boolean", "option-integer"},
                    f"unknown constant type: {node['type']}")
            if node["type"] == "integer":
                integer_value(node["value"], f"node {node_id}.value")
            elif node["type"] == "boolean":
                require(isinstance(node["value"], bool), f"node {node_id}.value must be Boolean")
            else:
                option_key(node["value"], f"node {node_id}.value")
        elif kind == "operation":
            exact_keys(node, {"id", "identity", "kind", "operation", "args"}, f"node {node_id}")
            operation = string_value(node["operation"], f"node {node_id}.operation")
            require(operation in OP_TYPES, f"unknown operation: {operation}")
            require(isinstance(node["args"], list), f"node {node_id}.args must be an array")
            require(len(node["args"]) == len(OP_TYPES[operation][1]),
                    f"wrong arity for operation {operation} at node {node_id}")
            for arg_index, child in enumerate(node["args"]):
                string_value(child, f"node {node_id}.args[{arg_index}]")
        elif kind == "branch":
            exact_keys(node, {"id", "identity", "kind", "predicate", "then", "else"}, f"node {node_id}")
            for field in ("predicate", "then", "else"):
                string_value(node[field], f"node {node_id}.{field}")
        elif kind == "terminal":
            exact_keys(node, {"id", "identity", "kind", "meaning", "verdict"}, f"node {node_id}")
            require(node["meaning"] in TERMINAL_VERDICTS, f"unknown terminal meaning at node {node_id}")
            require(node["verdict"] == TERMINAL_VERDICTS[node["meaning"]],
                    f"terminal verdict mapping mismatch at node {node_id}")
        else:
            raise CertificateError(f"unknown node kind at node {node_id}: {kind}")
        by_id[node_id] = node
    require(root_id in by_id, "root ID is dangling")
    return trace, by_id, root_id


def postorder(root_id: str, by_id: dict[str, dict[str, Any]]) -> list[str]:
    order: list[str] = []
    state: dict[str, int] = {}
    stack = [(root_id, False)]
    while stack:
        node_id, expanded = stack.pop()
        require(node_id in by_id, f"dangling child reference: {node_id}")
        status = state.get(node_id, 0)
        if expanded:
            require(status == 1, f"cycle detected at node {node_id}")
            state[node_id] = 2
            order.append(node_id)
        elif status == 2:
            continue
        elif status == 1:
            raise CertificateError(f"cycle detected at node {node_id}")
        else:
            state[node_id] = 1
            stack.append((node_id, True))
            for child in reversed(children(by_id[node_id])):
                stack.append((child, False))
    return order


def structural_entry(node: dict[str, Any], refs: tuple[int, ...]) -> dict[str, Any]:
    kind = node["kind"]
    if kind == "observation":
        return {"kind": kind, "observation": node["observation"], "observationIndex": node["observationIndex"]}
    if kind == "constant":
        if node["type"] == "option-integer":
            value = option_key(node["value"], "constant.value")
        elif node["type"] == "boolean":
            value = "true" if node["value"] else "false"
        else:
            value = str(node["value"])
        return {"kind": kind, "type": node["type"], "value": value}
    if kind == "operation":
        return {"kind": kind, "operation": node["operation"], "args": list(refs)}
    if kind == "branch":
        return {"kind": kind, "predicate": refs[0], "then": refs[1], "else": refs[2]}
    return {"kind": kind, "meaning": node["meaning"], "verdict": node["verdict"]}


class InternTable:
    def __init__(self) -> None:
        self.entries: list[dict[str, Any]] = []
        self.buckets: dict[int, list[int]] = {}

    def intern(self, entry: dict[str, Any]) -> int:
        key = canonical_json(entry)
        bucket_number = 0 if os.environ.get("CABOL_FORCE_HASH_BUCKET") == "1" else hash(key)
        for index in self.buckets.get(bucket_number, []):
            if self.entries[index] == entry:
                return index
        index = len(self.entries)
        self.entries.append(entry)
        self.buckets.setdefault(bucket_number, []).append(index)
        return index


def canonicalize(by_id: dict[str, dict[str, Any]], root_id: str) -> tuple[dict[str, int], list[dict[str, Any]], int, list[str]]:
    observed = {node["observation"] for node in by_id.values() if node["kind"] == "observation"}
    require(observed == set(OBSERVATIONS), "semantic/scope boundary does not retain all nine observations")
    order = postorder(root_id, by_id)
    reachable = set(order)
    require(len(reachable) == len(by_id), "unreachable node in trace")
    heights: dict[str, int] = {}
    for node_id in order:
        kids = children(by_id[node_id])
        heights[node_id] = 0 if not kids else 1 + max(heights[child] for child in kids)
    table = InternTable()
    refs: dict[str, int] = {}
    for height in sorted(set(heights.values())):
        candidates: list[tuple[str, str, dict[str, Any]]] = []
        for node_id in order:
            if heights[node_id] != height:
                continue
            entry = structural_entry(by_id[node_id], tuple(refs[child] for child in children(by_id[node_id])))
            candidates.append((canonical_json(entry), node_id, entry))
        for _, node_id, entry in sorted(candidates):
            ref = table.intern(entry)
            refs[node_id] = ref
            require(by_id[node_id]["identity"] == canonical_json(entry),
                    f"node identity mismatch at node {node_id}")
    require(len(table.entries) <= MAX_UNIQUE_NODES, "node ceiling exceeded: more than 512 unique nodes")
    return refs, table.entries, refs[root_id], order


def type_check(by_id: dict[str, dict[str, Any]], order: list[str]) -> dict[str, str]:
    types: dict[str, str] = {}
    for node_id in order:
        node = by_id[node_id]
        if node["kind"] == "observation":
            types[node_id] = OBSERVATION_TYPES[node["observation"]]
        elif node["kind"] == "constant":
            types[node_id] = node["type"]
        elif node["kind"] == "operation":
            result_type, argument_types = OP_TYPES[node["operation"]]
            actual = tuple(types[child] for child in node["args"])
            require(actual == argument_types, f"type error at node {node_id}")
            types[node_id] = result_type
        elif node["kind"] == "branch":
            require(types[node["predicate"]] == "boolean", f"branch predicate at node {node_id} must be Boolean")
            for edge in ("then", "else"):
                require(by_id[node[edge]]["kind"] in {"branch", "terminal"},
                        f"branch {edge} at node {node_id} must target a branch or terminal")
    return types


def load_commitment(repo_root: Path) -> tuple[dict[str, Any], bytes, Path]:
    relative, path = repository_file(repo_root, COMMITTED_ROOT_PATH, "committed root")
    raw = path.read_bytes()
    value = parse_json(raw, "committed root")
    require(raw == (canonical_json(value) + "\n").encode("utf-8"), "committed root is not canonical JSON")
    root = object_value(value, "committed root")
    exact_keys(root, {"schemaVersion", "fixtureId", "scopeId", "semanticBoundary", "root", "nodes"}, "committed root")
    require(root["schemaVersion"] == COMMITTED_ROOT_SCHEMA_VERSION, "unsupported committed-root schemaVersion")
    require(root["fixtureId"] == FIXTURE_ID, "committed root fixture ID mismatch")
    require(root["scopeId"] == SCOPE_ID, "committed root scope mismatch")
    require(root["semanticBoundary"] == SEMANTIC_BOUNDARY, "committed root semantic boundary mismatch")
    nodes = root["nodes"]
    require(isinstance(nodes, list) and nodes, "committed root nodes must be a non-empty array")
    integer_value(root["root"], "committed root.root")
    require(0 <= root["root"] < len(nodes), "committed root root is out of range")
    structural_heights: list[int] = []
    structural_keys: list[str] = []
    for index, node in enumerate(nodes):
        node = object_value(node, f"committed root.nodes[{index}]")
        kind = string_value(node.get("kind"), f"committed root.nodes[{index}].kind")
        refs: list[int] = []
        if kind == "observation":
            exact_keys(node, {"kind", "observation", "observationIndex"}, f"committed root.nodes[{index}]")
            integer_value(node["observationIndex"], f"committed root.nodes[{index}].observationIndex")
            require(node["observation"] in OBSERVATIONS and OBSERVATIONS[node["observationIndex"]] == node["observation"],
                    f"committed root observation mismatch at node {index}")
        elif kind == "constant":
            exact_keys(node, {"kind", "type", "value"}, f"committed root.nodes[{index}]")
            require(node["type"] in {"integer", "boolean", "option-integer"}, "committed root constant type invalid")
        elif kind == "operation":
            exact_keys(node, {"kind", "operation", "args"}, f"committed root.nodes[{index}]")
            require(node["operation"] in OP_TYPES, f"committed root unknown operation: {node['operation']}")
            refs = node["args"]
            require(isinstance(refs, list) and len(refs) == len(OP_TYPES[node["operation"]][1]),
                    f"committed root operation arity invalid at node {index}")
        elif kind == "branch":
            exact_keys(node, {"kind", "predicate", "then", "else"}, f"committed root.nodes[{index}]")
            refs = [node["predicate"], node["then"], node["else"]]
        elif kind == "terminal":
            exact_keys(node, {"kind", "meaning", "verdict"}, f"committed root.nodes[{index}]")
            require(node["meaning"] in TERMINAL_VERDICTS and node["verdict"] == TERMINAL_VERDICTS[node["meaning"]],
                    f"committed root terminal verdict invalid at node {index}")
        else:
            raise CertificateError(f"committed root unknown node kind: {kind}")
        for ref in refs:
            integer_value(ref, f"committed root.nodes[{index}] child")
            require(0 <= ref < index, f"committed root structural forward reference at node {index}")
        height = 0 if not refs else 1 + max(structural_heights[ref] for ref in refs)
        key = canonical_json(node)
        structural_heights.append(height)
        structural_keys.append(key)
    require(len(structural_keys) == len(set(structural_keys)), "committed root contains duplicate structural nodes")
    seen: set[int] = set()
    stack = [root["root"]]
    while stack:
        index = stack.pop()
        if index in seen:
            continue
        seen.add(index)
        node = nodes[index]
        stack.extend(node.get("args", []))
        stack.extend(node.get(field) for field in ("predicate", "then", "else") if field in node)
    require(len(seen) == len(nodes), "committed root contains extra nodes")
    for index in range(1, len(nodes)):
        require(structural_heights[index] >= structural_heights[index - 1],
                f"committed root noncanonical structural height at node {index}")
        if structural_heights[index] == structural_heights[index - 1]:
            require(structural_keys[index] > structural_keys[index - 1],
                    f"committed root noncanonical structural order at node {index}")
    return root, (canonical_json(root)).encode("utf-8"), path


def certificate(trace: dict[str, Any], by_id: dict[str, dict[str, Any]], root_id: str,
                contract: tuple[str, Path], pinned: tuple[str, Path], trace_file: tuple[str, Path],
                checker: tuple[str, Path], commitment: tuple[dict[str, Any], bytes, Path]) -> dict[str, Any]:
    refs, table, root_ref, order = canonicalize(by_id, root_id)
    require(by_id[root_id]["kind"] == "branch", "root must be a decision branch")
    types = type_check(by_id, order)
    terminal_meanings = {by_id[node_id]["meaning"] for node_id in order if by_id[node_id]["kind"] == "terminal"}
    require(terminal_meanings == {"accept", "reject"}, "terminal meaning boundary is incomplete")
    binding_refs = [ref for observation in OBSERVATIONS for node_id, ref in refs.items()
                    if by_id[node_id]["kind"] == "observation" and by_id[node_id]["observation"] == observation]
    binding_refs += [ref for ref in range(len(table)) if ref not in set(binding_refs)
                     and table[ref]["kind"] in {"constant", "operation"}]
    require(len(binding_refs) == len(set(binding_refs)), "duplicate observation binding")
    require(len(binding_refs) <= MAX_UNIQUE_BINDINGS, "binding ceiling exceeded: more than 128 A-normal bindings")
    binding_ids = {ref: f"b{index}" for index, ref in enumerate(binding_refs)}
    node_ids = {index: f"n{index}" for index in range(len(table))}
    committed, canonical_bytes, committed_path = commitment
    expected = {"schemaVersion": COMMITTED_ROOT_SCHEMA_VERSION, "fixtureId": FIXTURE_ID,
                "scopeId": SCOPE_ID, "semanticBoundary": SEMANTIC_BOUNDARY,
                "root": root_ref, "nodes": table}
    require(committed == expected, "committed root mismatch")
    # DEF-G-11: removed the dead `observations` dict — nothing consumed it
    # (observation values are read directly from table entries below).
    branch_predicates = {entry["predicate"] for entry in table if entry["kind"] == "branch"}
    bindings = []
    for ref in binding_refs:
        entry = table[ref]
        item = {"id": binding_ids[ref], "nodeId": node_ids[ref], "kind": entry["kind"],
                "type": OBSERVATION_TYPES[entry["observation"]] if entry["kind"] == "observation"
                else entry.get("type", types[next(node for node, value in refs.items() if value == ref)]),
                "roles": ["branch-predicate"] if ref in branch_predicates else ["value"]}
        if entry["kind"] == "observation":
            item["observation"] = entry["observation"]
        bindings.append(item)
    outputs = []
    for ref, entry in enumerate(table):
        item = {"id": node_ids[ref], "kind": entry["kind"], "structuralKey": canonical_json(entry)}
        if entry["kind"] == "observation":
            item.update({"observation": entry["observation"], "bindingId": binding_ids[ref]})
        elif entry["kind"] == "constant":
            item.update({"type": entry["type"], "value": entry["value"], "bindingId": binding_ids[ref]})
        elif entry["kind"] == "operation":
            item.update({"operation": entry["operation"], "args": [binding_ids[child] for child in entry["args"]],
                         "bindingId": binding_ids[ref]})
        elif entry["kind"] == "branch":
            item.update({"predicateBindingId": binding_ids[entry["predicate"]],
                         "thenId": node_ids[entry["then"]], "elseId": node_ids[entry["else"]]})
        else:
            item.update({"meaning": entry["meaning"], "verdict": entry["verdict"]})
        outputs.append(item)
    raw_path, raw_file = trace_file
    canonical_root = canonical_bytes.decode("utf-8")
    return {
        "schemaVersion": COMMITTED_ROOT_SCHEMA_VERSION,
        "certificateKind": "bank09-decision-dag",
        "scopeId": SCOPE_ID,
        "semanticBoundary": SEMANTIC_BOUNDARY,
        "provenance": {"kind": trace["provenance"]["kind"], "artifactPath": trace["provenance"]["artifactPath"],
                        "producer": trace["provenance"]["producer"], "classification": "untrusted-extractor-only",
                        "trust": "untrusted-external-provenance", "genuine": False},
        "sourceIdentity": {
            "contract": {"path": contract[0], "sha256": file_sha256(contract[1])},
            "pinnedFixture": {"path": pinned[0], "sha256": file_sha256(pinned[1])},
            "checkerSource": {"path": checker[0], "sha256": file_sha256(checker[1])},
            "committedRoot": {"path": COMMITTED_ROOT_PATH,
                               "sha256": file_sha256(committed_path)},
            "rawTrace": {"path": raw_path, "byteCount": raw_file.stat().st_size, "sha256": file_sha256(raw_file)},
            "canonicalRoot": {"byteCount": len(canonical_bytes), "sha256": hashlib.sha256(canonical_bytes).hexdigest(),
                              "bytes": canonical_root},
        },
        "root": root_ref, "rootId": node_ids[root_ref], "rootRepresentation": canonical_root,
        "committedRoot": committed,
        "bindingCount": len(bindings), "nodeCount": len(outputs), "bindings": bindings, "nodes": outputs,
        "terminalMeaning": {"accept": "the residual decision accepts", "reject": "the residual decision rejects",
                             "root": "the root selects a residual decision terminal"},
    }


def args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo-root", default=None)
    parser.add_argument("--contract", default=CONTRACT_PATH)
    parser.add_argument("--pinned-fixture", default=PINNED_FIXTURE_PATH)
    parser.add_argument("--trace", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--mode", choices=("production", "synthetic-test"), default="production")
    return parser.parse_args(argv)


def run(options: argparse.Namespace) -> None:
    repo_root = Path(options.repo_root).resolve() if options.repo_root else Path(__file__).resolve().parent.parent
    require(repo_root.is_dir(), "repository root is not a directory")
    contract = repository_file(repo_root, options.contract, "contract")
    pinned = repository_file(repo_root, options.pinned_fixture, "pinned fixture")
    trace_file = repository_file(repo_root, options.trace, "trace")
    require(contract[0] == CONTRACT_PATH, "unexpected bank-09 contract provenance")
    require(pinned[0] == PINNED_FIXTURE_PATH, "unexpected pinned fixture provenance")
    require(trace_file[0] == Path(options.trace).as_posix(), "trace path is not canonical")
    checker = repository_file(repo_root, CHECKER_SOURCE_PATH, "checker source")
    require(checker[0] == CHECKER_SOURCE_PATH, "unexpected checker source provenance")
    raw = trace_file[1].read_bytes()
    require(len(raw) <= MAX_RAW_TRACE_BYTES, "raw trace byte bound exceeded: more than 4194304 bytes")
    trace_value = parse_json(raw, "trace")
    trace, by_id, root_id = validate_trace(trace_value, trace_file[0], options.mode)
    commitment = load_commitment(repo_root)
    result = certificate(trace, by_id, root_id, contract, pinned, trace_file, checker, commitment)
    output = Path(options.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    handle = tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=output.parent, delete=False)
    temporary = Path(handle.name)
    try:
        with handle:
            json.dump(result, handle, ensure_ascii=True, sort_keys=True, separators=(",", ":"))
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, output)
    finally:
        if temporary.exists():
            temporary.unlink()


def main() -> int:
    try:
        run(args(sys.argv[1:]))
    except CertificateError as exc:
        print(f"INVALID CERTIFICATE: {exc}", file=sys.stderr)
        return 2
    except (OSError, KeyError, TypeError, ValueError, RecursionError) as exc:
        print(f"INVALID CERTIFICATE: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
