#!/usr/bin/env python3
"""Run CALL guard and asset lookup fixtures through the CLI and pluc.

Each fixture includes a value check to make a missing or wrong lookup
observable. Probe the last visible slot, the next slot and duplicate keys.
Measure the largest successful case at -O3 in execution units and Flat bytes.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "scripts" / "cost"))
import contexts as C  # noqa: E402

COMPILE_TIMEOUT = 60
EVAL_TIMEOUT = 30

POL = b"p" * 28
TOK = b"t" * 32
OPOL = b"q" * 28
OTOK = b"u" * 32
SCRIPT_HASH = b"\xab" * 28  # SELECT POOL-SCRIPT hash in the guard fixture


# --------------------------------------------------------------------------
# Authentic fixtures from test/test_call_cps.ml (mint/repeated gain the
# quantity guard their shape-test originals lack, so verdicts are observable).
# --------------------------------------------------------------------------
GUARD = """
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-script-count-value-guard.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "abababababababababababababababababababababababababababab".
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-SIZE PIC 9.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 0 TO 2 TIMES DEPENDING ON WS-SIZE.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).
PROCEDURE DIVISION.
    MAIN.
        CALL "count-tx-outputs-at-script" USING POOL-SCRIPT RETURNING WS-OUTPUTS.
        IF WS-OUTPUTS IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output count" END-IF.
        CALL "sum-output-value-at-script"
             USING POOL-SCRIPT EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 1
           REJECT BECAUSE "bad script output token total" END-IF.
        ACCEPT.
END CONTRACT test-bounded-script-count-value-guard.
"""

MINT = """
IDENTIFICATION DIVISION.
CONTRACT-ID. test-bounded-value-map-multi-slots.
SCRIPT-PURPOSE. MINTING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-MINT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-MINT-VALUE-TOKENS OCCURS 2 TIMES.
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME RETURNING WS-MINTED.
        IF WS-MINTED IS NOT EQUAL TO 7 REJECT BECAUSE "bad mint quantity" END-IF.
        ACCEPT.
END CONTRACT test-bounded-value-map-multi-slots.
"""

REPEATED = """
IDENTIFICATION DIVISION.
CONTRACT-ID. test-repeated-bounded-asset-lookup-function.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-OUTPUT-ASSET PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).
PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-input-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-INPUT-ASSET.
        IF WS-INPUT-ASSET IS NOT EQUAL TO 7
           REJECT BECAUSE "bad input asset" END-IF.
        CALL "value-of-output-asset"
             USING 0 EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-OUTPUT-ASSET.
        IF WS-OUTPUT-ASSET IS NOT EQUAL TO 7
           REJECT BECAUSE "bad output asset" END-IF.
        ACCEPT.
END CONTRACT test-repeated-bounded-asset-lookup-function.
"""

# Measured after enforcing the ledger and map prefixes. The tuples
# (CPU, memory, Flat bytes) were (22001583, 108089, 745) for guard,
# (12418724, 56558, 364) for mint and (20666308, 96133, 745) for repeated.
# Signature measured (8254674, 29990, 246).
# Use rounded ceilings with room for small changes in the backend.
BUDGETS = {
    "signature": {"cpu": 9_500_000, "mem": 35_000, "flat": 285},
    "guard": {"cpu": 25_000_000, "mem": 125_000, "flat": 850},
    "mint": {"cpu": 14_000_000, "mem": 65_000, "flat": 420},
    "repeated": {"cpu": 25_000_000, "mem": 115_000, "flat": 850},
}

# Contexts (scripts/cost/contexts.py Data constructors, rendered for pluc).
# --------------------------------------------------------------------------
def value(pairs):
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple((C.b(tok), C.i(qty)) for tok, qty in toks)))
        for pol, toks in pairs))


def ada_plus(pairs):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(5000)),))),)
                 + value(pairs).pairs)


def script_addr():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)), C.nothing()))


def key_addr():
    return C.Constr(0, (C.Constr(0, (C.b(b"c" * 28),)), C.nothing()))


def tx_out(addr, val):
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


def tx_in(val):
    return C.Constr(0, (C.tx_out_ref(b"x" * 32, 0), tx_out(key_addr(), val)))


def redeemer():
    return C.Constr(0, (C.b(POL), C.b(TOK)))


def spending(outputs=(), inputs=()):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs))
    return C.script_context(info, redeemer(),
                            C.spending_script_info(b"t" * 32, 0, None))


def minting(mint_map):
    info = C.tx_info(mint=mint_map)
    return C.script_context(info, C.Constr(0, (C.b(TOK),)),
                            C.minting_script_info(POL))


def script_output(qty=1, tok=TOK, pol=POL):
    return tx_out(script_addr(), ada_plus([(pol, [(tok, qty)])]))


def other_output():
    return tx_out(key_addr(), C.ada_value(5000))


GOOD = value([(OPOL, [(OTOK, 1)]), (POL, [(TOK, 7)])])


SIGNATURE = """
IDENTIFICATION DIVISION.
CONTRACT-ID. test-validate-signature-two-bounds.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-SIZE PIC 9.
77 EXPECTED-SIGNER PIC X(56).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 0 TO 2 TIMES DEPENDING ON WS-SIZE.
      15 SCR-SIGNATORY-PKH PIC X(56).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 BENEFICIARY-PKH PIC X(56).

