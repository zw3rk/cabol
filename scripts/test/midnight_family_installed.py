#!/usr/bin/env python3
"""Read-only installed qualification probe for the five native family CLIs.

Uses only installed binaries under --install-root (a Nix .#cabol out-link, an
extended family package out-link, or a dune _build/install/default tree) and
the installed runtime under --runtime-root. No compilation output, no proof
server, no network, no private material: each CLI runs read-only
`<cli> check <Boolean fixture> --json` with a scrubbed environment.

Every report row comes from a real subprocess invocation. Missing binaries or
unexpected check behavior are recorded in the report and yield exit 1; nothing
is synthesized to fill a gap.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT_FORMAT = "cabol-midnight-family-installed"
REPORT_VERSION = 1

CASES = [
    ("cabol", "test/midnight_product/boolean/boolean_transition.cabol"),
    ("adabasic", "test/midnight_family/fixtures/boolean_transition.abas"),
    ("pascard", "test/midnight_family/fixtures/boolean_transition.pascard"),
    ("karda", "test/midnight_family/fixtures/boolean_transition.karda"),
    ("cardalog", "test/midnight_family/fixtures/boolean_transition.clog"),
]

EXPECTED_TARGET = "MIDNIGHT-ZKIR-V1"


def clean_env():
    """Minimal subprocess environment: PATH only, no inherited secrets/config."""
    path = os.environ.get("PATH", "/usr/bin:/bin")
    return {"PATH": path}


def run(argv, timeout):
    try:
        result = subprocess.run(
            list(map(str, argv)),
            cwd=ROOT,
            env=clean_env(),
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        return result.returncode, result.stdout, result.stderr
    except subprocess.TimeoutExpired:
        return None, "", "timeout"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install-root", type=Path, required=True,
                        help="Installed prefix holding bin/{cabol,adabasic,pascard,karda,cardalog}")
    parser.add_argument("--runtime-root", type=Path, required=True,
                        help="Installed runtime root holding share/cabol/midnight")
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--timeout", type=int, default=60,
                        help="Per-invocation timeout in seconds")
    options = parser.parse_args()
    install_root = options.install_root.resolve()
    runtime_root = options.runtime_root.resolve()

    # Never leak inherited configuration or secrets into checks or output.
    for key in list(os.environ):
        if key.startswith("CABOL_MIDNIGHT_"):
            del os.environ[key]

    runtime_share = runtime_root / "share/cabol/midnight"
    runtime = {
        "root": str(runtime_root),
        "nodePresent": (runtime_share / "node").exists(),
        "runnerPresent": (runtime_share / "runner.mjs").exists(),
        "runtimeBinaryPresent": (runtime_root / "bin/cabol-midnight-runtime").exists(),
    }

    rows = []
    ok = True
    with tempfile.TemporaryDirectory(prefix="cabol-midnight-family-installed-") as temporary:
        _ = Path(temporary)
        for name, fixture_rel in CASES:
            cli = install_root / "bin" / name
            source = ROOT / fixture_rel
            row = {"frontend": name, "cli": str(cli),
                   "source": fixture_rel,
                   "present": cli.is_file() and os.access(cli, os.X_OK)}
            if not row["present"]:
                row["status"] = "missing-cli"
                ok = False
                rows.append(row)
                continue
            version_code, version_out, _ = run([cli, "version"], options.timeout)
            row["versionReturncode"] = version_code
            row["versionLine"] = version_out.splitlines()[0] if version_out else ""
            check_code, check_out, _ = run(
                [cli, "check", source, "--json"], options.timeout)
            row["checkReturncode"] = check_code
            try:
                checked = json.loads(check_out) if check_out else None
            except json.JSONDecodeError:
                checked = None
            row["sourceChecked"] = bool(checked and checked.get("sourceChecked"))
            row["target"] = (checked or {}).get("target")
            row["proofVerified"] = (checked or {}).get("proofVerified")
            if (check_code == 0 and row["sourceChecked"]
                    and row["target"] == EXPECTED_TARGET
                    and row["proofVerified"] == "not-requested"):
                row["status"] = "pass"
            else:
                row["status"] = "unexpected-check"
                ok = False
            rows.append(row)
    if not (runtime["nodePresent"] and runtime["runnerPresent"]):
        ok = False

    try:
        candidate = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True,
            timeout=options.timeout).strip()
    except (subprocess.SubprocessError, OSError):
        candidate = "unknown"
    report = {
        "format": REPORT_FORMAT,
        "version": REPORT_VERSION,
        "candidate": candidate,
        "installRoot": str(install_root),
        "runtime": runtime,
        "languages": rows,
        "limits": {
            "compilation": "not-requested",
            "proof": "not-requested",
            "network": "not-contacted",
            "privateDir": "none",
        },
    }
    options.report.parent.mkdir(parents=True, exist_ok=True)
    options.report.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps({"format": REPORT_FORMAT, "version": REPORT_VERSION,
                      "pass": ok, "report": str(options.report)}))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
