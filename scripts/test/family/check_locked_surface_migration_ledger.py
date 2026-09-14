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
SCAN_ROOTS = {"copybooks", "docs", "examples", "lode", "scripts", "src", "test"}
ALL_LANGUAGES = ["adabasic", "cabol", "cardalog", "karda", "pascard"]
SHARED_FAMILY_CONSUMERS = {
    Path("test/family/cell_evidence.json"),
    Path("test/family/cell_review.json"),
    Path("test/family/family_contract_coverage.json"),
    Path("test/family/frozen_semantic_cases.json"),
    Path("test/family/l4_facts_overlay.json"),
    Path("test/family/language_sample_parity.json"),
    Path("test/family/locked_fc01/manifest.json"),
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


def classify_candidate(path: Path, data: bytes) -> Candidate | None:
    if _excluded(path) or not path.parts or path.parts[0] not in SCAN_ROOTS:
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
        and (value.endswith(".uplc") or value.endswith(".uplc.map"))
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
        if suffix not in TEXT_SUFFIXES or b"\x00" in data:
            return None
        languages = []
        for language, patterns in LANGUAGE_PATTERNS.items():
            marker_count = sum(1 for pattern in patterns if pattern.search(data))
            if EXTENSION_REFERENCES[language].search(data) or marker_count >= 2:
                languages.append(language)
        languages.sort()
        if not languages:
            return None
        kind = "consumer"
    return Candidate(languages, kind, _disposition(path), _corpus_role(path, kind))


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _work_order(language: str) -> str:
    return (
        "lode/language-family/locked-surface-migration-2026-09-14/"
        f"STAGE0-WORK-ORDERS.md#wo-{language}-stage0-r1"
    )


def _baseline_behavior(disposition: str) -> str:
    if disposition == "supported-negative":
        return "preserve its stable located parse/check refusal and prove no artifact publication"
    if disposition == "legacy-migration-input":
        return "migrate every supported behavior before retirement; then retain a stable located migration refusal"
    return "preserve approved parse, check, compile, runtime verdict, ABI, and artifact behavior used by this row"


def build_document(files: dict[Path, bytes], reviewed_base: str) -> dict[str, object]:
    rows: list[dict[str, object]] = []
    for path in sorted(files, key=lambda item: item.as_posix()):
        data = files[path]
        candidate = classify_candidate(path, data)
        if candidate is None:
            continue
        for language in candidate.languages:
            rows.append(
                {
                    "id": f"{language}:{path.as_posix()}",
                    "language": language,
                    "source_or_consumer": candidate.kind,
                    "path": path.as_posix(),
                    "old_sha256": _sha256(data),
                    "old_bytes": len(data),
                    "old_public_route": f"current {language} public route or direct consumer named by this row",
                    "public_invocation": f"resolve in the {language} baseline package before changing this row",
                    "purpose": "preserve the row's source-declared or enclosing-fixture purpose; baseline measurement remains open",
                    "abi": "preserve the row's source-declared or enclosing-fixture ABI; baseline measurement remains open",
                    "behavior": _baseline_behavior(candidate.disposition),
                    "dependencies": [
                        "lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json",
                        "language-lane baseline route and behavior measurement",
                    ],
                    "replacement_path": path.as_posix(),
                    "replacement_sha256": None,
                    "required_features": [
                        "resolve from the owning language work order before migration"
                    ],
                    "owner": language,
                    "work_order": _work_order(language),
                    "baseline_evidence": ["old_sha256 and old_bytes in this row"],
                    "replacement_evidence": [],
                    "disposition": candidate.disposition,
                    "corpus_role": candidate.corpus_role,
                    "review": "pending owning-lane implementation and independent Astra review",
                    "approval_reference": "not required unless the final disposition becomes approved-removal",
                }
            )
    rows.sort(key=lambda row: str(row["id"]))
    ids = [str(row["id"]) for row in rows]
    if len(ids) != len(set(ids)):
        raise ValueError("duplicate migration-ledger row IDs")
    return {
        "schema": "cabol.locked-surface-migration-ledger.v1",
        "reviewed_base": reviewed_base,
        "scope": "supported in-repository five-language sources and consumers",
        "external_240_row_corpus_in_scope": False,
        "rows": rows,
    }


def audit_document(document: dict[str, object]) -> list[str]:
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
        needs_review = item.get("disposition") == "needs-review"
        unexplained = item.get("corpus_role") == "unexplained"
        if needs_review or unexplained:
            reasons: list[str] = []
            if needs_review:
                reasons.append("needs review and a final disposition")
            if unexplained:
                reasons.append("top-level example role is unexplained")
            errors.append(f"{identifier}: {'; '.join(reasons)}")
        for field in (
            "old_public_route",
            "public_invocation",
            "purpose",
            "abi",
            "behavior",
            "replacement_path",
            "review",
            "approval_reference",
        ):
            if not item.get(field):
                errors.append(f"{identifier}: missing {field}")
    return errors


def _tracked_files(repo: Path) -> dict[Path, bytes]:
    result = subprocess.run(
        ["git", "ls-files", "-z"], cwd=repo, check=True, capture_output=True
    )
    files: dict[Path, bytes] = {}
    for raw in result.stdout.split(b"\0"):
        if not raw:
            continue
        path = Path(raw.decode("utf-8", errors="strict"))
        try:
            files[path] = (repo / path).read_bytes()
        except FileNotFoundError:
            continue
    return files


def _reviewed_base(repo: Path) -> str:
    preflight = json.loads((repo / PREFLIGHT).read_text(encoding="utf-8"))
    return str(preflight["controller"]["head"])


def _encoded(document: dict[str, object]) -> bytes:
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode("utf-8")


def expected_document(repo: Path) -> dict[str, object]:
    return build_document(_tracked_files(repo), _reviewed_base(repo))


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
    args = parser.parse_args(argv)
    repo = args.repo.resolve()
    document = expected_document(repo)
    ledger_path = repo / LEDGER
    if args.write:
        ledger_path.parent.mkdir(parents=True, exist_ok=True)
        ledger_path.write_bytes(_encoded(document))
        print(summary(document))
        return 0
    if not ledger_path.is_file():
        print(f"missing migration ledger: {LEDGER}", file=sys.stderr)
        return 1
    actual = ledger_path.read_bytes()
    expected = _encoded(document)
    if actual != expected:
        print(f"migration ledger differs from tracked source inventory: {LEDGER}", file=sys.stderr)
        return 1
    print(summary(document))
    if args.audit:
        errors = audit_document(document)
        if errors:
            for error in errors[:100]:
                print(error, file=sys.stderr)
            if len(errors) > 100:
                print(f"... {len(errors) - 100} more unresolved rows", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
