#!/usr/bin/env python3
"""Run a command in a private session with descendant RSS and wall limits."""

from __future__ import annotations

import argparse
import ctypes
import ctypes.util
import json
import os
import platform
import signal
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable


EXIT_COMMAND = 1
EXIT_TIMEOUT = 124
EXIT_RSS = 125
EXIT_INTERNAL = 126
POLL_SECONDS = 0.02
TERM_GRACE_SECONDS = 1.0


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
        ("flags", ctypes.c_uint32),
        ("status", ctypes.c_uint32),
        ("xstatus", ctypes.c_uint32),
        ("pid", ctypes.c_uint32),
        ("ppid", ctypes.c_uint32),
        ("uid", ctypes.c_uint32),
        ("gid", ctypes.c_uint32),
        ("ruid", ctypes.c_uint32),
        ("rgid", ctypes.c_uint32),
        ("svuid", ctypes.c_uint32),
        ("svgid", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32),
        ("comm", ctypes.c_char * 16),
        ("name", ctypes.c_char * 32),
        ("nfiles", ctypes.c_uint32),
        ("pgid", ctypes.c_uint32),
        ("pjobc", ctypes.c_uint32),
        ("tdev", ctypes.c_uint32),
        ("tpgid", ctypes.c_uint32),
        ("nice", ctypes.c_int32),
        ("start_tvsec", ctypes.c_uint64),
        ("start_tvusec", ctypes.c_uint64),
    ]


