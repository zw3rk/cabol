#!/usr/bin/env python3
"""Generate and audit the locked-surface source-consumer migration ledger."""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import tempfile
from pathlib import Path
import re
import subprocess
import sys
from typing import NamedTuple

try:
    import locked_surface_occurrence_schema as occurrence_schema
except ModuleNotFoundError:  # loaded by the unittest module from an absolute path
    import importlib.util
    _schema_spec = importlib.util.spec_from_file_location(
        "locked_surface_occurrence_schema", Path(__file__).with_name("locked_surface_occurrence_schema.py")
    )
    if _schema_spec is None or _schema_spec.loader is None:
        raise
    occurrence_schema = importlib.util.module_from_spec(_schema_spec)
    _schema_spec.loader.exec_module(occurrence_schema)


_UNAVAILABLE = object()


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
OCCURRENCE_CATALOG = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json"
)
OCCURRENCE_CATALOG_SHA256 = "62132f377b6a7bacde02e26d61d2e1cceeee1b37b6ee073b3efe7ef3df188c04"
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


def _stable_string(value: object) -> bool:
    return isinstance(value, str) and bool(value)


def _reject_reconciliation_alias(row_id: object, row: dict[str, object], errors: list[str]) -> None:
    if "consumer_reconciliation" in row:
        errors.append(f"{row_id}: unsupported field consumer_reconciliation; use reconciliation")


def _occurrence_mapping(
    row_id: str, row: dict[str, object], errors: list[str]
) -> list[object] | None:
    """Read the canonical row field and validate its occurrence mapping."""
    _reject_reconciliation_alias(row_id, row, errors)
    if not occurrence_schema.check_reconciliation_fields(row, errors):
        return None
    if "reconciliation" not in row:
        return None
    value = row.get("reconciliation")
    if not isinstance(value, dict):
        errors.append(f"{row_id}: reconciliation must be an object")
        return None
    fields: list[tuple[str, list[object]]] = []
    for field in ("occurrence_ids", "sink_occurrences"):
        if field not in value:
            continue
        mapped = value.get(field)
        if not isinstance(mapped, list):
            errors.append(f"{row_id}: reconciliation.{field} must be a list")
            continue
        fields.append((field, mapped))
    if len(fields) == 2 and fields[0][1] != fields[1][1]:
        errors.append(f"{row_id}: reconciliation occurrence mappings conflict")
    return fields[0][1] if fields else None


def _dependency_ids(row: dict[str, object]) -> set[str]:
    dependencies = row.get("open_dependencies")
    if not isinstance(dependencies, list):
        return set()
    result: set[str] = set()
    for dependency in dependencies:
        if not isinstance(dependency, dict):
            continue
        # row_id is the stable identity of the existing Stage 0 dependency.
        value = dependency.get("id", dependency.get("dependency_id", dependency.get("row_id")))
        if _stable_string(value):
            result.add(value)
    return result


def _mapped_occurrence_id(value: object, errors: list[str], row_id: str) -> object:
    if not isinstance(value, dict):
        return value
    if "id" in value and "occurrence_id" in value and value.get("id") != value.get("occurrence_id"):
        errors.append(f"{row_id}: occurrence mapping id aliases conflict")
    return value.get("occurrence_id", value.get("id"))


def _audit_occurrence_resolutions(
    row_id: str, occurrences: object, open_dependencies: object,
    errors: list[str], *, final: bool,
) -> None:
    if occurrences is None:
        return
    if not isinstance(occurrences, list):
        return
    dependency_ids = _dependency_ids({"open_dependencies": open_dependencies})
    for occurrence in occurrences:
        if not isinstance(occurrence, dict):
            continue
        expected = _resolution_alias(occurrence, errors)
        if not isinstance(expected, dict) or expected.get("kind") != "open-dependency":
            continue
        dependency_id = expected.get("dependency_id")
        occurrence_id = _authority_occurrence_id(occurrence)
        if not _stable_string(dependency_id) or dependency_id not in dependency_ids:
            errors.append(
                f"{row_id}: authority occurrence {occurrence_id} names an unknown open dependency"
            )
        elif final:
            errors.append(
                f"{row_id}: authority occurrence {occurrence_id} open resolution is not complete"
            )


def _resolution_alias(
    occurrence: dict[str, object], errors: list[str]
) -> dict[str, object] | None:
    aliases = [(key, occurrence[key]) for key in ("expected", "expected_resolution") if key in occurrence]
    if not aliases:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has no expected resolution")
        return None
    if any(not isinstance(value, dict) for _, value in aliases):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid expected resolution")
        return None
    if len(aliases) == 2 and aliases[0][1] != aliases[1][1]:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} expected resolution aliases conflict")
    return aliases[0][1]  # type: ignore[return-value]


