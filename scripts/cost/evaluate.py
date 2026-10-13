"""Compile one source and ask pluc for a verdict, a cost, and sizes.

A rejected run has no cost. ``reject_kind`` is ``check`` when pluc reports
an error term (the script failed a check) and ``evaluator`` when the
machine rejects the term for another reason. Both verdicts are ``reject``.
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


def classify(returncode: int, stdout: str, stderr: str) -> tuple[str, Optional[str], Optional[int], Optional[int]]:
    """Return verdict, reject_kind, cpu, memory."""
    match = COST_RE.search(stdout) or COST_RE.search(stderr)
    cpu = int(match.group(1)) if match else None
    memory = int(match.group(2)) if match else None
    if returncode == 0 and UNIT_MARK in stdout:
        return "accept", None, cpu, memory
    if returncode == 0:
        return "reject", "non_unit", cpu, memory
    blob = stdout + "\n" + stderr
    if "Encountered error term" in blob:
        return "reject", "check", None, None
    return "reject", "evaluator", None, None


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
        return {
            "verdict": "reject",
            "reject_kind": "evaluator",
            "cpu": None,
            "memory": None,
        }
    stdout = proc.stdout.decode("utf-8", "replace")
    stderr = proc.stderr.decode("utf-8", "replace")
    verdict, kind, cpu, memory = classify(proc.returncode, stdout, stderr)
    return {
        "verdict": verdict,
        "reject_kind": kind,
        "cpu": cpu,
        "memory": memory,
    }


def file_sha256(path: Path) -> str:
    return sha256_file(path)
