#!/usr/bin/env python3
"""Defensive boundary checks for the repaired vesting contract only.

This checks concrete executions; it does not establish a universal Lean proof.
Run inside nix develop after dune build -j 1 src/cabol.exe.
"""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from verify_blaster_safety import data_to_cbor, data_to_pluc_text

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "test/blaster_safety/fixed/ctf-02-vesting_fixed.cabol"
CABOL = ROOT / "_build/default/src/cabol.exe"


def constr(tag, *fields):
    return ("Constr", tag, list(fields))


def context(lower, signers, lower_closed=True):
    """A spending context with a finite interval and inline datum."""
    owner = ("B", bytes([0x11]) * 28)
    datum = constr(0, ("I", 100), owner)
    redeemer = constr(0, ("B", b""))
    ref = constr(0, ("B", bytes([0x22]) * 32), ("I", 0))
    nothing = constr(1)
    value = ("Map", [(("B", b""), ("Map", [(("B", b""), ("I", 5))]))])
    address = constr(0, constr(1, ("B", bytes([0x33]) * 28)), nothing)
    own_output = constr(0, address, value, constr(2, datum), nothing)
    payout_value = ("Map", [(("B", b""), ("Map", [(("B", b""), ("I", 4))]))])
    payout = constr(0, constr(0, constr(0, owner), nothing), payout_value, constr(0), nothing)
    bound = lambda n, closed: constr(0, constr(1, ("I", n)), constr(int(closed)))
    info = constr(0,
        ("List", [constr(0, ref, own_output)]), ("List", []),
        ("List", [payout]), ("I", 1), ("Map", []), ("List", []),
        ("Map", []), constr(0, bound(lower, lower_closed), bound(200, True)),
        ("List", [("B", s) for s in signers]),
        ("Map", [(constr(1, ref), redeemer)]), ("Map", []),
        ("B", bytes([0x44]) * 32), ("Map", []), ("List", []), nothing, nothing)
    return constr(0, info, redeemer, constr(1, ref, constr(0, datum)))


def run(command):
    return subprocess.run(command, cwd=ROOT, text=True, capture_output=True, timeout=120)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    pluc = shutil.which("pluc")
    if not CABOL.is_file() or not pluc:
        raise SystemExit("Build cabol.exe and run inside nix develop (pluc required).")
    cases = [
        ("boundary", 100, [bytes([0x11]) * 28], True, "accept"),
        ("later", 101, [bytes([0x11]) * 28], True, "accept"),
        ("before-lock", 99, [bytes([0x11]) * 28], True, "reject"),
        ("missing-signature", 100, [], True, "reject"),
        ("wrong-signature", 100, [bytes([0x55]) * 28], True, "reject"),
        ("open-boundary", 100, [bytes([0x11]) * 28], False, "accept"),
        ("open-before-lock", 99, [bytes([0x11]) * 28], False, "reject"),
    ]
    results = []
    with tempfile.TemporaryDirectory(prefix="cabol-fixed-vesting-") as scratch:
        scratch = Path(scratch)
        uplc = scratch / "fixed.uplc"
        compiled = run([str(CABOL), "compile", str(SOURCE), "-o", str(uplc)])
        if compiled.returncode:
            raise RuntimeError(compiled.stdout + compiled.stderr)
        uplc_hash = digest(uplc)
        for name, lower, signers, closed, expected in cases:
            ctx = context(lower, signers, closed)
            hex_file = scratch / f"{name}.hex"
            hex_file.write_text(data_to_cbor(ctx).hex() + "\n")
            commands = {
                "pluc": [pluc, str(uplc), "--arg",
                         "(con data " + data_to_pluc_text(ctx) + ")", "--costs-stdout"],
                "Eval_reference": [str(CABOL), "eval", str(SOURCE), "--context", "@" + str(hex_file)],
            }
            verdicts = {}
            for evaluator, command in commands.items():
                result = run(command)
                output = result.stdout + result.stderr
                (scratch / f"{name}-{evaluator}.log").write_text(output)
                accepted = result.returncode == 0 and (
                    "(con unit ())" in output if evaluator == "pluc" else
                    output.strip() == "run: Success(unit)")
                # A setup, parser, timeout, or transport failure is never rejection.
                rejected = result.returncode != 0 and (
                    "Evaluation error: Encountered error term" in output if evaluator == "pluc" else
                    output.strip() == 'run: Failure("error term")')
                verdict = "accept" if accepted else "reject" if rejected else "unknown"
                if verdict != expected:
                    raise RuntimeError(f"{name}: {evaluator}: expected {expected}, got {verdict}\n{output[-1500:]}")
                verdicts[evaluator] = verdict
            results.append({"case": name, "expected": expected, "evaluators": verdicts,
                            "contextCborSha256": hashlib.sha256(data_to_cbor(ctx)).hexdigest()})
            print(f"PASS {name}: {expected} in both evaluators", flush=True)
    receipt = {
        "id": "ctf-02-vesting", "status": "runtime-checked-proof-pending",
        "source": str(SOURCE.relative_to(ROOT)), "sourceSha256": digest(SOURCE),
        "uplcSha256": uplc_hash, "compilerSha256": digest(CABOL),
        "driverSha256": digest(Path(__file__)),
        "codecSha256": digest(ROOT / "scripts/verify_blaster_safety.py"),
        "plucSha256": digest(Path(pluc)), "cases": results,
        "universalSafetyProved": False,
        "limits": "Concrete repaired-contract checks only; no baseline witness replay or universal compiled-UPLC theorem.",
    }
    receipts = ROOT / "test/blaster_safety/fixed_receipts"
    receipts.mkdir(exist_ok=True)
    (receipts / "ctf-02-vesting.json").write_text(json.dumps(receipt, indent=2) + "\n")
    summary = {
        "scope": "Repaired vesting boundary checks",
        "universallyVerified": 0, "runtimeChecked": 1,
        "fixtures": [receipt],
    }
    (ROOT / "lode/BLASTER_FIXED_SAFETY_STATUS.json").write_text(
        json.dumps(summary, indent=2) + "\n")
    (ROOT / "lode/BLASTER_FIXED_SAFETY_STATUS.md").write_text(
        "# Repaired-contract safety status\n\n"
        "Universal `Valid` proofs: **0**. Runtime-checked repairs: **1**.\n\n"
        "| id | runtime checks | universal compiled-UPLC proof |\n"
        "|---|---|---|\n"
        "| ctf-02-vesting | 7/7 cases in both pluc and Eval_reference | pending |\n\n"
        "The boundary, later, and open-boundary windows accept. The before-lock, "
        "open-before-lock, missing-signature, and wrong-signature cases reject. "
        "No baseline counterexample was replayed. "
        "Other repairs and the 120-cell family replay matrix are not verified here.\n\n"
        "Regenerate with `python3 scripts/check_blaster_fixed_vesting.py` inside "
        "`nix develop`, after `dune build -j 1 src/cabol.exe`.\n")


if __name__ == "__main__":
    main()
