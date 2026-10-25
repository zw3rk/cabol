#!/usr/bin/env python3
"""Fail-closed Phase 0 audit for the four-language public sample matrix."""

from __future__ import annotations

import argparse
import copy
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile
import time
from typing import Any


SCRIPT = Path(__file__).resolve()
REPO = SCRIPT.parents[3]
MANIFEST = REPO / "test/family/language_sample_parity.json"
GENERATED = REPO / "lode/language-family/SAMPLE-CONTRACT-PARITY.md"
LANGUAGES = ("pascard", "adabasic", "cardalog", "karda")
CELLS = ("FC01", "FC03", "FC05", "native-showcase")
STATES = ("example", "test-only", "absent")
REQUIRED_VECTOR_KINDS = {
    "FC01": {
        "mature-claim-accept": "positive",
        "early-claim-reject": "negative",
        "wrong-claim-reject": "negative",
    },
    "FC03": {
        "two-of-three-accept": "positive",
        "one-of-three-reject": "negative",
        "duplicate-signer-reject": "negative",
        "over-bound-input-reject": "negative",
    },
    "FC05": {
        "claim-accept": "positive",
        "claim-reject": "negative",
        "cancel-accept": "positive",
        "cancel-reject": "negative",
        "unknown-action-reject": "negative",
    },
    "native-showcase": {
        "native-positive": "positive",
        "native-negative": "negative",
    },
}
EVIDENCE = (
    "exact_source",
    "pretty_uplc",
    "compact_uplc",
    "source_map",
    "fingerprint",
    "digests",
    "runtime_input",
    "runtime_outcome",
    "cost",
    "raw_flat",
    "validated_flat",
    "double_cbor",
    "determinism",
    "selector_version",
    "route_identity",
)
ALLOWED_EVIDENCE_STATUS = {
    "present",
    "observed",
    "not-requested",
    "not-executed",
    "not-recorded",
    "unavailable",
    "Uncosted",
    "not-applicable",
    "test-only",
    "absent",
}
MAX_OUTPUT = 2_000_000
PUBLIC_TIMEOUT = 600
# Individual inspection calls (pgrep/ps) each keep a 10 s limit, and one
# run_checked cleanup pass shares a 30 s aggregate deadline across all of
# its inspections, signals and waits. Expiring the aggregate deadline
# fails the run instead of hanging it.
INSPECTION_TIMEOUT = 10
CLEANUP_TIMEOUT = 30
CLI_BUILD_TARGETS = (
    "src/pascard/pascard_main.exe",
    "src/adabasic/adabasic_main.exe",
    "src/cardalog/cardalog_main.exe",
    "src/karda/karda_main.exe",
)
CLI_PREFIX = ("dune", "exec", "--no-build", "--")
EXAMPLE_REQUIRED_LIVE = {
    "exact_source", "pretty_uplc", "compact_uplc", "source_map",
    "fingerprint", "digests", "runtime_input", "runtime_outcome",
    "determinism", "selector_version", "route_identity",
}
EXAMPLE_OPTIONAL_STATE = {"cost", "raw_flat", "validated_flat", "double_cbor"}
FILE_EVIDENCE = {
    "pretty_uplc", "compact_uplc", "source_map", "runtime_input",
    "raw_flat", "validated_flat", "double_cbor",
}
OUTPUT_EVIDENCE = {
    "fingerprint", "digests", "runtime_outcome", "cost",
    "selector_version", "route_identity",
}


class AuditError(Exception):
    pass


def die(message: str) -> None:
    raise AuditError(message)


def load_json(path: Path) -> dict[str, Any]:
    def unique_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        result: dict[str, Any] = {}
        for key, value in pairs:
            if key in result:
                raise ValueError(f"duplicate JSON key {key!r}")
            result[key] = value
        return result
    try:
        value = json.loads(path.read_text(encoding="utf-8"),
                           object_pairs_hook=unique_object)
    except (OSError, json.JSONDecodeError, ValueError) as exc:
        die(f"cannot read JSON {path}: {exc}")
    if not isinstance(value, dict):
        die(f"JSON root is not an object: {path}")
    return value


def require(condition: bool, message: str) -> None:
    if not condition:
        die(message)


def relative_path(value: Any, root: Path, label: str) -> Path:
    require(isinstance(value, str) and value and not Path(value).is_absolute(),
            f"{label}: expected a relative repository path")
    candidate = (root / value).resolve()
    try:
        candidate.relative_to(root.resolve())
    except ValueError:
        die(f"{label}: path escapes repository: {value}")
    require(candidate.exists(), f"{label}: referenced path does not exist: {value}")
    return candidate


def source_files(root: Path, language: str, extension: str) -> list[str]:
    base = root / "examples" / language
    return sorted(
        str(path.relative_to(root))
        for path in base.rglob(f"*{extension}")
        if path.is_file()
    )


def public_files(root: Path, language: str, extension: str) -> list[str]:
    return sorted(
        str(path.relative_to(root))
        for path in (root / "examples" / language).glob(f"*{extension}")
        if path.is_file()
    )


def supplemental_files(root: Path, language: str, extension: str) -> list[str]:
    return sorted(
        str(path.relative_to(root))
        for path in (root / "examples/family/contracts").glob(
            f"*/{language}/*{extension}")
        if path.is_file()
    )


def validate_command_shape(command: dict[str, Any], root: Path, label: str,
                           language: str, language_version: str) -> None:
    require(isinstance(command, dict), f"{label}: public_command must be an object")
    argv = command.get("argv")
    require(isinstance(argv, list) and argv and all(isinstance(x, str) for x in argv),
            f"{label}: argv must be a non-empty string list")
    selector = command.get("selector")
    validate_cli_argv(argv, language, selector, label)
    require("{source}" in argv and "{artifact}" in argv,
            f"{label}: argv must name {{source}} and {{artifact}}")
    require(isinstance(selector, str) and selector,
            f"{label}: selector is missing")
    require(command.get("language_version") == language_version,
            f"{label}: language_version is not bound to the sample")
    require(command.get("expected_exit") == 0,
            f"{label}: claimed public example must expect exit 0")
    required_files = command.get("required_files")
    require(isinstance(required_files, list) and required_files,
            f"{label}: required_files is missing")
    require(all(isinstance(x, str) for x in required_files),
            f"{label}: required_files must be strings")
    require("{artifact}" in required_files,
            f"{label}: required_files must include {{artifact}}")
    output = command.get("output")
    require(isinstance(output, dict) and output.get("mode") in ("exact", "regex"),
            f"{label}: output policy is invalid")
    require(isinstance(output.get("value"), str) and output["value"],
            f"{label}: output policy value is missing")
    stderr = command.get("stderr")
    require(isinstance(stderr, dict) and stderr.get("mode") in {"exact", "regex"} and
            isinstance(stderr.get("value"), str),
            f"{label}: stderr policy is invalid")
    for stream, policy in (("stdout", output), ("stderr", stderr)):
        if policy["mode"] == "regex":
            try:
                re.compile(policy["value"])
            except re.error as exc:
                die(f"{label}: invalid {stream} regex {policy['value']!r}: {exc}")
    for token in argv:
        if token.startswith("--") and token in {"--future", "--unsupported"}:
            die(f"{label}: unsupported command flag claimed: {token}")


def validate_evidence(evidence: Any, label: str, root: Path) -> None:
    require(isinstance(evidence, dict), f"{label}: retained_evidence must be an object")
    require(set(evidence) == set(EVIDENCE),
            f"{label}: retained_evidence keys are not exactly the required evidence fields")
    for key in EVIDENCE:
        value = evidence[key]
        require(isinstance(value, dict), f"{label}.{key}: evidence value is not an object")
        status = value.get("status")
        require(status in ALLOWED_EVIDENCE_STATUS,
                f"{label}.{key}: invalid status {status!r}")
        if status in {"present", "observed"}:
            concrete = value.get("value")
            require(concrete is not None,
                    f"{label}.{key}: {status} requires a concrete value")
            if key == "exact_source":
                require(isinstance(concrete, dict),
                        f"{label}.{key}: source value must be an object")
                require(isinstance(concrete.get("path"), str),
                        f"{label}.{key}: source value needs a path")
                require(isinstance(concrete.get("bytes"), int) and concrete["bytes"] > 0,
                        f"{label}.{key}: source value needs positive byte length")
                require(isinstance(concrete.get("sha256"), str) and
                        re.fullmatch(r"[0-9a-f]{64}", concrete["sha256"]),
                        f"{label}.{key}: source value needs a SHA-256")
                source = relative_path(concrete["path"], root, f"{label}.{key}.value.path")
                raw = source.read_bytes()
                require(len(raw) == concrete["bytes"],
                        f"{label}.{key}: source byte length does not match live bytes")
                require(hashlib.sha256(raw).hexdigest() == concrete["sha256"],
                        f"{label}.{key}: source SHA-256 does not match live bytes")
            elif isinstance(concrete, (str, int, float, bool)):
                pass
            else:
                require(isinstance(concrete, dict) and concrete,
                        f"{label}.{key}: concrete value must be typed and non-empty")
        else:
            require(isinstance(value.get("reason"), str) and value["reason"],
                    f"{label}.{key}: non-present evidence needs a precise reason")


def validate_vector(vector: Any, label: str, state: str) -> None:
    require(isinstance(vector, dict), f"{label}: vector is not an object")
    require(vector.get("kind") in ("positive", "negative"),
            f"{label}: vector kind must be positive or negative")
    expected = vector.get("expected")
    require(isinstance(expected, dict), f"{label}: expected is missing")
    exit_code = expected.get("process_exit")
    require(isinstance(exit_code, int) or (exit_code is None and state == "absent"),
            f"{label}: process_exit must be an integer")
    runtime = expected.get("runtime")
    require(isinstance(runtime, dict) and isinstance(runtime.get("outcome"), str),
            f"{label}: runtime outcome is missing")
    diagnostic = expected.get("diagnostic")
    require(isinstance(diagnostic, dict) and isinstance(diagnostic.get("status"), str),
            f"{label}: diagnostic status is missing")
    if diagnostic["status"] == "located":
        require(state == "example",
                f"{label}: test-only/absent vectors cannot claim an unchecked location")
        require(isinstance(diagnostic.get("path"), str),
                f"{label}: located diagnostic needs a path")
    else:
        require(isinstance(diagnostic.get("reason"), str) and diagnostic["reason"] or
                diagnostic["status"] == "not-applicable",
                f"{label}: unchecked diagnostic state needs a precise reason")


def validate_runtime_contract(probe: dict[str, Any], kind: str, label: str) -> None:
    if kind in {"positive", "determinism", "version"}:
        require(probe.get("expected_exit") == 0,
                f"{label}: successful probe must expect exit 0")
    elif kind in {"negative", "invalid_source"}:
        require(isinstance(probe.get("expected_exit"), int) and
                probe["expected_exit"] != 0,
                f"{label}: rejecting probe must expect a nonzero exit")
    if kind in {"positive", "negative"}:
        runtime_pattern = probe.get("runtime_pattern")
        require(isinstance(runtime_pattern, str) and
                runtime_pattern.startswith("^") and runtime_pattern.endswith("$") and
                "(?P<outcome>" in runtime_pattern,
                f"{label}: runtime pattern must be anchored and capture a named outcome")
        try:
            re.compile(runtime_pattern)
        except re.error as exc:
            die(f"{label}: invalid runtime outcome pattern: {exc}")


