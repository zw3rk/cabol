"""Compile one source and ask pluc for a verdict, a cost, and sizes.

A verdict is ``accept`` or ``reject`` only when the script ran. ``reject_kind``
is ``check`` for an error term and ``evaluator`` for a runtime builtin fault.
Anything else — a parse failure, a timeout, a signal, a missing tool, a
compile failure, or an unknown exit — is an experiment error. An error is
not a rejection, and two errors do not compare equal.
"""

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path
from typing import Optional, Sequence

from cost.fee import double_cbor_wrap, sha256_bytes, sha256_file, witness_size


# OCaml int on a 64-bit runtime. The cost grammar in pluc_process.ml rejects
# a decimal that does not fit, and it rejects zero.
_MAX_COST = 2**62 - 1
_UNIT_TERM = "(con unit ())"
_PROGRAM_RE = re.compile(r"\(program\s+(\d+\.\d+\.\d+)\s+(.*)\)\s*$")


def _missing_compiler(name: str) -> FileNotFoundError:
    exc = FileNotFoundError(name)
    exc.filename = name
    return exc


def resolve_compiler(name: str, bindir: Optional[Path]) -> Path:
    """Absolute path of the compiler that will run.

    ``bindir`` selects that directory. Otherwise the name is looked up
    on PATH. A same-named file in the working directory is not chosen
    unless PATH selects it.
    """
    if bindir is not None:
        path = (bindir / name).resolve()
    else:
        found = shutil.which(name)
        if found is None:
            raise _missing_compiler(name)
        path = Path(found).resolve()
    if not path.is_file():
        raise _missing_compiler(name)
    return path


def compiler_path(compiler: str, bindir: Optional[Path]) -> Path:
    return resolve_compiler(compiler, bindir)


def params_argv(params_json: Optional[str], work: Path, case_id: str) -> list[str]:
    """Write a deployment sidecar and return ``--params <path>``.

    The path sits in the stable work directory, so the recorded compile
    command is the same on a second run with the same ``--work``.
    """
    if not params_json:
        return []
    path = work / f"{case_id}.params.json"
    path.write_text(params_json, encoding="utf-8")
    return ["--params", str(path)]


def compile_argv(
    compiler: str,
    source: Path,
    output: Path,
    *,
    bindir: Optional[Path] = None,
    binary: Optional[Path] = None,
    extra: Sequence[str] = (),
    profile: Optional[str] = None,
) -> list[str]:
    program = str(binary) if binary is not None else str(compiler_path(compiler, bindir))
    if profile == "cardalog-source":
        # The default `compile FILE -o` route refuses a narrowing-surface
        # program. This is the public profile that emits its UPLC. `--out`
        # is the pretty text, the same layout as `compile FILE -o`.
        side = output.parent
        stem = output.name
        return [
            program,
            "compile",
            "--family-diagnostic",
            "--source",
            str(source),
            "--out",
            str(output),
            "--compact-out",
            str(side / f"{stem}.compact"),
            "--map",
            str(side / f"{stem}.map"),
            "--fingerprint",
            str(side / f"{stem}.fp"),
            "--blueprint",
            str(side / f"{stem}.bp"),
            *extra,
        ]
    return [program, "compile", str(source), "-o", str(output), *extra]


def artifact_paths(output: Path, profile: Optional[str]) -> list[Path]:
    """UPLC output, plus the CardaLog profile sidecars written beside it."""
    paths = [output]
    if profile == "cardalog-source":
        side = output.parent
        stem = output.name
        for suffix in (".compact", ".map", ".fp", ".bp"):
            paths.append(side / f"{stem}{suffix}")
    return paths


def clear_artifacts(paths: Sequence[Path]) -> None:
    """Remove a previous compile's files so a silent compiler cannot reuse them."""
    for path in paths:
        if path.is_symlink() or path.is_file():
            path.unlink()


def artifacts_were_written(paths: Sequence[Path]) -> bool:
    return all(path.is_file() and path.stat().st_size > 0 for path in paths)


def run_compile(
    argv: Sequence[str],
    *,
    cwd: Path,
    timeout: int = 180,
) -> tuple[int, str]:
    try:
        proc = subprocess.run(
            list(argv),
            cwd=str(cwd),
            capture_output=True,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as exc:
        return 124, f"compile timed out after {timeout}s: {exc}"
    text = (proc.stderr or b"").decode("utf-8", "replace")
    out = (proc.stdout or b"").decode("utf-8", "replace")
    if proc.returncode != 0:
        return proc.returncode, (text or out)[-800:]
    return 0, ""


def pluc_version(pluc: str = "pluc", timeout: int = 30) -> str:
    proc = subprocess.run(
        [pluc, "--version"],
        capture_output=True,
        text=True,
        timeout=timeout,
        check=False,
    )
    line = (proc.stdout or proc.stderr or "").strip().splitlines()
    return line[0] if line else ""


def flat_encoding(uplc: Path, pluc: str = "pluc", timeout: int = 60) -> bytes:
    proc = subprocess.run(
        [pluc, "--echo", "--output-format", "flat", str(uplc)],
        capture_output=True,
        timeout=timeout,
        check=False,
    )
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or b"").decode("utf-8", "replace")[-400:]
        raise RuntimeError(f"pluc flat encoding failed: {detail}")
    return proc.stdout


def script_sizes(uplc: Path, pluc: str = "pluc") -> dict:
    text = uplc.read_bytes()
    flat = flat_encoding(uplc, pluc=pluc)
    wrapped = double_cbor_wrap(flat)
    return {
        "text_bytes": len(text),
        "flat_bytes": len(flat),
        "witness_bytes": len(wrapped),
        "uplc_sha256": sha256_bytes(text),
    }


