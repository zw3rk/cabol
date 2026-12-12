"""OPTIONAL datum sharing regressions for the opt-in cardano-ir route.

A successful strict field validation can share the unwrapped datum
with later reads. An optional field in a skipped branch or on the
right of a short-circuit condition must not force that unwrap.
These cases pin the observable contract of that sharing:

* absent datum + unconditional read rejects;
* absent datum + read only on a skipped branch accepts;
* an IS OMITTED guard followed by many reads behaves as before;
* a present datum reads its fields correctly across statements;
* a halting prefix never executes the shared unwrap.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "comparison/v3-bench"))
sys.path.insert(0, str(ROOT / "scripts"))
import vectors as V
from cost import contexts as C

PREFIX = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-DATUMPERF-TEST.
       AUTHOR. "CABOL-TEST-SUITE".
       DATE-WRITTEN. "2026-12-13".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-SUM  PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
           10 FILLER PIC X(1).
       05 D-REDEEMER.
           10 FILLER PIC X(1).
       05 SCRIPT-INFO.
           10 FILLER USAGE DATA.
           10 D-DATUM USAGE DATA TAG 0 OPTIONAL.
              15 D-AMOUNT USAGE INTEGER.
              15 D-OTHER  USAGE INTEGER.
       PROCEDURE DIVISION.
       MAIN.
"""

CASES = [
    (
        "validated-field",
        """VALIDATE TIME-RANGE
               IS AFTER D-AMOUNT OF D-DATUM
           MOVE D-OTHER OF D-DATUM TO WS-SUM
           IF WS-SUM IS EQUAL TO 3 ACCEPT ELSE REJECT BECAUSE "sum" END-IF.""",
        [(C.Constr(0, (C.i(0), C.i(3))), True),
         (C.Constr(0, (C.i(2), C.i(3))), False),
         (C.Constr(0, (C.i(0), C.i(4))), False),
         (C.Constr(0, (C.i(0),)), False),
         (None, False)],
    ),
    (
        "lazy-right-hand-side",
        """IF D-DATUM IS OMITTED OR D-AMOUNT OF D-DATUM IS EQUAL TO 42
               ACCEPT
           ELSE
               REJECT BECAUSE "other"
           END-IF.""",
        [(None, True),
         (C.Constr(0, (C.i(42), C.i(3))), True),
         (C.Constr(0, (C.i(0), C.i(3))), False)],
    ),
    (
        "multi-read",
        """MOVE D-AMOUNT OF D-DATUM TO WS-SUM
           ADD D-OTHER OF D-DATUM TO WS-SUM
           ADD D-AMOUNT OF D-DATUM TO WS-SUM
           IF WS-SUM IS EQUAL TO 87 ACCEPT ELSE REJECT BECAUSE "sum" END-IF.""",
        [(C.Constr(0, (C.i(42), C.i(3))), True),
         (C.Constr(0, (C.i(42), C.i(4))), False),
         (None, False)],
    ),
    (
        "skipped-branch-read",
        """MOVE 7 TO WS-SUM
           IF WS-SUM IS EQUAL TO 7
               MOVE 1 TO WS-SUM
           ELSE
               MOVE D-AMOUNT OF D-DATUM TO WS-SUM
           END-IF
           IF WS-SUM IS EQUAL TO 1 ACCEPT ELSE REJECT BECAUSE "branch" END-IF.""",
        [(None, True),
         (C.Constr(0, (C.i(42), C.i(3))), True)],
    ),
    (
        "guard-then-multi-read",
        """IF D-DATUM IS OMITTED REJECT BECAUSE "absent" END-IF
           MOVE D-AMOUNT OF D-DATUM TO WS-SUM
           ADD D-OTHER OF D-DATUM TO WS-SUM
           IF WS-SUM IS EQUAL TO 45 ACCEPT ELSE REJECT BECAUSE "sum" END-IF.""",
        [(C.Constr(0, (C.i(42), C.i(3))), True),
         (None, False)],
    ),
    (
        "halting-prefix",
        """ACCEPT.
           MOVE D-AMOUNT OF D-DATUM TO WS-SUM.""",
        [(None, True)],
    ),
    (
        "malformed-present",
        """MOVE D-AMOUNT OF D-DATUM TO WS-SUM
           IF WS-SUM IS EQUAL TO 42 ACCEPT ELSE REJECT BECAUSE "sum" END-IF.""",
        [(C.Constr(0, (C.i(42),)), False),
         (C.Constr(1, ()), False)],
    ),
]


def argument(datum):
    info = C.spending_script_info(b"a" * 32, 0, datum)
    ctx = V.ctx(
        inputs=[V.txin(V.txout(V.addr_script(V.SCRIPT_HASH), 5000))],
        rng=C.interval_closed_from(1),
        redeemer=C.Constr(0, ()),
        info=info,
    )
    return C.render_arg(ctx)


def check(cli, directory):
    count = 0
    for name, body, contexts in CASES:
        src = directory / (name + ".cabol")
        src.write_text(
            PREFIX + "           " + body
            + "\n       END CONTRACT CIR-DATUMPERF-TEST.\n")
        for level in ("-O1", "-O3"):
            out = directory / f"{name}-cardano-ir{level}.uplc"
            subprocess.run(
                [cli, "compile", "--backend=cardano-ir", level,
                 str(src), "-o", str(out)],
                check=True, timeout=60, capture_output=True, text=True)
            for index, (datum, accept) in enumerate(contexts):
                run = subprocess.run(
                    ["pluc", "--timeout", "20", str(out),
                     "--arg", argument(datum)],
                    text=True, capture_output=True, timeout=30)
                if run.returncode != (0 if accept else 6) or (
                        accept and "(con unit ())" not in run.stdout):
                    raise RuntimeError(
                        f"{out.name} case {index} expected accept={accept}, "
                        f"got {run.returncode} {run.stdout} {run.stderr}")
                count += 1
    print(f"PASS {count} optional datum checks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cabol", default=ROOT / "_build/default/src/cabol.exe")
    parser.add_argument("--work", type=Path, default=None)
    args = parser.parse_args()
    if args.work:
        args.work.mkdir(parents=True, exist_ok=True)
        check(args.cabol, args.work)
    else:
        with tempfile.TemporaryDirectory() as tmp:
            check(args.cabol, Path(tmp))
