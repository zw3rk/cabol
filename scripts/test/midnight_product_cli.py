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
invoke(["compile", "/missing source.cabol", "--json"], 2)
invoke(["compile", board, "--midnight-serializer-pin", "/missing pin.json", "--json"], 4)
invoke(["compile", board, "--timeout", "private-needle", "--json"], 2)
invoke(["compile", board, "--stdout", "--json"], 2)

with tempfile.TemporaryDirectory(prefix="cabol literal $() CLI ") as tmp:
    root = Path(tmp)
    malformed = root / "malformed.cabol"
    malformed.write_text("not valid source\n")
    invoke(["compile", str(malformed), "--json"], 2)
    invoke(["compile", str(malformed)], 1)
    invoke(["compile", "/missing source.cabol"], 1)
    invoke(["compile", board, "--timeout", "private-needle"], 2)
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
    unit_source = """IDENTIFICATION DIVISION.
CONTRACT-ID. UNIT-CHECK.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
    COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
PROCEDURE DIVISION.
ENTRY-POINT DONE.
    EXIT-CIRCUIT.
END CONTRACT UNIT-CHECK.
"""
    unit = root / "pure.cabol"
    unit.write_text(unit_source)
    result = invoke(["compile", str(unit), "-o", str(root / "pure bundle"),
                     "--profile", str(path), "--timeout", "5", "--json"], 0,
                    env=env, cwd=tmp)
    ready = json.loads(result.stdout)
    assert ready["compileSucceeded"] and ready["artifactReady"]
    assert not ready["deploymentReady"] and ready["proofVerified"] == "not-requested"
    invoke(["check", str(root / "pure bundle"), "--json"], 0, env=env, cwd=tmp)
    semantic = root / "semantic.cabol"
    semantic.write_text(unit_source.replace("END CONTRACT", "ENTRY-POINT DONE.\n    EXIT-CIRCUIT.\nEND CONTRACT"))
    invoke(["compile", str(semantic), "--json"], 2, env=env)
    typed = root / "type.cabol"
    typed.write_text(unit_source.replace("DATA DIVISION.", "DATA DIVISION.\nWORKING-STORAGE SECTION.\n01 WS-NUM PIC 9.\n01 WS-STR PIC X.")
                    .replace("    EXIT-CIRCUIT.", "    MOVE WS-STR TO WS-NUM.\n    EXIT-CIRCUIT."))
    invoke(["compile", str(typed), "--json"], 2, env=env)
    cardano = root / "cardano.cabol"
    cardano.write_text(unit_source.replace("MIDNIGHT-ZKIR-V1", "CARDANO-UPLC-V3"))
    invoke(["compile", str(cardano), "--json"], 2, env=env)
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
