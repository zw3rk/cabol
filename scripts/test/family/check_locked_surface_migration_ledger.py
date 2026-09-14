#!/usr/bin/env python3
"""Generate and audit the locked-surface source-consumer migration ledger."""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from typing import NamedTuple


LEDGER = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/"
    "migration-ledger.json"
)
OCCURRENCE_AUTHORITY = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/"
    "cardalog-consumer-occurrences.json"
)
OCCURRENCE_AUTHORITY_SHA256 = "1f4a74ca12a5c1d8a62bf087df372aa8180fbf8a5108711938c1b85c96baf796"
OCCURRENCE_CENSUS_COMMIT = "e6827f7ef3aca40b685f08f7de10c36af280540e"
OCCURRENCE_SOURCE_REPORT_SHA256 = "454725f90f8b40108bd29efad806ab40c3241dfaf8b43e7e231957ff8ed77b19"
PREFLIGHT = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/preflight.json"
)
SELF_PATHS = {
    Path("scripts/test/family/check_locked_surface_migration_ledger.py"),
    Path("scripts/test/family/test_locked_surface_migration_ledger.py"),
    LEDGER,
}
SOURCE_EXTENSIONS = {
    ".cabol": "cabol",
    ".cpy": "cabol",
    ".pascard": "pascard",
    ".abas": "adabasic",
    ".clog": "cardalog",
    ".karda": "karda",
}
LANGUAGE_PATTERNS = {
    "cabol": (
        re.compile(rb"IDENTIFICATION\s+DIVISION", re.IGNORECASE),
        re.compile(rb"CONTRACT-ID\.", re.IGNORECASE),
        re.compile(rb"SCRIPT-PURPOSE\.", re.IGNORECASE),
        re.compile(rb"PROCEDURE\s+DIVISION", re.IGNORECASE),
    ),
    "pascard": (
        re.compile(
            rb"^\s*program\s+[A-Za-z][A-Za-z0-9_]*\s*;",
            re.IGNORECASE | re.MULTILINE,
        ),
        re.compile(rb"plutus\s+v3\s*;", re.IGNORECASE),
        re.compile(rb"params\s+[A-Za-z][A-Za-z0-9_]*", re.IGNORECASE),
        re.compile(rb"\bbegin\b", re.IGNORECASE),
    ),
    "adabasic": (
        re.compile(
            rb"^\s*CONTRACT\s+[A-Za-z][A-Za-z0-9_]*",
            re.IGNORECASE | re.MULTILINE,
        ),
        re.compile(rb"TARGET\s+(?:Cardano\.)?PlutusV3", re.IGNORECASE),
        re.compile(rb"\bVALIDATOR\b", re.IGNORECASE),
        re.compile(rb"END\s+VALIDATOR", re.IGNORECASE),
    ),
    "cardalog": (
        re.compile(rb":-", re.IGNORECASE),
        re.compile(rb"\bmodule\s*\(", re.IGNORECASE),
        re.compile(rb"export_validator\s*\(", re.IGNORECASE),
        re.compile(rb"^\s*FACT\s+", re.IGNORECASE | re.MULTILINE),
    ),
    "karda": (
        re.compile(rb"imports\s*:\s*`", re.IGNORECASE),
        re.compile(rb"purpose\s*:\s*`", re.IGNORECASE),
        re.compile(rb"claimLogic\s*:\s*\{\[", re.IGNORECASE),
        re.compile(rb"require\s*\[", re.IGNORECASE),
    ),
}
EXTENSION_REFERENCES = {
    "cabol": re.compile(rb"\.(?:cabol|cpy)\b", re.IGNORECASE),
    "pascard": re.compile(rb"\.pascard\b", re.IGNORECASE),
    "adabasic": re.compile(rb"\.abas\b", re.IGNORECASE),
    "cardalog": re.compile(rb"\.clog\b", re.IGNORECASE),
    "karda": re.compile(rb"\.karda\b", re.IGNORECASE),
}
TEXT_SUFFIXES = {
    ".c",
    ".html",
    ".json",
    ".md",
    ".ml",
    ".mli",
    ".mll",
    ".mly",
    ".py",
    ".sh",
    ".toml",
    ".txt",
    ".yaml",
    ".yml",
}
SCAN_ROOTS = {
    "copybooks",
    "docs",
    "editors",
    "examples",
    "lode",
    "scripts",
    "src",
    "test",
}
ROOT_CONSUMERS = {Path("README.md"), Path("USAGE.md")}
ALL_LANGUAGES = ["adabasic", "cabol", "cardalog", "karda", "pascard"]
EMBEDDED_COMPLETENESS = {
    "complete-source",
    "illustrative-fragment",
    "fragment/reference",
}
EMBEDDED_DISPOSITIONS = {
    "supported-positive",
    "supported-negative",
    "legacy-migration-input",
    "historical-evidence",
    "approved-removal",
}
CORPUS_ROLES = {
    "canonical-family",
    "native-showcase",
    "fixture-only",
    "deprecated-or-duplicate",
    "source-consumer",
}
RECONCILIATION_RESOLUTIONS = {"program", "assembly", "external", "open"}
RECONCILIATION_CLASSIFICATIONS = {"component", "diagnostic", "output", "path", "API"}
RECONCILIATION_NEGATIVE_STATUSES = {
    "negative", "source-negative", "diagnostic-negative", "runtime-negative",
}
RECONCILIATION_OUTCOME_STATUSES = {
    "positive", "source-negative", "diagnostic-negative", "runtime-negative",
}
RECONCILIATION_PHASES = {"source", "check", "compile", "assembly", "runtime", "publish"}
SHARED_FAMILY_CONSUMERS = {
    Path("Makefile"),
    Path("test/family/cell_evidence.json"),
    Path("test/family/cell_review.json"),
    Path("test/family/family_contract_coverage.json"),
    Path("test/family/frozen_semantic_cases.json"),
    Path("test/family/l4_facts_overlay.json"),
    Path("test/family/language_sample_parity.json"),
    Path("test/family/locked_fc01/manifest.json"),
    Path("scripts/test/family/test_common_findlib_link.sh"),
    Path("src/backend/compile.ml"),
}
LANGUAGE_OWNED_ROOTS = {
    "pascard": ("src/pascard/", "test/pascard/", "examples/pascard/"),
    "adabasic": ("src/adabasic/", "test/adabasic/", "examples/adabasic/"),
    "cardalog": ("src/cardalog/", "test/cardalog/", "examples/cardalog/"),
    "karda": ("src/karda/", "test/karda/", "examples/karda/"),
    "cabol": (
        "src/parser/",
        "src/preprocessor/",
        "src/validation/",
        "src/cps/",
        "src/lsp/",
        "editors/vscode/",
        "test/contracts/",
        "test/cps/",
        "test/fixtures/",
        "test/integration/",
        "test/lsp/",
        "test/property/",
        "test/unit/",
    ),
}
CABOL_OWNED_FILES = {
    "src/cabol.ml",
    "src/batch_compile.ml",
    "src/cli_args.ml",
    "src/cli_support.ml",
    "src/common/ast.ml",
    "src/common/ast.mli",
    "src/common/ast_pp.ml",
    "src/common/ast_pp.mli",
    "src/common/type_expansion.ml",
    "src/common/linkage_role.ml",
}
LIVE_LODE_PATHS = {
    Path("lode/ARCHITECTURE.md"),
    Path("lode/DEBT.md"),
    Path("lode/FULL-COMPLETION-STATUS.md"),
    Path("lode/GAPS.md"),
    Path("lode/ROADMAP.md"),
    Path("lode/STATE.md"),
    Path("lode/SUBSTRATE_OVERVIEW.md"),
    Path("lode/language-family/FAMILY-CONTRACT-COVERAGE.md"),
    Path("lode/language-family/LANGUAGE-READINESS.md"),
    Path("lode/language-family/SURFACE-RETIREMENT-POLICY.md"),
}


