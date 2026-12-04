#!/usr/bin/env python3
"""Small process-tree fixture used only by the resource-wrapper self-test."""

from __future__ import annotations

import argparse
import ctypes
import json
import os
import pathlib
import subprocess
import sys
import time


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


def identity(pid: int) -> str:
    if sys.platform == "darwin":
        lib = ctypes.CDLL(None)
        proc_pidinfo = lib.proc_pidinfo
        proc_pidinfo.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_int]
        proc_pidinfo.restype = ctypes.c_int
        info = _ProcTaskAllInfo()
        if proc_pidinfo(pid, 2, 0, ctypes.byref(info), ctypes.sizeof(info)) != ctypes.sizeof(info):
            return ""
        return f"{info.bsd.start_tvsec}:{info.bsd.start_tvusec}"
    stat = pathlib.Path(f"/proc/{pid}/stat").read_text(encoding="ascii")
    after_comm = stat.rsplit(")", 1)[1].split()
    return after_comm[19]


def event(path: pathlib.Path, role: str) -> None:
    record = {
        "identity": identity(os.getpid()),
        "pgid": os.getpgid(0),
        "pid": os.getpid(),
        "ppid": os.getppid(),
        "role": role,
    }
    with path.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(record, sort_keys=True) + "\n")
        handle.flush()
        os.fsync(handle.fileno())


def child_command(
    path: pathlib.Path, role: str, event_path: pathlib.Path, seconds: float, megabytes: int = 0
) -> list[str]:
    return [
        sys.executable,
        str(path),
        "--role",
        role,
        "--event",
        str(event_path),
        "--seconds",
        str(seconds),
        "--megabytes",
        str(megabytes),
    ]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--event", type=pathlib.Path, required=True)
    parser.add_argument("--mode", default="escaped")
    parser.add_argument("--role", default="root")
    parser.add_argument("--seconds", type=float, default=20.0)
    parser.add_argument("--megabytes", type=int, default=0)
    args = parser.parse_args()

    if args.role == "grandchild":
        event(args.event, "escaped-grandchild")
        time.sleep(args.seconds)
        return 0

    if args.role == "escaped-child":
        os.setsid()
        grandchild = subprocess.Popen(
            child_command(pathlib.Path(__file__), "grandchild", args.event, args.seconds),
        )
        event(args.event, "escaped-child")
        deadline = time.monotonic() + 1.0
        while time.monotonic() < deadline:
            try:
                if "escaped-grandchild" in args.event.read_text(encoding="utf-8"):
                    break
            except OSError:
                pass
            time.sleep(0.005)
        grandchild.wait()
        return 0

    if args.role == "worker":
        event(args.event, "worker")
        allocation = bytearray(args.megabytes * 1024 * 1024)
        for index in range(0, len(allocation), 4096):
            allocation[index] = 1
        time.sleep(args.seconds)
        return 0

    event(args.event, "root")
    if args.mode in {"escaped", "inject"}:
        child = subprocess.Popen(
            child_command(pathlib.Path(__file__), "escaped-child", args.event, args.seconds),
        )
        time.sleep(0.15)
        event(args.event, "root-ready")
        time.sleep(args.seconds)
        child.poll()
        return 0

    allocation = bytearray(args.megabytes * 1024 * 1024)
    for index in range(0, len(allocation), 4096):
        allocation[index] = 1

    child = subprocess.Popen(
        child_command(pathlib.Path(__file__), "worker", args.event, args.seconds, args.megabytes),
    )
    event(args.event, "root-ready")
    if args.mode == "failure":
        child.wait()
        return 23
    child.wait()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
