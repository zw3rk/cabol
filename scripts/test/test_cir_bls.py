#!/usr/bin/env python3
"""BLS-typed WORKING-STORAGE lowering on the opt-in Cardano IR route.

Legacy CPS storage is untyped: PIC byte-string carriers (PIC X(1) in
CU-063/CU-230) hold BLS12-381 builtin results verbatim. The CIR route
promotes such a leaf to the single BLS result type when every write
provably stores that type, and keeps refusing (CBL-CIR-FALLBACK) when
a carrier is also written as ordinary bytes.

Usage:
  timeout 900 python3 scripts/test/test_cir_bls.py
  timeout 900 python3 scripts/test/test_cir_bls.py --cabol _build/default/src/cabol.exe
"""

from __future__ import annotations

import argparse
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts" / "test"))

import test_cabol_cir_parity as P  # noqa: E402

CU063 = "CU-063-zklogin-aiken"
CU230 = "CU-230-scalus-bilinear-accumulators"

SYNTH_HEADER = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. BLS-CARRIER-SYNTH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-G1-BYTES PIC X(48) VALUE
           x"97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb".
       01 WS-G2-BYTES PIC X(96) VALUE
           x"93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8".
       01 WS-CURVE.
          05 WS-PT      PIC X(1).
          05 WS-PT2     PIC X(1).
          05 WS-ML      PIC X(1).
          05 WS-ML2     PIC X(1).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-PARA.
"""


class BlsCarrierTest(unittest.TestCase):
    cabol = REPO / "_build" / "default" / "src" / "cabol.exe"

    def compile_synth(self, body):
        tmpdir = tempfile.TemporaryDirectory(prefix="cir-bls-")
        self.addCleanup(tmpdir.cleanup)
        tmp = Path(tmpdir.name)
        src = tmp / "synth.cabol"
        src.write_text(SYNTH_HEADER + body + "       END CONTRACT BLS-CARRIER-SYNTH.\n")
        out = tmp / "synth.uplc"
        code, msg = P.compile_route(
            str(self.cabol), "cardano-ir", "default", src, out, None, 180
        )
        return code, "".join(msg), out

    def test_synthetic_bls_carriers_lower(self):
        # Direct builtin store, carrier-to-carrier copy (fixpoint),
        # CALL...RETURNING store, G2 arg read, and MlResult carriers.
        body = """           MOVE FUNCTION BLS12-381-G1-UNCOMPRESS(WS-G1-BYTES)
               TO WS-PT
           MOVE WS-PT TO WS-PT2
           CALL "bls12_381_g1_neg" USING WS-PT2 RETURNING WS-PT2
           MOVE FUNCTION BLS12-381-MILLERLOOP(
                   WS-PT,
                   FUNCTION BLS12-381-G2-UNCOMPRESS(WS-G2-BYTES))
               TO WS-ML
           MOVE FUNCTION BLS12-381-MULMLRESULT(WS-ML, WS-ML) TO WS-ML2
           ACCEPT.
"""
        code, msg, out = self.compile_synth(body)
        self.assertEqual(code, "ok", msg)
        self.assertTrue(out.is_file() and out.stat().st_size > 0)

    def test_uninitialized_carrier_refuses(self):
        body = """           IF WS-G1-BYTES = "A"
               MOVE FUNCTION BLS12-381-G1-UNCOMPRESS(WS-G1-BYTES) TO WS-PT
           END-IF
           MOVE FUNCTION BLS12-381-G1-NEG(WS-PT) TO WS-PT2
           ACCEPT.
"""
        code, msg, _ = self.compile_synth(body)
        self.assertEqual(code, "compile_fallback", msg)
        self.assertIn("before assignment", msg)

    def test_mixed_use_carrier_still_refuses(self):
        # A carrier also written as ordinary bytes has no single IR
        # type; lowering must refuse, not weaken to bytes/BLS.
        # Fit PIC X(1) so the mixed-use check runs after width validation.
        body = """           MOVE "A" TO WS-PT
           MOVE FUNCTION BLS12-381-G1-UNCOMPRESS(WS-G1-BYTES)
               TO WS-PT
           ACCEPT.
"""
        code, msg, _out = self.compile_synth(body)
        self.assertNotEqual(code, "ok", msg)
        self.assertIn("CBL-CIR-FALLBACK", msg)

    def check_corpus_unit(self, unit):
        self.assertIn(unit, P.B.BATTERIES)
        with tempfile.TemporaryDirectory(prefix="cir-bls-") as td:
            out = Path(td) / f"{unit}.uplc"
            code, msg = P.compile_route(
                str(self.cabol), "cardano-ir", "default",
                P.CORPUS / unit / f"{unit}.cabol", out,
                P.R.params_sidecar(unit), 420,
            )
            self.assertEqual(code, "ok", "".join(msg)[-500:])
            for row in P.B.BATTERIES[unit]:
                verdict, emsg = P.eval_script(
                    P.R.APPROVED_PLUC, out, P.C.render_arg(row["ctx"]), 60
                )
                self.assertEqual(
                    verdict, row["expect_cabol"],
                    f"{unit} {row.get('battery')}: {emsg}",
                )

    def test_cu063_zklogin_runtime_parity(self):
        self.check_corpus_unit(CU063)

    def test_cu230_bilinear_accumulator_runtime_parity(self):
        self.check_corpus_unit(CU230)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=None)
    args, rest = ap.parse_known_args()
    if args.cabol:
        BlsCarrierTest.cabol = Path(args.cabol)
    if not BlsCarrierTest.cabol.is_file():
        print(f"cabol executable not found: {BlsCarrierTest.cabol}", file=sys.stderr)
        return 2
    suite = unittest.TestLoader().loadTestsFromTestCase(BlsCarrierTest)
    if rest:
        suite = unittest.TestSuite(
            t for t in suite if any(name in str(t) for name in rest)
        )
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    sys.exit(main())