class Candidate(NamedTuple):
    languages: list[str]
    kind: str
    disposition: str
    corpus_role: str


def _owned_language(path: Path) -> str | None:
    value = path.as_posix()
    if value in CABOL_OWNED_FILES:
        return "cabol"
    for language, roots in LANGUAGE_OWNED_ROOTS.items():
        if any(value.startswith(root) for root in roots):
            return language
    family_match = re.match(
        r"^examples/family/contracts/[^/]+/(pascard|adabasic|cardalog|karda)/",
        value,
    )
    if family_match:
        return family_match.group(1)
    page_match = re.fullmatch(
        r"docs/family-site/(pascard|adabasic|cardalog|karda)\.html", value
    )
    if page_match:
        return page_match.group(1)
    return None


def _excluded(path: Path) -> bool:
    if path in SELF_PATHS:
        return True
    parts = path.parts
    if len(parts) >= 2 and parts[:2] == ("lode", "critical-review"):
        return True
    if len(parts) >= 3 and parts[:3] == ("lode", "language-family", "packages"):
        return True
    if parts[0] == "lode" and path not in LIVE_LODE_PATHS:
        return True
    return False


def _corpus_role(path: Path, kind: str) -> str:
    value = path.as_posix()
    if value.startswith("examples/family/contracts/"):
        return "canonical-family"
    if "/legacy/" in f"/{value}":
        return "deprecated-or-duplicate"
    if "/fixtures/" in f"/{value}":
        return "fixture-only"
    if value.startswith("test/") or value.startswith("scripts/test/"):
        return "fixture-only"
    if value.startswith("examples/") and kind == "source":
        return "native-showcase"
    return "source-consumer"


def _disposition(path: Path) -> str:
    value = path.as_posix()
    if "/legacy/" in f"/{value}":
        return "legacy-migration-input"
    if value == "test/karda/array_showcase_malformed.karda":
        return "supported-negative"
    return "supported-positive"


def _marker_count(language: str, data: bytes) -> int:
    # Host-language literals commonly retain source newlines as ``\\n``.
    # Detection opens a human inventory; it does not claim that replacement is
    # the final extracted program bytes.
    views = (data, data.replace(rb"\n", b"\n"))
    return sum(
        1
        for pattern in LANGUAGE_PATTERNS[language]
        if any(pattern.search(view) for view in views)
    )


def classify_candidate(path: Path, data: bytes) -> Candidate | None:
    if _excluded(path) or not path.parts:
        return None
    if path == Path("Makefile") or path in ROOT_CONSUMERS:
        return Candidate(ALL_LANGUAGES, "consumer", _disposition(path), "source-consumer")
    if path.parts[0] not in SCAN_ROOTS:
        return None
    suffix = path.suffix.lower()
    value = path.as_posix()
    if path in SHARED_FAMILY_CONSUMERS:
        return Candidate(
            ALL_LANGUAGES,
            "consumer",
            _disposition(path),
            _corpus_role(path, "consumer"),
        )
    if (
        (value.startswith("test/golden/") or value.startswith("examples/"))
        and (
            value.endswith(".uplc")
            or value.endswith(".uplc.map")
            or value.endswith(".uplc.map.golden")
        )
    ):
        return Candidate(["cabol"], "artifact", _disposition(path), "fixture-only")
    if value.startswith("test/kernel/fixtures/ox-d04-live-chain/") and suffix in {
        ".cbor",
        ".cborhex",
    }:
        return Candidate(ALL_LANGUAGES, "artifact", _disposition(path), "fixture-only")
    source_language = SOURCE_EXTENSIONS.get(suffix)
    if source_language is not None:
        languages = [source_language]
        kind = "source"
    else:
        owned_language = _owned_language(path)
        if owned_language is not None:
            return Candidate(
                [owned_language],
                "consumer",
                _disposition(path),
                _corpus_role(path, "consumer"),
            )
        if suffix not in TEXT_SUFFIXES or b"\x00" in data:
            return None
        languages = []
        for language in LANGUAGE_PATTERNS:
            marker_count = _marker_count(language, data)
            if EXTENSION_REFERENCES[language].search(data) or marker_count >= 2:
                languages.append(language)
        languages.sort()
        if not languages:
            return None
        kind = "consumer"
    return Candidate(languages, kind, _disposition(path), _corpus_role(path, kind))


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _work_order(owner: str) -> str:
    if owner == "controller":
        anchor = "wo-controller-stage0-r1"
    else:
        anchor = f"wo-{owner}-stage0-r1"
    return (
        "lode/language-family/locked-surface-migration-2026-09-14/"
        f"STAGE0-WORK-ORDERS.md#{anchor}"
    )


def _baseline_behavior(disposition: str) -> str:
    if disposition == "supported-negative":
        return "preserve its stable located parse/check refusal and prove no artifact publication"
    if disposition == "legacy-migration-input":
        return "migrate every supported behavior before retirement; then retain a stable located migration refusal"
    return "preserve approved parse, check, compile, runtime verdict, ABI, and artifact behavior used by this row"


def _evidence_kinds(value: object) -> set[str]:
    if not isinstance(value, list):
        return set()
    return {
        item["kind"]
        for item in value
        if isinstance(item, dict)
        and isinstance(item.get("kind"), str)
        and item["kind"]
    }