def validate_vector_sequence(vectors: Any, category: str, label: str) -> None:
    require(isinstance(vectors, list) and
            [(vector.get("id"), vector.get("kind")) for vector in vectors] ==
            list(REQUIRED_VECTOR_KINDS[category].items()),
            f"{label}: canonical semantic vector order/cardinality is incomplete")


def validate_distinct_runtime_inputs(probes: dict[str, Any], category: str,
                                     label: str) -> None:
    facts = [probes[name]["runtime_input"]
             for name in REQUIRED_VECTOR_KINDS[category]]
    paths = [item["path"] for item in facts]
    require(len(paths) == len(set(paths)),
            f"{label}: every canonical vector needs a distinct runtime input")
    digests = [item["sha256"] for item in facts]
    require(len(digests) == len(set(digests)),
            f"{label}: canonical runtime inputs must have distinct bytes")


def bind_canonical_runtime_inputs(
        registry: dict[tuple[str, str], tuple[str, int, str]],
        probes: dict[str, Any], category: str, label: str) -> None:
    for vector_id in REQUIRED_VECTOR_KINDS[category]:
        facts = probes[vector_id]["runtime_input"]
        identity = (facts["path"], facts["length"], facts["sha256"])
        key = (category, vector_id)
        if key in registry:
            require(registry[key] == identity,
                    f"{label}: canonical vector {vector_id!r} differs across languages")
        else:
            registry[key] = identity


def validate_cli_argv(argv: Any, language: str, selector: str, label: str) -> None:
    require(isinstance(argv, list) and all(isinstance(x, str) for x in argv),
            f"{label}: argv is malformed")
    require(argv[:5] == [*CLI_PREFIX, language],
            f"{label}: command must use the prebuilt public {language} CLI")
    require(len(argv) > 5 and argv[5] == selector,
            f"{label}: command must use the exact {selector!r} selector")


def validate_observation(value: Any, field: str, label: str) -> None:
    require(isinstance(value, dict), f"{label}: observation must be an object")
    require(field in EVIDENCE and field != "exact_source",
            f"{label}: observation field is invalid")
    require(value.get("field") == field,
            f"{label}: observation field must be {field!r}")
    kind = value.get("kind")
    if kind == "file":
        require(isinstance(value.get("path"), str) and "{" in value["path"],
                f"{label}: file observation needs an output path template")
        require(isinstance(value.get("bytes"), int) and value["bytes"] > 0,
                f"{label}: file observation needs a positive byte length")
        require(isinstance(value.get("sha256"), str) and
                re.fullmatch(r"[0-9a-f]{64}", value["sha256"]),
                f"{label}: file observation needs a SHA-256")
    elif kind == "output":
        require(value.get("stream") in {"stdout", "stderr", "combined"},
                f"{label}: output observation stream is invalid")
        pattern = value.get("pattern")
        require(isinstance(pattern, str) and "(?P<value>" in pattern and
                isinstance(value.get("value"), str) and value["value"],
                f"{label}: output observation needs a named value capture and exact value")
        try:
            re.compile(pattern)
        except re.error as exc:
            die(f"{label}: invalid output observation pattern: {exc}")
    else:
        die(f"{label}: observation kind must be 'file' or 'output'")


def validate_example_probe(probe: Any, label: str, root: Path, kind: str,
                           language: str, language_version: str) -> None:
    require(isinstance(probe, dict), f"{label}: executable probe is missing")
    argv = probe.get("argv")
    selector = probe.get("selector")
    require(isinstance(selector, str) and selector,
            f"{label}: selector is missing")
    expected_selectors = {
        "positive": "eval", "negative": "eval", "invalid_source": "check",
        "determinism": "compile", "version": "version",
    }
    require(selector == expected_selectors[kind],
            f"{label}: selector must be {expected_selectors[kind]!r}")
    validate_cli_argv(argv, language, selector, label)
    require(probe.get("language_version") == language_version,
            f"{label}: language version is not bound to the sample")
    if kind == "invalid_source":
        require("{invalid_source}" in argv,
                f"{label}: invalid-source probe must name {{invalid_source}}")
        invalid_source = relative_path(probe.get("invalid_source"), root,
                                       f"{label}.invalid_source")
        require(invalid_source.is_file(),
                f"{label}: invalid-source path must be a file")
        expected_root = (root / "examples" / language).resolve()
        try:
            invalid_source.relative_to(expected_root)
        except ValueError:
            die(f"{label}: invalid source must be a public {language} example file")
        require(invalid_source.suffix == {
            "pascard": ".pascard", "adabasic": ".abas",
            "cardalog": ".clog", "karda": ".karda",
        }[language], f"{label}: invalid source extension does not match the language")
    elif kind != "version":
        require("{source}" in argv, f"{label}: probe must name {{source}}")
    if kind in {"positive", "negative"}:
        require("{runtime_input}" in argv,
                f"{label}: runtime vector must name a checked-in {{runtime_input}}")
        runtime_input = probe.get("runtime_input")
        require(isinstance(runtime_input, dict),
                f"{label}: runtime_input facts are missing")
        input_path = relative_path(runtime_input.get("path"), root,
                                   f"{label}.runtime_input.path")
        require(input_path.is_file() and
                runtime_input["path"].startswith("examples/family/vectors/"),
                f"{label}: runtime input must be a public canonical family vector")
        check_live_source_facts(input_path, runtime_input, label + ".runtime_input")
    require(isinstance(probe.get("expected_exit"), int),
            f"{label}: probe expected_exit is missing")
    require(isinstance(probe.get("expected_outcome"), str) and probe["expected_outcome"],
            f"{label}: probe expected_outcome is missing")
    expected_outcomes = {
        "positive": "accept",
        "negative": "reject",
        "invalid_source": "diagnostic",
        "determinism": "byte-identical",
        "version": "version",
    }
    require(probe["expected_outcome"] == expected_outcomes[kind],
            f"{label}: expected_outcome must be {expected_outcomes[kind]!r}")
    validate_runtime_contract(probe, kind, label)
    if kind in {"positive", "negative"}:
        require("eval" in argv,
                f"{label}: runtime vectors must execute a public eval selector")
    for key in ("stdout", "stderr"):
        policy = probe.get(key)
        require(isinstance(policy, dict) and policy.get("mode") in {"exact", "regex"},
                f"{label}: {key} policy is malformed")
        require(isinstance(policy.get("value"), str),
                f"{label}: {key} policy value is missing")
    diagnostic = probe.get("diagnostic")
    require(isinstance(diagnostic, dict) and isinstance(diagnostic.get("outcome"), str),
            f"{label}: diagnostic outcome is missing")
    if diagnostic["outcome"] == "located":
        require(isinstance(diagnostic.get("path"), str) and
                isinstance(diagnostic.get("line"), int) and diagnostic["line"] > 0 and
                isinstance(diagnostic.get("column"), int) and diagnostic["column"] > 0 and
                isinstance(diagnostic.get("pattern"), str) and diagnostic["pattern"],
                f"{label}: located diagnostic needs path, line, column, and an output pattern")
        relative_path(diagnostic["path"], root, f"{label}.diagnostic.path")
        try:
            re.compile(diagnostic["pattern"])
        except re.error as exc:
            die(f"{label}: invalid located-diagnostic pattern: {exc}")
    observations = probe.get("observations")
    require(isinstance(observations, dict), f"{label}: observations are missing")
    for observation_name, observation in observations.items():
        require(isinstance(observation_name, str) and observation_name,
                f"{label}: observation name is malformed")
        validate_observation(observation, observation.get("field"),
                             f"{label}.observations.{observation_name}")
    if kind == "determinism":
        require("{artifact}" in argv and any(
            observation.get("kind") == "file"
            for observation in observations.values()),
            f"{label}: determinism must emit a byte-checked artifact observation")
    if kind == "invalid_source":
        diagnostic = probe["diagnostic"]
        require(diagnostic.get("outcome") == "located" and
                diagnostic.get("path") == probe["invalid_source"] and
                isinstance(diagnostic.get("code"), str) and diagnostic["code"],
                f"{label}: invalid-source probe needs an exact path and code")
        pattern = diagnostic["pattern"]
        for group in ("path", "line", "column", "code"):
            require(f"(?P<{group}>" in pattern,
                    f"{label}: diagnostic pattern needs named group {group!r}")


def validate_example_evidence(evidence: dict[str, Any], probes: dict[str, Any],
                              label: str) -> None:
    for field in EXAMPLE_REQUIRED_LIVE:
        status = evidence[field]["status"]
        require(status in {"present", "observed"},
                f"{label}.{field}: example requires live present/observed evidence")
    require(evidence["cost"]["status"] in {"present", "observed", "Uncosted"},
            f"{label}.cost: example requires exact cost or honest Uncosted")
    for field in ("raw_flat", "validated_flat", "double_cbor"):
        require(evidence[field]["status"] in {"present", "observed", "unavailable"},
                f"{label}.{field}: example requires a live fact or explicit unavailable state")
    for field in EVIDENCE:
        item = evidence[field]
        if field == "exact_source" or item["status"] in {"Uncosted", "unavailable"}:
            continue
        value = item.get("value")
        require(isinstance(value, dict) and
                set(value) == {"probe", "observation"},
                f"{label}.{field}: live evidence must bind one probe observation")
        probe_name = value["probe"]
        observation_name = value["observation"]
        require(probe_name in probes and
                observation_name in probes[probe_name]["observations"],
                f"{label}.{field}: referenced live observation does not exist")
        observation = probes[probe_name]["observations"][observation_name]
        require(observation["field"] == field or
                (field == "determinism" and observation["field"] in FILE_EVIDENCE),
                f"{label}.{field}: live observation is bound to another evidence field")
        if field in FILE_EVIDENCE or field == "determinism":
            require(observation["kind"] == "file",
                    f"{label}.{field}: evidence must bind exact live file bytes")
        elif field in OUTPUT_EVIDENCE:
            require(observation["kind"] == "output",
                    f"{label}.{field}: evidence must bind an extracted live output value")
        if field == "determinism":
            require(probe_name == "determinism",
                    f"{label}.determinism: must bind the twice-run determinism probe")


