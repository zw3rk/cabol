#!/usr/bin/env python3
"""Focused regressions for fixed OCCURS LINKAGE (CU-032) and nested
abbreviated OF linkage resolution (CU-132) on the opt-in Cardano IR route.

Standalone:  python3 scripts/test/test_cir_fixed.py [-v]
Uses the public CLI (src/cabol.exe by default, CABOL_EXE to override)
with --backend=cardano-ir and the pinned pluc for runtime verdicts.
Legacy-negative expectations were probed against the legacy-CPS route:
a fixed OCCURS linkage field is a ListData of exactly the declared
count of width-checked elements; any other count/kind/width rejects.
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
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))

import contexts as C  # noqa: E402
import cabol_corpus_batteries as B  # noqa: E402
import run_cabol_corpus_batteries as R  # noqa: E402

CU032 = ("CU-032-cardano-foundation-template-simple-walle")
CU132 = ("CU-132-cardano-options-catalyst-milestone")


def find_cabol() -> str:
    env = os.environ.get("CABOL_EXE")
    cands = [env, str(REPO / "src" / "cabol.exe"),
             str(REPO / "_build" / "default" / "src" / "cabol.exe"),
             str(REPO / "_build" / "install" / "default" / "bin" / "cabol")]
    for c in cands:
        if c and Path(c).is_file() and os.access(c, os.X_OK):
            return c
    raise unittest.SkipTest(f"no cabol executable among {cands}")


def find_pluc() -> str:
    if Path(R.APPROVED_PLUC).is_file():
        return str(R.APPROVED_PLUC)
    p = shutil.which("pluc")
    if p:
        return p
    raise unittest.SkipTest("no pluc")


CABOL = find_cabol()
PLUC = find_pluc()
_work = tempfile.TemporaryDirectory(prefix="cir-fixed-")
TMP = Path(_work.name)


def tearDownModule():
    _work.cleanup()


_counter = [0]


def compile_cir(source: Path, tag: str) -> tuple[int, str, Path]:
    _counter[0] += 1
    out = TMP / f"{tag}-{_counter[0]}.uplc"
    r = subprocess.run(
        [CABOL, "compile", "-I", str(REPO / "copybooks"),
         "--backend=cardano-ir", str(source), "-o", str(out)],
        capture_output=True, text=True, timeout=480)
    return r.returncode, r.stdout + r.stderr, out


def verdict(uplc: Path, ctx) -> str:
    arg = C.render_arg(ctx)
    r = subprocess.run([PLUC, "--timeout", "60", str(uplc), "--arg", arg],
                       capture_output=True, text=True, timeout=180)
    if r.returncode == 0 and "(con unit ())" in r.stdout:
        return "ACCEPT"
    if r.returncode == 6:
        return "REJECT"
    return f"ERR{r.returncode}:{r.stderr.strip()[-200:]}"


def corpus_source(uid: str) -> Path:
    return REPO / "examples" / "corpus-idiomatic" / "cardano-2026-08-29" / uid / f"{uid}.cabol"


class TestCU032FixedOccursLinkage(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rc, cls.diag, cls.uplc = compile_cir(corpus_source(CU032), "cu032")

    def test_compiles_on_cardano_ir(self):
        self.assertNotIn("array access on a non-list value", self.diag)
        self.assertEqual(self.rc, 0, self.diag[-2000:])
        self.assertNotIn("CBL-CIR-FALLBACK", self.diag)
        self.assertTrue(self.uplc.is_file() and self.uplc.stat().st_size > 0)

    def test_battery_verdicts(self):
        self.assertEqual(self.rc, 0, self.diag[-2000:])
        for row in B.BATTERIES[CU032]:
            with self.subTest(row=row["battery"]):
                self.assertEqual(verdict(self.uplc, row["ctx"]),
                                 row["expect_cabol"])

    def test_wire_negatives_reject(self):
        self.assertEqual(self.rc, 0, self.diag[-2000:])
        sigs = B._CU032_SIGS
        three = (sigs[0], sigs[1], sigs[2])

        def datum(owners, req=3):
            return C.Constr(0, (C.List(tuple(C.b(k) for k in owners)), C.i(req)))

        def ctx(d):
            return B.spend(datum=d, signatories=three)

        cases = {
            "count4": datum(sigs[:4]),
            "count6": datum(sigs + (b"\x99" * 28,)),
            "count0": datum(()),
            "width27": datum((sigs[0][:27],) + sigs[1:]),
            "width29": datum((sigs[0] + b"x",) + sigs[1:]),
            "nonlist": C.Constr(0, (C.i(3), C.i(3))),
            "elem-int": C.Constr(0, (C.List((C.i(1),) + tuple(C.b(k) for k in sigs[1:])), C.i(3))),
        }
        for name, d in cases.items():
            with self.subTest(case=name):
                self.assertEqual(verdict(self.uplc, ctx(d)), "REJECT")


TXINFO = """       WORKING-STORAGE SECTION.
       01 WS-COUNTERS.
          05 WS-N           PIC 9(2) VALUE 0.
          05 WS-HASH        PIC X(28) VALUE SPACES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          05 TX-INFO           USAGE DATA TAG 0.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             10 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
             10 FILLER         USAGE DATA.
          05 REDEEMER          USAGE DATA.
          05 SPENDING-INFO     USAGE DATA TAG SPENDING.
             10 SPENDING-REF   USAGE DATA TAG 0.
                15 TX-ID       PIC X(32) USAGE BYTE-STRING.
                15 TX-INDEX    USAGE INTEGER.
