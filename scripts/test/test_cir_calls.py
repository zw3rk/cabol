#!/usr/bin/env python3
"""Standalone CABOL Cardano-IR regressions for the CALL/FUNCTION
intrinsics behind blaster_spending_utxo_accepts_theorem_test,
datum_schema_call, ux_continuing_threshold and
ux_function_assert_reasons:

- CURRENT-SPENDING-UTXO as an opaque TxOutRef Data operand
  (data-constr-field-bytes/int over the genuine spending reference);
- CALL "datum-schema-<module>" resolving to the mined module's
  primary Constr tag (either spelling; unknown / shape-unrecorded
  modules are compile-time refusals on both routes);
- VALIDATE SIGNATURES ... WHERE <present-flags> AT LEAST <n>
  (enabled flag without a signatory rejects; disabled flag counts 0);
- FUNCTION COUNT-TX-INPUTS-AT-SCRIPT / SUM-INPUT-VALUE-AT-SCRIPT /
  VALUE-PAID-TO-PUBKEY / VALUE-SPENT-OF-ASSET.

Each case compiles through the public CLI on BOTH routes
(legacy-cps and cardano-ir) and evaluates both with the pinned
pluc on the same crafted ScriptContext; verdicts must agree with
the expected oracle. Run:

  timeout 900 python3 scripts/test/test_cir_calls.py
"""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

import test_cabol_cir_parity as parity

REPO = Path(__file__).resolve().parents[2]

C = parity.C
CLI = parity.resolve_cli(None)
PLUC = parity.resolve_pluc(None)

HASH_A = b"a" * 28
PKH_A = b"A" * 28
POOL = bytes.fromhex("ab" * 28)
POL = b"POLX"
NAME = b"NAME"
EXPECTED_TXID = bytes.fromhex(
    "111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000")


def script_cred(h: bytes) -> C.Constr:
    return C.Constr(1, (C.b(h),))


def address(cred: C.Data, stake: C.Data = None) -> C.Constr:
    return C.Constr(0, (cred, C.nothing() if stake is None else stake))


def value(entries) -> C.Map:
    by_policy = {}
    for pol, tok, qty in entries:
        by_policy.setdefault(pol, []).append((C.b(tok), C.i(qty)))
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple(toks))) for pol, toks in by_policy.items()))


def tx_out(addr: C.Data, val: C.Data, datum: C.Data = None) -> C.Constr:
    if datum is None:
        datum = C.Constr(C.NO_OUTPUT_DATUM_TAG, ())
    return C.Constr(C.TX_OUT_TAG, (addr, val, datum, C.nothing()))


def tx_in(out: C.Data, idx: int = 0) -> C.Constr:
    return C.Constr(0, (C.tx_out_ref(b"t" * 32, idx), out))


def inline(inner: C.Data) -> C.Constr:
    return C.Constr(2, (inner,))


ADDR_POOL = address(script_cred(POOL))
ADDR_SCRIPT_A = address(script_cred(HASH_A))
ADDR_PKH_A = address(C.pubkey_credential(PKH_A))
CONTINUING_DATUM = C.Constr(0, (C.i(10), C.i(20)))


def function_contract() -> str:
    return f"""       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-CALLS-FUNCTION.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS.
          05 WS-AMT PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-HASH PIC X(28) VALUE "{HASH_A.decode()}".
          05 WS-PKH PIC X(28) VALUE "{PKH_A.decode()}".
          05 WS-POL PIC X(4) VALUE "{POL.decode()}".
          05 WS-NAME PIC X(4) VALUE "{NAME.decode()}".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 T-TX.
          10 FILLER PIC X(1).
       05 T-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 T-DATUM.
             15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN.
           MOVE FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(WS-HASH)
              TO WS-AMT.
           IF WS-AMT IS NOT EQUAL TO 1
              REJECT BECAUSE "count-inputs mismatch"
           END-IF.
           MOVE FUNCTION SUM-INPUT-VALUE-AT-SCRIPT
              (WS-HASH, WS-POL, WS-NAME) TO WS-AMT.
           IF WS-AMT IS NOT EQUAL TO 11
              REJECT BECAUSE "sum-input mismatch"
           END-IF.
           MOVE FUNCTION VALUE-PAID-TO-PUBKEY
              (WS-PKH, WS-POL, WS-NAME) TO WS-AMT.
           IF WS-AMT IS NOT EQUAL TO 5
              REJECT BECAUSE "paid mismatch"
           END-IF.
           MOVE FUNCTION VALUE-SPENT-OF-ASSET(WS-POL, WS-NAME)
              TO WS-AMT.
           IF WS-AMT IS NOT EQUAL TO 14
              REJECT BECAUSE "spent mismatch"
           END-IF.
           ACCEPT.
       END CONTRACT CIR-CALLS-FUNCTION.
"""