def validate_inventory_probe(probe: Any, language: str, root: Path, label: str) -> None:
    require(isinstance(probe, dict), f"{label}: probe is not an object")
    require(isinstance(probe.get("id"), str) and probe["id"],
            f"{label}: id is missing")
    source = relative_path(probe.get("source"), root, f"{label}.source")
    source_facts = probe.get("source_facts")
    require(isinstance(source_facts, dict), f"{label}: source_facts is missing")
    check_live_source_facts(source, source_facts, label)
    command = probe.get("compile_command")
    require(isinstance(command, dict), f"{label}: compile_command is missing")
    argv = command.get("argv")
    require(isinstance(argv, list) and argv and all(isinstance(x, str) for x in argv),
            f"{label}: compile argv is malformed")
    validate_cli_argv(argv, language, "compile", label)
    require("{source}" in argv and "{artifact}" in argv,
            f"{label}: compile argv must name {{source}} and {{artifact}}")
    require(command.get("expected_exit") == 0,
            f"{label}: compile command must expect exit 0")
    for key in ("stdout", "stderr"):
        policy = command.get(key)
        require(isinstance(policy, dict) and policy.get("mode") == "exact",
                f"{label}: compile {key} policy must be exact")
        require(isinstance(policy.get("value"), str),
                f"{label}: compile {key} value is missing")
    expected_files = command.get("expected_files")
    require(expected_files == ["{artifact}"],
            f"{label}: expected_files must contain only the artifact")
    artifact = probe.get("artifact")
    require(isinstance(artifact, dict), f"{label}: artifact facts are missing")
    require(artifact.get("path") == "{artifact}",
            f"{label}: artifact facts must name {{artifact}}")
    require(isinstance(artifact.get("length"), int) and artifact["length"] > 0,
            f"{label}: artifact length is missing")
    require(isinstance(artifact.get("sha256"), str) and
            re.fullmatch(r"[0-9a-f]{64}", artifact["sha256"]),
            f"{label}: artifact SHA-256 is missing")
    version = probe.get("version_command")
    require(isinstance(version, dict), f"{label}: version_command is missing")
    version_argv = version.get("argv")
    validate_cli_argv(version_argv, language, "version", label + ".version")
    require(version.get("expected_exit") == 0 and
            isinstance(version.get("stdout"), dict) and
            version["stdout"].get("mode") == "exact" and
            isinstance(version["stdout"].get("value"), str),
            f"{label}: version expectation is malformed")
    require(version.get("stderr") == {"mode": "exact", "value": ""},
            f"{label}: version stderr must be exactly empty")
    route = probe.get("route_evidence")
    require(isinstance(route, dict) and route.get("compile_stdout") ==
            command["stdout"].get("value"),
            f"{label}: route evidence must equal observed compile stdout")


def check_live_source_facts(source: Path, facts: dict[str, Any], label: str) -> None:
    raw = source.read_bytes()
    require(facts.get("length") == len(raw),
            f"{label}: source length does not match live bytes")
    require(facts.get("sha256") == hashlib.sha256(raw).hexdigest(),
            f"{label}: source SHA-256 does not match live bytes")


def validate_baseline(manifest: dict[str, Any], root: Path) -> None:
    baseline = manifest.get("baseline")
    require(isinstance(baseline, dict), "baseline: missing Phase 0 snapshot")
    require(baseline.get("base_head") == manifest["repository"]["base"],
            "baseline.base_head: does not match repository base")
    for field in ("captured_at", "controller_worktree", "lane_worktree",
                  "controller_dirt", "active_processes"):
        require(isinstance(baseline.get(field), str) and baseline[field],
                f"baseline.{field}: missing")
    require(isinstance(baseline.get("registered_worktree_count"), int) and
            baseline["registered_worktree_count"] > 0,
            "baseline.registered_worktree_count: missing")
    tools = baseline.get("tools")
    require(isinstance(tools, dict) and set(tools) == {"python", "dune", "git", "pluc"} and
            all(isinstance(value, str) and value for value in tools.values()),
            "baseline.tools: exact tool snapshot is missing")
    gates = baseline.get("baseline_gates")
    require(isinstance(gates, list) and gates and all(
        isinstance(gate, dict) and isinstance(gate.get("command"), str) and
        isinstance(gate.get("timeout_seconds"), int) and gate["timeout_seconds"] > 0 and
        isinstance(gate.get("exit"), int) and isinstance(gate.get("fact"), str)
        for gate in gates), "baseline.baseline_gates: malformed")
    result = subprocess.run(
        ["git", "merge-base", "--is-ancestor", baseline["base_head"], "HEAD"],
        cwd=root, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE,
        timeout=5, check=False,
    )
    require(result.returncode == 0,
            "baseline.base_head: frozen base is not an ancestor of live HEAD")


def validate_manifest(manifest: dict[str, Any], root: Path) -> list[dict[str, Any]]:
    require(manifest.get("schema") == {
        "name": "cabol.language-sample-parity",
        "version": 2,
    }, "schema: expected cabol.language-sample-parity version 2")
    repository = manifest.get("repository")
    require(isinstance(repository, dict), "repository: missing")
    require(repository.get("base") == "204b14f5db67f9f075e0f4434b79fdc6c2c6539f",
            "repository.base: frozen base does not match the work order")
    validate_baseline(manifest, root)
    semantics = manifest.get("state_semantics")
    require(isinstance(semantics, dict) and set(semantics) == set(STATES) and
            all(isinstance(semantics[state], str) and semantics[state]
                for state in STATES),
            "state_semantics: exact example/test-only/absent meanings are required")
    portfolio = manifest.get("required_portfolio")
    require(isinstance(portfolio, dict) and set(portfolio) == set(CELLS),
            "required_portfolio: exact FC01/FC03/FC05/native-showcase keys are required")
    for category in CELLS:
        vectors = portfolio[category]
        validate_vector_sequence(vectors, category,
                                 f"required_portfolio.{category}")
        require(all(isinstance(vector.get("case"), str) and vector["case"]
                    for vector in vectors),
                f"required_portfolio.{category}: semantic case descriptions are incomplete")
    languages = manifest.get("languages")
    require(isinstance(languages, list), "languages: missing")
    require([item.get("id") for item in languages] == list(LANGUAGES),
            "languages: expected four languages in stable order")
    makefile = (root / "Makefile").read_text(encoding="utf-8")
    language_by_id = {language["id"]: language for language in languages}
    for language in languages:
        lang = language["id"]
        require(language.get("display_name"), f"languages.{lang}: display_name missing")
        discovery = language.get("source_discovery")
        require(isinstance(discovery, dict), f"languages.{lang}: source_discovery missing")
        extension = discovery.get("extension")
        require(isinstance(extension, str) and extension.startswith("."),
                f"languages.{lang}: extension missing")
        actual = source_files(root, lang, extension)
        require(discovery.get("recursive_count") == len(actual),
                f"languages.{lang}: recursive source count is stale: manifest={discovery.get('recursive_count')} live={len(actual)}")
        listed = discovery.get("human_sources")
        require(listed == actual,
                f"languages.{lang}: human_sources does not equal live discovery")
        supplemental = supplemental_files(root, lang, extension)
        require(discovery.get("supplemental_family_sources") == supplemental,
                f"languages.{lang}: supplemental family source inventory is stale")
        require(discovery.get("supplemental_family_count") == len(supplemental),
                f"languages.{lang}: supplemental family source count is stale")
        require(discovery.get("total_language_source_count") == len(actual) + len(supplemental),
                f"languages.{lang}: total language source count is stale")
        require(not set(actual).intersection(supplemental),
                f"languages.{lang}: primary and supplemental source inventories overlap")
        public = public_files(root, lang, extension)
        require(discovery.get("public_top_level_count") == len(public),
                f"languages.{lang}: top-level source count is stale: manifest={discovery.get('public_top_level_count')} live={len(public)}")
        target = discovery.get("make_target")
        require(isinstance(target, str) and re.search(rf"^\s*{re.escape(target)}:", makefile, re.M),
                f"languages.{lang}: Make target does not exist: {target}")
        target_match = re.search(
            rf"^\s*{re.escape(target)}:.*?(?=^\S[^\n]*:|\Z)", makefile, re.M | re.S)
        require(target_match is not None,
                f"languages.{lang}: cannot inspect Make target body: {target}")
        target_body = target_match.group(0)
        derived_omitted = set(actual) - set(public)
        for path in public:
            if re.search(rf"{re.escape(Path(path).name)}\).*?SKIP",
                         target_body, re.S):
                derived_omitted.add(path)
        declared_omitted = discovery.get("expected_omitted_from_public_target")
        require(declared_omitted == sorted(derived_omitted),
                f"languages.{lang}: public-target omission inventory is stale")
        for omitted in declared_omitted:
            relative_path(omitted, root, f"languages.{lang}.omitted")
            require(omitted in actual,
                    f"languages.{lang}: omitted source is not in the primary inventory: {omitted}")
            if omitted in public:
                require(Path(omitted).name in makefile and "SKIP" in makefile,
                        f"languages.{lang}: top-level omitted source is not visibly skipped by the Make target")
        for target_name in language.get("gates", []):
            require(re.search(rf"^\s*{re.escape(target_name)}:", makefile, re.M),
                    f"languages.{lang}: gate target does not exist: {target_name}")
        probes = language.get("inventory_probes")
        require(isinstance(probes, list) and probes,
                f"languages.{lang}: inventory_probes are missing")
        for index, probe in enumerate(probes):
            validate_inventory_probe(probe, lang, root,
                                     f"languages.{lang}.inventory_probes[{index}]")
    cells = manifest.get("cells")
    require(isinstance(cells, list), "cells: missing")
    require(len(cells) == 16, f"cells: expected exactly 16 cells, got {len(cells)}")
    seen: set[tuple[str, str]] = set()
    canonical_runtime_inputs: dict[tuple[str, str], tuple[str, int, str]] = {}
    for cell in cells:
        require(isinstance(cell, dict), "cells: entry is not an object")
        language = cell.get("language")
        category = cell.get("cell")
        key = (language, category)
        require(language in LANGUAGES and category in CELLS,
                f"cells: invalid identity {key!r}")
        require(key not in seen, f"cells: duplicate cell {language}/{category}")
        seen.add(key)
        state = cell.get("state")
        require(state in STATES, f"{language}/{category}: invalid state {state!r}")
        require(isinstance(cell.get("reason"), str) and cell["reason"],
                f"{language}/{category}: concise reason is missing")
        gaps = cell.get("gaps")
        require(isinstance(gaps, list) and
                all(isinstance(gap, str) and gap for gap in gaps),
                f"{language}/{category}: precise gaps are malformed")
        require((state == "example" and not gaps) or
                (state != "example" and bool(gaps)),
                f"{language}/{category}: gaps must be empty only for accepted examples")
        require(cell.get("category") == category,
                f"{language}/{category}: category identity drift")
        for field in ("native", "typed_ir", "backend_route", "field_strategy", "purpose"):
            require(isinstance(cell.get(field), str) and cell[field],
                    f"{language}/{category}: route identity {field} is missing")
        samples = cell.get("samples")
        require(isinstance(samples, list) and samples,
                f"{language}/{category}: samples are missing")
        for sample in samples:
            label = f"{language}/{category}/{sample.get('id', '<sample>')}"
            require(isinstance(sample, dict), f"{label}: sample is not an object")
            source_paths = sample.get("source_paths", [])
            test_paths = sample.get("test_only_paths", [])
            require(isinstance(source_paths, list) and isinstance(test_paths, list),
                    f"{label}: source path lists are invalid")
            for path in source_paths:
                source_path = relative_path(path, root, f"{label}.source_paths")
                extension = language_by_id[language]["source_discovery"]["extension"]
                # A test-only cell may name a parser/checker test input under
                # test/<language>/fixtures/ (CR-0002, 2026-10-15); every other
                # state keeps the reviewed example roots.
                in_example_roots = (
                    path.startswith(f"examples/{language}/") or
                    (f"/{language}/" in path and
                     path.startswith("examples/family/contracts/")))
                in_test_fixtures = (state == "test-only" and
                                    path.startswith(f"test/{language}/fixtures/"))
                require(source_path.is_file() and source_path.suffix == extension and
                        (in_example_roots or in_test_fixtures),
                        f"{label}: human source is outside the reviewed language example roots")
            for path in test_paths:
                relative_path(path, root, f"{label}.test_only_paths")
            if state == "example":
                require(source_paths and not test_paths,
                        f"{label}: example must use a human source, not a test-only path")
                language_version = sample.get("language_version")
                validate_command_shape(sample.get("public_command"), root, label,
                                       language, language_version)
                probes = sample.get("example_probes")
                expected_vectors = REQUIRED_VECTOR_KINDS[category]
                required_probe_names = set(expected_vectors) | {
                    "invalid_source", "determinism", "version"
                }
                require(isinstance(probes, dict) and set(probes) == required_probe_names,
                        f"{label}: example requires every canonical vector plus invalid-source, determinism, and version probes")
                for probe_name, probe in probes.items():
                    probe_kind = expected_vectors.get(probe_name, probe_name)
                    validate_example_probe(probe, f"{label}.example_probes.{probe_name}",
                                           root, probe_kind, language, language_version)
                validate_distinct_runtime_inputs(probes, category, label)
                bind_canonical_runtime_inputs(canonical_runtime_inputs, probes,
                                              category, label)
                public = sample["public_command"]
                determinism = probes["determinism"]
                require(public["argv"] == determinism["argv"] and
                        public["expected_exit"] == determinism["expected_exit"],
                        f"{label}: public command must be the live determinism artifact route")
                require(public["output"] == determinism["stdout"] and
                        public["stderr"] == determinism["stderr"],
                        f"{label}: public command output policy must match the live route")
                observed_files = sorted({
                    observation["path"] for observation in
                    determinism["observations"].values()
                    if observation["kind"] == "file"})
                require(sorted(set(public["required_files"])) == observed_files,
                        f"{label}: public command files must match live observations")
            elif state == "test-only":
                require(test_paths and sample.get("public_command") is None,
                        f"{label}: test-only sample must not carry an executable public command")
                require("example_probes" not in sample,
                        f"{label}: test-only sample must not claim live example probes")
                test_command = sample.get("test_only_command")
                require(isinstance(test_command, dict),
                        f"{label}: test-only command/evidence reference is missing")
                test_argv = test_command.get("argv")
                require(isinstance(test_argv, list) and test_argv and
                        all(isinstance(token, str) for token in test_argv),
                        f"{label}: test-only command argv is malformed")
                require(test_argv[0] == "make" and len(test_argv) == 2 and
                        re.fullmatch(r"[A-Za-z0-9_.-]+", test_argv[1]),
                        f"{label}: test-only evidence must name exactly one reviewed Make target")
                require(re.search(rf"^\s*{re.escape(test_argv[1])}:", makefile, re.M),
                        f"{label}: test-only Make target does not exist: {test_argv[1]}")
            else:
                require(not source_paths and not test_paths and sample.get("public_command") is None,
                        f"{label}: absent sample must not name a source or executable command")
            require(isinstance(sample.get("language_version"), str),
                    f"{label}: language_version is missing")
            require(isinstance(sample.get("selector"), str) and sample["selector"],
                    f"{label}: selector is missing")
            vectors = sample.get("vectors")
            require(isinstance(vectors, list) and len(vectors) >= 2,
                    f"{label}: positive and negative vectors are required")
            kinds = {vector.get("kind") for vector in vectors}
            require(kinds == {"positive", "negative"},
                    f"{label}: vectors must include positive and negative cases")
            for index, vector in enumerate(vectors):
                validate_vector(vector, f"{label}.vectors[{index}]", state)
            validate_evidence(sample.get("retained_evidence"), label, root)
            if state == "example":
                expected_vectors = REQUIRED_VECTOR_KINDS[category]
                validate_vector_sequence(vectors, category, label)
                validate_example_evidence(sample["retained_evidence"],
                                          sample["example_probes"], label)
            exact_source = sample["retained_evidence"]["exact_source"]
            if exact_source["status"] in {"present", "observed"}:
                require(exact_source["value"]["path"] in source_paths,
                        f"{label}.exact_source: path is not one of the sample's human sources")
            gates = sample.get("checks")
            require(isinstance(gates, list) and gates,
                    f"{label}: checks are missing")
            for gate in gates:
                require(isinstance(gate, dict), f"{label}: malformed check entry")
                gate_path = gate.get("path")
                if gate_path is not None:
                    relative_path(gate_path, root, f"{label}.checks")
                command_name = gate.get("command")
                if command_name is not None:
                    require(isinstance(command_name, str) and command_name,
                            f"{label}.checks: command is malformed")
                    if command_name.startswith("make "):
                        target_name = command_name[5:].split()[0]
                        require(re.search(rf"^\s*{re.escape(target_name)}:", makefile, re.M),
                                f"{label}.checks: Make target does not exist: {target_name}")
    require(seen == {(language, category) for language in LANGUAGES for category in CELLS},
            "cells: inventory is not exhaustive")
    require([(cell["language"], cell["cell"]) for cell in cells] ==
            [(language, category) for language in LANGUAGES for category in CELLS],
            "cells: entries are not in canonical language/cell order")
    capabilities = manifest.get("capabilities")
    require(isinstance(capabilities, list) and capabilities,
            "capabilities: missing cross-cutting coverage")
    for index, capability in enumerate(capabilities):
        require(isinstance(capability, dict), f"capabilities[{index}]: not an object")
        require(isinstance(capability.get("id"), str) and capability["id"],
                f"capabilities[{index}]: id missing")
        require(capability.get("status") in {"covered", "partial", "test-only", "absent"},
                f"capabilities[{index}]: invalid status")
        require(isinstance(capability.get("evidence"), list) and capability["evidence"],
                f"capabilities[{index}]: evidence is missing")
        for evidence_path in capability["evidence"]:
            relative_path(evidence_path, root, f"capabilities[{index}].evidence")
    return cells