class _ProcTaskInfo(ctypes.Structure):
    _fields_ = [
        ("virtual_size", ctypes.c_uint64),
        ("resident_size", ctypes.c_uint64),
        ("total_user", ctypes.c_uint64),
        ("total_system", ctypes.c_uint64),
        ("threads_user", ctypes.c_uint64),
        ("threads_system", ctypes.c_uint64),
        ("policy", ctypes.c_int32),
        ("faults", ctypes.c_int32),
        ("pageins", ctypes.c_int32),
        ("cow_faults", ctypes.c_int32),
        ("messages_sent", ctypes.c_int32),
        ("messages_received", ctypes.c_int32),
        ("syscalls_mach", ctypes.c_int32),
        ("syscalls_unix", ctypes.c_int32),
        ("csw", ctypes.c_int32),
        ("threadnum", ctypes.c_int32),
        ("numrunning", ctypes.c_int32),
        ("priority", ctypes.c_int32),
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
        result = pid_info(pid, 2, 0, ctypes.byref(info), ctypes.sizeof(info))
        if result != ctypes.sizeof(info):
            continue
        bsd = info.bsd
        identity = f"{bsd.start_tvsec}:{bsd.start_tvusec}"
        command = bytes(bsd.name).split(b"\0", 1)[0].decode("utf-8", "replace")
        if not command:
            command = bytes(bsd.comm).split(b"\0", 1)[0].decode("utf-8", "replace")
        processes[pid] = Proc(pid, int(bsd.ppid), int(bsd.pgid), int(info.task.resident_size), identity, command)
    return processes


def read_processes() -> dict[int, Proc]:
    """Return a process snapshot with a pid-reuse identity."""
    if platform.system() == "Darwin":
        return read_processes_libproc()
    result = subprocess.run(
        ["ps", "-axo", "pid=,ppid=,pgid=,rss=,lstart=,command="],
        check=False,
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(f"ps failed with status {result.returncode}: {result.stderr.strip()}")

    processes: dict[int, Proc] = {}
    for line in result.stdout.splitlines():
        fields = line.split(None, 9)
        if len(fields) < 9:
            continue
        try:
            pid, ppid, pgid, rss_kib = (int(fields[i]) for i in range(4))
        except ValueError:
            continue
        identity = " ".join(fields[4:9])
        command = fields[9] if len(fields) == 10 else ""
        processes[pid] = Proc(pid, ppid, pgid, rss_kib * 1024, identity, command)
    return processes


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


def write_evidence(path: Path | None, evidence: dict) -> None:
    if path is None:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, prefix=f".{path.name}.", delete=False
    ) as handle:
        json.dump(evidence, handle, indent=2, sort_keys=True)
        handle.write("\n")
        temporary = Path(handle.name)
    os.replace(temporary, path)


def kill_owned(root_pid: int, pids: set[int], sig: signal.Signals) -> None:
    """Terminate the private group and verified escaped descendants."""
    group_error: PermissionError | None = None
    try:
        os.killpg(root_pid, sig)
    except ProcessLookupError:
        pass
    except PermissionError as exc:
        group_error = exc
    for pid in sorted(pids):
        if pid == os.getpid():
            continue
        try:
            os.kill(pid, sig)
        except ProcessLookupError:
            pass
        except PermissionError as exc:
            raise RuntimeError(f"cannot signal verified descendant {pid}: {exc}") from exc
    if group_error is not None:
        # macOS can report EPERM for a group whose leader has just exited,
        # even though the group has no live members.  Never hide a live group
        # in that case: re-read the process table and fail only if members
        # remain after the verified individual cleanup above.
        if any(proc.pgid == root_pid for proc in read_processes().values()):
            raise RuntimeError(f"cannot signal private process group {root_pid}: {group_error}")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--wall-seconds", type=float, required=True)
    parser.add_argument("--rss-bytes", type=int, required=True)
    parser.add_argument("--evidence", type=Path)
    parser.add_argument("--ledger", type=Path)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    if args.command[:1] == ["--"]:
        args.command = args.command[1:]
    if not args.command:
        parser.error("a command is required after --")
    if args.wall_seconds <= 0 or args.rss_bytes <= 0:
        parser.error("wall and RSS limits must be positive")
    return args


def command_text(command: list[str]) -> str:
    return " ".join(subprocess.list2cmdline([word]) for word in command)


def append_ledger(path: Path | None, command: list[str], args: argparse.Namespace) -> None:
    if path is None:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as handle:
        handle.write(
            json.dumps(
                {
                    "command": command,
                    "command_text": command_text(command),
                    "wall_seconds": args.wall_seconds,
                    "rss_bytes": args.rss_bytes,
                    "recorded_before_launch": True,
                    "recorded_at_ns": time.time_ns(),
                },
                sort_keys=True,
            )
            + "\n"
        )
        handle.flush()
        os.fsync(handle.fileno())


def run(args: argparse.Namespace) -> int:
    command = list(args.command)
    append_ledger(args.ledger, command, args)
    started = time.monotonic()
    try:
        target = subprocess.Popen(command, start_new_session=True)
        root_pid = target.pid
        root_identity: str | None = None
        owned: dict[int, str] = {root_pid: "unknown"}
        escaped: set[int] = set()
        max_rss = 0
        crossing_rss = None
        max_live = 0
        peak_pids: set[int] = set()
        peak_members: list[dict] = []
        outcome = "running"
        status = None

        while True:
            now = time.monotonic()
            snapshot = read_processes()
            root = snapshot.get(root_pid)
            if root is not None and root_identity in (None, "unknown"):
                root_identity = root.identity
                owned[root_pid] = root.identity

            current_tree = descendants(snapshot, {root_pid})
            group_members = {
                pid: proc
                for pid, proc in snapshot.items()
                if proc.pgid == root_pid and pid != os.getpid()
            }
            # The private group catches every in-group process.  PPID closure
            # also catches descendants which deliberately change process
            # groups; retained identities catch later re-parenting.
            owned.update({pid: proc.identity for pid, proc in group_members.items()})
            owned.update({pid: snapshot[pid].identity for pid in current_tree if pid in snapshot})
            known_live = {
                pid: snapshot[pid]
                for pid, identity in owned.items()
                if (proc := snapshot.get(pid)) is not None and proc.identity == identity
            }
            tree_or_group = set(current_tree) | set(group_members) | {root_pid}
            escaped.update(pid for pid in known_live if pid not in tree_or_group)
            total_rss = sum(proc.rss_bytes for proc in known_live.values())
            max_rss = max(max_rss, total_rss)
            if len(known_live) >= max_live:
                max_live = len(known_live)
                peak_pids.update(known_live)
                peak_members = [
                    {"pid": proc.pid, "rss_bytes": proc.rss_bytes, "command": proc.command}
                    for proc in sorted(known_live.values(), key=lambda item: item.pid)
                ]

            breach = None
            if total_rss > args.rss_bytes:
                breach = "rss_breach"
                crossing_rss = total_rss
                outcome = breach
                status = EXIT_RSS
            elif now - started > args.wall_seconds:
                breach = "timeout"
                outcome = breach
                status = EXIT_TIMEOUT

            if breach is not None:
                kill_owned(root_pid, set(escaped), signal.SIGTERM)
                deadline = time.monotonic() + TERM_GRACE_SECONDS
                while time.monotonic() < deadline:
                    latest = read_processes()
                    live = {
                        pid
                        for pid, identity in owned.items()
                        if (proc := latest.get(pid)) is not None and proc.identity == identity
                    }
                    if not live:
                        break
                    time.sleep(POLL_SECONDS)
                kill_owned(root_pid, set(escaped), signal.SIGKILL)
                latest = read_processes()
                survivors = {
                    pid
                    for pid, identity in owned.items()
                    if (proc := latest.get(pid)) is not None and proc.identity == identity
                }
                if survivors:
                    raise RuntimeError(f"owned descendants survived cleanup: {sorted(survivors)}")
                break

            root_done = target.poll() is not None
            if root_done and not known_live:
                raw_status = target.returncode
                status = 0 if raw_status == 0 else EXIT_COMMAND
                outcome = "success" if raw_status == 0 else "command_failure"
                break
            time.sleep(POLL_SECONDS)

        evidence = {
            "command": command,
            "command_text": command_text(command),
            "wall_seconds": args.wall_seconds,
            "rss_bytes": args.rss_bytes,
            "elapsed_seconds": time.monotonic() - started,
            "max_rss_bytes": max_rss,
            "crossing_rss_bytes": crossing_rss,
            "max_live_processes": max_live,
            "peak_pids": sorted(peak_pids),
            "peak_members": peak_members,
            "escaped_pids": sorted(escaped),
            "root_pid": root_pid,
            "outcome": outcome,
            "status": status,
        }
        write_evidence(args.evidence, evidence)
        return int(status)
    except FileNotFoundError as exc:
        write_evidence(args.evidence, {
            "command": command,
            "command_text": command_text(command),
            "wall_seconds": args.wall_seconds,
            "rss_bytes": args.rss_bytes,
            "elapsed_seconds": time.monotonic() - started,
            "outcome": "wrapper_internal_failure",
            "status": EXIT_INTERNAL,
            "error": str(exc),
        })
        return EXIT_INTERNAL
    except Exception as exc:  # noqa: BLE001 - wrapper must report its own failure
        write_evidence(args.evidence, {
            "command": command,
            "command_text": command_text(command),
            "wall_seconds": args.wall_seconds,
            "rss_bytes": args.rss_bytes,
            "elapsed_seconds": time.monotonic() - started,
            "outcome": "wrapper_internal_failure",
            "status": EXIT_INTERNAL,
            "error": str(exc),
        })
        print(f"run_descendant_rss_timeout: internal failure: {exc}", file=sys.stderr)
        return EXIT_INTERNAL


def main() -> int:
    return run(parse_args())


if __name__ == "__main__":
    raise SystemExit(main())
