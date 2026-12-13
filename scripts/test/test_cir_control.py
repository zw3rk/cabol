"""Standalone differential audit: control-flow lowering in the opt-in
Cardano IR backend (EXIT PERFORM, early ACCEPT/GOBACK and paragraph
returns, bounded-loop exhaustion) vs legacy CPS.

Scope: programs whose verdict is decided only by WORKING-STORAGE
counters (no ledger reads), so the expected verdict follows from
COBOL semantics alone and both backends run on the same spending
context. A cardano-ir fallback is an explicit refusal, never a
verdict mismatch; the cases marked GAP pin today's refusals
(EXIT in TIMES, EXIT PERFORM CYCLE, ACCEPT inside a loop body) as
"fallback or correct", so a future implementation must at least
stay correct. Any case where cardano-ir ACCEPTs a legacy-REJECT,
or REJECTs a legacy-ACCEPT, fails.

Usage:
  CABOL_CIR_CLI=/path/to/cabol python3 scripts/test/test_cir_control.py
Without CABOL_CIR_CLI the public _build/default/src/cabol.exe is
used. pluc comes from CABOL_PLUC or PATH.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts" / "cost"))
import contexts as C  # noqa: E402
sys.path.insert(0, str(REPO / "scripts" / "test"))
from test_cabol_cir_parity import exe_for_backend, resolve_legacy_cli  # noqa: E402


def resolve_cli() -> Path:
    env = os.environ.get("CABOL_CIR_CLI")
    if env:
        return Path(env)
    return REPO / "_build" / "default" / "src" / "cabol.exe"


CLI = resolve_cli()
PLUC = os.environ.get("CABOL_PLUC") or shutil.which("pluc")
ARG = C.render_arg(C.spending_context())

TEMPLATE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. T-CONTROL.
       AUTHOR. "PROBE".
       DATE-WRITTEN. "2026-12-12".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-VARS.
          05 WS-A PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-B PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-Y PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-Z PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-I PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-J PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-S PIC S9(18) USAGE COMP-5 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-PARA.
{body}
{extra}
       END CONTRACT T-CONTROL.
"""


def verdict_if(cond: str) -> str:
    return (f"           IF {cond}\n"
            "               ACCEPT\n"
            "           ELSE\n"
            '               REJECT BECAUSE "NO"\n'
            "           END-IF.")