def render(value: str, source: str, artifact: str, invalid_source: str | None = None,
           runtime_input: str | None = None) -> str:
    compact = str(Path(artifact).with_name(Path(artifact).stem + ".compact.uplc"))
    return (value.replace("{source}", source)
            .replace("{artifact_compact}", compact)
            .replace("{artifact}", artifact)
            .replace("{invalid_source}", invalid_source or source)
            .replace("{runtime_input}", runtime_input or source))


def check_output_policy(text: str, policy: dict[str, Any], label: str) -> None:
    mode = policy["mode"]
    if mode == "exact":
        require(text == policy["value"], f"{label}: output mismatch: {text!r}")
    else:
        require(re.fullmatch(policy["value"], text, re.S) is not None,
                f"{label}: output does not match declared regex")


def _pid_is_live_member(token: str, pgid: int, timeout: float) -> bool:
    """One ps lookup: True only for a live member of [pgid].

    Fail closed: only a confirmed disappearance reads as absent — the
    lookup exits 1 with no output at all (measured on this host: a gone
    pid gives exit 1 with empty stdout and stderr, while an out-of-range
    pid gives exit 1 with an error on stderr; a zombie gives exit 0 with
    a Z state). Any other exit code, any stderr, an unparseable line, an
    exception or a timeout raises AuditError naming the failed command.
    """
    try:
        state = subprocess.run(["ps", "-o", "pgid=,stat=", "-p", token],
                               capture_output=True, text=True, timeout=timeout)
    except (OSError, subprocess.SubprocessError) as exc:
        die(f"process group {pgid}: ps inspection failed for pid {token}: {exc}")
        raise
    if state.returncode == 1 and not state.stdout.strip() and not state.stderr.strip():
        return False
    if state.returncode != 0:
        die(f"process group {pgid}: ps inspection failed for pid {token}: "
            f"exit {state.returncode}: {state.stderr.strip()}")
        raise
    if state.stderr.strip():
        die(f"process group {pgid}: ps inspection failed for pid {token}: "
            f"unexpected stderr: {state.stderr.strip()}")
        raise
    fields = state.stdout.split()
    if len(fields) == 1:
        # No pgid column. Real `ps -o pgid=,stat=` always prints both
        # columns on success; only stubs answering the old single-field
        # format land here. Never trust the possibly-stale pgrep result
        # alone: confirm membership with getpgid instead.
        stat = fields[0]
        if stat.startswith("Z"):
            return False
        try:
            actual = os.getpgid(int(token))
        except ProcessLookupError:
            return False
        except OSError as exc:
            die(f"process group {pgid}: getpgid inspection failed "
                f"for pid {token}: {exc}")
            raise
        return actual == pgid
    if len(fields) != 2:
        die(f"process group {pgid}: ps inspection failed for pid {token}: "
            f"unparseable output: {state.stdout.strip()!r}")
        raise
    try:
        actual = int(fields[0])
    except ValueError:
        die(f"process group {pgid}: ps inspection failed for pid {token}: "
            f"unparseable pgid: {fields[0]!r}")
        raise
    if actual != pgid:
        # The pid was recycled into another group between enumeration
        # and lookup: not a member of this group.
        return False
    return not fields[1].startswith("Z")


def _live_group_members(pgid: int, timeout: float = INSPECTION_TIMEOUT,
                        cleanup_deadline: float | None = None) -> list[int]:
    """Pids in process group [pgid] that are not zombies.

    Fail closed: only confirmed absence reads as empty — pgrep exit 1
    (no match), or a ps lookup that says the pid is gone (exit 1 with no
    output) or a zombie (Z state). Any inspection failure (a pgrep/ps
    exception or timeout, a pgrep exit other than 0/1 such as exit 3
    "Cannot get process list", any other ps exit code, any ps stderr, or
    an unparseable ps line) raises AuditError naming the failed command,
    so a leaked live descendant can never pass as "group empty". A pid
    counts only if its current pgid is still this group and it is not a
    zombie, so a pid recycled into another group cannot report as a live
    member. When [cleanup_deadline] is set, the whole scan shares that
    aggregate deadline with the surrounding cleanup pass: expiring it
    raises AuditError and fails the run. Callers run group cleanup before
    this raises out of run_checked via the finally block.
    """
    try:
        probe = subprocess.run(["pgrep", "-g", str(pgid)],
                               capture_output=True, text=True, timeout=timeout)
    except (OSError, subprocess.SubprocessError) as exc:
        die(f"process group {pgid}: pgrep inspection failed: {exc}")
        raise
    if probe.returncode == 1:
        return []
    if probe.returncode != 0:
        die(f"process group {pgid}: pgrep inspection failed: "
            f"exit {probe.returncode}: {probe.stderr.strip()}")
        raise
    members = []
    for token in probe.stdout.split():
        if cleanup_deadline is not None and time.monotonic() >= cleanup_deadline:
            die(f"process group {pgid}: cleanup exceeded the "
                f"{CLEANUP_TIMEOUT}s aggregate deadline")
            raise
        if not token.isdigit():
            continue
        if _pid_is_live_member(token, pgid, timeout):
            members.append(int(token))
    return members


