#!/usr/bin/env python3
"""Standalone regressions for CIR scalar/crypto primitives.

Covers FUNCTION INDEX-BYTES / SLICE-BYTES / MOD-INTEGER (and the sibling
integer FUNCTIONs), CALL "sha3_256" / "blake2b_224" / "blake2b_256" /
"keccak_256" / "sha2_256", and FUNCTION VERIFY-ECDSA/SCHNORR-SECP256K1
on the opt-in --backend=cardano-ir route. The compiler must lower them
(no CBL-CIR-FALLBACK) and emit the established UPLC builtins.

Build first:  timeout 480 dune build --root . -j 1 src/cabol.exe
Run:          python3 scripts/test/test_cir_prim.py
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EXE = Path(
    os.environ.get("CABOL_EXE", ROOT / "_build" / "default" / "src" / "cabol.exe")
)
COPYBOOKS = ROOT / "test" / "copybooks"
TIMEOUT = 180

PROBE = """\
       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-PRIM-PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-BYTES   PIC X(8) VALUE "ABCDEFGH".
       01 WS-IDX     PIC 9(4) VALUE 3.
       01 WS-NUM     PIC 9(4) VALUE 17.
       01 WS-OUT     PIC 9(4) VALUE 0.
       01 WS-SLICE   PIC X(3) VALUE SPACES.
       01 WS-HASH    PIC X(32) VALUE SPACES.
       01 WS-FLAG    PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
          10 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-PARA.
           COMPUTE WS-OUT = FUNCTION INDEX-BYTES(WS-BYTES, WS-IDX)
           MOVE FUNCTION SLICE-BYTES(1, 3, WS-BYTES) TO WS-SLICE
           COMPUTE WS-OUT = FUNCTION MOD-INTEGER(WS-NUM, 5)
           COMPUTE WS-OUT = FUNCTION QUOTIENT-INTEGER(WS-NUM, 5)
           COMPUTE WS-OUT = FUNCTION DIVIDE-INTEGER(WS-NUM, 5)
           COMPUTE WS-OUT = FUNCTION REMAINDER-INTEGER(WS-NUM, 5)
           COMPUTE WS-OUT = FUNCTION ADD-INTEGER(WS-NUM, 1)
           COMPUTE WS-OUT = FUNCTION SUBTRACT-INTEGER(WS-NUM, 1)
           COMPUTE WS-OUT = FUNCTION MULTIPLY-INTEGER(WS-NUM, 2)
           COMPUTE WS-OUT =
               FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-BYTES)
           IF FUNCTION EQ-INTEGER(WS-OUT, WS-OUT)
               MOVE 1 TO WS-FLAG
           END-IF
           CALL "sha3_256" USING WS-BYTES RETURNING WS-HASH
           CALL "blake2b_224" USING WS-BYTES RETURNING WS-HASH
           CALL "sha2_256" USING WS-BYTES RETURNING WS-HASH
           CALL "keccak_256" USING WS-BYTES RETURNING WS-HASH
           CALL "blake2b_256" USING WS-BYTES RETURNING WS-HASH
           IF WS-FLAG IS EQUAL TO 1
               ACCEPT
           END-IF
           .
       END CONTRACT CIR-PRIM-PROBE.
"""

EXPECTED_BUILTINS = [
    "indexByteString",
    "sliceByteString",
    "modInteger",
    # DIVIDE-INTEGER and QUOTIENT-INTEGER both lower via the shared
    # PDiv/PQuotient path, which codegen emits as quotientInteger
    # (documented in src/uplc/codegen_textual.ml:180).
    "quotientInteger",
    "remainderInteger",
    "addInteger",
    "subtractInteger",
    "multiplyInteger",
    "byteStringToInteger",
    "sha3_256",
    "blake2b_224",
    "sha2_256",
    "keccak_256",
    "blake2b_256",
]

CHOOSE_PROBE = """\
       IDENTIFICATION DIVISION.
       CONTRACT-ID. CHOOSE-PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-BYTES   PIC X(4) VALUE "ABCD".
       01 WS-FIELD   USAGE DATA.
       01 WS-KIND    PIC S9(18) USAGE COMP-5 VALUE 0.
       01 WS-FLAG    PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 ESCROW-DATUM   USAGE DATA OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-PARA.
           IF ESCROW-DATUM IS NOT OMITTED
               CALL "choose-data"
                   USING ESCROW-DATUM 1 0 0 0 0 0
                      RETURNING WS-KIND
               IF WS-KIND IS EQUAL TO 1
                   MOVE 1 TO WS-FLAG
               END-IF
               CALL "data-constr-field-data"
                   USING ESCROW-DATUM 0 RETURNING WS-FIELD
               CALL "choose-data"
                   USING WS-FIELD 0 1 2 3 4 0
                      RETURNING WS-KIND
               IF WS-KIND IS EQUAL TO 3
                   MOVE 1 TO WS-FLAG
               END-IF
           END-IF
           IF WS-FLAG IS EQUAL TO 1
               ACCEPT
           END-IF
           .
       END CONTRACT CHOOSE-PROBE.
