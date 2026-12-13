#!/usr/bin/env python3
"""Standalone CABOL Cardano-IR regressions for output/input value
aggregation CALLs (sum-output-value-at-script/address,
sum-input-value-at-address, count-tx-outputs/inputs-at-address-with-
lovelace-at-least, count-at-script-with-asset, value-entry-count).

Each case compiles a minimal contract through the public CLI on BOTH
routes (legacy-cps and cardano-ir) and evaluates both with the pinned
pluc on the same crafted ScriptContext; verdicts must agree with the
expected oracle. Run:

  timeout 600 python3 scripts/test/test_cir_sums.py
"""

from __future__ import annotations

import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts" / "cost"))

import contexts as C  # noqa: E402

_spec = importlib.util.spec_from_file_location(
    "cabol_cir_parity", REPO / "scripts" / "test" / "test_cabol_cir_parity.py")
parity = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(parity)

CLI = parity.resolve_cli(None)
PLUC = parity.resolve_pluc(None)

HASH_A = b"a" * 28
HASH_B = b"b" * 28
PKH_A = b"A" * 28
PKH_B = b"B" * 28
STAKE = b"S" * 28
POL = b"POLX"
NAME = b"NAME"


def script_cred(h: bytes) -> C.Constr:
    return C.Constr(1, (C.b(h),))


def address(cred: C.Data, stake: C.Data = None) -> C.Constr:
    return C.Constr(0, (cred, C.nothing() if stake is None else stake))


def value(entries) -> C.Map:
    """entries: (policy, token, qty) triples."""
    by_policy = {}
    for pol, tok, qty in entries:
        by_policy.setdefault(pol, []).append((C.b(tok), C.i(qty)))
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple(toks))) for pol, toks in by_policy.items()))


def tx_out(addr: C.Data, val: C.Data) -> C.Constr:
    return C.Constr(C.TX_OUT_TAG,
                    (addr, val, C.Constr(C.NO_OUTPUT_DATUM_TAG, ()), C.nothing()))


def tx_in(out: C.Data, idx: int = 0) -> C.Constr:
    return C.Constr(0, (C.tx_out_ref(b"t" * 32, idx), out))


def ctx(outputs=(), inputs=(), datum=None, redeemer=None) -> C.Constr:
    return C.spending_context(outputs=list(outputs), inputs=list(inputs),
                              datum=datum, redeemer=redeemer)


ADDR_A = address(C.pubkey_credential(PKH_A))
ADDR_B = address(C.pubkey_credential(PKH_B))
ADDR_SCRIPT = address(script_cred(HASH_A))
TOK = (POL, NAME)


def contract(name, body, datum_field="15 FILLER PIC X(1).", extra_ws=""):
    return f"""       IDENTIFICATION DIVISION.
       CONTRACT-ID. {name}.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS.
          05 WS-AMT PIC S9(18) USAGE COMP-5 VALUE 0.
          05 WS-HASH PIC X(28) VALUE "{HASH_A.decode()}".
          05 WS-POL PIC X(4) VALUE "{POL.decode()}".
          05 WS-NAME PIC X(4) VALUE "{NAME.decode()}".
{extra_ws}       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 T-TX.
          10 FILLER PIC X(1).
       05 T-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
          10 T-DATUM.
             {datum_field}
       PROCEDURE DIVISION.
       MAIN.
{body}
       END CONTRACT {name}.
"""


def accept_iff(expected):
    return (f'           IF WS-AMT IS NOT EQUAL TO {expected}\n'
            f'              REJECT BECAUSE "sum mismatch"\n'
            f'           END-IF.\n'
            f'           ACCEPT.\n')


AT_SCRIPT = contract("CIR-SUM-AT-SCRIPT", """           CALL "sum-output-value-at-script"
              USING WS-HASH WS-POL WS-NAME RETURNING WS-AMT.
""" + accept_iff(7))

AT_SCRIPT_LOVELACE = contract("CIR-SUM-AT-SCRIPT-LOV", """           CALL "sum-output-value-at-script"
              USING WS-HASH "" "" RETURNING WS-AMT.
""" + accept_iff(5000000))

DATA_ADDR = "15 W-ADDR USAGE DATA."
AT_ADDRESS = contract("CIR-SUM-AT-ADDRESS", """           CALL "sum-output-value-at-address"
              USING W-ADDR WS-POL WS-NAME RETURNING WS-AMT.
""" + accept_iff(5), datum_field=DATA_ADDR)

COUNT_ADDR_LOV = contract("CIR-COUNT-AT-ADDRESS-LOV", """           CALL "count-tx-outputs-at-address-with-lovelace-at-least"
              USING W-ADDR 2000000 RETURNING WS-AMT.
""" + accept_iff(2), datum_field=DATA_ADDR)

