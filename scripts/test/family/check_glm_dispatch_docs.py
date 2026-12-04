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
SHELL_PREFIXES = frozenset(
    {"!", "if", "then", "elif", "else", "while", "until", "for", "select", "do"}
)
NON_EXECUTING_REFERENCES = frozenset({"echo", "printf"})
NESTED_SHELLS = frozenset({"bash", "sh", "zsh", "ksh", "dash"})
NESTED_SHELL_OPTIONS_WITH_ARGUMENT = frozenset(
    {"-O", "+O", "--init-file", "--rcfile"}
)
NESTED_SHELL_LONG_OPTIONS_WITH_ARGUMENT = ("--init-file=", "--rcfile=")
UNCONDITIONAL_OPS = {None, ";"}
FUNCTION_DEF_NEXT = frozenset({"()", "(", "(){"})
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
VARIABLE_REFERENCE = re.compile(
    r"^\$(?:([A-Za-z_][A-Za-z0-9_]*)|\{([A-Za-z_][A-Za-z0-9_]*)\})$"
)
PARAMETER_REFERENCE = re.compile(
    r"^\$\{([A-Za-z_][A-Za-z0-9_]*)(:?[-+?=])([^{}`]*)\}$"
)
EXPANSION_NAME = re.compile(r"\$(?:\{([A-Za-z_][A-Za-z0-9_]*)|([A-Za-z_][A-Za-z0-9_]*))")
DISPATCH_ALTERNATIVE = re.compile(r"glm-dispatch\.sh(?=[^A-Za-z0-9_.-]|$)")
CONTROL_OPEN = frozenset({"if", "while", "until", "for", "select", "case"})
CONTROL_CLOSE = {"fi": "if", "done": "loop", "esac": "case", "}": "function"}


def diagnostic(path: Path, line: int, message: str) -> str:
    return f"{path.as_posix()}:{line}: {message}"


def is_continued(line: str) -> bool:
    stripped = line.rstrip()
    backslashes = len(stripped) - len(stripped.rstrip("\\"))
    if backslashes % 2 == 1:
        return True
    lexer = shlex.shlex(line, posix=True, punctuation_chars=";&|()")
    lexer.whitespace_split = True
    lexer.commenters = "#"
    try:
        tokens = list(lexer)
    except ValueError:
        # A quoted shell word can continue across a physical newline. Keep the
        # logical command together so the full-block parse can reject it if the
        # quote never closes.
        return True
    # DEF-G-04: a trailing `|` (pipeline into the next line) also continues
    # the logical command.
    return bool(tokens) and tokens[-1] in {"&&", "||", "|"}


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


def command_index(tokens: list[str]) -> int | None:
    index = 0
    while index < len(tokens):
        token = tokens[index]
        if ASSIGNMENT.match(token) or token in SHELL_PREFIXES:
            index += 1
            continue
        return index
    return None


def command_name(tokens: list[str]) -> str:
    index = command_index(tokens)
    if index is None:
        return ""
    return tokens[index].rsplit("/", maxsplit=1)[-1]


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


def is_unconditional_wait(
    op: str | None, tokens: list[str], under_control: bool = False
) -> bool:
    if op not in UNCONDITIONAL_OPS or under_control:
        return False
    if is_wait_function_definition(tokens):
        return False
    return first_word(tokens) == "glm_bounded_wait"


def is_unconditional_start(
    op: str | None, tokens: list[str], under_control: bool = False
) -> bool:
    if op not in UNCONDITIONAL_OPS or under_control:
        return False
    return first_word(tokens) == "glm_bounded_start"


def resolve_static_text(text: str, variables: dict[str, str]) -> str:
    match = VARIABLE_REFERENCE.fullmatch(text)
    if match is not None:
        name = match.group(1) or match.group(2)
        return variables.get(name, text)
    parameter = PARAMETER_REFERENCE.fullmatch(text)
    if parameter is not None:
        name, operator, alternative = parameter.groups()
        if name in variables:
            value = variables[name]
            # A colon tests both unset and empty; without it, a known empty
            # assignment is still set. Never evaluate shell text here.
            present = bool(value) if operator.startswith(":") else True
            if operator.endswith("+"):
                return alternative if present else ""
            if present:
                return value
            if operator.endswith(("-", "=")):
                return alternative
            # The shell refuses the missing/empty required parameter.
    return text