def run_checked(argv: list[str], root: Path, label: str) -> subprocess.CompletedProcess[str]:
    require(argv and all(isinstance(token, str) for token in argv),
            f"{label}: command is empty or malformed")
    with tempfile.TemporaryFile() as stdout_file, tempfile.TemporaryFile() as stderr_file:
        proc = subprocess.Popen(
            argv, cwd=root, stdout=stdout_file, stderr=stderr_file,
            start_new_session=True,
        )

        def terminate_group(cleanup_deadline: float) -> None:
            # Always complete bounded cleanup of the whole group first —
            # whether the root is still running or already exited — and
            # only then report. A run whose group still had a live member
            # after the root exited still FAILS (verdict kept), but the
            # members are killed before the failure is raised. Every
            # inspection, wait and sleep shares [cleanup_deadline]: when
            # it expires the run fails instead of hanging.
            def remaining() -> float:
                return cleanup_deadline - time.monotonic()

            def check_deadline() -> None:
                if remaining() <= 0:
                    die(f"{label}: cleanup exceeded the "
                        f"{CLEANUP_TIMEOUT}s aggregate deadline")

            def bounded(seconds: float) -> float:
                return max(0.05, min(seconds, remaining()))

            live_after_exit = False
            inspection_error: AuditError | None = None
            if proc.poll() is not None:
                check_deadline()
                try:
                    live_after_exit = bool(_live_group_members(
                        proc.pid, timeout=bounded(INSPECTION_TIMEOUT),
                        cleanup_deadline=cleanup_deadline))
                except AuditError as exc:
                    inspection_error = exc
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except (ProcessLookupError, PermissionError):
                pass
            else:
                if proc.poll() is None:
                    check_deadline()
                    try:
                        proc.wait(timeout=bounded(0.5))
                    except subprocess.TimeoutExpired:
                        pass
            check_deadline()
            time.sleep(min(0.05, remaining()))
            # SIGKILL the group even when TERM already reaped the root:
            # descendants that outlive the root would otherwise keep
            # running. ESRCH — and the macOS EPERM for a zombie-only or
            # gone group — just mean there is nothing left to signal.
            # Theoretical race: once the root is reaped, the pgid could
            # be recycled before this signal lands on an unrelated group.
            # Accepted (see DEBT-FLAKE-5): skipping the signal would leave
            # real leaked descendants running, which round 4 item 2
            # forbids, and no occurrence was ever observed.
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                pass
            else:
                if proc.poll() is None:
                    check_deadline()
                    try:
                        proc.wait(timeout=bounded(1))
                    except subprocess.TimeoutExpired:
                        pass
            if proc.poll() is None:
                die(f"{label}: command did not exit after SIGKILL")
            check_deadline()
            if inspection_error is not None:
                raise inspection_error
            if _live_group_members(proc.pid, timeout=bounded(INSPECTION_TIMEOUT),
                                   cleanup_deadline=cleanup_deadline):
                die(f"{label}: process group {proc.pid} still has a "
                    f"live member after kill")
            if live_after_exit:
                die(f"{label}: process group {proc.pid} still has a "
                    f"live member after exit")

        previous_handlers: dict[int, Any] = {}

        def interrupted(signum: int, _frame: Any) -> None:
            die(f"{label}: supervisor received signal {signum}")

        for signum in (signal.SIGHUP, signal.SIGINT, signal.SIGTERM):
            previous_handlers[signum] = signal.signal(signum, interrupted)
        deadline = time.monotonic() + PUBLIC_TIMEOUT
        primary_failure: str | None = None
        cleanup_errors: list[str] = []
        try:
            while proc.poll() is None:
                size = (os.fstat(stdout_file.fileno()).st_size +
                        os.fstat(stderr_file.fileno()).st_size)
                if size > MAX_OUTPUT:
                    primary_failure = (f"{label}: command exceeded the "
                                       f"{MAX_OUTPUT}-byte output cap")
                    break
                if time.monotonic() >= deadline:
                    primary_failure = (f"{label}: command timed out after "
                                       f"{PUBLIC_TIMEOUT}s")
                    break
                time.sleep(0.02)
        finally:
            for signum, handler in previous_handlers.items():
                signal.signal(signum, handler)
            try:
                terminate_group(time.monotonic() + CLEANUP_TIMEOUT)
            except AuditError as exc:
                cleanup_errors.append(str(exc))
        stdout_file.seek(0)
        stderr_file.seek(0)
        try:
            stdout = stdout_file.read().decode("utf-8")
            stderr = stderr_file.read().decode("utf-8")
        except UnicodeDecodeError as exc:
            if primary_failure is None:
                primary_failure = f"{label}: command output is not UTF-8: {exc}"
        if primary_failure is None and cleanup_errors:
            # The command's own outcome is the primary context; the
            # cleanup failure is attached to it. The run still fails.
            primary_failure = (
                f"{label}: command exited {proc.returncode} "
                f"(stdout={stdout[:1000]!r} stderr={stderr[:1000]!r})"
            )
        if primary_failure is not None and cleanup_errors:
            die(f"{primary_failure} (cleanup also failed: "
                f"{'; '.join(cleanup_errors)})")
        if primary_failure is not None:
            die(primary_failure)
        if cleanup_errors:
            # Unreachable: any cleanup error sets a primary above, so a
            # bare cleanup failure never passes silently.
            die(f"{label}: cleanup failed: {'; '.join(cleanup_errors)}")
        require(len(stdout.encode()) + len(stderr.encode()) <= MAX_OUTPUT,
                f"{label}: command produced too much output")
        return subprocess.CompletedProcess(argv, proc.returncode, stdout, stderr)


def check_inventory_run(probe: dict[str, Any], root: Path, output_dir: Path,
                        run_number: int) -> bytes:
    source = probe["source"]
    source_path = relative_path(source, root, f"inventory/{probe['id']}.source")
    check_live_source_facts(source_path, probe["source_facts"],
                            f"inventory/{probe['id']}/before-{run_number}")
    command = probe["compile_command"]
    artifact = str(output_dir / f"{probe['id']}-{run_number}.uplc")
    argv = [render(token, source, artifact) for token in command["argv"]]
    label = f"inventory/{probe['id']}/compile-{run_number}"
    result = run_checked(argv, root, label)
    require(result.returncode == command["expected_exit"],
            f"{label}: exit {result.returncode}, expected {command['expected_exit']}\n"
            f"stdout={result.stdout!r}\nstderr={result.stderr!r}")
    check_output_policy(result.stdout, command["stdout"], label + ".stdout")
    check_output_policy(result.stderr, command["stderr"], label + ".stderr")
    actual_names = sorted(path.name for path in output_dir.iterdir() if path.is_file())
    expected_names = sorted(Path(render(template, source, artifact)).name
                            for template in command["expected_files"])
    require(actual_names == expected_names,
            f"{label}: unexpected output files: {actual_names!r}, expected {expected_names!r}")
    output = Path(artifact)
    require(output.is_file() and output.stat().st_size > 0,
            f"{label}: artifact is missing or empty")
    raw = output.read_bytes()
    require(raw, f"{label}: artifact bytes are empty")
    check_live_source_facts(source_path, probe["source_facts"],
                            f"inventory/{probe['id']}/after-{run_number}")
    return raw


def run_inventory_probes(manifest: dict[str, Any], root: Path) -> None:
    project_file = root / "dune-project"
    require(project_file.is_file(),
            "inventory probes require the manager-provided ignored dune-project in the actual worktree")
    build = run_checked(["dune", "build", *CLI_BUILD_TARGETS], root, "inventory/public-cli-build")
    require(build.returncode == 0,
            "inventory/public-cli-build: public CLI build failed\n" +
            (build.stdout + build.stderr)[-12000:])
    seen: set[str] = set()
    for language in manifest["languages"]:
        for probe in language["inventory_probes"]:
            probe_id = probe["id"]
            require(probe_id not in seen, f"inventory: duplicate probe id: {probe_id}")
            seen.add(probe_id)
            first_artifact: bytes | None = None
            for run_number in (1, 2):
                with tempfile.TemporaryDirectory(prefix=f"cabol-parity-{probe_id}-{run_number}-") as directory:
                    output_dir = Path(directory)
                    artifact = check_inventory_run(probe, root, output_dir, run_number)
                    require(output_dir.exists(),
                            f"inventory/{probe_id}: output directory disappeared during probe")
                    if first_artifact is None:
                        first_artifact = artifact
                    else:
                        require(artifact == first_artifact,
                                f"inventory/{probe_id}: two compile artifacts differ byte-for-byte")
                require(not output_dir.exists(),
                        f"inventory/{probe_id}: private output cleanup failed")
            require(first_artifact is not None,
                    f"inventory/{probe_id}: no artifact bytes were returned")
            facts = probe["artifact"]
            require(len(first_artifact) == facts["length"],
                    f"inventory/{probe_id}: artifact length does not match recorded value")
            require(hashlib.sha256(first_artifact).hexdigest() == facts["sha256"],
                    f"inventory/{probe_id}: artifact SHA-256 does not match recorded value")
            version = probe["version_command"]
            version_result = run_checked(version["argv"], root, f"inventory/{probe_id}/version")
            require(version_result.returncode == version["expected_exit"],
                    f"inventory/{probe_id}/version: unexpected exit {version_result.returncode}")
            check_output_policy(version_result.stdout, version["stdout"],
                                f"inventory/{probe_id}/version.stdout")
            check_output_policy(version_result.stderr, version["stderr"],
                                f"inventory/{probe_id}/version.stderr")
            require(probe["route_evidence"]["compile_stdout"] ==
                    probe["compile_command"]["stdout"]["value"],
                    f"inventory/{probe_id}: route evidence changed after validation")


def run_example_probe(probe: dict[str, Any], source: str, root: Path,
                      output_dir: Path, label: str, run_number: int,
                      kind: str) -> dict[str, bytes | str]:
    artifact = str(output_dir / f"{label.replace('/', '-')}-{run_number}.uplc")
    input_path = probe.get("invalid_source", source)
    runtime_input = probe.get("runtime_input", {}).get("path", source)
    argv = [render(token, source, artifact, input_path, runtime_input)
            for token in probe["argv"]]
    result = run_checked(argv, root, label)
    require(result.returncode == probe["expected_exit"],
            f"{label}: exit {result.returncode}, expected {probe['expected_exit']}\n"
            f"stdout={result.stdout!r}\nstderr={result.stderr!r}")
    if kind == "invalid_source":
        require(result.returncode != 0,
                f"{label}: invalid source unexpectedly succeeded")
    elif kind in {"positive", "determinism", "version"}:
        require(result.returncode == 0,
                f"{label}: expected a successful outcome")
    check_output_policy(result.stdout, probe["stdout"], label + ".stdout")
    check_output_policy(result.stderr, probe["stderr"], label + ".stderr")
    combined_output = result.stdout + result.stderr
    if kind in {"positive", "negative"}:
        match = re.search(probe["runtime_pattern"], combined_output, re.S)
        require(match is not None and
                match.group("outcome") == probe["expected_outcome"],
                f"{label}: runtime outcome did not match the declared accept/reject result")
    diagnostic = probe["diagnostic"]
    if diagnostic["outcome"] == "located":
        match = re.search(diagnostic["pattern"], combined_output, re.S)
        require(match is not None,
                f"{label}: located diagnostic pattern did not match live output")
        require(match.group("path") == diagnostic["path"] and
                int(match.group("line")) == diagnostic["line"] and
                int(match.group("column")) == diagnostic["column"] and
                match.group("code") == diagnostic["code"],
                f"{label}: live diagnostic location/code differs from the declaration")
    observed: dict[str, bytes | str] = {}
    expected_paths: list[Path] = []
    streams = {"stdout": result.stdout, "stderr": result.stderr,
               "combined": combined_output}
    for name, facts in probe["observations"].items():
        if facts["kind"] == "file":
            path = Path(render(facts["path"], source, artifact, input_path,
                               runtime_input))
            expected_paths.append(path)
            require(path.is_file(), f"{label}.{name}: observed file is missing")
            raw = path.read_bytes()
            require(len(raw) == facts["bytes"] and
                    hashlib.sha256(raw).hexdigest() == facts["sha256"],
                    f"{label}.{name}: observed file bytes do not match the declaration")
            observed[name] = raw
        else:
            match = re.search(facts["pattern"], streams[facts["stream"]], re.S)
            require(match is not None and match.group("value") == facts["value"],
                    f"{label}.{name}: observed output value differs from the declaration")
            observed[name] = match.group("value")
    actual_paths = sorted(path.resolve() for path in output_dir.iterdir() if path.is_file())
    require(actual_paths == sorted(path.resolve() for path in expected_paths),
            f"{label}: unexpected artifact files: {actual_paths!r}")
    return observed