def _audit_reconciliation(
    row_id: str, reconciliation: object, programs: object, errors: list[str],
    occurrences: object = None,
    open_dependencies: object = None,
    final: bool = False,
    repo: Path | None = None,
    row_context: dict[str, object] | None = None,
) -> None:
    """Audit the generic host/consumer reconciliation schema.

    A reconciliation is deliberately opt-in.  Its sink registry fingerprints
    the producer, consumers resolve to one of four explicit destinations, and
    assemblies name every recipe component in order.  Embedded program links
    are bidirectional so stale IDs and dropped consumers cannot disappear in
    a successful audit.
    """
    prefix = f"{row_id}: reconciliation"
    if row_context is not None:
        _reject_reconciliation_alias(row_id, row_context, errors)
        if not occurrence_schema.check_reconciliation_fields(row_context, errors):
            return
    if isinstance(reconciliation, dict) and reconciliation.get("schema") == occurrence_schema.RECONCILIATION_SCHEMA:
        authority, authority_errors = _load_catalog_authority(repo or Path.cwd(), reconciliation.get("authority_id"))
        errors.extend(authority_errors)
        if authority is None or authority.get("schema") != occurrence_schema.AUTHORITY_SCHEMA:
            errors.append(f"{prefix} has no trusted v2 authority record")
        else:
            context = occurrence_schema.reconciliation_row({**(row_context or {}), "id": row_id}, reconciliation)
            errors.extend(occurrence_schema.audit_reconciliation(
                context, authority,
                final=final,
                trusted_authorities=_catalog_v2_requirements(repo or Path.cwd())[0],
            ))
        if final and isinstance(open_dependencies, list) and open_dependencies:
            errors.append(f"{prefix} has unresolved open dependencies")
        return
    if not isinstance(reconciliation, dict):
        errors.append(f"{prefix} must be an object")
        return
    registry = reconciliation.get("sink_registry")
    _typed_product_registry(reconciliation.get("typed_products"), errors, prefix)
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
            sort_keys=True, separators=(",", ":"), allow_nan=False,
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
        if not _stable_string(consumer_id) or consumer_id in consumer_ids:
            errors.append(f"{prefix} has a duplicate or missing consumer id")
        else:
            consumer_ids.add(consumer_id)
        if not isinstance(resolution, dict) or not _stable_string(resolution.get("kind")) or resolution.get("kind") not in RECONCILIATION_RESOLUTIONS:
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has no valid resolution")
        else:
            kind = resolution["kind"]
            target = resolution.get("id")
            if kind in {"program", "assembly"} and not _stable_string(target):
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has no {kind} id")
            if kind == "program" and _stable_string(target) and _stable_string(consumer_id):
                consumers_by_program.setdefault(target, set()).add(consumer_id)
                if target.lower().startswith(("label", "path", "diagnostic")):
                    errors.append(f"{prefix} consumer {consumer_id} uses a non-program label")
                if not isinstance(consumer.get("source_evidence"), str) or not consumer["source_evidence"] or not isinstance(consumer.get("compatibility"), str) or not consumer["compatibility"]:
                    errors.append(f"{prefix} consumer {consumer_id} program lacks source evidence/compatibility")
            if kind == "assembly" and _stable_string(target):
                referenced_assembly_ids.add(target)
                program_id = resolution.get("program_id")
                if _stable_string(program_id) and _stable_string(consumer_id):
                    consumers_by_program.setdefault(program_id, set()).add(consumer_id)
            if kind == "open":
                dependency_id = resolution.get("dependency_id")
                if not _stable_string(dependency_id):
                    errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} open resolution has no dependency id")
                elif final:
                    errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} open resolution is not complete")
                elif dependency_id not in _dependency_ids({"open_dependencies": open_dependencies}):
                    errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} names an unknown open dependency")
            if kind == "external" and not (
                _stable_string(consumer.get("reason"))
                or _stable_string(consumer.get("contract"))
            ):
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} needs a reason")
        classifications = consumer.get("classifications")
        if (
            not isinstance(classifications, list)
            or not classifications
            or any(
                not _stable_string(value) or value not in RECONCILIATION_CLASSIFICATIONS
                for value in classifications
            )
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
        if not isinstance(outcome, dict) or not _stable_string(outcome.get("status")) or outcome.get("status") not in RECONCILIATION_OUTCOME_STATUSES:
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has unknown or omitted outcome")
        if isinstance(outcome, dict) and _stable_string(outcome.get("status")) and outcome.get("status") in RECONCILIATION_NEGATIVE_STATUSES:
            if not isinstance(outcome.get("phase"), str) or not outcome["phase"] or not isinstance(outcome.get("assertion"), str) or not outcome["assertion"]:
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} negative outcome lacks phase/assertion")
            if not _stable_string(outcome.get("phase")) or outcome.get("phase") not in RECONCILIATION_PHASES:
                errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} has invalid outcome phase")
        if isinstance(outcome, dict) and outcome.get("status") == "runtime-negative" and consumer.get("disposition", resolution.get("disposition") if isinstance(resolution, dict) else None) != "supported-positive":
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} runtime-negative must be supported-positive")
        if final and isinstance(outcome, dict) and _stable_string(outcome.get("status")) and outcome.get("status") in RECONCILIATION_OUTCOME_STATUSES:
            errors.append(f"{prefix} consumer {consumer_id or '<unknown>'} {outcome.get('status')} v1 outcome requires trusted v2 migration")

    assembly_rows = reconciliation.get("assemblies")
    if not isinstance(assembly_rows, list):
        errors.append(f"{prefix} assemblies must be a list")
        assembly_rows = []
    for assembly in assembly_rows:
        if not isinstance(assembly, dict):
            errors.append(f"{prefix} has a malformed assembly")
            continue
        assembly_id = assembly.get("id")
        if not _stable_string(assembly_id) or assembly_id in assembly_ids:
            errors.append(f"{prefix} has a duplicate or missing assembly id")
        else:
            assembly_ids.add(assembly_id)
        recipe = assembly.get("recipe")
        if not isinstance(recipe, list) or not recipe or not all(isinstance(value, dict) for value in recipe):
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} has no reproducible recipe")
            recipe = []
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
            if not isinstance(component.get("sha256"), str) or re.fullmatch(r"[0-9a-f]{64}", component["sha256"]) is None or isinstance(component.get("bytes"), bool) or not isinstance(component.get("bytes"), int) or component["bytes"] < 0 or not isinstance(component.get("data"), str):
                errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} component {component_id or '<unknown>'} lacks hash/bytes")
        component_map = {
            component.get("id"): component
            for component in components
            if isinstance(component, dict) and _stable_string(component.get("id"))
        }
        used: list[str] = []
        output = b""
        try:
            for component in components:
                raw = base64.b64decode(component["data"], validate=True)
                if _sha256(raw) != component.get("sha256") or len(raw) != component.get("bytes"):
                    raise ValueError("component bytes do not match")
            for operation in recipe:
                if not isinstance(operation, dict):
                    raise ValueError("malformed operation")
                op = operation.get("op")
                if not _stable_string(op):
                    raise ValueError("unknown operation")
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
        if not isinstance(assembly.get("result_sha256"), str) or re.fullmatch(r"[0-9a-f]{64}", assembly["result_sha256"]) is None or isinstance(assembly.get("result_bytes"), bool) or not isinstance(assembly.get("result_bytes"), int) or assembly["result_bytes"] < 0:
            errors.append(f"{prefix} assembly {assembly_id or '<unknown>'} lacks reproducible result hash/bytes")

    for target in sorted(referenced_assembly_ids - assembly_ids):
        errors.append(f"{prefix} consumer links stale assembly id {target}")
    for target in sorted(assembly_ids - referenced_assembly_ids):
        errors.append(f"{prefix} orphan assembly {target}")

    if not isinstance(programs, list):
        errors.append(f"{prefix} programs must be a list")
    else:
        known_programs = {p.get("local_id") for p in programs if isinstance(p, dict) and isinstance(p.get("local_id"), str)}
        for program in programs:
            if not isinstance(program, dict):
                continue
            local_id = program.get("local_id")
            if not _stable_string(local_id):
                errors.append(f"{prefix} program {local_id or '<unknown>'} has invalid local id")
                continue
            links = program.get("consumer_ids")
            if (
                not isinstance(links, list)
                or len(links) != len({value for value in links if isinstance(value, str)})
                or not all(isinstance(value, str) and value for value in links)
            ):
                errors.append(f"{prefix} program {local_id or '<unknown>'} has invalid consumer links")
                continue
            if any(not _stable_string(value) or value not in consumer_ids for value in links):
                errors.append(f"{prefix} program {local_id or '<unknown>'} links a stale consumer id")
            if not links:
                errors.append(f"{prefix} orphan program {local_id or '<unknown>'}")
            if consumers_by_program.get(local_id, set()) != set(links):
                errors.append(f"{prefix} program {local_id or '<unknown>'} consumer linkage is not closed")
        for target in consumers_by_program:
            if target not in known_programs:
                errors.append(f"{prefix} consumer links stale program id {target}")
        program_map = {
            p.get("local_id"): p
            for p in programs
            if isinstance(p, dict) and _stable_string(p.get("local_id"))
        }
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
            program = program_map.get(program_id) if _stable_string(program_id) else None
            outcome = consumer.get("outcome")
            if isinstance(program, dict) and isinstance(outcome, dict) and outcome.get("status") == "source-negative":
                evidence = _evidence_kinds(program.get("replacement_evidence"))
                if not {"diagnostic", "no-artifact"}.issubset(evidence):
                    errors.append(f"{prefix} source-negative program {program_id} lacks diagnostic/no-artifact evidence")
            elif resolution.get("kind") == "program":
                resolution_id = resolution.get("id")
                program = program_map.get(resolution_id) if _stable_string(resolution_id) else None
                if program is None or program.get("sha256") != consumer.get("sha256") or program.get("bytes") != consumer.get("bytes"):
                    errors.append(f"{prefix} direct program consumer {consumer.get('id', '<unknown>')} bytes do not match program")


