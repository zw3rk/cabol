# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-169-marlowe-example-zero-coupon-bond
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml
#   fetched blob sha: b29e8fe7685a2462f1df6662189e0618210fdb68 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# zero-coupon-bond.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: zero-coupon-bond.yaml:33-83 KIND stage mirror Constr 0 [lender leg open] | Constr 1 [borrower leg open]
#   redeemer: zero-coupon-bond.yaml:33-83 KIND input mirror Constr 0 [lender deposit] | Constr 1 [borrower deposit] | Constr 2 [timeout close]
# WIRE-DATUM: Constr(tags=0|1;arity=1)|none @ zero-coupon-bond.yaml:33-83
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|2)|int|Constr(tags=8;arity=0) @ zero-coupon-bond.yaml:33-83
#   row 1: zero-coupon-bond.yaml:105-118
#   row 2: zero-coupon-bond.yaml:34-43
#   row 3: zero-coupon-bond.yaml:160-173
#   row 4: zero-coupon-bond.yaml:82-83
#   row 5: zero-coupon-bond.yaml:80-81
#   row 6: zero-coupon-bond.yaml:80-81
#   row 7: zero-coupon-bond.yaml:36-38
#   row 8: zero-coupon-bond.yaml:82
#   row 9: zero-coupon-bond.yaml:38
#   row 10: zero-coupon-bond.yaml:36-38
#   row 11: zero-coupon-bond.yaml:19-25
#   row 12: zero-coupon-bond.yaml:38
#   row 13: zero-coupon-bond.yaml:55-66
#   row 14: zero-coupon-bond.yaml:55-66
#   row 15: zero-coupon-bond.yaml:80
#   row 16: zero-coupon-bond.yaml:82
#   row 17: zero-coupon-bond.yaml:82-83
#   row 18: zero-coupon-bond.yaml:82-83
#   row 19: zero-coupon-bond.yaml:34-83
#   row 20: zero-coupon-bond.yaml:34
#   row 21: zero-coupon-bond.yaml:29-33
#   row 22: zero-coupon-bond.yaml:29-33
#!/usr/bin/env python3
"""Battery CU-169 zero-coupon-bond (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original zero-coupon-bond.yaml @ 99f432d8ef9d. The Initialize
source (yaml:33-83) is the on-chain Marlowe contract: the lender deposits
50000000 lovelace (yaml:34-43) paid on to the borrower (yaml:44-53), then
the borrower deposits add 50000000 and 3000000 (yaml:55-66) paid back to
the lender (yaml:67-79); each When closes on its timeout (yaml:80-83).
Role tokens are minted one per wallet (yaml:19-25) and retained as change
after each step (yaml:124-128). The artifact mirrors the sibling .cabol
verdict structure: stage datum x input dispatch with party, quantity,
role-token custody, funding and timing-fence checks.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. denominators count honored rows only:
acc=7/7 rej=15/15 disclosed=0 rows=22.
"""
import hashlib
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-169-marlowe-example-zero-coupon-bond"
TAG = "cu169"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([0xCC]) * 28
LEND_TOK = b"LenderRoleToken"
BORR_TOK = b"BorrowerRoleToken"
T1 = 1929587625000
T2 = 1961123625000
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu169.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"RoleCurrency": ROLE.hex()}, f)


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(bytes([0x01]) * 28),)), C.nothing()))


def wallet_address(seed):
    return C.Constr(0, (C.Constr(0, (C.b(seed),)), C.nothing()))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def out(address, val, datum=None):
    return C.Constr(0, (address, val, datum if datum is not None else C.nothing(), C.nothing()))


OWN_VAL = value(2_000_000)
OWN_IN = C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_address(), OWN_VAL)))


def wallet_in(val, idx, seed):
    return C.Constr(0, (C.tx_out_ref(WTX, idx), out(wallet_address(seed), val)))


LEND_VAL = value(52_000_000, (ROLE, ((LEND_TOK, 1),)))
BORR_VAL = value(55_000_000, (ROLE, ((BORR_TOK, 1),)))
LEND_VAL_NOTOK = value(52_000_000)
LEND_VAL_SHORT = value(40_000_000, (ROLE, ((LEND_TOK, 1),)))
BORR_VAL2 = value(55_000_000, (ROLE, ((BORR_TOK, 1),)))
SEED_L = bytes([0x11]) * 28
SEED_B = bytes([0x22]) * 28
STRANGER = bytes([0x99]) * 28


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


