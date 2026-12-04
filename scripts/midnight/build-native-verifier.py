#!/usr/bin/env python3
"""Build an official-ledger verifier with contract proof verification enabled.

The SDK's ledger WASM disables that Cargo feature. This standalone native
package uses the same upstream release and derives the proof statement from a
serialized transaction and its reference ledger state.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
import tomllib

ROOT = Path(__file__).resolve().parents[2]
REVISION = "615be91b079ed8df4026c1fd75352ea6d49de1a4"
UPSTREAM_LOCK = "48ea101a9e7e7b1f4733d642eb2caaae0be0b80bd5e470c1f3e466357643fba2"
PACKAGE = "cabol-midnight-native-verifier"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def command(argv, **kwargs):
    return subprocess.check_output(argv, text=True, timeout=120, **kwargs).strip()


def package_identity(package):
    return tuple(package.get(key) for key in ("name", "version", "source", "checksum"))


def main():
    seconds = int(os.environ.get("MIDNIGHT_NATIVE_VERIFIER_TIMEOUT_SECONDS", "1200"))
    if not 1 <= seconds <= 3600:
        raise ValueError("native verifier build timeout must be 1..3600 seconds")
    work = Path(os.environ.get("MIDNIGHT_NATIVE_VERIFIER_WORK_DIR", ROOT / "build/midnight-native-verifier")).resolve()
    target = Path(os.environ.get("MIDNIGHT_NATIVE_VERIFIER_TARGET_DIR", work / "target")).resolve()
    work.mkdir(parents=True, exist_ok=True)
    target.mkdir(parents=True, exist_ok=True)
    metadata = json.loads(command(["nix", "flake", "prefetch", "--json",
                                   f"github:midnightntwrk/midnight-ledger/{REVISION}"]))
    if metadata.get("locked", {}).get("rev") != REVISION:
        raise ValueError("native verifier source revision mismatch")
    upstream = Path(metadata["storePath"])
    if digest(upstream / "Cargo.lock") != UPSTREAM_LOCK:
        raise ValueError("native verifier upstream lock digest mismatch")
    if tomllib.loads((upstream / "Cargo.toml").read_text())["workspace"]["package"]["version"] != "8.0.3":
        raise ValueError("native verifier requires upstream ledger 8.0.3")
    source = ROOT / "src/midnight_native_verifier"
    generated = work / "package"
    (generated / "src").mkdir(parents=True, exist_ok=True)
    template = source / "Cargo.toml.in"
    (generated / "Cargo.toml").write_text(template.read_text().replace("@UPSTREAM_ROOT@", str(upstream)))
    shutil.copyfile(source / "src/main.rs", generated / "src/main.rs")
    template_sha256 = digest(template)
    source_sha256 = digest(generated / "src/main.rs")
    rustc_identity = command(["rustc", "-vV"])
    host = next(line.split(": ", 1)[1] for line in rustc_identity.splitlines() if line.startswith("host: "))
    # Resolve only the new local package against the upstream lock. Cargo may
    # prune unused workspace entries; every retained dependency must still have
    # the exact upstream version, source and checksum before compilation.
    shutil.copyfile(upstream / "Cargo.lock", generated / "Cargo.lock")
    env = {**os.environ, "CARGO_BUILD_JOBS": "1"}
    graph = json.loads(command(["cargo", "metadata", "--filter-platform", host, "--format-version", "1",
                                "--manifest-path", str(generated / "Cargo.toml")], env=env))
    upstream_packages = {package_identity(p) for p in tomllib.loads((upstream / "Cargo.lock").read_text())["package"]}
    resolved = tomllib.loads((generated / "Cargo.lock").read_text())["package"]
    if any(p["name"] != PACKAGE and package_identity(p) not in upstream_packages for p in resolved):
        raise ValueError("native verifier dependency differs from the upstream lock")
    ledger_packages = [p for p in graph["packages"] if p["name"] == "midnight-ledger"]
    if len(ledger_packages) != 1 or ledger_packages[0]["version"] != "8.0.3":
        raise ValueError("native verifier has an unexpected ledger dependency")
    ledger_id = ledger_packages[0]["id"]
    node = next(n for n in graph["resolve"]["nodes"] if n["id"] == ledger_id)
    features = node["features"]
    if "proof-verifying" not in features or "mock-verify" in features:
        raise ValueError("native verifier must enable real contract proof verification")
    argv = ["cargo", "build", "--locked", "--offline", "-p", PACKAGE,
            "--manifest-path", str(generated / "Cargo.toml"), "--target-dir", str(target)]
    logs = work / "logs"
    logs.mkdir(exist_ok=True)
    log = logs / (time.strftime("cargo-build-%Y%m%dT%H%M%SZ", time.gmtime()) + ".log")
    print(f"Building native verifier: ledger 8.0.3, features={features}, one job; log={log}", flush=True)
    with log.open("w") as sink:
        process = subprocess.Popen(["timeout", "--kill-after=30s", str(seconds), *argv],
                                   env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for line in process.stdout:
            sys.stdout.write(line)
            sys.stdout.flush()
            sink.write(line)
            sink.flush()
        status = process.wait()
    binary = target / "debug" / PACKAGE
    receipt = {"format": "cabol-midnight-native-verifier-build", "version": 1,
               "sourceRevision": REVISION, "upstreamLockSha256": UPSTREAM_LOCK,
               "resolvedLockSha256": digest(generated / "Cargo.lock"),
               "templateSha256": template_sha256, "sourceSha256": source_sha256,
               "ledgerFeatures": features, "rustc": command(["rustc", "--version"]),
               "cargo": command(["cargo", "--version"]),
               "host": rustc_identity, "executedArgv": argv,
               "exitCode": status, "binarySha256": digest(binary) if status == 0 else None,
               "binaryPath": str(binary) if status == 0 else None}
    (work / "build-info.json").write_text(json.dumps(receipt, indent=2) + "\n")
    if status:
        return status
    print(f"Built native verifier: {binary}", flush=True)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(f"native verifier build failed: {error}", file=sys.stderr)
        raise SystemExit(2)