def _audit_reconciliation_manifest(
    document: dict[str, object], errors: list[str], *, final: bool = False,
    repo: Path | None = None,
) -> None:
    manifest = document.get("reconciliation_manifest")
    if manifest is None:
        return
    if not isinstance(manifest, list):
        errors.append("reconciliation occurrence manifest must be a list")
        return
    document_rows = document.get("rows")
    if not isinstance(document_rows, list):
        return
    rows = {
        row.get("id"): row
        for row in document_rows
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
            _reject_reconciliation_alias(row_id, row, errors)
            records = occurrence_schema.reconciliation_records(row, errors)
            expected_occurrence = {
                "id": row_id, "path": row.get("path"),
                "sha256": row.get("old_sha256"), "bytes": row.get("old_bytes"),
            }
            if occurrences != [expected_occurrence]:
                errors.append(f"{row_id}: reconciliation occurrences do not match pinned source")
            if not occurrence_schema.check_reconciliation_fields(row, errors):
                continue
            reconciliation = records[0] if records else None
            _audit_reconciliation(
                row_id, reconciliation, row.get("embedded_programs", []), errors,
                occurrences, row.get("open_dependencies"), final,
                repo,
                row,
            )
    for row_id in seen:
        row = rows.get(row_id)
        if row is not None and "reconciliation" not in row:
            errors.append(f"{row_id}: reconciliation is required by occurrence manifest")


def _authority_digest(data: bytes) -> str:
    return _sha256(data)


def _load_trusted_authority_catalog(repo: Path) -> tuple[dict[str, object] | None, list[str]]:
    path = repo / OCCURRENCE_CATALOG
    if not path.is_file():
        return None, [f"missing trusted occurrence authority catalog: {OCCURRENCE_CATALOG}"]
    catalog, errors = occurrence_schema.load_catalog(path, pinned_sha256=OCCURRENCE_CATALOG_SHA256)
    return (None if errors else catalog), errors


def _load_catalog_authority(repo: Path, authority_id: object, *, validate: bool = True) -> tuple[dict[str, object] | None, list[str]]:
    catalog, errors = _load_trusted_authority_catalog(repo)
    if catalog is None:
        return None, errors
    if not _stable_string(authority_id):
        return None, [*errors, "trusted catalog authority lookup id must be a non-empty string"]
    entries = catalog.get("entries", [])
    entry = next((value for value in entries if isinstance(value, dict) and value.get("authority_id") == authority_id), None)
    if entry is None:
        return None, [*errors, f"trusted catalog has no authority {authority_id}"]
    relative = entry.get("path")
    if not isinstance(relative, str) or not relative:
        return None, [*errors, f"trusted catalog authority {authority_id} has no path"]
    path = repo / relative
    if not path.is_file():
        return None, [*errors, f"trusted catalog authority {authority_id} is missing"]
    raw = path.read_bytes()
    if _sha256(raw) != entry.get("sha256"):
        return None, [*errors, f"trusted catalog authority {authority_id} hash drifted"]
    try:
        authority = occurrence_schema.loads_json(raw.decode("utf-8"))
    except occurrence_schema.DuplicateJsonMember as error:
        return None, [*errors, f"trusted catalog authority {authority_id}: {error}"]
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None, [*errors, f"trusted catalog authority {authority_id} is not valid JSON"]
    if not isinstance(authority, dict):
        return None, [*errors, f"trusted catalog authority {authority_id} is not an object"]
    for field in ("authority_id", "schema", "census_commit", "source_report_sha256"):
        if authority.get(field) != entry.get(field):
            errors.append(f"trusted catalog authority {authority_id} metadata {field} differs")
    catalog_languages = entry.get("languages")
    authority_languages = authority.get("languages")
    catalog_languages_valid = occurrence_schema.validate_languages(catalog_languages, f"catalog {authority_id}", errors)
    authority_languages_valid = occurrence_schema.validate_languages(authority_languages, f"authority {authority_id}", errors)
    if catalog_languages_valid and authority_languages_valid and set(catalog_languages) != set(authority_languages):
        errors.append(f"trusted catalog authority {authority_id} metadata languages differ")
    if entry.get("required_reconciliation_schema") == occurrence_schema.RECONCILIATION_SCHEMA and authority.get("schema") != occurrence_schema.AUTHORITY_SCHEMA:
        errors.append(f"trusted catalog authority {authority_id} v2 adapter has an incompatible authority schema")
    if authority.get("schema") == occurrence_schema.AUTHORITY_SCHEMA and validate:
        # The public loader uses the same complete two-phase context as the
        # catalog audit.  Raw reads above never validate or self-enroll peers.
        trusted, context_errors = _catalog_v2_requirements(repo)
        errors.extend(context_errors)
        authority = trusted.get(authority_id, authority)
    return authority, errors


def _v2_reconciliations(row: dict[str, object], errors: list[str] | None = None) -> list[dict[str, object]]:
    value = occurrence_schema.reconciliation_records(row, errors if errors is not None else [])
    return [
        item for item in value
        if isinstance(item, dict)
        and item.get("schema") == occurrence_schema.RECONCILIATION_SCHEMA
    ]


def _catalog_v2_requirements(
    repo: Path,
) -> tuple[dict[str, dict[str, object]], list[str]]:
    catalog, errors = _load_trusted_authority_catalog(repo)
    if catalog is None:
        return {}, errors
    authorities: dict[str, dict[str, object]] = {}
    entries_by_id: dict[str, dict[str, object]] = {}
    for entry in catalog.get("entries", []):
        if not isinstance(entry, dict) or entry.get("required_reconciliation_schema") != occurrence_schema.RECONCILIATION_SCHEMA:
            continue
        authority_id = entry.get("authority_id")
        authority, authority_errors = _load_catalog_authority(repo, authority_id, validate=False)
        errors.extend(authority_errors)
        if authority is not None and _stable_string(authority_id):
            authorities[authority_id] = authority
            entries_by_id[authority_id] = entry

    # Load all authorities before validation so qualified references resolve
    # against the complete trusted catalog rather than local IDs.
    tracked: dict[Path, bytes] = {}
    expected_rows: set[str] = set()
    census_commits: set[str] = set()
    for authority_id, entry in entries_by_id.items():
        census = entry.get("census_commit")
        if not isinstance(census, str) or not census:
            errors.append(f"trusted catalog authority {authority_id} has no pinned census commit")
            continue
        try:
            if _census_commit(repo) != census:
                errors.append(f"trusted catalog authority {authority_id} census is not bound to preflight")
            reviewed_base = _reviewed_base(repo)
            current = _tracked_files_at(repo, census)
        except occurrence_schema.DuplicateJsonMember as error:
            errors.append(f"trusted catalog authority {authority_id} preflight: {error}")
            continue
        except (OSError, subprocess.CalledProcessError, ValueError, KeyError, TypeError, json.JSONDecodeError, subprocess.TimeoutExpired):
            errors.append(f"trusted catalog authority {authority_id} census source bytes are unavailable")
            continue
        census_commits.add(census)
        if not tracked:
            tracked = current
        elif tracked != current:
            errors.append(f"trusted catalog authorities use different census source trees")
        expected_rows.update(
            str(row.get("id"))
            for row in build_document(current, reviewed_base, census).get("rows", [])
            if isinstance(row, dict) and _stable_string(row.get("id"))
        )
    source_bytes = {path.as_posix(): data for path, data in tracked.items()}
    for authority_id, authority in authorities.items():
        errors.extend(occurrence_schema.validate_authority(
            authority,
            expected_row_ids=expected_rows,
            source_bytes=source_bytes,
            trusted_authorities=authorities,
        ))
    return authorities, errors


def _audit_catalog_mappings(
    rows: list[dict[str, object]], repo: Path, errors: list[str], *, final: bool = False,
) -> None:
    authorities, catalog_errors = _catalog_v2_requirements(repo)
    errors.extend(catalog_errors)
    submitted: dict[tuple[str, str], list[dict[str, object]]] = {}
    for row in rows:
        row_id = row.get("id")
        _reject_reconciliation_alias(row_id, row, errors)
        for reconciliation in _v2_reconciliations(row, errors):
            submitted.setdefault((str(row_id), str(reconciliation.get("authority_id"))), []).append(reconciliation)
            if str(reconciliation.get("authority_id")) not in authorities:
                errors.append(f"{row_id}: v2 authority is not enrolled in trusted catalog")
    for authority_id, authority in authorities.items():
        authority_occurrences = authority.get("occurrences", [])
        if not isinstance(authority_occurrences, list):
            authority_occurrences = []
        required_rows = {
            str(item.get("row_id"))
            for item in authority_occurrences
            if isinstance(item, dict) and _stable_string(item.get("row_id"))
        }
        for row_id in sorted(required_rows):
            matches = submitted.get((row_id, authority_id), [])
            if len(matches) != 1:
                errors.append(f"{row_id}: trusted authority {authority_id} mapping is missing or duplicated")
                continue
            row = next((item for item in rows if item.get("id") == row_id), None)
            if row is not None:
                errors.extend(occurrence_schema.audit_reconciliation(
                    occurrence_schema.reconciliation_row(row, matches[0]), authority, final=final,
                    expected_row_ids={str(item.get("id")) for item in rows if isinstance(item, dict) and isinstance(item.get("id"), str)},
                    trusted_authorities=authorities,
                ))


def _canonical_registry_digest(authority: dict[str, object]) -> str:
    payload = {
        "sink_registry": authority.get("sink_registry"),
        "occurrences": authority.get("occurrences"),
    }
    return _sha256(json.dumps(payload, sort_keys=True, separators=(",", ":"), allow_nan=False).encode())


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
            result.setdefault(sink_id, resolved)
    return result


def _typed_product_registry(
    registry: object, errors: list[str], prefix: str,
    producer_occurrences: object = None,
) -> dict[str, dict[str, object]]:
    products: dict[str, dict[str, object]] = {}
    if registry is None:
        return products
    if not isinstance(registry, list):
        errors.append(f"{prefix} typed_products must be a list")
        return products
    for product in registry:
        if not isinstance(product, dict):
            errors.append(f"{prefix} has a malformed typed product")
            continue
        product_id = product.get("id")
        product_type = product.get("type")
        if not _stable_string(product_id) or product_id in products:
            errors.append(f"{prefix} has a duplicate or missing typed product id")
            continue
        if not _stable_string(product_type):
            errors.append(f"{prefix} typed product {product_id} has no exact type")
        producer = product.get("producer_occurrence_id")
        direct = product.get("direct_construction_evidence")
        has_producer = _stable_string(producer)
        has_direct = (
            _stable_string(direct)
            or isinstance(direct, dict)
            and bool(direct)
        )
        if has_producer == has_direct:
            errors.append(
                f"{prefix} typed product {product_id} needs one producer occurrence or direct-construction evidence"
            )
        if has_producer and isinstance(producer_occurrences, set) and producer not in producer_occurrences:
            errors.append(
                f"{prefix} typed product {product_id} names unknown producer occurrence {producer}"
            )
        products[product_id] = product
    return products


def _validate_typed_product_provenance(
    products: dict[str, dict[str, object]], occurrences: list[object],
    authority: dict[str, object], errors: list[str], prefix: str,
) -> None:
    occurrence_by_id = {
        _authority_occurrence_id(item): item
        for item in occurrences
        if isinstance(item, dict) and _stable_string(_authority_occurrence_id(item))
    }
    registry = authority.get("sink_registry")
    sinks = registry.get("sinks") if isinstance(registry, dict) else None
    result_types: dict[str, str] = {}
    if isinstance(sinks, list):
        for sink in sinks:
            if (
                isinstance(sink, dict)
                and _stable_string(sink.get("sink_id"))
                and _stable_string(sink.get("result_type"))
            ):
                result_types[sink["sink_id"]] = sink["result_type"]
    graph: dict[str, set[str]] = {product_id: set() for product_id in products}
    for product_id, product in products.items():
        producer_id = product.get("producer_occurrence_id")
        if not _stable_string(producer_id):
            continue
        producer = occurrence_by_id.get(producer_id)
        if not isinstance(producer, dict):
            continue
        sink_id = producer.get("sink_id")
        if not _stable_string(sink_id) or result_types.get(sink_id) != product.get("type"):
            errors.append(
                f"{prefix} typed product {product_id} type does not match its producer sink result type"
            )
        expected = producer.get("expected")
        if expected is None:
            expected = producer.get("expected_resolution")
        if isinstance(expected, dict) and expected.get("kind") == "non-source-product":
            for dependency in _resolution_ids(
                expected, "product_id", "product_ids"
            ) or []:
                if dependency in products:
                    graph[product_id].add(dependency)

    visiting: set[str] = set()
    visited: set[str] = set()

    def visit(product_id: str) -> None:
        if product_id in visiting:
            errors.append(f"{prefix} typed product provenance contains a cycle")
            return
        if product_id in visited:
            return
        visiting.add(product_id)
        for dependency in graph[product_id]:
            visit(dependency)
        visiting.remove(product_id)
        visited.add(product_id)

    for product_id in graph:
        visit(product_id)


def _resolution_ids(expected: dict[str, object], singular: str, plural: str) -> list[str] | None:
    values: list[tuple[str, object]] = []
    if singular in expected:
        values.append((singular, expected.get(singular)))
    if plural in expected:
        values.append((plural, expected.get(plural)))
    normalized: list[list[str]] = []
    for field, value in values:
        if field == singular:
            if not _stable_string(value):
                return None
            normalized.append([value])
        elif (
            not isinstance(value, list)
            or not value
            or not all(_stable_string(item) for item in value)
            or len(value) != len(set(value))
        ):
            return None
        else:
            normalized.append(value)
    if not normalized or any(item != normalized[0] for item in normalized[1:]):
        return None
    return normalized[0]


def _validate_authority_occurrence(
    occurrence: object, errors: list[str], sink_map: dict[str, str] | None = None,
    programs: object = _UNAVAILABLE, assemblies: object = _UNAVAILABLE,
    typed_products: object = _UNAVAILABLE,
    open_dependencies: object = _UNAVAILABLE,
    final: bool = False,
) -> None:
    if not isinstance(occurrence, dict):
        errors.append("CardaLog occurrence authority has a malformed occurrence")
        return
    required = ("row_id", "host", "resolved_sink", "wrapper_chain", "source_argument")
    occurrence_id = _authority_occurrence_id(occurrence)
    if "id" in occurrence and "occurrence_id" in occurrence and occurrence.get("id") != occurrence.get("occurrence_id"):
        errors.append("CardaLog occurrence authority occurrence id aliases conflict")
    if not _stable_string(occurrence_id):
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
        if not isinstance(span, dict) or isinstance(span.get("byte_start"), bool) or isinstance(span.get("byte_end"), bool) or not isinstance(span.get("byte_start"), int) or not isinstance(span.get("byte_end"), int) or span["byte_start"] < 0 or span["byte_end"] <= span["byte_start"]:
            errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid {span_name}")
    expression_span = occurrence.get("expression_span")
    if isinstance(host, dict) and isinstance(expression_span, dict):
        host_start = host.get("byte_start") if isinstance(host, dict) else None
        host_end = host.get("byte_end") if isinstance(host, dict) else None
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
    elif isinstance(argument, dict) and (
        not isinstance(argument.get("kind", argument.get("index", argument.get("label"))), (str, int))
        or isinstance(argument.get("kind", argument.get("index", argument.get("label"))), bool)
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid argument kind/index/label")
    if isinstance(argument, dict) and "span" in argument:
        argument_span = argument.get("span")
        host_start = host.get("byte_start") if isinstance(host, dict) else None
        host_end = host.get("byte_end") if isinstance(host, dict) else None
        argument_start = argument_span.get("byte_start") if isinstance(argument_span, dict) else None
        argument_end = argument_span.get("byte_end") if isinstance(argument_span, dict) else None
        if (
            not all(isinstance(value, int) and not isinstance(value, bool) for value in (argument_start, argument_end))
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
    expected = _resolution_alias(occurrence, errors)
    if expected is None or not _stable_string(expected.get("kind")) or expected.get("kind") not in {
        "program", "assembly", "external", "non-source-product", "open-dependency"
    }:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} has invalid expected resolution")
    elif expected["kind"] == "program" and (
        _resolution_ids(expected, "program_id", "program_ids") is None
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} program resolution has no program ids")
    elif expected["kind"] == "assembly" and _resolution_ids(expected, "assembly_id", "assembly_ids") is None:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} assembly resolution has no assembly id")
    elif expected["kind"] == "external" and not (
        isinstance(expected.get("contract"), str) and expected["contract"]
        or isinstance(expected.get("reason"), str) and expected["reason"]
    ):
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} external resolution has no contract or reason")
    elif expected["kind"] == "non-source-product" and _resolution_ids(expected, "product_id", "product_ids") is None:
        errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} non-source resolution has no product id")
    elif expected["kind"] == "open-dependency":
        dependency_id = expected.get("dependency_id")
        if not _stable_string(dependency_id):
            errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} open resolution has no dependency id")
        elif final:
            errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} open resolution is not complete")
        elif open_dependencies is not _UNAVAILABLE and dependency_id not in _dependency_ids({"open_dependencies": open_dependencies}):
            errors.append(f"CardaLog occurrence authority occurrence {_authority_occurrence_id(occurrence)} names an unknown open dependency")

    if expected is not None and _stable_string(expected.get("kind")):
        kind = expected["kind"]
        if kind == "program" and programs is not _UNAVAILABLE:
            if not isinstance(programs, list):
                errors.append(f"CardaLog occurrence authority occurrence {occurrence_id} has no valid program registry")
            program_items = programs if isinstance(programs, list) else []
            known = {item.get("local_id") for item in program_items if isinstance(item, dict) and _stable_string(item.get("local_id"))}
            for target in _resolution_ids(expected, "program_id", "program_ids") or []:
                if target not in known:
                    errors.append(f"CardaLog occurrence authority occurrence {occurrence_id} names unknown program id {target}")
        if kind == "assembly" and assemblies is not _UNAVAILABLE:
            if not isinstance(assemblies, list):
                errors.append(f"CardaLog occurrence authority occurrence {occurrence_id} has no valid assembly registry")
            assembly_items = assemblies if isinstance(assemblies, list) else []
            known = {item.get("id") for item in assembly_items if isinstance(item, dict) and _stable_string(item.get("id"))}
            for target in _resolution_ids(expected, "assembly_id", "assembly_ids") or []:
                if target not in known:
                    errors.append(f"CardaLog occurrence authority occurrence {occurrence_id} names unknown assembly id {target}")
        if kind == "non-source-product" and typed_products is not _UNAVAILABLE:
            known_products = (
                typed_products
                if isinstance(typed_products, dict)
                else _typed_product_registry(typed_products, errors, "CardaLog occurrence authority")
                if isinstance(typed_products, list)
                else {}
            )
            for target in _resolution_ids(expected, "product_id", "product_ids") or []:
                if target not in known_products:
                    errors.append(f"CardaLog occurrence authority occurrence {occurrence_id} names unknown product id {target}")
                elif known_products[target].get("producer_occurrence_id") == occurrence_id:
                    errors.append(
                        f"CardaLog occurrence authority occurrence {occurrence_id} cannot consume a product it produces"
                    )


