# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-183-marlowe-example-zero-coupon-bond-variant
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml
#   fetched blob sha: 39ef502950f8e610de90a25213a4990c88c2c93c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# zero-coupon-bond-delayed-timeout.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: zero-coupon-bond-delayed-timeout.yaml:35-86 KIND stage mirror Constr 0 [lender leg open] | Constr 1 [borrower leg open], each carrying the resolved relative:240 deadline
#   redeemer: zero-coupon-bond-delayed-timeout.yaml:35-86 KIND input mirror Constr 0 [lender deposit] | Constr 1 [borrower deposit] | Constr 2 [timeout close]
# WIRE-DATUM: Constr(tags=0|1;arity=2)|none @ zero-coupon-bond-delayed-timeout.yaml:35-86
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|2)|int|Constr(tags=8;arity=0) @ zero-coupon-bond-delayed-timeout.yaml:35-86
#   row 1: zero-coupon-bond-delayed-timeout.yaml:107-122
#   row 2: zero-coupon-bond-delayed-timeout.yaml:58-63
#   row 3: zero-coupon-bond-delayed-timeout.yaml:82-86
#   row 4: zero-coupon-bond-delayed-timeout.yaml:177-186
#   row 5: zero-coupon-bond-delayed-timeout.yaml:82-86
#   row 6: zero-coupon-bond-delayed-timeout.yaml:82-84
#   row 7: zero-coupon-bond-delayed-timeout.yaml:40
#   row 8: zero-coupon-bond-delayed-timeout.yaml:37-39
#   row 9: zero-coupon-bond-delayed-timeout.yaml:21-25
#   row 10: zero-coupon-bond-delayed-timeout.yaml:40
#   row 11: zero-coupon-bond-delayed-timeout.yaml:58-63
#   row 12: zero-coupon-bond-delayed-timeout.yaml:162-170
#   row 13: zero-coupon-bond-delayed-timeout.yaml:82-86
#   row 14: zero-coupon-bond-delayed-timeout.yaml:35-86
#   row 15: zero-coupon-bond-delayed-timeout.yaml:35
#   row 16: zero-coupon-bond-delayed-timeout.yaml:32-35
#   row 17: zero-coupon-bond-delayed-timeout.yaml:32-35
#!/usr/bin/env python3
"""Battery CU-183-marlowe-example-zero-coupon-bond-variant (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original zero-coupon-bond-delayed-timeout.yaml @
99f432d8ef9d. The Initialize source (yaml:35-86) is the on-chain
Marlowe zero-coupon bond with both When timeouts relative: 240
(yaml:82-86), resolved by the driver into absolute deadlines at
initialization; the scenario exercises the timeout path, with a
pre-fence close failing (yaml:162-170 ShouldFail) and the post
Sleep 240 close succeeding (yaml:177-186). The scenario plays the
lender deposit (yaml:107-122). The model deadline D equals the
resolved absolute fence; rows feed D0 with D = D0 + 240000. The
artifact mirrors the sibling .cabol verdict structure: stage datum
(with resolved deadline) x input dispatch with party, quantity,
role-token custody, funding and timing-fence checks.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=4/4 rej=13/13 disclosed=0 rows=17.
"""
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
UNIT = "CU-183-marlowe-example-zero-coupon-bond-variant"
TAG = "cu183"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([227]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu183.params.json")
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
OWN = [OWN_IN]
SEED_A = bytes([0x11]) * 28
SEED_B = bytes([0x22]) * 28
SEED_C = bytes([0x33]) * 28
SEED_D = bytes([0x44]) * 28
STRANGER = bytes([0x99]) * 28


def wallet_in(val, idx, seed):
    return C.Constr(0, (C.tx_out_ref(WTX, idx), out(wallet_address(seed), val)))


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


def ctx(inputs, datum, redeemer, validity, signers=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([0x05]) * 28)
UNKNOWN8 = C.Constr(8, ())
UNKNOWN9 = C.Constr(9, ())
INT_R = C.i(0)
D0 = 1700000000000
D = D0 + 240000
LEND_TOK = b"LenderRoleToken"
BORR_TOK = b"BorrowerRoleToken"
LEND_VAL = value(52_000_000, (ROLE, ((LEND_TOK, 1),)))
BORR_VAL = value(55_000_000, (ROLE, ((BORR_TOK, 1),)))
LEND_VAL_NOTOK = value(52_000_000)
LEND_VAL_SHORT = value(40_000_000, (ROLE, ((LEND_TOK, 1),)))
S0 = C.Constr(0, (C.i(0), C.i(D)))
S1 = C.Constr(1, (C.i(0), C.i(D)))
S1_MARK = C.Constr(1, (C.i(D), C.i(D)))
LEND = C.Constr(0, (C.b(LEND_TOK), C.i(50000000)))
REPAY = C.Constr(1, (C.b(BORR_TOK), C.i(53000000)))
LEND_SHORT = C.Constr(0, (C.b(LEND_TOK), C.i(49000000)))
LEND_BORROWER = C.Constr(0, (C.b(BORR_TOK), C.i(50000000)))
CLS = C.Constr(2, ())
cases = [
    ("lender deposit funded in fence", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], S0, LEND, iv(D0, True, D - 1, True)), S0, LEND, "accept", "accept"),  # zero-coupon-bond-delayed-timeout.yaml:107-122 Prepare lender deposit succeeds
    ("borrower deposit funded in fence", ctx(OWN + [wallet_in(BORR_VAL, 1, SEED_B)], S1, REPAY, iv(D0, True, D - 1, True)), S1, REPAY, "accept", "accept"),  # zero-coupon-bond-delayed-timeout.yaml:58-63 borrower arm matches the 53 ADA deposit
    ("close from lend stage past fence", ctx(OWN, S0, CLS, iv(D, True, D + 1000, True)), S0, CLS, "accept", "accept"),  # zero-coupon-bond-delayed-timeout.yaml:82-86 timeout continuation close
    ("close from repay stage past Sleep", ctx(OWN, S1, CLS, iv(D, True, D + 1000, True)), S1, CLS, "accept", "accept"),  # zero-coupon-bond-delayed-timeout.yaml:177-186 post-fence close succeeds
    ("lender deposit past fence", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], S0, LEND, iv(D, True, D + 1000, True)), S0, LEND, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:82-86 lender When no longer open
    ("borrower deposit past fence", ctx(OWN + [wallet_in(BORR_VAL, 1, SEED_B)], S1, REPAY, iv(D, True, D + 1000, True)), S1, REPAY, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:82-84 borrower When no longer open
    ("lender deposit short amount", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], S0, LEND_SHORT, iv(D0, True, D - 1, True)), S0, LEND_SHORT, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:40 quantity must equal 50000000
    ("lender deposit borrower party", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], S0, LEND_BORROWER, iv(D0, True, D - 1, True)), S0, LEND_BORROWER, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:37-39 lender arm needs the lender party
    ("lender deposit no role token", ctx(OWN + [wallet_in(LEND_VAL_NOTOK, 0, SEED_A)], S0, LEND, iv(D0, True, D - 1, True)), S0, LEND, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:21-25 custody is the spent role token
    ("lender deposit underfunded", ctx(OWN + [wallet_in(LEND_VAL_SHORT, 0, SEED_A)], S0, LEND, iv(D0, True, D - 1, True)), S0, LEND, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:40 wallet must cover 50000000
    ("lender deposit at repay stage", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], S1, LEND, iv(D0, True, D - 1, True)), S1, LEND, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:58-63 second When matches only the borrower deposit
    ("close before fence fails", ctx(OWN, S1, CLS, iv(D - 1000, True, D - 1, True)), S1, CLS, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:162-170 ShouldFail pre-fence close
    ("close straddling fence", ctx(OWN, S0, CLS, iv(D - 100, True, D + 100, True)), S0, CLS, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:82-86 ambiguous span closes nothing
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(D0, True, D - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:35-86 only two deposit cases exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(D0, True, D - 1, True)), S0, INT_R, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:35 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(D0, True, D - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:32-35 Initialize creates a spending script
    ("datum-less spend on lend leg", ctx(OWN + [wallet_in(LEND_VAL, 0, SEED_A)], None, LEND, iv(D0, True, D - 1, True)), None, LEND, "reject", "reject"),  # zero-coupon-bond-delayed-timeout.yaml:32-35 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
