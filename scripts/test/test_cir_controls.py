"""Focused differential checks: loop / PERFORM THRU / SEARCH / implicit
WORKING-STORAGE binding in the opt-in Cardano IR backend vs legacy CPS.

Synthetic cases are decided only by WORKING-STORAGE state, so the
expected verdict follows from COBOL semantics alone and both backends
run on the same spending context. Every case asserts legacy == expected
and cardano-ir == expected (accept and reject directions). The six
corpus contracts named below must additionally compile (not fall back)
on cardano-ir and on legacy. Precise refusals are pinned: assignment to
or PERFORM VARYING over a LINKAGE field must not compile on cardano-ir.

Usage:
  CABOL_CIR_CLI=/path/to/cabol CABOL_PLUC=/path/to/pluc \
      python3 scripts/test/test_cir_controls.py
Without CABOL_CIR_CLI the public _build/default/src/cabol.exe is used;
The evaluator defaults to the pinned pluc.
"""
from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from test_cabol_cir_parity import (classify_eval, exe_for_backend,
                                 resolve_cli, resolve_legacy_cli,
                                 resolve_pluc)

REPO = Path(__file__).resolve().parents[2]
CLI = resolve_cli()
PLUC = resolve_pluc()


# Default spending ScriptContext arg (scripts/cost/contexts.py
# spending_context(), inlined so this file stands alone in a sparse tree).
ARG = ("(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
       "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], "
       "Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], "
       "B #7474747474747474747474747474747474747474747474747474747474747474, "
       "Map [], List [], Constr 1 [], Constr 1 []], I 0, "
       "Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))")

TEMPLATE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. T-CONTROLS.
       AUTHOR. "PROBE".
       DATE-WRITTEN. "2026-12-13".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-VARS.
          05 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-Y PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-FOUND PIC S9(18) USAGE COMP-5 VALUE 0.
       01 WS-TABLE.
          05 NUMS PIC S9(18) USAGE COMP-5 OCCURS 4 TIMES VALUE ZERO.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-PARA.
{body}
{extra}
       END CONTRACT T-CONTROLS.
"""

LINKAGE_TEMPLATE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. T-LINK.
       AUTHOR. "PROBE".
       DATE-WRITTEN. "2026-12-13".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 LINK-DATUM.
             15 MAX-COUNT PIC 9(10).
             15 TOTAL PIC 9(10).
       PROCEDURE DIVISION.
       MAIN-PARA.
{body}
       END CONTRACT T-LINK.
"""


def verdict_if(cond):
    return (f"           IF {cond}\n"
            "               ACCEPT\n"
            "           ELSE\n"
            '               REJECT BECAUSE "NO"\n'
            "           END-IF.")


def compile_route(route, source, out, extra_args=()):
    out.unlink(missing_ok=True)
    exe = exe_for_backend(CLI, resolve_legacy_cli() if route == "legacy-cps" else None, route)
    cmd = [str(exe), "compile", "--backend=" + route, *extra_args, str(source), "-o", str(out)]
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=90)
    except subprocess.TimeoutExpired:
        return "compile_error", "timeout"
    err = (p.stderr or "") + (p.stdout or "")
    if p.returncode != 0:
        return ("fallback" if "CBL-CIR-FALLBACK" in err else "compile_error"), err
    if out.is_file() and out.stat().st_size > 0:
        return "ok", ""
    return "compile_error", err


def evaluate(uplc):
    try:
        p = subprocess.run([PLUC, "--timeout", "60", str(uplc), "--arg", ARG],
                           capture_output=True, text=True, timeout=90)
    except subprocess.TimeoutExpired:
        return "evaluator_error"
    return classify_eval(p.returncode, p.stdout)


