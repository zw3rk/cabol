#!/usr/bin/env python3
"""Run a command with wall/RSS limits and identity-safe process cleanup."""

from __future__ import annotations

import argparse
import ctypes
import fcntl
import json
import os
import platform
import shlex
import signal
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable


STATUS_SUCCESS = 0
STATUS_COMMAND_FAILURE = 1
STATUS_TIMEOUT = 124
STATUS_RSS_BREACH = 125
STATUS_WRAPPER_FAILURE = 126
POLL_SECONDS = 0.02
TERM_GRACE_SECONDS = 0.8
FINAL_VERIFY_SECONDS = 0.5


@dataclass(frozen=True)
class Proc:
    pid: int
    ppid: int
    pgid: int
    rss_bytes: int
    identity: str
    command: str


class _ProcBsdInfo(ctypes.Structure):
    _fields_ = [
        ("flags", ctypes.c_uint32), ("status", ctypes.c_uint32),
        ("xstatus", ctypes.c_uint32), ("pid", ctypes.c_uint32),
        ("ppid", ctypes.c_uint32), ("uid", ctypes.c_uint32),
        ("gid", ctypes.c_uint32), ("ruid", ctypes.c_uint32),
        ("rgid", ctypes.c_uint32), ("svuid", ctypes.c_uint32),
        ("svgid", ctypes.c_uint32), ("reserved", ctypes.c_uint32),
        ("comm", ctypes.c_char * 16), ("name", ctypes.c_char * 32),
        ("nfiles", ctypes.c_uint32), ("pgid", ctypes.c_uint32),
        ("pjobc", ctypes.c_uint32), ("tdev", ctypes.c_uint32),
        ("tpgid", ctypes.c_uint32), ("nice", ctypes.c_int32),
        ("start_tvsec", ctypes.c_uint64), ("start_tvusec", ctypes.c_uint64),
    ]


class _ProcTaskInfo(ctypes.Structure):
    _fields_ = [
        ("virtual_size", ctypes.c_uint64), ("resident_size", ctypes.c_uint64),
        ("total_user", ctypes.c_uint64), ("total_system", ctypes.c_uint64),
        ("threads_user", ctypes.c_uint64), ("threads_system", ctypes.c_uint64),
        ("policy", ctypes.c_int32), ("faults", ctypes.c_int32),
        ("pageins", ctypes.c_int32), ("cow_faults", ctypes.c_int32),
        ("messages_sent", ctypes.c_int32), ("messages_received", ctypes.c_int32),
        ("syscalls_mach", ctypes.c_int32), ("syscalls_unix", ctypes.c_int32),
        ("csw", ctypes.c_int32), ("threadnum", ctypes.c_int32),
        ("numrunning", ctypes.c_int32), ("priority", ctypes.c_int32),
    ]


class _ProcTaskAllInfo(ctypes.Structure):
    _fields_ = [("bsd", _ProcBsdInfo), ("task", _ProcTaskInfo)]


def read_processes_libproc() -> dict[int, Proc]:
    lib = ctypes.CDLL(None)
    listallpids = lib.proc_listallpids
    listallpids.argtypes = [ctypes.c_void_p, ctypes.c_int]
    listallpids.restype = ctypes.c_int
    pid_count = listallpids(None, 0)
    if pid_count <= 0:
        raise RuntimeError(f"proc_listallpids returned {pid_count}")
    pids = (ctypes.c_int * pid_count)()
    returned = listallpids(pids, ctypes.sizeof(pids))
    if returned <= 0:
        raise RuntimeError(f"proc_listallpids failed with {returned}")
    pid_info = lib.proc_pidinfo
    pid_info.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_int]
    pid_info.restype = ctypes.c_int
    processes: dict[int, Proc] = {}
    for raw_pid in pids[: min(returned, pid_count)]:
        pid = int(raw_pid)
        if pid <= 0:
            continue
        info = _ProcTaskAllInfo()
        if pid_info(pid, 2, 0, ctypes.byref(info), ctypes.sizeof(info)) != ctypes.sizeof(info):
            continue
        bsd = info.bsd
        identity = f"{bsd.start_tvsec}:{bsd.start_tvusec}"
        command = bytes(bsd.name).split(b"\0", 1)[0].decode("utf-8", "replace")
        if not command:
            command = bytes(bsd.comm).split(b"\0", 1)[0].decode("utf-8", "replace")
        processes[pid] = Proc(
            pid, int(bsd.ppid), int(bsd.pgid), int(info.task.resident_size), identity, command
        )
    return processes


