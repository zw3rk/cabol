#!/usr/bin/env python3
"""Focused regressions for EXIT PERFORM / EXIT PERFORM CYCLE on the
cardano-ir route (src/cabol_cir/cabol_cir.ml scoped loop control).

Each synthetic program is compiled through BOTH routes at O1 and O3 and
executed with the pinned pluc; verdicts must agree with the COBOL
semantics pinned by test/reg_CBL44_perform_control.ml (lane 44):
EXIT PERFORM ends the innermost enclosing inline loop at once with
the current state (no later statement of the iteration runs);
EXIT PERFORM CYCLE skips the rest of the iteration and continues
with the next one (VARYING step / TIMES next trip / UNTIL re-test).
Shapes covered: PERFORM ... TIMES (incl. a dynamic count, never
unrolled), PERFORM VARYING, PERFORM UNTIL, WITH TEST AFTER for
UNTIL and VARYING, nested loops (inner EXIT/CYCLE binds the inner
loop only; EXIT after a nested loop binds the outer), nested IF /
EVALUATE arms, SEARCH arms, NOT ON SIZE ERROR arms, and halting
(ACCEPT/GOBACK/REJECT) interacting with loop control.

Negative CLI cases (bare EXIT / CYCLE outside any inline loop, EXIT
in a PERFORMed paragraph, CYCLE in a MAP loop) must be refused on
the cardano-ir route. The real corpus contract
test/contracts/exit_perform_test.cabol must compile (not
CBL-CIR-FALLBACK) on cardano-ir at O1/O3 and agree at runtime.

Usage:
  timeout 900 python3 scripts/test/test_cir_loop.py [--cabol PATH]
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

APPROVED_PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
COPYBOOKS = REPO / "copybooks"

TMPL = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. LOOP-EXIT-REGRESSION.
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
       01 WS-INNER PIC S9(18) USAGE IS COMP-5.
       01 WS-EXTRA PIC S9(18) USAGE IS COMP-5.
       01 NUMS PIC 9(5) OCCURS 3 TIMES VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
{BODY}
           ACCEPT.
       END CONTRACT LOOP-EXIT-REGRESSION.
"""

