#!/usr/bin/env python3
"""Generate and audit the locked-surface source-consumer migration ledger."""

from __future__ import annotations

import argparse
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
    return build_document(
        _tracked_files_at(repo, census_commit),
        _reviewed_base(repo),
        census_commit,
    )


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
    expected: dict[str, object], actual: dict[str, object]
) -> list[str]:
    errors: list[str] = []
    for field in (
        "schema", "reviewed_base", "census_commit", "scope",
        "external_240_row_corpus_in_scope",
    ):
        if actual.get(field) != expected.get(field):
            errors.append(f"migration ledger frozen field drifted: {field}")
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
    validation_errors = validate_document(document, actual)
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
