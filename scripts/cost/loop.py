#!/usr/bin/env python3
"""Experiment loop for the cost auto-research program.

One experiment is one compiler change written by a worker (an AI coding
agent run by a command template). The script, not the worker, builds,
measures, guards, and judges. Kept experiments are not merged: the
script prints the branch and the controller reviews every kept change
for dropped checks.

Commands:

``run``
    Run experiments until the budget stops the loop. Each experiment
    takes the first hypothesis whose key is not in the log, prepares a
    warm worktree slot on its own branch from the baseline commit,
    runs the worker, then builds, measures, guards, and judges.
``judge``
    Judge one existing slot commit without a worker: build, measure,
    guard, decide. Used for review and for tests. The slot tree must
    be clean, so the measured work is exactly the recorded commit.
``status``
    Print a summary of the experiment log.

Inputs:

* The ranked hypothesis file: JSON lines. Each line has ``key`` (unique,
  stable), ``title``, ``languages`` (language scope), ``order`` (the work
  order text for the worker), and ``predicted_gain``. Only ``key`` and
  ``order`` are required.
* The baseline directory: ``baseline.json`` (baseline commit, compiler
  binary hashes, protocol parameter hash, evaluator version),
  ``measure.json`` (baseline rows from ``measure.py``), ``matrix.json``
  (baseline matrix from ``guard.py matrix``), and ``parameters.json``
  (the protocol parameter file; its hash must match ``baseline.json``).
* The experiment log: JSON lines, one row per experiment. Discarded
  experiments stay in the log, so nobody repeats them.

Keep rule (ruling 2 and the plan's defences): per program, the fee
score must not rise; at least one language's total fee score over its
programs must fall by at least 0.5 %, or (ruling 29) at least one
program's fee score must fall by at least 2 %. CPU, memory and size are recorded
next to the score; a change that raises any raw metric while the score
falls is kept but flagged ``trade-off``. Any guard verdict flip, any
difference across the five locked fixtures, or any experiment error
discards. Programs no work order names are measured too: every run
measures the whole manifest.

Exit codes:

* 0: ``run`` finished (budget or hypotheses exhausted); ``judge`` kept;
  ``status`` printed.
* 1: ``judge`` discarded.
* 2: usage or input error: bad arguments, an unreadable hypothesis,
  baseline, or log file, a dirty slot for ``judge``, or a baseline
  that contains experiment errors.
* 3: environment failure: git, direnv, dune, the compiler install, or
  the evaluator pin is unusable.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import re
import shlex
import shutil
import signal
import stat
import subprocess
import sys
import tarfile
import tempfile
import time
import uuid
from datetime import datetime, timezone
from decimal import Decimal, InvalidOperation
from fractions import Fraction
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cost import guard as guard_mod  # noqa: E402
from cost.fee import sha256_bytes, sha256_file  # noqa: E402


FIXED_PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

LOCKED_CASE_IDS = (
    "locked-fc01-cabol",
    "locked-fc01-pascard",
    "locked-fc01-adabasic",
    "locked-fc01-karda",
    "locked-fc01-cardalog",
)
LOCKED_REFERENCE = "locked-fc01-pascard"

# A diff touching any of these discards the experiment: the worker may
# not edit tests, the benchmark, the harness, the guard, the build, the
# locked fixtures, the slot environment file, or any Midnight file.
# ``scripts/`` is refused as a whole because the harness entrypoints
# expose it as their Python import root: a committed worker module
# there (for example ``scripts/shutil.py``) would shadow the standard
# library for both harness processes. ``.envrc`` is refused exactly:
# the slot environment is never re-evaluated after the worker runs.
REFUSED_PREFIXES = (
    "test/",
    "scripts/",
    "scripts/cost/",
    "scripts/test/",
    "bench/",
    "test/family/locked_fc01/",
    "lode/MIDNIGHT",
    "lode/midnight-",
    "_build-mre",
    "_build-m2b",
)
REFUSED_EXACT = frozenset({"Makefile", ".envrc"})
REFUSED_SUFFIXES = (".compact",)

# Protected directory roots. A bare root (for example a gitlink at
# ``bench``) refuses exactly like a descendant (``bench/...``).
REFUSED_DIR_ROOTS = (
    "test",
    "scripts",
    "scripts/cost",
    "scripts/test",
    "bench",
)

DEFAULT_TOTAL_SECONDS = 8 * 3600
DEFAULT_MAX_EXPERIMENTS = 40
DEFAULT_MAX_STREAK = 8
DEFAULT_WORKER_TIMEOUT = 3600
DEFAULT_BUILD_TIMEOUT = 1800
DEFAULT_MEASURE_TIMEOUT = 3600
DEFAULT_GUARD_TIMEOUT = 7200

# At least one language total must fall by 1/200 (ruling: 0.5 %), or one
# scored program (a case in one context) by 1/50 (ruling 29, 2026-10-18: a
# single-program win such as a locked fixture going from 44.7M to 42.4M CPU
# moves its language total by only 0.3 %). The decision uses exact
# rational arithmetic (fees converted exactly to fractions.Fraction, totals
# and drops summed exactly), so no Decimal context rounding, underflow or
# precision limit can turn an unchanged or smaller drop into a win; the
# Decimal totals are kept for reporting only.
IMPROVEMENT_DIVISOR = 200
PROGRAM_IMPROVEMENT_DIVISOR = 50

BRANCH_PREFIX = "family/cost-exp"

RAW_METRICS = ("cpu", "memory", "witness_bytes", "flat_bytes", "text_bytes")


class LoopError(Exception):
    """A fatal loop failure. ``code`` is the process exit code."""

    def __init__(self, code: int, message: str, *, timeout: bool = False) -> None:
        super().__init__(message)
        self.code = code
        self.timeout = timeout


def utcnow() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def dumps(value: object) -> str:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def controller_root() -> Path:
    return Path(__file__).resolve().parents[2]


# Hypotheses and the log.


def load_hypotheses(path: Path) -> list[dict]:
    """Ranked hypotheses in file order. ``key`` and ``order`` are required."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise LoopError(2, f"cannot read hypotheses {path}: {exc}")
    hypotheses = []
    seen = set()
    for lineno, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError as exc:
            raise LoopError(2, f"{path}:{lineno}: not JSON: {exc}")
        if not isinstance(row, dict):
            raise LoopError(2, f"{path}:{lineno}: not an object")
        key = row.get("key")
        if not isinstance(key, str) or not key:
            raise LoopError(2, f"{path}:{lineno}: missing key")
        if key in seen:
            raise LoopError(2, f"{path}:{lineno}: duplicate key {key}")
        seen.add(key)
        if not isinstance(row.get("order"), str) or not row["order"].strip():
            raise LoopError(2, f"{path}:{lineno}: {key} has no work order")
        hypotheses.append(
            {
                "key": key,
                "title": row.get("title", ""),
                "languages": row.get("languages", []),
                "order": row["order"],
                "predicted_gain": row.get("predicted_gain"),
            }
        )
    return hypotheses


def read_log_rows(path: Path) -> list[dict]:
    if not path.exists():
        return []
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise LoopError(2, f"cannot read log {path}: {exc}")
    rows = []
    for lineno, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError as exc:
            raise LoopError(2, f"{path}:{lineno}: not JSON: {exc}")
        if not isinstance(row, dict):
            raise LoopError(2, f"{path}:{lineno}: not an object")
        rows.append(row)
    return rows


def logged_keys(rows: list[dict]) -> set[str]:
    return {row["key"] for row in rows if isinstance(row.get("key"), str)}


def next_hypothesis(hypotheses: list[dict], done: set[str]) -> dict | None:
    """The first hypothesis whose key is not in the log."""
    for hypothesis in hypotheses:
        if hypothesis["key"] not in done:
            return hypothesis
    return None