# (name, body, extra_paragraphs, expected_legacy_verdict, cir_must_match)
# cir_must_match=False pins a known fail-closed refusal (GAP): CIR may
# fall back, but must never produce the wrong verdict.
CASES = [
    ("sanity-accept", "           ACCEPT.", "", "ACCEPT", True),
    ("sanity-reject", '           REJECT BECAUSE "NO".', "", "REJECT", True),

    # --- EXIT PERFORM -------------------------------------------------
    ("E1-exit-if-suffix", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               ADD 1 TO WS-X
               IF WS-I IS EQUAL TO 3
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 3 AND WS-Y IS EQUAL TO 20"), "", "ACCEPT", True),
    ("E2-exit-first", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               EXIT PERFORM
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 0"), "", "ACCEPT", True),
    ("E3-exit-evaluate", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               EVALUATE WS-I
                   WHEN 2
                       EXIT PERFORM
                   WHEN OTHER
                       ADD 1 TO WS-X
               END-EVALUATE
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 1 AND WS-Y IS EQUAL TO 10"), "", "ACCEPT", True),
    ("E4-inner-exit-only", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           MOVE 0 TO WS-Z
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
                   ADD 1 TO WS-Y
                   IF WS-J IS EQUAL TO 2
                       EXIT PERFORM
                   END-IF
                   ADD 100 TO WS-X
               END-PERFORM
               ADD 1 TO WS-Z
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 300 AND WS-Y IS EQUAL TO 6 AND WS-Z IS EQUAL TO 3"), "", "ACCEPT", True),
    ("E6-exit-until", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM UNTIL WS-X > 10
               ADD 1 TO WS-X
               IF WS-X IS EQUAL TO 3
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 3 AND WS-Y IS EQUAL TO 20"), "", "ACCEPT", True),
    ("E9-nested-if-exit", """           MOVE 0 TO WS-Y
           MOVE 0 TO WS-Z
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               IF WS-I > 0
                   IF WS-I IS EQUAL TO 2
                       EXIT PERFORM
                   END-IF
                   ADD 10 TO WS-Y
               END-IF
               ADD 100 TO WS-Z
           END-PERFORM
""" + verdict_if("WS-Y IS EQUAL TO 10 AND WS-Z IS EQUAL TO 100"), "", "ACCEPT", True),
    ("E10-outer-exit-after-inner", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 2
                   ADD 1 TO WS-Y
               END-PERFORM
               IF WS-I IS EQUAL TO 2
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 10 AND WS-Y IS EQUAL TO 4"), "", "ACCEPT", True),
    ("E11-two-branch-exits", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               ADD 1 TO WS-X
               IF WS-I IS EQUAL TO 2
                   EXIT PERFORM
               ELSE
                   IF WS-I IS EQUAL TO 4
                       EXIT PERFORM
                   END-IF
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 2 AND WS-Y IS EQUAL TO 10"), "", "ACCEPT", True),
    ("E12-exit-when-other", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               EVALUATE WS-I
                   WHEN 1
                       ADD 1 TO WS-X
                   WHEN OTHER
                       EXIT PERFORM
               END-EVALUATE
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 1 AND WS-Y IS EQUAL TO 10"), "", "ACCEPT", True),
    ("E14-exit-loop-in-para", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM P-LOOP
""" + verdict_if("WS-X IS EQUAL TO 2 AND WS-Y IS EQUAL TO 10"),
     """       P-LOOP.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               ADD 1 TO WS-X
               IF WS-I IS EQUAL TO 2
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM.""", "ACCEPT", True),
    ("E5-exit-times-gap", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM 3 TIMES
               ADD 1 TO WS-X
               IF WS-X IS EQUAL TO 2
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 2 AND WS-Y IS EQUAL TO 10"), "", "ACCEPT", False),
    ("E7-exit-cycle-gap", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM UNTIL WS-X > 4
               ADD 1 TO WS-X
               IF WS-X IS EQUAL TO 2
                   EXIT PERFORM CYCLE
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 5 AND WS-Y IS EQUAL TO 40"), "", "ACCEPT", False),

    # --- early ACCEPT / GOBACK, paragraph returns ---------------------
    ("A1-accept-if-true", """           MOVE 1 TO WS-A
           IF WS-A IS EQUAL TO 1
               ACCEPT
           END-IF
           REJECT BECAUSE "NO".""", "", "ACCEPT", True),
    ("A2-accept-if-false", """           MOVE 0 TO WS-A
           IF WS-A IS EQUAL TO 1
               ACCEPT
           END-IF
           REJECT BECAUSE "NO".""", "", "REJECT", True),
    ("A3-accept-in-para", """           MOVE 0 TO WS-X
           PERFORM P-ACC
           REJECT BECAUSE "NO".""",
     """       P-ACC.
           IF WS-X IS EQUAL TO 0
               ACCEPT
           END-IF.""", "ACCEPT", True),
    ("A4-para-plain-return", """           PERFORM P-SET
""" + verdict_if("WS-X IS EQUAL TO 1"),
     """       P-SET.
           MOVE 1 TO WS-X.""", "ACCEPT", True),
    ("A6-goback-in-para", """           PERFORM P-GO
           REJECT BECAUSE "NO".""",
     """       P-GO.
           GOBACK.""", "ACCEPT", True),
    ("A7-accept-else", """           MOVE 1 TO WS-A
           IF WS-A IS EQUAL TO 0
               REJECT BECAUSE "NO"
           ELSE
               ACCEPT
           END-IF
           REJECT BECAUSE "NO".""", "", "ACCEPT", True),
    ("A8-accept-both-branches", """           MOVE 0 TO WS-A
           IF WS-A IS EQUAL TO 1
               ACCEPT
           ELSE
               ACCEPT
           END-IF
           REJECT BECAUSE "NO".""", "", "ACCEPT", True),
    ("A10-both-exit-no-fallthrough", """           MOVE 1 TO WS-A
           IF WS-A IS EQUAL TO 1
               ACCEPT
           ELSE
               REJECT BECAUSE "NO"
           END-IF.""",
     """       NEXT-PARA.
           REJECT BECAUSE "FELL THROUGH".""", "ACCEPT", True),
    ("A11-accept-in-evaluate", """           MOVE 2 TO WS-A
           EVALUATE WS-A
               WHEN 1
                   MOVE 9 TO WS-X
               WHEN 2
                   ACCEPT
           END-EVALUATE
           REJECT BECAUSE "NO".""", "", "ACCEPT", True),
    ("A12-goback-if-mid", """           MOVE 1 TO WS-A
           IF WS-A IS EQUAL TO 1
               GOBACK
           END-IF
           REJECT BECAUSE "NO".""", "", "ACCEPT", True),
    ("A13-accept-para-in-if", """           MOVE 0 TO WS-X
           IF WS-A IS EQUAL TO 0
               PERFORM P-ACC3
           END-IF
           REJECT BECAUSE "NO".""",
     """       P-ACC3.
           ACCEPT.""", "ACCEPT", True),
    ("A14-para-accept-reject", """           MOVE 0 TO WS-A
           PERFORM P-AR
           REJECT BECAUSE "AFTER".""",
     """       P-AR.
           IF WS-A IS EQUAL TO 0
               ACCEPT
           ELSE
               REJECT BECAUSE "ELSE"
           END-IF.""", "ACCEPT", True),
    ("A5-accept-in-loop-gap", """           MOVE 0 TO WS-X
           PERFORM UNTIL WS-X > 10
               IF WS-X IS EQUAL TO 2
                   ACCEPT
               END-IF
               ADD 1 TO WS-X
           END-PERFORM
           REJECT BECAUSE "NO".""", "", "ACCEPT", False),
    ("A16-accept-if-in-until-gap", """           MOVE 0 TO WS-X
           PERFORM UNTIL WS-X > 9
               IF WS-X IS EQUAL TO 2
                   ACCEPT
               END-IF
               ADD 1 TO WS-X
           END-PERFORM
           REJECT BECAUSE "NO".""", "", "ACCEPT", False),
    ("A17-accept-if-in-varying-gap", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               IF WS-I IS EQUAL TO 3
                   ACCEPT
               END-IF
               ADD 1 TO WS-X
           END-PERFORM
           REJECT BECAUSE "NO".""", "", "ACCEPT", False),

    # --- bounded loops: zero trip, final counter, exhaustion ----------
    ("U2-until-zero-trip", """           MOVE 0 TO WS-X
           PERFORM UNTIL WS-X IS EQUAL TO 0
               MOVE 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 0"), "", "ACCEPT", True),
    ("U5-varying-zero-trip", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 5 BY 1 UNTIL WS-I > 3
               MOVE 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 0 AND WS-I IS EQUAL TO 5"), "", "ACCEPT", True),
    ("U6-varying-final", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 1 BY 2 UNTIL WS-I > 9
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 5 AND WS-I IS EQUAL TO 11"), "", "ACCEPT", True),
    ("U7-varying-exit-final", """           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
               IF WS-I IS EQUAL TO 3
                   EXIT PERFORM
               END-IF
           END-PERFORM
""" + verdict_if("WS-I IS EQUAL TO 3"), "", "ACCEPT", True),
    ("U8-varying-by-ident", """           MOVE 0 TO WS-X
           MOVE 2 TO WS-S
           PERFORM VARYING WS-I FROM 1 BY WS-S UNTIL WS-I > 9
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 5 AND WS-I IS EQUAL TO 11"), "", "ACCEPT", True),
    ("U9-until-carried-after", """           MOVE 0 TO WS-X
           PERFORM UNTIL WS-X > 3
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 4"), "", "ACCEPT", True),
    ("U10-varying-inclusive", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 1 BY 2 UNTIL WS-I >= 9
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 4 AND WS-I IS EQUAL TO 9"), "", "ACCEPT", True),
    ("U11-varying-condor-stop", """           MOVE 0 TO WS-X
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9 OR WS-X IS EQUAL TO 3
               ADD 1 TO WS-X
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 3"), "", "ACCEPT", True),
    ("E13-exit-test-after", """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM WITH TEST AFTER UNTIL WS-X > 9
               ADD 1 TO WS-X
               IF WS-X IS EQUAL TO 2
                   EXIT PERFORM
               END-IF
               ADD 10 TO WS-Y
           END-PERFORM
""" + verdict_if("WS-X IS EQUAL TO 2 AND WS-Y IS EQUAL TO 10"), "", "ACCEPT", True),
]


def run(cmd, timeout=60):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout or "", p.stderr or ""
    except subprocess.TimeoutExpired:
        return None, "", "timeout"


def compile_route(route, source: Path, out: Path):
    out.unlink(missing_ok=True)
    exe = exe_for_backend(CLI, resolve_legacy_cli() if route == "legacy-cps" else None, route)
    rc, _so, err = run([str(exe), "compile", "--backend=" + route,
                        str(source), "-o", str(out)])
    if rc != 0:
        return ("fallback" if "CBL-CIR-FALLBACK" in err else "compile_error"), err
    if out.is_file() and out.stat().st_size > 0:
        return "ok", ""
    return "compile_error", err


def evaluate(uplc: Path) -> str:
    rc, so, _err = run([PLUC, "--timeout", "60", str(uplc), "--arg", ARG])
    if rc == 0:
        return "ACCEPT" if "(con unit ())" in " ".join(so.split()) else "evaluator_error"
    if rc == 6:
        return "REJECT"
    return "evaluator_error"


class CirControlTest(unittest.TestCase):
    def check_case(self, name, body, extra, expected, must_match):
        src_text = TEMPLATE.format(body=body, extra=extra)
        with tempfile.TemporaryDirectory(prefix="cir-control-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(src_text)
            verdicts = {}
            for route in ("legacy-cps", "cardano-ir"):
                cls, err = compile_route(route, src, d / f"{route}.uplc")
                verdicts[route] = evaluate(d / f"{route}.uplc") if cls == "ok" else cls
                if cls == "compile_error":
                    self.fail(f"{name}: {route} compile_error: {err[-400:]}")
            self.assertEqual(verdicts["legacy-cps"], expected,
                             f"{name}: legacy={verdicts['legacy-cps']}")
            if must_match:
                self.assertEqual(verdicts["cardano-ir"], expected,
                                 f"{name}: cir={verdicts['cardano-ir']}")
            else:
                # Known refusal: fallback is acceptable, a wrong
                # compiled verdict is not.
                self.assertIn(verdicts["cardano-ir"], ("fallback", expected),
                              f"{name}: cir={verdicts['cardano-ir']}")
            # Headline invariant for every case: never a false accept.
            if expected == "REJECT":
                self.assertNotEqual(verdicts["cardano-ir"], "ACCEPT", name)

    def test_until_exhaustion_fails_closed(self):
        # UNTIL condition never holds: legacy diverges to an evaluator
        # error; CIR must reject (never fall through to the ACCEPT).
        body = """           MOVE 0 TO WS-X
           PERFORM UNTIL WS-X IS EQUAL TO 2
               MOVE 1 TO WS-X
           END-PERFORM
           ACCEPT."""
        with tempfile.TemporaryDirectory(prefix="cir-control-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(TEMPLATE.format(body=body, extra=""))
            cls, _err = compile_route("cardano-ir", src, d / "cir.uplc")
            self.assertEqual(cls, "ok")
            self.assertEqual(evaluate(d / "cir.uplc"), "REJECT")

    def test_exit_in_performed_paragraph_refused_by_both(self):
        # Legacy refuses EXIT PERFORM inside an out-of-line paragraph;
        # CIR must not silently accept it either.
        body = """           MOVE 0 TO WS-X
           MOVE 0 TO WS-Y
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               PERFORM P-EXIT
           END-PERFORM
           ACCEPT."""
        extra = """       P-EXIT.
           ADD 1 TO WS-X
           EXIT PERFORM
           ADD 10 TO WS-Y."""
        with tempfile.TemporaryDirectory(prefix="cir-control-") as td:
            d = Path(td)
            src = d / "p.cabol"
            src.write_text(TEMPLATE.format(body=body, extra=extra))
            for route in ("legacy-cps", "cardano-ir"):
                cls, _err = compile_route(route, src, d / f"{route}.uplc")
                self.assertNotEqual(cls, "ok", f"{route} accepted EXIT-in-paragraph")


def _make(name, body, extra, expected, must_match):
    def test(self):
        self.check_case(name, body, extra, expected, must_match)
    test.__name__ = "test_" + name
    return test


for _name, _body, _extra, _expected, _must in CASES:
    setattr(CirControlTest, "test_" + _name,
            _make(_name, _body, _extra, _expected, _must))


if __name__ == "__main__":
    if not Path(CLI).is_file():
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