def _load_occurrence_authority(repo: Path) -> tuple[dict[str, object] | None, list[str]]:
    path = repo / OCCURRENCE_AUTHORITY
    if not path.is_file():
        return None, [f"missing CardaLog occurrence authority: {OCCURRENCE_AUTHORITY}"]
    raw = path.read_bytes()
    errors: list[str] = []
    catalog, catalog_errors = _load_trusted_authority_catalog(repo)
    errors.extend(catalog_errors)
    if catalog is not None:
        entries = catalog.get("entries", [])
        matching = [entry for entry in entries if isinstance(entry, dict) and entry.get("path") == OCCURRENCE_AUTHORITY.as_posix()]
        if not matching or matching[0].get("sha256") != OCCURRENCE_AUTHORITY_SHA256:
            errors.append("trusted catalog does not pin the accepted CardaLog authority")
    if _authority_digest(raw) != OCCURRENCE_AUTHORITY_SHA256:
        errors.append("CardaLog occurrence authority hash drifted")
    try:
        authority = occurrence_schema.loads_json(raw.decode("utf-8"))
    except occurrence_schema.DuplicateJsonMember as error:
        return None, [*errors, f"CardaLog occurrence authority: {error}"]
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None, [*errors, "CardaLog occurrence authority is not valid JSON"]
    if not isinstance(authority, dict):
        return None, [*errors, "CardaLog occurrence authority must be an object"]
    if catalog is not None and matching:
        entry = matching[0]
        if entry.get("schema") != authority.get("schema"):
            errors.append("trusted catalog authority schema differs from authority bytes")
        if entry.get("required_reconciliation_schema") != "cabol.family.reconciliation/v1":
            errors.append("accepted CardaLog v1 authority has an invalid adapter requirement")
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
        valid_ids = [identifier for identifier in ids if _stable_string(identifier)]
        if len(valid_ids) != len(ids):
            errors.append("CardaLog occurrence authority has an invalid occurrence id")
        if len(valid_ids) != len(set(valid_ids)):
            errors.append("CardaLog occurrence authority has duplicate occurrence ids")
        registry = authority.get("sink_registry")
        sinks = registry.get("sinks") if isinstance(registry, dict) else None
        if not isinstance(sinks, list) or not sinks:
            errors.append("CardaLog occurrence authority has no valid sink registry entries")
        else:
            seen_sinks: dict[str, str] = {}
            for sink in sinks:
                sink_id = sink.get("sink_id") if isinstance(sink, dict) else None
                resolved = sink.get("resolved_callee") if isinstance(sink, dict) else None
                if not _stable_string(sink_id) or not _stable_string(resolved):
                    errors.append("CardaLog occurrence authority has a malformed sink registry entry")
                    continue
                if sink_id in seen_sinks:
                    errors.append(f"CardaLog occurrence authority has duplicate sink id {sink_id}")
                else:
                    seen_sinks[sink_id] = resolved
        sink_map = _authority_sink_map(authority)
        authority_products = (
            _typed_product_registry(
                authority.get("typed_products"), errors,
                "CardaLog occurrence authority", set(valid_ids),
            )
            if "typed_products" in authority
            else {}
        )
        _validate_typed_product_provenance(
            authority_products, occurrences, authority, errors,
            "CardaLog occurrence authority",
        )
        for occurrence in occurrences:
            _validate_authority_occurrence(
                occurrence, errors, sink_map,
                typed_products=authority_products,
            )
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


