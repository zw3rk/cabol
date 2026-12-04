#!/usr/bin/env python3
"""Generate and verify the five source fixtures locked by the Phase 8 review."""

from __future__ import annotations

import argparse
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import sys


AUTHORITY = Path(
    "lode/critical-review/controller-full-code-review-2026-09-12/"
    "PHASE8-DESIGN-ACTIONS.html"
)
FIXTURES = {
    "cabol": Path("test/family/locked_fc01/family_vesting_claim.cabol"),
    "pascard": Path("test/family/locked_fc01/family_vesting_claim.pascard"),
    "adabasic": Path("test/family/locked_fc01/family_vesting_claim.abas"),
    "cardalog": Path("test/family/locked_fc01/family_vesting_claim.clog"),
    "karda": Path("test/family/locked_fc01/family_vesting_claim.karda"),
}
MANIFEST = Path("test/family/locked_fc01/manifest.json")


class _LockedSourceParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.pending_language: str | None = None
        self.capture_language: str | None = None
        self.parts: list[str] = []
        self.sources: dict[str, str] = {}

    def handle_starttag(
        self, tag: str, attrs: list[tuple[str, str | None]]
    ) -> None:
        attributes = dict(attrs)
        if tag == "h3":
            identifier = attributes.get("id", "")
            if identifier.startswith("fc01-"):
                language = identifier.removeprefix("fc01-")
                if language in FIXTURES:
                    self.pending_language = language
        elif tag == "code" and self.pending_language is not None:
            self.capture_language = self.pending_language
            self.pending_language = None
            self.parts = []

    def handle_endtag(self, tag: str) -> None:
        if tag == "code" and self.capture_language is not None:
            language = self.capture_language
            if language in self.sources:
                raise ValueError(f"duplicate locked source block: {language}")
            self.sources[language] = "".join(self.parts)
            self.capture_language = None
            self.parts = []

    def handle_data(self, data: str) -> None:
        if self.capture_language is not None:
            self.parts.append(data)


def extract_sources(html_text: str) -> dict[str, str]:
    parser = _LockedSourceParser()
    parser.feed(html_text)
    parser.close()
    missing = sorted(set(FIXTURES) - set(parser.sources))
    unexpected = sorted(set(parser.sources) - set(FIXTURES))
    if missing or unexpected:
        raise ValueError(
            f"locked source set mismatch: missing={missing}, unexpected={unexpected}"
        )
    return parser.sources


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def build_manifest(
    authority_path: Path, sources: dict[str, str]
) -> dict[str, object]:
    authority_bytes = authority_path.read_bytes()
    fixtures: dict[str, object] = {}
    for language in sorted(sources):
        data = sources[language].encode("utf-8")
        fixtures[language] = {
            "path": FIXTURES[language].as_posix(),
            "sha256": _sha256(data),
            "bytes": len(data),
            "lines": len(sources[language].splitlines()),
        }
    return {
        "schema": "cabol.locked-fc01-sources.v1",
        "authority": AUTHORITY.as_posix(),
        "authority_sha256": _sha256(authority_bytes),
        "fixtures": fixtures,
    }


def _manifest_bytes(manifest: dict[str, object]) -> bytes:
    return (json.dumps(manifest, indent=2, sort_keys=True) + "\n").encode("utf-8")


def write_generated(repo: Path) -> None:
    authority_path = repo / AUTHORITY
    sources = extract_sources(authority_path.read_text(encoding="utf-8"))
    for language, relative_path in FIXTURES.items():
        destination = repo / relative_path
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(sources[language].encode("utf-8"))
    (repo / MANIFEST).write_bytes(
        _manifest_bytes(build_manifest(authority_path, sources))
    )


def check_generated(repo: Path) -> list[str]:
    authority_path = repo / AUTHORITY
    try:
        sources = extract_sources(authority_path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, ValueError) as error:
        return [f"cannot read locked-source authority: {error}"]

    errors: list[str] = []
    for language, relative_path in FIXTURES.items():
        fixture_path = repo / relative_path
        if not fixture_path.is_file():
            errors.append(f"missing fixture for {language}: {relative_path}")
            continue
        expected = sources[language].encode("utf-8")
        if fixture_path.read_bytes() != expected:
            errors.append(f"fixture content differs for {language}: {relative_path}")

    manifest_path = repo / MANIFEST
    expected_manifest = _manifest_bytes(build_manifest(authority_path, sources))
    if not manifest_path.is_file():
        errors.append(f"missing fixture manifest: {MANIFEST}")
    elif manifest_path.read_bytes() != expected_manifest:
        errors.append(f"fixture manifest differs: {MANIFEST}")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument(
        "--write", action="store_true", help="write fixtures and their manifest"
    )
    args = parser.parse_args(argv)
    repo = args.repo.resolve()
    if args.write:
        write_generated(repo)
        return 0
    errors = check_generated(repo)
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("locked FC01 sources match the Phase 8 authority")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