def _audit_reconciliation(
    row_id: str, reconciliation: object, programs: object, errors: list[str],
    occurrences: object = None,
) -> None:
    """Audit the generic host/consumer reconciliation schema.

    A reconciliation is deliberately opt-in.  Its sink registry fingerprints
    the producer, consumers resolve to one of four explicit destinations, and
    assemblies name every recipe component in order.  Embedded program links
    are bidirectional so stale IDs and dropped consumers cannot disappear in
    a successful audit.
    """
    prefix = f"{row_id}: reconciliation"
    if not isinstance(reconciliation, dict):
        errors.append(f"{prefix} must be an object")
        return
    registry = reconciliation.get("sink_registry")
    if (
        not isinstance(registry, dict)
        or not isinstance(registry.get("version"), str)
        or not registry["version"]
        or not isinstance(registry.get("sha256"), str)
        or re.fullmatch(r"[0-9a-f]{64}", registry["sha256"]) is None
    ):
        errors.append(f"{prefix} has no sink registry version/hash")
    if isinstance(registry, dict) and isinstance(occurrences, list):
        canonical = json.dumps(
            {"version": registry.get("version"), "occurrences": occurrences},
            sort_keys=True, separators=(",", ":"),
        ).encode("utf-8")
        expected_hash = _sha256(canonical)
        if registry.get("sha256") != expected_hash:
            errors.append(f"{prefix} sink registry hash does not match canonical occurrences")

    consumer_rows = reconciliation.get("consumers")
    if not isinstance(consumer_rows, list) or not consumer_rows:
        errors.append(f"{prefix} consumers must be a list")
        consumer_rows = []
    consumer_ids: set[str] = set()
    consumers_by_program: dict[str, set[str]] = {}
    referenced_assembly_ids: set[str] = set()
    assembly_ids: set[str] = set()
    for consumer in consumer_rows:
        if not isinstance(consumer, dict):
            errors.append(f"{prefix} has a malformed consumer")
            continue
        consumer_id = consumer.get("id")
        resolution = consumer.get("resolution")
        if not isinstance(consumer_id, str) or not consumer_id or consumer_id in consumer_ids:
            errors.append(f"{prefix} has a duplicate or missing consumer id")
        else:
            consumer_ids.add(consumer_id)
        if not isinstance(resolution, dict) or resolution.get("kind") not in RECONCILIATION_RESOLUTIONS:
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has no valid resolution")
        else:
            kind = resolution["kind"]
            target = resolution.get("id")
            if kind in {"program", "assembly"} and (not isinstance(target, str) or not target):
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has no {kind} id")
            if kind == "program" and isinstance(target, str) and isinstance(consumer_id, str):
                consumers_by_program.setdefault(target, set()).add(consumer_id)
                if target.lower().startswith(("label", "path", "diagnostic")):
                    errors.append(f"{prefix} consumer {consumer_id} uses a non-program label")
                if not isinstance(consumer.get("source_evidence"), str) or not consumer["source_evidence"] or not isinstance(consumer.get("compatibility"), str) or not consumer["compatibility"]:
                    errors.append(f"{prefix} consumer {consumer_id} program lacks source evidence/compatibility")
            if kind == "assembly" and isinstance(target, str):
                referenced_assembly_ids.add(target)
                program_id = resolution.get("program_id")
                if isinstance(program_id, str) and isinstance(consumer_id, str):
                    consumers_by_program.setdefault(program_id, set()).add(consumer_id)
            if kind == "open":
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} open resolution is not complete")
            if kind == "external" and not (
                isinstance(consumer.get("reason"), str)
                or isinstance(consumer.get("contract"), str)
            ):
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} needs a reason")
        classifications = consumer.get("classifications")
        if (
            not isinstance(classifications, list)
            or not classifications
            or any(value not in RECONCILIATION_CLASSIFICATIONS for value in classifications)
        ):
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has invalid classifications")
        if (
            not isinstance(consumer.get("source_evidence"), str)
            or not consumer["source_evidence"]
            or not isinstance(consumer.get("compatibility"), str)
            or not consumer["compatibility"]
        ):
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} lacks source evidence/compatibility")
        outcome = consumer.get("outcome")
        if not isinstance(outcome, dict) or outcome.get("status") not in RECONCILIATION_OUTCOME_STATUSES:
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has unknown or omitted outcome")
        if isinstance(outcome, dict) and outcome.get("status") in RECONCILIATION_NEGATIVE_STATUSES:
            if not isinstance(outcome.get("phase"), str) or not outcome["phase"] or not isinstance(outcome.get("assertion"), str) or not outcome["assertion"]:
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} negative outcome lacks phase/assertion")
            if outcome.get("phase") not in RECONCILIATION_PHASES:
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has invalid outcome phase")
        if isinstance(outcome, dict) and outcome.get("status") == "runtime-negative" and consumer.get("disposition", resolution.get("disposition") if isinstance(resolution, dict) else None) != "supported-positive":
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} runtime-negative must be supported-positive")

    assembly_rows = reconciliation.get("assemblies")
    if not isinstance(assembly_rows, list):
        errors.append(f"{prefix} assemblies must be a list")
        assembly_rows = []
    for assembly in assembly_rows:
        if not isinstance(assembly, dict):
            errors.append(f"{prefix} has a malformed assembly")
            continue
        assembly_id = assembly.get("id")
        if not isinstance(assembly_id, str) or not assembly_id or assembly_id in assembly_ids:
            errors.append(f"{prefix} has a duplicate or missing assembly id")
        else:
            assembly_ids.add(assembly_id)
        if not isinstance(assembly.get("recipe"), list) or not assembly["recipe"] or not all(isinstance(value, dict) for value in assembly["recipe"]):
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has no reproducible recipe")
        components = assembly.get("components")
        component_ids: list[str] = []
        if not isinstance(components, list) or not components:
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has no components")
            components = []
        for component in components:
            if not isinstance(component, dict):
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has a malformed component")
                continue
            component_id = component.get("id")
            if not isinstance(component_id, str) or not component_id or component_id in component_ids:
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has duplicate or missing component id")
            else:
                component_ids.append(component_id)
            if not isinstance(component.get("sha256"), str) or re.fullmatch(r"[0-9a-f]{64}", component["sha256"]) is None or isinstance(component.get("bytes"), bool) or not isinstance(component.get("bytes"), int) or component["bytes"] <= 0 or not isinstance(component.get("data"), str):
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} component {component_id or '<unknown>'} lacks hash/bytes")
        component_map = {component.get("id"): component for component in components if isinstance(component, dict)}
        used: list[str] = []
        output = b""
        try:
            for component in components:
                raw = base64.b64decode(component["data"], validate=True)
                if _sha256(raw) != component.get("sha256") or len(raw) != component.get("bytes"):
                    raise ValueError("component bytes do not match")
            for operation in assembly.get("recipe", []):
                op = operation.get("op")
                if op in {"literal", "file"}:
                    component_id = operation["component"]
                    used.append(component_id)
                    raw = base64.b64decode(component_map[component_id]["data"], validate=True)
                    if op == "file" and component_map[component_id].get("kind") != "file":
                        raise ValueError("file component required")
                    output = raw
                elif op == "concat":
                    ids = operation["components"]
                    used.extend(ids)
                    separator = base64.b64decode(operation.get("separator", ""), validate=True)
                    output = separator.join(base64.b64decode(component_map[i]["data"], validate=True) for i in ids)
                elif op == "sprintf":
                    fmt = operation["format"]
                    args = [base64.b64decode(component_map[i]["data"], validate=True).decode("utf-8") for i in operation["args"]]
                    used.extend(operation["args"])
                    output = (fmt % tuple(args)).encode("utf-8")
                elif op == "replace_once":
                    component_id = operation["component"]
                    used.append(component_id)
                    raw = base64.b64decode(component_map[component_id]["data"], validate=True)
                    needle = base64.b64decode(operation["needle"], validate=True)
                    replacement = base64.b64decode(operation["replacement"], validate=True)
                    output = raw.replace(needle, replacement, 1)
                else:
                    raise ValueError("unknown operation")
            if used != component_ids:
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} recipe does not consume components in declared order")
            if _sha256(output) != assembly.get("result_sha256") or len(output) != assembly.get("result_bytes"):
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} replay result hash/bytes mismatch")
        except (KeyError, TypeError, ValueError, UnicodeError, base64.binascii.Error) as error:
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has an unreplayable recipe: {error}")
        if not isinstance(assembly.get("result_sha256"), str) or re.fullmatch(r"[0-9a-f]{64}", assembly["result_sha256"]) is None or isinstance(assembly.get("result_bytes"), bool) or not isinstance(assembly.get("result_bytes"), int) or assembly["result_bytes"] <= 0:
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} lacks reproducible result hash/bytes")

    for target in sorted(referenced_assembly_ids - assembly_ids):
        errors.append(f"{prefix} consumer links stale assembly id {target}")
    for target in sorted(assembly_ids - referenced_assembly_ids):
        errors.append(f"{prefix} orphan assembly {target}")

    if isinstance(programs, list):
        known_programs = {p.get("local_id") for p in programs if isinstance(p, dict) and isinstance(p.get("local_id"), str)}
        for program in programs:
            if not isinstance(program, dict):
                continue
            local_id = program.get("local_id")
            links = program.get("consumer_ids")
            if (
                not isinstance(links, list)
                or len(links) != len({value for value in links if isinstance(value, str)})
                or not all(isinstance(value, str) and value for value in links)
            ):
                errors.append(f"{prefix} program {local_id or '<unknown>'} has invalid consumer links")
                continue
            if any(value not in consumer_ids for value in links):
                errors.append(f"{prefix} program {local_id or '<unknown>'} links a stale consumer id")
            if not links:
                errors.append(f"{prefix} orphan program {local_id or '<unknown>'}")
            if consumers_by_program.get(local_id, set()) != set(links):
                errors.append(f"{prefix} program {local_id or '<unknown>'} consumer linkage is not closed")
        for target in consumers_by_program:
            if target not in known_programs:
                errors.append(f"{prefix} consumer links stale program id {target}")
        program_map = {p.get("local_id"): p for p in programs if isinstance(p, dict)}
        for consumer in consumer_rows:
            if not isinstance(consumer, dict) or not isinstance(consumer.get("resolution"), dict):
                continue
            resolution = consumer["resolution"]
            if resolution.get("kind") == "assembly":
                assembly = next((a for a in assembly_rows if isinstance(a, dict) and a.get("id") == resolution.get("id")), None)
                program_id = resolution.get("program_id")
                if not isinstance(program_id, str) or program_id not in program_map:
                    errors.append(f"{prefix} assembly consumer {consumer.get('id', '<unknown>')} has no resulting program")
                elif assembly is not None and (program_map[program_id].get("sha256") != assembly.get("result_sha256") or program_map[program_id].get("bytes") != assembly.get("result_bytes")):
                    errors.append(f"{prefix} assembly consumer {consumer.get('id', '<unknown>')} program bytes do not match assembly")
            program_id = resolution.get("program_id", resolution.get("id"))
            program = program_map.get(program_id)
            outcome = consumer.get("outcome")
            if isinstance(program, dict) and isinstance(outcome, dict) and outcome.get("status") == "source-negative":
                evidence = _evidence_kinds(program.get("replacement_evidence"))
                if not {"diagnostic", "no-artifact"}.issubset(evidence):
                    errors.append(f"{prefix} source-negative program {program_id} lacks diagnostic/no-artifact evidence")
            elif resolution.get("kind") == "program":
                program = program_map.get(resolution.get("id"))
                if program is None or program.get("sha256") != consumer.get("sha256") or program.get("bytes") != consumer.get("bytes"):
                    errors.append(f"{prefix} direct program consumer {consumer.get('id', '<unknown>')} bytes do not match program")