def datum_schema_contract(spelling: str) -> str:
    return f"""       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-DATUM-SCHEMA.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 WS-TAG PIC S9(18) USAGE COMP-5 VALUE -1.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 T-TX.
          10 FILLER PIC X(1).
       05 T-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 T-DATUM.
             15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN.
           CALL "{spelling}" RETURNING WS-TAG.
           IF WS-TAG IS NOT EQUAL TO 0
              REJECT BECAUSE "tag mismatch"
           END-IF.
           ACCEPT.
       END CONTRACT CIR-DATUM-SCHEMA.
"""


class CirCallsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not CLI:
            raise AssertionError("cabol CLI not found; build src/cabol.exe")
        if not PLUC:
            raise AssertionError("pinned pluc not found")
        cls.legacy_cli = parity.resolve_legacy_cli()
        tmp = tempfile.TemporaryDirectory(prefix="cir-calls-")
        cls.addClassCleanup(tmp.cleanup)
        cls.tmp = Path(tmp.name)

    def setUp(self):
        self.counter = 0

    def compile_both(self, name, source):
        self.counter += 1
        src = self.tmp / f"{name}-{self.counter}.cabol"
        src.write_text(source)
        units = {}
        for route in ("legacy-cps", "cardano-ir"):
            uplc = self.tmp / f"{name}-{self.counter}.{route}.uplc"
            cls_, diag = parity.compile_route(
                parity.exe_for_backend(CLI, self.legacy_cli, route), route, "default", src, uplc, None, 180)
            units[route] = (cls_, uplc, diag)
        return units

    def compile_contract(self, name, filename):
        self.counter += 1
        src = REPO / "test" / "contracts" / filename
        units = {}
        for route in ("legacy-cps", "cardano-ir"):
            uplc = self.tmp / f"{name}-{self.counter}.{route}.uplc"
            cls_, diag = parity.compile_route(
                parity.exe_for_backend(CLI, self.legacy_cli, route), route, "default", src, uplc, None, 180)
            units[route] = (cls_, uplc, diag)
        return units

    def assert_parity(self, name, units, context, expected):
        arg = C.render_arg(context)
        for route, (cls_, uplc, diag) in units.items():
            self.assertEqual(cls_, "ok",
                             f"{name} {route} compile: {diag}")
            verdict, diag = parity.eval_script(PLUC, uplc, arg, 120)
            self.assertEqual(verdict, expected,
                             f"{name} {route}: {verdict} != {expected} {diag}")

    def assert_compile_refused_both(self, name, source):
        units = self.compile_both(name, source)
        for route, (cls_, _uplc, diag) in units.items():
            self.assertIn(cls_, ("compile_error", "compile_fallback"),
                                f"{name} {route} unexpectedly compiled: {diag}")

    # ---- CURRENT-SPENDING-UTXO -------------------------------------

    def test_spending_utxo(self):
        units = self.compile_contract(
            "spending-utxo", "blaster_spending_utxo_accepts_theorem_test.cabol")
        good = C.spending_context(out_ref=EXPECTED_TXID, out_index=1)
        self.assert_parity("spending-utxo", units, good, "ACCEPT")
        wrong_index = C.spending_context(out_ref=EXPECTED_TXID, out_index=2)
        self.assert_parity("spending-utxo-idx", units, wrong_index, "REJECT")
        wrong_id = C.spending_context(out_ref=b"t" * 32, out_index=1)
        self.assert_parity("spending-utxo-id", units, wrong_id, "REJECT")

    # ---- datum-schema CALL ------------------------------------------

    def test_datum_schema_call_contract(self):
        units = self.compile_contract(
            "datum-schema", "datum_schema_call.cabol")
        self.assert_parity("datum-schema", units,
                           C.spending_context(), "ACCEPT")

    def test_datum_schema_other_module(self):
        units = self.compile_both(
            "datum-schema-pool",
            datum_schema_contract("datum-schema-pool_datum_v1"))
        self.assert_parity("datum-schema-pool", units,
                           C.spending_context(), "ACCEPT")

    def test_datum_schema_camel_spelling(self):
        # Either spelling resolves, as in legacy resolve_call_spelling.
        units = self.compile_both(
            "datum-schema-camel",
            datum_schema_contract("datum-schema-VestingDatumV1"))
        self.assert_parity("datum-schema-camel", units,
                           C.spending_context(), "ACCEPT")

    def test_datum_schema_refusals(self):
        # Unknown module and a name-resolvable but shape-unrecorded
        # module refuse at compile time on both routes.
        for spelling in ("datum-schema-vesting_datum_v9",
                         "datum-schema-factory_datum_v1"):
            self.assert_compile_refused_both(
                "datum-schema-bad", datum_schema_contract(spelling))

    # ---- VALIDATE SIGNATURES ... WHERE ... AT LEAST -----------------

    def _continuing_context(self, signatories):
        outputs = [tx_out(
            ADDR_POOL, value([(b"", b"", 30)]),
            datum=inline(CONTINUING_DATUM))]
        return C.spending_context(
            signatories=signatories, outputs=outputs,
            datum=CONTINUING_DATUM)

    def test_continuing_threshold(self):
        units = self.compile_contract(
            "continuing-threshold", "ux_continuing_threshold.cabol")
        a, b = bytes.fromhex("aa" * 28), bytes.fromhex("bb" * 28)
        # Both enabled signers present; the disabled third claim
        # (ccc...) is unsigned and must not matter. Count 2 >= 2.
        self.assert_parity("continuing-threshold", units,
                           self._continuing_context([a, b]), "ACCEPT")
        # Enabled signer b missing: enabled claim rejects outright.
        self.assert_parity("continuing-threshold-missing", units,
                           self._continuing_context([a]), "REJECT")
        # No signatories at all: enabled claims reject.
        self.assert_parity("continuing-threshold-none", units,
                           self._continuing_context([]), "REJECT")
        # Wrong continuation value (31 != 30) rejects.
        bad = C.spending_context(
            signatories=[a, b],
            outputs=[tx_out(ADDR_POOL, value([(b"", b"", 31)]),
                            datum=inline(CONTINUING_DATUM))],
            datum=CONTINUING_DATUM)
        self.assert_parity("continuing-threshold-value", units, bad, "REJECT")

    # ---- FUNCTION forms ----------------------------------------------

    def test_function_assert_reasons_contract(self):
        units = self.compile_contract(
            "function-assert", "ux_function_assert_reasons.cabol")
        validity = C.interval_half_open(100, 200)
        datum = C.Constr(0, (C.b(b"o" * 28),))
        good = C.spending_context(
            outputs=[tx_out(ADDR_POOL, value([(b"", b"", 1000000)]))],
            validity=validity, datum=datum)
        self.assert_parity("function-assert", units, good, "ACCEPT")
        missing = C.spending_context(
            outputs=[tx_out(ADDR_SCRIPT_A, value([(b"", b"", 1000000)]))],
            validity=validity, datum=datum)
        self.assert_parity("function-assert-missing", units, missing, "REJECT")

    def test_function_values(self):
        units = self.compile_both("function-values", function_contract())
        inputs = [
            tx_in(tx_out(ADDR_SCRIPT_A,
                         value([(b"", b"", 2000000), (POL, NAME, 11)]))),
            tx_in(tx_out(ADDR_PKH_A, value([(POL, NAME, 3)])), 1),
        ]
        outputs = [tx_out(ADDR_PKH_A, value([(POL, NAME, 5)]))]
        good = C.spending_context(inputs=inputs, outputs=outputs)
        self.assert_parity("function-values", units, good, "ACCEPT")
        # Spent total drops to 3 (no script input): count and sums move.
        short = C.spending_context(
            inputs=[tx_in(tx_out(ADDR_PKH_A, value([(POL, NAME, 3)])), 1)],
            outputs=outputs)
        self.assert_parity("function-values-short", units, short, "REJECT")


if __name__ == "__main__":
    unittest.main()
