#!/usr/bin/env python3
"""Focused CIR regressions for the basic COBOL statement slice:
ADD/SUBTRACT/COMPUTE ON SIZE ERROR, MOVE CORRESPONDING, STRING,
UNSTRING, blockchain-typed arithmetic (LOVELACE/TOKEN-AMOUNT/
TIMESTAMP), and bytes-vs-TxInfo-Data comparisons (multisig shape).

Each probe is compiled through the public CLI on BOTH the
legacy-cps route and the opt-in cardano-ir route; both generated
UPLC programs are executed with the pinned pluc against a real
corpus-battery ScriptContext (CU-212 first battery row). A case
passes only when both routes compile and both pluc verdicts agree
with the expected accept/reject outcome. The five named corpus
contracts must also lower on cardano-ir (no CBL-CIR-FALLBACK).

Run:
  timeout 600 python3 scripts/test/test_cir_basic.py
"""

from __future__ import annotations

import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

from test_cabol_cir_parity import (classify_eval, exe_for_backend,
                                 resolve_cli, resolve_legacy_cli,
                                 resolve_pluc)

REPO = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))

EXE = resolve_cli(os.environ.get("CABOL_EXE"))
PLUC = resolve_pluc(os.environ.get("PLUC"))

HEADER = """IDENTIFICATION DIVISION.
CONTRACT-ID. CIR-BASIC-TEST.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-COUNTER PIC 9(4) VALUE 100.
01 WS-TOTAL PIC 9(8) VALUE 0.
01 WS-RESULT PIC 9(8) VALUE 0.
01 WS-FLAG PIC 9 VALUE 0.
01 WS-SMALL PIC 9(2) VALUE 5.
01 WS-SRC.
   05 ALPHA PIC 9(5) VALUE 7.
   05 BETA PIC 9(5) VALUE 11.
   05 GAMMA PIC 9(5) VALUE 13.
01 WS-DST.
   05 ALPHA PIC 9(5) VALUE ZERO.
   05 BETA PIC 9(5) VALUE ZERO.
   05 OMEGA PIC 9(5) VALUE ZERO.
01 WS-JOINED PIC X(20) VALUE SPACES.
01 WS-FIRST PIC X(10) VALUE SPACES.
01 WS-SECOND PIC X(10) VALUE SPACES.
01 WS-LEN PIC 9(4) VALUE 0.
01 WS-LEN2 PIC 9(4) VALUE 0.
01 TOKENS-REQUESTED USAGE IS TOKEN-AMOUNT.
01 PRICE-PER-TOKEN USAGE IS LOVELACE.
01 PAYMENT-REQUIRED USAGE IS LOVELACE.
01 WS-TIME USAGE IS TIMESTAMP.
01 WS-DEADLINE USAGE IS TIMESTAMP.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
05 CONTRACT-REDEEMER.
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
PROCEDURE DIVISION.
MAIN.
"""

FOOTER = """
    ACCEPT.

END CONTRACT CIR-BASIC-TEST.
"""

# (name, body, expect_accept)
CASES = [
    (
        "size-error-fit",
        """    ADD WS-COUNTER TO WS-TOTAL
        ON SIZE ERROR
          MOVE 1 TO WS-FLAG
        NOT ON SIZE ERROR
          MOVE 0 TO WS-FLAG
      END-ADD
    IF WS-TOTAL IS NOT EQUAL TO 100
        REJECT BECAUSE "TOTAL WRONG"
    END-IF
    IF WS-FLAG IS NOT EQUAL TO 0
        REJECT BECAUSE "FLAG WRONG"
    END-IF
    SUBTRACT 50 FROM WS-COUNTER
      ON SIZE ERROR
        REJECT BECAUSE "SUBTRACT OVERFLOW"
      NOT ON SIZE ERROR
        CONTINUE
    END-SUBTRACT
    IF WS-COUNTER IS NOT EQUAL TO 50
        REJECT BECAUSE "COUNTER WRONG"
    END-IF
    COMPUTE WS-RESULT = WS-TOTAL + WS-COUNTER
      NOT ON SIZE ERROR
        CONTINUE
    END-COMPUTE
    IF WS-RESULT IS NOT EQUAL TO 150
        REJECT BECAUSE "RESULT WRONG"
    END-IF
""",
        True,
    ),
    (
        "size-error-overflow",
        """    ADD 500 TO WS-SMALL
      ON SIZE ERROR
        MOVE 1 TO WS-FLAG
      NOT ON SIZE ERROR
        MOVE 0 TO WS-FLAG
    END-ADD
    IF WS-FLAG IS NOT EQUAL TO 1
        REJECT BECAUSE "OVERFLOW FLAG WRONG"
    END-IF
    IF WS-SMALL IS NOT EQUAL TO 5
        REJECT BECAUSE "RECEIVER NOT PRESERVED"
    END-IF
""",
        True,
    ),
    (
        "move-corresponding",
        """    MOVE CORRESPONDING WS-SRC TO WS-DST
    IF ALPHA OF WS-DST IS NOT EQUAL TO 7
        REJECT BECAUSE "ALPHA NOT COPIED"
    END-IF
    IF BETA OF WS-DST IS NOT EQUAL TO 11
        REJECT BECAUSE "BETA NOT COPIED"
    END-IF
    IF OMEGA OF WS-DST IS NOT EQUAL TO 0
        REJECT BECAUSE "OMEGA CHANGED"
    END-IF
""",
        True,
    ),
    (
        "string-unstring",
        """    STRING "abc" DELIMITED BY SIZE
           "|" DELIMITED BY SIZE
           "xyz" DELIMITED BY SIZE
        INTO WS-JOINED
    END-STRING
    MOVE FUNCTION LENGTH-BYTESTRING(WS-JOINED) TO WS-LEN
    IF WS-LEN IS NOT EQUAL TO 7
        REJECT BECAUSE "JOINED LENGTH WRONG"
    END-IF
    UNSTRING WS-JOINED DELIMITED BY "|"
        INTO WS-FIRST WS-SECOND
    END-UNSTRING
    MOVE FUNCTION LENGTH-BYTESTRING(WS-FIRST) TO WS-LEN
    MOVE FUNCTION LENGTH-BYTESTRING(WS-SECOND) TO WS-LEN2
    IF WS-LEN IS NOT EQUAL TO 3
        REJECT BECAUSE "FIRST LENGTH WRONG"
    END-IF
    IF WS-LEN2 IS NOT EQUAL TO 3
        REJECT BECAUSE "SECOND LENGTH WRONG"
    END-IF
""",
        True,
    ),
    (
        "string-overflow-rejects",
        """    STRING "abcdefghijk" DELIMITED BY SIZE
        INTO WS-FIRST
    END-STRING
""",
        False,
    ),
    (
        "blockchain-typed-arithmetic",
        """    MOVE 6 TO TOKENS-REQUESTED
    MOVE 7 TO PRICE-PER-TOKEN
    COMPUTE PAYMENT-REQUIRED = TOKENS-REQUESTED * PRICE-PER-TOKEN
    IF PAYMENT-REQUIRED IS NOT EQUAL TO 42
        REJECT BECAUSE "PAYMENT WRONG"
    END-IF
    MOVE 100 TO WS-TIME
    MOVE 200 TO WS-DEADLINE
    IF WS-TIME > WS-DEADLINE
        REJECT BECAUSE "TIME WRONG"
    END-IF
""",
        True,
    ),
]