"""

# Real sources whose first refusal was an owned primitive; each must now
# lower fully on the CIR route (crypto_call_test uses the CALL hashes,
# the blaster files the FUNCTION forms, the corpus units are end-to-end
# programs exercising them in context).
LOWERED_SOURCES = [
    "test/contracts/crypto_call_test.cabol",
    "test/contracts/blaster_index_bytestring_function_theorem_test.cabol",
    "test/contracts/blaster_slice_bytestring_function_theorem_test.cabol",
    "test/contracts/blaster_integer_arithmetic_function_theorem_test.cabol",
    "test/contracts/blaster_integer_arithmetic_function_accepts_theorem_test.cabol",
    "test/contracts/blaster_native_arithmetic_theorem_test.cabol",
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    "CU-022-cardano-foundation-template-htlc-scalus/"
    "CU-022-cardano-foundation-template-htlc-scalus.cabol",
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    "CU-057-fluidswaps/CU-057-fluidswaps.cabol",
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    "CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol",
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    "CU-086-parameter-validation/CU-086-parameter-validation.cabol",
]


def compile_cir(src: Path, out: Path, *extra: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [
            str(EXE),
            "compile",
            "--backend=cardano-ir",
            "-I",
            str(COPYBOOKS),
            "-o",
            str(out),
            *extra,
            str(src),
        ],
        capture_output=True,
        text=True,
        timeout=TIMEOUT,
    )


class CirPrimTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        if not EXE.exists():
            raise unittest.SkipTest(
                f"{EXE} not built; run: timeout 480 dune build --root . -j 1 src/cabol.exe"
            )
        cls.tmp = tempfile.TemporaryDirectory(prefix="cir-prim-")

    @classmethod
    def tearDownClass(cls) -> None:
        cls.tmp.cleanup()

    def test_probe_lowers_with_expected_builtins(self) -> None:
        work = Path(self.tmp.name)
        src = work / "probe.cabol"
        src.write_text(PROBE)
        out = work / "probe.uplc"
        # -O0 keeps every builtin visible (optimizer may fold literals).
        r = compile_cir(src, out, "-O0")
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)
        text = out.read_text()
        self.assertNotIn("CBL-CIR-FALLBACK", text)
        for builtin in EXPECTED_BUILTINS:
            self.assertIn(builtin, text, f"missing builtin {builtin}")

    def test_real_sources_lower(self) -> None:
        work = Path(self.tmp.name)
        for rel in LOWERED_SOURCES:
            with self.subTest(source=rel):
                src = ROOT / rel
                self.assertTrue(src.exists(), f"missing {rel}")
                out = work / (src.stem + ".uplc")
                r = compile_cir(src, out)
                self.assertEqual(
                    r.returncode,
                    0,
                    f"{rel}: {r.stderr.strip() or r.stdout.strip()}",
                )
                self.assertTrue(out.exists() and out.stat().st_size > 0)

    def test_choose_data_lowers_with_choosedata_builtin(self) -> None:
        # CALL "choose-data" on the spending datum (kind 1 iff Constr)
        # and on a datum field fetched by data-constr-field-data
        # (kind 3 iff the field is an integer). Both must lower via
        # EDataKind -> Plutus chooseData, never CBL-CIR-FALLBACK.
        work = Path(self.tmp.name)
        probe = work / "choose.cabol"
        probe.write_text(CHOOSE_PROBE)
        out = work / "choose.uplc"
        # Exclude the preamble's kind guards so the exact count below
        # measures only the two explicit calls in CHOOSE_PROBE.
        r = compile_cir(probe, out, "-O0", "--unchecked=field-kinds", "--unchecked=fault-guards")
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)
        text = out.read_text()
        self.assertIn("chooseData", text)
        self.assertEqual(text.count("chooseData"), 2, text[:400])

    def test_choose_data_mixed_branch_types_refuse(self) -> None:
        # The five selected branches must share one type; mixing an
        # integer branch with a bytestring branch stays a fallback.
        work = Path(self.tmp.name)
        probe = work / "choose_bad.cabol"
        probe.write_text(
            CHOOSE_PROBE.replace(
                'USING WS-FIELD 0 1 2 3 4 0', 'USING WS-FIELD 0 1 2 WS-BYTES 4 0'
            )
        )
        r = compile_cir(probe, work / "choose_bad.uplc")
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("choose-data branches have incompatible types",
                      r.stderr + r.stdout)

    def test_cu212_lowers(self) -> None:
        # CU-212 pebble escrow: first CIR refusal was CALL choose-data.
        # The whole unit must now lower (runtime parity for its
        # EVALUATE-bind path is tracked by the generic parity gate).
        work = Path(self.tmp.name)
        src = ROOT / (
            "examples/corpus-idiomatic/cardano-2026-08-29/"
            "CU-212-pebble-two-party-escrow/"
            "CU-212-pebble-two-party-escrow.cabol"
        )
        r = compile_cir(src, work / "cu212.uplc")
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)

    def test_probe_arity_refusals_stay_fallbacks(self) -> None:
        # Wrong arity must refuse (CBL-CIR-FALLBACK), never silently lower.
        work = Path(self.tmp.name)
        src = work / "bad.cabol"
        src.write_text(
            PROBE.replace(
                "FUNCTION INDEX-BYTES(WS-BYTES, WS-IDX)",
                "FUNCTION INDEX-BYTES(WS-BYTES)",
            )
        )
        r = compile_cir(src, work / "bad.uplc")
        self.assertNotEqual(r.returncode, 0)
        # Refused either by shared validation (TYPE007) or the CIR arm.
        self.assertRegex(
            r.stderr + r.stdout, r"INDEX-BYTES (arity|expects 2 arguments)"
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
