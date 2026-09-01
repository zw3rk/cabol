#!/usr/bin/env python3
"""Fail closed on unsafe GLM dispatch examples in tracked live Markdown."""

from __future__ import annotations

import argparse
import re
import shlex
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
RAW_ZCODE = re.compile(r"(?:zcode\.cjs|ZCODE_CJS)")
IDENTITY_FLAGS = ("--task", "--branch", "--base", "--controller-root")
SHELL_CONTROL = frozenset({";", ";;", ";&", ";;&", "&", "&&", "|", "||", "(", ")"})
SHELL_PREFIXES = frozenset({"!", "if", "then", "elif", "while", "until", "do"})
NON_EXECUTING_REFERENCES = frozenset({"echo", "printf"})
NESTED_SHELLS = frozenset({"bash", "sh", "zsh", "ksh", "dash"})
UNCONDITIONAL_OPS = {None, ";"}
FUNCTION_DEF_NEXT = frozenset({"()", "(", "(){"})
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")


def diagnostic(path: Path, line: int, message: str) -> str:
    return f"{path.as_posix()}:{line}: {message}"


def is_continued(line: str) -> bool:
    stripped = line.rstrip()
    backslashes = len(stripped) - len(stripped.rstrip("\\"))
    return backslashes % 2 == 1


def shell_units(command: str) -> list[tuple[str | None, list[str]]]:
    """Return (operator, tokens) units with comments and quoting resolved."""

    normalized = re.sub(r"\\\r?\n", " ", command)
    lexer = shlex.shlex(normalized, posix=True, punctuation_chars=";&|()")
    lexer.whitespace_split = True
    lexer.commenters = "#"
    units: list[tuple[str | None, list[str]]] = []
    segment: list[str] = []
    last_op: str | None = None
    for token in lexer:
        if token in SHELL_CONTROL:
            if segment:
                units.append((last_op, segment))
                segment = []
            last_op = token
        else:
            segment.append(token)
    if segment:
        units.append((last_op, segment))
    return units


def shell_segments(command: str) -> list[list[str]]:
    """Return executable command segments with comments and quoting resolved."""

    return [tokens for _, tokens in shell_units(command)]


def first_word(tokens: list[str]) -> str:
    index = 0
    while index < len(tokens):
        if ASSIGNMENT.match(tokens[index]):
            index += 1
            continue
        return tokens[index]
    return ""


def command_name(tokens: list[str]) -> str:
    index = 0
    while index < len(tokens):
        token = tokens[index]
        if ASSIGNMENT.match(token) or token in SHELL_PREFIXES:
            index += 1
            continue
        return token.rsplit("/", maxsplit=1)[-1]
    return ""


def is_wait_function_definition(tokens: list[str]) -> bool:
    index = 0
    while index < len(tokens) and ASSIGNMENT.match(tokens[index]):
        index += 1
    if index >= len(tokens):
        return False
    if tokens[index] == "function":
        return (
            index + 1 < len(tokens)
            and tokens[index + 1].rstrip("()") == "glm_bounded_wait"
        )
    if tokens[index] != "glm_bounded_wait":
        return False
    return index + 1 < len(tokens) and tokens[index + 1] in FUNCTION_DEF_NEXT


def is_unconditional_wait(op: str | None, tokens: list[str]) -> bool:
    if op not in UNCONDITIONAL_OPS:
        return False
    if is_wait_function_definition(tokens):
        return False
    return first_word(tokens) == "glm_bounded_wait"


def is_unconditional_start(op: str | None, tokens: list[str]) -> bool:
    if op not in UNCONDITIONAL_OPS:
        return False
    return first_word(tokens) == "glm_bounded_start"


def nested_shell_texts(tokens: list[str]) -> list[str]:
    texts: list[str] = []
    index = 0
    while index < len(tokens):
        name = tokens[index].rsplit("/", maxsplit=1)[-1]
        if name in NESTED_SHELLS:
            cursor = index + 1
            while cursor < len(tokens):
                token = tokens[cursor]
                if token == "-c" and cursor + 1 < len(tokens):
                    texts.append(tokens[cursor + 1])
                    break
                if token.startswith("-") and token != "-c":
                    cursor += 1
                    continue
                break
        elif name == "eval" and index + 1 < len(tokens):
            texts.append(" ".join(tokens[index + 1 :]))
        index += 1
    return texts


def is_dispatch_token(token: str) -> bool:
    return token.rsplit("/", maxsplit=1)[-1] == "glm-dispatch.sh"


def has_flag(tokens: list[str], flag: str) -> bool:
    return any(token == flag or token.startswith(flag + "=") for token in tokens)


def has_yolo_mode(tokens: list[str]) -> bool:
    for index, token in enumerate(tokens):
        if token == "--mode" and index + 1 < len(tokens) and tokens[index + 1] == "yolo":
            return True
        if token == "--mode=yolo":
            return True
    return False


def scan_shell_block(path: Path, commands: list[tuple[int, str]], end_line: int) -> list[str]:
    errors: list[str] = []
    pending_start = 0

    for line, command in commands:
        try:
            units = shell_units(command)
        except ValueError as error:
            if DISPATCH.search(command) or "glm_bounded_" in command:
                errors.append(diagnostic(path, line, f"cannot parse shell command: {error}"))
            continue

        for op, tokens in units:
            executable = command_name(tokens)
            is_reference = executable in NON_EXECUTING_REFERENCES
            has_dispatch = not is_reference and any(
                is_dispatch_token(token) for token in tokens
            )
            has_start = is_unconditional_start(op, tokens)
            has_wait = is_unconditional_wait(op, tokens)

            if not is_reference and any(RAW_ZCODE.search(token) for token in tokens) \
                and has_yolo_mode(tokens):
                errors.append(diagnostic(path, line, "raw write-capable ZCode invocation"))

            if has_dispatch and not has_start:
                errors.append(
                    diagnostic(path, line, "direct dispatch lacks glm_bounded_start")
                )

            if has_dispatch and has_start:
                missing = [flag for flag in IDENTITY_FLAGS if not has_flag(tokens, flag)]
                if missing:
                    errors.append(
                        diagnostic(
                            path,
                            line,
                            "dispatch command lacks " + " ".join(missing),
                        )
                    )

            if has_wait:
                if pending_start:
                    pending_start = 0
            elif has_dispatch and has_start:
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

            for nested in nested_shell_texts(tokens):
                errors.extend(scan_shell_block(path, [(line, nested)], line))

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

    errors: list[str] = []
    inside = False
    shell_block = False
    historical_section = False
    historical_block = False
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
            if re.match(r"^ {0,3}#{1,6}(?:\s|$)", line):
                historical_section = False
            if HISTORICAL_MARKER in line:
                historical_section = True
                continue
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
            historical_block = historical_section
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
            if shell_block and not historical_block:
                errors.extend(scan_shell_block(path, commands, number))
            inside = False
            shell_block = False
            historical_block = False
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
        if shell_block and not historical_block:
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
