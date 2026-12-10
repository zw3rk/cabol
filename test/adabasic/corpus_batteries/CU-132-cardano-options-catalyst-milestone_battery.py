# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-132-cardano-options-catalyst-milestone
#   original: geniusyield/cardano-options-catalyst-m2 @ 5becc49909e32187a59f883ccde5e55d1fd388a5 : aiken/options/validators/option.ak
#   fetched blob sha: ec6e42f2f72ecd505fd813fc9f15f5fdaa4a7d2a (origin: github; bytes fetched at the pinned commit)
#   source sha256: fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original option.ak;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; geniusyield/options/types.ak at the same commit):
#   datum: option.ak:138-150 KIND OptionDatum Constr 0 [ref, token, start, end, cancel_cutoff, deposit, payment, price, seller_key] (OptionDatum decoded at option.ak:138)
#   redeemer: option.ak:164-327 KIND OptionRedeemer Execute Constr 0 [amount] | Retrieve Constr 1 [] | CancelEarly Constr 2 []
# WIRE-DATUM: Constr(tags=0;arity=9)|none @ option.ak:138-150
# WIRE-REDEEMER: Constr(tags=0;arity=1)|Constr(tags=1|2;arity=0) @ option.ak:164-327
#   row 1: option.ak:168-264
#   row 2: option.ak:221-222
#   row 3: option.ak:211-212
#   row 4: option.ak:54-68
#   row 5: option.ak:233-235
#   row 6: option.ak:79-98
#   row 7: option.ak:239-250
#   row 8: option.ak:70-76
#   row 9: option.ak:71-76
#   row 10: option.ak:71-76
#   row 11: option.ak:174
#   row 12: option.ak:174-177
#   row 13: option.ak:56-59
#   row 14: option.ak:63-67
#   row 15: option.ak:180-181
#   row 16: option.ak:180-181
#   row 17: option.ak:184
#   row 18: option.ak:184
#   row 19: option.ak:187-194
#   row 20: option.ak:193
#   row 21: option.ak:193
#   row 22: option.ak:196-199
#   row 23: option.ak:201-212
#   row 24: option.ak:221-222
#   row 25: option.ak:250
#   row 26: option.ak:236-250
#   row 27: option.ak:243
#   row 28: option.ak:231
#   row 29: option.ak:91
#   row 30: option.ak:269-296
#   row 31: option.ak:276
#   row 32: option.ak:270-271
#   row 33: option.ak:273
#   row 34: option.ak:276
#   row 35: option.ak:279-288
#   row 36: option.ak:283-286
#   row 37: option.ak:301-326
#   row 38: option.ak:308-310
#   row 39: option.ak:302
#   row 40: option.ak:305
#   row 41: option.ak:314-315
#   row 42: option.ak:317-318
#   row 43: option.ak:309-310
#   row 44: option.ak:138
#   row 45: option.ak:330-332
#   row 46: option.ak:159-160
#!/usr/bin/env python3
"""Battery CU-132 option_spend (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original option.ak @ 5becc499, the option_spend validator
(option.ak:131-333). Execute needs exactly one output at the own address
with the NFT, the unchanged inline datum, `amount` option tokens burnt,
the time window inside [start, end] (raw finite bounds, closure unread),
the deposit taken at most `amount` (lovelace only when a side is ADA), the
payment at least price * amount and the protocol fee paid to the fee
address from a fee-config reference input unless the fee asset class is
the ADA sentinel. Retrieve burns the NFT, needs the seller signature, a
lower bound at or after `end` and an output to the seller key. CancelEarly
needs the seller signature, an upper bound at most cancel_cutoff - 1 and
the unsold deposit and the NFT burnt. Every other purpose fails.
Deployment (sidecar): NFT policy 9a*28, fee NFT 7f*28 / "fee".

denominators count honored rows only: acc=12/12 rej=34/34 disclosed=0 rows=46.
"""
import hashlib
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B

EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-132-cardano-options-catalyst-milestone"
TAG = "cu132"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

NFT_POL = bytes.fromhex("9a" * 28)
FEE_POL = bytes.fromhex("7f" * 28)
FEE_TOK = b"fee"
TOK_POL = bytes.fromhex("d1" * 28)
OPT = b"opt"
DEP_POL = bytes.fromhex("e1" * 28)
DEP = b"dep"
PAY_POL = bytes.fromhex("f1" * 28)
PAY = b"pay"
SELLER = bytes.fromhex("5e" * 28)
OTHER = bytes.fromhex("0e" * 28)
SCRIPT = bytes.fromhex("33" * 28)
REF_TX = bytes.fromhex("c1" * 32)
REF_IDX = 2
OWN_TX = bytes.fromhex("ef" * 32)
START, END, CUTOFF = 100, 1000, 500
NFT_NAME = hashlib.sha256(bytes([REF_IDX]) + REF_TX).digest()
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu132.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"NftPolicyId": NFT_POL.hex(), "FeeNftPolicy": FEE_POL.hex(),
               "FeeNftName": FEE_TOK.hex()}, _f)

SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))
FEE_ADDR = C.Constr(0, (C.pubkey_credential(bytes.fromhex("fa" * 28)), C.nothing()))
SELLER_ADDR = C.Constr(0, (C.pubkey_credential(SELLER), C.nothing()))
OTHER_ADDR = C.Constr(0, (C.pubkey_credential(OTHER), C.nothing()))
NO_DATUM = C.Constr(0, ())


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))] if lovelace is not None else []
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def mint_of(*entries):
    pairs = {}
    for pol, name, qty in entries:
        pairs.setdefault(pol, []).append((C.b(name), C.i(qty)))
    return C.Map(tuple((C.b(p), C.Map(tuple(v))) for p, v in pairs.items()))


def acls(pol, name):
    return C.Constr(0, (C.b(pol), C.b(name)))


ADA_CLASS = acls(b"", b"")


def datum(deposit=None, payment=None, num=3, den=2, seller=SELLER, start=START, end=END, cutoff=CUTOFF):
    return C.Constr(0, (
        C.Constr(0, (C.b(REF_TX), C.i(REF_IDX))),
        acls(TOK_POL, OPT), C.i(start), C.i(end), C.i(cutoff),
        acls(DEP_POL, DEP) if deposit is None else deposit,
        acls(PAY_POL, PAY) if payment is None else payment,
        C.Constr(0, (C.i(num), C.i(den))), C.b(seller)))


