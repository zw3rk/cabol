#!/usr/bin/env python3
"""Fail closed on unsafe GLM dispatch examples in tracked live Markdown."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path
from typing import Iterable


HISTORICAL_MARKER = "**Dispatch status:** Historical record only; not dispatchable."
EXCLUDED_PREFIXES = (
    "lode/archive/",
    "lode/critical-review/",
    "lode/language-family/packages/",
)
SHELL_LANGUAGES = {"bash", "sh", "shell", "zsh"}
FENCE_OPEN = re.compile(r"^(?P<indent> {0,3})(?P<fence>`{3,}|~{3,})(?P<info>.*)$")
DISPATCH = re.compile(r"glm-dispatch\.sh(?:[\"']|\s|$)")
BOUNDED_START = re.compile(r"(?:^|[^A-Za-z0-9_])glm_bounded_start(?:[^A-Za-z0-9_]|$)")
BOUNDED_WAIT = re.compile(r"(?:^|[^A-Za-z0-9_])glm_bounded_wait(?:[^A-Za-z0-9_]|$)")
RAW_ZCODE = re.compile(r"(?:zcode\.cjs|ZCODE_CJS)")
YOLO = re.compile(r"--mode\s+yolo(?:\s|$)")
IDENTITY_FLAGS = ("--task", "--branch", "--base", "--controller-root")


def diagnostic(path: Path, line: int, message: str) -> str:
    return f"{path.as_posix()}:{line}: {message}"


def is_historical_document(lines: list[str]) -> bool:
    """Accept only an explicit document-preamble historical classification."""

    heading_seen = False
    for line in lines:
        if HISTORICAL_MARKER in line:
            return True
        if FENCE_OPEN.match(line):
            return False
        if re.match(r"^ {0,3}#{1,6}(?:\s|$)", line):
            if heading_seen:
                return False
            heading_seen = True
    return False


def is_continued(line: str) -> bool:
    stripped = line.rstrip()
    backslashes = len(stripped) - len(stripped.rstrip("\\"))
    return backslashes % 2 == 1


def has_flag(command: str, flag: str) -> bool:
    return re.search(rf"(?:^|\s){re.escape(flag)}(?:=|\s|\\|$)", command) is not None


def scan_shell_block(path: Path, commands: list[tuple[int, str]], end_line: int) -> list[str]:
    errors: list[str] = []
    pending_start = 0

    for line, command in commands:
        has_dispatch = DISPATCH.search(command) is not None
        has_start = BOUNDED_START.search(command) is not None

        if RAW_ZCODE.search(command) and YOLO.search(command):
            errors.append(diagnostic(path, line, "raw write-capable ZCode invocation"))

        if has_dispatch and not has_start:
            errors.append(
                diagnostic(path, line, "direct dispatch lacks glm_bounded_start")
            )

        if has_dispatch and has_start:
            missing = [flag for flag in IDENTITY_FLAGS if not has_flag(command, flag)]
            if missing:
                errors.append(
                    diagnostic(
                        path,
                        line,
                        "dispatch command lacks " + " ".join(missing),
                    )
                )
        events = [(match.start(), "wait") for match in BOUNDED_WAIT.finditer(command)]
        if has_dispatch:
            events.extend(
                (match.start(), "start") for match in BOUNDED_START.finditer(command)
            )
        for _, event in sorted(events):
            if event == "wait":
                if pending_start:
                    pending_start = 0
                continue
            if pending_start:
                errors.append(
                    diagnostic(
                        path,
                        pending_start,
                        "bounded dispatch lacks matching glm_bounded_wait "
                        "before the next glm_bounded_start",
                    )
                )
            pending_start = line

    if pending_start:
        errors.append(
            diagnostic(
                path,
                pending_start,
                f"bounded dispatch lacks matching glm_bounded_wait before block end at line {end_line}",
            )
        )
    return errors


def scan_text(path: Path, text: str) -> list[str]:
    lines = text.splitlines()
    if is_historical_document(lines):
        return []

    errors: list[str] = []
    inside = False
    shell_block = False
    fence_char = ""
    fence_length = 0
    commands: list[tuple[int, str]] = []
    command_line = 0
    command_parts: list[str] = []

    def flush_command() -> None:
        nonlocal command_line, command_parts
        if command_parts:
            commands.append((command_line, "\n".join(command_parts)))
        command_line = 0
        command_parts = []

    for number, line in enumerate(lines, start=1):
        if not inside:
            match = FENCE_OPEN.match(line)
            if match is None:
                continue
            fence = match.group("fence")
            info = match.group("info").strip()
            # CommonMark forbids a backtick in the info string of a backtick
            # fence. Treat such a line as ordinary text, not an opening fence.
            if fence[0] == "`" and "`" in info:
                continue
            language = info.split(maxsplit=1)[0].lower() if info else ""
            inside = True
            shell_block = language in SHELL_LANGUAGES
            fence_char = fence[0]
            fence_length = len(fence)
            commands = []
            command_line = 0
            command_parts = []
            continue

        closing = re.match(
            rf"^ {{0,3}}{re.escape(fence_char)}{{{fence_length},}}[ \t]*$", line
        )
        if closing:
            flush_command()
            if shell_block:
                errors.extend(scan_shell_block(path, commands, number))
            inside = False
            shell_block = False
            fence_char = ""
            fence_length = 0
            commands = []
            continue

        if shell_block:
            if not command_parts:
                command_line = number
            command_parts.append(line)
            if not is_continued(line):
                flush_command()

    if inside:
        flush_command()
        if shell_block:
            errors.extend(scan_shell_block(path, commands, len(lines) + 1))
    return errors


def tracked_live_markdown(repo: Path) -> list[Path]:
    result = subprocess.run(
        ["git", "-C", str(repo), "ls-files", "-z"],
        check=True,
        stdout=subprocess.PIPE,
    )
    paths = []
    for raw in result.stdout.split(b"\0"):
        if not raw:
            continue
        relative = raw.decode("utf-8", errors="surrogateescape")
        if not relative.lower().endswith(".md"):
            continue
        if relative.startswith(EXCLUDED_PREFIXES):
            continue
        paths.append(Path(relative))
    return sorted(paths, key=lambda path: path.as_posix())


def scan_repo(repo: Path) -> list[str]:
    errors: list[str] = []
    for relative in tracked_live_markdown(repo):
        absolute = repo / relative
        errors.extend(scan_text(relative, absolute.read_text(encoding="utf-8")))
    return errors


def report(errors: Iterable[str]) -> int:
    found = False
    for error in errors:
        found = True
        print(error, file=sys.stderr)
    return 1 if found else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument(
        "--list", action="store_true", help="list the tracked live Markdown inventory"
    )
    args = parser.parse_args()
    repo = args.repo.resolve()
    if args.list:
        for relative in tracked_live_markdown(repo):
            print(relative.as_posix())
        return 0
    return report(scan_repo(repo))


if __name__ == "__main__":
    raise SystemExit(main())