def parse_cost_line(line: str) -> Optional[tuple[int, int]]:
    """One complete cost line, the grammar in ``src/backend/pluc_process.ml``.

    The line must be ``({cpu: <positive> | mem: <positive>})`` and nothing
    else. A cost-like string inside a result is not a cost line.
    """
    index = 0
    length = len(line)

    def skip() -> None:
        nonlocal index
        while index < length and line[index] in " \t\r":
            index += 1

    def expect_char(expected: str) -> bool:
        nonlocal index
        skip()
        if index >= length or line[index] != expected:
            return False
        index += 1
        return True

    def expect_literal(expected: str) -> bool:
        nonlocal index
        skip()
        end = index + len(expected)
        if line[index:end] != expected:
            return False
        index = end
        return True

    def positive_decimal() -> Optional[int]:
        nonlocal index
        skip()
        value = 0
        saw_digit = False
        while index < length and "0" <= line[index] <= "9":
            saw_digit = True
            digit = ord(line[index]) - 48
            if value > (_MAX_COST - digit) // 10:
                return None
            value = value * 10 + digit
            index += 1
        if not saw_digit or value <= 0:
            return None
        return value

    if not (
        expect_char("(")
        and expect_char("{")
        and expect_literal("cpu")
        and expect_char(":")
    ):
        return None
    cpu = positive_decimal()
    if cpu is None or not (
        expect_char("|") and expect_literal("mem") and expect_char(":")
    ):
        return None
    memory = positive_decimal()
    if memory is None or not (expect_char("}") and expect_char(")")):
        return None
    skip()
    if index != length:
        return None
    return cpu, memory


def _balanced_term(term: str) -> bool:
    depth = 0
    for character in term:
        if character == "(":
            depth += 1
        elif character == ")":
            depth -= 1
            if depth < 0:
                return False
    return depth == 0 and term.startswith("(")


def program_term(line: str) -> Optional[str]:
    """The term of one ``(program VERSION TERM)`` line, or None."""
    match = _PROGRAM_RE.fullmatch(line.strip(" \t\r"))
    if match is None:
        return None
    term = match.group(2)
    if not _balanced_term(term):
        return None
    return term


def _classify_success(stdout: str, stderr: str) -> tuple[str, Optional[str], Optional[int], Optional[int]]:
    """Exit 0: one program term and one cost line, or an experiment error."""
    if stderr.strip(" \t\r\n"):
        return "error", "malformed_output", None, None
    costs: list[tuple[int, int]] = []
    terms: list[str] = []
    for line in stdout.splitlines():
        if line.strip(" \t\r") == "":
            continue
        cost = parse_cost_line(line)
        if cost is not None:
            costs.append(cost)
            continue
        term = program_term(line)
        if term is None:
            return "error", "malformed_output", None, None
        terms.append(term)
    if len(costs) == 0:
        return "error", "missing_cost", None, None
    if len(costs) != 1 or len(terms) != 1:
        return "error", "ambiguous_cost" if len(costs) != 1 else "malformed_output", None, None
    cpu, memory = costs[0]
    if terms[0] == _UNIT_TERM:
        return "accept", None, cpu, memory
    return "reject", "non_unit", cpu, memory


def _diagnostic(stdout: str, stderr: str) -> str:
    text = (stderr or stdout).strip()
    if len(text) > 2000:
        return text[-2000:]
    return text


def classify(returncode: int, stdout: str, stderr: str) -> tuple[str, Optional[str], Optional[int], Optional[int]]:
    """Return verdict, detail, cpu, memory.

    ``detail`` is a reject kind when the verdict is ``reject``, and an
    error category when the verdict is ``error``. A negative return code
    is a signal. Parse failures and unknown exits are errors. An error
    term is ``check``; any other recognized evaluation failure is the
    runtime-fault kind ``evaluator``.
    """
    if returncode < 0:
        return "error", "signal", None, None
    if returncode == 0:
        return _classify_success(stdout, stderr)
    blob = stdout + "\n" + stderr
    if "Parse error" in blob or "Error parsing" in blob:
        return "error", "parse", None, None
    if "Encountered error term" in blob:
        return "reject", "check", None, None
    if (
        "Type mismatch:" in blob
        or "Evaluation error:" in blob
        or "Case out of bounds" in blob
    ):
        return "reject", "evaluator", None, None
    return "error", "unknown_exit", None, None


def error_outcome(category: str, diagnostic: str, returncode: Optional[int] = None) -> dict:
    """An experiment error. ``reject_kind`` stays null so it cannot match a rejection."""
    return {
        "verdict": "error",
        "reject_kind": None,
        "error": category,
        "returncode": returncode,
        "diagnostic": diagnostic,
        "cpu": None,
        "memory": None,
    }


def evaluate_arg(
    uplc: Path,
    arg: str,
    *,
    pluc: str = "pluc",
    timeout: int = 60,
) -> dict:
    try:
        proc = subprocess.run(
            [pluc, "--costs-stdout", str(uplc), "--arg", arg],
            capture_output=True,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return error_outcome("timeout", f"evaluator timed out after {timeout}s")
    except FileNotFoundError:
        return error_outcome("missing_tool", f"evaluator not found: {pluc}")
    stdout = proc.stdout.decode("utf-8", "replace")
    stderr = proc.stderr.decode("utf-8", "replace")
    verdict, detail, cpu, memory = classify(proc.returncode, stdout, stderr)
    if verdict == "error":
        return error_outcome(detail or "unknown_exit", _diagnostic(stdout, stderr), proc.returncode)
    return {
        "verdict": verdict,
        "reject_kind": detail,
        "error": None,
        "returncode": proc.returncode,
        "diagnostic": "",
        "cpu": cpu,
        "memory": memory,
    }


def file_sha256(path: Path) -> str:
    return sha256_file(path)