def read_processes_procfs() -> dict[int, Proc]:
    page_size = os.sysconf("SC_PAGE_SIZE")
    boot_id = ""
    try:
        boot_id = Path("/proc/sys/kernel/random/boot_id").read_text(encoding="ascii").strip()
    except OSError:
        pass
    processes: dict[int, Proc] = {}
    for entry in Path("/proc").iterdir():
        if not entry.name.isdigit():
            continue
        try:
            fields = (entry / "stat").read_text(encoding="ascii").rsplit(")", 1)[1].split()
            pid = int(entry.name)
            state, ppid, pgid = fields[0], int(fields[1]), int(fields[2])
            rss_pages = int(fields[21])
            command = (entry / "comm").read_text(encoding="utf-8").strip()
            identity = f"{boot_id}:{fields[19]}"
            processes[pid] = Proc(pid, ppid, pgid, rss_pages * page_size, identity, command)
            if state == "Z":
                processes[pid] = Proc(pid, ppid, pgid, 0, identity, command)
        except (OSError, ValueError, IndexError):
            continue
    if not processes:
        raise RuntimeError("/proc contained no readable processes")
    return processes


def read_processes() -> dict[int, Proc]:
    """Return a process snapshot whose identity changes on PID reuse."""
    if platform.system() == "Darwin":
        return read_processes_libproc()
    return read_processes_procfs()


def descendants(snapshot: dict[int, Proc], roots: Iterable[int]) -> set[int]:
    children: dict[int, list[int]] = {}
    for proc in snapshot.values():
        children.setdefault(proc.ppid, []).append(proc.pid)
    found: set[int] = set()
    pending = list(roots)
    while pending:
        parent = pending.pop()
        for child in children.get(parent, []):
            if child not in found:
                found.add(child)
                pending.append(child)
    return found


def tracked_live_processes(snapshot: dict[int, Proc], owned: dict[int, str]) -> dict[int, Proc]:
    return {
        pid: proc
        for pid, identity in owned.items()
        if (proc := snapshot.get(pid)) is not None and proc.identity == identity
    }


def classify_processes(
    snapshot: dict[int, Proc], owned: dict[int, str], root_pgid: int
) -> tuple[set[int], set[int], set[int], set[int]]:
    live = tracked_live_processes(snapshot, owned)
    in_group = {pid for pid, proc in live.items() if proc.pgid == root_pgid}
    root_candidates = {pid for pid, proc in live.items() if proc.pgid == root_pgid}
    current_descendants = descendants(snapshot, root_candidates)
    current_descendants &= set(live)
    escaped = {pid for pid, proc in live.items() if proc.pgid != root_pgid}
    return in_group, current_descendants, set(live), escaped


def command_text(command: list[str]) -> str:
    return shlex.join(command)