"""

HEADER = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. T.
       AUTHOR. "T".
       DATE-WRITTEN. "T".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
"""


def synthetic(name: str, datum_decl: str, body: str) -> Path:
    src = HEADER + TXINFO + datum_decl + """
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-PARA.
""" + body + """
       END CONTRACT T.
"""
    p = TMP / f"{name}.cabol"
    p.write_text(src)
    return p


NESTED_DATUM = """             10 MY-DATUM       USAGE DATA TAG 0 OPTIONAL.
                15 TOK           USAGE DATA TAG 0.
                   20 POL        PIC X(28) USAGE PAYMENT-KEY-HASH.
                   20 AMT        USAGE INTEGER.
                15 NUMS
                   PIC 9(2) OCCURS 3 TIMES.
                15 REQ           USAGE INTEGER.
"""

NESTED_BODY = """           IF MY-DATUM IS NOT OMITTED
               VALIDATE SIGNATURE OF POL OF MY-DATUM
                   USING TX-INFO OF SCRIPT-CONTEXT
               MOVE NUMS(2) TO WS-N
               IF WS-N IS EQUAL TO 20
                   ACCEPT
               ELSE
                   REJECT BECAUSE "BAD NUM"
               END-IF
           ELSE
               REJECT BECAUSE "NO DATUM"
           END-IF.
"""

AMBIG_DATUM = """             10 MY-DATUM       USAGE DATA TAG 0 OPTIONAL.
                15 G1            USAGE DATA TAG 0.
                   20 ITEM       PIC X(28) USAGE PAYMENT-KEY-HASH.
                15 G2            USAGE DATA TAG 0.
                   20 ITEM       PIC X(28) USAGE PAYMENT-KEY-HASH.
"""

AMBIG_BODY = """           IF MY-DATUM IS NOT OMITTED
               MOVE ITEM OF MY-DATUM TO WS-HASH
               ACCEPT
           ELSE
               REJECT BECAUSE "NO DATUM"
           END-IF.
"""


class TestNestedAbbreviatedOf(unittest.TestCase):
    def test_cu132_name_resolves(self):
        rc, diag, _ = compile_cir(corpus_source(CU132), "cu132")
        # Other constructs owned elsewhere may still refuse; the nested
        # abbreviated name itself must no longer be unresolved.
        self.assertNotIn("unresolved LINKAGE name OPTIONS-DATUM OF OD-TOKEN-POL", diag)

    def test_nested_of_and_fixed_occurs_ints(self):
        src = synthetic("nested", NESTED_DATUM, NESTED_BODY)
        rc, diag, uplc = compile_cir(src, "nested")
        self.assertEqual(rc, 0, diag[-2000:])
        self.assertNotIn("CBL-CIR-FALLBACK", diag)
        pol = b"\x42" * 28

        def datum(nums):
            inner = C.Constr(0, (C.b(pol), C.i(7)))
            return C.Constr(0, (inner,
                                C.List(tuple(C.i(n) for n in nums)), C.i(1)))

        good = B.spend(datum=datum((10, 20, 30)), signatories=(pol,))
        self.assertEqual(verdict(uplc, good), "ACCEPT")
        short = B.spend(datum=datum((10, 20)), signatories=(pol,))
        self.assertEqual(verdict(uplc, short), "REJECT")
        long = B.spend(datum=datum((10, 20, 30, 40)), signatories=(pol,))
        self.assertEqual(verdict(uplc, long), "REJECT")
        badval = B.spend(datum=datum((10, 99, 30)), signatories=(pol,))
        self.assertEqual(verdict(uplc, badval), "REJECT")
        # The program reads only NUMS(2). Legacy rejects malformed
        # cells on either side of that value as well as at the index.
        for bad_index in range(3):
            cells = [C.i(10), C.i(20), C.i(30)]
            cells[bad_index] = C.b(b"X")
            bad = C.Constr(0, (C.Constr(0, (C.b(pol), C.i(7))),
                               C.List(tuple(cells)), C.i(1)))
            with self.subTest(malformed_cell=bad_index):
                self.assertEqual(verdict(uplc, B.spend(datum=bad, signatories=(pol,))),
                                 "REJECT")
        unsigned = B.spend(datum=datum((10, 20, 30)), signatories=())
        self.assertEqual(verdict(uplc, unsigned), "REJECT")

    def test_ambiguous_descendant_refused(self):
        src = synthetic("ambig", AMBIG_DATUM, AMBIG_BODY)
        rc, diag, _ = compile_cir(src, "ambig")
        self.assertNotEqual(rc, 0, diag[-2000:])
        self.assertIn("[CBL-77] ITEM OF MY-DATUM is ambiguous", diag)


if __name__ == "__main__":
    unittest.main(verbosity=2)
