#!/usr/bin/env python3
"""Cardano-IR regressions for SELECT ... ASSIGN TO REFERENCE-INPUT.

Each real contract in test/contracts is compiled through the public
CLI on BOTH routes (legacy-cps and cardano-ir) and evaluated with the
pinned pluc on crafted ScriptContexts carrying reference inputs.
Verdicts must agree across routes and with the expected oracle:
first script-hash match with an inline datum whose filters pass
wins (ledger order, no deduplication); a hash match without an
inline datum rejects even when a later input would match; a filter
miss continues the walk; no match rejects.

Run: timeout 600 python3 scripts/test/test_cir_refs.py
"""

from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

import test_cabol_cir_parity as parity

REPO = Path(__file__).resolve().parents[2]

C = parity.C
CLI = parity.resolve_cli(None)
PLUC = parity.resolve_pluc(None)
CONTRACTS = REPO / "test" / "contracts"


def script_address(h: bytes) -> C.Constr:
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def ada_value(amount: int = 1_000_000) -> C.Map:
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(amount)),))),))


def tx_out(addr: C.Data, datum: C.Data = None) -> C.Constr:
    datum_cell = (C.nothing() if datum is None
                  else C.Constr(2, (datum,)))
    return C.Constr(C.TX_OUT_TAG, (addr, ada_value(), datum_cell, C.nothing()))


def ref_input(h: bytes, datum: C.Data = None, idx: int = 0) -> C.Constr:
    """TxInInfo = Constr 0 [TxOutRef, TxOut]."""
    return C.Constr(0, (C.tx_out_ref(b"t" * 32, idx),
                        tx_out(script_address(h), datum)))


def spending_ctx(ref_inputs=(), datum=None, redeemer=None, signatories=()):
    info = C.tx_info(reference_inputs=list(ref_inputs),
                     signatories=list(signatories),
                     tx_id=b"x" * 32)
    return C.script_context(
        info,
        C.i(0) if redeemer is None else redeemer,
        C.spending_script_info(b"s" * 32, 0, datum))


def feed(*fields: C.Data) -> C.Constr:
    return C.Constr(0, tuple(fields))


ORACLE_HASH = bytes.fromhex("cd" * 28)
AB_HASH = bytes.fromhex("ab" * 28)
FEED_HASH = bytes.fromhex(
    "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12")
OWNER = b"O" * 28


def evaluate(uplc: Path, ctx: C.Data) -> str:
    proc = subprocess.run(
        [PLUC, "--timeout", "60", str(uplc), "--arg", C.render_arg(ctx)],
        capture_output=True, text=True, timeout=120)
    return parity.classify_eval(proc.returncode, proc.stdout)