def ctx(inputs, datum, redeemer, validity, signers=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


DL0 = C.Constr(0, (C.i(0),))
DR0 = C.Constr(1, (C.i(0),))
DR_T2 = C.Constr(1, (C.i(T2),))
LEND = C.Constr(0, (C.b(LEND_TOK), C.i(50000000)))
REPAY = C.Constr(1, (C.b(BORR_TOK), C.i(53000000)))
CLOSE = C.Constr(2, ())
LEND_SHORT = C.Constr(0, (C.b(LEND_TOK), C.i(49000000)))
LEND_BORROWER = C.Constr(0, (C.b(BORR_TOK), C.i(50000000)))
UNKNOWN = C.Constr(8, ())
INT_R = C.i(0)
MINT = C.minting_script_info(bytes([0x05]) * 28)
LIVE = iv(0, True, T1 - 1, True)
LIVE_OPEN = iv(0, True, T1, False)
LATE1 = iv(T1, True, T1 + 1000, True)
LATE2 = iv(T2, True, T2 + 1000, True)
AFTER2 = iv(0, True, T2 + 500, True)
STRADDLE1 = iv(T1 - 100, True, T1 + 100, True)
EARLY = iv(0, True, 1000, True)
OWN = [OWN_IN]
cases = [
    ("lend leg funded in fence", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND, LIVE), DL0, LEND, "accept", "accept"),  # zero-coupon-bond.yaml:105-118 Prepare lender deposit succeeds
    ("lend leg open upper bound", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND, LIVE_OPEN), DL0, LEND, "accept", "accept"),  # zero-coupon-bond.yaml:34-43 deposit applies strictly before the timeout
    ("repay leg funded in fence", ctx(OWN + [wallet_in(BORR_VAL, 1, SEED_B)], DR0, REPAY, iv(0, True, T2 - 1, True)), DR0, REPAY, "accept", "accept"),  # zero-coupon-bond.yaml:160-173 Prepare borrower repayment succeeds
    ("close from lend stage past T1", ctx(OWN, DL0, CLOSE, LATE1), DL0, CLOSE, "accept", "accept"),  # zero-coupon-bond.yaml:82-83 timeout continuation close
    ("close from repay stage via datum minTime", ctx(OWN, DR_T2, CLOSE, AFTER2), DR_T2, CLOSE, "accept", "accept"),  # zero-coupon-bond.yaml:80-81 timeout at or below the start reads the datum mark
    ("close from repay stage past T2", ctx(OWN, DR0, CLOSE, LATE2), DR0, CLOSE, "accept", "accept"),  # zero-coupon-bond.yaml:80-81 timeout continuation close
    ("lend leg signer irrelevant", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND, LIVE, signers=(STRANGER,)), DL0, LEND, "accept", "accept"),  # zero-coupon-bond.yaml:36-38 authorization is the role token, not a key
    ("lend leg past timeout", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND, LATE1), DL0, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:82 lender When no longer open
    ("lend leg short amount field", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND_SHORT, LIVE), DL0, LEND_SHORT, "reject", "reject"),  # zero-coupon-bond.yaml:38 quantity must equal 50000000
    ("lend leg borrower party", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND_BORROWER, LIVE), DL0, LEND_BORROWER, "reject", "reject"),  # zero-coupon-bond.yaml:36-38 lender arm needs the lender party
    ("lend leg no role token", ctx(OWN + [wallet_in(LEND_VAL_NOTOK, 0, SEED_L)], DL0, LEND, LIVE), DL0, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:19-25 custody is the spent role token
    ("lend leg underfunded wallet", ctx(OWN + [wallet_in(LEND_VAL_SHORT, 0, SEED_L)], DL0, LEND, LIVE), DL0, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:38 wallet must cover 50000000
    ("lend leg at repay stage", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DR0, LEND, LIVE), DR0, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:55-66 second When matches only the borrower deposit
    ("repay leg at lend stage", ctx(OWN + [wallet_in(BORR_VAL2, 1, SEED_B)], DL0, REPAY, iv(0, True, T2 - 1, True)), DL0, REPAY, "reject", "reject"),  # zero-coupon-bond.yaml:55-66 borrower deposit belongs to the second When
    ("repay leg past timeout", ctx(OWN + [wallet_in(BORR_VAL2, 1, SEED_B)], DR0, REPAY, LATE2), DR0, REPAY, "reject", "reject"),  # zero-coupon-bond.yaml:80 borrower When no longer open
    ("lend leg straddling timeout", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], DL0, LEND, STRADDLE1), DL0, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:82 ambiguous span applies no input
    ("close straddling timeout", ctx(OWN, DL0, CLOSE, STRADDLE1), DL0, CLOSE, "reject", "reject"),  # zero-coupon-bond.yaml:82-83 ambiguous span closes nothing
    ("close before timeout", ctx(OWN, DL0, CLOSE, EARLY), DL0, CLOSE, "reject", "reject"),  # zero-coupon-bond.yaml:82-83 close only via the timeout continuation
    ("unknown input tag", ctx(OWN, DL0, UNKNOWN, LIVE), DL0, UNKNOWN, "reject", "reject"),  # zero-coupon-bond.yaml:34-83 only two deposit cases exist
    ("integer redeemer", ctx(OWN, DL0, INT_R, LIVE), DL0, INT_R, "reject", "reject"),  # zero-coupon-bond.yaml:34 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, LEND, LIVE, purpose=MINT), None, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:29-33 Initialize creates a spending script only
    ("datum-less spend on lend leg", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_L)], None, LEND, LIVE), None, LEND, "reject", "reject"),  # zero-coupon-bond.yaml:29-33 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