def _audit_reconciliation_manifest(document: dict[str, object], errors: list[str]) -> None:
    manifest = document.get("reconciliation_manifest")
    if manifest is None:
        return
    if not isinstance(manifest, list):
        errors.append("reconciliation occurrence manifest must be a list")
        return
    rows = {
        row.get("id"): row
        for row in document.get("rows", [])
        if isinstance(row, dict) and isinstance(row.get("id"), str)
    }
    seen: set[str] = set()
    for entry in manifest:
        if not isinstance(entry, dict) or not isinstance(entry.get("row_id"), str):
            errors.append("reconciliation occurrence manifest has malformed row")
            continue
        row_id = entry["row_id"]
        if row_id in seen:
            errors.append(f"reconciliation occurrence manifest duplicates {row_id}")
        seen.add(row_id)
        row = rows.get(row_id)
        occurrences = entry.get("occurrences")
        if row is None:
            errors.append(f"reconciliation occurrence manifest has stale row {row_id}")
        if not isinstance(occurrences, list) or not occurrences:
            errors.append(f"{row_id}: reconciliation occurrence manifest is empty")
        elif row is not None:
            expected_occurrence = {
                "id": row_id, "path": row.get("path"),
                "sha256": row.get("old_sha256"), "bytes": row.get("old_bytes"),
            }
            if occurrences != [expected_occurrence]:
                errors.append(f"{row_id}: reconciliation occurrences do not match pinned source")
            _audit_reconciliation(row_id, row.get("reconciliation"), row.get("embedded_programs", []), errors, occurrences)
    for row_id in seen:
        row = rows.get(row_id)
        if row is not None and "reconciliation" not in row:
            errors.append(f"{row_id}: reconciliation is required by occurrence manifest")


def _authority_digest(data: bytes) -> str:
    return _sha256(data)


def _canonical_registry_digest(authority: dict[str, object]) -> str:
    payload = {
        "sink_registry": authority.get("sink_registry"),
        "occurrences": authority.get("occurrences"),
    }
    return _sha256(json.dumps(payload, sort_keys=True, separators=(",", ":")).encode())


def _authority_occurrence_id(occurrence: dict[str, object]) -> object:
    return occurrence.get("id", occurrence.get("occurrence_id"))


def _authority_sink_map(authority: dict[str, object]) -> dict[str, str]:
    registry = authority.get("sink_registry")
    sinks = registry.get("sinks") if isinstance(registry, dict) else None
    result: dict[str, str] = {}
    if not isinstance(sinks, list):
        return result
    for sink in sinks:
        if not isinstance(sink, dict):
            continue
        sink_id = sink.get("sink_id")
        resolved = sink.get("resolved_callee")
        if isinstance(sink_id, str) and sink_id and isinstance(resolved, str) and resolved:
            result[sink_id] = resolved
    return result