COUNT_SCRIPT_ASSET = contract("CIR-COUNT-AT-SCRIPT-ASSET", """           CALL "count-tx-outputs-at-script-with-asset"
              USING WS-HASH WS-POL WS-NAME RETURNING WS-AMT.
""" + accept_iff(1))

SUM_INPUT_ADDR = contract("CIR-SUM-INPUT-AT-ADDRESS", """           CALL "sum-input-value-at-address"
              USING W-ADDR WS-POL WS-NAME RETURNING WS-AMT.
""" + accept_iff(11), datum_field=DATA_ADDR)

COUNT_INPUT_ADDR = contract("CIR-COUNT-INPUT-AT-ADDRESS", """           CALL "count-tx-inputs-at-address-with-lovelace-at-least"
              USING W-ADDR 2000000 RETURNING WS-AMT.
""" + accept_iff(1), datum_field=DATA_ADDR)

VALUE_COUNT = contract("CIR-VALUE-ENTRY-COUNT", """           CALL "value-entry-count"
              USING W-VAL RETURNING WS-AMT.
""" + accept_iff(4), datum_field="15 W-VAL USAGE DATA.")

FUNCTION_FORM = f"""       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-SUM-FUNCTION.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS.
          05 WS-HASH PIC X(28) VALUE "{HASH_A.decode()}".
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
           ACCEPT.
       VERIFICATION DIVISION.
       BLASTER SECTION.
       THEOREM SUM-FUNCTION-FORM.
          FOR SPENDING.
          ASSUME VALID LEDGER CONTEXT.
          IF TRANSACTION FEE IS LESS THAN
             FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT(
                WS-HASH, WS-POL, WS-NAME)
             THEN SCRIPT ACCEPTS.
       END-THEOREM.
       END CONTRACT CIR-SUM-FUNCTION.
"""

BAD_ARITY = contract("CIR-SUM-BAD-ARITY", """           CALL "sum-output-value-at-address"
              USING W-ADDR WS-POL RETURNING WS-AMT.
           ACCEPT.
""", datum_field=DATA_ADDR)


class CirSumsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not CLI:
            raise unittest.SkipTest("cabol CLI not found; build src/cabol.exe")
        if not PLUC:
            raise unittest.SkipTest("pinned pluc not found")
        cls.legacy_cli = parity.resolve_legacy_cli()
        cls.tmp = Path(tempfile.mkdtemp(prefix="cir-sums-"))
        cls.counter = 0

    def compile_both(self, name, source):
        self.counter += 1
        src = self.tmp / f"{name}-{self.counter}.cabol"
        src.write_text(source)
        units = {}
        for route in ("legacy-cps", "cardano-ir"):
            uplc = self.tmp / f"{name}-{self.counter}.{route}.uplc"
            cls, diag = parity.compile_route(parity.exe_for_backend(CLI, self.legacy_cli, route), route, "default", src,
                                             uplc, None, 180)
            units[route] = (cls, uplc, diag)
        return units

    def assert_parity(self, name, source, context, expected):
        units = self.compile_both(name, source)
        arg = C.render_arg(context)
        for route, (cls, uplc, diag) in units.items():
            self.assertEqual(cls, "ok",
                             f"{name} {route} compile: {diag}")
            verdict, diag = parity.eval_script(PLUC, uplc, arg, 120)
            self.assertEqual(verdict, expected,
                             f"{name} {route}: {verdict} != {expected} {diag}")

    def assert_cir_lowers(self, name, source):
        units = self.compile_both(name, source)
        self.assertEqual(units["cardano-ir"][0], "ok",
                         f"{name} cardano-ir: {units['cardano-ir'][2]}")

    def test_sum_output_at_script(self):
        good = ctx(outputs=[
            tx_out(ADDR_SCRIPT, value([(b"", b"", 2000000), (*TOK, 7)])),
            tx_out(ADDR_A, value([(b"", b"", 1), (*TOK, 100)])),
        ])
        self.assert_parity("at-script", AT_SCRIPT, good, "ACCEPT")
        wrong_cred = ctx(outputs=[
            tx_out(address(script_cred(HASH_B)), value([(*TOK, 7)])),
        ])
        self.assert_parity("at-script", AT_SCRIPT, wrong_cred, "REJECT")

    def test_sum_output_at_script_lovelace(self):
        good = ctx(outputs=[
            tx_out(ADDR_SCRIPT, value([(b"", b"", 2000000)])),
            tx_out(ADDR_SCRIPT, value([(b"", b"", 3000000)])),
            tx_out(ADDR_A, value([(b"", b"", 9000000)])),
        ])
        self.assert_parity("at-script-lov", AT_SCRIPT_LOVELACE, good, "ACCEPT")

    def test_sum_output_at_address(self):
        datum = C.Constr(0, (ADDR_A,))
        good = ctx(datum=datum, outputs=[
            tx_out(ADDR_A, value([(*TOK, 5)])),
            tx_out(ADDR_B, value([(*TOK, 9)])),
            tx_out(ADDR_SCRIPT, value([(*TOK, 7)])),
        ])
        self.assert_parity("at-address", AT_ADDRESS, good, "ACCEPT")
        # Datum names the other address: its sum (9) must not satisfy == 5.
        other = ctx(datum=C.Constr(0, (ADDR_B,)), outputs=good.fields[0].fields[2].items)
        self.assert_parity("at-address", AT_ADDRESS, other, "REJECT")
        # Same payment credential, different stake credential: full
        # Address equality must not match.
        staked = address(C.pubkey_credential(PKH_A),
                         C.just(C.Constr(0, (C.pubkey_credential(STAKE),))))
        stake_ctx = ctx(datum=C.Constr(0, (staked,)), outputs=[
            tx_out(ADDR_A, value([(*TOK, 5)])),
        ])
        self.assert_parity("at-address", AT_ADDRESS, stake_ctx, "REJECT")

    def test_sum_output_at_address_malformed_outputs(self):
        # A non-matching output with a malformed address is skipped by
        # full-Data equality; a non-matching output with a malformed
        # value must not fault the aggregation.
        datum = C.Constr(0, (ADDR_A,))
        mixed = ctx(datum=datum, outputs=[
            tx_out(C.Integer(3), value([(*TOK, 50)])),
            tx_out(ADDR_B, C.Integer(3)),
            tx_out(ADDR_A, value([(*TOK, 5)])),
        ])
        self.assert_parity("at-address-malf", AT_ADDRESS, mixed, "ACCEPT")

    def test_count_outputs_at_address_lovelace(self):
        datum = C.Constr(0, (ADDR_A,))
        good = ctx(datum=datum, outputs=[
            tx_out(ADDR_A, value([(b"", b"", 1000000)])),
            tx_out(ADDR_A, value([(b"", b"", 2000000)])),
            tx_out(ADDR_A, value([(b"", b"", 3000000)])),
            tx_out(ADDR_B, value([(b"", b"", 9000000)])),
        ])
        self.assert_parity("count-addr-lov", COUNT_ADDR_LOV, good, "ACCEPT")
        short = ctx(datum=datum, outputs=[
            tx_out(ADDR_A, value([(b"", b"", 2000000)])),
        ])
        self.assert_parity("count-addr-lov", COUNT_ADDR_LOV, short, "REJECT")

    def test_count_outputs_at_script_with_asset(self):
        good = ctx(outputs=[
            tx_out(ADDR_SCRIPT, value([(*TOK, 4)])),
            tx_out(ADDR_SCRIPT, value([(b"", b"", 100)])),
            tx_out(ADDR_SCRIPT, value([(*TOK, -2)])),
            tx_out(ADDR_A, value([(*TOK, 4)])),
        ])
        self.assert_parity("count-script-asset", COUNT_SCRIPT_ASSET, good,
                           "ACCEPT")

    def test_sum_and_count_inputs_at_address(self):
        datum = C.Constr(0, (ADDR_A,))
        # Canonical Value order (ADA pair first), as in ledger Data.
        good = ctx(datum=datum, inputs=[
            tx_in(tx_out(ADDR_A, value([(b"", b"", 2500000), (*TOK, 11)]))),
            tx_in(tx_out(ADDR_B, value([(b"", b"", 9000000), (*TOK, 3)])), 1),
        ])
        self.assert_parity("sum-input-addr", SUM_INPUT_ADDR, good, "ACCEPT")
        self.assert_parity("count-input-addr", COUNT_INPUT_ADDR, good, "ACCEPT")

    def test_value_entry_count(self):
        val = value([(b"", b"", 2000000), (b"P1", b"T1", 1),
                     (b"P1", b"T2", 2), (b"P2", b"T3", 3)])
        good = ctx(datum=C.Constr(0, (val,)))
        self.assert_parity("value-entry-count", VALUE_COUNT, good, "ACCEPT")
        more = ctx(datum=C.Constr(0, (value([
            (b"", b"", 1), (b"P1", b"T1", 1), (b"P1", b"T2", 2),
            (b"P2", b"T3", 3), (b"P2", b"T4", 4)]),)))
        self.assert_parity("value-entry-count", VALUE_COUNT, more, "REJECT")

    def test_value_entry_count_malformed(self):
        # A non-Map value operand fails closed on both routes.
        bad = ctx(datum=C.Constr(0, (C.Integer(7),)))
        self.assert_parity("value-entry-count-bad", VALUE_COUNT, bad, "REJECT")

    def test_function_form_lowers(self):
        self.assert_cir_lowers("function-form", FUNCTION_FORM)

    def test_bad_arity_refused(self):
        units = self.compile_both("bad-arity", BAD_ARITY)
        self.assertNotEqual(units["cardano-ir"][0], "ok",
                            "cardano-ir accepted a 2-arg sum-output-value-at-address")


if __name__ == "__main__":
    unittest.main(verbosity=2)
