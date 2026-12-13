#!/usr/bin/env python3
"""Deep LINKAGE traversal on the opt-in cardano-ir route.

Covers the traversal shapes that used to refuse with
CBL-CIR-FALLBACK on --backend=cardano-ir:

* optimization_test: a datum leaf below a static OCCURS group
  (``VALUE-ITEM(1)`` projects through the VALUES list).
* copybook_vesting_test: the validity interval and action select
  the beneficiary claim or owner cancellation.
* nft-mint: ``SCR-MINTED-QUANTITY(1)`` below a FIELD-INDEX MINT
  OCCURS group is the first flattened mint asset's quantity
  (Value = Map policy (Map token-name quantity), encoding order).

Every case must produce its expected verdict on both public routes
with the pinned evaluator on a V3 ScriptContext.
"""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from test_cabol_cir_parity import (add_legacy_argument, classify_eval,
                                 exe_for_backend, resolve_cli,
                                 resolve_legacy_cli, resolve_pluc)

REPO = Path(__file__).resolve().parents[2]
CONTRACTS = REPO / "test" / "contracts"
COPYBOOKS = REPO / "copybooks"


# --- minimal Plutus V3 Data rendering (pluc --arg text form) ----------
def I(v):
    return f"I {v}"


def B(bts):
    if isinstance(bts, str):
        bts = bts.encode()
    return "B #" + bts.hex()


def C(tag, *fields):
    return f"Constr {tag} [" + ", ".join(fields) + "]"


def L(items):
    return "List [" + ", ".join(items) + "]"


def M(pairs):
    inner = ", ".join(f"({k}, {v})" for k, v in pairs)
    return f"Map [{inner}]"


def just(x):
    return C(0, x)


def nothing():
    return C(1)


def ada(lovelace):
    return M([(B(b""), M([(B(b""), I(lovelace))]))])


def tx_out(pkh, lovelace):
    addr = C(0, C(0, B(pkh)), nothing())
    return C(0, addr, ada(lovelace), C(0), nothing())


def tx_in(tx_id, idx, pkh, lovelace):
    return C(0, C(0, B(tx_id), I(idx)), tx_out(pkh, lovelace))


def tx_info(*, inputs=(), outputs=(), fee=0, mint=None, validity=None,
            signatories=()):
    if mint is None:
        mint = M([])
    if validity is None:
        validity = C(0, C(0, C(2), C(1)), C(0, C(2), C(1)))
    fields = [
        L(list(inputs)),          # 0 inputs
        L([]),                    # 1 reference_inputs
        L(list(outputs)),         # 2 outputs
        I(fee),                   # 3 fee
        mint,                     # 4 mint
        L([]),                    # 5 certs
        M([]),                    # 6 withdrawals
        validity,                 # 7 valid_range
        L([B(s) for s in signatories]),  # 8 signatories
        M([]),                    # 9 redeemers
        M([]),                    # 10 datums
        B(b"t" * 32),             # 11 tx_id
        M([]),                    # 12 votes
        L([]),                    # 13 proposals
        nothing(),                # 14 treasury
        nothing(),                # 15 donation
    ]
    return C(0, *fields)


def interval_from(lower, upper=None):
    # Interval = Constr 0 [LowerBound, UpperBound];
    # Bound = Constr 0 [Extended, Closure]; Finite = Constr 1 [I t].
    lower_b = C(0, C(1, I(lower)), C(1))
    upper_b = C(0, C(2) if upper is None else C(1, I(upper)), C(1))
    return C(0, lower_b, upper_b)


def spending_info(datum, tx_id=b"c" * 32, idx=0):
    return C(1, C(0, B(tx_id), I(idx)), just(datum))


def script_context(info, redeemer, script_info):
    return f"(con data ({C(0, info, redeemer, script_info)}))"


BENE = b"b" * 28
OWNER = b"o" * 28
POLICY = b"p" * 28
AUTH_HASH = bytes.fromhex("a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2")


