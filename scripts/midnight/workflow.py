#!/usr/bin/env python3
"""Bounded, local orchestration for isolated Muse language-family lanes."""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime as dt
import fcntl
import json
import hashlib
import os
from pathlib import Path
import signal
import subprocess
import sys
import time
import uuid
from typing import Any


MAX_WORKERS = 16
MAX_WALL_SECONDS = 24 * 60 * 60
MAX_LOCK_WAIT_SECONDS = 60 * 60
MAX_MODEL_STEPS = 1000
DEFAULT_CONTROL = Path("build/midnight-muse-workflow")
STATUS_VERSION = 1
CANCEL_REQUESTED = False


class WorkflowError(Exception):
    """A safe-to-report configuration or orchestration error."""


def utc_now() -> str:
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")


def git(root: Path, *args: str, check: bool = True) -> str:
    result = subprocess.run(
        ["git", "-C", str(root), *args],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if check and result.returncode:
        detail = result.stderr.strip().splitlines()
        raise WorkflowError(detail[-1] if detail else "git command failed")
    return result.stdout.strip()


def discover_root(start: Path | None = None) -> Path:
    result = subprocess.run(
        ["git", "-C", str(start or Path.cwd()), "rev-parse", "--show-toplevel"],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode:
        raise WorkflowError("run this command inside a Git checkout")
    return Path(result.stdout.strip()).resolve()


def is_ignored(root: Path, path: Path) -> bool:
    rel = os.path.relpath(path, root)
    result = subprocess.run(
        ["git", "-C", str(root), "check-ignore", "-q", rel], check=False
    )
    return result.returncode == 0


def write_json_atomic(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + f".tmp-{os.getpid()}-{uuid.uuid4().hex}")
    with temporary.open("w", encoding="utf-8") as stream:
        json.dump(value, stream, indent=2, sort_keys=True)
        stream.write("\n")
        stream.flush()
        os.fsync(stream.fileno())
    os.replace(temporary, path)


def default_config_path(root: Path) -> Path:
    return root / DEFAULT_CONTROL / "workflow.json"


def config_path(args: argparse.Namespace) -> Path:
    if args.config:
        return Path(args.config).resolve()
    root = Path(args.root).resolve() if getattr(args, "root", None) else discover_root()
    if args.control_dir:
        directory = Path(args.control_dir)
        if not directory.is_absolute():
            directory = root / directory
        return directory.resolve() / "workflow.json"
    return default_config_path(root)


def init_workflow(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve() if args.root else discover_root()
    if args.config:
        path = Path(args.config).resolve()
    elif args.control_dir:
        directory = Path(args.control_dir)
        if not directory.is_absolute():
            directory = root / directory
        path = directory.resolve() / "workflow.json"
    else:
        path = default_config_path(root)
    if not is_ignored(root, path):
        raise WorkflowError("workflow config must be inside a Git-ignored build directory")
    if path.exists():
        raise WorkflowError(f"refusing to overwrite existing config: {path}")
    control_dir = Path(args.control_dir) if args.control_dir else path.parent
    if not control_dir.is_absolute():
        control_dir = root / control_dir
    control_dir = control_dir.resolve()
    config = {
        "version": 1,
        "root": str(root),
        "base": args.base or git(root, "rev-parse", "HEAD"),
        "control_dir": str(control_dir),
        "lanes": [],
    }
    write_json_atomic(path, config)
    print(f"Created ignored workflow config: {path}")
    print("Add lane records, then run prepare and run explicitly.")
    return 0


def load_config(path: Path) -> dict[str, Any]:
    try:
        config = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise WorkflowError(f"cannot read workflow config: {exc}") from exc
    if not isinstance(config, dict) or config.get("version") != 1:
        raise WorkflowError("workflow config must be a version 1 JSON object")
    root_value = config.get("root")
    control_value = config.get("control_dir")
    lanes = config.get("lanes")
    if not isinstance(root_value, str) or not isinstance(control_value, str):
        raise WorkflowError("workflow config requires string root and control_dir")
    if not isinstance(lanes, list):
        raise WorkflowError("workflow config requires a lanes array")
    root = Path(root_value).resolve()
    control_dir = Path(control_value).resolve()
    try:
        git_root = discover_root(root)
    except WorkflowError as exc:
        raise WorkflowError("configured root is not a Git checkout") from exc
    if root != git_root:
        raise WorkflowError("configured root must be the Git checkout root")
    if not is_ignored(root, control_dir):
        raise WorkflowError("control_dir must be inside a Git-ignored build directory")
    if not is_ignored(root, path):
        raise WorkflowError("workflow config must be inside a Git-ignored build directory")
    config["root"] = str(root)
    config["control_dir"] = str(control_dir)
    config["base"] = str(config.get("base", "HEAD"))
    config["lanes"] = [validate_lane(root, item) for item in lanes]
    ids = [lane["id"] for lane in config["lanes"]]
    if len(ids) != len(set(ids)):
        raise WorkflowError("lane ids must be unique")
    for field in ("branch", "worktree"):
        values = [lane[field] for lane in config["lanes"]]
        if len(values) != len(set(values)):
            raise WorkflowError(f"lane {field} values must be unique")
    return config


def validate_lane(root: Path, item: Any) -> dict[str, Any]:
    fields = ("id", "branch", "worktree", "prompt_file")
    if not isinstance(item, dict) or any(not isinstance(item.get(k), str) for k in fields):
        raise WorkflowError("each lane needs string id, branch, worktree and prompt_file")
    lane = dict(item)
    lane_id = lane["id"]
    if not lane_id or any(ch not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_" for ch in lane_id):
        raise WorkflowError(f"invalid lane id: {lane_id!r}")
    for field in ("seconds", "max_steps"):
        value = lane.get(field)
        if not isinstance(value, int) or isinstance(value, bool) or value <= 0:
            raise WorkflowError(f"lane {lane_id} requires positive integer {field}")
    if lane["seconds"] > MAX_WALL_SECONDS:
        raise WorkflowError(f"lane {lane_id} timeout exceeds {MAX_WALL_SECONDS} seconds")
    if lane["max_steps"] > MAX_MODEL_STEPS:
        raise WorkflowError(f"lane {lane_id} model-step limit exceeds {MAX_MODEL_STEPS}")
    if lane.get("model") is not None and not isinstance(lane["model"], str):
        raise WorkflowError(f"lane {lane_id} model must be a string when provided")
    if lane.get("effort") is not None:
        if not isinstance(lane["effort"], str) or lane["effort"] not in {"none", "minimal", "low", "medium", "high", "xhigh", "max", "ultra"}:
            raise WorkflowError(f"lane {lane_id} has an unsupported reasoning effort")
    lane["worktree"] = str((root / lane["worktree"]).resolve()) if not Path(lane["worktree"]).is_absolute() else str(Path(lane["worktree"]).resolve())
    lane["prompt_file"] = str((root / lane["prompt_file"]).resolve()) if not Path(lane["prompt_file"]).is_absolute() else str(Path(lane["prompt_file"]).resolve())
    return lane


def selected_lanes(config: dict[str, Any], ids: list[str]) -> list[dict[str, Any]]:
    lanes = config["lanes"]
    if not ids:
        return lanes
    by_id = {lane["id"]: lane for lane in lanes}
    missing = [lane_id for lane_id in ids if lane_id not in by_id]
    if missing:
        raise WorkflowError("unknown lane id(s): " + ", ".join(missing))
    return [by_id[lane_id] for lane_id in ids]


def worktree_branch(worktree: Path) -> str | None:
    result = subprocess.run(
        ["git", "-C", str(worktree), "branch", "--show-current"],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return result.stdout.strip() if result.returncode == 0 else None


def validate_lane_checkout(root: Path, lane: dict[str, Any]) -> tuple[str, str]:
    worktree = Path(lane["worktree"]).resolve()
    if worktree == root.resolve():
        raise WorkflowError(f"lane {lane['id']} worktree cannot be the integration checkout")
    top = subprocess.run(
        ["git", "-C", str(worktree), "rev-parse", "--show-toplevel"],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
    )
    common = subprocess.run(
        ["git", "-C", str(worktree), "rev-parse", "--path-format=absolute", "--git-common-dir"],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
    )
    root_common = subprocess.run(
        ["git", "-C", str(root), "rev-parse", "--path-format=absolute", "--git-common-dir"],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
    )
    if top.returncode or Path(top.stdout.strip()).resolve() != worktree:
        raise WorkflowError(f"lane {lane['id']} path is not the root of its own checkout")
    if common.returncode or root_common.returncode or Path(common.stdout.strip()).resolve() != Path(root_common.stdout.strip()).resolve():
        raise WorkflowError(f"lane {lane['id']} is not a worktree of the configured repository")
    branch = worktree_branch(worktree)
    if branch != lane["branch"]:
        raise WorkflowError(f"lane {lane['id']} worktree is missing or on the wrong branch")
    return git(worktree, "rev-parse", "HEAD"), git(worktree, "status", "--porcelain")


def prepare(args: argparse.Namespace) -> int:
    config = load_config(config_path(args))
    root = Path(config["root"])
    base = config["base"]
    lanes = selected_lanes(config, args.lane)
    for lane in lanes:
        path = Path(lane["worktree"])
        branch = lane["branch"]
        if path.exists():
            validate_lane_checkout(root, lane)
            print(f"prepared {lane['id']}: existing worktree on {branch}")
            continue
        branch_exists = subprocess.run(
            ["git", "-C", str(root), "show-ref", "--verify", "--quiet", f"refs/heads/{branch}"],
            check=False,
        ).returncode == 0
        path.parent.mkdir(parents=True, exist_ok=True)
        if branch_exists:
            subprocess.run(["git", "-C", str(root), "worktree", "add", str(path), branch], check=True)
        else:
            subprocess.run(["git", "-C", str(root), "worktree", "add", "-b", branch, str(path), base], check=True)
        validate_lane_checkout(root, lane)
        print(f"prepared {lane['id']}: {path} [{branch}]")
    return 0


def terminal_event_summary(path: Path) -> tuple[list[str], list[str], list[str], list[str]]:
    failures: list[str] = []
    incomplete: list[str] = []
    completed: list[str] = []
    subordinate_failures: list[str] = []
    terminal_failure_names = {
        "run.failed", "session.failed", "turn.failed", "execution.failed",
            "agent.failed", "run.cancelled", "run.canceled", "session.cancelled",
        "session.canceled", "turn.cancelled", "turn.canceled", "run.timeout",
        "run.timed_out", "session.timed_out", "turn.timed_out",
        "run.terminal.failed",
    }
    try:
        stream = path.open("r", encoding="utf-8")
    except OSError:
        return failures, incomplete, completed, subordinate_failures
    with stream:
        for line in stream:
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(event, dict):
                continue
            payload = event.get("payload") if isinstance(event.get("payload"), dict) else {}
            if not payload:
                payload = event.get("data") if isinstance(event.get("data"), dict) else {}
            envelope = event.get("event") if isinstance(event.get("event"), dict) else {}
            raw_type = (
                event.get("payload_type") or event.get("type") or event.get("event")
                or event.get("kind") or payload.get("type", "")
            )
            if isinstance(raw_type, dict):
                raw_type = raw_type.get("type", "")
            event_type = str(raw_type).lower().replace("_", ".")
            if event_type == "task.lifecycle.failed":
                if event_type not in subordinate_failures:
                    subordinate_failures.append(event_type)
                continue
            normalized_type = event_type.replace(".", "_").replace("-", "_")
            terminal = bool(
                any(event.get(key) is True for key in ("terminal", "is_terminal", "final"))
                or any(payload.get(key) is True for key in ("terminal", "is_terminal", "final"))
                or any(envelope.get(key) is True for key in ("terminal", "is_terminal", "final"))
                or normalized_type.startswith(("run_terminal_", "session_terminal_"))
            )
            status = str(
                event.get("status", envelope.get("status", payload.get("status", payload.get("terminal", ""))))
            ).lower().replace("-", "_").replace(" ", "_")
            finish = str(
                event.get("finish_reason", event.get("stop_reason", envelope.get("finish_reason", envelope.get("stop_reason", payload.get("finish_reason", payload.get("stop_reason", ""))))))
            ).lower().replace("-", "_").replace(" ", "_")
            event_body = payload.get("event") if isinstance(payload.get("event"), dict) else {}
            kind = str(event_body.get("kind", payload.get("kind", ""))).lower()
            reason = str(payload.get("reason", event_body.get("reason", ""))).lower().replace("-", "_").replace(" ", "_")
            outcome = status or finish or kind
            max_step_end = (
                "max_step" in normalized_type or "step_limit" in normalized_type
                or "max_model_step" in reason or "step_limit" in reason
                or outcome in {"max_steps", "max_model_steps", "step_limit"}
            )
            failure = not max_step_end and (
                event_type in terminal_failure_names
                or (event_type.startswith(("run.", "session.", "turn.", "agent.")) and event_type.endswith((".failed", ".failure")))
                or (terminal and outcome in {"failed", "failure", "error", "timeout", "timed_out"})
            )
            limited = (
                max_step_end
                or (terminal and outcome in {"incomplete", "cancelled", "canceled"})
            )
            if failure:
                label = event_type or f"terminal.{outcome}"
                if label not in failures:
                    failures.append(label)
            elif limited:
                label = event_type or f"terminal.{outcome}"
                if label not in incomplete:
                    incomplete.append(label)
            elif terminal and (
                outcome in {"completed", "complete", "succeeded", "success"}
                or normalized_type in {"run_terminal_completed", "session_terminal_completed", "run_completed", "session_completed", "run_finished", "session_finished", "assistant_final", "response_completed"}
            ):
                label = event_type or f"terminal.{outcome}"
                if label not in completed:
                    completed.append(label)
    return failures, incomplete, completed, subordinate_failures


def kill_process_group(proc: subprocess.Popen[Any], grace: float = 10.0) -> None:
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except ProcessLookupError:
        proc.wait()
        return
    deadline = time.monotonic() + grace
    group_alive = True
    while time.monotonic() < deadline:
        proc.poll()  # Reap the leader while checking whether descendants remain.
        try:
            os.killpg(proc.pid, 0)
        except ProcessLookupError:
            group_alive = False
            break
        time.sleep(0.1)
    if group_alive:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    proc.wait()


def _run_one_locked(config: dict[str, Any], lane: dict[str, Any], muse_bin: str) -> dict[str, Any]:
    if CANCEL_REQUESTED:
        raise WorkflowError("workflow cancellation stopped this lane before launch")
    root = Path(config["root"])
    worktree = Path(lane["worktree"])
    pre_run_head, pre_run_status = validate_lane_checkout(root, lane)
    prompt = Path(lane["prompt_file"])
    if not prompt.is_file():
        raise WorkflowError(f"lane {lane['id']} prompt file is missing")
    control_dir = Path(config["control_dir"])
    run_id = f"{dt.datetime.now(dt.timezone.utc).strftime('%Y%m%dT%H%M%SZ')}-{uuid.uuid4()}"
    run_dir = control_dir / "runs" / lane["id"] / run_id
    run_dir.mkdir(parents=True, exist_ok=False)
    session_id = str(uuid.uuid4())
    stdout_path = run_dir / "stdout.jsonl"
    stderr_path = run_dir / "stderr.log"
    status_path = run_dir / "status.json"
    started = utc_now()
    start_mono = time.monotonic()
    status: dict[str, Any] = {
        "version": STATUS_VERSION,
        "lane": lane["id"],
        "branch": lane["branch"],
        "worktree": str(worktree),
        "run_id": run_id,
        "session_id": session_id,
        "pre_run_head": pre_run_head,
        "pre_run_dirty": bool(pre_run_status),
        "state": "running",
        "started_at": started,
        "stdout": str(stdout_path),
        "stderr": str(stderr_path),
    }
    write_json_atomic(status_path, status)
    command = [
        muse_bin, "exec", "--workspace", str(root), "--worktree", "existing",
        "--worktree-existing", str(worktree),
    ]
    if lane.get("model"):
        command.extend(["--model", lane["model"]])
    if lane.get("effort"):
        command.extend(["--reasoning-effort", lane["effort"]])
    command.extend([
        "--prompt-file", str(prompt),
        "--trust-workspace", "--approval-mode", "never", "--json",
        "--max-model-steps", str(lane["max_steps"]), "--session-id", session_id,
    ])
    print(f"[{lane['id']}] started session {session_id} (limit {lane['seconds']}s)", flush=True)
    timed_out = False
    canceled = False
    launch_error: str | None = None
    return_code: int | None = None
    proc: subprocess.Popen[Any] | None = None
    try:
        with stdout_path.open("wb") as stdout, stderr_path.open("wb") as stderr:
            if CANCEL_REQUESTED:
                raise WorkflowError("workflow cancellation stopped this lane before launch")
            proc = subprocess.Popen(command, cwd=worktree, stdout=stdout, stderr=stderr, start_new_session=True)
            deadline = time.monotonic() + lane["seconds"]
            while True:
                if CANCEL_REQUESTED:
                    kill_process_group(proc)
                    canceled = True
                    return_code = 130
                    break
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    timed_out = True
                    kill_process_group(proc)
                    return_code = proc.returncode
                    break
                try:
                    return_code = proc.wait(timeout=min(0.5, remaining))
                    kill_process_group(proc)
                    break
                except subprocess.TimeoutExpired:
                    continue
    except OSError as exc:
        launch_error = type(exc).__name__
        return_code = 127
    except BaseException as exc:
        if proc is not None:
            kill_process_group(proc)
        status.update({
            "state": "failed",
            "finished_at": utc_now(),
            "return_code": proc.returncode if proc is not None else None,
            "launch_error": type(exc).__name__,
            "semantic_success": False,
        })
        write_json_atomic(status_path, status)
        raise
    elapsed = round(time.monotonic() - start_mono, 3)
    terminal_failures, incomplete_events, completion_events, subordinate_failures = terminal_event_summary(stdout_path)
    if canceled:
        incomplete_events.append("workflow_cancelled")
    if not completion_events and not terminal_failures and not incomplete_events and not timed_out:
        incomplete_events.append("missing_terminal_success")
    semantic_success = return_code == 0 and not timed_out and not terminal_failures and not incomplete_events and bool(completion_events) and launch_error is None
    status.update({
        "state": (
            "succeeded" if semantic_success else
            "incomplete" if return_code == 0 and incomplete_events and not terminal_failures and not timed_out and launch_error is None else
            "failed"
        ),
        "finished_at": utc_now(),
        "elapsed_seconds": elapsed,
        "return_code": return_code,
        "timed_out": timed_out,
        "terminal_failure_events": terminal_failures,
        "incomplete_events": incomplete_events,
        "terminal_success_events": completion_events,
        "subordinate_failure_events": subordinate_failures,
        "launch_error": launch_error,
        "semantic_success": semantic_success,
    })
    write_json_atomic(status_path, status)
    summary = status["state"]
    if terminal_failures:
        summary += " terminal-event=" + ",".join(terminal_failures)
    elif timed_out:
        summary += " timeout"
    elif launch_error:
        summary += " launch-error=" + launch_error
    elif return_code != 0:
        summary += f" exit={return_code}"
    elif incomplete_events:
        summary += " incomplete=" + ",".join(incomplete_events)
    else:
        summary += f" exit={return_code}"
    print(f"[{lane['id']}] {summary} after {elapsed:.1f}s; logs={run_dir}", flush=True)
    return status


def worktree_lock_path(worktree: Path) -> Path:
    common = subprocess.run(
        ["git", "-C", str(worktree), "rev-parse", "--path-format=absolute", "--git-common-dir"],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
    )
    if common.returncode:
        raise WorkflowError(f"lane worktree is not a git checkout: {worktree}")
    key = hashlib.sha256(str(worktree.resolve()).encode("utf-8")).hexdigest()
    return Path(common.stdout.strip()) / "cabol-muse-lane-locks" / f"{key}.lock"


def run_one(config: dict[str, Any], lane: dict[str, Any], muse_bin: str) -> dict[str, Any]:
    if CANCEL_REQUESTED:
        raise WorkflowError("workflow cancellation stopped this lane before launch")
    worktree = Path(lane["worktree"])
    lock_path = worktree_lock_path(worktree)
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    with lock_path.open("a+b") as lock:
        try:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as exc:
            raise WorkflowError(f"lane {lane['id']} already has a running Muse writer") from exc
        if CANCEL_REQUESTED:
            raise WorkflowError("workflow cancellation stopped this lane before launch")
        return _run_one_locked(config, lane, muse_bin)


def run_lanes(args: argparse.Namespace) -> int:
    config = load_config(config_path(args))
    lanes = selected_lanes(config, args.lane)
    if not lanes:
        raise WorkflowError("workflow has no configured lanes")
    if len({lane["id"] for lane in lanes}) != len(lanes):
        raise WorkflowError("duplicate lane IDs in this run are not allowed")
    if not 1 <= args.workers <= MAX_WORKERS:
        raise WorkflowError(f"workers must be between 1 and {MAX_WORKERS}")
    muse_bin = args.muse_bin or os.environ.get("MUSE_EXECUTABLE", "muse")
    failures = 0
    global CANCEL_REQUESTED
    CANCEL_REQUESTED = False
    previous_handlers = {}
    def request_cancel(_signum: int, _frame: Any) -> None:
        global CANCEL_REQUESTED
        CANCEL_REQUESTED = True
    for signum in (signal.SIGINT, signal.SIGTERM):
        previous_handlers[signum] = signal.signal(signum, request_cancel)
    pool = concurrent.futures.ThreadPoolExecutor(max_workers=args.workers)
    futures = {pool.submit(run_one, config, lane, muse_bin): lane["id"] for lane in lanes}
    try:
        for future in concurrent.futures.as_completed(futures):
            if CANCEL_REQUESTED:
                for pending in futures:
                    if not pending.running():
                        pending.cancel()
            try:
                status = future.result()
                failures += not status["semantic_success"]
            except Exception as exc:  # keep other independent lanes running
                failures += 1
                print(f"[{futures[future]}] failed to start: {type(exc).__name__}: {exc}", file=sys.stderr, flush=True)
    except BaseException:
        CANCEL_REQUESTED = True
        for future in futures:
            if not future.running():
                future.cancel()
        raise
    finally:
        pool.shutdown(wait=True, cancel_futures=True)
        for signum, handler in previous_handlers.items():
            signal.signal(signum, handler)
    return 1 if failures else 0


def latest_status(control_dir: Path, lane_id: str) -> dict[str, Any] | None:
    lane_dir = control_dir / "runs" / lane_id
    if not lane_dir.is_dir():
        return None
    candidates = sorted(lane_dir.glob("*/status.json"), key=lambda p: p.stat().st_mtime_ns, reverse=True)
    if not candidates:
        return None
    try:
        value = json.loads(candidates[0].read_text(encoding="utf-8"))
        return value if isinstance(value, dict) else None
    except (OSError, json.JSONDecodeError):
        return None


def lane_snapshot(root: Path, control_dir: Path, lane: dict[str, Any]) -> dict[str, Any]:
    worktree = Path(lane["worktree"])
    branch = worktree_branch(worktree) if worktree.exists() else None
    if branch:
        dirty = bool(git(worktree, "status", "--porcelain"))
        commit = git(worktree, "rev-parse", "--short", "HEAD")
    else:
        dirty = None
        commit = None
    return {
        "id": lane["id"],
        "expected_branch": lane["branch"],
        "branch": branch,
        "worktree": str(worktree),
        "dirty": dirty,
        "commit": commit,
        "latest_run": latest_status(control_dir, lane["id"]),
    }


def status(args: argparse.Namespace) -> int:
    config = load_config(config_path(args))
    root = Path(config["root"])
    control_dir = Path(config["control_dir"])
    snapshots = [lane_snapshot(root, control_dir, lane) for lane in selected_lanes(config, args.lane)]
    if args.json:
        print(json.dumps(snapshots, indent=2, sort_keys=True))
        return 0
    for item in snapshots:
        latest = item["latest_run"] or {}
        outcome = latest.get("state", "no-run")
        if latest.get("terminal_failure_events"):
            outcome += " terminal-failure"
        elif latest.get("incomplete_events"):
            outcome += " incomplete"
        dirty = "dirty" if item["dirty"] else "clean" if item["dirty"] is not None else "missing"
        branch = item["branch"] or "no-worktree"
        commit = item["commit"] or "-"
        print(f"{item['id']}: {branch} {commit} {dirty} latest={outcome}")
    return 0


def run_bounded_process(command: list[str], cwd: Path, seconds: float, kill_grace: float) -> int:
    proc: subprocess.Popen[Any] | None = None
    cancelled: list[int] = []
    previous_handlers: dict[int, Any] = {}
    def request_cancel(signum: int, _frame: Any) -> None:
        cancelled.append(signum)
    for signum in (signal.SIGINT, signal.SIGTERM):
        previous_handlers[signum] = signal.signal(signum, request_cancel)
    try:
        if cancelled:
            return 128 + cancelled[0]
        proc = subprocess.Popen(command, cwd=cwd, start_new_session=True)
        deadline = time.monotonic() + seconds
        while True:
            if cancelled:
                print("cancellation received; terminating the command process group", file=sys.stderr, flush=True)
                kill_process_group(proc, kill_grace)
                return 128 + cancelled[0]
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                print(f"command exceeded {seconds:g}s; terminating its process group", file=sys.stderr, flush=True)
                kill_process_group(proc, kill_grace)
                return 124
            try:
                result = proc.wait(timeout=min(0.5, remaining))
                kill_process_group(proc, kill_grace)
                return result
            except subprocess.TimeoutExpired:
                continue
    except BaseException:
        if proc is not None:
            kill_process_group(proc, kill_grace)
        raise
    finally:
        for signum, handler in previous_handlers.items():
            signal.signal(signum, handler)


def heavy(args: argparse.Namespace) -> int:
    config = load_config(config_path(args))
    control_dir = Path(config["control_dir"])
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    if not command:
        raise WorkflowError("heavy requires a command after --")
    if args.seconds <= 0 or args.seconds > MAX_WALL_SECONDS:
        raise WorkflowError(f"heavy seconds must be between 0 and {MAX_WALL_SECONDS}")
    if args.wait_seconds < 0 or args.wait_seconds > MAX_LOCK_WAIT_SECONDS:
        raise WorkflowError(f"heavy wait-seconds must be between 0 and {MAX_LOCK_WAIT_SECONDS}")
    if args.kill_grace_seconds < 0 or args.kill_grace_seconds > 5:
        raise WorkflowError("heavy kill-grace-seconds must be between 0 and 5")
    control_dir.mkdir(parents=True, exist_ok=True)
    lock_path = control_dir / "heavy.lock"
    with lock_path.open("a+b") as lock:
        deadline = time.monotonic() + args.wait_seconds
        while True:
            try:
                fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    raise WorkflowError("timed out waiting for the shared heavy-process lock")
                time.sleep(min(0.25, max(0.0, deadline - time.monotonic())))
        print(f"heavy lock acquired; deadline {args.seconds}s: {command[0]}", flush=True)
        return run_bounded_process(command, Path.cwd().resolve(), args.seconds, args.kill_grace_seconds)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command_name", required=True)

    init_parser = subparsers.add_parser("init", help="create an ignored workflow config template")
    init_parser.add_argument("--root")
    init_parser.add_argument("--config")
    init_parser.add_argument("--control-dir")
    init_parser.add_argument("--base")
    init_parser.set_defaults(handler=init_workflow)

    for name, handler in (("prepare", prepare), ("run", run_lanes), ("status", status)):
        command_parser = subparsers.add_parser(name, help=f"{name} configured Muse lanes")
        command_parser.add_argument("--config")
        command_parser.add_argument("--control-dir")
        command_parser.add_argument("--lane", action="append", default=[])
        command_parser.set_defaults(handler=handler)
        if name == "run":
            command_parser.add_argument("--workers", type=int, default=4)
            command_parser.add_argument("--muse-bin", help=argparse.SUPPRESS)
        if name == "status":
            command_parser.add_argument("--json", action="store_true")

    heavy_parser = subparsers.add_parser("heavy", help="run one bounded command under the shared heavy lock")
    heavy_parser.add_argument("--config")
    heavy_parser.add_argument("--control-dir")
    heavy_parser.add_argument("--seconds", type=float, default=1200)
    heavy_parser.add_argument("--wait-seconds", type=float, default=1200)
    heavy_parser.add_argument("--kill-grace-seconds", type=float, default=5)
    heavy_parser.add_argument("command", nargs=argparse.REMAINDER)
    heavy_parser.set_defaults(handler=heavy)
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return int(args.handler(args))
    except subprocess.CalledProcessError as exc:
        print(f"command failed with exit {exc.returncode}: {exc.cmd[0] if isinstance(exc.cmd, list) else 'git'}", file=sys.stderr)
        return exc.returncode or 1
    except WorkflowError as exc:
        print(f"workflow error: {exc}", file=sys.stderr)
        return 2
    except KeyboardInterrupt:
        print("interrupted; child processes are not detached", file=sys.stderr)
        return 130


if __name__ == "__main__":
    raise SystemExit(main())