def append_log_row(path: Path, row: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as handle:
        handle.write(dumps(row) + "\n")


# Baseline directory.

EXPECTED_COMPILERS = ("adabasic", "cabol", "cardalog", "karda", "pascard")


def _is_hex64(value: object) -> bool:
    return isinstance(value, str) and bool(re.fullmatch(r"[0-9a-f]{64}", value))


def _check_baseline_pin(
    what: str, name: object, digest: object, compilers: dict
) -> None:
    """One measured baseline row or case must carry its metadata pin."""
    if name not in compilers or digest != compilers[name]:
        raise LoopError(2, f"{what}: compiler pin mismatch for {name}")


def _check_baseline_rows(
    path: Path, rows: list, meta: dict, compilers: dict
) -> set[str]:
    """Measure rows must agree with the baseline metadata. Returns compilers seen."""
    want_parameters = meta.get("parameters_sha256")
    want_pluc = meta.get("pluc_version")
    seen = set()
    for row in rows:
        if not isinstance(row, dict):
            raise LoopError(2, f"{path}: malformed row")
        label = f"{row.get('case_id')}/{row.get('context_id')}"
        if row.get("parameters_sha256") != want_parameters:
            raise LoopError(2, f"{path}: {label} parameter digest is not the baseline's")
        if row.get("pluc_version") != want_pluc:
            raise LoopError(2, f"{path}: {label} evaluator is not the baseline's")
        status = row.get("status")
        if status not in ("measured", "excluded"):
            raise LoopError(2, f"{path}: {label} has status {status}")
        name = row.get("compiler")
        digest = row.get("compiler_sha256")
        if status == "measured":
            _check_baseline_pin(f"{path}: {label}", name, digest, compilers)
            seen.add(name)
        elif digest is not None and digest != compilers.get(name):
            raise LoopError(2, f"{path}: {label} compiler pin mismatch for {name}")
    return seen


def _check_baseline_matrix(path: Path, matrix: dict, meta: dict, compilers: dict) -> None:
    """Guard cases must agree with the baseline metadata."""
    if matrix.get("parameters_sha256") != meta.get("parameters_sha256"):
        raise LoopError(2, f"{path}: parameter digest is not the baseline's")
    if matrix.get("pluc_version") != meta.get("pluc_version"):
        raise LoopError(2, f"{path}: evaluator is not the baseline's")
    cases = matrix.get("cases")
    if not isinstance(cases, list):
        raise LoopError(2, f"{path}: not a case list")
    seen = set()
    for case in cases:
        if not isinstance(case, dict):
            raise LoopError(2, f"{path}: malformed case")
        label = str(case.get("case_id"))
        if case.get("parameters_sha256") != meta.get("parameters_sha256"):
            raise LoopError(2, f"{path}: {label} parameter digest is not the baseline's")
        if case.get("pluc_version") != meta.get("pluc_version"):
            raise LoopError(2, f"{path}: {label} evaluator is not the baseline's")
        status = case.get("status")
        if status not in ("measured", "excluded", None):
            raise LoopError(2, f"{path}: {label} has status {status}")
        name = case.get("compiler")
        digest = case.get("compiler_sha256")
        if status == "measured" or (status is None and digest is not None):
            _check_baseline_pin(f"{path}: {label}", name, digest, compilers)
            seen.add(name)
        elif digest is not None and digest != compilers.get(name):
            raise LoopError(2, f"{path}: {label} compiler pin mismatch for {name}")
    if seen != set(EXPECTED_COMPILERS):
        raise LoopError(2, f"{path}: cases do not cover all five compilers: {sorted(seen)}")


def load_baseline(directory: Path) -> dict:
    """Baseline inputs, fully pinned.

    The baseline commit must be an immutable commit id. All five
    compiler pins are required and must agree with the measure rows
    and guard cases, whose parameter and evaluator identities must
    match the metadata too.
    """
    meta_path = directory / "baseline.json"
    measure_path = directory / "measure.json"
    matrix_path = directory / "matrix.json"
    parameters_path = directory / "parameters.json"
    for path in (meta_path, measure_path, matrix_path, parameters_path):
        if not path.is_file():
            raise LoopError(2, f"baseline is missing {path.name} in {directory}")
    try:
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
        rows = json.loads(measure_path.read_text(encoding="utf-8"))
        matrix = json.loads(matrix_path.read_text(encoding="utf-8"))
        parameters_text = parameters_path.read_text(encoding="utf-8")
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise LoopError(2, f"cannot read baseline in {directory}: {exc}")
    if not isinstance(meta, dict) or not looks_like_commit_id(meta.get("baseline_commit") or ""):
        raise LoopError(2, f"{meta_path}: baseline_commit is not an immutable commit id")
    compilers = meta.get("compilers")
    if (
        not isinstance(compilers, dict)
        or sorted(compilers) != sorted(EXPECTED_COMPILERS)
        or not all(_is_hex64(digest) for digest in compilers.values())
    ):
        raise LoopError(
            2, f"{meta_path}: compilers must pin all five compilers "
            f"({', '.join(EXPECTED_COMPILERS)})"
        )
    if not isinstance(meta.get("pluc_version"), str) or not meta.get("pluc_version"):
        raise LoopError(2, f"{meta_path}: missing pluc_version")
    if not isinstance(rows, list):
        raise LoopError(2, f"{measure_path}: not a row list")
    if not isinstance(matrix, dict):
        raise LoopError(2, f"{matrix_path}: not a matrix document")
    digest = sha256_bytes(parameters_text.encode("utf-8"))
    if digest != meta.get("parameters_sha256"):
        raise LoopError(2, f"{meta_path}: parameter digest does not match parameters.json")
    failed = [
        row
        for row in rows
        if isinstance(row, dict)
        and (row.get("status") == "error" or row.get("verdict") == "error")
    ]
    if failed:
        names = ", ".join(str(row.get("case_id")) for row in failed[:5])
        raise LoopError(2, f"baseline measure rows contain experiment errors: {names}")
    seen_rows = _check_baseline_rows(measure_path, rows, meta, compilers)
    if seen_rows != set(EXPECTED_COMPILERS):
        raise LoopError(
            2, f"{measure_path}: rows do not cover all five compilers: {sorted(seen_rows)}"
        )
    _check_baseline_matrix(matrix_path, matrix, meta, compilers)
    return {
        "meta": meta,
        "rows": rows,
        "matrix": matrix,
        "parameters_path": parameters_path,
        "directory": directory,
    }


# Diff refusal.


def normalize_diff_path(raw: str) -> str:
    """One diff path in canonical form (no trailing slash)."""
    path = raw.strip()
    if len(path) > 1:
        path = path.rstrip("/")
    return path


def is_refused_path(path: str) -> bool:
    """Whether one normalized diff path is off limits to the worker."""
    if path in REFUSED_EXACT:
        return True
    for root in REFUSED_DIR_ROOTS:
        if path == root or path.startswith(root + "/"):
            return True
    if path.startswith(REFUSED_PREFIXES):
        return True
    name = path.rsplit("/", 1)[-1]
    return name.endswith(REFUSED_SUFFIXES)


def refused_paths(paths: list[str]) -> list[str]:
    """Diff paths the worker must never touch, in sorted order."""
    refused = []
    for raw in paths:
        path = normalize_diff_path(raw)
        if not path:
            continue
        if is_refused_path(path):
            refused.append(path)
    return sorted(set(refused))


def sanitize_branch_key(key: str) -> str:
    cleaned = "".join(
        character.lower() if character.isalnum() else "-" for character in key
    )
    while "--" in cleaned:
        cleaned = cleaned.replace("--", "-")
    cleaned = cleaned.strip("-")
    return cleaned or "exp"


def experiment_branch(key: str, prefix: str = BRANCH_PREFIX) -> str:
    return f"{prefix}/{sanitize_branch_key(key)}"


def logged_branches(rows: list[dict]) -> set[str]:
    return {row["branch"] for row in rows if isinstance(row.get("branch"), str)}


def claim_branch(
    repo: Path,
    rows: list[dict],
    key: str,
    prefix: str = BRANCH_PREFIX,
    slot_ref: str | None = None,
    deadline: float | None = None,
) -> str:
    """A collision-free experiment branch for ``key``.

    Distinct keys can sanitize to one stem (``A B`` and ``A-B``); the
    log and the repository decide the first free name, so a new
    experiment never force-resets a previous experiment's branch. A
    branch the slot already sits on is reused when the log has not
    consumed it, so a retry after a crash continues where it stopped.
    """
    stem = sanitize_branch_key(key)
    taken = logged_branches(rows)
    candidate = f"{prefix}/{stem}"
    if candidate not in taken and (
        not branch_ref_exists(repo, candidate, deadline=deadline)
        or slot_ref == f"refs/heads/{candidate}"
    ):
        return candidate
    suffix = 2
    while True:
        candidate = f"{prefix}/{stem}-{suffix}"
        if candidate not in taken and not branch_ref_exists(
            repo, candidate, deadline=deadline
        ):
            return candidate
        suffix += 1


# Evaluator pin.


class PlucPinError(LoopError):
    def __init__(self, message: str, *, timeout: bool = False) -> None:
        super().__init__(3, message, timeout=timeout)


# Trusted environment handling (R3-ENV).
#
# The controller runs under the baseline development environment, so
# the controller process environment IS the trusted baseline
# environment. It is captured once before the worker runs, and every
# later build, evaluator-resolution, measurement, and guard command
# runs with an explicit environment derived from that snapshot. No
# worker-mutable ``.envrc``, flake, or sourced helper is ever
# re-evaluated: a worker edit to any of them either refuses (``.envrc``
# itself is an exact refused path) or can never reach a command.
#
# Python and loader settings never reach harness processes: harness
# Python starts in isolated mode (``-I`` ignores the environment) with
# the fresh controller-owned pycache prefix passed as an interpreter
# option (``-X pycache_prefix=...``), and the scrubbed environment
# carries no ``PYTHON*``, ``LD_*``, ``DYLD_*``, ``OCAML*``, or
# ``DUNE_*`` variable. Harness children (compilers, evaluator) inherit
# that scrubbed environment. The build keeps the snapshot ``PATH`` (so
# the trusted ``dune`` resolves) with only loader/Python settings
# scrubbed, plus the explicit ``DUNE_CACHE=disabled``.
_SCRUB_HARNESS_PREFIXES = ("PYTHON", "LD_", "DYLD_", "OCAML", "DUNE_")
_SCRUB_BUILD_PREFIXES = ("PYTHON", "LD_", "DYLD_")


def capture_trusted_env() -> dict[str, str]:
    """Snapshot the trusted baseline development environment.

    The controller's own environment, captured before the worker runs.
    A worker subprocess cannot mutate its parent's environment, so a
    later helper edit cannot change this snapshot.
    """
    return dict(os.environ)


def _snapshot_env(env: dict | None) -> dict[str, str]:
    """An explicit environment: the given snapshot, else a fresh capture."""
    return dict(env) if env is not None else capture_trusted_env()


def _scrub_env(tenv: dict[str, str], prefixes: tuple[str, ...]) -> dict[str, str]:
    """The snapshot minus every variable starting with a prefix."""
    return {
        key: value
        for key, value in tenv.items()
        if not key.startswith(prefixes)
    }


def resolve_dune(env: dict | None = None) -> str:
    """Absolute path of the trusted ``dune`` from the snapshot ``PATH``."""
    tenv = _snapshot_env(env)
    found = shutil.which("dune", path=tenv.get("PATH"))
    if not found:
        raise LoopError(3, "cannot resolve dune from the trusted environment")
    return found


def resolve_pluc(
    slot: Path, deadline: float | None = None, env: dict | None = None
) -> str:
    """The ``pluc`` the trusted snapshot ``PATH`` selects.

    Never evaluated through the slot ``.envrc``: the lookup runs
    against the captured baseline environment only, so a slow or
    hostile slot environment cannot delay or redirect it. Stops before
    starting when the deadline is already exhausted.
    """
    tenv = _snapshot_env(env)
    try:
        _deadline_budget(120, deadline, "pluc resolution")
    except LoopError as exc:
        raise PlucPinError(
            f"total time budget exhausted before pluc resolution in {slot}",
            timeout=True,
        ) from exc
    return shutil.which("pluc", path=tenv.get("PATH")) or ""


def assert_pinned_pluc(
    slot: Path, deadline: float | None = None, env: dict | None = None
) -> str:
    """Refuse any evaluator but the fixed one. Returns its path."""
    try:
        found = resolve_pluc(slot, deadline=deadline, env=env)
    except PlucPinError:
        raise
    except (OSError, subprocess.SubprocessError) as exc:
        raise PlucPinError(f"cannot resolve pluc in {slot}: {exc}")
    if found != FIXED_PLUC:
        raise PlucPinError(f"pluc is {found or '(missing)'}, want {FIXED_PLUC}")
    return found


# Git, slots, workers, builds.


def _run_captured(
    argv: list[str],
    cwd: Path,
    timeout: float,
    env: dict | None = None,
    what: str = "",
) -> tuple[int, str, str, bool]:
    """Run one command in its own process group and reap every descendant.

    Returns (returncode, stdout, stderr, timed_out). On timeout the whole
    group is killed and reaped before returning, so no descendant can
    outlive the call. Raises LoopError(3) when the command cannot start.
    """
    merged = dict(os.environ)
    if env:
        merged.update(env)
    try:
        proc = subprocess.Popen(
            argv,
            cwd=str(cwd),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            start_new_session=True,
            env=merged,
        )
    except OSError as exc:
        raise LoopError(3, f"cannot start {what or ' '.join(argv)}: {exc}")
    try:
        out, err = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        partial = _partial_output(exc)
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except (OSError, ProcessLookupError):
            pass
        try:
            out, err = proc.communicate(timeout=120)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except (OSError, ProcessLookupError):
                pass
            out, err = proc.communicate()
        partial += (out or "") + (err or "")
        return 124, (out or ""), (err or ""), True
    return proc.returncode, (out or ""), (err or ""), False


def run_bytes(
    argv: list[str],
    cwd: Path,
    timeout: float,
    *,
    env: dict | None = None,
    input: bytes | None = None,
    what: str = "",
) -> tuple[bytes, bytes, int]:
    """Run one command with binary input/output in its own process group.

    Returns (stdout, stderr, returncode). On timeout the whole group is
    killed and reaped before raising a timeout LoopError(3), so no
    descendant can outlive the call. Raises LoopError(3) when the
    command cannot start or the budget is already exhausted.
    """
    if timeout <= 0:
        raise LoopError(
            3, f"total time budget exhausted before {what or ' '.join(argv)}",
            timeout=True,
        )
    merged = dict(os.environ)
    if env:
        merged.update(env)
    try:
        proc = subprocess.Popen(
            argv,
            cwd=str(cwd),
            stdin=subprocess.PIPE if input is not None else None,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            start_new_session=True,
            env=merged,
        )
    except OSError as exc:
        raise LoopError(3, f"cannot start {what or ' '.join(argv)}: {exc}")
    try:
        out, err = proc.communicate(input=input, timeout=timeout)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except (OSError, ProcessLookupError):
            pass
        out, err = proc.communicate()
        raise LoopError(
            3, f"{what or ' '.join(argv)} timed out after {timeout:g}s",
            timeout=True,
        )
    return out or b"", err or b"", proc.returncode


def git(repo: Path, *args: str, timeout: int = 120) -> subprocess.CompletedProcess:
    try:
        returncode, out, err, timed_out = _run_captured(
            ["git", "-C", str(repo), *args],
            repo,
            timeout,
            what=f"git {' '.join(args)}",
        )
    except LoopError:
        raise
    except (OSError, subprocess.SubprocessError) as exc:
        raise LoopError(3, f"git {' '.join(args)} failed: {exc}")
    if timed_out:
        raise LoopError(
            3, f"git {' '.join(args)} timed out after {timeout:g}s", timeout=True
        )
    return subprocess.CompletedProcess(list(args), returncode, out, err)


def _deadline_budget(
    configured: float, deadline: float | None, what: str
) -> float:
    """Remaining budget for one blocking operation.

    Raises a timeout LoopError when the deadline is already exhausted,
    so callers stop before starting the operation. A fractional
    remainder is never rounded up to a full second.
    """
    if deadline is None:
        return float(configured)
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise LoopError(3, f"total time budget exhausted before {what}", timeout=True)
    return min(float(configured), remaining)


def git_ok(
    repo: Path, *args: str, timeout: int = 120, deadline: float | None = None
) -> str:
    proc = git(repo, *args, timeout=_deadline_budget(timeout, deadline, "git"))
    if proc.returncode != 0:
        detail = ((proc.stderr or "") + (proc.stdout or "")).strip()[-500:]
        raise LoopError(3, f"git {' '.join(args)} failed: {detail}")
    return (proc.stdout or "").strip()


def commit_exists(
    repo: Path, commit: str, deadline: float | None = None
) -> bool:
    proc = git(
        repo,
        "cat-file",
        "-e",
        f"{commit}^{{commit}}",
        timeout=_deadline_budget(120, deadline, "git"),
    )
    return proc.returncode == 0


def looks_like_commit_id(value: str) -> bool:
    """A full immutable commit id, not a branch name or prefix."""
    return bool(re.fullmatch(r"[0-9a-f]{40}", value or ""))


def registered_worktrees(
    repo: Path, deadline: float | None = None
) -> dict[str, str | None]:
    """Registered worktree roots of ``repo``: real path to branch or None."""
    out = git_ok(repo, "worktree", "list", "--porcelain", deadline=deadline)
    entries: dict[str, str | None] = {}
    path: str | None = None
    branch: str | None = None
    for line in out.splitlines() + [""]:
        if not line.strip():
            if path is not None:
                entries[os.path.realpath(path)] = branch
            path, branch = None, None
        elif line.startswith("worktree "):
            path = line[len("worktree "):]
        elif line.startswith("branch "):
            branch = line[len("branch "):]
        elif line == "detached":
            branch = None
    return entries


def slot_toplevel(slot: Path, deadline: float | None = None) -> str:
    proc = git(
        slot,
        "rev-parse",
        "--show-toplevel",
        timeout=_deadline_budget(120, deadline, "git"),
    )
    if proc.returncode != 0:
        raise LoopError(2, f"the slot is not a git checkout: {slot}")
    return os.path.realpath((proc.stdout or "").strip())


def verify_registered_slot(
    repo: Path, slot: Path, deadline: float | None = None
) -> tuple[str, str | None]:
    """The slot must be a registered worktree root of the controller repo.

    Returns the resolved slot and its branch (None when detached).
    Rejects the controller root, controller descendants, unrelated
    repositories, and paths that are not worktree roots. Read-only:
    nothing is reset, cleaned, or checked out.
    """
    repo_root = os.path.realpath(repo)
    resolved = os.path.realpath(slot)
    if resolved == repo_root:
        raise LoopError(2, f"the slot must not be the controller repository itself: {slot}")
    if not slot.is_dir():
        raise LoopError(2, f"the slot is not a directory: {slot}")
    registered = registered_worktrees(repo, deadline=deadline)
    if resolved not in registered:
        raise LoopError(2, f"the slot is not a registered worktree of {repo}: {slot}")
    if slot_toplevel(slot, deadline=deadline) != resolved:
        raise LoopError(2, f"the slot is not a worktree root: {slot}")
    return resolved, registered[resolved]


def branch_ref_exists(
    repo: Path, branch: str, deadline: float | None = None
) -> bool:
    proc = git(
        repo,
        "show-ref",
        "--verify",
        "--quiet",
        f"refs/heads/{branch}",
        timeout=_deadline_budget(120, deadline, "git"),
    )
    return proc.returncode == 0


def _clean_ignored_protected(slot: Path, deadline: float | None = None) -> None:
    """Remove ignored files (only) under the protected roots of the slot.

    ``git clean -X`` touches ignored entries only, and the pathspecs keep it
    inside REFUSED_DIR_ROOTS, so the warm ``_build`` cache stays.
    """
    git_ok(
        slot, "clean", "-fdqX", "--", *REFUSED_DIR_ROOTS, deadline=deadline,
    )


def ensure_slot(
    repo: Path,
    slot: Path,
    branch: str,
    baseline: str,
    branch_prefix: str = BRANCH_PREFIX,
    deadline: float | None = None,
) -> None:
    """Create or reuse the warm slot worktree on ``branch`` at ``baseline``.

    Reuse keeps the build cache warm: tracked changes are reset and
    untracked worker droppings are removed, while ignored build output
    stays. Ignored files under the protected roots (REFUSED_DIR_ROOTS)
    are removed too: the baseline never contains them, and a previous
    worker's test run may have left some (receipts, objects), which the
    diff refusal would otherwise charge to the next experiment. Ownership is checked before any reset, clean, or checkout:
    the slot must be absent (created outside the controller checkout
    with a fresh branch) or a registered worktree root already on
    this or another loop branch. Another experiment's branch is never
    reset: creating or switching to an existing branch refuses. Every
    Git operation is bounded by the remaining deadline when one is set.
    """
    if not looks_like_commit_id(baseline):
        raise LoopError(2, f"baseline {baseline} is not an immutable commit id")
    if not commit_exists(repo, baseline, deadline=deadline):
        raise LoopError(2, f"baseline commit {baseline} is not in {repo}")
    repo_root = os.path.realpath(repo)
    resolved = os.path.realpath(slot)
    if resolved == repo_root:
        raise LoopError(2, f"the slot must not be the controller repository itself: {slot}")
    if not slot.exists():
        if resolved.startswith(repo_root + os.sep):
            raise LoopError(2, f"the slot must live outside the controller checkout: {slot}")
        if branch_ref_exists(repo, branch, deadline=deadline):
            raise LoopError(
                2, f"branch {branch} already exists; "
                "will not reset another experiment's branch"
            )
        slot.parent.mkdir(parents=True, exist_ok=True)
        git_ok(
            repo, "worktree", "add", "-b", branch, str(slot), baseline,
            timeout=600, deadline=deadline,
        )
    else:
        _, current = verify_registered_slot(repo, slot, deadline=deadline)
        want_ref = f"refs/heads/{branch}"
        if current == want_ref:
            git_ok(slot, "reset", "--hard", "-q", baseline, deadline=deadline)
            git_ok(slot, "clean", "-fdq", deadline=deadline)
            _clean_ignored_protected(slot, deadline=deadline)
        else:
            if current is None or not current.startswith(f"refs/heads/{branch_prefix}/"):
                describe = current or "a detached HEAD"
                raise LoopError(
                    2, f"slot {slot} is on {describe}, not a {branch_prefix}/ branch; "
                    "will not touch another worktree"
                )
            if branch_ref_exists(repo, branch, deadline=deadline):
                raise LoopError(
                    2, f"branch {branch} already exists; "
                    "will not reset another experiment's branch"
                )
            git_ok(slot, "reset", "--hard", "-q", "HEAD", deadline=deadline)
            git_ok(slot, "clean", "-fdq", deadline=deadline)
            _clean_ignored_protected(slot, deadline=deadline)
            git_ok(slot, "checkout", "-q", "-b", branch, baseline, deadline=deadline)
    head = git_ok(slot, "rev-parse", "HEAD", deadline=deadline)
    want = git_ok(repo, "rev-parse", f"{baseline}^{{commit}}", deadline=deadline)
    if head != want or want != baseline:
        raise LoopError(3, f"slot {slot} is at {head}, want {baseline}")


def slot_status(slot: Path, deadline: float | None = None) -> str:
    return git_ok(slot, "status", "--porcelain", deadline=deadline)


def slot_branch(slot: Path, deadline: float | None = None) -> str:
    return git_ok(slot, "rev-parse", "--abbrev-ref", "HEAD", deadline=deadline)


def slot_head(slot: Path, deadline: float | None = None) -> str:
    return git_ok(slot, "rev-parse", "HEAD", deadline=deadline)


def _git_nul_lines(
    repo: Path, *args: str, timeout: int = 300, deadline: float | None = None
) -> list[str]:
    """Git output lines split on NUL (names may contain newlines)."""
    proc = git(repo, *args, timeout=_deadline_budget(timeout, deadline, "git"))
    if proc.returncode != 0:
        detail = ((proc.stderr or "") + (proc.stdout or "")).strip()[-500:]
        raise LoopError(3, f"git {' '.join(args)} failed: {detail}")
    return [entry for entry in (proc.stdout or "").split("\0") if entry != ""]


def _is_bytecode_cache(path: str) -> bool:
    """Whether the path is a Python bytecode cache."""
    return (
        "__pycache__/" in path
        or path.endswith(".pyc")
        or path.endswith(".pyo")
    )


def _under_protected_root(path: str) -> bool:
    """Whether the path is a protected root or one of its descendants."""
    return any(
        path == root or path.startswith(root + "/") for root in REFUSED_DIR_ROOTS
    )


def diff_paths(
    slot: Path, baseline: str, deadline: float | None = None
) -> list[str]:
    """Tracked changes against the baseline plus untracked files.

    All Git output is NUL-delimited so newline-containing names stay
    intact. Rename detection is off, so both sides of a rename are
    listed. Staged and unstaged changes are unioned: a staged-only
    addition or deletion (including a gitlink) is otherwise invisible.
    Protected untracked files are listed even when ignore rules hide
    them, including Python bytecode caches under a protected root: a
    worker-planted cache next to harness sources is a judged change.
    Ignored bytecode outside protected roots stays exempt, and other
    ignored files stay out of the log.
    """
    tracked = _git_nul_lines(
        slot, "diff", "--name-only", "-z", "--no-renames", baseline,
        deadline=deadline,
    ) + _git_nul_lines(
        slot, "diff", "--cached", "--name-only", "-z", "--no-renames", baseline,
        deadline=deadline,
    )
    untracked = _git_nul_lines(
        slot, "ls-files", "--others", "--exclude-standard", "-z",
        deadline=deadline,
    )
    ignored = _git_nul_lines(
        slot, "ls-files", "--others", "--ignored", "--exclude-standard", "-z",
        deadline=deadline,
    )
    names = [normalize_diff_path(name) for name in tracked + untracked]
    names += [
        name
        for name in (normalize_diff_path(name) for name in ignored)
        if name
        and is_refused_path(name)
        and not (_is_bytecode_cache(name) and not _under_protected_root(name))
    ]
    return sorted({name for name in names if name})


# Content bytes a worker change archive may hold.
WORKER_ARCHIVE_LIMIT = 20 * 1024 * 1024
WORKER_ARCHIVE_TREE = "tree/"
WORKER_ARCHIVE_MANIFEST = "manifest.json"


def _close_fds(fds: list[int]) -> None:
    for fd in reversed(fds):
        try:
            os.close(fd)
        except OSError:
            pass


def _read_slot_entry(
    slot_fd: int, rel: str, budget: int, deadline: float | None = None
) -> tuple:
    """Read one repository path below the opened slot.

    Every directory on the way is opened relative to its parent without
    following a symbolic link, and the entry itself is examined without
    following one, so nothing outside the slot is read. Returns
    ("file", mode, data), ("symlink", target), ("deleted",) or
    ("skipped", reason). Raises LoopError when a file would exceed the
    remaining byte budget (checked before reading and while reading, so a
    growing file stops at the budget) or when the deadline passes. A file
    whose size, modification or change time moves while it is read is
    skipped rather than saved with mixed content.
    """
    parts = rel.split("/")
    dir_flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fds: list[int] = []
    try:
        current = slot_fd
        for part in parts[:-1]:
            try:
                fds.append(os.open(part, dir_flags, dir_fd=current))
            except FileNotFoundError:
                return ("deleted",)
            except OSError as exc:
                return ("skipped", f"a parent is not a plain directory ({exc.strerror})")
            current = fds[-1]
        last = parts[-1]
        try:
            info = os.stat(last, dir_fd=current, follow_symlinks=False)
        except FileNotFoundError:
            return ("deleted",)
        if stat.S_ISLNK(info.st_mode):
            return ("symlink", os.readlink(last, dir_fd=current))
        if not stat.S_ISREG(info.st_mode):
            return ("skipped", "not a regular file or symbolic link")
        if info.st_size > budget:
            raise LoopError(3, f"worker change over {WORKER_ARCHIVE_LIMIT} bytes; not saved")
        fds.append(os.open(last, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=current))
        opened = os.fstat(fds[-1])
        if not stat.S_ISREG(opened.st_mode) or (opened.st_dev, opened.st_ino) != (
            info.st_dev, info.st_ino
        ):
            return ("skipped", "changed while it was read")
        chunks: list[bytes] = []
        total = 0
        while True:
            if out_of_time(deadline):
                raise LoopError(
                    3, "total time budget exhausted while saving the worker change",
                    timeout=True,
                )
            chunk = os.read(fds[-1], min(1 << 20, budget + 1 - total))
            if not chunk:
                break
            chunks.append(chunk)
            total += len(chunk)
            if total > budget:
                raise LoopError(3, f"worker change over {WORKER_ARCHIVE_LIMIT} bytes; not saved")
        after = os.fstat(fds[-1])
        version = (opened.st_size, opened.st_mtime_ns, opened.st_ctime_ns)
        if (after.st_size, after.st_mtime_ns, after.st_ctime_ns) != version or total != opened.st_size:
            return ("skipped", "changed while it was read")
        return ("file", stat.S_IMODE(info.st_mode), b"".join(chunks))
    finally:
        _close_fds(fds)


def save_worker_archive(
    slot: Path,
    baseline: str,
    paths: list[str],
    work: Path,
    key: str,
    deadline: float | None = None,
    work_fd: int | None = None,
) -> str | None:
    """Save the worker's change so a discarded experiment can be judged again.

    ``paths`` is the attempt's diff (diff_paths). Each path is read from
    the slot with plain file reads (no Git command, so no filter, hook,
    attribute or configuration of the slot takes part): regular files
    with their permission bits, symbolic links as links (never followed),
    missing paths as deletions; other file types and paths below a
    symbolically linked directory are listed as skipped. The archive is a
    tar file with the files under ``tree/`` and ``manifest.json`` (the
    baseline commit, deletions, skipped paths). It is created with
    O_EXCL|O_NOFOLLOW in ``patches`` below ``work_fd`` (cmd_run opens the
    work directory once, before any worker runs, so a later swap of the
    path or an ancestor cannot redirect it; without ``work_fd`` the path
    ``work`` is opened now). ``patches`` must be a real directory. File
    contents are capped at WORKER_ARCHIVE_LIMIT bytes in total and the
    deadline is checked during reads and before the output. The returned
    path names the work path as given; if that path was swapped after the
    descriptor was opened, the archive is in the directory first opened. Returns the archive path, or None when ``paths`` is empty.
    Raises LoopError or OSError on failure; the caller records it.
    restore_worker_archive applies an archive to a baseline checkout.
    """
    if not paths:
        return None
    if not _anchored_removal_supported():
        raise LoopError(3, "anchored file operations unavailable; worker change not saved")
    dir_flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fds: list[int] = []
    manifest: dict = {"baseline": baseline, "deleted": [], "skipped": []}
    members: list[tuple[str, tuple]] = []
    budget = WORKER_ARCHIVE_LIMIT
    try:
        if stat.S_ISLNK(os.lstat(slot).st_mode):
            raise LoopError(3, "the slot is a symbolic link; worker change not saved")
        fds.append(os.open(slot, dir_flags))
        slot_fd = fds[-1]
        for rel in paths:
            if out_of_time(deadline):
                raise LoopError(
                    3, "total time budget exhausted while saving the worker change",
                    timeout=True,
                )
            if rel.startswith("/") or any(part in ("", ".", "..") for part in rel.split("/")):
                manifest["skipped"].append({"path": rel, "reason": "not a plain relative path"})
                continue
            entry = _read_slot_entry(slot_fd, rel, budget, deadline)
            if entry[0] == "file":
                budget -= len(entry[2])
                members.append((rel, entry))
            elif entry[0] == "symlink":
                members.append((rel, entry))
            elif entry[0] == "deleted":
                manifest["deleted"].append(rel)
            else:
                manifest["skipped"].append({"path": rel, "reason": entry[1]})
        if out_of_time(deadline):
            raise LoopError(
                3, "total time budget exhausted while saving the worker change",
                timeout=True,
            )
        if work_fd is None:
            work.mkdir(parents=True, exist_ok=True)
            fds.append(os.open(work, dir_flags))
            work_fd = fds[-1]
        try:
            os.mkdir("patches", 0o700, dir_fd=work_fd)
        except FileExistsError:
            pass
        # Opening without following refuses a planted symbolic link.
        fds.append(os.open("patches", dir_flags, dir_fd=work_fd))
        out_dir = fds[-1]
        name = f"{sanitize_branch_key(key)}.{uuid.uuid4().hex[:12]}.tar"
        out_fd = os.open(
            name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600,
            dir_fd=out_dir,
        )
        try:
            with os.fdopen(out_fd, "wb") as handle, tarfile.open(
                fileobj=handle, mode="w", format=tarfile.PAX_FORMAT
            ) as tar:
                data = json.dumps(manifest, indent=1, sort_keys=True).encode("utf-8")
                info = tarfile.TarInfo(WORKER_ARCHIVE_MANIFEST)
                info.size, info.mode = len(data), 0o644
                tar.addfile(info, io.BytesIO(data))
                for rel, entry in members:
                    info = tarfile.TarInfo(WORKER_ARCHIVE_TREE + rel)
                    if entry[0] == "file":
                        info.size, info.mode = len(entry[2]), entry[1]
                        tar.addfile(info, io.BytesIO(entry[2]))
                    else:
                        info.type, info.linkname, info.mode = tarfile.SYMTYPE, entry[1], 0o777
                        tar.addfile(info)
        except BaseException:
            try:
                os.unlink(name, dir_fd=out_dir)
            except OSError:
                pass
            raise
        return str(work / "patches" / name)
    finally:
        _close_fds(fds)


def _plain_parts(rel: str) -> list[str] | None:
    parts = rel.split("/")
    if rel.startswith("/") or any(part in ("", ".", "..") for part in parts):
        return None
    return parts


def _remove_entry(dir_fd: int, name: str) -> None:
    """Remove one entry below dir_fd without following a symbolic link."""
    try:
        info = os.stat(name, dir_fd=dir_fd, follow_symlinks=False)
    except FileNotFoundError:
        return
    if stat.S_ISDIR(info.st_mode):
        shutil.rmtree(name, dir_fd=dir_fd)
    else:
        os.unlink(name, dir_fd=dir_fd)


def _open_parents(root_fd: int, parts: list[str], create: bool) -> list[int] | None:
    """Open the directories of parts[:-1] below root_fd, never following a link.

    With ``create``, a missing component is made and a component that is a
    file or a symbolic link is removed and replaced by a directory (a
    file-to-directory change). Without it, None means there is no such
    directory. The caller closes the returned descriptors.
    """
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fds: list[int] = []
    current = root_fd
    try:
        for part in parts[:-1]:
            try:
                fds.append(os.open(part, flags, dir_fd=current))
            except FileNotFoundError:
                if not create:
                    _close_fds(fds)
                    return None
                os.mkdir(part, 0o755, dir_fd=current)
                fds.append(os.open(part, flags, dir_fd=current))
            except OSError:
                if not create:
                    _close_fds(fds)
                    return None
                _remove_entry(current, part)
                os.mkdir(part, 0o755, dir_fd=current)
                fds.append(os.open(part, flags, dir_fd=current))
            current = fds[-1]
        return fds
    except BaseException:
        _close_fds(fds)
        raise


def restore_worker_archive(archive: Path, root: Path) -> dict:
    """Apply a saved worker change to ``root``, a checkout of its baseline.

    Every write is anchored to directory descriptors opened below ``root``
    without following a symbolic link, so nothing outside ``root`` is read,
    written or removed. Deletions run first; then each saved path's
    existing entry (file, link or directory) is removed without following
    it and recreated: a regular file with O_EXCL and its exact permission
    bits without setuid, setgid or sticky (a hard link to a file outside is
    replaced, not written through),
    a symbolic link with its saved text (never followed). Only regular
    files and symbolic links below ``tree/`` are applied. Returns the
    manifest.
    """
    if stat.S_ISLNK(os.lstat(root).st_mode):
        raise LoopError(2, f"{root} is a symbolic link")
    root_fd = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        with tarfile.open(archive, "r") as tar:
            handle = tar.extractfile(tar.getmember(WORKER_ARCHIVE_MANIFEST))
            manifest = json.loads(handle.read().decode("utf-8")) if handle else {}
            for rel in manifest.get("deleted", []):
                parts = _plain_parts(str(rel))
                if parts is None:
                    continue
                fds = _open_parents(root_fd, parts, create=False)
                if fds is None:
                    continue
                try:
                    _remove_entry(fds[-1] if fds else root_fd, parts[-1])
                finally:
                    _close_fds(fds)
            for member in tar.getmembers():
                if not member.name.startswith(WORKER_ARCHIVE_TREE):
                    continue
                parts = _plain_parts(member.name[len(WORKER_ARCHIVE_TREE):])
                if parts is None or not (member.isreg() or member.issym()):
                    continue
                data = tar.extractfile(member).read() if member.isreg() else b""
                fds = _open_parents(root_fd, parts, create=True)
                parent = fds[-1] if fds else root_fd
                try:
                    _remove_entry(parent, parts[-1])
                    if member.issym():
                        os.symlink(member.linkname, parts[-1], dir_fd=parent)
                        continue
                    mode = member.mode & 0o777
                    fd = os.open(
                        parts[-1], os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW,
                        0o600, dir_fd=parent,
                    )
                    try:
                        view = memoryview(data)
                        while view:
                            view = view[os.write(fd, view):]
                        os.fchmod(fd, mode)
                    finally:
                        os.close(fd)
                finally:
                    _close_fds(fds)
    finally:
        os.close(root_fd)
    return manifest

def gitlink_paths(
    slot: Path, baseline: str, deadline: float | None = None
) -> list[str]:
    """Submodule/gitlink changes and untracked nested checkouts."""
    links = set()
    pending_gitlink = False
    raw = _git_nul_lines(
        slot, "diff", "--raw", "-z", "--no-renames", baseline,
        deadline=deadline,
    ) + _git_nul_lines(
        slot, "diff", "--cached", "--raw", "-z", "--no-renames", baseline,
        deadline=deadline,
    )
    for entry in raw:
        if entry.startswith(":"):
            fields = entry[1:].split(" ")
            pending_gitlink = len(fields) >= 2 and "160000" in fields[:2]
        elif pending_gitlink:
            name = normalize_diff_path(entry)
            if name:
                links.add(name)
            pending_gitlink = False
    for name in _git_nul_lines(
        slot, "ls-files", "--others", "--exclude-standard", "-z",
        deadline=deadline,
    ):
        candidate = slot / name
        if (candidate / ".git").exists():
            normalized = normalize_diff_path(name)
            if normalized:
                links.add(normalized)
    return sorted(links)


def commit_experiment(
    slot: Path, key: str, title: str, deadline: float | None = None
) -> str:
    """Commit worker changes on the experiment branch. Returns HEAD."""
    if slot_status(slot, deadline=deadline):
        message = f"experiment {key}: {title}" if title else f"experiment {key}"
        git_ok(slot, "add", "-A", deadline=deadline)
        git_ok(slot, "commit", "-q", "-m", message, deadline=deadline)
    return slot_head(slot, deadline=deadline)


def _tail(text: str, limit: int = 2000) -> str:
    if len(text) > limit:
        return text[-limit:]
    return text


def _partial_output(exc: subprocess.TimeoutExpired) -> str:
    partial = ""
    for stream in (exc.stdout, exc.stderr):
        if stream:
            partial += (
                stream.decode("utf-8", "replace")
                if isinstance(stream, bytes)
                else stream
            )
    return partial


def run_process_group(
    argv: list[str], cwd: Path, timeout: int, env: dict | None = None, what: str = ""
) -> dict:
    """Run one command in its own process group.

    On timeout the whole group is killed and reaped before returning,
    so no descendant can outlive the call and modify the tree after
    Git is inspected. Returns returncode, timeout flag, and a log tail.
    """
    returncode, out, err, timed_out = _run_captured(
        argv, cwd, timeout, env=env, what=what or " ".join(argv)
    )
    if timed_out:
        return {"returncode": 124, "timeout": True, "tail": _tail(out + err)}
    return {
        "returncode": returncode,
        "timeout": False,
        "tail": _tail(out + err),
    }


def run_worker(template: str, slot: Path, order_path: Path, timeout: int) -> dict:
    """Run the worker command template. ``{slot}`` and ``{order}`` expand."""
    argv_text = template.replace("{slot}", str(slot)).replace("{order}", str(order_path))
    try:
        argv = shlex.split(argv_text)
    except ValueError as exc:
        raise LoopError(2, f"cannot parse the worker template: {exc}")
    if not argv:
        raise LoopError(2, "the worker template is empty")
    # No Python bytecode from the worker's own runs of the repository tools:
    # bytecode under a protected root is refused like any other change
    # there (run 3 lost narrowing-fc07-project-once to scripts/cost/__pycache__).
    result = run_process_group(
        argv, slot, timeout, env={"PYTHONDONTWRITEBYTECODE": "1"}, what="the worker"
    )
    if result["timeout"]:
        return {"exit": "timeout", "timeout": True, "tail": result["tail"]}
    return {"exit": result["returncode"], "timeout": False, "tail": result["tail"]}


def run_command(
    argv: list[str], cwd: Path, timeout: int, env: dict | None = None
) -> dict:
    """Run one command. Returns returncode, timeout flag, and a log tail."""
    return run_process_group(argv, cwd, timeout, env=env, what=" ".join(argv))


def allow_direnv(slot: Path, deadline: float | None = None) -> dict:
    """Approve exactly the slot-local ``.envrc``.

    A missing ``.envrc`` or one symlinked outside the slot refuses:
    ``direnv allow`` on a directory without its own file would
    otherwise approve and load an ancestor file. Bounded by the
    remaining deadline when one is set.
    """
    envrc = slot / ".envrc"
    if not envrc.is_file():
        return {
            "returncode": 1,
            "timeout": False,
            "tail": f"no slot-local .envrc in {slot}",
        }
    if envrc.is_symlink():
        target = os.path.realpath(envrc)
        root = os.path.realpath(slot)
        if target != root and not target.startswith(root + os.sep):
            return {
                "returncode": 1,
                "timeout": False,
                "tail": f"slot .envrc points outside the slot: {envrc}",
            }
    budget = cap_timeout(120, deadline)
    if budget <= 0:
        return {
            "returncode": 1,
            "timeout": True,
            "tail": f"total time budget exhausted before direnv approval in {slot}",
        }
    return run_command(["direnv", "allow", str(envrc)], slot, budget)


def out_of_time(deadline: float | None) -> bool:
    """Whether a deadline is set and has already passed."""
    return deadline is not None and time.monotonic() >= deadline


def cap_timeout(configured: int, deadline: float | None) -> float:
    """Remaining budget for one phase; 0 means the deadline is exhausted.

    A fractional remainder is never rounded up to a full second: the
    phase receives at most the time that is actually left.
    """
    if deadline is None:
        return configured
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        return 0
    return min(configured, remaining)


# The specifically justified retry: src/pascard/dune gives the
# pascard_main executable a hand-written -I flag onto the private
# Product_compile CMI of the wrapped PasCard library, a dependency dune
# does not track. In a fresh tree dune can compile pascard_main before
# that CMI exists (the alias form below; a second build is green). In a
# reused tree a change that alters the CMI leaves pascard_main's objects
# stale (the inconsistent-assumptions form) and a plain rebuild does not
# recompile them; before the retry build_slot removes those objects
# (remove_untracked_dep_objects), so the retry recompiles that module
# against the CMI the first attempt refreshed. Removing them before the
# first attempt does not help: dune may recompile the module before the
# CMI it needs (observed in the run-1 re-judge, 2026-10-18). Each entry is the complete diagnostic form
# (an error message joined with its indented continuation lines); only
# its path and module fields vary. Observed as:
#   Error: The module "Cabol_pascard.Product_compile" is an alias for
#   module "Cabol_pascard__Product_compile", which is missing
#   Error: Files "src/pascard/.pascard_main.eobjs/native/
#   dune__exe__Pascard_main.cmx" and "src/pascard/cabol_pascard.cmxa"
#   make inconsistent assumptions over interface
#   "Cabol_pascard__Product_compile"
# (the second discarded the cardalog- and karda-decode-reuse experiments
# of the first loop run, 2026-10-17, and failed two consecutive staging
# builds the same day).
TRANSIENT_BUILD_FLAKES = (
    re.compile(
        r'Error: The module "[\w.]+" is an alias for module "\w+", '
        r"which is missing"
    ),
    re.compile(
        r'Error: Files "[^"\s]+\.cm[a-z]{1,2}" and "[^"\s]+\.cm[a-z]{1,2}" '
        r'make inconsistent assumptions over interface "\w+"'
    ),
)
# Any diagnostic header, at any indentation, after normalisation. An
# indented header never continues a message: it refuses the retry.
_DIAGNOSTIC_HEADER = re.compile(
    r"\s*(?:Error\b|Fatal error\b|Warning\b|Hint\b|Alert\b)"
)
# A compiler location line, a non-fatal warning line at column zero
# (Menhir conflict reports, OCaml warnings that are not promoted to
# errors), and the source excerpt the compiler prints under a location
# (`127 |   code` and its caret line): the only other text a flake tail
# may hold.
_BUILD_LOCATION = re.compile(
    r'File "[^"]*", line \d+(?:, characters \d+-\d+)?:'
)
_BUILD_WARNING = re.compile(r"Warning\b")
_SOURCE_EXCERPT = re.compile(r"\s*\d+ \| .*|\s*\^+\s*")
_ANSI_ESCAPE = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def transient_flake_only(tail: str) -> bool:
    """Whether the tail is made only of known transient flake diagnostics.

    The tail is normalised (ANSI colour and carriage returns removed) and
    read line by line. A line starting ``Error: `` at column zero opens a
    message; indented lines continue it, unless they start with any
    diagnostic header (then the retry is refused). Path fields hold no
    whitespace, so a wrapped path cannot absorb another line. Every
    message must be entirely one known diagnostic form; every other
    non-empty line must be a compiler location line, a column-zero
    non-fatal warning line, or a source excerpt line. Anything else
    (another error, a promoted warning, a hint, unindented text) refuses
    the retry, as does a tail with no message: the rule fails closed. A
    tail cut at the log limit is read as it is: a fragment on its first
    line refuses the retry (it could be part of a genuine error).
    """
    text = _ANSI_ESCAPE.sub("", tail).replace("\r", "")
    lines = text.splitlines()
    messages: list[list[str]] = []
    current: list[str] | None = None
    for line in lines:
        if not line.strip():
            current = None
        elif line.startswith("Error: "):
            current = [line.strip()]
            messages.append(current)
        elif _BUILD_WARNING.match(line):
            # A non-fatal warning at column zero (an indented one is a
            # header in the wrong place and refuses below).
            current = None
        elif _DIAGNOSTIC_HEADER.match(line):
            return False
        elif current is not None and line[:1].isspace():
            current.append(line.strip())
        elif _BUILD_LOCATION.fullmatch(line.strip()) and not line[:1].isspace():
            current = None
        elif _SOURCE_EXCERPT.fullmatch(line):
            current = None
        else:
            return False
    if not messages:
        return False
    return all(
        any(flake.fullmatch(" ".join(parts)) for flake in TRANSIENT_BUILD_FLAKES)
        for parts in messages
    )


# The objects dune keeps stale because of the untracked -I dependency
# above. They are regenerable; removing them makes dune recompile the one
# module. The path is fixed, never derived from build output.
UNTRACKED_DEP_OBJECTS = Path("_build/default/src/pascard/.pascard_main.eobjs")


def _anchored_removal_supported() -> bool:
    """Whether this platform can remove the objects anchored to directory fds."""
    return (
        bool(getattr(shutil.rmtree, "avoids_symlink_attacks", False))
        and hasattr(os, "O_NOFOLLOW")
        and hasattr(os, "O_DIRECTORY")
        and os.open in os.supports_dir_fd
        and os.stat in os.supports_dir_fd
        and os.stat in os.supports_follow_symlinks
    )


def remove_untracked_dep_objects(slot: Path) -> bool:
    """Remove the stale pascard_main objects from the slot's own _build.

    The removal is anchored to opened directory descriptors: the slot is
    opened without following a final symbolic link, each fixed component
    is opened relative to its parent the same way, and the final directory
    is removed relative to its pinned parent. A symbolic link or a
    non-directory anywhere on the fixed path refuses the removal, and a
    component swapped after it was opened cannot redirect it. On a
    platform without these operations the best-effort cleanup is skipped.
    Anything refused is left alone and the build proceeds (it may then
    fail and be judged as before). Returns whether the directory was
    removed.
    """
    if not _anchored_removal_supported():
        return False
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    *parents, last = UNTRACKED_DEP_OBJECTS.parts
    fds: list[int] = []
    try:
        if stat.S_ISLNK(os.lstat(slot).st_mode):
            return False
        fds.append(os.open(slot, flags))
        for part in parents:
            fds.append(os.open(part, flags, dir_fd=fds[-1]))
        info = os.stat(last, dir_fd=fds[-1], follow_symlinks=False)
        if not stat.S_ISDIR(info.st_mode):
            return False
        shutil.rmtree(last, dir_fd=fds[-1])
    except OSError:
        return False
    finally:
        # Release every owned descriptor; a failed release is not retried
        # and does not stop the others or change the result.
        for fd in reversed(fds):
            try:
                os.close(fd)
            except OSError:
                pass
    return True


def snapshot_slot_tree(
    slot: Path, deadline: float | None = None
) -> tuple[str, str]:
    """HEAD plus the tracked-content identity, for retry comparison.

    Porcelain status strings cannot tell two dirty trees apart; the
    content hash of the tracked diff can.
    """
    head = slot_head(slot, deadline=deadline)
    diff = git_ok(slot, "diff", "HEAD", "--no-renames", deadline=deadline)
    digest = hashlib.sha256(diff.encode("utf-8")).hexdigest()
    return head, digest


def _build_exhausted_before() -> dict:
    return {
        "ok": False,
        "returncode": 1,
        "timeout": False,
        "attempts": 0,
        "budget_exhausted": True,
        "tail": "total time budget exhausted before the build",
    }


def _build_exhausted_retry(first: dict) -> dict:
    return {
        "ok": False,
        "returncode": first["returncode"],
        "timeout": False,
        "attempts": 1,
        "budget_exhausted": True,
        "tail": f"total time budget exhausted during build retry; "
        f"first attempt (rc {first['returncode']}): {first['tail']}",
    }


def _snapshot_or_exhausted(
    slot: Path, build_deadline: float
) -> tuple[str, str] | dict:
    """The pre-attempt snapshot, or an attempts-0 exhausted build result.

    Snapshot Git calls are capped by the remaining build allowance, and
    their cost counts against it: a snapshot that exhausts the allowance
    refuses the attempt instead of launching it with a stale budget.
    """
    try:
        return snapshot_slot_tree(slot, deadline=build_deadline)
    except LoopError as exc:
        if exc.timeout or out_of_time(build_deadline):
            return _build_exhausted_before()
        raise


def build_slot(
    slot: Path,
    timeout: int,
    deadline: float | None = None,
    env: dict | None = None,
) -> dict:
    """Build only the compiler binaries in the slot.

    One build allowance covers approval, setup, the first attempt, and
    the retry: it is the configured timeout capped once by the
    remaining total-time budget. The build runs with an explicit
    environment derived from the trusted snapshot (never the
    re-evaluated slot ``.envrc``); ``dune`` resolves from the snapshot
    ``PATH``. Both retry snapshots are capped by the same allowance and
    their cost counts against it: the remaining allowance is recomputed
    after each snapshot, and neither attempt starts with no time left.
    A failed build is retried once when its tail holds only known
    diagnostics of the untracked pascard_main dependency
    (``TRANSIENT_BUILD_FLAKES``) and the tracked tree is unchanged; the
    stale pascard_main objects are removed just before the retry
    (``remove_untracked_dep_objects``), so it can go green with no source
    change. A timeout is not retried.
    """
    tenv = _snapshot_env(env)
    start = time.monotonic()
    if deadline is None:
        allowance = float(timeout)
    else:
        allowance = min(float(timeout), deadline - start)
    if allowance <= 0:
        return _build_exhausted_before()
    build_deadline = start + allowance
    # Resolve dune from the trusted snapshot before approving or
    # running anything: a worker PATH stub must never supply the build.
    resolve_dune(tenv)
    build_env = _scrub_env(tenv, _SCRUB_BUILD_PREFIXES)
    build_env["DUNE_CACHE"] = "disabled"
    allow = allow_direnv(slot, deadline=build_deadline)
    if allow["returncode"] != 0:
        return {
            "ok": False,
            "returncode": allow["returncode"],
            "timeout": False,
            "attempts": 0,
            "tail": f"direnv allow failed: {allow['tail']}",
        }
    argv = ["dune", "build", "-j", "1", "@install"]
    before = _snapshot_or_exhausted(slot, build_deadline)
    if isinstance(before, dict):
        return before
    first_budget = build_deadline - time.monotonic()
    if first_budget <= 0:
        return _build_exhausted_before()
    first = run_command(argv, slot, first_budget, env=build_env)
    attempts = 1
    result = first
    if first["returncode"] != 0 and not first["timeout"]:
        retry_budget = build_deadline - time.monotonic()
        if retry_budget <= 0:
            return _build_exhausted_retry(first)
        if not transient_flake_only(first["tail"]):
            return {
                "ok": False,
                "returncode": first["returncode"],
                "timeout": False,
                "attempts": attempts,
                "tail": f"{first['tail']}\nnot retried: not only a known transient ordering flake",
            }
        after = _snapshot_or_exhausted(slot, build_deadline)
        if isinstance(after, dict):
            exhausted = _build_exhausted_retry(first)
            exhausted["attempts"] = attempts
            return exhausted
        if after != before:
            return {
                "ok": False,
                "returncode": first["returncode"],
                "timeout": False,
                "attempts": attempts,
                "tail": f"{first['tail']}\nnot retried: source tree changed",
            }
        # The first attempt refreshed the library CMI; the stale
        # pascard_main objects it could not relink are now removed so the
        # retry recompiles that one module against it.
        remove_untracked_dep_objects(slot)
        retry_budget = build_deadline - time.monotonic()
        if retry_budget <= 0:
            return _build_exhausted_retry(first)
        result = run_command(argv, slot, retry_budget, env=build_env)
        attempts = 2
    ok = result["returncode"] == 0 and not result["timeout"]
    bindir = slot / "_build" / "install" / "default" / "bin"
    if ok and not bindir.is_dir():
        return {
            "ok": False,
            "returncode": result["returncode"],
            "timeout": False,
            "attempts": attempts,
            "tail": f"build exited 0 without {bindir}",
        }
    tail = result["tail"]
    if attempts == 2:
        tail = (
            f"first attempt (rc {first['returncode']}): {first['tail']}\n"
            f"second attempt (rc {result['returncode']}): {result['tail']}"
        )
        if ok:
            tail += "\nretry green"
    return {
        "ok": ok,
        "returncode": result["returncode"],
        "timeout": result["timeout"],
        "attempts": attempts,
        "tail": tail,
    }


def slot_bindir(slot: Path) -> Path:
    return slot / "_build" / "install" / "default" / "bin"


# The harness runs from a full extraction of the slot commit: its own
# code, the measured manifest sources, and the locked fixtures. The
# archive holds tracked files only, so worker-planted bytecode caches
# are never extracted.
def extract_trusted_harness(slot: Path, workdir: Path, budget: float) -> Path:
    """Unpack the slot commit's tree into a fresh controller-owned directory.

    The harness (measure.py, guard.py, and everything they import) runs
    from the returned directory, never from the slot checkout, so no
    harness import can consume worker-controlled bytecode. Judging only
    proceeds when the slot commit's protected content equals the
    baseline's (any protected difference refuses before staging), so the
    extracted ``scripts/cost`` is the baseline's harness code. Raises
    LoopError on any failure; callers discard the experiment.
    """
    start = time.monotonic()
    if budget <= 0:
        raise LoopError(
            3, "total time budget exhausted before harness extraction", timeout=True
        )
    # One absolute extraction deadline governs HEAD resolution, the
    # archive, and the unpack alike.
    extraction_deadline = start + budget
    try:
        commit = slot_head(slot, deadline=extraction_deadline)
    except LoopError as exc:
        raise LoopError(3, f"cannot read the slot commit for harness extraction: {exc}")
    if not looks_like_commit_id(commit):
        raise LoopError(3, f"slot HEAD is not a commit id: {commit!r}")
    try:
        dest = Path(tempfile.mkdtemp(prefix="harness-", dir=str(workdir)))
    except OSError as exc:
        raise LoopError(3, f"cannot create a harness directory in {workdir}: {exc}")
    try:
        remaining = extraction_deadline - time.monotonic()
        if remaining <= 0:
            raise LoopError(
                3, "total time budget exhausted before harness extraction", timeout=True
            )
        try:
            out, err, returncode = run_bytes(
                ["git", "-C", str(slot), "archive", commit],
                slot,
                remaining,
                what="harness archive",
            )
        except LoopError as exc:
            raise LoopError(3, f"harness archive failed: {exc}", timeout=exc.timeout)
        if returncode != 0:
            detail = err[-500:].decode("utf-8", "replace")
            raise LoopError(3, f"harness archive failed: {detail}")
        remaining = extraction_deadline - time.monotonic()
        if remaining <= 0:
            raise LoopError(
                3, "total time budget exhausted before harness extraction", timeout=True
            )
        try:
            _out, err, returncode = run_bytes(
                ["tar", "-x", "-C", str(dest)],
                slot,
                remaining,
                input=out,
                what="harness unpack",
            )
        except LoopError as exc:
            raise LoopError(3, f"harness unpack failed: {exc}", timeout=exc.timeout)
        if returncode != 0:
            detail = err[-500:].decode("utf-8", "replace")
            raise LoopError(3, f"harness unpack failed: {detail}")
        for leaf in ("scripts/cost/measure.py", "scripts/cost/guard.py"):
            if not (dest / leaf).is_file():
                raise LoopError(3, f"harness extraction is missing {leaf}")
        return dest
    except BaseException:
        shutil.rmtree(dest, ignore_errors=True)
        raise


def _harness_argv(pycache: Path, script: Path) -> list[str]:
    """Harness interpreter invocation: isolated mode with an explicit
    pycache prefix.

    ``-I`` makes Python ignore the environment (so no ``PYTHON*``
    variable the slot environment could set has any effect) and
    ``-X pycache_prefix=...`` pins bytecode reads and writes to the
    fresh controller-owned directory as an interpreter option that no
    environment variable can override.
    """
    return [
        sys.executable,
        "-I",
        "-X",
        f"pycache_prefix={pycache}",
        str(script),
    ]


def _harness_env(tenv: dict[str, str]) -> dict[str, str]:
    """Harness environment: the trusted snapshot minus every Python and
    loader setting, so neither the slot environment nor the baseline
    helpers can inject module search paths, user bases, bytecode
    prefixes, or loader configuration into harness Python or the
    compiler/evaluator children that inherit it."""
    return _scrub_env(tenv, _SCRUB_HARNESS_PREFIXES)


def _remaining_timeout(timeout: float, start: float) -> float:
    return timeout - (time.monotonic() - start)


def _launch_harness(
    slot: Path,
    work: Path,
    script_name: str,
    extra_argv: list[str],
    out: Path,
    timeout: float,
    tenv: dict[str, str],
    start: float,
    what: str,
) -> tuple[dict, Path | None]:
    """Extract the harness and launch one entrypoint, or time out first.

    The remaining allowance is rechecked after extraction: a
    nonpositive remainder never launches harness Python.
    """
    try:
        harness = extract_trusted_harness(slot, work, _remaining_timeout(timeout, start))
    except LoopError as exc:
        result = {
            "returncode": 1,
            "timeout": bool(exc.timeout),
            "tail": f"harness extraction failed: {exc}",
        }
        return result, None
    script = harness / "scripts" / "cost" / script_name
    pycache = work / "pycache"
    try:
        pycache.mkdir(parents=True, exist_ok=True)
        remaining = _remaining_timeout(timeout, start)
        if remaining <= 0:
            return {
                "returncode": 124,
                "timeout": True,
                "tail": f"total time budget exhausted before {what}",
            }, harness
        result = run_command(
            _harness_argv(pycache, script) + extra_argv,
            slot,
            remaining,
            env=_harness_env(tenv),
        )
        return result, harness
    finally:
        shutil.rmtree(harness, ignore_errors=True)


def run_measure(
    slot: Path,
    bindir: Path,
    out: Path,
    work: Path,
    parameters: Path,
    timeout: int,
    env: dict | None = None,
) -> dict:
    """Measure the slot compilers over the manifest with a trusted harness.

    The harness code runs from a fresh controller-owned extraction of
    the slot commit (whose protected content equals the baseline's), not
    from the slot checkout; the slot's compilers reach it only as
    explicit ``--bindir``/``--pluc`` binaries. Harness Python runs in
    isolated mode with the fresh controller-owned pycache prefix as an
    interpreter option, under the scrubbed snapshot environment: the
    slot environment is never loaded and cannot inject module search
    paths or interpreter settings.
    """
    out.parent.mkdir(parents=True, exist_ok=True)
    work.mkdir(parents=True, exist_ok=True)
    start = time.monotonic()
    tenv = _snapshot_env(env)
    result, _harness = _launch_harness(
        slot,
        work,
        "measure.py",
        [
            "--bindir",
            str(bindir),
            "--pluc",
            FIXED_PLUC,
            "--out",
            str(out),
            "--work",
            str(work),
            "--parameters",
            str(parameters),
        ],
        out,
        timeout,
        tenv,
        start,
        "measurement",
    )
    # measure.py exits 1 on experiment errors but still writes its rows.
    result["rows_path"] = str(out) if out.is_file() else None
    return result


def run_guard_matrix(
    slot: Path,
    bindir: Path,
    out: Path,
    work: Path,
    parameters: Path,
    timeout: int,
    env: dict | None = None,
) -> dict:
    """Guard the slot compilers with a trusted harness (see run_measure)."""
    out.parent.mkdir(parents=True, exist_ok=True)
    work.mkdir(parents=True, exist_ok=True)
    start = time.monotonic()
    tenv = _snapshot_env(env)
    result, _harness = _launch_harness(
        slot,
        work,
        "guard.py",
        [
            "matrix",
            "--bindir",
            str(bindir),
            "--pluc",
            FIXED_PLUC,
            "--out",
            str(out),
            "--work",
            str(work),
            "--parameters",
            str(parameters),
        ],
        out,
        timeout,
        tenv,
        start,
        "guard matrix",
    )
    result["matrix_path"] = str(out) if out.is_file() else None
    return result


def read_json(path: Path, what: str) -> object:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise LoopError(3, f"cannot read {what} {path}: {exc}")


# Keep rule.


def _row_key(row: dict) -> tuple:
    return (row.get("case_id"), row.get("context_id"))


def _raw(row: dict) -> dict:
    return {name: row.get(name) for name in RAW_METRICS}


def _is_error(row: dict) -> bool:
    return row.get("status") == "error" or row.get("verdict") == "error"


def _index_rows(rows: list) -> tuple[dict, str | None]:
    """Rows by (case_id, context_id); rejects malformed and duplicate rows."""
    index = {}
    for row in rows:
        if not isinstance(row, dict):
            return {}, "malformed row in measure output"
        key = _row_key(row)
        if key in index:
            return {}, f"duplicate row {key[0]}/{key[1]}"
        index[key] = row
    return index, None


def _row_problem(row: dict) -> str | None:
    """Errors, malformed identities, and invalid statuses or verdicts."""
    key = _row_key(row)
    case_id, context_id = key
    label = f"{case_id}/{context_id}"
    if not isinstance(case_id, str) or not case_id:
        return f"invalid case id for {label}"
    if context_id is not None and not isinstance(context_id, str):
        return f"invalid context id for {label}"
    if _is_error(row):
        detail = row.get("diagnostic") or row.get("error")
        return f"experiment error in {case_id}: {detail}"
    status = row.get("status")
    verdict = row.get("verdict")
    if status not in ("measured", "excluded"):
        return f"invalid status for {label}: {status}"
    if status == "excluded":
        if verdict is not None or row.get("fee_lovelace") is not None:
            return f"invalid excluded row {label}"
        return None
    if verdict not in ("accept", "reject"):
        return f"invalid verdict for {label}: {verdict}"
    return None


def _fee_problem(base: dict, changed: dict, label: str) -> str | None:
    """Fee coverage and raw-metric completeness for one scored program."""
    base_fee = base.get("fee_lovelace")
    changed_fee = changed.get("fee_lovelace")
    if base_fee is not None and changed_fee is None:
        return f"fee missing for {label} (baseline {base_fee})"
    if base_fee is None and changed_fee is not None:
        return f"unexpected fee for {label}: {changed_fee}"
    if base_fee is None:
        return None
    try:
        if Decimal(str(base_fee)) < 0 or Decimal(str(changed_fee)) < 0:
            return f"invalid fee for {label}"
    except InvalidOperation:
        return f"invalid fee for {label}"
    for name in RAW_METRICS:
        for side in (base, changed):
            value = side.get(name)
            if not isinstance(value, int) or isinstance(value, bool):
                return f"missing raw metric {name} for {label}"
    return None


def decide_keep(baseline_rows: list[dict], changed_rows: list[dict]) -> dict:
    """Judge changed measure rows against the baseline rows.

    Both row sets are validated whole before any total is calculated:
    unique identities, matching coverage, no experiment errors, valid
    statuses and verdicts, and complete numeric raw metrics for every
    scored row. Recorded rejections and exclusions may stay scoreless,
    but cannot disappear or turn into errors unnoticed. Per program,
    the fee score must not rise; at least one language's total fee
    score must fall by at least 0.5 %, or one program's fee score by at
    least 2 % (ruling 29). A kept change that raises any
    raw metric is flagged ``trade-off``. Anything missing, extra,
    malformed, or erroneous discards: the rule fails closed.
    """
    base_by_key, problem = _index_rows(baseline_rows)
    if problem is not None:
        return _discard(problem)
    changed_by_key, problem = _index_rows(changed_rows)
    if problem is not None:
        return _discard(problem)
    for row in list(base_by_key.values()) + list(changed_by_key.values()):
        problem = _row_problem(row)
        if problem is not None:
            return _discard(problem)
    for key in base_by_key:
        if key not in changed_by_key:
            return _discard(f"missing row {key[0]}/{key[1]}")
    for key in changed_by_key:
        if key not in base_by_key:
            return _discard(f"extra row {key[0]}/{key[1]}")
    for key, base in base_by_key.items():
        changed = changed_by_key[key]
        problem = _fee_problem(base, changed, f"{key[0]}/{key[1]}")
        if problem is not None:
            return _discard(problem)
    programs = []
    totals: dict[str, dict[str, Decimal]] = {}
    exact_totals: dict[str, list[Fraction]] = {}
    for key, base in base_by_key.items():
        case_id, context_id = key
        label = f"{case_id}/{context_id}"
        base_fee = base.get("fee_lovelace")
        if base_fee is None:
            continue
        changed = changed_by_key[key]
        changed_fee = changed.get("fee_lovelace")
        base_decimal = Decimal(str(base_fee))
        changed_decimal = Decimal(str(changed_fee))
        if changed_decimal > base_decimal:
            return {
                "decision": "discard",
                "reason": f"fee rose for {label}: {base_fee} -> {changed_fee}",
                "tradeoff": False,
                "programs": programs,
                "totals": _totals_text(totals),
            }
        language = str(changed.get("language") or base.get("language"))
        slot = totals.setdefault(language, {"baseline": Decimal(0), "changed": Decimal(0)})
        slot["baseline"] += base_decimal
        slot["changed"] += changed_decimal
        exact = exact_totals.setdefault(language, [Fraction(0), Fraction(0)])
        exact[0] += Fraction(base_decimal)
        exact[1] += Fraction(changed_decimal)
        programs.append(
            {
                "case_id": case_id,
                "language": language,
                "context_id": context_id,
                "context_role": changed.get("context_role"),
                "baseline_fee": base_fee,
                "changed_fee": changed_fee,
                "baseline": _raw(base),
                "changed": _raw(changed),
            }
        )
    if not programs:
        return {
            "decision": "discard",
            "reason": "no fee rows to compare",
            "tradeoff": False,
            "programs": [],
            "totals": {},
        }
    improved = []
    for language in sorted(totals):
        base_total = totals[language]["baseline"]
        changed_total = totals[language]["changed"]
        drop = base_total - changed_total
        exact_base, exact_changed = exact_totals[language]
        if exact_base > 0 and (exact_base - exact_changed) * IMPROVEMENT_DIVISOR >= exact_base:
            improved.append(language)
    improved_programs = []
    for program in programs:
        base_fee = Fraction(Decimal(str(program["baseline_fee"])))
        changed_fee = Fraction(Decimal(str(program["changed_fee"])))
        if base_fee > 0 and (base_fee - changed_fee) * PROGRAM_IMPROVEMENT_DIVISOR >= base_fee:
            improved_programs.append(f"{program['case_id']}/{program['context_id']}")
    if not improved and not improved_programs:
        return {
            "decision": "discard",
            "reason": "no improvement",
            "tradeoff": False,
            "programs": programs,
            "totals": _totals_text(totals),
        }
    tradeoff_rows = []
    for program in programs:
        for name in RAW_METRICS:
            before = program["baseline"].get(name)
            after = program["changed"].get(name)
            if isinstance(before, int) and isinstance(after, int) and after > before:
                tradeoff_rows.append(
                    f"{program['case_id']}/{program['context_id']} {name} {before} -> {after}"
                )
    tradeoff = bool(tradeoff_rows)
    parts = []
    if improved:
        parts.append("fee improved for " + ", ".join(improved))
    if improved_programs:
        parts.append(
            "program fee improved by at least 2% for " + ", ".join(improved_programs)
        )
    reason = "; ".join(parts)
    if tradeoff:
        reason += "; trade-off: " + "; ".join(sorted(set(tradeoff_rows)))
    return {
        "decision": "keep",
        "reason": reason,
        "tradeoff": tradeoff,
        "programs": programs,
        "totals": _totals_text(totals),
    }


def _totals_text(totals: dict[str, dict[str, Decimal]]) -> dict:
    text = {}
    for language in sorted(totals):
        base_total = totals[language]["baseline"]
        changed_total = totals[language]["changed"]
        drop = base_total - changed_total
        ratio = drop / base_total if base_total > 0 else Decimal(0)
        text[language] = {
            "baseline": format(base_total, "f"),
            "changed": format(changed_total, "f"),
            "drop_fraction": format(ratio, "f"),
        }
    return text


# Guard.


def guard_check(baseline_matrix: dict, changed_matrix: dict) -> dict:
    """Compare the changed matrix with the baseline and across fixtures.

    Any verdict flip discards, and the five locked fixtures must stay
    one matrix. A matrix that cannot be compared discards too.
    """
    try:
        flips = guard_mod.compare_matrices(baseline_matrix, changed_matrix)
    except SystemExit as exc:
        return {"ok": False, "reason": f"guard error: {exc}", "flips": []}
    if flips:
        first = flips[0]
        return {
            "ok": False,
            "reason": (
                f"guard flips: {len(flips)} "
                f"(first: {first['case_id']} {first['name']} "
                f"{first['baseline']} -> {first['changed']})"
            ),
            "flips": flips,
        }
    status, text, _payload = guard_mod.equal_cases(
        changed_matrix, list(LOCKED_CASE_IDS), LOCKED_REFERENCE
    )
    if status != 0:
        detail = " ".join(text.split())
        return {"ok": False, "reason": f"locked fixtures differ: {detail}", "flips": []}
    return {"ok": True, "reason": "no flips; locked fixtures equal", "flips": []}


def binary_hashes(rows: list[dict]) -> dict:
    """One measured binary digest per compiler name.

    Excluded rows carry no digest and are skipped. A measured row
    without a digest, a malformed digest, or two digests for one
    compiler raises ValueError: callers judging candidates must
    discard on that error instead of collapsing to the first digest.
    """
    hashes = {}
    for row in rows:
        if not isinstance(row, dict):
            raise ValueError("candidate rows contain a malformed row")
        if row.get("status") == "excluded":
            continue
        name = row.get("compiler")
        digest = row.get("compiler_sha256")
        label = f"{row.get('case_id')}/{row.get('context_id')}"
        if not isinstance(name, str) or not _is_hex64(digest):
            raise ValueError(f"candidate row {label} is missing its compiler hash")
        if name in hashes and hashes[name] != digest:
            raise ValueError(f"candidate compiler hashes disagree for {name}")
        hashes[name] = digest
    return hashes


def check_candidate_hashes(
    rows: list, changed_matrix: dict, bindir: Path | None = None
) -> str | None:
    """Candidate compiler hashes must agree across rows, guard, and binaries.

    Returns None when every measured row and guard case carries one
    consistent digest per compiler and each recorded binary still
    hashes to its row digest; otherwise returns the discard reason.
    """
    try:
        hashes = binary_hashes(rows)
    except ValueError as exc:
        return str(exc)
    cases = changed_matrix.get("cases")
    if not isinstance(cases, list):
        return "guard matrix has no case list"
    case_hashes: dict[str, str] = {}
    for case in cases:
        if not isinstance(case, dict):
            return "guard matrix has a malformed case"
        name = case.get("compiler")
        digest = case.get("compiler_sha256")
        label = str(case.get("case_id"))
        if case.get("status") == "excluded" and digest is None:
            continue
        if not isinstance(name, str) or not _is_hex64(digest):
            return f"guard case {label} is missing its compiler hash"
        if name in case_hashes and case_hashes[name] != digest:
            return f"candidate guard hashes disagree for {name}"
        case_hashes[name] = digest
    for name, digest in case_hashes.items():
        if hashes.get(name) != digest:
            return (
                f"candidate compiler hash for {name} "
                "differs between measure and guard"
            )
    for name in hashes:
        if name not in case_hashes:
            return (
                f"candidate compiler hash for {name} "
                "differs between measure and guard"
            )
    if bindir is not None:
        seen_paths: dict[str, str] = {}
        for row in rows:
            if not isinstance(row, dict) or row.get("status") == "excluded":
                continue
            label = f"{row.get('case_id')}/{row.get('context_id')}"
            path = row.get("compiler_path")
            if not isinstance(path, str) or not path:
                return f"candidate row {label} is missing its compiler path"
            if path not in seen_paths:
                try:
                    seen_paths[path] = sha256_file(Path(path))
                except OSError:
                    return f"candidate binary for {label} is missing: {path}"
            if seen_paths[path] != row.get("compiler_sha256"):
                return f"candidate binary for {label} does not match its measured hash"
    return None


# Budget.


def stop_reason(
    elapsed: float,
    experiments: int,
    streak: int,
    *,
    total_seconds: int,
    max_experiments: int,
    max_streak: int,
) -> str | None:
    if elapsed >= total_seconds:
        return f"total time limit reached ({total_seconds}s)"
    if experiments >= max_experiments:
        return f"experiment limit reached ({max_experiments})"
    if streak >= max_streak:
        return f"{streak} experiments in a row without a keep"
    return None


# Log rows.


def build_log_row(
    *,
    key: str,
    title: str,
    languages: object,
    predicted_gain: object,
    branch: str | None,
    commit: str | None,
    worker: dict | None,
    diff: list[str],
    refused: list[str],
    build: dict | None,
    guard: dict | None,
    verdict: dict | None,
    binary: dict,
    baseline_binary: dict,
    parameters_sha256: str | None,
    started_at: str,
    ended_at: str,
    worker_archive: object = None,
) -> dict:
    decision = verdict["decision"] if verdict else "discard"
    if refused:
        decision = "discard"
        reason = "refused paths: " + ", ".join(refused)
    elif verdict is None:
        reason = "not judged"
    else:
        reason = verdict["reason"]
    tradeoff = bool(verdict and verdict.get("tradeoff"))
    return {
        "key": key,
        "title": title,
        "languages": languages,
        "predicted_gain": predicted_gain,
        "branch": branch,
        "commit": commit,
        "worker_exit": None if worker is None else worker.get("exit"),
        "worker_timeout": bool(worker and worker.get("timeout")),
        "diff_paths": diff,
        "refused_paths": refused,
        "worker_archive": worker_archive,
        "build": build,
        "guard": None
        if guard is None
        else {
            "ok": guard.get("ok"),
            "reason": guard.get("reason"),
            "flip_count": len(guard.get("flips") or []),
        },
        "programs": [] if verdict is None else verdict.get("programs", []),
        "language_totals": {} if verdict is None else verdict.get("totals", {}),
        "decision": decision,
        "reason": reason,
        "tradeoff": tradeoff,
        "binary_hashes": binary,
        "baseline_binary_hashes": baseline_binary,
        "parameters_sha256": parameters_sha256,
        "started_at": started_at,
        "ended_at": ended_at,
    }


def format_status(rows: list[dict]) -> str:
    experiments = [row for row in rows if isinstance(row.get("key"), str)]
    keeps = [row for row in experiments if row.get("decision") == "keep"]
    streak = 0
    for row in reversed(experiments):
        if row.get("decision") == "keep":
            break
        streak += 1
    lines = [
        f"experiments: {len(experiments)}",
        f"kept: {len(keeps)}",
        f"discarded: {len(experiments) - len(keeps)}",
        f"without a keep in a row: {streak}",
    ]
    for row in keeps:
        flag = " trade-off" if row.get("tradeoff") else ""
        lines.append(f"keep {row.get('key')} {row.get('branch')}{flag}")
    if experiments:
        last = experiments[-1]
        lines.append(f"last: {last.get('key')} {last.get('decision')}: {last.get('reason')}")
    return "\n".join(lines) + "\n"


# Judging.


def _discard(reason: str) -> dict:
    return {
        "decision": "discard",
        "reason": reason,
        "tradeoff": False,
        "programs": [],
        "totals": {},
    }


def evaluate(
    baseline: dict,
    slot: Path,
    work: Path,
    key: str,
    *,
    build_timeout: int,
    measure_timeout: int,
    guard_timeout: int,
    deadline: float | None = None,
    expect: dict | None = None,
    state: dict | None = None,
    env: dict | None = None,
) -> dict:
    """Build, measure, guard, and judge the slot commit. Returns the parts.

    Every attempt writes fresh output paths, so a failed or timed-out
    command can never inherit a previous attempt's files. Only a
    successful, non-timeout run is judged: a failed command discards
    even when an output file exists. Every phase is capped by the
    remaining total-time budget. When ``expect`` carries the recorded
    branch, commit, and repository identity, the shared continuity
    check verifies them after the build and after evaluation. When
    ``state`` is given, build and guard results are recorded as each
    phase completes, so an exceptional terminal row keeps them. Every
    phase runs under the trusted snapshot environment.
    """
    tenv = _snapshot_env(env)
    build = build_slot(slot, build_timeout, deadline, env=tenv)
    if not build["ok"]:
        if build.get("budget_exhausted"):
            return {"build": build, "rows": None, "guard": None,
                    "verdict": _discard("total time budget exhausted during build"),
                    "binary": {}}
        if build["timeout"]:
            return {"build": build, "rows": None, "guard": None,
                    "verdict": _discard("build timed out"), "binary": {}}
        return {"build": build, "rows": None, "guard": None,
                "verdict": _discard(f"build failed (rc {build['returncode']})"),
                "binary": {}}
    if state is not None:
        state["build"] = build
    if expect is not None:
        drifted = verify_recorded_state(
            slot,
            branch=expect["branch"],
            commit=expect["commit"],
            git_common=expect["git_common"],
            gitdir=expect["gitdir"],
            deadline=deadline,
        )
        if drifted is not None:
            return {"build": build, "rows": None, "guard": None,
                    "verdict": _discard(drifted), "binary": {}}
    # The build approves the slot .envrc again, so reassert the pin
    # after the build and before any evaluation, bounded by the overall
    # deadline. The lookup never evaluates the slot environment.
    assert_pinned_pluc(slot, deadline=deadline, env=tenv)
    bindir = slot_bindir(slot)
    stem = f"{sanitize_branch_key(key)}.{uuid.uuid4().hex[:12]}"
    measure_budget = cap_timeout(measure_timeout, deadline)
    if measure_budget <= 0:
        return {"build": build, "rows": None, "guard": None,
                "verdict": _discard("total time budget exhausted before measurement"),
                "binary": {}}
    measure_out = work / f"{stem}.measure.json"
    measure = run_measure(
        slot, bindir, measure_out, work / f"{stem}.measure.work",
        baseline["parameters_path"], measure_budget, env=tenv,
    )
    if measure["timeout"] or measure["returncode"] != 0:
        detail = "measure timed out" if measure["timeout"] else (
            f"measure failed (rc {measure['returncode']}): {measure['tail']}"
        )
        return {"build": build, "rows": None, "guard": None,
                "verdict": _discard(detail), "binary": {}}
    if measure["rows_path"] is None:
        return {"build": build, "rows": None, "guard": None,
                "verdict": _discard("measure wrote no output"), "binary": {}}
    rows = read_json(Path(measure["rows_path"]), "measure rows")
    if not isinstance(rows, list):
        raise LoopError(3, f"measure output is not a row list: {measure['rows_path']}")
    guard_budget = cap_timeout(guard_timeout, deadline)
    if guard_budget <= 0:
        return {"build": build, "rows": [row for row in rows if isinstance(row, dict)],
                "guard": None,
                "verdict": _discard("total time budget exhausted before guard"),
                "binary": {}}
    matrix_out = work / f"{stem}.matrix.json"
    matrix = run_guard_matrix(
        slot, bindir, matrix_out, work / f"{stem}.matrix.work",
        baseline["parameters_path"], guard_budget, env=tenv,
    )
    if matrix["timeout"] or matrix["returncode"] != 0:
        detail = "guard matrix timed out" if matrix["timeout"] else (
            f"guard matrix failed (rc {matrix['returncode']}): {matrix['tail']}"
        )
        return {"build": build, "rows": [row for row in rows if isinstance(row, dict)],
                "guard": None, "verdict": _discard(detail), "binary": {}}
    if matrix["matrix_path"] is None:
        return {"build": build, "rows": [row for row in rows if isinstance(row, dict)],
                "guard": None, "verdict": _discard("guard wrote no output"),
                "binary": binary}
    changed_matrix = read_json(Path(matrix["matrix_path"]), "guard matrix")
    if not isinstance(changed_matrix, dict):
        raise LoopError(3, f"guard output is not a matrix document: {matrix['matrix_path']}")
    hash_problem = check_candidate_hashes(rows, changed_matrix, bindir)
    if hash_problem is not None:
        return {"build": build, "rows": [row for row in rows if isinstance(row, dict)],
                "guard": None, "verdict": _discard(hash_problem), "binary": {}}
    binary = binary_hashes(rows)
    guard = guard_check(baseline["matrix"], changed_matrix)
    if state is not None:
        state["guard"] = guard
    if expect is not None:
        drifted = verify_recorded_state(
            slot,
            branch=expect["branch"],
            commit=expect["commit"],
            git_common=expect["git_common"],
            gitdir=expect["gitdir"],
            deadline=deadline,
        )
        if drifted is not None:
            return {"build": build,
                    "rows": [row for row in rows if isinstance(row, dict)],
                    "guard": guard, "verdict": _discard(drifted), "binary": {}}
    if not guard["ok"]:
        return {"build": build, "rows": rows, "guard": guard,
                "verdict": _discard(guard["reason"]), "binary": binary}
    verdict = decide_keep(
        [row for row in baseline["rows"] if isinstance(row, dict)],
        [row for row in rows if isinstance(row, dict)],
    )
    return {"build": build, "rows": rows, "guard": guard, "verdict": verdict, "binary": binary}


def work_for(log: Path, explicit: Path | None) -> Path:
    if explicit is not None:
        return explicit
    return log.with_suffix(log.suffix + ".work")


def cmd_judge(args: argparse.Namespace) -> int:
    """Judge one slot commit, logging exactly one terminal row for it."""
    started = utcnow()
    state = new_attempt_state()
    hypothesis = {"key": args.key, "title": args.title, "languages": [],
                  "order": "", "predicted_gain": None}
    try:
        return _cmd_judge_inner(args, started, state)
    except LoopError as exc:
        if not state["appended"]:
            append_error_row(
                args, state.get("baseline") or {"meta": {}}, hypothesis,
                started, str(exc), state,
            )
        raise
    except Exception as exc:
        if not state["appended"]:
            append_error_row(
                args, state.get("baseline") or {"meta": {}}, hypothesis,
                started, str(exc), state,
            )
        raise LoopError(3, f"internal error in judge: {exc}") from exc


def _cmd_judge_inner(
    args: argparse.Namespace, started: str, state: dict
) -> int:
    baseline = load_baseline(args.baseline)
    state["baseline"] = baseline
    slot = args.slot
    verify_registered_slot(controller_root(), slot)
    git_common, gitdir = slot_repo_identity(slot)
    baseline_commit = str(baseline["meta"]["baseline_commit"])
    resolved_commit = git_ok(slot, "rev-parse", f"{baseline_commit}^{{commit}}")
    if resolved_commit != baseline_commit:
        raise LoopError(2, f"baseline commit {baseline_commit} does not resolve: {slot}")
    if slot_status(slot):
        raise LoopError(2, f"the slot tree is dirty; judge a commit, not work in progress: {slot}")
    branch = slot_branch(slot)
    commit = slot_head(slot)
    state["branch"] = branch
    state["commit"] = commit
    # Repository and diff refusal runs before any environment loading
    # or approval: a refused slot is never approved, pinned, or judged.
    diff = diff_paths(slot, baseline_commit)
    refused = sorted(set(refused_paths(diff)) | set(gitlink_paths(slot, baseline_commit)))
    state["diff"] = diff
    state["refused"] = refused
    work = work_for(args.log, args.work)
    if refused:
        parts = {"build": None, "guard": None, "verdict": None, "binary": {}}
    else:
        allow = allow_direnv(slot)
        if allow["returncode"] != 0:
            raise LoopError(3, f"direnv allow failed for {slot}: {allow['tail']}")
        assert_pinned_pluc(slot)
        parts = evaluate(
            baseline, slot, work, args.key,
            build_timeout=args.build_timeout,
            measure_timeout=args.measure_timeout,
            guard_timeout=args.guard_timeout,
            expect={
                "branch": branch,
                "commit": commit,
                "git_common": git_common,
                "gitdir": gitdir,
            },
            state=state,
        )
    state["build"] = parts["build"]
    state["guard"] = parts["guard"]
    state["binary"] = parts["binary"]
    ended = utcnow()
    row = build_log_row(
        key=args.key,
        title=args.title or "",
        languages=args.languages.split(",") if args.languages else [],
        predicted_gain=None,
        branch=branch,
        commit=commit,
        worker=None,
        diff=diff,
        refused=refused,
        build=parts["build"],
        guard=parts["guard"],
        verdict=parts["verdict"],
        binary=parts["binary"],
        baseline_binary=dict(baseline["meta"].get("compilers") or {}),
        parameters_sha256=str(baseline["meta"].get("parameters_sha256")),
        started_at=started,
        ended_at=ended,
        worker_archive=state.get("archive"),
    )
    append_log_row(args.log, row)
    state["appended"] = True
    print(f"{args.key}: {row['decision']}: {row['reason']}")
    if row["decision"] == "keep":
        print(f"kept branch for review: {branch}")
        return 0
    return 1


def _streak(rows: list[dict]) -> int:
    streak = 0
    for row in reversed(rows):
        if not isinstance(row.get("key"), str):
            continue
        if row.get("decision") == "keep":
            break
        streak += 1
    return streak


def slot_repo_identity(
    slot: Path, deadline: float | None = None
) -> tuple[str, str]:
    """The slot's repository and worktree administrative identity.

    The Git common directory binds the repository; the worktree gitdir
    binds this checkout's administrative entry. A replacement repository
    at the same path has different identity even when it reuses the
    branch name, so the name alone cannot bind the slot.
    """
    common = git_ok(
        slot, "rev-parse", "--path-format=absolute", "--git-common-dir",
        deadline=deadline,
    )
    gitdir = git_ok(
        slot, "rev-parse", "--path-format=absolute", "--git-dir",
        deadline=deadline,
    )
    return common, gitdir


def verify_slot_binding(
    slot: Path, *, branch: str, git_common: str, gitdir: str,
    deadline: float | None = None,
) -> str | None:
    """The slot is still the registered worktree on ``branch``.

    Returns None when repository identity, worktree root, and branch
    all match, otherwise the discard reason. A replaced repository is
    refused without staging, committing, or evaluating on it.
    """
    try:
        common, work_gitdir = slot_repo_identity(slot, deadline=deadline)
    except LoopError as exc:
        return f"slot repository is not readable: {exc}"
    if common != git_common or work_gitdir != gitdir:
        return (
            "slot repository was replaced "
            f"(want repository {git_common} checkout {gitdir})"
        )
    if slot_toplevel(slot, deadline=deadline) != os.path.realpath(slot):
        return f"worker replaced the slot checkout (want worktree root {slot})"
    actual = slot_branch(slot, deadline=deadline)
    if actual != branch:
        return f"worker left the slot on {actual}, want {branch}"
    return None


def verify_recorded_state(
    slot: Path, *, branch: str, commit: str, git_common: str, gitdir: str,
    deadline: float | None = None,
) -> str | None:
    """The recorded commit and tracked tree survived build and evaluation.

    One shared path for ``run`` and ``judge``: repository, branch,
    recorded commit, and tracked-tree identity must all still match
    before results are kept.
    """
    problem = verify_slot_binding(
        slot, branch=branch, git_common=git_common, gitdir=gitdir,
        deadline=deadline,
    )
    if problem is not None:
        return problem
    if slot_head(slot, deadline=deadline) != commit:
        return "slot HEAD changed during build or evaluation"
    if git_ok(
        slot, "status", "--porcelain", "--untracked-files=no",
        deadline=deadline,
    ).strip():
        return "slot tracked tree changed during build or evaluation"
    return None


def exhausted_row(
    args: argparse.Namespace,
    baseline: dict,
    hypothesis: dict,
    started: str,
    reason: str,
    state: dict | None = None,
) -> dict:
    """A logged terminal discard for an experiment the budget stopped.

    With the attempt ``state``, the row keeps what is already known: the
    diff, the refused paths and the saved worker change (or its error).
    """
    state = state or {}
    row = build_log_row(
        key=hypothesis["key"],
        title=str(hypothesis.get("title") or ""),
        languages=hypothesis.get("languages", []),
        predicted_gain=hypothesis.get("predicted_gain"),
        branch=None,
        commit=None,
        worker=None,
        diff=list(state.get("diff") or []),
        refused=list(state.get("refused") or []),
        build=None,
        guard=None,
        verdict=_discard(reason),
        binary={},
        baseline_binary=dict(baseline["meta"].get("compilers") or {}),
        parameters_sha256=str(baseline["meta"].get("parameters_sha256")),
        started_at=started,
        ended_at=utcnow(),
        worker_archive=state.get("archive"),
    )
    append_log_row(args.log, row)
    return row


def new_attempt_state() -> dict:
    return {
        "branch": None,
        "commit": None,
        "worker": None,
        "diff": [],
        "refused": [],
        "build": None,
        "guard": None,
        "binary": {},
        "appended": False,
    }


def append_error_row(
    args: argparse.Namespace,
    baseline: dict,
    hypothesis: dict,
    started: str,
    detail: str,
    state: dict,
) -> dict:
    """One terminal error row for an attempt that raised. Never raises."""
    try:
        meta = baseline.get("meta") if isinstance(baseline, dict) else None
        meta = meta if isinstance(meta, dict) else {}
        row = build_log_row(
            key=hypothesis.get("key"),
            title=str(hypothesis.get("title") or ""),
            languages=hypothesis.get("languages", []),
            predicted_gain=hypothesis.get("predicted_gain"),
            branch=state.get("branch"),
            commit=state.get("commit"),
            worker=state.get("worker"),
            diff=list(state.get("diff") or []),
            refused=list(state.get("refused") or []),
            build=state.get("build"),
            guard=state.get("guard"),
            verdict=None,
            binary=dict(state.get("binary") or {}),
            baseline_binary=dict(meta.get("compilers") or {}),
            parameters_sha256=str(meta.get("parameters_sha256")),
            started_at=started,
            ended_at=utcnow(),
            worker_archive=state.get("archive"),
        )
        row["decision"] = "error"
        row["reason"] = f"error: {detail}"
    except Exception:
        row = {
            "key": hypothesis.get("key") if isinstance(hypothesis, dict) else None,
            "decision": "error",
            "reason": f"error: {detail}",
        }
    append_log_row(args.log, row)
    return row


def run_one(
    args: argparse.Namespace,
    baseline: dict,
    hypothesis: dict,
    work: Path,
    rows: list[dict] | None = None,
    deadline: float | None = None,
) -> dict:
    """Run one experiment and log exactly one terminal row for it.

    The row is appended for every started attempt, including attempts
    that raise: a fatal exit still leaves a discard/error row behind,
    so the hypothesis is never silently retried.
    """
    started = utcnow()
    state = new_attempt_state()
    # Open the work directory before the worker runs: the worker change
    # archive is created below this descriptor, so a later swap of the work
    # path or of an ancestor cannot redirect it (cmd_run holds one for the
    # whole run; a direct caller gets one per attempt).
    own_fd = None
    if getattr(args, "work_fd", None) is None:
        try:
            work.mkdir(parents=True, exist_ok=True)
            own_fd = os.open(work, os.O_RDONLY | os.O_DIRECTORY)
        except OSError:
            own_fd = None
        state["work_fd"] = own_fd
    try:
        return _run_one_inner(
            args, baseline, hypothesis, work, rows, deadline, started, state
        )
    except LoopError as exc:
        if not state["appended"]:
            append_error_row(args, baseline, hypothesis, started, str(exc), state)
        raise
    except Exception as exc:
        if not state["appended"]:
            append_error_row(args, baseline, hypothesis, started, str(exc), state)
        raise LoopError(3, f"internal error in experiment: {exc}") from exc
    finally:
        if own_fd is not None:
            try:
                os.close(own_fd)
            except OSError:
                pass


def _run_one_inner(
    args: argparse.Namespace,
    baseline: dict,
    hypothesis: dict,
    work: Path,
    rows: list[dict] | None,
    deadline: float | None,
    started: str,
    state: dict,
) -> dict:
    repo = controller_root()
    slot = args.slot
    key = hypothesis["key"]
    if deadline is not None and time.monotonic() >= deadline:
        return exhausted_row(
            args, baseline, hypothesis, started,
            "total time budget exhausted before the experiment started",
            state=state,
        )
    claimed = rows if rows is not None else read_log_rows(args.log)
    try:
        slot_ref = verify_registered_slot(repo, slot, deadline=deadline)[1]
    except LoopError:
        slot_ref = None
    branch = claim_branch(
        repo, claimed, key, args.branch_prefix, slot_ref, deadline=deadline
    )
    state["branch"] = branch
    if out_of_time(deadline):
        return exhausted_row(
            args, baseline, hypothesis, started,
            "total time budget exhausted before slot preparation",
            state=state,
        )
    try:
        ensure_slot(
            repo, slot, branch, str(baseline["meta"]["baseline_commit"]),
            branch_prefix=args.branch_prefix,
            deadline=deadline,
        )
        if out_of_time(deadline):
            return exhausted_row(
                args, baseline, hypothesis, started,
                "total time budget exhausted before environment approval",
                state=state,
            )
        allow = allow_direnv(slot, deadline=deadline)
        if allow["returncode"] != 0:
            if deadline is not None and (
                allow.get("timeout") or out_of_time(deadline)
            ):
                return exhausted_row(
                    args, baseline, hypothesis, started,
                    "total time budget exhausted during environment approval: "
                    + allow["tail"],
                    state=state,
                )
            raise LoopError(3, f"direnv allow failed for {slot}: {allow['tail']}")
        assert_pinned_pluc(slot, deadline=deadline)
        git_common, gitdir = slot_repo_identity(slot, deadline=deadline)
    except LoopError as exc:
        if deadline is not None and (exc.timeout or out_of_time(deadline)):
            return exhausted_row(
                args, baseline, hypothesis, started,
                f"total time budget exhausted during setup: {exc}",
                state=state,
            )
        raise
    orders = work / "orders"
    orders.mkdir(parents=True, exist_ok=True)
    order_path = orders / f"{sanitize_branch_key(key)}.{uuid.uuid4().hex[:8]}.order.md"
    order_path.write_text(
        f"# {hypothesis['title'] or key}\n\n{hypothesis['order']}\n", encoding="utf-8"
    )
    worker_budget = cap_timeout(args.worker_timeout, deadline)
    if worker_budget <= 0:
        return exhausted_row(
            args, baseline, hypothesis, started,
            "total time budget exhausted before the worker started",
            state=state,
        )
    # The trusted baseline development environment, captured once
    # before the worker runs. Every later build, pin, measurement, and
    # guard command runs with an explicit environment derived from this
    # snapshot; the slot environment is never re-evaluated afterwards.
    tenv = capture_trusted_env()
    worker = run_worker(args.worker_template, slot, order_path, worker_budget)
    state["worker"] = worker
    baseline_commit = str(baseline["meta"]["baseline_commit"])
    try:
        if worker.get("timeout"):
            # Timed-out work is discarded: run_worker already killed and
            # reaped the whole process group, so the tree below is stable.
            timed_out: str | None = "worker timed out"
        else:
            timed_out = None
        # Repository and diff refusal run before any post-worker
        # environment loading or approval: no pin, build, measurement,
        # or guard may run on a moved or refused tree. In particular a
        # worker-edited ``.envrc`` refuses here, before anything loads
        # or approves it.
        moved = (
            None
            if timed_out
            else verify_slot_binding(
                slot, branch=branch, git_common=git_common, gitdir=gitdir,
                deadline=deadline,
            )
        )
        if moved is not None:
            commit = slot_head(slot, deadline=deadline)
            state["commit"] = commit
            parts = {"build": None, "guard": None, "verdict": _discard(moved), "binary": {}}
            diff: list[str] = []
            refused: list[str] = []
        else:
            diff = diff_paths(slot, baseline_commit, deadline=deadline)
            refused = sorted(
                set(refused_paths(diff))
                | set(gitlink_paths(slot, baseline_commit, deadline=deadline))
            )
        state["diff"] = diff
        state["refused"] = refused
        if diff:
            # Keep the worker's change before any decision resets the slot.
            # A failure only records the error; it never changes a decision.
            try:
                state["archive"] = save_worker_archive(
                    slot, baseline_commit, diff, work, key, deadline=deadline,
                    work_fd=(
                        getattr(args, "work_fd", None)
                        if getattr(args, "work_fd", None) is not None
                        else state.get("work_fd")
                    ),
                )
            except Exception as exc:  # noqa: BLE001
                state["archive"] = {"error": f"{type(exc).__name__}: {exc}"[-300:]}
        if timed_out is not None:
            commit = slot_head(slot, deadline=deadline)
            state["commit"] = commit
            parts = {"build": None, "guard": None,
                     "verdict": _discard(timed_out), "binary": {}}
        elif moved is None and not diff:
            commit = slot_head(slot, deadline=deadline)
            state["commit"] = commit
            parts = {"build": None, "guard": None, "verdict": _discard("empty diff"), "binary": {}}
        elif moved is None and refused:
            commit = slot_head(slot, deadline=deadline)
            state["commit"] = commit
            parts = {"build": None, "guard": None, "verdict": None, "binary": {}}
        elif moved is None:
            if out_of_time(deadline):
                return exhausted_row(
                    args, baseline, hypothesis, started,
                    "total time budget exhausted before commit",
                    state=state,
                )
            commit = commit_experiment(
                slot, key, str(hypothesis["title"] or ""), deadline=deadline
            )
            state["commit"] = commit
            # Reassert the pin after the commit and before any
            # evaluation, bounded by the overall deadline. The lookup
            # uses the trusted snapshot, never the slot environment.
            assert_pinned_pluc(slot, deadline=deadline, env=tenv)
            parts = evaluate(
            baseline, slot, work, key,
            build_timeout=args.build_timeout,
            measure_timeout=args.measure_timeout,
            guard_timeout=args.guard_timeout,
            deadline=deadline,
            expect={
                "branch": branch,
                "commit": commit,
                "git_common": git_common,
                "gitdir": gitdir,
            },
            state=state,
            env=tenv,
        )
    except LoopError as exc:
        if deadline is not None and (exc.timeout or out_of_time(deadline)):
            return exhausted_row(
                args, baseline, hypothesis, started,
                f"total time budget exhausted during judging: {exc}",
                state=state,
            )
        raise
    state["build"] = parts["build"]
    state["guard"] = parts["guard"]
    state["binary"] = parts["binary"]
    ended = utcnow()
    row = build_log_row(
        key=key,
        title=str(hypothesis["title"] or ""),
        languages=hypothesis["languages"],
        predicted_gain=hypothesis["predicted_gain"],
        branch=branch,
        commit=commit,
        worker=worker,
        diff=diff,
        refused=refused,
        build=parts["build"],
        guard=parts["guard"],
        verdict=parts["verdict"],
        binary=parts["binary"],
        baseline_binary=dict(baseline["meta"].get("compilers") or {}),
        parameters_sha256=str(baseline["meta"].get("parameters_sha256")),
        started_at=started,
        ended_at=ended,
        worker_archive=state.get("archive"),
    )
    append_log_row(args.log, row)
    state["appended"] = True
    return row


def cmd_run(args: argparse.Namespace) -> int:
    hypotheses = load_hypotheses(args.hypotheses)
    baseline = load_baseline(args.baseline)
    work = work_for(args.log, args.work)
    work.mkdir(parents=True, exist_ok=True)
    # Held for the whole run: worker change archives are created below this
    # descriptor, so no later swap of the work path can redirect them.
    args.work_fd = os.open(work, os.O_RDONLY | os.O_DIRECTORY)
    try:
        return _cmd_run_loop(args, hypotheses, baseline, work)
    finally:
        try:
            os.close(args.work_fd)
        except OSError:
            pass
        args.work_fd = None


def _cmd_run_loop(
    args: argparse.Namespace, hypotheses: list[dict], baseline: dict, work: Path
) -> int:
    rows = read_log_rows(args.log)
    experiments = len([row for row in rows if isinstance(row.get("key"), str)])
    start = time.monotonic()
    deadline = start + args.total_time
    while True:
        elapsed = time.monotonic() - start
        streak = _streak(rows)
        reason = stop_reason(
            elapsed, experiments, streak,
            total_seconds=args.total_time,
            max_experiments=args.max_experiments,
            max_streak=args.max_streak,
        )
        if reason is not None:
            print(f"loop stops: {reason}")
            return 0
        hypothesis = next_hypothesis(hypotheses, logged_keys(rows))
        if hypothesis is None:
            print("loop stops: no more hypotheses")
            return 0
        row = run_one(args, baseline, hypothesis, work, rows, deadline)
        rows.append(row)
        experiments += 1
        print(f"{row['key']}: {row['decision']}: {row['reason']}", flush=True)
        if row["decision"] == "keep":
            print(f"kept branch for review: {row['branch']}", flush=True)


def cmd_restore(args: argparse.Namespace) -> int:
    """Apply a worker_archive to --into, which must be at its baseline commit."""
    with tarfile.open(args.archive, "r") as tar:
        handle = tar.extractfile(tar.getmember(WORKER_ARCHIVE_MANIFEST))
        manifest = json.loads(handle.read().decode("utf-8")) if handle else {}
    want = str(manifest.get("baseline") or "")
    head = git_ok(args.into, "rev-parse", "HEAD")
    if not looks_like_commit_id(want) or head != want:
        raise LoopError(2, f"{args.into} is at {head}, the archive needs {want or 'a baseline'}")
    if git_ok(args.into, "status", "--porcelain", "--untracked-files=no"):
        raise LoopError(2, f"{args.into} has tracked changes; restore needs a clean baseline")
    manifest = restore_worker_archive(args.archive, args.into)
    for entry in manifest.get("skipped", []):
        print(f"skipped {entry.get('path')}: {entry.get('reason')}", file=sys.stderr)
    print(f"restored {args.archive} into {args.into}")
    return 0


def cmd_status(args: argparse.Namespace) -> int:
    print(format_status(read_log_rows(args.log)), end="")
    return 0


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Cost experiment loop.")
    sub = parser.add_subparsers(dest="command", required=True)

    run = sub.add_parser("run", help="Run experiments until the budget stops the loop.")
    run.add_argument("--hypotheses", type=Path, required=True)
    run.add_argument("--baseline", type=Path, required=True)
    run.add_argument("--log", type=Path, required=True)
    run.add_argument("--slot", type=Path, required=True)
    run.add_argument("--work", type=Path, default=None)
    run.add_argument("--worker-template", required=True)
    run.add_argument("--branch-prefix", default=BRANCH_PREFIX)
    run.add_argument("--worker-timeout", type=int, default=DEFAULT_WORKER_TIMEOUT)
    run.add_argument("--build-timeout", type=int, default=DEFAULT_BUILD_TIMEOUT)
    run.add_argument("--measure-timeout", type=int, default=DEFAULT_MEASURE_TIMEOUT)
    run.add_argument("--guard-timeout", type=int, default=DEFAULT_GUARD_TIMEOUT)
    run.add_argument("--total-time", type=int, default=DEFAULT_TOTAL_SECONDS)
    run.add_argument("--max-experiments", type=int, default=DEFAULT_MAX_EXPERIMENTS)
    run.add_argument("--max-streak", type=int, default=DEFAULT_MAX_STREAK)
    run.set_defaults(func=cmd_run)

    judge = sub.add_parser("judge", help="Judge one existing slot commit without a worker.")
    judge.add_argument("--baseline", type=Path, required=True)
    judge.add_argument("--slot", type=Path, required=True)
    judge.add_argument("--key", required=True)
    judge.add_argument("--log", type=Path, required=True)
    judge.add_argument("--work", type=Path, default=None)
    judge.add_argument("--title", default="")
    judge.add_argument("--languages", default="")
    judge.add_argument("--build-timeout", type=int, default=DEFAULT_BUILD_TIMEOUT)
    judge.add_argument("--measure-timeout", type=int, default=DEFAULT_MEASURE_TIMEOUT)
    judge.add_argument("--guard-timeout", type=int, default=DEFAULT_GUARD_TIMEOUT)
    judge.set_defaults(func=cmd_judge)

    status = sub.add_parser("status", help="Summarize the experiment log.")
    status.add_argument("--log", type=Path, required=True)
    status.set_defaults(func=cmd_status)
    restore = sub.add_parser(
        "restore", help="Apply a saved worker change to a checkout of its baseline."
    )
    restore.add_argument("--archive", type=Path, required=True)
    restore.add_argument("--into", type=Path, required=True)
    restore.set_defaults(func=cmd_restore)
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    try:
        return args.func(args)
    except LoopError as exc:
        print(f"loop: {exc}", file=sys.stderr)
        return exc.code


if __name__ == "__main__":
    sys.exit(main())