def run_example_probes(cells: list[dict[str, Any]], root: Path) -> None:
    for cell in cells:
        if cell["state"] != "example":
            continue
        for sample in cell["samples"]:
            source = sample["source_paths"][0]
            source_path = relative_path(source, root, f"example/{sample['id']}.source")
            source_facts = sample["retained_evidence"]["exact_source"]["value"]
            probes = sample["example_probes"]
            vector_kinds = REQUIRED_VECTOR_KINDS[cell["cell"]]
            live_observations: dict[str, dict[str, bytes | str]] = {}
            for name in (*vector_kinds, "invalid_source", "version"):
                kind = vector_kinds.get(name, name)
                with tempfile.TemporaryDirectory(prefix=f"cabol-example-{sample['id']}-{name}-") as directory:
                    output_dir = Path(directory)
                    check_live_source_facts(source_path, source_facts,
                                            f"example/{sample['id']}/{name}/before")
                    if kind in {"positive", "negative"}:
                        input_facts = probes[name]["runtime_input"]
                        input_path = relative_path(input_facts["path"], root,
                                                   f"example/{sample['id']}/{name}.runtime_input")
                        check_live_source_facts(input_path, input_facts,
                                                f"example/{sample['id']}/{name}/input-before")
                    live_observations[name] = run_example_probe(
                        probes[name], source, root, output_dir,
                        f"example/{cell['language']}/{cell['cell']}/{name}", 1, kind)
                    check_live_source_facts(source_path, source_facts,
                                            f"example/{sample['id']}/{name}/after")
                    if kind in {"positive", "negative"}:
                        check_live_source_facts(input_path, input_facts,
                                                f"example/{sample['id']}/{name}/input-after")
                require(not output_dir.exists(),
                        f"example/{sample['id']}/{name}: private output cleanup failed")
            with tempfile.TemporaryDirectory(prefix=f"cabol-example-{sample['id']}-determinism-") as first_dir:
                check_live_source_facts(source_path, source_facts,
                                        f"example/{sample['id']}/determinism-1/before")
                first = run_example_probe(
                    probes["determinism"], source, root, Path(first_dir),
                    f"example/{cell['language']}/{cell['cell']}/determinism-1", 1,
                    "determinism")
                check_live_source_facts(source_path, source_facts,
                                        f"example/{sample['id']}/determinism-1/after")
            require(not Path(first_dir).exists(),
                    f"example/{sample['id']}/determinism-1: private output cleanup failed")
            with tempfile.TemporaryDirectory(prefix=f"cabol-example-{sample['id']}-determinism-") as second_dir:
                check_live_source_facts(source_path, source_facts,
                                        f"example/{sample['id']}/determinism-2/before")
                second = run_example_probe(
                    probes["determinism"], source, root, Path(second_dir),
                    f"example/{cell['language']}/{cell['cell']}/determinism-2", 2,
                    "determinism")
                check_live_source_facts(source_path, source_facts,
                                        f"example/{sample['id']}/determinism-2/after")
            require(not Path(second_dir).exists(),
                    f"example/{sample['id']}/determinism-2: private output cleanup failed")
            require(first == second,
                    f"example/{sample['id']}: determinism observations differ byte-for-byte")
            live_observations["determinism"] = first
            for field, evidence in sample["retained_evidence"].items():
                if field == "exact_source" or evidence["status"] in {"Uncosted", "unavailable"}:
                    continue
                reference = evidence["value"]
                require(reference["observation"] in
                        live_observations[reference["probe"]],
                        f"example/{sample['id']}/{field}: live evidence was not observed")


def markdown(manifest: dict[str, Any], cells: list[dict[str, Any]]) -> str:
    non_examples = [cell for cell in cells if cell["state"] != "example"]
    lines = [
        "<!-- GENERATED FILE: scripts/test/family/check_language_sample_parity.py -->",
        "<!-- Phase 0 inventory only. This is not a completion claim. -->",
        "# Four-language sample-contract parity — Phase 0 inventory",
        "",
        "This file is generated from `test/family/language_sample_parity.json`.",
        ("It records current public sample reality. Required parity is **not complete**."
         if non_examples else
         "It records current public sample reality. All required cells are recorded as `example`; final acceptance still requires independent review."),
        f"`example`: {manifest['state_semantics']['example']}",
        f"`test-only`: {manifest['state_semantics']['test-only']}",
        f"`absent`: {manifest['state_semantics']['absent']}",
        ("The completeness gate is intentionally RED while any required cell is not `example`."
         if non_examples else "The completeness gate is GREEN for the recorded cells."),
        "",
        "## Phase 0 baseline",
        "",
        f"Captured at `{manifest['baseline']['captured_at']}` from base "
        f"`{manifest['baseline']['base_head']}` with "
        f"{manifest['baseline']['registered_worktree_count']} registered worktrees. "
        f"Controller dirt: {manifest['baseline']['controller_dirt']}. "
        f"Active processes: {manifest['baseline']['active_processes']}.",
        "",
        "| Tool | Recorded version |",
        "|---|---|",
        *[f"| {name} | `{version}` |" for name, version in
          manifest["baseline"]["tools"].items()],
        "",
        "| Baseline gate | Timeout | Exit | Recorded fact |",
        "|---|---:|---:|---|",
        *[f"| `{gate['command']}` | {gate['timeout_seconds']}s | {gate['exit']} | {gate['fact']} |"
          for gate in manifest["baseline"]["baseline_gates"]],
        "",
        "## Source census",
        "",
        "| Language | Primary sources | Supplemental family sources | Total sources | Top-level sources | Public example target |",
        "|---|---:|---:|---:|---:|---|",
    ]
    for language in manifest["languages"]:
        discovery = language["source_discovery"]
        lines.append(
            f"| {language['display_name']} | {discovery['recursive_count']} | "
            f"{discovery['supplemental_family_count']} | "
            f"{discovery['total_language_source_count']} | "
            f"{discovery['public_top_level_count']} | `make {discovery['make_target']}` |"
        )
    lines += ["", "## Canonical semantic portfolio", "",
              "Every future `example` cell must execute every vector below; grouped or generic positive/negative probes cannot satisfy completeness.", "",
              "| Cell | Vector | Kind | Required case |", "|---|---|---|---|"]
    for category in CELLS:
        for vector in manifest["required_portfolio"][category]:
            lines.append(
                f"| {category} | `{vector['id']}` | {vector['kind']} | {vector['case']} |")
    lines += ["", "## Independent live inventory probes", "",
              "These probes are source-census checks, not cell-completeness claims. "
              "Each uses the actual worktree, a bounded public CLI command, two private "
              "output directories, exact source/artifact bytes and digests, route output, "
              "and the public version command.", "",
              "| Language | Probe | Source | Compile route |", "|---|---|---|---|"]
    for language in manifest["languages"]:
        for probe in language["inventory_probes"]:
            lines.append(
                f"| {language['display_name']} | `{probe['id']}` | "
                f"`{probe['source']}` | `{probe['route_evidence']['compile_stdout'].rstrip()}` |"
            )
    lines += ["", "## Required 4×4 matrix", "",
              "| Language | Cell | State | Public sample / test-only path | Gap or honest boundary |",
              "|---|---|---|---|---|"]
    for cell in cells:
        sample = cell["samples"][0]
        paths = sample.get("source_paths") or sample.get("test_only_paths") or ["(none)"]
        boundary = (f"{cell['reason']} Gap codes: {', '.join(cell['gaps'])}."
                    if cell["gaps"] else f"Accepted evidence boundary: {cell['reason']}")
        lines.append(
            f"| {cell['language']} | {cell['cell']} | **{cell['state']}** | "
            f"`{', '.join(paths)}` | {boundary} |"
        )
    lines += ["", "## Evidence posture", "",
              "Each cell records exact source, UPLC, map, identity, runtime, cost, Flat, "
              "determinism, selector/version, route, vectors, and checks. `Uncosted`, "
              "`unavailable`, and `test-only` are deliberate evidence states; they are "
              "not converted into green claims. Cell evidence is never promoted from a "
              "test-only state merely because an inventory probe compiled a source.", "",
              "| Capability | Status | Evidence |", "|---|---|---|"]
    for capability in manifest["capabilities"]:
        lines.append(
            f"| {capability['id']} | {capability['status']} | "
            f"`{', '.join(capability['evidence'])}` |"
        )
    lines += ["", ("## Expected completeness RED" if non_examples
                    else "## Recorded completeness GREEN"), ""]
    if non_examples:
        lines.append("The following required cells are not yet public `example` cells:")
        lines.append("")
        for cell in non_examples:
            lines.append(f"- `{cell['language']}/{cell['cell']}` — `{cell['state']}`: "
                         f"{cell['reason']} Missing: {', '.join(cell['gaps'])}.")
    else:
        lines.append("No non-example cells are recorded; this would require a separate final-goal review.")
    lines += ["", "<!-- END GENERATED FILE -->", ""]
    return "\n".join(lines)


def check_generated(manifest: dict[str, Any], cells: list[dict[str, Any]], path: Path) -> None:
    expected = markdown(manifest, cells)
    try:
        actual = path.read_text(encoding="utf-8")
    except OSError as exc:
        die(f"generated view cannot be read: {exc}")
    require(actual == expected, f"generated Markdown is not byte-identical: {path}")


def completeness_report(cells: list[dict[str, Any]]) -> str:
    non_examples = [cell for cell in cells if cell["state"] != "example"]
    lines = [
        ("SAMPLE-PARITY-COMPLETENESS-RED" if non_examples
         else "SAMPLE-PARITY-COMPLETENESS-GREEN"),
        f"required_cells={len(cells)}",
        f"non_example_cells={len(non_examples)}",
    ]
    for cell in non_examples:
        lines.append(
            f"- language={cell['language']} cell={cell['cell']} "
            f"state={cell['state']} gap={cell['reason']} "
            f"missing={','.join(cell['gaps'])}"
        )
    return "\n".join(lines) + "\n"


