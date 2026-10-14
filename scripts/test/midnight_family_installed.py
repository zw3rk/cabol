#!/usr/bin/env python3
"""Read-only installed qualification probe for the five native family CLIs.

Uses only installed binaries under --install-root (a Nix package out-link
holding bin/{cabol,adabasic,pascard,karda,cardalog} or a dune
_build/install/default tree) and the installed runtime under --runtime-root
(the package out directory holding share/cabol/midnight). No compilation
output, no proof server, no network, no private material: each CLI runs only
a read-only identity probe plus `<cli> check <Boolean fixture> --json` with
a PATH-only environment. The identity probe is `<cli> version` for
adabasic/pascard/karda/cardalog and CABOL's actual public `cabol --help`
(CABOL supports neither `version` nor `--version`: `version` exits 1 with
"No input file", `--version` is an unknown option; the help probe is
recorded honestly as help, never as a version). Proof/service flags
(--prove, --profile, --state-dir) are never passed.

Boolean fixtures are the only valid installed-identity slice in this lane. An
optional future-compatible --map-cases input is accepted but never executed
here: even with the exact opt-in flag CABOL_MIDNIGHT_MAP_READS=1, map cases
are only recorded as deferred to Root qualification; without the exact flag
the file is refused before any map work.

Every report row comes from a real subprocess invocation in its own process
group (bounded SIGTERM grace, then SIGKILL of survivors, on timeout; the
group is also reaped when the leader exits early and on outer interruption).
Missing binaries, failed identity probes, or unexpected check behavior are
recorded in the report and yield exit 1; usage errors yield exit 2; nothing
is synthesized to fill a gap. Row and report invocation counts record actual
subprocess runs: an identity-probe failure (version or CABOL help) means
one, not two.
"""
import argparse
import hashlib
import json
import os
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT_FORMAT = "cabol-midnight-family-installed"
REPORT_VERSION = 4

CASES = [
    ("cabol", "test/midnight_product/boolean/boolean_transition.cabol"),
    ("adabasic", "test/midnight_family/fixtures/boolean_transition.abas"),
    ("pascard", "test/midnight_family/fixtures/boolean_transition.pascard"),
    ("karda", "test/midnight_family/fixtures/boolean_transition.karda"),
    ("cardalog", "test/midnight_family/fixtures/boolean_transition.clog"),
]

EXPECTED_TARGET = "MIDNIGHT-ZKIR-V1"
MAP_FLAG = "CABOL_MIDNIGHT_MAP_READS"
MIN_TIMEOUT = 1
MAX_TIMEOUT = 120
TOTAL_BUDGET = 900
TERMINATE_GRACE = 2.0
REAP_TIMEOUT = 10
VERSION_LINE_LIMIT = 120
MAP_CASES_LIMIT = 65536
MAP_CASES_MAX_ENTRIES = 64
RUNTIME_ENTRIES_LIMIT = 128


def clean_env():
    """Minimal subprocess environment: PATH only, no inherited secrets/config."""
    path = os.environ.get("PATH", "/usr/bin:/bin")
    return {"PATH": path}