class CirDeepTest(unittest.TestCase):
    exe = None
    legacy_cli = None
    pluc = None

    @classmethod
    def setUpClass(cls):
        if cls.legacy_cli is None:
            cls.legacy_cli = resolve_legacy_cli()

    def compile(self, name, backend):
        td = tempfile.TemporaryDirectory()
        self.addCleanup(td.cleanup)
        out = Path(td.name) / "out.uplc"
        r = subprocess.run(
            [str(exe_for_backend(self.exe, self.legacy_cli, backend)), "compile", f"--backend={backend}", "-O1",
             "-I", str(COPYBOOKS), str(CONTRACTS / name), "-o", str(out)],
            capture_output=True, text=True, timeout=120)
        return r.returncode, r.stdout + r.stderr, out

    def verdict(self, uplc, arg):
        r = subprocess.run(
            [str(self.pluc), "--timeout", "60", str(uplc), "--arg", arg],
            capture_output=True, text=True, timeout=120)
        return classify_eval(r.returncode, r.stdout)

    def check_routes(self, name, cases):
        for route in ("cardano-ir", "legacy-cps"):
            rc, log, uplc = self.compile(name, route)
            self.assertEqual(rc, 0, f"{route} refused {name}:\n{log}")
            for label, arg, want in cases:
                self.assertEqual(want, self.verdict(uplc, arg),
                                 f"{route} {name} {label}")

    # ---- optimization_test: datum leaf through a static OCCURS list ----
    def test_optimization_datum_occurs_projection(self):
        def ctx(maxv, minv, thresh, vals):
            cfg = C(0, I(maxv), I(minv), I(thresh))
            datum = C(0, cfg, L([C(0, I(v)) for v in vals]))
            return script_context(tx_info(), B(b"x"), spending_info(datum))

        cases = [
            # total = (max-min) + v1+v2+v3 (+ v4+v5 when thresh>1000)
            ("accept-under-max", ctx(1000, 100, 500, [10] * 10), "ACCEPT"),
            ("accept-over-thresh", ctx(1000, 100, 5000, [10] * 10), "ACCEPT"),
            ("reject-over-max", ctx(1000, 100, 500, [100] * 10), "REJECT"),
        ]
        self.check_routes("optimization_test.cabol", cases)

    def test_vesting_interval(self):
        def ctx(slot, deadline, action, sigs, upper=None):
            datum = C(0, B(BENE), B(OWNER), I(deadline))
            redeemer = C(0, B(action))
            info = tx_info(validity=interval_from(slot, upper), signatories=sigs)
            return script_context(info, redeemer, spending_info(datum))

        cases = [
            ("claim-after-deadline", ctx(200, 100, b"CLAIM", [BENE]), "ACCEPT"),
            ("claim-before-deadline", ctx(50, 100, b"CLAIM", [BENE]), "REJECT"),
            ("cancel-before-deadline", ctx(50, 100, b"CANCEL", [OWNER], 99), "ACCEPT"),
            ("cancel-spans-deadline", ctx(50, 100, b"CANCEL", [OWNER], 100), "REJECT"),
            ("cancel-unbounded", ctx(50, 100, b"CANCEL", [OWNER]), "REJECT"),
            ("cancel-at-deadline", ctx(100, 100, b"CANCEL", [BENE]), "REJECT"),
            ("unknown-action", ctx(200, 100, b"OTHER", [BENE]), "REJECT"),
            ("claim-at-deadline", ctx(100, 100, b"CLAIM", [BENE]), "ACCEPT"),
            ("claim-wrong-signer", ctx(200, 100, b"CLAIM", [OWNER]), "REJECT"),
        ]
        self.check_routes("copybook_vesting_test.cabol", cases)

    def test_positional_group_is_not_a_clock(self):
        # An unindexed group in position zero attempts to read the
        # input list as a record. Calling a field CURRENT-SLOT cannot
        # turn that malformed projection into a validity bound.
        src = (CONTRACTS / "copybook_vesting_test.cabol").read_text()
        src = src.replace("10 FILLER         PIC X(1).",
                          "10 TX-INFO.\n             15 CURRENT-SLOT PIC S9(18).")
        src = src.replace("FUNCTION TX-VALID-FROM()", "CURRENT-SLOT")
        self.assertIn("15 CURRENT-SLOT", src)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "positional.cabol"
            path.write_text(src)
            datum = C(0, B(BENE), B(OWNER), I(100))
            info = tx_info(validity=interval_from(200), signatories=[BENE])
            arg = script_context(info, C(0, B(b"CLAIM")), spending_info(datum))
            self.check_routes(path, [("bad-field", arg, "REJECT")])

    # ---- nft-mint: FIELD-INDEX MINT flattened quantity ----
    def test_nft_mint_quantity(self):
        def ctx(qty, spent=True, policy=POLICY):
            inputs = []
            if spent:
                inputs.append(tx_in(AUTH_HASH, 0, b"s" * 28, 1_000_000))
            mint = M([(B(policy), M([(B(b"NFT"), I(qty))]))])
            info = tx_info(inputs=inputs, mint=mint)
            return script_context(info, B(b"x"), C(0, B(POLICY)))

        cases = [
            ("accept-one", ctx(1), "ACCEPT"),
            ("reject-qty-two", ctx(2), "REJECT"),
            ("reject-authority-unspent", ctx(1, spent=False), "REJECT"),
            ("reject-wrong-policy", ctx(1, policy=b"q" * 28), "REJECT"),
        ]
        self.check_routes("nft-mint.cabol", cases)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--exe", default=None)
    ap.add_argument("--pluc", default=None)
    add_legacy_argument(ap)
    args, rest = ap.parse_known_args()
    CirDeepTest.exe = resolve_cli(args.exe or os.environ.get("CABOL_EXE"))
    try:
        CirDeepTest.legacy_cli = resolve_legacy_cli(args.legacy_cabol)
    except ValueError as e:
        raise RuntimeError(str(e)) from e
    CirDeepTest.pluc = resolve_pluc(args.pluc)
    if not CirDeepTest.exe or not CirDeepTest.pluc:
        raise RuntimeError("cabol CLI or pinned pluc unavailable")
    unittest.main(argv=[sys.argv[0]] + rest, verbosity=2)