def _validate_authority_occurrence(
    occurrence: object, errors: list[str], sink_map: dict[str, str] | None = None
) -> None:
    if not isinstance(occurrence, dict):
        errors.append("CardaLog occurrence authority has a malformed occurrence")
        return
    required = ("row_id", "host", "resolved_sink", "wrapper_chain", "source_argument", "expected")
    if not isinstance(_authority_occurrence_id(occurrence), str) or not _authority_occurrence_id(occurrence):
        errors.append("CardaLog occurrence authority has an occurrence without a stable id")
    if not all(field in occurrence for field in required):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} lacks required mapping fields")
        return
    host = occurrence["host"]
    host_path = host.get("path") if isinstance(host, dict) else None
    row_id = occurrence.get("row_id")
    top_path = occurrence.get("path")
    if (
        not isinstance(host, dict)
        or not isinstance(host_path, str)
        or not host_path
        or row_id != f"cardalog:{host_path}"
        or (top_path is not None and top_path != host_path)
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid host mapping")
    for span_name in ("host", "expression_span"):
        span = occurrence.get(span_name)
        if not isinstance(span, dict) or not isinstance(span.get("byte_start"), int) or not isinstance(span.get("byte_end"), int) or span["byte_start"] < 0 or span["byte_end"] <= span["byte_start"]:
            errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid {span_name}")
    expression_span = occurrence.get("expression_span")
    if isinstance(host, dict) and isinstance(expression_span, dict):
        host_start, host_end = host.get("byte_start"), host.get("byte_end")
        expression_start = expression_span.get("byte_start")
        expression_end = expression_span.get("byte_end")
        if (
            all(isinstance(value, int) for value in (host_start, host_end, expression_start, expression_end))
            and not (host_start <= expression_start < expression_end <= host_end)
        ):
            errors.append(
                f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} expression span is outside its host"
            )
    if not isinstance(occurrence.get("wrapper_chain"), list) or not occurrence["wrapper_chain"] or not all(isinstance(value, str) and value for value in occurrence["wrapper_chain"]):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid wrapper chain")
    argument = occurrence["source_argument"]
    if not isinstance(argument, (bool, dict)):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid source argument")
    elif isinstance(argument, dict) and not isinstance(argument.get("kind", argument.get("index", argument.get("label"))), (str, int)):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid argument kind/index/label")
    if isinstance(argument, dict) and isinstance(argument.get("span"), dict) and isinstance(host, dict):
        argument_span = argument["span"]
        host_start, host_end = host.get("byte_start"), host.get("byte_end")
        argument_start, argument_end = argument_span.get("byte_start"), argument_span.get("byte_end")
        if (
            not all(isinstance(value, int) for value in (argument_start, argument_end))
            or argument_start < 0
            or argument_end <= argument_start
            or (
                isinstance(host_start, int)
                and isinstance(host_end, int)
                and not (host_start <= argument_start < argument_end <= host_end)
            )
        ):
            errors.append(
                f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid source argument span"
            )
    sink_id = occurrence.get("sink_id")
    if sink_map is not None:
        if not isinstance(sink_id, str) or sink_id not in sink_map:
            errors.append(
                f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} names an unknown sink"
            )
        elif occurrence.get("resolved_sink") != sink_map[sink_id]:
            errors.append(
                f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} resolved sink differs from the registry"
            )
    expected = occurrence["expected"]
    if not isinstance(expected, dict) or expected.get("kind") not in {"program", "assembly", "external", "non-source"}:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid expected resolution")
    elif expected["kind"] == "program" and (
        not isinstance(expected.get("program_ids"), list)
        or not expected["program_ids"]
        or not all(isinstance(value, str) and value for value in expected["program_ids"])
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} program resolution has no program ids")
    elif expected["kind"] == "assembly" and not (
        isinstance(expected.get("assembly_id"), str) and expected["assembly_id"]
        or isinstance(expected.get("assembly_ids"), list)
        and expected["assembly_ids"]
        and all(isinstance(value, str) and value for value in expected["assembly_ids"])
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} assembly resolution has no assembly id")
    elif expected["kind"] == "external" and not (
        isinstance(expected.get("contract"), str) and expected["contract"]
        or isinstance(expected.get("reason"), str) and expected["reason"]
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} external resolution has no contract or reason")
    elif expected["kind"] == "non-source" and not (
        isinstance(expected.get("product_id"), str) and expected["product_id"]
        or isinstance(expected.get("product_ids"), list)
        and expected["product_ids"]
        and all(isinstance(value, str) and value for value in expected["product_ids"])
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} non-source resolution has no product id")


def _load_occurrence_authority(repo: Path) -> tuple[dict[str, object] | None, list[str]]:
    path = repo / OCCURRENCE_AUTHORITY
    if not path.is_file():
        return None, [f"missing CardaLog occurrence authority: {OCCURRENCE_AUTHORITY}"]
    raw = path.read_bytes()
    errors: list[str] = []
    if _authority_digest(raw) != OCCURRENCE_AUTHORITY_SHA256:
        errors.append("CardaLog occurrence authority hash drifted")
    try:
        authority = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None, [*errors, "CardaLog occurrence authority is not valid JSON"]
    if not isinstance(authority, dict):
        return None, [*errors, "CardaLog occurrence authority must be an object"]
    if authority.get("census_commit") != OCCURRENCE_CENSUS_COMMIT:
        errors.append("CardaLog occurrence authority census commit drifted")
    if authority.get("source_report_sha256") != OCCURRENCE_SOURCE_REPORT_SHA256:
        errors.append("CardaLog occurrence authority source report drifted")
    if authority.get("registry_sha256") != _canonical_registry_digest(authority):
        errors.append("CardaLog occurrence authority registry hash drifted or was omitted")
    host = authority.get("host")
    if isinstance(host, dict) and isinstance(host.get("path"), str):
        try:
            pinned = subprocess.run(
                ["git", "show", f"{OCCURRENCE_CENSUS_COMMIT}:{host['path']}"],
                cwd=repo, check=True, capture_output=True,
            ).stdout
            if _sha256(pinned) != host.get("sha256") or len(pinned) != host.get("bytes"):
                errors.append("CardaLog occurrence authority pinned host hash/bytes drifted")
        except subprocess.CalledProcessError:
            errors.append("CardaLog occurrence authority pinned host is missing")
    occurrences = authority.get("occurrences")
    if not isinstance(occurrences, list) or not occurrences:
        errors.append("CardaLog occurrence authority has no occurrences")
    else:
        ids = [_authority_occurrence_id(item) if isinstance(item, dict) else None for item in occurrences]
        if any(not isinstance(identifier, str) or not identifier for identifier in ids):
            errors.append("CardaLog occurrence authority has an invalid occurrence id")
        if len(ids) != len(set(ids)):
            errors.append("CardaLog occurrence authority has duplicate occurrence ids")
        sink_map = _authority_sink_map(authority)
        if not sink_map:
            errors.append("CardaLog occurrence authority has no valid sink registry entries")
        for occurrence in occurrences:
            _validate_authority_occurrence(occurrence, errors, sink_map)
    return authority, errors


def _discovery_method(path: Path, candidate: Candidate, data: bytes) -> str:
    if candidate.kind == "source":
        return "source-extension"
    if candidate.kind == "artifact":
        return "explicit-artifact-inventory"
    if path == Path("Makefile") or path in ROOT_CONSUMERS or path in SHARED_FAMILY_CONSUMERS:
        return "explicit-shared-consumer-inventory"
    if any(
        _marker_count(language, data) >= 2
        for language in candidate.languages
    ):
        return "token-candidate-requires-embedded-program-inventory"
    if _owned_language(path) is not None:
        return "explicit-language-product-inventory"
    return "explicit-source-reference-consumer"


def _git_blob_oid(data: bytes) -> str:
    header = f"blob {len(data)}\0".encode("ascii")
    return hashlib.sha1(header + data).hexdigest()