class RefInputParity(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not CLI or not PLUC:
            raise RuntimeError("cabol CLI or pinned pluc unavailable")
        cls.legacy_cli = parity.resolve_legacy_cli()
        tmp = tempfile.TemporaryDirectory(prefix="cir-refs-")
        cls.addClassCleanup(tmp.cleanup)
        cls.tmp = Path(tmp.name)
        cls.uplc = {}
        for name in ("oracle_consumer_demo", "ref_input_test",
                     "cdp_vault", "marketplace_listing_cip68",
                     "selected_reference_input_compare_filter_test",
                     "selected_reference_input_tag_filter_test"):
            for route in ("legacy-cps", "cardano-ir"):
                out = cls.tmp / f"{name}.{route}.uplc"
                status, diags = parity.compile_route(
                    parity.exe_for_backend(CLI, cls.legacy_cli, route), route, "1", CONTRACTS / f"{name}.cabol", out, None, 90)
                if status != "ok":
                    raise AssertionError(f"{name} {route}: {diags}")
                cls.uplc[(name, route)] = out

    def check(self, name, ctx, expected):
        for route in ("legacy-cps", "cardano-ir"):
            got = evaluate(self.uplc[(name, route)], ctx)
            self.assertEqual(expected, got, f"{name} {route}")

    def test_owner_actions_need_reference_and_signature(self):
        # Resolve 88-level actions and nested datum fields alongside a
        # selected 01 record. A bare integer is not an action record.
        royalty_hash = bytes.fromhex(
            "decafdecafdecafdecafdecafdecafdecafdecafdecafdecafdecaff")
        for name, datum, ref, action in (
            ("cdp_vault", feed(C.b(OWNER), C.i(10), C.i(0), C.i(1)),
             ref_input(ORACLE_HASH, feed(C.i(7), C.i(150), C.i(1))),
             feed(C.i(5), C.i(0))),
            ("marketplace_listing_cip68",
             feed(C.b(OWNER), C.i(100), C.b(b"p" * 28), C.b(b"n" * 32),
                  C.i(100), C.b(b"f" * 28)),
             ref_input(royalty_hash, feed(C.b(b"m" * 28), C.b(b"r" * 28),
                                          C.i(700), C.b(b"n" * 32))),
             feed(C.i(1))),
        ):
            with self.subTest(name=name):
                self.check(name, spending_ctx([ref], datum, action, [OWNER]), "ACCEPT")
                self.check(name, spending_ctx([ref], datum, action, []), "REJECT")
                self.check(name, spending_ctx([], datum, action, [OWNER]), "REJECT")
                self.check(name, spending_ctx([ref], datum, C.i(1), [OWNER]), "REJECT")

    # -- oracle_consumer_demo: unfiltered, threshold + signature --
    def test_oracle_accept(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(ORACLE_HASH, feed(C.i(7), C.i(150), C.i(1)))],
            datum=feed(C.i(100), C.b(OWNER)),
            signatories=[OWNER])
        self.check("oracle_consumer_demo", ctx, "ACCEPT")

    def test_oracle_price_below_threshold_rejects(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(ORACLE_HASH, feed(C.i(7), C.i(100), C.i(1)))],
            datum=feed(C.i(100), C.b(OWNER)),
            signatories=[OWNER])
        self.check("oracle_consumer_demo", ctx, "REJECT")

    def test_oracle_unsigned_rejects(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(ORACLE_HASH, feed(C.i(7), C.i(150), C.i(1)))],
            datum=feed(C.i(100), C.b(OWNER)))
        self.check("oracle_consumer_demo", ctx, "REJECT")

    def test_oracle_missing_rejects(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(b"z" * 28, feed(C.i(7), C.i(150), C.i(1)))],
            datum=feed(C.i(100), C.b(OWNER)),
            signatories=[OWNER])
        self.check("oracle_consumer_demo", ctx, "REJECT")

    def test_oracle_hash_match_without_inline_datum_rejects(self):
        # Legacy rejects at the first hash match with no inline datum;
        # a later well-formed match must not rescue it.
        ctx = spending_ctx(
            ref_inputs=[ref_input(ORACLE_HASH, None, 0),
                        ref_input(ORACLE_HASH, feed(C.i(7), C.i(150), C.i(1)), 1)],
            datum=feed(C.i(100), C.b(OWNER)),
            signatories=[OWNER])
        self.check("oracle_consumer_demo", ctx, "REJECT")

    def test_oracle_first_match_wins(self):
        # Two identical-hash ref inputs: the first (price 50) binds,
        # so the threshold check rejects despite the later price 150.
        ctx = spending_ctx(
            ref_inputs=[ref_input(ORACLE_HASH, feed(C.i(7), C.i(50), C.i(1)), 0),
                        ref_input(ORACLE_HASH, feed(C.i(7), C.i(150), C.i(1)), 1)],
            datum=feed(C.i(100), C.b(OWNER)),
            signatories=[OWNER])
        self.check("oracle_consumer_demo", ctx, "REJECT")

    # -- ref_input_test: DATUM-FIELD 0 EQUAL TO WS-ROUND-ID (1) --
    def test_ref_filter_skips_to_second(self):
        ctx = spending_ctx(ref_inputs=[
            ref_input(AB_HASH, feed(C.i(2), C.i(9), C.i(1)), 0),
            ref_input(AB_HASH, feed(C.i(1), C.i(9), C.i(1)), 1)])
        self.check("ref_input_test", ctx, "ACCEPT")

    def test_ref_filter_no_match_rejects(self):
        ctx = spending_ctx(ref_inputs=[
            ref_input(AB_HASH, feed(C.i(2), C.i(9), C.i(1)), 0)])
        self.check("ref_input_test", ctx, "REJECT")

    # -- compare filter: field 1 NOT LESS THAN redeemer MIN-PRICE --
    def test_compare_filter_skips_low_then_accepts(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(FEED_HASH, feed(C.i(1), C.i(5)), 0),
                        ref_input(FEED_HASH, feed(C.i(1), C.i(15)), 1)],
            redeemer=feed(C.i(10)))
        self.check("selected_reference_input_compare_filter_test", ctx, "ACCEPT")

    def test_compare_filter_none_pass_rejects(self):
        ctx = spending_ctx(
            ref_inputs=[ref_input(FEED_HASH, feed(C.i(1), C.i(5)), 0)],
            redeemer=feed(C.i(10)))
        self.check("selected_reference_input_compare_filter_test", ctx, "REJECT")

    # -- tag filter: field 2 CONSTR-TAG IS redeemer EXPECTED-TAG --
    def test_tag_filter_skips_wrong_tag_then_accepts(self):
        ctx = spending_ctx(
            ref_inputs=[
                ref_input(FEED_HASH, feed(C.i(1), C.i(9), C.Constr(0, ())), 0),
                ref_input(FEED_HASH, feed(C.i(1), C.i(9), C.Constr(3, ())), 1)],
            redeemer=feed(C.i(3)))
        self.check("selected_reference_input_tag_filter_test", ctx, "ACCEPT")

    def test_tag_filter_none_pass_rejects(self):
        ctx = spending_ctx(
            ref_inputs=[
                ref_input(FEED_HASH, feed(C.i(1), C.i(9), C.Constr(0, ())), 0)],
            redeemer=feed(C.i(3)))
        self.check("selected_reference_input_tag_filter_test", ctx, "REJECT")


if __name__ == "__main__":
    unittest.main(verbosity=2)
