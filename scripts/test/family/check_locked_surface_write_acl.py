#!/usr/bin/env python3
"""Check the exact first-package write ACL for the locked-surface campaign."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys


ACL = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/write-acl.json"
)
EXPECTED_WRITERS = {
    "controller", "cabol", "pascard", "adabasic", "cardalog", "karda"
}


def audit_document(document: dict[str, object]) -> list[str]:
    errors: list[str] = []
    writers = document.get("writers")
    if not isinstance(writers, dict):
        return ["write ACL has no writers object"]
    owners: dict[str, str] = {}
    for writer in sorted(writers):
        spec = writers[writer]
        if not isinstance(spec, dict):
            errors.append(f"{writer}: ACL entry is not an object")
            continue
        paths = spec.get("first_package_paths")
        if not isinstance(paths, list):
            errors.append(f"{writer}: first_package_paths is not a list")
            continue
        for raw_path in paths:
            if not isinstance(raw_path, str) or not raw_path:
                errors.append(f"{writer}: invalid path entry")
                continue
            prior = owners.get(raw_path)
            if prior is not None:
                errors.append(f"{raw_path}: owned by {writer} and {prior}")
            else:
                owners[raw_path] = writer
    return errors


def audit_repository(
    repo: Path, document: dict[str, object], *, check_worktrees: bool = False
) -> list[str]:
    errors = audit_document(document)
    writers = document.get("writers")
    if not isinstance(writers, dict):
        return errors
    if set(writers) != EXPECTED_WRITERS:
        errors.append("write ACL must contain the controller and five language writers")
    worktrees: set[str] = set()
    branches: set[str] = set()
    for writer, spec in writers.items():
        if not isinstance(spec, dict):
            continue
        worktree = spec.get("worktree")
        branch = spec.get("branch")
        if not isinstance(worktree, str) or worktree in worktrees:
            errors.append(f"{writer}: missing or duplicate worktree")
        else:
            worktrees.add(worktree)
            if check_worktrees and not Path(worktree).is_dir():
                errors.append(f"{writer}: worktree does not exist: {worktree}")
        if not isinstance(branch, str) or branch in branches:
            errors.append(f"{writer}: missing or duplicate branch")
        else:
            branches.add(branch)
        new_paths = spec.get("new_paths", [])
        if not isinstance(new_paths, list):
            errors.append(f"{writer}: new_paths is not a list")
            continue
        all_paths = spec.get("first_package_paths", [])
        for raw_path in all_paths:
            # DEF-G-11: guard non-string entries — `repo / raw_path` raises an
            # uncaught TypeError for an int/None path entry.
            if not isinstance(raw_path, str) or not raw_path:
                errors.append(f"{writer}: invalid first_package_paths entry: {raw_path!r}")
                continue
            if raw_path not in new_paths and not (repo / raw_path).is_file():
                errors.append(f"{writer}: listed existing path is missing: {raw_path}")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--preflight",
        action="store_true",
        help="also require this campaign's absolute worktree paths to exist",
    )
    args = parser.parse_args(argv)
    repo = Path.cwd()
    path = repo / ACL
    if not path.is_file():
        print(f"missing write ACL: {ACL}", file=sys.stderr)
        return 1
    document = json.loads(path.read_text(encoding="utf-8"))
    errors = audit_repository(repo, document, check_worktrees=args.preflight)
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    count = sum(
        len(spec["first_package_paths"])
        for spec in document["writers"].values()
    )
    print(f"locked-surface first-package ACL is disjoint: paths={count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