def build_document(
    files: dict[Path, bytes], reviewed_base: str, census_commit: str | None = None
) -> dict[str, object]:
    census_commit = census_commit or reviewed_base
    rows: list[dict[str, object]] = []
    for path in sorted(files, key=lambda item: item.as_posix()):
        data = files[path]
        candidate = classify_candidate(path, data)
        if candidate is None:
            continue
        owned_language = _owned_language(path)
        shared = candidate.kind != "source" and owned_language is None
        row_languages = ["shared"] if shared else candidate.languages
        for language in row_languages:
            affected_languages = candidate.languages
            owner = "controller" if shared or candidate.kind == "artifact" else language
            row_id = f"{language}:{path.as_posix()}"
            blob_reference = f"git:{census_commit}:{path.as_posix()}"
            discovery_method = _discovery_method(path, candidate, data)
            embedded_status = (
                "open"
                if candidate.kind == "consumer"
                and any(
                    _marker_count(affected, data) >= 2
                    for affected in affected_languages
                )
                else "not-applicable"
            )
            rows.append(
                {
                    "id": row_id,
                    "language": language,
                    "affected_languages": affected_languages,
                    "source_or_consumer": candidate.kind,
                    "discovery_method": discovery_method,
                    "path": path.as_posix(),
                    "old_sha256": _sha256(data),
                    "old_bytes": len(data),
                    "old_git_blob": _git_blob_oid(data),
                    "old_blob_reference": blob_reference,
                    "old_public_route": None,
                    "public_invocation": None,
                    "purpose": None,
                    "abi": None,
                    "behavior": _baseline_behavior(candidate.disposition),
                    "dependencies": [
                        "lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json",
                    ],
                    "replacement_path": path.as_posix(),
                    "replacement_sha256": None,
                    "required_features": [],
                    "required_features_basis": None,
                    "owner": owner,
                    "work_order": _work_order(owner),
                    "baseline_status": "open",
                    "open_dependencies": [
                        {
                            "owner": owner,
                            "work_package": "STAGE0-BASELINE-CENSUS-R3",
                            "row_id": row_id,
                            "question": "Which exact public route, ABI, behavior, and feature set does this pinned source or consumer establish?",
                            "required_evidence": "source-specific route and behavior review, plus a command result when the row is executable",
                            "evidence_source": blob_reference,
                        }
                    ],
                    "embedded_inventory_status": embedded_status,
                    "embedded_inventory_reviews": {},
                    "embedded_programs": [],
                    "baseline_evidence": [
                        {"kind": "git-blob", "reference": blob_reference}
                    ],
                    "replacement_evidence": [],
                    "disposition": candidate.disposition,
                    "disposition_basis": discovery_method,
                    "corpus_role": candidate.corpus_role,
                    "review": [],
                    "approval_reference": None,
                }
            )
    rows.sort(key=lambda row: str(row["id"]))
    ids = [str(row["id"]) for row in rows]
    if len(ids) != len(set(ids)):
        raise ValueError("duplicate migration-ledger row IDs")
    return {
        "schema": "cabol.locked-surface-migration-ledger.v1",
        "reviewed_base": reviewed_base,
        "census_commit": census_commit,
        "scope": "supported in-repository five-language sources and consumers",
        "external_240_row_corpus_in_scope": False,
        "rows": rows,
    }


FROZEN_ROW_FIELDS = {
    "id",
    "language",
    "affected_languages",
    "source_or_consumer",
    "discovery_method",
    "path",
    "old_sha256",
    "old_bytes",
    "old_git_blob",
    "old_blob_reference",
    "owner",
}


