#!/usr/bin/env python3
"""Bounded CLI regression checks; no SDK, real keys, wallet or chain access."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

binary, board, fixture = map(lambda value: str(Path(value).resolve()), sys.argv[1:])
child_env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin")}

def invoke(args, expected, *, env=child_env, cwd=None):
    result = subprocess.run([binary, *args], env=env, cwd=cwd, capture_output=True,
                            text=True, timeout=20)
    assert result.returncode == expected, f"{args[0]} returned {result.returncode}, expected {expected}"
    assert "private-needle" not in result.stdout + result.stderr
    if "--json" in args:
        value = json.loads(result.stdout)
        assert isinstance(value, dict), "CLI JSON is not an object"
    return result

source = invoke(["check", board, "--json"], 0)
report = json.loads(source.stdout)
assert report["sourceChecked"] and not report["artifactReady"]
assert report["proofVerified"] == "not-requested"
invoke(["check", "/missing source.cabol", "--json"], 2)
invoke(["deploy", "/missing bundle", "--json"], 3)
invoke(["contract", "0" * 64, "POST-MESSAGE", "hello", "--timeout", "private-needle", "--json"], 2)
invoke(["parse", board], 0)
invoke(["compile", board, "--replay-json"], 1)

with tempfile.TemporaryDirectory(prefix="cabol literal $() CLI ") as tmp:
    root = Path(tmp)
    # The fixture is an identified fake tool for cleanup testing. It never
    # creates assets and cannot provide a successful compilation.
    tool = root / "fake key tool"
    tool.write_text("#!/bin/sh\nif [ \"$1\" = --version ]; then\n"
                    "  printf 'midnight-zkir 2.1.0\\n'\nelse\n  sleep 10\nfi\n")
    tool.chmod(0o700)
    profile = json.loads(Path(fixture).read_text())["profile"]
    profile["zkir"]["path"] = str(tool)
    profile["zkir"]["sha256"] = hashlib.sha256(tool.read_bytes()).hexdigest()
    profile["timeouts"]["toolSeconds"] = 10
    path = root / "profile.json"
    path.write_text(json.dumps(profile))
    env = dict(child_env, HOME=tmp)
    started = time.monotonic()
    invoke(["compile", board, "-o", str(root / "bundle"), "--profile", str(path),
            "--timeout", "1", "--json"], 4, env=env, cwd=tmp)
    assert time.monotonic() - started < 6, "whole compile deadline was not enforced"
    assert not (root / "bundle").exists(), "interrupted compiler published a bundle"
    assert not list(root.glob(".bundle.cabol-generation-*")), "interrupted staging directory survived"
    legacy_env = dict(env, CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER="/missing legacy runner")
    invoke(["compile", board, "-o", str(root / "explicit product bundle"),
            "--profile", str(path), "--timeout", "1", "--json"], 4,
           env=legacy_env, cwd=tmp)
    assert not (root / "explicit product bundle").exists()

print("product CLI: offline checks, fixed errors, literal paths, legacy parse, compile deadline and cleanup passed")