# (name, body, extra_paragraphs, expected_verdict)
CASES = [
    ("implicit-varying-nested", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
               ADD I TO WS-Y
           END-PERFORM
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
               PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
                   ADD J TO WS-X
               END-PERFORM
           END-PERFORM
""" + verdict_if("WS-Y IS EQUAL TO 10 AND WS-X IS EQUAL TO 18"), "", "ACCEPT"),
    ("implicit-varying-rejects", """           MOVE 0 TO WS-X
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
               ADD I TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 9"), "", "REJECT"),
    ("perform-thru", """           MOVE 0 TO WS-X
           PERFORM STEP-1 THRU STEP-3
""" + verdict_if("WS-X IS EQUAL TO 6"),
     """       STEP-1.
           ADD 1 TO WS-X.
       STEP-2.
           ADD 2 TO WS-X.
       STEP-3.
           ADD 3 TO WS-X.""", "ACCEPT"),
    ("perform-thru-rejects", """           MOVE 0 TO WS-X
           PERFORM STEP-1 THRU STEP-3
""" + verdict_if("WS-X IS EQUAL TO 5"),
     """       STEP-1.
           ADD 1 TO WS-X.
       STEP-2.
           ADD 2 TO WS-X.
       STEP-3.
           ADD 3 TO WS-X.""", "REJECT"),
    ("search-found", """           MOVE 7 TO NUMS(1)
           MOVE 11 TO NUMS(2)
           MOVE 13 TO NUMS(3)
           MOVE 17 TO NUMS(4)
           MOVE 0 TO WS-FOUND
           SEARCH NUMS
               WHEN NUMS(NUMS_IDX) = 13
                   MOVE 1 TO WS-FOUND
           END-SEARCH
""" + verdict_if("WS-FOUND IS EQUAL TO 1"), "", "ACCEPT"),
    ("search-not-found-at-end", """           MOVE 7 TO NUMS(1)
           MOVE 11 TO NUMS(2)
           MOVE 13 TO NUMS(3)
           MOVE 17 TO NUMS(4)
           MOVE 0 TO WS-FOUND
           SEARCH NUMS
               AT END
                   MOVE 2 TO WS-FOUND
               WHEN NUMS(NUMS_IDX) = 99
                   MOVE 1 TO WS-FOUND
           END-SEARCH
""" + verdict_if("WS-FOUND IS EQUAL TO 2"), "", "ACCEPT"),
    ("search-all-found", """           MOVE 5 TO NUMS(1)
           MOVE 10 TO NUMS(2)
           MOVE 15 TO NUMS(3)
           MOVE 20 TO NUMS(4)
           MOVE 0 TO WS-FOUND
           SEARCH ALL NUMS
               WHEN NUMS(NUMS_IDX) = 15
                   MOVE 1 TO WS-FOUND
           END-SEARCH
""" + verdict_if("WS-FOUND IS EQUAL TO 1"), "", "ACCEPT"),
    ("search-first-match-wins", """           MOVE 7 TO NUMS(1)
           MOVE 11 TO NUMS(2)
           MOVE 13 TO NUMS(3)
           MOVE 17 TO NUMS(4)
           MOVE 0 TO WS-FOUND
           SEARCH NUMS
               WHEN NUMS(NUMS_IDX) = 11
                   MOVE 1 TO WS-FOUND
               WHEN NUMS(NUMS_IDX) = 11
                   MOVE 2 TO WS-FOUND
           END-SEARCH
""" + verdict_if("WS-FOUND IS EQUAL TO 1"), "", "ACCEPT"),
    ("implicit-ws-binding", """           MOVE 40 TO MY-TEMP-VAR
           ADD 2 TO MY-TEMP-VAR
           MOVE 950 TO CURRENT-TIME
""" + verdict_if("MY-TEMP-VAR IS EQUAL TO 42 AND CURRENT-TIME IS EQUAL TO 950"), "", "ACCEPT"),
    ("implicit-ws-rejects", """           MOVE 40 TO MY-TEMP-VAR
           ADD 2 TO MY-TEMP-VAR
""" + verdict_if("MY-TEMP-VAR IS EQUAL TO 41"), "", "REJECT"),
]

REAL_CONTRACTS = ["loop_test", "simple_loop", "perform_thru_test",
                  "search_test", "search_all_test", "source_vars"]


class CirControlsTest(unittest.TestCase):
    def check_case(self, name, body, extra, expected):
        src_text = TEMPLATE.format(body=body, extra=extra)
        with tempfile.TemporaryDirectory(prefix="cir-controls-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(src_text)
            verdicts = {}
            for route in ("legacy-cps", "cardano-ir"):
                cls, err = compile_route(route, src, d / f"{route}.uplc")
                self.assertEqual(cls, "ok", f"{name}: {route} class={cls}: {err[-300:]}")
                verdicts[route] = evaluate(d / f"{route}.uplc")
            self.assertEqual(verdicts["legacy-cps"], expected, f"{name}: legacy={verdicts['legacy-cps']}")
            self.assertEqual(verdicts["cardano-ir"], expected, f"{name}: cir={verdicts['cardano-ir']}")
            if expected == "REJECT":
                self.assertNotEqual(verdicts["cardano-ir"], "ACCEPT", name)

    def test_real_contracts_compile_both_routes(self):
        with tempfile.TemporaryDirectory(prefix="cir-controls-real-") as td:
            d = Path(td)
            for name in REAL_CONTRACTS:
                src = REPO / "test" / "contracts" / f"{name}.cabol"
                self.assertTrue(src.is_file(), name)
                for route in ("legacy-cps", "cardano-ir"):
                    cls, err = compile_route(route, src, d / f"{name}-{route}.uplc",
                                             ["-O1", "-I", str(REPO / "copybooks")])
                    self.assertEqual(cls, "ok", f"{name}: {route} class={cls}: {err[-300:]}")

    def test_linkage_assignment_refused(self):
        with tempfile.TemporaryDirectory(prefix="cir-controls-link-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(LINKAGE_TEMPLATE.format(body="           MOVE 1 TO TOTAL\n           ACCEPT."))
            cls, _err = compile_route("cardano-ir", src, d / "cir.uplc")
            self.assertNotEqual(cls, "ok", "cardano-ir accepted assignment to LINKAGE field")

    def test_varying_over_linkage_refused(self):
        with tempfile.TemporaryDirectory(prefix="cir-controls-link-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(LINKAGE_TEMPLATE.format(body="""           PERFORM VARYING TOTAL FROM 1 BY 1 UNTIL TOTAL > 3
               ADD 1 TO WS-X
           END-PERFORM
           ACCEPT."""))
            cls, _err = compile_route("cardano-ir", src, d / "cir.uplc")
            self.assertNotEqual(cls, "ok", "cardano-ir accepted PERFORM VARYING over LINKAGE field")


def _make(name, body, extra, expected):
    def test(self):
        self.check_case(name, body, extra, expected)
    test.__name__ = "test_" + name
    return test


for _name, _body, _extra, _expected in CASES:
    setattr(CirControlsTest, "test_" + _name, _make(_name, _body, _extra, _expected))


if __name__ == "__main__":
    if not CLI or not Path(CLI).is_file():
        print(f"cabol CLI not found at {CLI}; set CABOL_CIR_CLI", file=sys.stderr)
        sys.exit(2)
    if not PLUC or not Path(PLUC).is_file():
        print(f"pluc not found ({PLUC}); set CABOL_PLUC", file=sys.stderr)
        sys.exit(2)
    try:
        resolve_legacy_cli()
    except ValueError as e:
        print(f"legacy CLI not found: {e}", file=sys.stderr)
        sys.exit(2)
    unittest.main(verbosity=1)