def audit_document(document: dict[str, object], *, final: bool = False) -> list[str]:
    errors: list[str] = []
    _audit_reconciliation_manifest(document, errors)
    manifest_ids = {
        entry.get("row_id")
        for entry in document.get("reconciliation_manifest", [])
        if isinstance(entry, dict) and isinstance(entry.get("row_id"), str)
    }
    rows = document.get("rows")
    if not isinstance(rows, list):
        return ["ledger rows must be a list"]
    seen: set[str] = set()
    for index, item in enumerate(rows):
        if not isinstance(item, dict):
            errors.append(f"row {index} is not an object")
            continue
        identifier = item.get("id")
        if not isinstance(identifier, str) or not identifier:
            errors.append(f"row {index} has no stable id")
            continue
        if identifier in seen:
            errors.append(f"duplicate row id: {identifier}")
        seen.add(identifier)
        disposition = item.get("disposition")
        needs_review = disposition not in {
            "supported-positive",
            "supported-negative",
            "legacy-migration-input",
            "historical-evidence",
            "approved-removal",
        }
        unexplained = item.get("corpus_role") not in CORPUS_ROLES
        if needs_review or unexplained:
            reasons: list[str] = []
            if needs_review:
                reasons.append("has no accepted disposition")
            if unexplained:
                reasons.append("corpus role is not one of the accepted roles")
            errors.append(f"{identifier}: {'; '.join(reasons)}")
        baseline_status = item.get("baseline_status")
        if baseline_status not in {"open", "measured"}:
            errors.append(f"{identifier}: invalid baseline_status")
        if baseline_status == "open":
            dependencies = item.get("open_dependencies")
            if not isinstance(dependencies, list) or not dependencies:
                errors.append(f"{identifier}: open baseline has no exact dependency")
            else:
                for dependency in dependencies:
                    if (
                        not isinstance(dependency, dict)
                        or dependency.get("row_id") != identifier
                        or not all(
                            isinstance(dependency.get(field), str)
                            and dependency[field]
                            for field in (
                                "owner", "work_package", "question",
                                "required_evidence", "evidence_source",
                            )
                        )
                    ):
                        errors.append(f"{identifier}: malformed open dependency")
                        break
        for field in (
            "old_public_route",
            "public_invocation",
            "purpose",
            "abi",
            "required_features_basis",
        ):
            if not item.get(field):
                errors.append(f"{identifier}: Stage 0 baseline is missing {field}")
        if not isinstance(item.get("required_features"), list):
            errors.append(f"{identifier}: required_features is not an exact list")
        behavior = item.get("behavior")
        if isinstance(behavior, str) and behavior in {
            _baseline_behavior("supported-positive"),
            _baseline_behavior("supported-negative"),
            _baseline_behavior("legacy-migration-input"),
        }:
            errors.append(f"{identifier}: baseline behavior is still generic")
        baseline_kinds = _evidence_kinds(item.get("baseline_evidence"))
        if not baseline_kinds.difference({"git-blob"}):
            errors.append(f"{identifier}: baseline facts have no review evidence")
        embedded_status = item.get("embedded_inventory_status")
        if embedded_status == "open":
            reviews = item.get("embedded_inventory_reviews")
            reviewed_languages = set(reviews) if isinstance(reviews, dict) else set()
            affected = set(item.get("affected_languages", []))
            missing = sorted(affected - reviewed_languages)
            errors.append(
                f"{identifier}: embedded source programs are not inventoried"
                + (f" for {','.join(missing)}" if missing else "")
            )
        elif embedded_status not in {"not-applicable", "reviewed"}:
            errors.append(f"{identifier}: invalid embedded_inventory_status")
        if embedded_status == "reviewed":
            programs = item.get("embedded_programs")
            reviews = item.get("embedded_inventory_reviews")
            if not isinstance(programs, list) or not isinstance(reviews, dict):
                errors.append(f"{identifier}: malformed embedded inventory")
            else:
                affected = set(item.get("affected_languages", []))
                if set(reviews) != affected:
                    errors.append(
                        f"{identifier}: embedded reviews do not match affected languages"
                    )
                program_ids: set[tuple[str, str]] = set()
                programs_by_language = {language: set() for language in affected}
                for program in programs:
                    scalar_fields = (
                        "local_id", "language", "sha256", "bytes",
                        "completeness", "disposition",
                    )
                    if (
                        not isinstance(program, dict)
                        or not all(program.get(field) for field in scalar_fields)
                        or not isinstance(program.get("required_features"), list)
                    ):
                        errors.append(f"{identifier}: malformed embedded program")
                        break
                    language = program["language"]
                    local_id = program["local_id"]
                    identity = (language, local_id)
                    line_start = program.get("host_line_start")
                    line_end = program.get("host_line_end")
                    if (
                        language not in affected
                        or identity in program_ids
                        or re.fullmatch(r"[0-9a-f]{64}", program["sha256"]) is None
                        or isinstance(program["bytes"], bool)
                        or not isinstance(program["bytes"], int)
                        or program["bytes"] <= 0
                        or isinstance(line_start, bool)
                        or not isinstance(line_start, int)
                        or isinstance(line_end, bool)
                        or not isinstance(line_end, int)
                        or line_start <= 0
                        or line_end < line_start
                        or program["completeness"] not in EMBEDDED_COMPLETENESS
                        or program["disposition"] not in EMBEDDED_DISPOSITIONS
                        or not all(
                            isinstance(feature, str) and feature
                            for feature in program["required_features"]
                        )
                    ):
                        errors.append(f"{identifier}: invalid embedded program evidence")
                        break
                    program_ids.add(identity)
                    programs_by_language[language].add(local_id)
                for language, review in reviews.items():
                    if (
                        not isinstance(review, dict)
                        or review.get("status") != "reviewed"
                        or not isinstance(review.get("finding"), str)
                        or not review["finding"]
                        or not isinstance(review.get("program_ids"), list)
                        or len(review["program_ids"]) != len(set(review["program_ids"]))
                        or not all(
                            isinstance(local_id, str) and local_id
                            for local_id in review["program_ids"]
                        )
                        or set(review["program_ids"])
                        != programs_by_language.get(language, set())
                    ):
                        errors.append(
                            f"{identifier}: malformed embedded review for {language}"
                        )
                if final:
                    for program in programs:
                        if not isinstance(program, dict):
                            continue
                        program_id = program.get("local_id", "<unknown>")
                        program_disposition = program.get("disposition")
                        evidence = _evidence_kinds(
                            program.get("replacement_evidence")
                        )
                        if not program.get("review"):
                            errors.append(
                                f"{identifier}#{program_id}: embedded program has no review evidence"
                            )
                        if program_disposition == "supported-positive":
                            if (
                                re.fullmatch(
                                    r"[0-9a-f]{64}",
                                    str(program.get("replacement_sha256", "")),
                                )
                                is None
                                or not evidence
                            ):
                                errors.append(
                                    f"{identifier}#{program_id}: supported embedded program has no replacement artifact evidence"
                                )
                        elif program_disposition in {
                            "supported-negative", "legacy-migration-input"
                        } and not {"diagnostic", "no-artifact"}.issubset(evidence):
                            errors.append(
                                f"{identifier}#{program_id}: negative embedded program lacks diagnostic/no-artifact evidence"
                            )
                        elif program_disposition == "approved-removal" and (
                            not program.get("approval_reference")
                            or "removal" not in evidence
                        ):
                            errors.append(
                                f"{identifier}#{program_id}: embedded removal lacks approval/evidence"
                            )
        if "reconciliation" in item and identifier not in manifest_ids:
            _audit_reconciliation(
                identifier,
                item.get("reconciliation"),
                item.get("embedded_programs", []),
                errors,
            )
        if final:
            if baseline_status != "measured":
                errors.append(f"{identifier}: baseline is not measured")
            for field in (
                "old_public_route",
                "public_invocation",
                "purpose",
                "abi",
                "behavior",
                "replacement_path",
                "required_features",
                "baseline_evidence",
                "review",
            ):
                if not item.get(field):
                    errors.append(f"{identifier}: final ledger is missing {field}")
            replacement_kinds = _evidence_kinds(item.get("replacement_evidence"))
            if disposition == "supported-positive" and (
                re.fullmatch(
                    r"[0-9a-f]{64}", str(item.get("replacement_sha256", ""))
                )
                is None
                or not replacement_kinds
            ):
                errors.append(
                    f"{identifier}: supported row has no replacement artifact evidence"
                )
            if disposition in {
                "supported-negative", "legacy-migration-input"
            } and not {"diagnostic", "no-artifact"}.issubset(replacement_kinds):
                errors.append(
                    f"{identifier}: negative row lacks diagnostic/no-artifact evidence"
                )
            if disposition == "approved-removal" and not item.get("approval_reference"):
                errors.append(f"{identifier}: approved removal has no approval reference")
            if disposition == "approved-removal" and "removal" not in replacement_kinds:
                errors.append(f"{identifier}: approved removal has no removal evidence")
    return errors


def _tracked_files_at(repo: Path, revision: str) -> dict[Path, bytes]:
    result = subprocess.run(
        [
            "git", "ls-tree", "-rz", revision, "--", "Makefile",
            *sorted(path.as_posix() for path in ROOT_CONSUMERS),
            *sorted(SCAN_ROOTS),
        ],
        cwd=repo,
        check=True,
        capture_output=True,
    )
    entries: list[tuple[Path, str]] = []
    for raw in result.stdout.split(b"\0"):
        if not raw:
            continue
        metadata, raw_path = raw.split(b"\t", 1)
        _mode, object_type, object_id = metadata.decode("ascii").split()
        if object_type != "blob":
            continue
        entries.append((Path(raw_path.decode("utf-8", errors="strict")), object_id))
    if not entries:
        return {}
    batch = subprocess.run(
        ["git", "cat-file", "--batch"],
        cwd=repo,
        check=True,
        input="".join(f"{object_id}\n" for _, object_id in entries).encode("ascii"),
        capture_output=True,
    ).stdout
    files: dict[Path, bytes] = {}
    offset = 0
    for path, object_id in entries:
        end = batch.index(b"\n", offset)
        header = batch[offset:end].decode("ascii").split()
        if len(header) != 3 or header[0] != object_id or header[1] != "blob":
            raise ValueError(f"unexpected git cat-file header for {path}")
        size = int(header[2])
        start = end + 1
        files[path] = batch[start : start + size]
        offset = start + size + 1
    return files


def _reviewed_base(repo: Path) -> str:
    preflight = json.loads((repo / PREFLIGHT).read_text(encoding="utf-8"))
    return str(preflight["controller"]["head"])


def _census_commit(repo: Path) -> str:
    preflight = json.loads((repo / PREFLIGHT).read_text(encoding="utf-8"))
    return str(preflight["migration_census_commit"])


def _encoded(document: dict[str, object]) -> bytes:
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode("utf-8")


def expected_document(repo: Path) -> dict[str, object]:
    census_commit = _census_commit(repo)
    document = build_document(
        _tracked_files_at(repo, census_commit),
        _reviewed_base(repo),
        census_commit,
    )
    document["occurrence_authority_path"] = OCCURRENCE_AUTHORITY.as_posix()
    document["occurrence_authority_sha256"] = OCCURRENCE_AUTHORITY_SHA256
    return document