def group_alive(pid):
    """True while the owned child group still has members; never probes others."""
    try:
        os.killpg(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    except OSError:
        return False


def terminate_group(proc, grace=TERMINATE_GRACE):
    """Bounded TERM-then-KILL of the owned child group only.

    SIGTERM first with a bounded grace so well-behaved children exit cleanly;
    group inspection afterwards catches a TERM-ignoring grandchild surviving
    an early leader exit, and SIGKILL removes those survivors. Never touches
    any group except the one owned by proc.
    """
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except (ProcessLookupError, PermissionError, OSError):
        pass
    else:
        try:
            proc.wait(timeout=grace)
        except subprocess.TimeoutExpired:
            pass
        except OSError:
            pass
    if not group_alive(proc.pid):
        return
    try:
        os.killpg(proc.pid, signal.SIGKILL)
    except (ProcessLookupError, PermissionError, OSError):
        pass
    try:
        proc.wait(timeout=5)
    except (subprocess.TimeoutExpired, OSError):
        pass


def kill_process_group(proc):
    """Legacy alias for terminate_group; kept for driver callers."""
    terminate_group(proc)


_ACTIVE_GROUPS = set()
_ACTIVE_LOCK = threading.Lock()
# Lock-free signal state: the handler below never acquires _ACTIVE_LOCK
# (a non-reentrant lock held by the main thread during register/unregister
# would deadlock a SIGTERM delivered in that window). The main thread
# publishes the current owned pgid here before touching the locked set, so
# the handler always sees the newest child without locking.
_ACTIVE_PGID = None
_SIGTERM_PENDING = False


def _register_group(pgid):
    with _ACTIVE_LOCK:
        _ACTIVE_GROUPS.add(pgid)


def _unregister_group(pgid):
    with _ACTIVE_LOCK:
        _ACTIVE_GROUPS.discard(pgid)


def _sigterm_cleanup_handler(signum, frame):
    """Bounded OS-SIGTERM cleanup without acquiring locks.

    Default SIGTERM disposition terminates this process immediately without
    running run()'s BaseException path (which only sees KeyboardInterrupt
    style delivery), orphaning live owned groups. This handler records
    cancellation in _SIGTERM_PENDING and applies bounded TERM-grace/KILL
    (killpg/poll only, never Popen.wait which can deadlock against
    communicate()'s internal lock) to the lock-free _ACTIVE_PGID snapshot.
    It never acquires _ACTIVE_LOCK, never restores dispositions, never
    re-delivers signals, and never raises: run()'s finally observes the
    pending flag immediately after spawn/registration (closing the
    Popen-to-register orphan window), reaps any new child, restores the
    prior disposition, and lets this process die by signal. No signal mask
    is installed, so spawned children inherit default TERM/INT handling.
    """
    global _SIGTERM_PENDING
    _SIGTERM_PENDING = True
    pgid = _ACTIVE_PGID
    if pgid is None:
        return
    try:
        os.killpg(pgid, signal.SIGTERM)
    except (ProcessLookupError, PermissionError, OSError):
        return
    deadline = time.monotonic() + TERMINATE_GRACE
    while time.monotonic() < deadline:
        if not group_alive(pgid):
            break
        time.sleep(0.05)
    if group_alive(pgid):
        try:
            os.killpg(pgid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError, OSError):
            pass


def _die_by_sigterm():
    """Restore default SIGTERM and terminate this process by signal."""
    try:
        signal.signal(signal.SIGTERM, signal.SIG_DFL)
    except (ValueError, OSError, RuntimeError):
        pass
    try:
        os.kill(os.getpid(), signal.SIGTERM)
    except OSError:
        pass
    time.sleep(0.5)
    try:
        os._exit(128 + signal.SIGTERM)
    except Exception:
        pass
    raise SystemExit(128 + signal.SIGTERM)


def run(argv, timeout):
    """Run argv with a PATH-only env in its own session; clean group on exit.

    Returns (returncode, stdout, stderr). returncode is None on timeout and
    the string "spawn-failed" when the executable cannot start. The owned
    group is terminated on timeout, when the leader exits early leaving
    grandchildren, and on any outer interruption. SIGINT/KeyboardInterrupt
    reaches the BaseException path below, which terminates then re-raises;
    default OS SIGTERM delivery would bypass that path, so run() installs
    _sigterm_cleanup_handler for the call duration (preserved/restored in
    finally). The handler never takes _ACTIVE_LOCK; it records _SIGTERM_PENDING
    and cleans the lock-free _ACTIVE_PGID. Ownership is published to
    _ACTIVE_PGID before the locked set, and pending is checked immediately
    after spawn/registration so a SIGTERM inside Popen or while the register
    lock is held cannot orphan the new child; the outer finally then dies by
    signal. Nothing is raised out of Popen before ownership is established.
    """
    global _ACTIVE_PGID, _SIGTERM_PENDING
    # Per-run state is initialized BEFORE installing the handler: a SIGTERM
    # delivered immediately after installation is recorded by the handler,
    # and resetting afterwards would erase that record. Initializing first
    # means a signal in either window is preserved for the pending check
    # after spawn/registration and the outer finally.
    _SIGTERM_PENDING = False
    _ACTIVE_PGID = None
    old_sigterm = None
    sigterm_installed = False
    if threading.current_thread() is threading.main_thread():
        try:
            old_sigterm = signal.getsignal(signal.SIGTERM)
            signal.signal(signal.SIGTERM, _sigterm_cleanup_handler)
            sigterm_installed = True
        except (ValueError, OSError, RuntimeError):
            old_sigterm = None
            sigterm_installed = False
    proc = None
    registered = False
    try:
        try:
            proc = subprocess.Popen(
                list(map(str, argv)),
                cwd=ROOT,
                env=clean_env(),
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                start_new_session=True,
            )
        except OSError:
            return "spawn-failed", "", "spawn-failed"
        # Publish ownership lock-free first so a concurrent SIGTERM sees the
        # new child even while the register lock below is held; the locked
        # set stays as bookkeeping only and is never read by the handler.
        _ACTIVE_PGID = proc.pid
        _register_group(proc.pid)
        registered = True
        if _SIGTERM_PENDING:
            terminate_group(proc)
            try:
                proc.communicate(timeout=5)
            except Exception:
                pass
        else:
            try:
                try:
                    stdout, stderr = proc.communicate(timeout=timeout)
                except subprocess.TimeoutExpired:
                    terminate_group(proc)
                    try:
                        stdout, stderr = proc.communicate(timeout=REAP_TIMEOUT)
                    except subprocess.TimeoutExpired:
                        terminate_group(proc)
                        stdout, stderr = proc.communicate()
                    if _SIGTERM_PENDING:
                        pass
                    else:
                        return None, stdout or "", "timeout"
                else:
                    if group_alive(proc.pid):
                        terminate_group(proc)
                    if _SIGTERM_PENDING:
                        pass
                    else:
                        return proc.returncode, stdout or "", stderr or ""
            except BaseException:
                terminate_group(proc)
                try:
                    proc.communicate(timeout=5)
                except Exception:
                    pass
                raise
        return proc.returncode if proc.returncode is not None else "", "", ""
    finally:
        if proc is not None and registered:
            try:
                if group_alive(proc.pid):
                    terminate_group(proc)
                try:
                    proc.communicate(timeout=5)
                except Exception:
                    pass
            except Exception:
                pass
            _unregister_group(proc.pid)
        if proc is not None and _ACTIVE_PGID == proc.pid:
            _ACTIVE_PGID = None
        elif proc is None:
            _ACTIVE_PGID = None
        if sigterm_installed:
            try:
                signal.signal(signal.SIGTERM, old_sigterm)
            except (ValueError, OSError, RuntimeError):
                pass
        if _SIGTERM_PENDING and threading.current_thread() is threading.main_thread():
            _die_by_sigterm()


def sha256_file(path):
    """Hex SHA-256 of actual file bytes, streamed; None when unreadable."""
    digest = hashlib.sha256()
    try:
        with open(path, "rb") as handle:
            for chunk in iter(lambda: handle.read(65536), b""):
                digest.update(chunk)
    except OSError:
        return None
    return digest.hexdigest()


def summarize_runtime(runtime_root):
    """Read-only summary of the installed runtime package directory."""
    real = Path(os.path.realpath(runtime_root))
    share = runtime_root / "share/cabol/midnight"
    entries = []
    truncated = False
    if share.is_dir():
        try:
            children = sorted(share.iterdir(), key=lambda item: item.name)
        except OSError:
            children = []
        for child in children:
            if len(entries) >= RUNTIME_ENTRIES_LIMIT:
                truncated = True
                break
            if child.is_symlink():
                entries.append({"name": child.name, "kind": "symlink"})
            elif child.is_file():
                try:
                    size = child.stat().st_size
                except OSError:
                    continue
                entries.append({"name": child.name, "kind": "file",
                                "size": size, "sha256": sha256_file(child)})
            elif child.is_dir():
                entries.append({"name": child.name, "kind": "dir"})
    summary = hashlib.sha256(
        json.dumps(entries, sort_keys=True).encode()).hexdigest()
    return {
        "root": str(runtime_root),
        "realRoot": str(real),
        "inNixStore": str(real).startswith("/nix/store/"),
        "sharePresent": share.is_dir(),
        "nodePresent": (share / "node").exists(),
        "runnerPresent": (share / "runner.mjs").exists(),
        "runtimeBinaryPresent": (runtime_root / "bin/cabol-midnight-runtime").exists(),
        "entries": entries,
        "truncatedEntries": truncated,
        "summarySha256": summary,
    }


def version_argv(cli):
    return [cli, "version"]


def probe_kind(name):
    """Honest identity-probe kind: CABOL uses its actual --help route."""
    return "help" if name == "cabol" else "version"


def identity_argv(name, cli):
    """Actual read-only identity invocation per frontend."""
    if name == "cabol":
        return [cli, "--help"]
    return [cli, "version"]


def check_argv(cli, source):
    return [cli, "check", source, "--json"]


def probe_cli(name, cli, source_rel, timeout):
    """Probe one installed CLI; only read-only identity/check invocations."""
    source = ROOT / source_rel
    row = {"frontend": name, "cli": str(cli), "source": source_rel,
           "present": cli.is_file() and os.access(cli, os.X_OK)}
    row["cliSha256"] = sha256_file(cli) if cli.is_file() else None
    row["sourceSha256"] = sha256_file(source) if source.is_file() else None
    if not row["present"]:
        row["status"] = "missing-cli"
        row["invocations"] = 0
        return row, False
    if not source.is_file():
        row["status"] = "fixture-missing"
        row["invocations"] = 0
        return row, False
    kind = probe_kind(name)
    row["probeKind"] = kind
    ident_code, ident_out, _ = run(identity_argv(name, cli), timeout)
    if kind == "help":
        row["helpReturncode"] = ident_code
        if ident_code != 0:
            row["status"] = ("help-timeout" if ident_code is None
                             else "help-failed")
            row["invocations"] = row_invocations(row)
            return row, False
        first_line = ident_out.splitlines()[0] if ident_out.splitlines() else ""
        if not first_line.strip():
            row["status"] = "help-failed"
            row["invocations"] = row_invocations(row)
            return row, False
        row["helpLine"] = first_line[:VERSION_LINE_LIMIT]
    else:
        row["versionReturncode"] = ident_code
        if ident_code != 0:
            row["status"] = ("version-timeout" if ident_code is None
                             else "version-failed")
            row["invocations"] = row_invocations(row)
            return row, False
        first_line = ident_out.splitlines()[0] if ident_out.splitlines() else ""
        if not first_line.strip():
            row["status"] = "version-failed"
            row["invocations"] = row_invocations(row)
            return row, False
        row["versionLine"] = first_line[:VERSION_LINE_LIMIT]
    check_code, check_out, _ = run(check_argv(cli, source), timeout)
    row["checkReturncode"] = check_code
    row["checkStdoutBytes"] = len(check_out.encode())
    row["invocations"] = row_invocations(row)
    if check_code is None:
        row["status"] = "check-timeout"
        return row, False
    if check_code != 0:
        try:
            payload = json.loads(check_out) if check_out else None
        except (json.JSONDecodeError, ValueError):
            payload = None
        if isinstance(payload, dict) and isinstance(payload.get("error"), dict):
            code = payload["error"].get("code")
            if isinstance(code, str):
                row["errorCode"] = code[:VERSION_LINE_LIMIT]
        row["status"] = "check-nonzero"
        return row, False
    try:
        checked = json.loads(check_out) if check_out else None
    except (json.JSONDecodeError, ValueError):
        checked = None
    if not isinstance(checked, dict):
        row["status"] = "unparseable-check"
        return row, False
    source_checked = checked.get("sourceChecked") is True
    row["sourceChecked"] = source_checked
    target = checked.get("target")
    row["target"] = target if isinstance(target, str) else None
    proof = checked.get("proofVerified")
    row["proofVerified"] = proof if isinstance(proof, str) else None
    if (source_checked and row["target"] == EXPECTED_TARGET
            and row["proofVerified"] == "not-requested"):
        row["status"] = "pass"
        return row, True
    row["status"] = "unexpected-check"
    return row, False


def row_invocations(row):
    """Actual subprocess runs behind a row: identity failure means one."""
    status = row.get("status")
    if status in ("missing-cli", "fixture-missing"):
        return 0
    if status in ("version-failed", "version-timeout",
                  "help-failed", "help-timeout"):
        code = row.get("versionReturncode", row.get("helpReturncode"))
        return 0 if code == "spawn-failed" else 1
    if row.get("checkReturncode") == "spawn-failed":
        return 1
    return 2


def probe_map_cases(map_cases_path, map_flag_exact):
    """Future-compatible map input: recorded, never executed in this lane."""
    if map_cases_path is None:
        return {"requested": False, "status": "not-requested", "invocations": 0}
    if not map_flag_exact:
        return {"requested": True, "status": "refused-without-exact-map-flag",
                "invocations": 0}
    try:
        if map_cases_path.stat().st_size > MAP_CASES_LIMIT:
            raise ValueError("map-cases file too large")
        entries = json.loads(map_cases_path.read_text())
    except (OSError, ValueError):
        return {"requested": True, "status": "map-cases-invalid",
                "invocations": 0}
    if not isinstance(entries, list) or len(entries) > MAP_CASES_MAX_ENTRIES:
        return {"requested": True, "status": "map-cases-invalid",
                "invocations": 0}
    return {"requested": True, "status": "deferred-pending-root-qualification",
            "cases": len(entries),
            "sha256": sha256_file(map_cases_path), "invocations": 0}


def probe(install_root, runtime_root, timeout, map_cases=None,
          map_flag_exact=False):
    """Run the read-only installed probe; returns (report, ok)."""
    install_root = Path(install_root).resolve()
    runtime_root = Path(runtime_root).resolve()
    runtime = summarize_runtime(runtime_root)
    rows = []
    ok = True
    for name, fixture_rel in CASES:
        row, passed = probe_cli(name, install_root / "bin" / name,
                                fixture_rel, timeout)
        if not passed:
            ok = False
        rows.append(row)
    if not (runtime["nodePresent"] and runtime["runnerPresent"]):
        ok = False
    map_info = probe_map_cases(
        Path(map_cases).resolve() if map_cases is not None else None,
        map_flag_exact)
    if map_info["status"] == "map-cases-invalid":
        ok = False
    try:
        candidate = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True,
            env=clean_env(), timeout=10).strip()
    except (subprocess.SubprocessError, OSError):
        candidate = "unknown"
    report = {
        "format": REPORT_FORMAT,
        "version": REPORT_VERSION,
        "candidate": candidate,
        "installRoot": str(install_root),
        "installRootReal": str(Path(os.path.realpath(install_root))),
        "inNixStore": str(Path(os.path.realpath(install_root))).startswith(
            "/nix/store/"),
        "runtime": runtime,
        "languages": rows,
        "mapCases": map_info,
        "limits": {
            "compilation": "not-requested",
            "proof": "not-requested",
            "network": "not-contacted",
            "privateDir": "none",
            "perInvocationTimeout": timeout,
            "invocations": sum(row_invocations(row) for row in rows),
        },
    }
    return report, ok