def audit_document(document: dict[str, object], *, final: bool = False, repo: Path | None = None) -> list[str]:
    errors, rows = occurrence_schema.validate_row_inventory(document.get("rows"))
    if errors:
        return errors
    mapping_rows = rows
    _audit_catalog_mappings(mapping_rows, repo or Path.cwd(), errors, final=final)
    _audit_reconciliation_manifest(document, errors, final=final, repo=repo)
    manifest = document.get("reconciliation_manifest")
    manifest_entries = manifest if isinstance(manifest, list) else []
    manifest_ids = {
        entry.get("row_id")
        for entry in manifest_entries
        if isinstance(entry, dict) and isinstance(entry.get("row_id"), str)
    }
    seen: set[str] = set()
    for item in rows:
        identifier = item.get("id")
        if identifier in seen:
            errors.append(f"duplicate row id: {identifier}")
        seen.add(identifier)
        occurrence_mapping = _occurrence_mapping(identifier, item, errors)
        _audit_occurrence_resolutions(
            identifier, occurrence_mapping, item.get("open_dependencies"),
            errors, final=final,
        )
        disposition = item.get("disposition")
        needs_review = not _stable_string(disposition) or disposition not in {
            "supported-positive",
            "supported-negative",
            "legacy-migration-input",
            "historical-evidence",
            "approved-removal",
        }
        unexplained = not _stable_string(item.get("corpus_role")) or item.get("corpus_role") not in CORPUS_ROLES
        if needs_review or unexplained:
            reasons: list[str] = []
            if needs_review:
                reasons.append("has no accepted disposition")
            if unexplained:
                reasons.append("corpus role is not one of the accepted roles")
            errors.append(f"{identifier}: {'; '.join(reasons)}")
        baseline_status = item.get("baseline_status")
        if not _stable_string(baseline_status) or baseline_status not in {"open", "measured"}:
            errors.append(f"{identifier}: invalid baseline_status")
        dependencies = item.get("open_dependencies")
        if baseline_status == "open" and (
            not isinstance(dependencies, list) or not dependencies
        ):
            errors.append(f"{identifier}: open baseline has no exact dependency")
        if isinstance(dependencies, list) and dependencies:
            if final:
                errors.append(f"{identifier}: final ledger has unresolved open dependencies")
            for dependency in dependencies:
                dependency_id = (
                    dependency.get("id", dependency.get("dependency_id", dependency.get("row_id")))
                    if isinstance(dependency, dict)
                    else None
                )
                if (
                    not isinstance(dependency, dict)
                    or not _stable_string(dependency_id)
                    or dependency.get("row_id") != identifier
                    or not all(
                        _stable_string(dependency.get(field))
                        for field in (
                            "owner", "work_package", "question",
                            "required_evidence", "evidence_source",
                        )
                    )
                ):
                    errors.append(f"{identifier}: malformed open dependency")
                    break
        elif dependencies is not None and not isinstance(dependencies, list):
            errors.append(f"{identifier}: open_dependencies must be a list")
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
            affected_values = item.get("affected_languages", [])
            affected = set(affected_values) if isinstance(affected_values, list) and all(_stable_string(value) for value in affected_values) else set()
            missing = sorted(affected - reviewed_languages)
            errors.append(
                f"{identifier}: embedded source programs are not inventoried"
                + (f" for {','.join(missing)}" if missing else "")
            )
        elif not _stable_string(embedded_status) or embedded_status not in {"not-applicable", "reviewed"}:
            errors.append(f"{identifier}: invalid embedded_inventory_status")
        if embedded_status == "reviewed":
            programs = item.get("embedded_programs")
            reviews = item.get("embedded_inventory_reviews")
            if not isinstance(programs, list) or not isinstance(reviews, dict):
                errors.append(f"{identifier}: malformed embedded inventory")
            else:
                affected_values = item.get("affected_languages", [])
                affected = set(affected_values) if isinstance(affected_values, list) and all(_stable_string(value) for value in affected_values) else set()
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
                        or not all(program.get(field) is not None and program.get(field) != "" for field in scalar_fields)
                        or not isinstance(program.get("required_features"), list)
                    ):
                        errors.append(f"{identifier}: malformed embedded program")
                        break
                    language = program["language"]
                    local_id = program["local_id"]
                    if not _stable_string(language) or not _stable_string(local_id):
                        errors.append(f"{identifier}: invalid embedded program evidence")
                        continue
                    identity = (language, local_id)
                    line_start = program.get("host_line_start")
                    line_end = program.get("host_line_end")
                    if (
                        language not in affected
                        or identity in program_ids
                        or not isinstance(program["sha256"], str)
                        or re.fullmatch(r"[0-9a-f]{64}", program["sha256"]) is None
                        or isinstance(program["bytes"], bool)
                        or not isinstance(program["bytes"], int)
                        or program["bytes"] < 0
                        or isinstance(line_start, bool)
                        or not isinstance(line_start, int)
                        or isinstance(line_end, bool)
                        or not isinstance(line_end, int)
                        or line_start <= 0
                        or line_end < line_start
                        or not _stable_string(program["completeness"])
                        or program["completeness"] not in EMBEDDED_COMPLETENESS
                        or not _stable_string(program["disposition"])
                        or program["disposition"] not in EMBEDDED_DISPOSITIONS
                        or not all(
                            isinstance(feature, str) and feature
                            for feature in program["required_features"]
                        )
                    ):
                        errors.append(f"{identifier}: invalid embedded program evidence")
                        break
                    if "content" in program:
                        raw_content, content_errors = occurrence_schema.decode_content(
                            program.get("content"), f"embedded program {local_id} content"
                        )
                        errors.extend(
                            f"{identifier}: {message}"
                            for message in content_errors
                        )
                        if raw_content is not None and (
                            len(raw_content) != program.get("bytes")
                            or _sha256(raw_content) != program.get("sha256")
                        ):
                            errors.append(f"{identifier}: embedded program content differs from program identity")
                    elif program.get("bytes") == 0:
                        errors.append(
                            f"{identifier}: zero-byte embedded program needs exact content"
                        )
                    program_ids.add(identity)
                    programs_by_language[language].add(local_id)
                for language, review in reviews.items():
                    if (
                        not isinstance(review, dict)
                        or review.get("status") != "reviewed"
                        or not isinstance(review.get("finding"), str)
                        or not review["finding"]
                        or not isinstance(review.get("program_ids"), list)
                        or not all(_stable_string(local_id) for local_id in review["program_ids"])
                        or len(review["program_ids"]) != len(set(review["program_ids"]))
                        or not all(
                            _stable_string(local_id)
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
                        elif _stable_string(program_disposition) and program_disposition in {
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
        if identifier not in manifest_ids:
            for reconciliation in occurrence_schema.reconciliation_records(item, errors):
                if reconciliation is None:
                    continue
                _audit_reconciliation(
                    identifier,
                    reconciliation,
                    item.get("embedded_programs", []),
                    errors,
                    open_dependencies=item.get("open_dependencies"),
                    final=final,
                    repo=repo,
                    row_context=item,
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
            if _stable_string(disposition) and disposition in {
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
    preflight = occurrence_schema.loads_json((repo / PREFLIGHT).read_text(encoding="utf-8"))
    if not isinstance(preflight, dict):
        raise ValueError("preflight must be an object")
    controller = preflight.get("controller")
    if not isinstance(controller, dict):
        raise ValueError("preflight controller must be an object")
    head = controller.get("head")
    if not _stable_string(head):
        raise ValueError("preflight controller.head must be a non-empty string")
    return head


def _census_commit(repo: Path) -> str:
    preflight = occurrence_schema.loads_json((repo / PREFLIGHT).read_text(encoding="utf-8"))
    if not isinstance(preflight, dict):
        raise ValueError("preflight must be an object")
    census = preflight.get("migration_census_commit")
    if not _stable_string(census):
        raise ValueError("preflight migration_census_commit must be a non-empty string")
    return census


def _encoded(document: dict[str, object]) -> bytes:
    return (json.dumps(document, indent=2, sort_keys=True, allow_nan=False) + "\n").encode("utf-8")


class ExpectedDocumentError(ValueError):
    """Trusted inputs could not produce an unambiguous expected document."""

    def __init__(self, errors: list[str]):
        self.errors = errors
        super().__init__("; ".join(errors))


def expected_document(repo: Path) -> dict[str, object]:
    catalog, catalog_errors = _load_trusted_authority_catalog(repo)
    if catalog_errors or catalog is None:
        raise ExpectedDocumentError(catalog_errors)
    # Parse outer JSON before following encoded receipt content. All trusted
    # loader errors below block derivation; final outcome closure is separate.
    for entry in catalog.get("entries", []):
        path = repo / entry["path"]
        try:
            occurrence_schema.loads_json(path.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, occurrence_schema.DuplicateJsonMember, json.JSONDecodeError) as error:
            raise ExpectedDocumentError([f"trusted catalog authority {entry['authority_id']}: {error}"]) from error
    _, authority_errors = _catalog_v2_requirements(repo)
    if any(entry.get("required_reconciliation_schema") == "cabol.family.reconciliation/v1" for entry in catalog.get("entries", [])):
        _, legacy_errors = _load_occurrence_authority(repo)
        authority_errors.extend(legacy_errors)
    if authority_errors:
        raise ExpectedDocumentError(authority_errors)
    try:
        census_commit = _census_commit(repo)
        reviewed_base = _reviewed_base(repo)
    except ValueError as error:
        raise ExpectedDocumentError([str(error)]) from error
    document = build_document(
        _tracked_files_at(repo, census_commit),
        reviewed_base,
        census_commit,
    )
    entries = catalog.get("entries", [])
    legacy_entry = next(
        (entry for entry in entries if isinstance(entry, dict) and entry.get("required_reconciliation_schema") == "cabol.family.reconciliation/v1"),
        None,
    )
    document["occurrence_authority_path"] = (
        legacy_entry.get("path") if isinstance(legacy_entry, dict) else OCCURRENCE_AUTHORITY.as_posix()
    )
    document["occurrence_authority_sha256"] = (
        legacy_entry.get("sha256") if isinstance(legacy_entry, dict) else OCCURRENCE_AUTHORITY_SHA256
    )
    document["occurrence_authority_catalog_path"] = OCCURRENCE_CATALOG.as_posix()
    document["occurrence_authority_catalog_sha256"] = OCCURRENCE_CATALOG_SHA256
    document["occurrence_authorities"] = [
        {
            key: entry.get(key)
            for key in ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")
        }
        for entry in entries
        if isinstance(entry, dict)
    ]
    return document


def merge_evidence(
    expected: dict[str, object], actual: dict[str, object]
) -> dict[str, object]:
    row_errors, old_rows = occurrence_schema.validate_row_inventory(
        actual.get("rows"), "migration ledger rows"
    )
    if row_errors:
        raise ValueError("; ".join(row_errors))
    merged = json.loads(json.dumps(expected, allow_nan=False))
    old_by_id = {
        row.get("id"): row
        for row in old_rows
    }
    for row in merged["rows"]:
        previous = old_by_id.get(row["id"])
        if previous is None:
            continue
        previous_status = previous.get("embedded_inventory_status")
        if (
            row.get("embedded_inventory_status") == "open"
            and "embedded_inventory_status" in previous
            and (
                not _stable_string(previous_status)
                or previous_status not in {"open", "reviewed"}
            )
        ):
            raise ValueError(f"{row['id']}: invalid embedded_inventory_status")
        require_new_embedded_review = (
            row.get("embedded_inventory_status") == "open"
            and previous_status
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
    for field in (
        "occurrence_authority_path", "occurrence_authority_sha256",
        "occurrence_authority_catalog_path", "occurrence_authority_catalog_sha256",
        "occurrence_authorities",
    ):
        if actual.get(field) != expected.get(field):
            errors.append(f"CardaLog occurrence authority {field} drifted or was omitted")
    expected_row_errors, expected_rows = occurrence_schema.validate_row_inventory(
        expected.get("rows"), "expected migration ledger rows"
    )
    actual_row_errors, actual_rows = occurrence_schema.validate_row_inventory(
        actual.get("rows"), "migration ledger rows"
    )
    if expected_row_errors or actual_row_errors:
        return [*errors, *expected_row_errors, *actual_row_errors]
    actual_by_id: dict[str, dict[str, object]] = {}
    for row in actual_rows:
        _reject_reconciliation_alias(row.get("id"), row, errors)
        actual_by_id[row["id"]] = row
    expected_ids = {row["id"] for row in expected_rows}
    if set(actual_by_id) != expected_ids:
        errors.append("migration ledger census id set drifted")
        return errors
    for expected_row in expected_rows:
        actual_row = actual_by_id[expected_row["id"]]
        embedded_status = actual_row.get("embedded_inventory_status")
        if (
            expected_row.get("embedded_inventory_status") == "open"
            and "embedded_inventory_status" in actual_row
            and (
                not _stable_string(embedded_status)
                or embedded_status not in {"open", "reviewed"}
            )
        ):
            errors.append(f"{expected_row['id']}: invalid embedded_inventory_status")
    effective_repo = repo or Path.cwd()
    v2_authorities, catalog_errors = _catalog_v2_requirements(effective_repo)
    errors.extend(catalog_errors)
    # Catalog obligations are derived from trusted authority occurrences, so a
    # candidate cannot delete its reconciliation to delete the requirement.
    submitted: dict[tuple[str, str], list[dict[str, object]]] = {}
    for row_id, row in actual_by_id.items():
        for reconciliation in _v2_reconciliations(row, errors):
            authority_id = str(reconciliation.get("authority_id"))
            submitted.setdefault((row_id, authority_id), []).append(reconciliation)
            if authority_id not in v2_authorities:
                errors.append(f"{row_id}: v2 authority is not enrolled in trusted catalog")
    for authority_id, trusted_authority in v2_authorities.items():
        authority_occurrences = trusted_authority.get("occurrences", [])
        if not isinstance(authority_occurrences, list):
            authority_occurrences = []
        required_rows = {
            str(item.get("row_id"))
            for item in authority_occurrences
            if isinstance(item, dict) and _stable_string(item.get("row_id"))
        }
        for row_id in sorted(required_rows):
            matches = submitted.get((row_id, authority_id), [])
            if len(matches) != 1:
                errors.append(f"{row_id}: trusted authority {authority_id} mapping is missing or duplicated")
                continue
            row = actual_by_id.get(row_id)
            if row is not None:
                errors.extend(occurrence_schema.audit_reconciliation(
                    occurrence_schema.reconciliation_row(row, matches[0]), trusted_authority,
                    final=False, expected_row_ids=set(actual_by_id),
                    trusted_authorities=v2_authorities,
                ))
    catalog, _ = _load_trusted_authority_catalog(effective_repo)
    legacy_required = isinstance(catalog, dict) and any(
        isinstance(entry, dict) and entry.get("required_reconciliation_schema") == "cabol.family.reconciliation/v1"
        for entry in catalog.get("entries", [])
    )
    authority, authority_errors = _load_occurrence_authority(effective_repo) if legacy_required or catalog is None else (None, [])
    errors.extend(authority_errors)
    if authority is not None:
        authority_occurrences = authority.get("occurrences", [])
        if not isinstance(authority_occurrences, list):
            authority_occurrences = []
        authority_by_row: dict[str, list[dict[str, object]]] = {}
        linked_by_row: dict[str, list[object]] = {}
        authority_ids = {
            _authority_occurrence_id(value)
            for value in authority_occurrences
            if isinstance(value, dict)
            and _stable_string(_authority_occurrence_id(value))
        }
        authority_products = _typed_product_registry(
            authority.get("typed_products", []), errors,
            "CardaLog occurrence authority", authority_ids,
        )
        typed_products_by_row: dict[str, dict[str, dict[str, object]]] = {}
        for actual_row_id, actual_row in actual_by_id.items():
            linked = _occurrence_mapping(actual_row_id, actual_row, errors)
            if linked is not None:
                linked_by_row[actual_row_id] = linked
            reconciliation = actual_row.get("reconciliation") if occurrence_schema.check_reconciliation_fields(actual_row, errors) else None
            if isinstance(reconciliation, dict):
                typed_products_by_row[actual_row_id] = _typed_product_registry(
                    reconciliation.get("typed_products"), errors,
                    f"{actual_row_id}: reconciliation", authority_ids,
                )
        for occurrence in authority_occurrences:
            if not isinstance(occurrence, dict):
                continue
            occurrence_id = _authority_occurrence_id(occurrence)
            row_id = occurrence.get("row_id")
            if _stable_string(row_id) and _stable_string(occurrence_id):
                authority_by_row.setdefault(row_id, []).append(occurrence)
            row = actual_by_id.get(row_id) if _stable_string(row_id) else None
            ids = _occurrence_mapping(row_id, row, errors) if _stable_string(row_id) and row is not None else None
            linked_ids = [
                _mapped_occurrence_id(value, errors, str(row_id))
                for value in ids
            ] if isinstance(ids, list) else None
            if not _stable_string(occurrence_id) or linked_ids is None or linked_ids.count(occurrence_id) != 1:
                errors.append(f"{occurrence.get('row_id')}: authority occurrence {occurrence_id} is unlinked")
            if row is not None:
                reconciliation = row.get("reconciliation") if occurrence_schema.check_reconciliation_fields(row, errors) else None
                products = typed_products_by_row.get(row_id, {})
                assemblies = reconciliation.get("assemblies", []) if isinstance(reconciliation, dict) else []
                _validate_authority_occurrence(
                    occurrence, errors,
                    programs=row.get("embedded_programs", []),
                    assemblies=assemblies if isinstance(reconciliation, dict) else [],
                    typed_products=products,
                    open_dependencies=row.get("open_dependencies"),
                    final=False,
                )
                expected = _resolution_alias(occurrence, errors)
                if (
                    isinstance(expected, dict)
                    and expected.get("kind") == "non-source-product"
                ):
                    for product_id in _resolution_ids(
                        expected, "product_id", "product_ids"
                    ) or []:
                        authority_product = authority_products.get(product_id)
                        row_product = products.get(product_id)
                        if authority_product is None:
                            errors.append(
                                f"{row_id}: authority has no typed product {product_id}"
                            )
                        elif row_product != authority_product:
                            errors.append(
                                f"{row_id}: typed product {product_id} differs from authority"
                            )
        for row_id in sorted(set(authority_by_row) | set(linked_by_row)):
            expected_occurrences = authority_by_row.get(row_id, [])
            linked = linked_by_row.get(row_id, [])
            linked_ids = [_mapped_occurrence_id(value, errors, row_id) for value in linked] if isinstance(linked, list) else []
            expected_ids_for_row = [_authority_occurrence_id(value) for value in expected_occurrences]
            if not all(_stable_string(value) for value in linked_ids):
                errors.append(f"{row_id}: occurrence link set has invalid ids")
            elif not all(_stable_string(value) for value in expected_ids_for_row):
                errors.append(f"{row_id}: authority occurrence set has invalid ids")
            elif sorted(linked_ids) != sorted(expected_ids_for_row):
                errors.append(f"{row_id}: occurrence link set differs from authority")
            for linked in linked or []:
                if not isinstance(linked, dict):
                    errors.append(f"{row_id}: occurrence links must retain exact authority records")
                    continue
                linked_id = _mapped_occurrence_id(linked, errors, row_id)
                wanted = next((value for value in expected_occurrences if _authority_occurrence_id(value) == linked_id), None)
                if wanted is None:
                    errors.append(f"{row_id}: occurrence mapping is absent from authority")
                elif linked != wanted:
                    errors.append(f"{row_id}: occurrence mapping differs from authority")
    for row_id, row in actual_by_id.items():
        for reconciliation in occurrence_schema.reconciliation_records(row, errors):
            if isinstance(reconciliation, dict):
                _audit_reconciliation(
                    row_id, reconciliation, row.get("embedded_programs", []), errors,
                    open_dependencies=row.get("open_dependencies"),
                    repo=repo,
                    row_context=row,
                )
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
    ledger_path = repo / LEDGER
    try:
        document = expected_document(repo)
        actual = occurrence_schema.loads_json(ledger_path.read_text(encoding="utf-8")) if ledger_path.is_file() else None
    except ExpectedDocumentError as error:
        diagnostics = list(error.errors)
        # A malformed trusted authority must still fail the public command,
        # but an audit can inspect the submitted ledger independently.  Keep
        # those later row and outcome diagnostics visible instead of allowing
        # expected-document derivation to hide them behind its first error.
        if args.audit or args.stage0_audit:
            try:
                candidate = occurrence_schema.loads_json(ledger_path.read_text(encoding="utf-8"))
            except (OSError, UnicodeDecodeError, occurrence_schema.DuplicateJsonMember, json.JSONDecodeError):
                candidate = None
            if isinstance(candidate, dict):
                diagnostics.extend(audit_document(candidate, final=args.audit, repo=repo))
        for diagnostic in dict.fromkeys(diagnostics):
            print(diagnostic, file=sys.stderr)
        return 1
    except (OSError, UnicodeDecodeError, occurrence_schema.DuplicateJsonMember, json.JSONDecodeError) as error:
        print(f"invalid migration ledger input: {error}", file=sys.stderr)
        return 1
    if args.write:
        if ledger_path.is_file():
            if not isinstance(actual, dict):
                print("invalid migration ledger: top-level value must be an object", file=sys.stderr)
                return 1
            field_errors: list[str] = []
            row_errors, actual_rows = occurrence_schema.validate_row_inventory(
                actual.get("rows"), "migration ledger rows"
            )
            field_errors.extend(row_errors)
            for row in actual_rows:
                _reject_reconciliation_alias(row.get("id"), row, field_errors)
                occurrence_schema.check_reconciliation_fields(row, field_errors)
                occurrence_schema.reconciliation_records(row, field_errors)
            if field_errors:
                for error in field_errors:
                    print(error, file=sys.stderr)
                return 1
            try:
                document = merge_evidence(document, actual)
            except (RecursionError, ValueError) as error:
                print(f"invalid migration ledger: {error}", file=sys.stderr)
                return 1
        try:
            encoded = _encoded(document)
        except RecursionError as error:
            print(f"invalid migration ledger output: {error}", file=sys.stderr)
            return 1
        ledger_path.parent.mkdir(parents=True, exist_ok=True)
        temporary_path: Path | None = None
        try:
            with tempfile.NamedTemporaryFile(dir=ledger_path.parent, delete=False) as output:
                temporary_path = Path(output.name)
                output.write(encoded)
            os.replace(temporary_path, ledger_path)
        finally:
            if temporary_path is not None:
                temporary_path.unlink(missing_ok=True)
        print(summary(document))
        return 0
    if not ledger_path.is_file():
        print(f"missing migration ledger: {LEDGER}", file=sys.stderr)
        return 1
    if not isinstance(actual, dict):
        print("invalid migration ledger: top-level value must be an object", file=sys.stderr)
        return 1
    validation_errors = validate_document(document, actual, repo=repo)
    if validation_errors:
        for error in validation_errors[:100]:
            print(error, file=sys.stderr)
        return 1
    print(summary(actual))
    if args.audit or args.stage0_audit:
        errors = audit_document(actual, final=args.audit, repo=repo)
        if errors:
            for error in errors[:100]:
                print(error, file=sys.stderr)
            if len(errors) > 100:
                print(f"... {len(errors) - 100} more unresolved rows", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
