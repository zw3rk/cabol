# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-181-marlowe-example
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs
#   fetched blob sha: 77f4231f9bb9541cd6769a3838cbc2c409569e70 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# StructuredProducts.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: StructuredProducts.hs:71-117 KIND instance mirror Constr 0 [await investor] | Constr 1 [await provider] | Constr 2 [await exercise] | Constr 3 [await underlying]
#   redeemer: StructuredProducts.hs:94-117 KIND input mirror Constr 0 [investor deposit] | Constr 1 [face deposit] | Constr 2 [exercise] | Constr 3 [underlying deposit] | Constr 4 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3;arity=8)|none @ StructuredProducts.hs:71-117
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4;arity=0|1|2)|int|Constr(tags=8;arity=0) @ StructuredProducts.hs:94-117
#   row 1: StructuredProducts.hs:94-105
#   row 2: StructuredProducts.hs:98-105
#   row 3: StructuredProducts.hs:107-117
#   row 4: StructuredProducts.hs:107-117
#   row 5: StructuredProducts.hs:94-117
#   row 6: StructuredProducts.hs:94-117
#   row 7: StructuredProducts.hs:94-117
#   row 8: StructuredProducts.hs:94-117
#   row 9: StructuredProducts.hs:71-93
#   row 10: StructuredProducts.hs:101
#   row 11: StructuredProducts.hs:100
#   row 12: StructuredProducts.hs:111-112
#   row 13: StructuredProducts.hs:18-19
#   row 14: StructuredProducts.hs:102
#   row 15: StructuredProducts.hs:109-117
#   row 16: StructuredProducts.hs:111
#   row 17: StructuredProducts.hs:114
#   row 18: StructuredProducts.hs:116-117
#   row 19: StructuredProducts.hs:94-117
#   row 20: StructuredProducts.hs:94-117
#   row 21: StructuredProducts.hs:94-117
#   row 22: StructuredProducts.hs:94
#   row 23: StructuredProducts.hs:71-93
#   row 24: StructuredProducts.hs:94-95
#!/usr/bin/env python3
"""Battery CU-181-marlowe-example (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original StructuredProducts.hs @ 99f432d8ef9d.
The rendered subject is the primary export reverseConvertible
(StructuredProducts.hs:94-117), a coupon-paying investment with
payout at maturity (StructuredProducts.hs:13-14): a zero-coupon
bond leg `both` a short European put leg (StructuredProducts.hs:95).
All ten combinator parameters (StructuredProducts.hs:71-93) are
instance data and ride the datum; the two literal roles are
BondProvider (StructuredProducts.hs:100) and OptionCounterparty
(StructuredProducts.hs:111); the face value equals the strike
(StructuredProducts.hs:18-19); the two payoff scenarios are
idle (StructuredProducts.hs:24-46) and exercised
(StructuredProducts.hs:49-70); the barrier variant is the dropped
sibling subject (StructuredProducts.hs:119-175). The artifact
renders the tree order as a stage machine with the instance in the
datum, mirroring the sibling .cabol verdict structure.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=8/8 rej=16/16 disclosed=0 rows=24.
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
UNIT = "CU-181-marlowe-example"
TAG = "cu181"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([216]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu181.params.json")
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
INVESTOR = bytes([0x21]) * 28
BONDPROV = b"BondProvider"
OPT = b"OptionCounterparty"
PRICE = 1000000
FACE = 1100000
UNITS = 50000
FIXING = 1000
MATURITY = 2000
SETTLE = 3000
INV_VAL = value(2_000_000)
PROV_VAL = value(1_200_000, (ROLE, ((BONDPROV, 1),)))
COUNT_VAL = value(60_000, (ROLE, ((OPT, 1),)))
PROV_VAL_NOTOK = value(1_200_000)
PROV_VAL_SHORT = value(900_000, (ROLE, ((BONDPROV, 1),)))
def stage(tag, mark):
    return C.Constr(tag, (C.i(mark), C.b(INVESTOR), C.i(PRICE), C.i(FACE), C.i(UNITS), C.i(FIXING), C.i(MATURITY), C.i(SETTLE)))
S0 = stage(0, 0)
S1 = stage(1, 0)
S2 = stage(2, 0)
S3 = stage(3, 0)
S3_MARK = stage(3, SETTLE)
INVDEP = C.Constr(0, (C.b(INVESTOR), C.i(PRICE)))
FACEDEP = C.Constr(1, (C.b(BONDPROV), C.i(FACE)))
EXER = C.Constr(2, (C.b(OPT),))
UNDDEP = C.Constr(3, (C.b(OPT), C.i(UNITS)))
INVDEP_SHORT = C.Constr(0, (C.b(INVESTOR), C.i(PRICE - 1)))
FACEDEP_SELLER = C.Constr(1, (C.b(OPT), C.i(FACE)))
EXER_SELLER = C.Constr(2, (C.b(BONDPROV),))
UNDDEP_SHORT = C.Constr(3, (C.b(OPT), C.i(UNITS - 1)))
CLS = C.Constr(4, ())
cases = [
    ("investor deposit funded in fixing fence", ctx(OWN + [wallet_in(INV_VAL, 0, SEED_A)], S0, INVDEP, iv(0, True, FIXING - 1, True)), S0, INVDEP, "accept", "accept"),  # StructuredProducts.hs:94-105 investor deposits the issue price in the fixing fence
    ("provider face deposit funded in maturity fence", ctx(OWN + [wallet_in(PROV_VAL, 1, SEED_B)], S1, FACEDEP, iv(0, True, MATURITY - 1, True)), S1, FACEDEP, "accept", "accept"),  # StructuredProducts.hs:98-105 provider deposits the face at maturity
    ("exercise reported at maturity inside settlement", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S2, EXER, iv(MATURITY, True, SETTLE - 1, True)), S2, EXER, "accept", "accept"),  # StructuredProducts.hs:107-117 counterparty reports exercise at or after maturity
    ("underlying deposit funded in settlement fence", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S3, UNDDEP, iv(MATURITY, True, SETTLE - 1, True)), S3, UNDDEP, "accept", "accept"),  # StructuredProducts.hs:107-117 counterparty deposits ratio-band underlying
    ("close from investor stage past fixing", ctx(OWN, S0, CLS, iv(FIXING, True, FIXING + 100, True)), S0, CLS, "accept", "accept"),  # StructuredProducts.hs:94-117 issue leg closes past its fence
    ("close from provider stage past maturity", ctx(OWN, S1, CLS, iv(MATURITY, True, MATURITY + 100, True)), S1, CLS, "accept", "accept"),  # StructuredProducts.hs:94-117 face leg closes past its fence
    ("close from exercise stage past settlement", ctx(OWN, S2, CLS, iv(SETTLE, True, SETTLE + 100, True)), S2, CLS, "accept", "accept"),  # StructuredProducts.hs:94-117 exercise leg closes past settlement
    ("close from underlying stage via datum minTime", ctx(OWN, S3_MARK, CLS, iv(0, True, SETTLE + 50, True)), S3_MARK, CLS, "accept", "accept"),  # StructuredProducts.hs:94-117 settlement timeout reads the datum mark
    ("investor deposit short amount", ctx(OWN + [wallet_in(INV_VAL, 0, SEED_A)], S0, INVDEP_SHORT, iv(0, True, FIXING - 1, True)), S0, INVDEP_SHORT, "reject", "reject"),  # StructuredProducts.hs:71-93 quantity must equal the datum issue price
    ("investor deposit past fixing", ctx(OWN + [wallet_in(INV_VAL, 0, SEED_A)], S0, INVDEP, iv(FIXING, True, FIXING + 100, True)), S0, INVDEP, "reject", "reject"),  # StructuredProducts.hs:101 issue leg stands only inside fixing
    ("face deposit wrong party", ctx(OWN + [wallet_in(PROV_VAL, 1, SEED_B)], S1, FACEDEP_SELLER, iv(0, True, MATURITY - 1, True)), S1, FACEDEP_SELLER, "reject", "reject"),  # StructuredProducts.hs:100 BondProvider posts the face value
    ("face deposit no role token", ctx(OWN + [wallet_in(PROV_VAL_NOTOK, 1, SEED_B)], S1, FACEDEP, iv(0, True, MATURITY - 1, True)), S1, FACEDEP, "reject", "reject"),  # StructuredProducts.hs:111-112 role legs spend their role tokens
    ("face deposit underfunded", ctx(OWN + [wallet_in(PROV_VAL_SHORT, 1, SEED_B)], S1, FACEDEP, iv(0, True, MATURITY - 1, True)), S1, FACEDEP, "reject", "reject"),  # StructuredProducts.hs:18-19 wallet must cover the face equal to the strike
    ("face deposit past maturity", ctx(OWN + [wallet_in(PROV_VAL, 1, SEED_B)], S1, FACEDEP, iv(MATURITY, True, MATURITY + 100, True)), S1, FACEDEP, "reject", "reject"),  # StructuredProducts.hs:102 face leg stands only inside maturity
    ("exercise before maturity", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S2, EXER, iv(MATURITY - 100, True, MATURITY - 1, True)), S2, EXER, "reject", "reject"),  # StructuredProducts.hs:109-117 European exercise opens at maturity
    ("exercise wrong owner", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S2, EXER_SELLER, iv(MATURITY, True, SETTLE - 1, True)), S2, EXER_SELLER, "reject", "reject"),  # StructuredProducts.hs:111 OptionCounterparty reports the exercise
    ("underlying deposit short amount", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S3, UNDDEP_SHORT, iv(MATURITY, True, SETTLE - 1, True)), S3, UNDDEP_SHORT, "reject", "reject"),  # StructuredProducts.hs:114 quantity must equal the datum ratio
    ("underlying deposit past settlement", ctx(OWN + [wallet_in(COUNT_VAL, 2, SEED_C)], S3, UNDDEP, iv(SETTLE, True, SETTLE + 100, True)), S3, UNDDEP, "reject", "reject"),  # StructuredProducts.hs:116-117 underlying leg stands only inside settlement
    ("close before fixing", ctx(OWN, S0, CLS, iv(0, True, 10, True)), S0, CLS, "reject", "reject"),  # StructuredProducts.hs:94-117 close only via the timeout continuation
    ("close straddling settlement", ctx(OWN, S2, CLS, iv(SETTLE - 10, True, SETTLE + 10, True)), S2, CLS, "reject", "reject"),  # StructuredProducts.hs:94-117 ambiguous span closes nothing
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, FIXING - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # StructuredProducts.hs:94-117 only the four tree-order inputs exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, FIXING - 1, True)), S0, INT_R, "reject", "reject"),  # StructuredProducts.hs:94 the composition dispatches on inputs, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, FIXING - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # StructuredProducts.hs:71-93 the library renders to a spending validator
    ("datum-less spend on invest leg", ctx(OWN + [wallet_in(INV_VAL, 0, SEED_A)], None, INVDEP, iv(0, True, FIXING - 1, True)), None, INVDEP, "reject", "reject"),  # StructuredProducts.hs:94-95 the script input carries the instance state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