CONTRACTS = [
    "size_error_test",
    "move_corresponding_test",
    "string_unstring_test",
    "blockchain_types_test",
    "multisig_simple",
]


def run(cmd, timeout):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def compile_one(cabol, backend, src, out, copybooks):
    args = [str(cabol), "compile", f"--backend={backend}", "-O1"]
    if copybooks is not None:
        args += ["-I", str(copybooks)]
    args += ["-o", str(out), str(src)]
    return run(args, timeout=180)


class CirBasicTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        if not EXE or not PLUC:
            raise RuntimeError(
                "cabol CLI or pinned pluc unavailable"
            )
        cls.legacy_cli = resolve_legacy_cli()
        import cabol_corpus_batteries as B
        import contexts as C

        cls.ctx_arg = C.render_arg(
            B.BATTERIES["CU-212-pebble-two-party-escrow"][0]["ctx"]
        )
        cls.tmp = tempfile.TemporaryDirectory(prefix="cir-basic-")
        cls.work = pathlib.Path(cls.tmp.name)

    @classmethod
    def tearDownClass(cls) -> None:
        cls.tmp.cleanup()

    def verdict(self, backend, uplc):
        ev = run([PLUC, "--timeout", "30", str(uplc), "--arg", self.ctx_arg],
                 timeout=90)
        return classify_eval(ev.returncode, ev.stdout).lower()

    def test_probes(self) -> None:
        for name, body, expect_accept in CASES:
            with self.subTest(name=name):
                src = self.work / f"{name}.cabol"
                src.write_text(HEADER + body + FOOTER)
                expected = "accept" if expect_accept else "reject"
                for backend in ("legacy-cps", "cardano-ir"):
                    uplc = self.work / f"{name}.{backend}.uplc"
                    comp = compile_one(exe_for_backend(EXE, self.legacy_cli, backend), backend, src, uplc, None)
                    combined = comp.stdout + comp.stderr
                    self.assertEqual(
                        comp.returncode, 0, f"{name}/{backend}: {combined[-500:]}"
                    )
                    self.assertNotIn("CBL-CIR-FALLBACK", combined)
                    got = self.verdict(backend, uplc)
                    self.assertEqual(
                        got, expected, f"{name}/{backend}: {got} != {expected}"
                    )

    def test_named_contracts_lower(self) -> None:
        copybooks = REPO / "copybooks"
        for name in CONTRACTS:
            with self.subTest(name=name):
                src = REPO / "test" / "contracts" / f"{name}.cabol"
                self.assertTrue(src.exists(), f"missing {src}")
                for backend in ("legacy-cps", "cardano-ir"):
                    uplc = self.work / f"{name}.{backend}.uplc"
                    comp = compile_one(exe_for_backend(EXE, self.legacy_cli, backend), backend, src, uplc, copybooks)
                    combined = comp.stdout + comp.stderr
                    self.assertEqual(
                        comp.returncode, 0,
                        f"{name}/{backend}: {combined[-500:]}",
                    )
                    self.assertNotIn("CBL-CIR-FALLBACK", combined)
                    self.assertTrue(uplc.exists())


if __name__ == "__main__":
    unittest.main(verbosity=2)
