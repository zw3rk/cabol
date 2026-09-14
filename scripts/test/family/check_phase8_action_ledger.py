#!/usr/bin/env python3
"""Generate and audit the Phase 8 action-evidence ledger."""

from __future__ import annotations

import argparse
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import sys


AUTHORITY = Path(
    "lode/critical-review/controller-full-code-review-2026-09-12/"
    "PHASE8-DESIGN-ACTIONS.html"
)
PREFLIGHT = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/preflight.json"
)
LEDGER = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/"
    "phase8-action-ledger.json"
)
ACTION_ID = re.compile(r"^(?:FAM-[12]|LD-(?:C[1-57]|P[234]|A[234]|D[1-4]|K[1-3]))$")


def _text(parts: list[str]) -> str:
    return " ".join(" ".join(parts).split())


class AuthorityParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.table_depth = 0
        self.in_row = False
        self.in_cell = False
        self.cell_parts: list[str] = []
        self.row: list[str] = []
        self.table_rows: list[list[str]] = []
        self.current_action: str | None = None
        self.in_action_heading = False
        self.heading_parts: list[str] = []
        self.action_parts: dict[str, list[str]] = {}

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attributes = dict(attrs)
        if tag == "table":
            self.table_depth += 1
        elif tag == "tr" and self.table_depth:
            self.in_row = True
            self.row = []
        elif tag in {"td", "th"} and self.in_row:
            self.in_cell = True
            self.cell_parts = []
        elif tag == "h3" and "action" in (attributes.get("class") or "").split():
            self.current_action = None
            self.in_action_heading = True
            self.heading_parts = []
        elif tag == "h2" and self.current_action is not None:
            self.current_action = None

    def handle_endtag(self, tag: str) -> None:
        if tag in {"td", "th"} and self.in_cell:
            self.row.append(_text(self.cell_parts))
            self.in_cell = False
        elif tag == "tr" and self.in_row:
            self.table_rows.append(self.row)
            self.in_row = False
        elif tag == "table" and self.table_depth:
            self.table_depth -= 1
        elif tag == "h3" and self.in_action_heading:
            heading = _text(self.heading_parts)
            match = re.match(r"^((?:FAM|LD)-[A-Z0-9]+)\s*(.*)$", heading)
            if match and ACTION_ID.fullmatch(match.group(1)):
                self.current_action = match.group(1)
                self.action_parts.setdefault(self.current_action, [])
            self.in_action_heading = False

    def handle_data(self, data: str) -> None:
        if self.in_cell:
            self.cell_parts.append(data)
        if self.in_action_heading:
            self.heading_parts.append(data)
        elif self.current_action is not None:
            self.action_parts[self.current_action].append(data)


def extract_actions(html: bytes) -> list[dict[str, str]]:
    parser = AuthorityParser()
    parser.feed(html.decode("utf-8"))
    summaries: list[tuple[str, str, str, str]] = []
    seen: set[str] = set()
    for row in parser.table_rows:
        if len(row) >= 4 and ACTION_ID.fullmatch(row[0]) and row[0] not in seen:
            summaries.append((row[0], row[1], row[2], row[3]))
            seen.add(row[0])
    actions = []
    for identifier, language, design, review in summaries:
        rule = _text(parser.action_parts.get(identifier, []))
        if not rule:
            raise ValueError(f"authority has no detailed acceptance rule for {identifier}")
        actions.append(
            {
                "id": identifier,
                "language": language,
                "corrected_design": design,
                "authority_review": review,
                "authority_anchor": f"#{identifier.lower()}",
                "acceptance_rule": rule,
            }
        )
    return actions


def _owner(identifier: str) -> str:
    if identifier.startswith("FAM-"):
        return "controller+five-lanes"
    return {
        "C": "cabol",
        "P": "pascard",
        "A": "adabasic",
        "D": "cardalog",
        "K": "karda",
    }[identifier[3]]


def _work_package(identifier: str) -> str:
    if identifier.startswith("FAM-"):
        return "shared-route-and-identity"
    return f"{_owner(identifier)}-{identifier.lower()}"


def build_document(html: bytes, reviewed_base: str) -> dict[str, object]:
    actions = []
    for authority_row in extract_actions(html):
        identifier = authority_row["id"]
        actions.append(
            {
                **authority_row,
                "owner": _owner(identifier),
                "work_package": _work_package(identifier),
                "tests": [],
                "implementation_commits": [],
                "astra_reviews": [],
                "integration_evidence": [],
                "status": "active",
                "notes": [],
            }
        )
    return {
        "schema": "cabol.phase8-action-evidence.v1",
        "authority": AUTHORITY.as_posix(),
        "authority_sha256": hashlib.sha256(html).hexdigest(),
        "reviewed_base": reviewed_base,
        "actions": actions,
    }


def audit_document(document: dict[str, object]) -> list[str]:
    errors: list[str] = []
    actions = document.get("actions")
    if not isinstance(actions, list):
        return ["action ledger actions must be a list"]
    ids: list[str] = []
    for index, item in enumerate(actions):
        if not isinstance(item, dict):
            errors.append(f"action {index} is not an object")
            continue
        identifier = item.get("id")
        if not isinstance(identifier, str):
            errors.append(f"action {index} has no id")
            continue
        ids.append(identifier)
        if item.get("status") != "resolved":
            errors.append(
                f"{identifier}: action remains active and has no implementation evidence"
            )
            continue
        for field in ("tests", "implementation_commits", "astra_reviews", "integration_evidence"):
            if not item.get(field):
                errors.append(f"{identifier}: resolved action has no {field}")
    if len(ids) != len(set(ids)):
        errors.append("action ledger has duplicate ids")
    return errors


def _encoded(document: dict[str, object]) -> bytes:
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode("utf-8")


def expected_document(repo: Path) -> dict[str, object]:
    html = (repo / AUTHORITY).read_bytes()
    preflight = json.loads((repo / PREFLIGHT).read_text(encoding="utf-8"))
    return build_document(html, str(preflight["controller"]["head"]))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--audit", action="store_true")
    args = parser.parse_args(argv)
    repo = args.repo.resolve()
    document = expected_document(repo)
    target = repo / LEDGER
    if args.write:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(_encoded(document))
        print(f"Phase 8 action ledger rows={len(document['actions'])}")
        return 0
    if not target.is_file():
        print(f"missing Phase 8 action ledger: {LEDGER}", file=sys.stderr)
        return 1
    if target.read_bytes() != _encoded(document):
        print("Phase 8 action ledger drifted; regenerate it", file=sys.stderr)
        return 1
    print(f"Phase 8 action ledger matches authority: rows={len(document['actions'])}")
    if args.audit:
        errors = audit_document(json.loads(target.read_text(encoding="utf-8")))
        if errors:
            for error in errors[:100]:
                print(error, file=sys.stderr)
            if len(errors) > 100:
                print(f"... {len(errors) - 100} more", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