def update_static_variables(tokens: list[str], variables: dict[str, str]) -> None:
    """Retain proved literal assignments and possible literal default writes."""

    def remember(name: str, value: str) -> None:
        value = resolve_static_text(value, variables)
        if "$" not in value and "`" not in value:
            variables[name] = value
        elif may_dispatch(value, variables):
            # A conservative classification sentinel, not an expanded value.
            # Retain possible dispatch through later aliases and transforms.
            variables[name] = "./glm-dispatch.sh"
        else:
            variables.pop(name, None)

    for token in tokens:
        parameter = PARAMETER_REFERENCE.fullmatch(token)
        if parameter is not None:
            name, operator, alternative = parameter.groups()
            if operator.endswith("=") and (
                name not in variables
                or (operator.startswith(":") and not variables[name])
            ):
                # An unknown environment value may prevent this write, but a
                # later executable use must still account for this alternative.
                remember(name, alternative)

    if not tokens or not all(ASSIGNMENT.match(token) for token in tokens):
        if command_name(tokens) == "unset":
            for name in tokens[1:]:
                variables.pop(name, None)
        return
    for assignment in tokens:
        name, value = assignment.split("=", maxsplit=1)
        remember(name, value)


def nested_shell_texts(tokens: list[str], variables: dict[str, str]) -> list[str]:
    texts: list[str] = []
    index = 0
    while index < len(tokens):
        name = tokens[index].rsplit("/", maxsplit=1)[-1]
        if name in NESTED_SHELLS:
            cursor = index + 1
            while cursor < len(tokens):
                token = tokens[cursor]
                if token == "--":
                    break
                if token in NESTED_SHELL_OPTIONS_WITH_ARGUMENT:
                    cursor += 2
                    continue
                if token.startswith(NESTED_SHELL_LONG_OPTIONS_WITH_ARGUMENT):
                    cursor += 1
                    continue
                if token == "-c" or (
                    token.startswith("-")
                    and not token.startswith("--")
                    and "c" in token[1:]
                ):
                    if cursor + 1 < len(tokens):
                        texts.append(resolve_static_text(tokens[cursor + 1], variables))
                    break
                if token.startswith("-"):
                    cursor += 1
                    continue
                break
        elif name == "eval" and index + 1 < len(tokens):
            arguments = [
                resolve_static_text(token, variables)
                for token in tokens[index + 1 :]
                if token != "--"
            ]
            texts.append(" ".join(arguments))
        index += 1
    return texts


def control_opener(tokens: list[str]) -> str | None:
    word = first_word(tokens)
    if word in CONTROL_OPEN:
        return "loop" if word in {"while", "until", "for", "select"} else word
    index = 0
    while index < len(tokens) and ASSIGNMENT.match(tokens[index]):
        index += 1
    if index >= len(tokens):
        return None
    if tokens[index] == "function":
        return "function"
    if index + 1 < len(tokens) and tokens[index + 1] in FUNCTION_DEF_NEXT:
        return "function"
    return None


def close_control(tokens: list[str], controls: list[str]) -> None:
    closer = CONTROL_CLOSE.get(first_word(tokens))
    if closer is None:
        return
    for index in range(len(controls) - 1, -1, -1):
        if controls[index] == closer:
            del controls[index:]
            return


def heredoc_delimiters(command: str) -> list[tuple[str, bool]]:
    """Return shell here-document delimiters in consumption order."""

    normalized = re.sub(r"\\\r?\n", " ", command)
    lexer = shlex.shlex(normalized, posix=True, punctuation_chars=";&|()<>")
    lexer.whitespace_split = True
    lexer.commenters = "#"
    tokens = list(lexer)
    delimiters: list[tuple[str, bool]] = []
    for index, token in enumerate(tokens):
        if token != "<<" or index + 1 >= len(tokens):
            continue
        delimiter = tokens[index + 1]
        strip_tabs = delimiter.startswith("-")
        if strip_tabs:
            delimiter = delimiter[1:]
        if delimiter:
            delimiters.append((delimiter, strip_tabs))
    return delimiters


def is_dispatch_token(token: str) -> bool:
    return token.rsplit("/", maxsplit=1)[-1] == "glm-dispatch.sh"


