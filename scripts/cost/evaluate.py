"""Compile one source and ask pluc for a verdict, a cost, and sizes.

A verdict is ``accept`` or ``reject`` only when the script ran. ``reject_kind``
is ``check`` for an error term and ``evaluator`` for a runtime builtin fault.
Anything else — a parse failure, a timeout, a signal, a missing tool, a
compile failure, or an unknown exit — is an experiment error. An error is
not a rejection, and two errors do not compare equal.
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path
from typing import Optional, Sequence

from cost.fee import double_cbor_wrap, sha256_bytes, sha256_file, witness_size


COST_RE = re.compile(r"cpu:\s*(\d+)\s*\|\s*mem:\s*(\d+)")
UNIT_MARK = "(con unit ())"


def compiler_path(compiler: str, bindir: Optional[Path]) -> Path:
    if bindir is None:
        return Path(compiler)
    return bindir / compiler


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
        match = COST_RE.search(stdout) or COST_RE.search(stderr)
        cpu = int(match.group(1)) if match else None
        memory = int(match.group(2)) if match else None
        if UNIT_MARK in stdout:
            return "accept", None, cpu, memory
        return "reject", "non_unit", cpu, memory
    blob = stdout + "\n" + stderr
    if "Parse error" in blob or "Error parsing" in blob:
        return "error", "parse", None, None
    if "Encountered error term" in blob:
        return "reject", "check", None, None
    if "Type mismatch:" in blob or "Evaluation error:" in blob:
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
