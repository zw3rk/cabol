#!/usr/bin/env python3
"""Standalone regressions for CIR FUNCTION REPLICATE-BYTE.

Covers FUNCTION REPLICATE-BYTE(count, byte) and CALL "replicate-byte"
on the opt-in --backend=cardano-ir route (CU-213's first CIR refusal).
The compiler must lower them (no CBL-CIR-FALLBACK) and emit the UPLC
replicateByte builtin with (count, byte) argument order, matching the
legacy CPS PReplicateByte primop.

Build first:  timeout 480 dune build --root . -j 1 src/cabol.exe
Run:          python3 scripts/test/test_cir_bytes.py
"""

from __future__ import annotations

import os
import subprocess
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
       CONTRACT-ID. CIR-BYTES-PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-COUNT   PIC 9(4) VALUE 6048.
       01 WS-BYTE    PIC 9(4) VALUE 255.
       01 WS-HALF    PIC X(6048) VALUE SPACES.
       01 WS-OTHER   PIC X(4) VALUE SPACES.
       01 WS-LEN     PIC 9(4) VALUE 0.
       01 WS-FLAG    PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
          10 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN-PARA.
           MOVE FUNCTION REPLICATE-BYTE(WS-COUNT, WS-BYTE)
              TO WS-HALF
           MOVE FUNCTION REPLICATE-BYTE(3, 65) TO WS-OTHER
           CALL "replicate-byte" USING WS-COUNT WS-BYTE
              RETURNING WS-HALF
           COMPUTE WS-LEN = FUNCTION LENGTH-BYTESTRING(WS-HALF)
           IF WS-LEN IS EQUAL TO 6048
               MOVE 1 TO WS-FLAG
           END-IF
           IF WS-FLAG IS EQUAL TO 1
               ACCEPT
           END-IF
           .
       END CONTRACT CIR-BYTES-PROBE.
"""

CU213 = (
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    "CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol"
)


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


class CirBytesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        if not EXE.exists():
            raise unittest.SkipTest(
                f"{EXE} not built; run: timeout 480 dune build --root . -j 1 src/cabol.exe"
            )
        cls.tmp = tempfile.TemporaryDirectory(prefix="cir-bytes-")

    @classmethod
    def tearDownClass(cls) -> None:
        cls.tmp.cleanup()

    def test_probe_lowers_with_replicate_builtin(self) -> None:
        work = Path(self.tmp.name)
        src = work / "probe.cabol"
        src.write_text(PROBE)
        out = work / "probe.uplc"
        # -O0 keeps every builtin visible (optimizer may fold literals).
        r = compile_cir(src, out, "-O0")
        self.assertEqual(r.returncode, 0, r.stderr + r.stdout)
        text = out.read_text()
        self.assertNotIn("CBL-CIR-FALLBACK", text)
        self.assertIn("replicateByte", text)

    def test_cu213_refusal_is_not_replicate_byte(self) -> None:
        # CU-213 may still refuse on constructs owned by other workers,
        # but REPLICATE-BYTE must no longer be the refusal cause.
        work = Path(self.tmp.name)
        src = ROOT / CU213
        self.assertTrue(src.exists(), f"missing {CU213}")
        r = compile_cir(src, work / "cu213.uplc")
        combined = r.stderr + r.stdout
        self.assertNotIn("FUNCTION REPLICATE-BYTE", combined)

    def test_probe_arity_refusal_stays_fallback(self) -> None:
        work = Path(self.tmp.name)
        src = work / "bad.cabol"
        src.write_text(
            PROBE.replace(
                "FUNCTION REPLICATE-BYTE(WS-COUNT, WS-BYTE)",
                "FUNCTION REPLICATE-BYTE(WS-COUNT)",
            )
        )
        r = compile_cir(src, work / "bad.uplc")
        self.assertNotEqual(r.returncode, 0)
        self.assertRegex(
            r.stderr + r.stdout, r"REPLICATE-BYTE (arity|expects 2 arguments)"
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