def atomic_write_json(path: Path, value: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    temporary = Path(temporary_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(value, handle, indent=2, sort_keys=True)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if temporary.exists():
            temporary.unlink()


def append_ledger(path: Path, command: list[str], args: argparse.Namespace) -> None:
    record = {
        "command": command,
        "command_text": command_text(command),
        "recorded_before_launch": True,
        "recorded_at_ns": time.time_ns(),
        "rss_bytes": args.rss_bytes,
        "wall_seconds": args.wall_seconds,
    }
    payload = (json.dumps(record, sort_keys=True) + "\n").encode("utf-8")
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("ab") as handle:
        fcntl.flock(handle.fileno(), fcntl.LOCK_EX)
        try:
            written = handle.write(payload)
            if written != len(payload):
                raise OSError(f"short ledger write: {written}/{len(payload)}")
            handle.flush()
            os.fsync(handle.fileno())
        finally:
            fcntl.flock(handle.fileno(), fcntl.LOCK_UN)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--wall-seconds", type=float, required=True)
    parser.add_argument("--rss-bytes", type=int, required=True)
    parser.add_argument("--evidence", type=Path, required=True)
    parser.add_argument("--ledger", type=Path, required=True)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    if args.command[:1] == ["--"]:
        args.command = args.command[1:]
    if not args.command:
        parser.error("a command is required after --")
    if args.wall_seconds <= 0 or args.rss_bytes <= 0:
        parser.error("wall and RSS limits must be positive")
    return args


def observe(
    snapshot: dict[int, Proc],
    root_pid: int,
    root_pgid: int,
    owned: dict[int, str],
    observed: dict[int, dict],
    reused_pids: set[int],
) -> tuple[set[int], set[int], set[int], set[int]]:
    current_descendants = descendants(snapshot, {root_pid})
    candidates = current_descendants | {
        pid for pid, proc in snapshot.items() if proc.pgid == root_pgid
    }
    candidates.add(root_pid)
    for pid in sorted(candidates):
        proc = snapshot.get(pid)
        if proc is None:
            continue
        if pid in owned and owned[pid] not in {"", proc.identity}:
            reused_pids.add(pid)
            continue
        if pid not in owned or owned[pid] == "":
            owned[pid] = proc.identity
        record = observed.setdefault(
            pid,
            {"pid": pid, "identity": proc.identity, "pgids": set(), "ppids": set(), "commands": set(), "peak_rss_bytes": 0},
        )
        if record["identity"] != proc.identity:
            reused_pids.add(pid)
            continue
        record["pgids"].add(proc.pgid)
        record["ppids"].add(proc.ppid)
        record["commands"].add(proc.command)
        record["peak_rss_bytes"] = max(record["peak_rss_bytes"], proc.rss_bytes)
    return classify_processes(snapshot, owned, root_pgid)


def serialise_observed(observed: dict[int, dict]) -> tuple[list[dict], list[dict]]:
    processes = []
    pgids = []
    for pid in sorted(observed):
        record = observed[pid]
        processes.append({
            "command": sorted(record["commands"]),
            "identity": record["identity"],
            "peak_rss_bytes": record["peak_rss_bytes"],
            "pid": pid,
            "pgids": sorted(record["pgids"]),
            "ppids": sorted(record["ppids"]),
        })
        pgids.extend({"identity": record["identity"], "pgid": pgid, "pid": pid} for pgid in record["pgids"])
    return processes, sorted(pgids, key=lambda item: (item["pid"], item["pgid"]))


def verified_targets(snapshot: dict[int, Proc], owned: dict[int, str], root_pgid: int) -> tuple[set[int], set[int]]:
    live = tracked_live_processes(snapshot, owned)
    group = {pid for pid, proc in live.items() if proc.pgid == root_pgid}
    escapees = {pid for pid, proc in live.items() if proc.pgid != root_pgid}
    return group, escapees


def signal_verified(
    snapshot: dict[int, Proc], owned: dict[int, str], root_pgid: int, sig: signal.Signals, actions: list[str]
) -> None:
    group, escapees = verified_targets(snapshot, owned, root_pgid)
    actual_group = {pid for pid, proc in snapshot.items() if proc.pgid == root_pgid}
    if group and actual_group == group:
        try:
            os.killpg(root_pgid, sig)
            actions.append(f"{sig.name.lower()}_private_group:{root_pgid}")
        except ProcessLookupError:
            actions.append(f"{sig.name.lower()}_private_group_gone:{root_pgid}")
    else:
        for pid in sorted(group):
            try:
                os.kill(pid, sig)
                actions.append(f"{sig.name.lower()}_verified_group_pid:{pid}")
            except ProcessLookupError:
                pass
    for pid in sorted(escapees):
        try:
            os.kill(pid, sig)
            actions.append(f"{sig.name.lower()}_verified_escapee:{pid}")
        except ProcessLookupError:
            pass


def cleanup_tree(
    root_pgid: int,
    owned: dict[int, str],
    actions: list[str],
    target: subprocess.Popen,
) -> tuple[list[dict], list[dict], str | None]:
    error: str | None = None
    try:
        snapshot = read_processes()
        signal_verified(snapshot, owned, root_pgid, signal.SIGTERM, actions)
        deadline = time.monotonic() + TERM_GRACE_SECONDS
        while time.monotonic() < deadline:
            latest = read_processes()
            if not tracked_live_processes(latest, owned):
                break
            time.sleep(POLL_SECONDS)
        latest = read_processes()
        if tracked_live_processes(latest, owned):
            signal_verified(latest, owned, root_pgid, signal.SIGKILL, actions)
            actions.append("kill_survivors")
        try:
            target.wait(timeout=0.2)
            actions.append("reaped_root")
        except subprocess.TimeoutExpired:
            actions.append("root_reap_pending")
        deadline = time.monotonic() + FINAL_VERIFY_SECONDS
        while time.monotonic() < deadline:
            latest = read_processes()
            if not tracked_live_processes(latest, owned):
                break
            time.sleep(POLL_SECONDS)
        final = read_processes()
        live = tracked_live_processes(final, owned)
        final_liveness = [
            {"identity": proc.identity, "pgid": proc.pgid, "pid": proc.pid}
            for proc in sorted(live.values(), key=lambda item: item.pid)
        ]
        survivors = list(final_liveness)
        if survivors:
            error = f"verified survivors after cleanup: {[item['pid'] for item in survivors]}"
    except Exception as exc:  # noqa: BLE001 - cleanup must report, never hide, its own failure
        error = f"cleanup failure: {exc}"
        final_liveness = []
        survivors = []
        # The private session is the last-resort containment boundary when
        # the monitor itself is unavailable.  Escapees are signalled only
        # after a fresh identity-checked snapshot becomes available.
        try:
            os.killpg(root_pgid, signal.SIGKILL)
            actions.append(f"fallback_kill_private_group:{root_pgid}")
        except ProcessLookupError:
            pass
        except OSError as fallback_exc:
            error += f"; fallback group kill failure: {fallback_exc}"
        try:
            target.wait(timeout=0.2)
            actions.append("fallback_reaped_root")
        except subprocess.TimeoutExpired:
            error += "; fallback root reap timed out"
        try:
            latest = read_processes()
            signal_verified(latest, owned, root_pgid, signal.SIGKILL, actions)
            final = read_processes()
            live = tracked_live_processes(final, owned)
            final_liveness = [
                {"identity": proc.identity, "pgid": proc.pgid, "pid": proc.pid}
                for proc in sorted(live.values(), key=lambda item: item.pid)
            ]
            survivors = list(final_liveness)
        except Exception as fallback_exc:
            error += f"; fallback verification failure: {fallback_exc}"
    return final_liveness, survivors, error


def base_evidence(args: argparse.Namespace, started: float) -> dict:
    return {
        "command": list(args.command),
        "command_text": command_text(list(args.command)),
        "wall_seconds": args.wall_seconds,
        "rss_bytes": args.rss_bytes,
        "elapsed_seconds": time.monotonic() - started,
        "peak_rss_bytes": 0,
        "crossing_rss_bytes": None,
        "peak_process_count": 0,
        "peak_members": [],
        "root_pid": None,
        "root_identity": None,
        "root_pgid": None,
        "observed_processes": [],
        "observed_pgids": [],
        "current_in_group_pids": [],
        "current_descendant_pids": [],
        "tracked_live_pids": [],
        "escaped_pids": [],
        "reused_pids": [],
        "cleanup_actions": [],
        "final_liveness": [],
        "survivors": [],
        "raw_child_status": None,
        "ledger_recorded": False,
        "outcome": "ledger_failure",
        "wrapper_status": "wrapper_failure",
        "status": STATUS_WRAPPER_FAILURE,
        "error": None,
        "cleanup_error": None,
        "final_liveness_error": None,
    }


def run(args: argparse.Namespace) -> int:
    started = time.monotonic()
    evidence = base_evidence(args, started)
    command = list(args.command)
    owned: dict[int, str] = {}
    observed: dict[int, dict] = {}
    reused_pids: set[int] = set()
    escaped_seen: set[int] = set()
    target: subprocess.Popen | None = None
    root_pid: int | None = None
    root_pgid: int | None = None
    needs_cleanup = False
    try:
        try:
            append_ledger(args.ledger, command, args)
            evidence["ledger_recorded"] = True
        except Exception as exc:  # ledger failure is a pre-launch refusal
            evidence["wrapper_status"] = "ledger_failure"
            evidence["error"] = f"ledger failure: {exc}"
            evidence["elapsed_seconds"] = time.monotonic() - started
            atomic_write_json(args.evidence, evidence)
            return STATUS_WRAPPER_FAILURE

        try:
            target = subprocess.Popen(command, start_new_session=True)
        except Exception as exc:
            evidence["outcome"] = "pre_launch_failure"
            evidence["wrapper_status"] = "pre_launch_failure"
            evidence["error"] = str(exc)
            evidence["elapsed_seconds"] = time.monotonic() - started
            atomic_write_json(args.evidence, evidence)
            return STATUS_WRAPPER_FAILURE

        root_pid = target.pid
        root_pgid = root_pid
        owned[root_pid] = ""
        inject = os.environ.get("RUN_DESCENDANT_RSS_TIMEOUT_INJECT")
        injected = False
        tree_observed_at: float | None = None
        outcome = "running"
        while True:
            snapshot = read_processes()
            in_group, current_descendants, tracked_live, escaped = observe(
                snapshot, root_pid, root_pgid, owned, observed, reused_pids
            )
            escaped_seen.update(escaped)
            total_rss = sum(proc.rss_bytes for proc in (snapshot[pid] for pid in tracked_live if pid in snapshot))
            evidence["peak_rss_bytes"] = max(evidence["peak_rss_bytes"], total_rss)
            evidence["peak_process_count"] = max(evidence["peak_process_count"], len(tracked_live))
            if len(tracked_live) >= evidence["peak_process_count"]:
                evidence["peak_members"] = [
                    {"identity": snapshot[pid].identity, "pid": pid, "rss_bytes": snapshot[pid].rss_bytes}
                    for pid in sorted(tracked_live) if pid in snapshot
                ]
            if len(tracked_live) >= 3 and tree_observed_at is None:
                tree_observed_at = time.monotonic()
            if (
                inject == "after_tree_alive"
                and not injected
                and tree_observed_at is not None
                and time.monotonic() - tree_observed_at >= 0.3
            ):
                injected = True
                evidence["cleanup_actions"].append("injected_monitor_failure")
                raise RuntimeError("injected post-launch monitor failure after tree observation")
            if total_rss > args.rss_bytes:
                evidence["crossing_rss_bytes"] = total_rss
                outcome = "rss_breach"
                needs_cleanup = True
                break
            if time.monotonic() - started > args.wall_seconds:
                outcome = "timeout"
                needs_cleanup = True
                break
            if target.poll() is not None and not tracked_live:
                target.wait()
                evidence["raw_child_status"] = target.returncode
                outcome = "success" if target.returncode == 0 else "command_failure"
                break
            time.sleep(POLL_SECONDS)
        evidence["outcome"] = outcome
        evidence["wrapper_status"] = outcome
        evidence["status"] = {
            "success": STATUS_SUCCESS,
            "command_failure": STATUS_COMMAND_FAILURE,
            "timeout": STATUS_TIMEOUT,
            "rss_breach": STATUS_RSS_BREACH,
        }[outcome]
    except Exception as exc:  # every post-launch exception is a supervision failure
        evidence["outcome"] = "wrapper_supervision_failure"
        evidence["wrapper_status"] = "wrapper_supervision_failure"
        evidence["status"] = STATUS_WRAPPER_FAILURE
        evidence["error"] = str(exc)
        needs_cleanup = target is not None
    finally:
        if target is not None and root_pgid is not None:
            if needs_cleanup or evidence["outcome"] == "wrapper_supervision_failure":
                final_liveness, survivors, cleanup_error = cleanup_tree(
                    root_pgid, owned, evidence["cleanup_actions"], target
                )
                evidence["final_liveness"] = final_liveness
                evidence["survivors"] = survivors
                if cleanup_error:
                    evidence["cleanup_error"] = cleanup_error
                    evidence["outcome"] = "wrapper_supervision_failure"
                    evidence["wrapper_status"] = "wrapper_supervision_failure"
                    evidence["status"] = STATUS_WRAPPER_FAILURE
            else:
                evidence["cleanup_actions"] = ["not_required"]
                try:
                    target.wait(timeout=0.2)
                except subprocess.TimeoutExpired:
                    evidence["outcome"] = "wrapper_supervision_failure"
                    evidence["wrapper_status"] = "wrapper_supervision_failure"
                    evidence["status"] = STATUS_WRAPPER_FAILURE
        evidence["root_pid"] = root_pid
        evidence["root_pgid"] = root_pgid
        evidence["root_identity"] = owned.get(root_pid) if root_pid is not None else None
        evidence["escaped_pids"] = sorted(escaped_seen)
        evidence["reused_pids"] = sorted(reused_pids)
        processes, pgids = serialise_observed(observed)
        evidence["observed_processes"] = processes
        evidence["observed_pgids"] = pgids
        if root_pid is not None and root_pgid is not None:
            try:
                snapshot = read_processes()
                in_group, current_descendants, tracked_live, escaped = classify_processes(
                    snapshot, owned, root_pgid
                )
                evidence["current_in_group_pids"] = sorted(in_group)
                evidence["current_descendant_pids"] = sorted(current_descendants)
                evidence["tracked_live_pids"] = sorted(tracked_live)
                escaped_seen.update(escaped)
                evidence["escaped_pids"] = sorted(escaped_seen)
            except Exception as exc:
                evidence["final_liveness_error"] = str(exc)
    try:
        evidence["elapsed_seconds"] = time.monotonic() - started
        atomic_write_json(args.evidence, evidence)
    except Exception as exc:
        print(f"run_descendant_rss_timeout: evidence failure: {exc}", file=sys.stderr)
        return STATUS_WRAPPER_FAILURE
    status = int(evidence["status"])
    if status == STATUS_WRAPPER_FAILURE and evidence.get("error"):
        print(f"run_descendant_rss_timeout: internal failure: {evidence['error']}", file=sys.stderr)
    return status


def main() -> int:
    return run(parse_args())


if __name__ == "__main__":
    raise SystemExit(main())