# (name, body, expected verdict on both routes)
CASES = [
    (
        "times_exit",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM 5 TIMES
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 10 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 3
               REJECT BECAUSE "TIMES EXIT COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 20
               REJECT BECAUSE "TIMES EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "times_cycle",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM 5 TIMES
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM CYCLE END-IF
               ADD 10 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 5
               REJECT BECAUSE "TIMES CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 40
               REJECT BECAUSE "TIMES CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "times_dynamic_exit",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           MOVE 9 TO WS-LIMIT.
           PERFORM WS-LIMIT TIMES
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 10 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 20
               REJECT BECAUSE "DYNAMIC TIMES EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "varying_exit",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               IF WS-OUTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF WS-OUTER IS NOT EQUAL TO 3
               REJECT BECAUSE "VARYING EXIT COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 2
               REJECT BECAUSE "VARYING EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "varying_cycle",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               IF WS-OUTER IS EQUAL TO 3 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF WS-OUTER IS NOT EQUAL TO 6
               REJECT BECAUSE "VARYING CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 4
               REJECT BECAUSE "VARYING CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "varying_cycle_last",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               IF WS-OUTER IS EQUAL TO 3 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 2
               REJECT BECAUSE "VARYING CYCLE LAST TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "until_exit",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 10
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 2
               REJECT BECAUSE "UNTIL EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "until_cycle",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 5
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 6
               REJECT BECAUSE "UNTIL CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 5
               REJECT BECAUSE "UNTIL CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "nested_inner_exit",
        """           MOVE 0 TO TOTAL.
           MOVE 0 TO WS-EXTRA.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               PERFORM VARYING WS-INNER FROM 1 BY 1 UNTIL WS-INNER > 5
                   IF WS-INNER IS EQUAL TO 2 EXIT PERFORM END-IF
                   ADD 1 TO TOTAL
               END-PERFORM
               ADD 10 TO TOTAL
               ADD 100 TO WS-EXTRA
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 33
               REJECT BECAUSE "NESTED INNER EXIT TOTAL WRONG"
           END-IF
           IF WS-EXTRA IS NOT EQUAL TO 300
               REJECT BECAUSE "NESTED INNER EXIT EXTRA WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "nested_inner_cycle",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               PERFORM VARYING WS-INNER FROM 1 BY 1
                       UNTIL WS-INNER > 5
                   IF WS-INNER IS EQUAL TO 2 EXIT PERFORM CYCLE END-IF
                   ADD 1 TO TOTAL
               END-PERFORM
               ADD 10 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 42
               REJECT BECAUSE "NESTED INNER CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "outer_exit_after_inner",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               PERFORM 2 TIMES
                   ADD 1 TO TOTAL
               END-PERFORM
               IF WS-OUTER IS EQUAL TO 2 EXIT PERFORM END-IF
               ADD 100 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 104
               REJECT BECAUSE "OUTER EXIT AFTER INNER TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "nested_if_exit",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 10
               ADD 1 TO COUNTER
               IF COUNTER > 1
                   IF COUNTER IS EQUAL TO 3 EXIT PERFORM END-IF
                   ADD 10 TO TOTAL
               END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 12
               REJECT BECAUSE "NESTED IF EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "evaluate_exit",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               EVALUATE WS-OUTER
                   WHEN 3 EXIT PERFORM
                   WHEN OTHER ADD 1 TO TOTAL
               END-EVALUATE
               ADD 10 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 22
               REJECT BECAUSE "EVALUATE EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "evaluate_cycle",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               EVALUATE WS-OUTER
                   WHEN 3 EXIT PERFORM CYCLE
                   WHEN OTHER ADD 1 TO TOTAL
               END-EVALUATE
               ADD 10 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 44
               REJECT BECAUSE "EVALUATE CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "search_at_end_exit",
        """           MOVE 0 TO TOTAL.
           MOVE 0 TO WS-EXTRA.
           MOVE 7 TO NUMS(2).
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               ADD 1 TO TOTAL
               SEARCH NUMS
                   AT END EXIT PERFORM
                   WHEN NUMS(NUMS_IDX) IS EQUAL TO 99
                       ADD 10 TO WS-EXTRA
               END-SEARCH
               ADD 100 TO TOTAL
               ADD 1000 TO WS-EXTRA
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 1
               REJECT BECAUSE "SEARCH AT END EXIT TOTAL WRONG"
           END-IF
           IF WS-EXTRA IS NOT EQUAL TO 0
               REJECT BECAUSE "SEARCH AT END EXIT EXTRA WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "search_when_cycle",
        """           MOVE 0 TO TOTAL.
           MOVE 0 TO WS-EXTRA.
           MOVE 7 TO NUMS(2).
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               ADD 1 TO TOTAL
               SEARCH NUMS
                   AT END ADD 10 TO WS-EXTRA
                   WHEN NUMS(NUMS_IDX) IS EQUAL TO 99
                       EXIT PERFORM CYCLE
               END-SEARCH
               ADD 100 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 303
               REJECT BECAUSE "SEARCH WHEN CYCLE TOTAL WRONG"
           END-IF
           IF WS-EXTRA IS NOT EQUAL TO 30
               REJECT BECAUSE "SEARCH WHEN CYCLE EXTRA WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "not_on_size_error_exit",
        """           MOVE 0 TO TOTAL.
           MOVE 0 TO WS-EXTRA.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 3
               ADD 1 TO TOTAL
                   NOT ON SIZE ERROR EXIT PERFORM
               END-ADD
               ADD 10 TO WS-EXTRA
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 1
               REJECT BECAUSE "SIZE ERROR EXIT TOTAL WRONG"
           END-IF
           IF WS-EXTRA IS NOT EQUAL TO 0
               REJECT BECAUSE "SIZE ERROR EXIT EXTRA WRONG"
           END-IF
           IF WS-OUTER IS NOT EQUAL TO 1
               REJECT BECAUSE "SIZE ERROR EXIT COUNTER WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "halt_after_exit_loop",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 10
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF TOTAL IS EQUAL TO 2 GOBACK END-IF.
           REJECT BECAUSE "HALT AFTER LOOP DID NOT WIN"
           ACCEPT.""",
        "ACCEPT",
    ),
    (
        "reject_after_exit_arm",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM 5 TIMES
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 2 EXIT PERFORM END-IF
               IF COUNTER IS EQUAL TO 2
                   REJECT BECAUSE "REACHED PAST EXIT"
               END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 2
               REJECT BECAUSE "REJECT ARM COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 1
               REJECT BECAUSE "REJECT ARM TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "test_after_until_cycle",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM WITH TEST AFTER UNTIL COUNTER > 3
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 2 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 4
               REJECT BECAUSE "TEST AFTER UNTIL CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 3
               REJECT BECAUSE "TEST AFTER UNTIL CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "test_after_varying_cycle",
        """           MOVE 0 TO TOTAL.
           PERFORM WITH TEST AFTER VARYING WS-OUTER FROM 1 BY 1
                   UNTIL WS-OUTER > 3
               IF WS-OUTER IS EQUAL TO 2 EXIT PERFORM CYCLE END-IF
               ADD WS-OUTER TO TOTAL
           END-PERFORM.
           IF WS-OUTER IS NOT EQUAL TO 4
               REJECT BECAUSE "TEST AFTER VARYING CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 8
               REJECT BECAUSE "TEST AFTER VARYING CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "test_after_varying_exit",
        """           MOVE 0 TO TOTAL.
           PERFORM WITH TEST AFTER VARYING WS-OUTER FROM 1 BY 1
                   UNTIL WS-OUTER > 5
               IF WS-OUTER IS EQUAL TO 3 EXIT PERFORM END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF WS-OUTER IS NOT EQUAL TO 3
               REJECT BECAUSE "TEST AFTER VARYING EXIT COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 2
               REJECT BECAUSE "TEST AFTER VARYING EXIT TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "exit_and_cycle_both",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM UNTIL COUNTER > 10
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 2 EXIT PERFORM CYCLE END-IF
               IF COUNTER IS EQUAL TO 4 EXIT PERFORM END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF COUNTER IS NOT EQUAL TO 4
               REJECT BECAUSE "EXIT+CYCLE COUNTER WRONG"
           END-IF
           IF TOTAL IS NOT EQUAL TO 2
               REJECT BECAUSE "EXIT+CYCLE TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "never_taken_both",
        """           MOVE 0 TO TOTAL.
           PERFORM VARYING WS-OUTER FROM 1 BY 1 UNTIL WS-OUTER > 5
               IF WS-OUTER IS EQUAL TO 99 EXIT PERFORM END-IF
               IF WS-OUTER IS EQUAL TO 98 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 5
               REJECT BECAUSE "NEVER TAKEN TOTAL WRONG"
           END-IF.""",
        "ACCEPT",
    ),
    (
        "wrong_total_rejects",
        """           MOVE 0 TO COUNTER.
           MOVE 0 TO TOTAL.
           PERFORM 5 TIMES
               ADD 1 TO COUNTER
               IF COUNTER IS EQUAL TO 3 EXIT PERFORM CYCLE END-IF
               ADD 10 TO TOTAL
           END-PERFORM.
           IF TOTAL IS NOT EQUAL TO 41
               REJECT BECAUSE "EXPECTED TOTAL MISMATCH"
           END-IF.""",
        "REJECT",
    ),
]

# (name, body, refused substring on cardano-ir)
NEGATIVE_BODIES = [
    (
        "exit_outside_loop",
        """           IF WS-LIMIT IS EQUAL TO 0 EXIT PERFORM END-IF.""",
        "EXIT PERFORM",
    ),
    (
        "cycle_outside_loop",
        """           IF WS-LIMIT IS EQUAL TO 0 EXIT PERFORM CYCLE END-IF.""",
        "EXIT PERFORM CYCLE",
    ),
]

MAP_TMPL = TMPL.replace(
    "       01 NUMS PIC 9(5) OCCURS 3 TIMES VALUE 0.\n",
    "       01 NUMS PIC 9(5) OCCURS 3 TIMES VALUE 0.\n"
    "       01 WS-KEY PIC S9(18) USAGE IS COMP-5.\n"
    "       01 WS-VAL PIC S9(18) USAGE IS COMP-5.\n",
).replace(
    "       05 SCRIPT-INFO.\n",
    "       05 SCRIPT-INFO.\n       10 D-DATUM.\n"
    "          15 WS-MAP MAP-OF INTEGER TO INTEGER.\n",
)

NEGATIVE_MAP = (
    "cycle_in_map_loop",
    """           PERFORM VARYING WS-KEY, WS-VAL IN WS-MAP
               IF WS-VAL IS EQUAL TO 5 EXIT PERFORM CYCLE END-IF
               ADD 1 TO TOTAL
           END-PERFORM.""",
    "EXIT PERFORM CYCLE",
)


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
    rc, out, err = run(cmd, 240)
    return rc, out + err


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=os.environ.get("CABOL_CIR_CLI", ""))
    ap.add_argument("--pluc", default=os.environ.get("CABOL_PLUC", APPROVED_PLUC))
    ap.add_argument("--legacy-cabol")
    args = ap.parse_args()
    from test_cabol_cir_parity import resolve_legacy_cli
    legacy = resolve_legacy_cli(args.legacy_cabol)
    cli = args.cabol or str(REPO / "_build/default/src/cabol.exe")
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
    with tempfile.TemporaryDirectory(prefix="cir-loop-") as td:
        td = Path(td)
        for name, body, expect in CASES:
            src = td / f"{name}.cabol"
            src.write_text(TMPL.format(BODY=body))
            for route in ("legacy-cps", "cardano-ir"):
                for level in (1, 3):
                    uplc = td / f"{name}-{route}-O{level}.uplc"
                    rc, err = compile_route(legacy if route == "legacy-cps" else cli, route, level, src, uplc)
                    if rc != 0:
                        tail = err.strip().splitlines()[-1:] or ["<no stderr>"]
                        check(f"{name} {route} O{level} compile({tail[0][:120]})", "FAIL", "ok")
                        continue
                    check(f"{name} {route} O{level}", verdict(pluc, uplc, arg0), expect)

        # Negative CLI cases: cardano-ir must refuse, naming the construct.
        negatives = [(n, TMPL.format(BODY=b), sub) for n, b, sub in NEGATIVE_BODIES]
        negatives.append((NEGATIVE_MAP[0], MAP_TMPL.format(BODY=NEGATIVE_MAP[1]), NEGATIVE_MAP[2]))
        para_body = """           MOVE 0 TO COUNTER.
           PERFORM UNTIL COUNTER > 5
               ADD 1 TO COUNTER
               PERFORM BUMP-PARA
               ADD 1 TO TOTAL
           END-PERFORM."""
        para_src = TMPL.format(BODY=para_body).replace(
            "           ACCEPT.\n       END CONTRACT LOOP-EXIT-REGRESSION.\n",
            "           ACCEPT.\n       BUMP-PARA.\n"
            "           EXIT PERFORM.\n"
            "       END CONTRACT LOOP-EXIT-REGRESSION.\n",
        )
        negatives.append(("exit_in_performed_para", para_src, "EXIT PERFORM"))
        for name, text, sub in negatives:
            src = td / f"{name}.cabol"
            src.write_text(text)
            for level in (1, 3):
                uplc = td / f"{name}-cardano-ir-O{level}.uplc"
                rc, err = compile_route(cli, "cardano-ir", level, src, uplc)
                got = "refused" if rc != 0 and sub in err else f"rc={rc}"
                check(f"{name} cardano-ir O{level} refused({sub!r})", got, "refused")

        # Real corpus contracts: must lower on cardano-ir and agree at runtime.
        real = REPO / "test/contracts/exit_perform_test.cabol"
        for route in ("legacy-cps", "cardano-ir"):
            for level in (1, 3):
                uplc = td / f"real-{route}-O{level}.uplc"
                rc, err = compile_route(legacy if route == "legacy-cps" else cli, route, level, real, uplc)
                if rc != 0:
                    check(f"exit_perform_test {route} O{level} compile", "FAIL", "ok")
                    continue
                check(f"exit_perform_test {route} O{level}", verdict(pluc, uplc, arg0), "ACCEPT")

    print(f"[cir-loop] failures={len(failures)}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