def run_self_test() -> None:
    base = load_json(MANIFEST)
    with tempfile.TemporaryDirectory(prefix="cabol-sample-parity-self-test-") as directory:
        temp = Path(directory)

        def write_manifest(value: dict[str, Any], name: str) -> Path:
            path = temp / name
            path.write_text(json.dumps(value, indent=2) + "\n", encoding="utf-8")
            return path

        def invoke(*args: str) -> subprocess.CompletedProcess[str]:
            return subprocess.run(
                [sys.executable, str(SCRIPT), *args],
                cwd=Path("/"),
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )

        def expect_failure(value: dict[str, Any], needle: str, name: str,
                           live: bool = False) -> None:
            manifest = write_manifest(value, name + ".json")
            args = (("--audit",) if live else ("--schema-self-test", "--no-probes"))
            result = invoke(*args, "--manifest", str(manifest))
            require(result.returncode != 0, f"self-test {name}: mutation unexpectedly passed")
            require(needle in result.stderr, f"self-test {name}: diagnostic missing: {result.stderr}")

        duplicate = copy.deepcopy(base)
        duplicate["cells"][1]["cell"] = duplicate["cells"][0]["cell"]
        expect_failure(duplicate, "duplicate cell", "duplicate-cell")

        missing = copy.deepcopy(base)
        missing["cells"].pop()
        expect_failure(missing, "expected exactly 16 cells", "missing-cell")

        invalid_state = copy.deepcopy(base)
        invalid_state["cells"][0]["state"] = "green"
        expect_failure(invalid_state, "invalid state", "invalid-state")

        # A test source is admitted only for a test-only cell, and only under
        # test/<language>/fixtures/ (not elsewhere under test/).
        fixture_cell = next(index for index, cell in enumerate(base["cells"])
                            if any(path.startswith(f"test/{cell['language']}/fixtures/")
                                   for sample in cell["samples"]
                                   for path in sample.get("source_paths", [])))
        absent_fixture = copy.deepcopy(base)
        absent_fixture["cells"][fixture_cell]["state"] = "absent"
        expect_failure(absent_fixture, "outside the reviewed language example roots",
                       "test-fixture-source-not-test-only")
        outside_fixtures = copy.deepcopy(base)
        for sample in outside_fixtures["cells"][fixture_cell]["samples"]:
            sample["source_paths"] = ["test/family/locked_fc01/family_vesting_claim.abas"]
        expect_failure(outside_fixtures, "outside the reviewed language example roots",
                       "test-source-outside-fixtures")

        reordered = copy.deepcopy(base)
        reordered["cells"][0], reordered["cells"][1] = reordered["cells"][1], reordered["cells"][0]
        expect_failure(reordered, "canonical language/cell order", "reordered-cells")

        missing_path = copy.deepcopy(base)
        missing_path["cells"][0]["samples"][0]["source_paths"][0] = "examples/pascard/does-not-exist.pascard"
        expect_failure(missing_path, "does not exist", "nonexistent-path")

        missing_supplemental = copy.deepcopy(base)
        missing_supplemental["languages"][0]["source_discovery"]["supplemental_family_sources"].pop()
        expect_failure(missing_supplemental, "supplemental family source inventory",
                       "missing-supplemental-source")

        missing_omission = copy.deepcopy(base)
        missing_omission["languages"][1]["source_discovery"]["expected_omitted_from_public_target"].pop()
        expect_failure(missing_omission, "public-target omission inventory",
                       "missing-public-target-omission")

        duplicate_portfolio = copy.deepcopy(base)
        duplicate_portfolio["required_portfolio"]["FC01"].append(
            copy.deepcopy(duplicate_portfolio["required_portfolio"]["FC01"][0]))
        expect_failure(duplicate_portfolio, "vector order/cardinality",
                       "duplicate-required-vector")

        exact_source_length = copy.deepcopy(base)
        exact_source_length["cells"][0]["samples"][0]["retained_evidence"]["exact_source"]["value"]["bytes"] += 1
        expect_failure(exact_source_length, "source byte length", "exact-source-length")

        example_without_live_probes = copy.deepcopy(base)
        example_without_live_probes["cells"][0]["state"] = "example"
        example_without_live_probes["cells"][0]["gaps"] = []
        example_without_live_probes["cells"][0]["samples"][0]["test_only_paths"] = []
        example_without_live_probes["cells"][0]["samples"][0]["public_command"] = {
            "argv": ["dune", "exec", "--no-build", "--", "pascard", "compile", "{source}", "-o", "{artifact}"],
            "selector": "compile",
            "language_version": "0.1.0-rc1 / surface-v2",
            "expected_exit": 0,
            "output": {"mode": "exact", "value": "stamp=[HOST-FOLD] ok\n"},
            "stderr": {"mode": "regex", "value": ".*"},
            "required_files": ["{artifact}"]
        }
        expect_failure(example_without_live_probes, "every canonical vector", "example-without-probes")

        fake_probe = {
            "argv": ["python3", "-c", "print('eval')", "eval", "{source}"],
            "selector": "eval",
            "language_version": "0.1.0-rc1",
            "expected_exit": 0,
            "expected_outcome": "accept",
            "runtime_pattern": "accept",
            "stdout": {"mode": "exact", "value": "accept\n"},
            "stderr": {"mode": "exact", "value": ""},
            "diagnostic": {"outcome": "none"},
            "observations": {},
        }
        try:
            validate_example_probe(fake_probe, "self-test.fake-probe", REPO,
                                   "positive", "pascard", "0.1.0-rc1")
        except AuditError as exc:
            require("prebuilt public pascard CLI" in str(exc),
                    f"self-test fake probe failed for the wrong reason: {exc}")
        else:
            die("self-test arbitrary example probe unexpectedly passed")

        try:
            validate_runtime_contract(
                {"expected_exit": 0, "runtime_pattern": ".*"},
                "negative", "self-test.wildcard-negative")
        except AuditError as exc:
            require("nonzero exit" in str(exc),
                    f"self-test wildcard negative failed for the wrong reason: {exc}")
        else:
            die("self-test exit-zero wildcard negative unexpectedly passed")

        try:
            validate_runtime_contract(
                {"expected_exit": 1, "runtime_pattern": ".*"},
                "negative", "self-test.wildcard-pattern")
        except AuditError as exc:
            require("anchored" in str(exc),
                    f"self-test wildcard pattern failed for the wrong reason: {exc}")
        else:
            die("self-test wildcard runtime pattern unexpectedly passed")

        try:
            validate_vector_sequence([
                {"id": "mature-claim-accept", "kind": "positive"},
                {"id": "early-claim-reject", "kind": "negative"},
                {"id": "wrong-claim-reject", "kind": "negative"},
                {"id": "wrong-claim-reject", "kind": "negative"},
            ], "FC01", "self-test.duplicate-example-vector")
        except AuditError as exc:
            require("order/cardinality" in str(exc),
                    f"self-test duplicate vector failed for the wrong reason: {exc}")
        else:
            die("self-test duplicate example vector unexpectedly passed")

        repeated_inputs = {
            name: {"runtime_input": {
                "path": "examples/family/vectors/reused.json", "sha256": "0" * 64}}
            for name in REQUIRED_VECTOR_KINDS["FC01"]
        }
        try:
            validate_distinct_runtime_inputs(repeated_inputs, "FC01",
                                             "self-test.reused-input")
        except AuditError as exc:
            require("distinct runtime input" in str(exc),
                    f"self-test reused input failed for the wrong reason: {exc}")
        else:
            die("self-test reused canonical runtime input unexpectedly passed")

        repeated_bytes = {
            name: {"runtime_input": {
                "path": f"examples/family/vectors/{name}.json", "sha256": "0" * 64}}
            for name in REQUIRED_VECTOR_KINDS["FC01"]
        }
        try:
            validate_distinct_runtime_inputs(repeated_bytes, "FC01",
                                             "self-test.reused-bytes")
        except AuditError as exc:
            require("distinct bytes" in str(exc),
                    f"self-test reused bytes failed for the wrong reason: {exc}")
        else:
            die("self-test duplicate runtime input bytes unexpectedly passed")

        outside_invalid = {
            "argv": ["dune", "exec", "--no-build", "--", "pascard", "check",
                     "{invalid_source}"],
            "selector": "check", "language_version": "0.1.0-rc1",
            "invalid_source": "Makefile",
        }
        try:
            validate_example_probe(outside_invalid, "self-test.outside-invalid", REPO,
                                   "invalid_source", "pascard", "0.1.0-rc1")
        except AuditError as exc:
            require("public pascard example file" in str(exc),
                    f"self-test outside invalid source failed for the wrong reason: {exc}")
        else:
            die("self-test outside-language invalid source unexpectedly passed")

        fabricated_location = copy.deepcopy(base)
        fabricated_location["cells"][0]["samples"][0]["vectors"][1]["expected"]["diagnostic"] = {
            "status": "located", "path": "test/pascard/test_vesting_portfolio.ml",
            "line": 1, "column": 1, "code": "fabricated",
        }
        expect_failure(fabricated_location, "cannot claim an unchecked location",
                       "fabricated-test-only-location")

        try:
            validate_example_evidence(
                base["cells"][0]["samples"][0]["retained_evidence"], {},
                "self-test.false-green-evidence")
        except AuditError as exc:
            require("requires live present/observed evidence" in str(exc),
                    f"self-test false-green evidence failed for the wrong reason: {exc}")
        else:
            die("self-test test-only retained evidence unexpectedly passed as example")

        observed_value = copy.deepcopy(base)
        observed_value["languages"][0]["inventory_probes"][0]["route_evidence"]["compile_stdout"] = "mutated"
        expect_failure(observed_value, "route evidence must equal", "observed-value")

        observed_digest = copy.deepcopy(base)
        observed_digest["languages"][0]["inventory_probes"][0]["artifact"]["sha256"] = "0" * 64
        expect_failure(observed_digest, "artifact SHA-256", "observed-digest", live=True)

        observed_length = copy.deepcopy(base)
        observed_length["languages"][0]["inventory_probes"][0]["source_facts"]["length"] += 1
        expect_failure(observed_length, "source length", "observed-length", live=True)

        command_outcome = copy.deepcopy(base)
        command_outcome["languages"][0]["inventory_probes"][0]["compile_command"]["expected_exit"] = 1
        expect_failure(command_outcome, "compile command must expect exit 0", "command-outcome")

        arbitrary_test_command = copy.deepcopy(base)
        arbitrary_test_command["cells"][0]["samples"][0]["test_only_command"]["argv"] = [
            "arbitrary-command", "--fabricate-evidence"]
        expect_failure(arbitrary_test_command, "exactly one reviewed Make target",
                       "arbitrary-test-only-command")

        registry: dict[tuple[str, str], tuple[str, int, str]] = {}
        canonical_a = {
            name: {"runtime_input": {
                "path": f"examples/family/vectors/{name}.json",
                "length": index + 1, "sha256": f"{index + 1:064x}"}}
            for index, name in enumerate(REQUIRED_VECTOR_KINDS["FC01"])
        }
        canonical_b = copy.deepcopy(canonical_a)
        canonical_b["mature-claim-accept"]["runtime_input"]["sha256"] = "f" * 64
        bind_canonical_runtime_inputs(registry, canonical_a, "FC01", "self-test.lang-a")
        try:
            bind_canonical_runtime_inputs(registry, canonical_b, "FC01",
                                          "self-test.lang-b")
        except AuditError as exc:
            require("differs across languages" in str(exc),
                    f"self-test cross-language vector failed for the wrong reason: {exc}")
        else:
            die("self-test divergent cross-language vector unexpectedly passed")

        generated = temp / "generated.md"
        generated.write_text(markdown(base, base["cells"]) + "mutation\n", encoding="utf-8")
        result = invoke("--check-generated", "--manifest", str(MANIFEST), "--generated", str(generated))
        require(result.returncode != 0 and "byte-identical" in result.stderr,
                "self-test generated mismatch did not fail closed")

        result = invoke("--completeness", "--manifest", str(MANIFEST))
        expected = completeness_report(base["cells"])
        require(result.returncode != 0, "self-test completeness unexpectedly passed")
        require(result.stdout == expected,
                f"self-test completeness output drifted:\n{result.stdout!r}\nexpected={expected!r}")

        stale = temp / "stale.md"
        stale.write_text("stale\n", encoding="utf-8")
        result = invoke("--completeness", "--manifest", str(MANIFEST),
                        "--generated", str(stale))
        require(result.returncode == 2 and "not byte-identical" in result.stderr,
                "self-test completeness did not run generated-view audit first")

        all_green = copy.deepcopy(base["cells"])
        for cell in all_green:
            cell["state"] = "example"
            cell["gaps"] = []
        # run_checked cleanup regressions (R1 review): liveness
        # inspection fails closed, and a group with a live member after
        # the root exits is killed first and still fails the run.
        from unittest.mock import patch as mock_patch

        real_run = subprocess.run

        def leaker_command(beat: Path, pidfile: Path) -> list[str]:
            grandchild = (
                "import os, signal, sys, time\n"
                "from pathlib import Path\n"
                "signal.signal(signal.SIGTERM, signal.SIG_IGN)\n"
                "beat = Path(sys.argv[1])\n"
                "for _ in range(2400):\n"
                "    tmp = beat.with_suffix('.new')\n"
                "    tmp.write_text(str(time.monotonic_ns()))\n"
                "    os.replace(tmp, beat)\n"
                "    time.sleep(0.05)\n"
            )
            root = (
                "import subprocess, sys, time\n"
                "from pathlib import Path\n"
                "grandchild = subprocess.Popen(\n"
                f"    [sys.executable, '-c', {grandchild!r}, sys.argv[1]],\n"
                "    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n"
                f"Path({str(pidfile)!r}).write_text(str(grandchild.pid))\n"
                "while not Path(sys.argv[1]).exists():\n"
                "    time.sleep(0.01)\n"
                "print(grandchild.pid, flush=True)\n"
            )
            return [sys.executable, "-c", root, str(beat)]

        leak_beat = temp / "self-test-leak-heartbeat"
        leak_pidfile = temp / "self-test-leak.pid"
        try:
            run_checked(leaker_command(leak_beat, leak_pidfile),
                        temp, "self-test.cleanup-leak")
        except AuditError as exc:
            require("live member after exit" in str(exc),
                    f"self-test leaked descendant failed for the wrong reason: {exc}")
        else:
            die("self-test leaked descendant unexpectedly passed")
        leaked_pid = int(leak_pidfile.read_text(encoding="utf-8").strip())
        before = leak_beat.read_text(encoding="utf-8").strip()
        time.sleep(0.4)
        require(leak_beat.read_text(encoding="utf-8").strip() == before,
                "self-test leaked descendant heartbeat kept advancing after cleanup")
        try:
            os.kill(leaked_pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass

        clean = run_checked([sys.executable, "-c", "pass"],
                            temp, "self-test.clean")
        require(clean.returncode == 0,
                f"self-test clean run_checked failed: {clean.returncode}")

        # ps-error and ps-error-and-EPERM (R2 review): a ps exit other
        # than a confirmed disappearance (exit 1 with no output) is an
        # inspection failure. The run still fails closed after cleanup,
        # including when signal delivery is denied too.
        def ps_error(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "ps":
                return subprocess.CompletedProcess(
                    argv, 2, "", "Cannot get process list")
            return real_run(argv, *args, **kwargs)

        ps_beat = temp / "self-test-ps-error-heartbeat"
        ps_pidfile = temp / "self-test-ps-error.pid"
        with mock_patch.object(subprocess, "run", side_effect=ps_error):
            try:
                run_checked(leaker_command(ps_beat, ps_pidfile),
                            temp, "self-test.ps-error")
            except AuditError as exc:
                require("ps inspection failed" in str(exc),
                        f"self-test ps error failed for the wrong reason: {exc}")
            else:
                die("self-test ps error unexpectedly passed")
        ps_leaked = int(ps_pidfile.read_text(encoding="utf-8").strip())
        ps_before = ps_beat.read_text(encoding="utf-8").strip()
        time.sleep(0.4)
        require(ps_beat.read_text(encoding="utf-8").strip() == ps_before,
                "self-test ps error heartbeat kept advancing after cleanup")
        try:
            os.kill(ps_leaked, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass

        def deny_killpg(pgid: int, sig: int) -> None:
            raise PermissionError("injected EPERM")

        eperm_beat = temp / "self-test-ps-error-eperm-heartbeat"
        eperm_pidfile = temp / "self-test-ps-error-eperm.pid"
        with mock_patch.object(subprocess, "run", side_effect=ps_error), \
                mock_patch.object(os, "killpg", side_effect=deny_killpg):
            try:
                run_checked(leaker_command(eperm_beat, eperm_pidfile),
                            temp, "self-test.ps-error-eperm")
            except AuditError as exc:
                require("ps inspection failed" in str(exc),
                        f"self-test ps error+EPERM failed for the wrong reason: {exc}")
            else:
                die("self-test ps error+EPERM unexpectedly passed")
        # Signals were denied, so only the fail-closed verdict is
        # asserted here; the leaked grandchild is killed directly.
        eperm_leaked = int(eperm_pidfile.read_text(encoding="utf-8").strip())
        try:
            os.kill(eperm_leaked, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass

        def pgrep_error(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "pgrep":
                return subprocess.CompletedProcess(
                    argv, 3, "", "Cannot get process list")
            return real_run(argv, *args, **kwargs)

        with mock_patch.object(subprocess, "run", side_effect=pgrep_error):
            try:
                run_checked([sys.executable, "-c", "pass"],
                            temp, "self-test.pgrep-error")
            except AuditError as exc:
                require("pgrep inspection failed" in str(exc),
                        f"self-test pgrep error failed for the wrong reason: {exc}")
            else:
                die("self-test pgrep error unexpectedly passed")

        def pgrep_timeout(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "pgrep":
                raise subprocess.TimeoutExpired(argv, 10)
            return real_run(argv, *args, **kwargs)

        with mock_patch.object(subprocess, "run", side_effect=pgrep_timeout):
            try:
                run_checked([sys.executable, "-c", "pass"],
                            temp, "self-test.pgrep-timeout")
            except AuditError as exc:
                require("pgrep inspection failed" in str(exc),
                        f"self-test pgrep timeout failed for the wrong reason: {exc}")
            else:
                die("self-test pgrep timeout unexpectedly passed")

        # PID reuse (R2 review): a pid recycled into another group is not
        # a live member of the requested group; a zombie is not live.
        me_pid = os.getpid()
        me_pgid = os.getpgid(me_pid)
        foreign_pgid = me_pgid + 2 ** 30

        def pid_reuse_lookup(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "pgrep":
                return subprocess.CompletedProcess(argv, 0, f"{me_pid}\n", "")
            if argv and argv[0] == "ps":
                return subprocess.CompletedProcess(
                    argv, 0, f"{me_pgid} S\n", "")
            return real_run(argv, *args, **kwargs)

        def zombie_lookup(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "pgrep":
                return subprocess.CompletedProcess(argv, 0, f"{me_pid}\n", "")
            if argv and argv[0] == "ps":
                return subprocess.CompletedProcess(
                    argv, 0, f"{me_pgid} Z+\n", "")
            return real_run(argv, *args, **kwargs)

        with mock_patch.object(subprocess, "run", side_effect=pid_reuse_lookup):
            require(_live_group_members(foreign_pgid) == [],
                    "self-test PID reuse: recycled pid reported as a live member")
            require(_live_group_members(me_pgid) == [me_pid],
                    "self-test PID reuse: same-group live pid missed")
        with mock_patch.object(subprocess, "run", side_effect=zombie_lookup):
            require(_live_group_members(me_pgid) == [],
                    "self-test PID reuse: zombie counted as a live member")

        # Primary-failure preservation (R2 review): a command that fails
        # on its own still reports its own failure first when cleanup
        # inspection also fails; the run still fails.
        def pgrep_broken(argv: Any, *args: Any, **kwargs: Any) -> Any:
            if argv and argv[0] == "pgrep":
                return subprocess.CompletedProcess(
                    argv, 3, "", "Cannot get process list")
            return real_run(argv, *args, **kwargs)

        with mock_patch.object(subprocess, "run", side_effect=pgrep_broken):
            try:
                run_checked([sys.executable, "-c",
                             "import sys; "
                             "print('primary diagnostic', file=sys.stderr); "
                             "sys.exit(7)"],
                            temp, "self-test.exit-7-cleanup-error")
            except AuditError as exc:
                require("exited 7" in str(exc)
                        and "primary diagnostic" in str(exc)
                        and "pgrep inspection failed" in str(exc),
                        f"self-test exit-7 cleanup error hid the primary failure: {exc}")
            else:
                die("self-test exit-7 cleanup error unexpectedly passed")

        with mock_patch.object(subprocess, "run", side_effect=pgrep_broken):
            try:
                run_checked([sys.executable, "-c",
                             "import time; "
                             "print('x' * 3000000, flush=True); "
                             "time.sleep(60)"],
                            temp, "self-test.output-cap-cleanup-error")
            except AuditError as exc:
                require("output cap" in str(exc)
                        and "pgrep inspection failed" in str(exc),
                        f"self-test output-cap cleanup error hid the primary failure: {exc}")
            else:
                die("self-test output-cap cleanup error unexpectedly passed")

        require(completeness_report(all_green).startswith(
            "SAMPLE-PARITY-COMPLETENESS-GREEN\n"),
            "self-test all-example report was mislabeled RED")
        green_view = markdown(base, all_green)
        require("Required parity is **not complete**" not in green_view and
                "## Expected completeness RED" not in green_view and
                "Gap codes:" not in green_view and
                "## Recorded completeness GREEN" in green_view,
                "self-test all-example generated view retained RED/incomplete claims")
    print("language sample parity self-tests: PASS")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--audit", action="store_true")
    mode.add_argument("--completeness", action="store_true")
    mode.add_argument("--generate", action="store_true")
    mode.add_argument("--check-generated", action="store_true")
    mode.add_argument("--self-test", action="store_true")
    mode.add_argument("--schema-self-test", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--manifest", type=Path, default=MANIFEST)
    parser.add_argument("--generated", type=Path, default=GENERATED)
    parser.add_argument("--no-probes", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    try:
        if args.self_test:
            run_self_test()
            return 0
        if args.schema_self_test:
            require(args.no_probes,
                    "schema self-test probe bypass must be explicit")
            manifest = load_json(args.manifest.resolve())
            validate_manifest(manifest, REPO)
            return 0
        require(not args.no_probes,
                "--no-probes is private to --schema-self-test")
        manifest = load_json(args.manifest.resolve())
        root = REPO
        cells = validate_manifest(manifest, root)
        if args.generate:
            args.generated.resolve().write_text(markdown(manifest, cells), encoding="utf-8")
            return 0
        if args.check_generated:
            check_generated(manifest, cells, args.generated.resolve())
            return 0
        run_inventory_probes(manifest, root)
        run_example_probes(cells, root)
        check_generated(manifest, cells, args.generated.resolve())
        if args.completeness:
            report = completeness_report(cells)
            sys.stdout.write(report)
            if any(cell["state"] != "example" for cell in cells):
                return 1
        return 0
    except (AuditError, OSError, subprocess.SubprocessError) as exc:
        print(f"language sample parity audit: ERROR: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
