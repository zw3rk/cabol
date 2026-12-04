#!/usr/bin/env python3
"""Run and durably record the non-Lean B-T0-R3 recovery toolchain preflight."""

from __future__ import annotations

import json
import os
from pathlib import Path
import subprocess
import tempfile
from datetime import datetime, timezone


ROOT = Path("/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3")
WORKSPACE = ROOT / ".blaster-lake-cache/bank09-t0-r3-test-workspace-frozen"
RECEIPT = ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT-RECEIPT.json"
FIXED_PATH = ":".join([
    "/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin",
    "/etc/profiles/per-user/angerman/bin",
    "/run/current-system/sw/bin",
    "/nix/var/nix/profiles/default/bin",
    "/usr/bin", "/bin", "/usr/sbin", "/sbin",
])
UNSET = ["ELAN_TOOLCHAIN", "LEAN_SYSROOT", "LEAN_PATH", "LAKE_HOME"]
INNER = (
    f"cd {WORKSPACE} && "
    "printf 'elan=%s\\n' \"$(command -v elan)\" && "
    "printf 'lake-proxy=%s\\n' \"$(command -v lake)\" && "
    "printf 'lean-proxy=%s\\n' \"$(command -v lean)\" && "
    "printf 'lake-selected=%s\\n' \"$(elan which lake)\" && "
    "printf 'lean-selected=%s\\n' \"$(elan which lean)\""
)
INNER_ARGV = [
    "/run/current-system/sw/bin/nix", "develop", "--command", "env",
    "-u", "ELAN_TOOLCHAIN", "-u", "LEAN_SYSROOT", "-u", "LEAN_PATH",
    "-u", "LAKE_HOME", "sh", "-c", INNER,
]
TOP_LEVEL_ARGV = [
    "/etc/profiles/per-user/angerman/bin/timeout", "120", "/usr/bin/python3",
    str(ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py"),
]
EXPECTED_STDOUT = "\n".join([
    "elan=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/elan",
    "lake-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lake",
    "lean-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lean",
    "lake-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lake",
    "lean-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lean",
    "",
])
RECEIPT_KEYS = {
    "endUtc", "environment", "exit", "innerArgv", "invokedLean",
    "observedParentCommand", "oracleMatch", "schema", "startUtc", "stderr",
    "stdout", "topLevelArgv",
}


def atomic_json(path: Path, value: dict[str, object]) -> None:
    if path.exists():
        raise RuntimeError("preflight receipt already exists")
    fd, raw_tmp = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    tmp = Path(raw_tmp)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(value, handle, sort_keys=True, separators=(",", ":"))
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.link(tmp, path)
        dir_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(dir_fd)
        finally:
            os.close(dir_fd)
    finally:
        try:
            tmp.unlink()
        except FileNotFoundError:
            pass


def main() -> int:
    if not os.path.samefile(Path(__file__), ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py"):
        raise RuntimeError("copied preflight script")
    parent_command = subprocess.run(
        ["/bin/ps", "-ww", "-p", str(os.getppid()), "-o", "command="],
        check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    ).stdout.strip()
    if parent_command != " ".join(TOP_LEVEL_ARGV):
        raise RuntimeError(f"preflight outer argv deviation: {parent_command}")
    env = {
        "HOME": "/Users/angerman",
        "LOGNAME": "angerman",
        "PATH": FIXED_PATH,
        "TMPDIR": "/tmp",
        "USER": "angerman",
    }
    start = datetime.now(timezone.utc).isoformat()
    result = subprocess.run(
        INNER_ARGV, cwd=ROOT, env=env, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=110,
        check=False,
    )
    end = datetime.now(timezone.utc).isoformat()
    passed = result.returncode == 0 and result.stdout == EXPECTED_STDOUT and result.stderr == ""
    receipt = {
        "endUtc": end,
        "environment": {**env, **{name: "unset" for name in UNSET}},
        "exit": result.returncode,
        "innerArgv": INNER_ARGV,
        "invokedLean": False,
        "observedParentCommand": parent_command,
        "oracleMatch": passed,
        "schema": "cabol-bank09-t0-r3-recovery-preflight-v1",
        "startUtc": start,
        "stderr": result.stderr,
        "stdout": result.stdout,
        "topLevelArgv": TOP_LEVEL_ARGV,
    }
    atomic_json(RECEIPT, receipt)
    if not passed:
        print("CABOL_PREFIX_RECOVERY_PREFLIGHT_FAILED", flush=True)
        return 2
    print("CABOL_PREFIX_RECOVERY_PREFLIGHT_PASS", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
