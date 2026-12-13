#!/usr/bin/env python3
"""Focused regressions for INSPECT / ASSERT on the opt-in cardano-ir route.

Standalone (no Makefile/dune wiring): run directly with the built exe:

    timeout 480 dune build --root . -j 1 src/cabol.exe
    python3 scripts/test/test_cir_inspect.py [--exe PATH]

Every case goes through the public CLI on BOTH backends
(--backend=legacy-cps and --backend=cardano-ir).  Supported forms must
lower on cardano-ir; unsupported forms must be refused explicitly
(CBL-CIR-FALLBACK on cardano-ir, an error on legacy) -- never silently
accepted by either route.  Runtime verdict parity for the same
contracts is covered by test_cabol_cir_parity.py (contracts section
and corpus CU-201-nft-mint).
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CONTRACTS = REPO / "test" / "contracts"
sys.path.insert(0, str(REPO / "scripts" / "test"))
from test_cabol_cir_parity import add_legacy_argument, exe_for_backend, resolve_legacy_cli  # noqa: E402


def find_exe(explicit):
    if explicit:
        return Path(explicit)
    env = os.environ.get("CABOL_EXE")
    if env:
        return Path(env)
    for cand in (REPO / "_build/default/src/cabol.exe", REPO / "src/cabol.exe"):
        if cand.is_file():
            return cand
    raise AssertionError(
        "cabol.exe not built; run: timeout 480 dune build --root . -j 1 src/cabol.exe"
    )


HEADER = """\
       IDENTIFICATION DIVISION.
       CONTRACT-ID. {name}.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
{ws}
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 D-TRANSACTION.
          10 FILLER PIC X(1).
       05 D-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 D-DATUM.
             15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN.
{body}
       END CONTRACT {name}.
