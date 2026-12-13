#!/usr/bin/env python3
"""Focused regressions for inline PERFORM UNTIL / WITH TEST AFTER on the
opt-in cardano-ir route (src/cabol_cir/cabol_cir.ml perform_until_ss).

Each synthetic program is compiled through BOTH routes at O1 and O3 and
executed with the pinned pluc; verdicts must agree. The diverging case
asserts the cardano-ir route fails closed (REJECT) instead of silently
truncating the loop and falling through to ACCEPT. The real corpus
contract test/contracts/perform_until_test.cabol must compile (not
CBL-CIR-FALLBACK) on the cardano-ir route at O1/O3 and agree at runtime.

Usage:
  timeout 900 python3 scripts/test/test_cir_until.py [--cabol PATH]
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))

import contexts as C  # noqa: E402
sys.path.insert(0, str(REPO / "scripts/test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402

APPROVED_PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
COPYBOOKS = REPO / "copybooks"

TMPL = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. UNTIL-REGRESSION.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 COUNTER PIC S9(18) USAGE IS COMP-5.
       01 TOTAL   PIC S9(18) USAGE IS COMP-5.
       01 WS-DONE PIC S9(18) USAGE IS COMP-5.
       01 WS-LIMIT PIC S9(18) USAGE IS COMP-5.
       01 WS-OUTER PIC S9(18) USAGE IS COMP-5.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
{BODY}
           ACCEPT.
       END CONTRACT UNTIL-REGRESSION.
"""

# (name, body, expected verdict on both routes)
CASES = [
    (
        "counter_gt",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 10
               REJECT BECAUSE "TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "zero_trip",
        """           MOVE 5 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 5
               REJECT BECAUSE "ZERO TRIP CHANGED COUNTER"
           END-IF
           IF TOTAL IS NOT EQUAL TO 0
               REJECT BECAUSE "ZERO TRIP CHANGED TOTAL"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "test_after_once",
        """           MOVE 5 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM WITH TEST AFTER UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 6
               REJECT BECAUSE "TEST AFTER COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 6
               REJECT BECAUSE "TEST AFTER TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "test_after_multi",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM WITH TEST AFTER UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 10
               REJECT BECAUSE "TEST AFTER TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "flag_loop",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           MOVE 0 TO WS-DONE.
           PERFORM UNTIL WS-DONE IS EQUAL TO 1
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
               IF COUNTER IS EQUAL TO 4
                   MOVE 1 TO WS-DONE
               END-IF
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 10
               REJECT BECAUSE "FLAG TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "decreasing",
        """           MOVE 4 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER < 1
               ADD COUNTER TO TOTAL
               SUBTRACT 1 FROM COUNTER
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 10
               REJECT BECAUSE "DECREASING TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "dynamic_bound",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           MOVE 3 TO WS-LIMIT.
           PERFORM UNTIL COUNTER > WS-LIMIT
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
               IF COUNTER IS EQUAL TO 2
                   MOVE 10 TO WS-LIMIT
               END-IF
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 66
               REJECT BECAUSE "DYNAMIC BOUND TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "nested_until",
        """           MOVE 0 TO WS-OUTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL WS-OUTER > 2
               ADD 1 TO WS-OUTER
               MOVE 0 TO COUNTER
               PERFORM UNTIL COUNTER > 2
                   ADD 1 TO COUNTER
                   ADD 1 TO TOTAL
               END-PERFORM
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 9
               REJECT BECAUSE "NESTED TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "wrong_total_rejects",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               ADD COUNTER TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 11
               REJECT BECAUSE "EXPECTED TOTAL MISMATCH"
           END-IF.""",
        "REJECT",
    ),
]

DIVERGING_BODY = """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 3
               ADD 1 TO TOTAL
           END-PERFORM."""


def run(cmd, timeout=180):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout or "", p.stderr or ""
    except subprocess.TimeoutExpired as e:
        return None, "", f"timeout after {timeout}s: {e}"


def verdict(pluc, uplc, arg):
    rc, out, err = run([pluc, "--timeout", "60", str(uplc), "--arg", arg], 120)
    if rc is None:
        return "timeout"
    if rc == 0:
        return "ACCEPT" if "(con unit ())" in " ".join(out.split()) else "evaluator_error"
    if rc == 6:
        return "REJECT"
    return f"evaluator_error(rc={rc},{err.strip().splitlines()[-1:]})"


def compile_route(cli, route, level, source, uplc):
    cmd = [cli, "compile", "-I", str(COPYBOOKS), "--backend=" + route, f"-O{level}",
           str(source), "-o", str(uplc)]
    rc, _out, err = run(cmd, 240)
    return rc, err


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=os.environ.get("CABOL_CIR_CLI", ""))
    ap.add_argument("--pluc", default=os.environ.get("CABOL_PLUC", APPROVED_PLUC))
    add_legacy_argument(ap)
    args = ap.parse_args()
    cli = args.cabol or str(REPO / "_build/default/src/cabol.exe")
    try:
        legacy = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        print(f"FAIL {e}")
        return 1
    pluc = args.pluc
    if not Path(cli).is_file():
        print(f"FAIL cabol CLI not found: {cli}")
        return 1
    if not Path(pluc).is_file():
        print(f"FAIL pluc not found: {pluc}")
        return 1

    failures = []

    def check(label, got, want):
        status = "ok" if got == want else "FAIL"
        print(f"{status} {label}: got={got} want={want}")
        if got != want:
            failures.append(label)

    arg0 = C.render_arg(C.spending_context(datum=C.i(0)))
    with tempfile.TemporaryDirectory(prefix="cir-until-") as td:
        td = Path(td)
        for name, body, expect in CASES:
            src = td / f"{name}.cabol"
            src.write_text(TMPL.format(BODY=body))
            for route in ("legacy-cps", "cardano-ir"):
                for level in (1, 3):
                    uplc = td / f"{name}-{route}-O{level}.uplc"
                    rc, err = compile_route(exe_for_backend(cli, legacy, route), route, level, src, uplc)
                    if rc != 0:
                        check(f"{name} {route} O{level} compile", err.strip().splitlines()[-1:] and "FAIL", "ok")
                        continue
                    check(f"{name} {route} O{level}", verdict(pluc, uplc, arg0), expect)

        # Diverging loop: legacy never terminates; CIR must fail closed.
        src = td / "diverging.cabol"
        src.write_text(TMPL.format(BODY=DIVERGING_BODY))
        for level in (1, 3):
            uplc = td / f"diverging-cardano-ir-O{level}.uplc"
            rc, err = compile_route(cli, "cardano-ir", level, src, uplc)
            if rc != 0:
                check(f"diverging cardano-ir O{level} compile", "FAIL", "ok")
                continue
            check(f"diverging cardano-ir O{level} (fail-closed)", verdict(pluc, uplc, arg0), "REJECT")

        # Real corpus contract: must lower on cardano-ir and agree at runtime.
        real = REPO / "test/contracts/perform_until_test.cabol"
        arg3 = C.render_arg(C.spending_context(datum=C.Constr(0, (C.i(3),))))
        for route in ("legacy-cps", "cardano-ir"):
            for level in (1, 3):
                uplc = td / f"real-{route}-O{level}.uplc"
                rc, err = compile_route(exe_for_backend(cli, legacy, route), route, level, real, uplc)
                if rc != 0:
                    check(f"perform_until_test {route} O{level} compile", "FAIL", "ok")
                    continue
                check(f"perform_until_test {route} O{level}", verdict(pluc, uplc, arg3), "ACCEPT")

    print(f"[cir-until] failures={len(failures)}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