def may_dispatch(token: str, variables: dict[str, str]) -> bool:
    """Recognize possible dispatch without implementing a shell interpreter.

    Resolved literal words retain the exact ordinary check. For expansions we
    cannot reduce, a literal alternative or a known dispatch-valued variable
    requires the same bounded protocol. Pattern edits are not proof that the
    executable stopped being the dispatcher.
    """
    if is_dispatch_token(token):
        return True
    if "$" not in token:
        return False
    if DISPATCH_ALTERNATIVE.search(token):
        return True
    return any(is_dispatch_token(variables.get(match.group(1) or match.group(2), ""))
               for match in EXPANSION_NAME.finditer(token))


def has_flag(tokens: list[str], flag: str) -> bool:
    return any(token == flag or token.startswith(flag + "=") for token in tokens)


def has_yolo_mode(tokens: list[str]) -> bool:
    for index, token in enumerate(tokens):
        if token == "--mode" and index + 1 < len(tokens) and tokens[index + 1] == "yolo":
            return True
        if token == "--mode=yolo":
            return True
    return False


def scan_shell_block(
    path: Path,
    commands: list[tuple[int, str]],
    end_line: int,
    *,
    execution_is_unconditional: bool = True,
    recursion_depth: int = 0,
) -> list[str]:
    errors: list[str] = []
    pending_start = 0
    variables: dict[str, str] = {}
    controls: list[str] = []

    if recursion_depth > 8:
        return [diagnostic(path, end_line, "nested shell command exceeds scan depth")]

    for line, command in commands:
        try:
            units = shell_units(command)
        except ValueError as error:
            if DISPATCH.search(command) or "glm_bounded_" in command:
                errors.append(diagnostic(path, line, f"cannot parse shell command: {error}"))
            continue

        for op, tokens in units:
            # Resolve known literal words before classifying executables and
            # bounded dispatch arguments. Do not execute shell expansion.
            resolved_tokens = [resolve_static_text(token, variables) for token in tokens]
            close_control(tokens, controls)
            opener = control_opener(tokens)
            if opener is not None:
                controls.append(opener)
            under_control = bool(controls) or not execution_is_unconditional
            executable = command_name(resolved_tokens)
            is_reference = executable in NON_EXECUTING_REFERENCES
            executable_index = command_index(resolved_tokens)
            executable_tokens = (
                resolved_tokens[executable_index:] if executable_index is not None else []
            )
            has_dispatch = not is_reference and any(
                may_dispatch(token, variables) for token in executable_tokens
            )
            has_start = is_unconditional_start(op, resolved_tokens, under_control)
            has_wait = is_unconditional_wait(op, resolved_tokens, under_control)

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

            for nested in nested_shell_texts(tokens, variables):
                errors.extend(
                    scan_shell_block(
                        path,
                        [(line, nested)],
                        line,
                        execution_is_unconditional=(
                            not under_control and op in UNCONDITIONAL_OPS
                        ),
                        recursion_depth=recursion_depth + 1,
                    )
                )

            update_static_variables(tokens, variables)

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
    fence_indent = 0
    commands: list[tuple[int, str]] = []
    command_line = 0
    command_parts: list[str] = []
    pending_heredocs: list[tuple[str, bool]] = []

    def flush_command() -> None:
        nonlocal command_line, command_parts, pending_heredocs
        if command_parts:
            command = "\n".join(command_parts)
            commands.append((command_line, command))
            try:
                pending_heredocs.extend(heredoc_delimiters(command))
            except ValueError:
                # scan_shell_block reports relevant shell parse failures with
                # the command's source location.
                pass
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
            fence_indent = len(match.group("indent"))
            commands = []
            command_line = 0
            command_parts = []
            pending_heredocs = []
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
            content_line = line
            stripped_indent = 0
            while stripped_indent < fence_indent \
                and stripped_indent < len(content_line) \
                and content_line[stripped_indent] == " ":
                stripped_indent += 1
            content_line = content_line[stripped_indent:]
            if pending_heredocs:
                delimiter, strip_tabs = pending_heredocs[0]
                candidate = (
                    content_line.lstrip("\t") if strip_tabs else content_line
                )
                if candidate == delimiter:
                    pending_heredocs.pop(0)
                continue
            if not command_parts:
                command_line = number
            command_parts.append(content_line)
            if not is_continued(content_line):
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