def merge_evidence(
    expected: dict[str, object], actual: dict[str, object]
) -> dict[str, object]:
    merged = json.loads(json.dumps(expected))
    old_rows = actual.get("rows", [])
    old_by_id = {
        row.get("id"): row
        for row in old_rows
        if isinstance(row, dict) and isinstance(row.get("id"), str)
    }
    for row in merged["rows"]:
        previous = old_by_id.get(row["id"])
        if previous is None:
            continue
        require_new_embedded_review = (
            row.get("embedded_inventory_status") == "open"
            and previous.get("embedded_inventory_status")
            not in {"open", "reviewed"}
        )
        for field, value in previous.items():
            if field not in FROZEN_ROW_FIELDS:
                if require_new_embedded_review and field in {
                    "embedded_inventory_status",
                    "embedded_inventory_reviews",
                    "embedded_programs",
                }:
                    continue
                row[field] = value
    return merged


def validate_document(
    expected: dict[str, object], actual: dict[str, object], *, repo: Path | None = None
) -> list[str]:
    errors: list[str] = []
    for field in (
        "schema", "reviewed_base", "census_commit", "scope",
        "external_240_row_corpus_in_scope",
    ):
        if actual.get(field) != expected.get(field):
            errors.append(f"migration ledger frozen field drifted: {field}")
    for field in ("occurrence_authority_path", "occurrence_authority_sha256"):
        if actual.get(field) != expected.get(field):
            errors.append(f"CardaLog occurrence authority {field} drifted or was omitted")
    expected_rows = expected.get("rows")
    actual_rows = actual.get("rows")
    if not isinstance(expected_rows, list) or not isinstance(actual_rows, list):
        return [*errors, "migration ledger rows must be lists"]
    actual_by_id = {
        row.get("id"): row
        for row in actual_rows
        if isinstance(row, dict) and isinstance(row.get("id"), str)
    }
    if len(actual_by_id) != len(actual_rows):
        errors.append("migration ledger has duplicate or invalid ids")
    expected_ids = {row["id"] for row in expected_rows}
    if set(actual_by_id) != expected_ids:
        errors.append("migration ledger census id set drifted")
        return errors
    authority, authority_errors = _load_occurrence_authority(repo or Path.cwd())
    errors.extend(authority_errors)
    if authority is not None:
        authority_occurrences = authority.get("occurrences", [])
        authority_by_row: dict[str, list[dict[str, object]]] = {}
        linked_by_row: dict[str, list[object]] = {}
        for actual_row_id, actual_row in actual_by_id.items():
            reconciliation = actual_row.get("reconciliation")
            if not isinstance(reconciliation, dict):
                reconciliation = actual_row.get("consumer_reconciliation")
            linked = (
                reconciliation.get("occurrence_ids", reconciliation.get("sink_occurrences"))
                if isinstance(reconciliation, dict)
                else None
            )
            if isinstance(linked, list) and linked:
                linked_by_row[actual_row_id] = linked
        for occurrence in authority_occurrences:
            if not isinstance(occurrence, dict):
                continue
            occurrence_id = occurrence.get("id", occurrence.get("occurrence_id"))
            row_id = occurrence.get("row_id")
            if isinstance(row_id, str):
                authority_by_row.setdefault(row_id, []).append(occurrence)
            row = actual_by_id.get(row_id)
            reconciliation = row.get("reconciliation") if isinstance(row, dict) else None
            if not isinstance(reconciliation, dict) and isinstance(row, dict):
                reconciliation = row.get("consumer_reconciliation")
            ids = None
            if isinstance(reconciliation, dict):
                ids = reconciliation.get("occurrence_ids", reconciliation.get("sink_occurrences"))
            linked_ids = [
                value.get("occurrence_id", value.get("id"))
                if isinstance(value, dict) else value
                for value in ids
            ] if isinstance(ids, list) else None
            if linked_ids is None or linked_ids.count(occurrence_id) != 1:
                errors.append(f"{occurrence.get('row_id')}: authority occurrence {occurrence_id} is unlinked")
        for row_id in sorted(set(authority_by_row) | set(linked_by_row)):
            expected_occurrences = authority_by_row.get(row_id, [])
            linked = linked_by_row.get(row_id, [])
            linked_ids = [value.get("occurrence_id", value.get("id")) if isinstance(value, dict) else value for value in linked] if isinstance(linked, list) else []
            expected_ids = [_authority_occurrence_id(value) for value in expected_occurrences]
            if not all(isinstance(value, str) and value for value in linked_ids):
                errors.append(f"{row_id}: occurrence link set has invalid ids")
            elif sorted(linked_ids) != sorted(expected_ids):
                errors.append(f"{row_id}: occurrence link set differs from authority")
            for linked in linked or []:
                if not isinstance(linked, dict):
                    errors.append(f"{row_id}: occurrence links must retain exact authority records")
                    continue
                wanted = next((value for value in expected_occurrences if _authority_occurrence_id(value) == linked.get("occurrence_id", linked.get("id"))), None)
                if wanted is None:
                    errors.append(f"{row_id}: occurrence mapping is absent from authority")
                elif linked != wanted:
                    errors.append(f"{row_id}: occurrence mapping differs from authority")
    for wanted in expected_rows:
        got = actual_by_id[wanted["id"]]
        for field in FROZEN_ROW_FIELDS:
            if got.get(field) != wanted.get(field):
                errors.append(f"{wanted['id']}: frozen field drifted: {field}")
    return errors


def summary(document: dict[str, object]) -> str:
    rows = document["rows"]
    assert isinstance(rows, list)
    counts: dict[str, int] = {}
    for row in rows:
        assert isinstance(row, dict)
        language = str(row["language"])
        counts[language] = counts.get(language, 0) + 1
    body = ", ".join(f"{key}={counts[key]}" for key in sorted(counts))
    return f"migration ledger rows={len(rows)} ({body})"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--audit", action="store_true")
    parser.add_argument("--stage0-audit", action="store_true")
    args = parser.parse_args(argv)
    repo = args.repo.resolve()
    document = expected_document(repo)
    ledger_path = repo / LEDGER
    if args.write:
        ledger_path.parent.mkdir(parents=True, exist_ok=True)
        if ledger_path.is_file():
            document = merge_evidence(
                document, json.loads(ledger_path.read_text(encoding="utf-8"))
            )
        ledger_path.write_bytes(_encoded(document))
        print(summary(document))
        return 0
    if not ledger_path.is_file():
        print(f"missing migration ledger: {LEDGER}", file=sys.stderr)
        return 1
    actual = json.loads(ledger_path.read_text(encoding="utf-8"))
    validation_errors = validate_document(document, actual, repo=repo)
    if validation_errors:
        for error in validation_errors[:100]:
            print(error, file=sys.stderr)
        return 1
    print(summary(actual))
    if args.audit or args.stage0_audit:
        errors = audit_document(actual, final=args.audit)
        if errors:
            for error in errors[:100]:
                print(error, file=sys.stderr)
            if len(errors) > 100:
                print(f"... {len(errors) - 100} more unresolved rows", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