def parse_args(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install-root", type=Path, required=True,
                        help="Installed prefix holding bin/{cabol,adabasic,pascard,karda,cardalog}")
    parser.add_argument("--runtime-root", type=Path, required=True,
                        help="Installed runtime package directory holding share/cabol/midnight")
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--timeout", type=int, default=60,
                        help="Per-invocation timeout in seconds (1..120, total<=900)")
    parser.add_argument("--map-cases", type=Path, default=None,
                        help="Optional future map-case file; recorded only, never executed here")
    options = parser.parse_args(argv)
    if not (MIN_TIMEOUT <= options.timeout <= MAX_TIMEOUT):
        parser.error("timeout must be between %d and %d seconds"
                     % (MIN_TIMEOUT, MAX_TIMEOUT))
    planned = 2 * len(CASES) + 1
    if options.timeout * planned > TOTAL_BUDGET:
        parser.error("timeout x %d planned invocations exceeds total %d seconds"
                     % (planned, TOTAL_BUDGET))
    return options


def main(argv=None):
    options = parse_args(sys.argv[1:] if argv is None else argv)
    # The exact opt-in map flag is the only CABOL_MIDNIGHT_* value ever read;
    # it is compared, never printed. Everything else is scrubbed unseen.
    map_flag_exact = os.environ.get(MAP_FLAG) == "1"
    for key in list(os.environ):
        if key.startswith("CABOL_MIDNIGHT_"):
            del os.environ[key]
    report, ok = probe(options.install_root, options.runtime_root,
                       options.timeout, map_cases=options.map_cases,
                       map_flag_exact=map_flag_exact)
    options.report.parent.mkdir(parents=True, exist_ok=True)
    options.report.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps({"format": REPORT_FORMAT, "version": REPORT_VERSION,
                      "pass": ok, "report": str(options.report)}))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