"""


class CirInspectTest(unittest.TestCase):
    exe = None
    legacy_cli = None

    @classmethod
    def setUpClass(cls):
        if cls.legacy_cli is None:
            cls.legacy_cli = resolve_legacy_cli()

    def compile(self, path: Path, backend: str):
        with tempfile.TemporaryDirectory() as td:
            out = Path(td) / "out.uplc"
            r = subprocess.run(
                [str(exe_for_backend(self.exe, self.legacy_cli, backend)), "compile", f"--backend={backend}", "-o", str(out), str(path)],
                capture_output=True, text=True, timeout=300,
            )
            return r.returncode, r.stdout + r.stderr

    def compile_src(self, name: str, ws: str, body: str, backend: str):
        src = HEADER.format(name=name, ws=ws, body=body)
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "t.cabol"
            p.write_text(src)
            return self.compile(p, backend)

    def assert_both_ok(self, path: Path):
        for backend in ("legacy-cps", "cardano-ir"):
            rc, log = self.compile(path, backend)
            self.assertEqual(rc, 0, f"{backend} refused {path.name}:\n{log}")

    def assert_both_ok_src(self, name, ws, body):
        for backend in ("legacy-cps", "cardano-ir"):
            rc, log = self.compile_src(name, ws, body, backend)
            self.assertEqual(rc, 0, f"{backend} refused synthetic {name}:\n{log}")

    # ---- shipped contracts that used to fall back on ASSERT/INSPECT ----
    def test_assert_contracts_lower(self):
        for name in (
            "assert_test.cabol",
            "assert_at_script_test.cabol",
            "assert_has_value_test.cabol",
            "assert_matches_test.cabol",
            "assert_minted_value_test.cabol",
            "tx_input_at_script_test.cabol",
            "datum_constr_test.cabol",
            "datum_from_replacing_test.cabol",
        ):
            with self.subTest(name=name):
                self.assert_both_ok(CONTRACTS / name)

    def test_inspect_contracts_lower(self):
        for name in (
            "inspect_all_bytestring_test.cabol",
            "inspect_replacing_test.cabol",
        ):
            with self.subTest(name=name):
                self.assert_both_ok(CONTRACTS / name)

    def test_nft_mint_inspect_lowers(self):
        # nft-mint's two INSPECTs lower; the remaining CIR refusal is
        # the later MOVE of SCR-MINTED-QUANTITY(1) (deeper-than-field
        # TxInfo projection, outside INSPECT/ASSERT ownership).
        rc_leg, log_leg = self.compile(CONTRACTS / "nft-mint.cabol", "legacy-cps")
        self.assertEqual(rc_leg, 0, log_leg)
        rc_cir, log_cir = self.compile(CONTRACTS / "nft-mint.cabol", "cardano-ir")
        if rc_cir != 0:
            self.assertNotIn("INSPECT", log_cir, log_cir)
            self.assertIn("deeper-than-field TxInfo projection", log_cir)

    # ---- REPLACING FIRST / LEADING + tallying liveness through a join ----
    def test_replacing_first_and_leading(self):
        ws = '       01 WS-MSG  PIC X(10) VALUE "ABCABCABCA".\n'
        for mode, expected in (("FIRST", "XBCABCABCA"), ("LEADING", "XBCABCABCA")):
            body = (
                f"           INSPECT WS-MSG REPLACING {mode} \"A\" BY \"X\".\n"
                f"           IF WS-MSG IS NOT EQUAL TO \"{expected}\"\n"
                "               REJECT BECAUSE \"bad replacing\"\n"
                "           END-IF.\n"
                "           ACCEPT.\n"
            )
            with self.subTest(mode=mode):
                self.assert_both_ok_src(f"REP-{mode}-TEST", ws, body)

    def test_inspect_tallying_live_after_branch(self):
        # Counter written at top level, INSPECT inside the sequence; the
        # tallying write must survive the branch join feeding the IF.
        ws = (
            '       01 TEXT-DATA  PIC X(6) VALUE "ABABAB".\n'
            "       01 CHAR-COUNT PIC 9(5) VALUE 0.\n"
            '       01 WS-NEEDLE  PIC X(1) VALUE "A".\n'
            "       01 WS-FLAG    PIC 9(1) VALUE 1.\n"
        )
        body = (
            "           IF WS-FLAG IS EQUAL TO 1\n"
            "               INSPECT TEXT-DATA TALLYING CHAR-COUNT FOR ALL WS-NEEDLE\n"
            "           END-IF.\n"
            "           IF CHAR-COUNT IS NOT EQUAL TO 3\n"
            "               REJECT BECAUSE \"bad count\"\n"
            "           END-IF.\n"
            "           ACCEPT.\n"
        )
        self.assert_both_ok_src("INSP-LIVE-TEST", ws, body)

    def test_assert_reads_live_after_branch(self):
        # WS-HASH is written inside a branch and read only by the ASSERT
        # after the join: liveness must keep it in the join record.
        ws = (
            '       01 WS-HASH PIC X(28) VALUE "abababababababababababababab".\n'
            "       01 WS-FLAG PIC 9(1) VALUE 1.\n"
        )
        body = (
            "           IF WS-FLAG IS EQUAL TO 1\n"
            "               MOVE WS-HASH TO WS-HASH\n"
            "           END-IF.\n"
            "           ASSERT OUTPUT 0 AT SCRIPT-HASH WS-HASH.\n"
            "           ACCEPT.\n"
        )
        self.assert_both_ok_src("ASRT-LIVE-TEST", ws, body)

    # ---- refusals: unsupported forms fail on BOTH routes, explicitly ----
    def test_refuse_unknown_datum_from_source(self):
        body = (
            "           ASSERT OUTPUT 0 HAS-DATUM FROM NO-SUCH-RECORD.\n"
            "           ACCEPT.\n"
        )
        rc_cir, log_cir = self.compile_src("ASRT-BAD-SRC", "", body, "cardano-ir")
        self.assertNotEqual(rc_cir, 0)
        self.assertIn("CBL-CIR-FALLBACK", log_cir)
        rc_leg, _ = self.compile_src("ASRT-BAD-SRC", "", body, "legacy-cps")
        self.assertNotEqual(rc_leg, 0)

    def test_refuse_linkage_tallying_counter(self):
        # Tallying into a LINKAGE-denoting name (no WS shadow) is a
        # refused write on both routes (legacy CBL-57).
        ws = '       01 TEXT-DATA  PIC X(6) VALUE "ABABAB".\n'
        body = (
            "           INSPECT TEXT-DATA TALLYING D-REDEEMER FOR ALL TEXT-DATA.\n"
            "           ACCEPT.\n"
        )
        rc_cir, log_cir = self.compile_src("INSP-BAD-COUNT", ws, body, "cardano-ir")
        self.assertNotEqual(rc_cir, 0)
        self.assertIn("[CBL-57] D-REDEEMER", log_cir)
        rc_leg, _ = self.compile_src("INSP-BAD-COUNT", ws, body, "legacy-cps")
        self.assertNotEqual(rc_leg, 0)

    def test_undeclared_tallying_counter_binds_locally(self):
        # Legacy lookup_var binds an undeclared tallying counter as a
        # fresh local; CIR mirrors it in straight-line code.
        ws = '       01 TEXT-DATA  PIC X(6) VALUE "ABABAB".\n'
        body = (
            "           INSPECT TEXT-DATA TALLYING CHAR-COUNT FOR ALL TEXT-DATA.\n"
            "           IF CHAR-COUNT IS NOT EQUAL TO 6\n"
            "               REJECT BECAUSE \"bad count\"\n"
            "           END-IF.\n"
            "           ACCEPT.\n"
        )
        self.assert_both_ok_src("INSP-LOCAL-COUNT", ws, body)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--exe", default=None)
    add_legacy_argument(ap)
    args, rest = ap.parse_known_args()
    CirInspectTest.exe = find_exe(args.exe)
    try:
        CirInspectTest.legacy_cli = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        ap.error(str(e))
    unittest.main(argv=[sys.argv[0]] + rest, verbosity=2)