PROCEDURE DIVISION.
    MAIN.
        MOVE BENEFICIARY-PKH TO EXPECTED-SIGNER.
        VALIDATE SIGNATURE OF EXPECTED-SIGNER.
        ACCEPT.

END CONTRACT test-validate-signature-two-bounds.
"""


def signed_by(keys):
    return C.script_context(C.tx_info(signatories=keys), C.Constr(0, (C.b(b"x"),)),
                            C.spending_script_info(b"t" * 32, 0, C.Constr(0, (C.b(POL),))))


def cases():
    """(program, [(case_id, context, accept)], largest-accept case_id)."""
    yield "signature", SIGNATURE, [
        ("first", signed_by([POL]), True),
        ("last", signed_by([OPOL, POL]), True),
        ("match-before-overflow", signed_by([POL, OPOL, b"r" * 28]), False),
        ("past-limit", signed_by([OPOL, b"r" * 28, POL]), False),
        ("missing", signed_by([]), False),
    ], "last"
    yield "guard", GUARD, [
        ("first-output", spending(outputs=[script_output()]), True),
        ("second-output-max", spending(outputs=[other_output(), script_output()]), True),
        ("third-output", spending(outputs=[other_output(), other_output(), script_output()]), False),
        ("reject-third-output", spending(outputs=[script_output(), other_output(), script_output()]), False),
        ("third-policy", spending(outputs=[tx_out(script_addr(), ada_plus(
            [(OPOL, [(TOK, 9)]), (POL, [(TOK, 1)])]))]), False),
        ("second-token", spending(outputs=[tx_out(script_addr(), ada_plus(
            [(POL, [(OTOK, 9), (TOK, 1)])]))]), False),
        ("zero-outputs", spending(outputs=[]), False),
        ("two-script-outputs", spending(outputs=[script_output(), script_output()]), False),
        ("quantity-2", spending(outputs=[script_output(2)]), False),
        ("wrong-token", spending(outputs=[script_output(tok=OTOK)]), False),
        ("wrong-policy", spending(outputs=[script_output(pol=OPOL)]), False),
    ], "second-output-max"
    yield "mint", MINT, [
        ("first-slot", minting(value([(POL, [(TOK, 7), (OTOK, 1)])])), True),
        ("last-slot-max", minting(value(
            [(OPOL, [(OTOK, 1), (TOK, 99)]), (POL, [(OTOK, 1), (TOK, 7)])])), True),
        ("third-policy", minting(value(
            [(OPOL, [(TOK, 7)]), (b"r" * 28, [(TOK, 7)]), (POL, [(TOK, 7)])])), False),
        ("third-token", minting(value(
            [(POL, [(OTOK, 1), (b"v", 7), (TOK, 7)])])), False),
        ("quantity-8", minting(value(
            [(OPOL, [(OTOK, 1)]), (POL, [(OTOK, 1), (TOK, 8)])])), False),
        ("wrong-policy-only", minting(value([(OPOL, [(TOK, 7)])])), False),
        ("wrong-token", minting(value([(POL, [(OTOK, 7)])])), False),
        ("empty-mint", minting(C.Map(())), False),
        ("dup-token-first-7", minting(value([(POL, [(TOK, 7), (TOK, 99)])])), True),
        ("dup-token-first-99", minting(value([(POL, [(TOK, 99), (TOK, 7)])])), False),
        ("dup-policy-first-7", minting(value(
            [(POL, [(TOK, 7)]), (POL, [(TOK, 99)])])), True),
        ("dup-policy-first-missing", minting(value(
            [(POL, [(OTOK, 7)]), (POL, [(TOK, 7)])])), False),
        ("dup-policy-first-99", minting(value(
            [(POL, [(TOK, 99)]), (POL, [(TOK, 7)])])), False),
    ], "last-slot-max"
    yield "repeated", REPEATED, [
        ("second-policy-max",
         spending(inputs=[tx_in(GOOD)], outputs=[tx_out(key_addr(), GOOD)]), True),
        ("input-token-past-limit",
         spending(inputs=[tx_in(value([(POL, [(OTOK, 1), (TOK, 7)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), False),
        ("output-token-past-limit",
         spending(inputs=[tx_in(GOOD)],
                  outputs=[tx_out(key_addr(), value([(POL, [(OTOK, 1), (TOK, 7)])]))]), False),
        ("input-quantity-8",
         spending(inputs=[tx_in(value([(POL, [(TOK, 8)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), False),
        ("output-wrong-token",
         spending(inputs=[tx_in(GOOD)],
                  outputs=[tx_out(key_addr(), value([(POL, [(OTOK, 7)])]))]), False),
        ("dup-token-input-first-7",
         spending(inputs=[tx_in(value([(POL, [(TOK, 7), (TOK, 99)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), True),
        ("dup-token-input-first-99",
         spending(inputs=[tx_in(value([(POL, [(TOK, 99), (TOK, 7)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), False),
        ("dup-policy-input-first-7",
         spending(inputs=[tx_in(value([(POL, [(TOK, 7)]), (POL, [(TOK, 99)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), True),
        ("dup-policy-input-first-99",
         spending(inputs=[tx_in(value([(POL, [(TOK, 99)]), (POL, [(TOK, 7)])]))],
                  outputs=[tx_out(key_addr(), GOOD)]), False),
    ], "second-policy-max"


# --------------------------------------------------------------------------
# Real CLI + pluc plumbing.
# --------------------------------------------------------------------------
COST_RE = re.compile(r"\{cpu:\s*(\d+)\s*\|\s*mem:\s*(\d+)\}")


def run(cmd, timeout):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def compile_uplc(cli, backend, src, out):
    p = run([cli, "compile", f"--backend={backend}", "-O3", str(src), "-o", str(out)],
            COMPILE_TIMEOUT)
    if p.returncode != 0 or not out.is_file():
        raise AssertionError(
            f"compile failed ({backend} {src.name}): {(p.stderr + p.stdout)[-500:]}")
    return out


def flat_bytes(pluc, uplc):
    p = subprocess.run([pluc, "--echo", "--output-format", "flat", str(uplc)],
                       capture_output=True, timeout=EVAL_TIMEOUT)
    if p.returncode != 0 or not p.stdout:
        raise AssertionError(f"flat encoding failed ({uplc.name}): "
                             f"{p.stderr.decode(errors='replace')[-300:]}")
    return len(p.stdout)


def evaluate(pluc, uplc, ctx):
    """Return (accepted, cpu|None, mem|None). pluc: rc 0 = accept, 6 = reject."""
    p = run([pluc, "--costs-stdout", "--timeout", "20", str(uplc), "--arg",
             C.render_arg(ctx)], EVAL_TIMEOUT)
    m = COST_RE.search(p.stdout)
    if p.returncode == 0:
        if not m or "(con unit ())" not in p.stdout:
            raise AssertionError(f"{uplc.name}: rc 0 without unit/costs: "
                                 f"{p.stdout[-200:]!r} {p.stderr[-200:]!r}")
        return True, int(m.group(1)), int(m.group(2))
    if p.returncode == 6 and "Evaluation error: Encountered error term" in p.stderr + p.stdout:
        return False, None, None
    raise AssertionError(f"{uplc.name}: pluc rc={p.returncode}: "
                         f"{(p.stdout + p.stderr)[-300:]!r}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=os.environ.get(
        "CABOL_REVIEW_CLI", str(ROOT / "_build/default/src/cabol.exe")))
    parser.add_argument("--pluc", default=os.environ.get("PLUC", "pluc"))
    args = parser.parse_args()
    failures = []
    with tempfile.TemporaryDirectory(prefix="call-budget-") as directory:
        for name, source, program_cases, largest in cases():
            src = Path(directory) / f"{name}.cabol"
            src.write_text(source)
            uplc = compile_uplc(args.cabol, "cardano-ir", src, src.with_suffix(".uplc"))
            flat = flat_bytes(args.pluc, uplc)
            for case_id, ctx, accept in program_cases:
                got, cpu, mem = evaluate(args.pluc, uplc, ctx)
                if got != accept:
                    failures.append(f"{name}/{case_id} expected accept={accept}, got {got}")
                if case_id == largest and got:
                    measured = dict(cpu=cpu, mem=mem, flat=flat)
                    print(name, measured)
                    for key, limit in BUDGETS[name].items():
                        if measured[key] > limit:
                            failures.append(f"{name} {key} {measured[key]} exceeds {limit}")
    if failures:
        sys.exit("\n".join(failures))


if __name__ == "__main__":
    main()