def interval(lo, hi):
    """lo/hi: ('neg',), ('fin', t, closed) or ('pos',)."""
    def b(x):
        if x[0] == "neg":
            return C.bound(C.Constr(C.NEG_INF_TAG, ()), True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def inline(d):
    return C.Constr(2, (d,))


def out(addr, val, dat=NO_DATUM):
    return C.Constr(0, (addr, val, dat, C.nothing()))


D0 = datum()
OWN_VAL = value(3_000_000, [(DEP_POL, DEP, 1000), (NFT_POL, NFT_NAME, 1)])
AMOUNT = 100
EXEC = C.Constr(0, (C.i(AMOUNT),))
RETRIEVE = C.Constr(1, ())
CANCEL = C.Constr(2, ())
FEE_CFG = C.Constr(0, (C.List(()), C.i(0), FEE_ADDR, C.i(10), C.i(100)))
FEE_CFG_OFF = C.Constr(0, (C.List(()), C.i(0), FEE_ADDR, C.i(0), C.i(100)))
WINDOW = interval(("fin", START, True), ("fin", END, True))


def cfg_in(cfg=FEE_CFG, dat=None, tokq=1):
    return C.Constr(0, (C.tx_out_ref(bytes.fromhex("cf" * 32), 0), out(
        OTHER_ADDR, value(2_000_000, [(FEE_POL, FEE_TOK, tokq)]), inline(cfg) if dat is None else dat)))


def dep_out(dep_left=900, pay_got=150, nft=1, dat=None, ada=3_000_000, addr=SCRIPT_ADDR):
    assets = [(DEP_POL, DEP, dep_left), (PAY_POL, PAY, pay_got)]
    if nft:
        assets.append((NFT_POL, NFT_NAME, nft))
    return out(addr, value(ada, assets), inline(D0) if dat is None else dat)


FEE_OUT = out(FEE_ADDR, value(2_000_000, [(PAY_POL, PAY, 15)]))
BURN = mint_of((TOK_POL, OPT, -AMOUNT))


def ctx(redeemer, outputs=(), validity=WINDOW, mint=None, signers=(), refs=None, dat=D0,
        own_val=OWN_VAL, use_datum=True, info=None, own_listed=True):
    own = C.Constr(0, (C.tx_out_ref(OWN_TX, 0), out(SCRIPT_ADDR, own_val, inline(dat if dat is not None else D0))))
    ins = [own] if own_listed else [C.Constr(0, (C.tx_out_ref(OWN_TX, 9), out(SCRIPT_ADDR, own_val)))]
    ti = C.tx_info(inputs=ins, reference_inputs=[cfg_in()] if refs is None else refs,
                   outputs=list(outputs), mint=mint, validity=validity, signatories=list(signers),
                   tx_id=OWN_TX)
    si = info or C.spending_script_info(OWN_TX, 0, dat if use_datum else None)
    return (C.script_context(ti, redeemer, si), dat if use_datum else None, redeemer)


GOOD = [dep_out(), FEE_OUT]
RET_OUT = [out(SELLER_ADDR, value(5_000_000))]
NFT_BURN = mint_of((NFT_POL, NFT_NAME, -1))
CANCEL_VAL = 500

cases = [
    ("execute: exact payment, exact fee, window inside [start, end]", *ctx(EXEC, GOOD, mint=BURN), "accept", "accept"),  # option.ak:168-264
    ("execute: payment and fee overpaid", *ctx(EXEC, [dep_out(pay_got=200), out(FEE_ADDR, value(2_000_000, [(PAY_POL, PAY, 40)]))], mint=BURN), "accept", "accept"),  # option.ak:221-222
    ("execute: deposit taken less than amount", *ctx(EXEC, [dep_out(dep_left=910), FEE_OUT], mint=BURN), "accept", "accept"),  # option.ak:211-212
    ("execute: window bounds exactly at start and end, closure unread", *ctx(EXEC, GOOD, mint=BURN, validity=interval(("fin", START, False), ("fin", END, False))), "accept", "accept"),  # option.ak:54-68
    ("execute: fee config with a zero numerator needs no fee", *ctx(EXEC, [dep_out()], mint=BURN, refs=[cfg_in(FEE_CFG_OFF)]), "accept", "accept"),  # option.ak:233-235
    ("execute: a foreign reference input before the fee config is skipped", *ctx(EXEC, GOOD, mint=BURN, refs=[cfg_in(tokq=0), cfg_in()]), "accept", "accept"),  # option.ak:79-98
    ("execute: fee split over two outputs to the fee address", *ctx(EXEC, [dep_out(), out(FEE_ADDR, value(2_000_000, [(PAY_POL, PAY, 7)])), out(FEE_ADDR, value(2_000_000, [(PAY_POL, PAY, 8)]))], mint=BURN), "accept", "accept"),  # option.ak:239-250
    ("execute: an extra output elsewhere does not matter", *ctx(EXEC, GOOD + [out(OTHER_ADDR, value(2_000_000))], mint=BURN), "accept", "accept"),  # option.ak:70-76
    ("execute: no deposit output", *ctx(EXEC, [FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:71-76
    ("execute: two outputs at the own address", *ctx(EXEC, [dep_out(), dep_out(), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:71-76
    ("execute: window starts before start", *ctx(EXEC, GOOD, mint=BURN, validity=interval(("fin", START - 1, True), ("fin", END, True))), "reject", "reject"),  # option.ak:174
    ("execute: window ends after end", *ctx(EXEC, GOOD, mint=BURN, validity=interval(("fin", START, True), ("fin", END + 1, True))), "reject", "reject"),  # option.ak:174-177
    ("execute: unbounded lower end", *ctx(EXEC, GOOD, mint=BURN, validity=interval(("neg",), ("fin", END, True))), "reject", "reject"),  # option.ak:56-59
    ("execute: unbounded upper end", *ctx(EXEC, GOOD, mint=BURN, validity=interval(("fin", START, True), ("pos",))), "reject", "reject"),  # option.ak:63-67
    ("execute: one token fewer burnt than amount", *ctx(EXEC, GOOD, mint=mint_of((TOK_POL, OPT, -99))), "reject", "reject"),  # option.ak:180-181
    ("execute: no option tokens burnt", *ctx(EXEC, GOOD, mint=None, signers=[]), "reject", "reject"),  # option.ak:180-181
    ("execute: NFT missing from the deposit output", *ctx(EXEC, [dep_out(nft=0), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:184
    ("execute: two NFTs in the deposit output", *ctx(EXEC, [dep_out(nft=2), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:184
    ("execute: deposit datum changed", *ctx(EXEC, [dep_out(dat=inline(datum(seller=OTHER))), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:187-194
    ("execute: deposit datum is a datum hash", *ctx(EXEC, [dep_out(dat=C.Constr(1, (C.b(bytes(32)),))), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:193
    ("execute: deposit carries no datum", *ctx(EXEC, [dep_out(dat=NO_DATUM), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:193
    ("execute: deposit taken exceeds amount", *ctx(EXEC, [dep_out(dep_left=899), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:196-199
    ("execute: lovelace taken while neither side is ADA", *ctx(EXEC, [dep_out(ada=2_000_000), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:201-212
    ("execute: payment one token short", *ctx(EXEC, [dep_out(pay_got=149), FEE_OUT], mint=BURN), "reject", "reject"),  # option.ak:221-222
    ("execute: fee not paid", *ctx(EXEC, [dep_out()], mint=BURN), "reject", "reject"),  # option.ak:250
    ("execute: fee one token short", *ctx(EXEC, [dep_out(), out(FEE_ADDR, value(2_000_000, [(PAY_POL, PAY, 14)]))], mint=BURN), "reject", "reject"),  # option.ak:236-250
    ("execute: fee paid to another address", *ctx(EXEC, [dep_out(), out(OTHER_ADDR, value(2_000_000, [(PAY_POL, PAY, 15)]))], mint=BURN), "reject", "reject"),  # option.ak:243
    ("execute: fee config reference input missing", *ctx(EXEC, GOOD, mint=BURN, refs=[]), "reject", "reject"),  # option.ak:231
    ("execute: fee config datum is not inline", *ctx(EXEC, GOOD, mint=BURN, refs=[cfg_in(dat=NO_DATUM)]), "reject", "reject"),  # option.ak:91
    ("retrieve: NFT burnt, seller signs, window after end, seller paid", *ctx(RETRIEVE, RET_OUT, mint=NFT_BURN, signers=[SELLER], validity=interval(("fin", END, True), ("pos",))), "accept", "accept"),  # option.ak:269-296
    ("retrieve: lower bound open at end, closure unread", *ctx(RETRIEVE, RET_OUT, mint=NFT_BURN, signers=[SELLER], validity=interval(("fin", END, False), ("pos",))), "accept", "accept"),  # option.ak:276
    ("retrieve: NFT not burnt", *ctx(RETRIEVE, RET_OUT, signers=[SELLER], validity=interval(("fin", END, True), ("pos",))), "reject", "reject"),  # option.ak:270-271
    ("retrieve: seller does not sign", *ctx(RETRIEVE, RET_OUT, mint=NFT_BURN, signers=[OTHER], validity=interval(("fin", END, True), ("pos",))), "reject", "reject"),  # option.ak:273
    ("retrieve: window starts before end", *ctx(RETRIEVE, RET_OUT, mint=NFT_BURN, signers=[SELLER], validity=interval(("fin", END - 1, True), ("pos",))), "reject", "reject"),  # option.ak:276
    ("retrieve: no output to the seller key", *ctx(RETRIEVE, [out(OTHER_ADDR, value(5_000_000))], mint=NFT_BURN, signers=[SELLER], validity=interval(("fin", END, True), ("pos",))), "reject", "reject"),  # option.ak:279-288
    ("retrieve: seller paid at a script credential only", *ctx(RETRIEVE, [out(C.Constr(0, (C.Constr(1, (C.b(SELLER),)), C.nothing())), value(5_000_000))], mint=NFT_BURN, signers=[SELLER], validity=interval(("fin", END, True), ("pos",))), "reject", "reject"),  # option.ak:283-286
    ("cancel early: seller signs, before cutoff, tokens and NFT burnt", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -1000), (NFT_POL, NFT_NAME, -1)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True))), "accept", "accept"),  # option.ak:301-326
    ("cancel early: ADA deposit burns lovelace above the minimum", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -5_000_000), (NFT_POL, NFT_NAME, -1)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True)), dat=datum(deposit=ADA_CLASS), own_val=value(8_000_000, [(NFT_POL, NFT_NAME, 1)])), "accept", "accept"),  # option.ak:308-310
    ("cancel early: seller does not sign", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -1000), (NFT_POL, NFT_NAME, -1)), signers=[OTHER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True))), "reject", "reject"),  # option.ak:302
    ("cancel early: upper bound at the cutoff", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -1000), (NFT_POL, NFT_NAME, -1)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF, True))), "reject", "reject"),  # option.ak:305
    ("cancel early: unsold tokens not fully burnt", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -999), (NFT_POL, NFT_NAME, -1)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True))), "reject", "reject"),  # option.ak:314-315
    ("cancel early: NFT not burnt", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -1000)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True))), "reject", "reject"),  # option.ak:317-318
    ("cancel early: ADA deposit burn ignores the minimum lovelace", *ctx(CANCEL, [], mint=mint_of((TOK_POL, OPT, -8_000_000), (NFT_POL, NFT_NAME, -1)), signers=[SELLER], validity=interval(("fin", 0, True), ("fin", CUTOFF - 1, True)), dat=datum(deposit=ADA_CLASS), own_val=value(8_000_000, [(NFT_POL, NFT_NAME, 1)])), "reject", "reject"),  # option.ak:309-310
    ("execute under a datum-less spend", *ctx(EXEC, GOOD, mint=BURN, use_datum=False), "reject", "reject"),  # option.ak:138
    ("minting purpose twin", *ctx(EXEC, GOOD, mint=BURN, info=C.minting_script_info(NFT_POL)), "reject", "reject"),  # option.ak:330-332
    ("own input missing from the inputs", *ctx(EXEC, GOOD, mint=BURN, own_listed=False), "reject", "reject"),  # option.ak:159-160
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
