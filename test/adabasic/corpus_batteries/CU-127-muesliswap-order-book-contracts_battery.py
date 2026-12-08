# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-127-muesliswap-order-book-contracts
#   original: MuesliSwapTeam/muesliswap-cardano-contracts @ bdd5b2f344697b3d866d12918e1a03c9009bc3e9 : order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs
#   fetched blob sha: 65167e2bc03af6337d05ff6e61fd7840b9fc7441 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# OrderValidator.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: OrderValidator.hs:72-77 KIND Constr 0 [Order] (OrderDatum { odOrder }), Order = OrderValidator.hs:48-54 KIND Constr 0 [oCreator: B, oBuyCurrency: B, oBuyToken: B, oBuyAmount: I]
#   redeemer: OrderValidator.hs:67-70 KIND OrderAction = CancelOrder = Constr 0 [] | FullMatch = Constr 1 []
# WIRE-DATUM: Constr(tags=0|1;arity=1|4)|int|none @ OrderValidator.hs:72-77
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|int @ OrderValidator.hs:67-70
#   row 1: OrderValidator.hs:87-88,148-149
#   row 2: OrderValidator.hs:149
#   row 3: OrderValidator.hs:148-149
#   row 4: OrderValidator.hs:52,148-149
#   row 5: OrderValidator.hs:87-88
#   row 6: OrderValidator.hs:49
#   row 7: OrderValidator.hs:88,149
#   row 8: OrderValidator.hs:88,149
#   row 9: OrderValidator.hs:149
#   row 10: OrderValidator.hs:149
#   row 11: OrderValidator.hs:72-76
#   row 12: OrderValidator.hs:72-77
#   row 13: OrderValidator.hs:72-77
#   row 14: OrderValidator.hs:48-53
#   row 15: OrderValidator.hs:49,64
#   row 16: OrderValidator.hs:52,64
#   row 17: OrderValidator.hs:50,64
#   row 18: OrderValidator.hs:67-70
#   row 19: OrderValidator.hs:67-70
#   row 20: OrderValidator.hs:89-91,141-156
#   row 21: OrderValidator.hs:89-91
#   row 22: OrderValidator.hs:131-136,153
#   row 23: OrderValidator.hs:139,143-144
#   row 24: OrderValidator.hs:113-118,143-144
#   row 25: OrderValidator.hs:117
#   row 26: OrderValidator.hs:113-118
#   row 27: OrderValidator.hs:145-146
#   row 28: OrderValidator.hs:129
#   row 29: OrderValidator.hs:127-128
#   row 30: OrderValidator.hs:129
#   row 31: OrderValidator.hs:129
#   row 32: OrderValidator.hs:101-102,139
#   row 33: OrderValidator.hs:101-102,144
#   row 34: OrderValidator.hs:127-128,145-146
#   row 35: OrderValidator.hs:127-128
#   row 36: OrderValidator.hs:104-106,127-128
#   row 37: OrderValidator.hs:143-144
#   row 38: OrderValidator.hs:144
#   row 39: OrderValidator.hs:143-144
#   row 40: OrderValidator.hs:144
#   row 41: OrderValidator.hs:113-118,143
#   row 42: OrderValidator.hs:102
#   row 43: OrderValidator.hs:102
#   row 44: OrderValidator.hs:117
#   row 45: OrderValidator.hs:108-118
#   row 46: OrderValidator.hs:111,117
#   row 47: OrderValidator.hs:109-111
#   row 48: OrderValidator.hs:151-156
#   row 49: OrderValidator.hs:155-156
#   row 50: OrderValidator.hs:145-146
#   row 51: OrderValidator.hs:145-146
#   row 52: OrderValidator.hs:145-146
#   row 53: OrderValidator.hs:145-146
#   row 54: OrderValidator.hs:105-106,121-122
#   row 55: OrderValidator.hs:105,121
#   row 56: OrderValidator.hs:127-128,145-146
#   row 57: OrderValidator.hs:143
#   row 58: OrderValidator.hs:101-102,144
#   row 59: OrderValidator.hs:145-146
#   row 60: OrderValidator.hs:144
#   row 61: OrderValidator.hs:72-76
#   row 62: OrderValidator.hs:72-77
#   row 63: OrderValidator.hs:52,64
#   row 64: OrderValidator.hs:67-70
#   row 65: OrderValidator.hs:127-128,151-156
#   row 66: OrderValidator.hs:85-86,72-76
#   row 67: OrderValidator.hs:85-86,72-76
#   row 68: OrderValidator.hs:105,121
#!/usr/bin/env python3
"""Battery CU-127 MuesliSwap order-book validator (Wave 3d-3 open-world re-expression, FAITHFUL).

Oracle: pinned original OrderValidator.hs @ bdd5b2f3, mkOrderValidator
(OrderValidator.hs:84-156), a Plutus V1 script. The datum is OrderDatum
= Constr 0 [Order], Order = Constr 0 [creator, buyCurrency, buyToken,
buyAmount] with strict fields (:48-54, :72-77); the redeemer is
CancelOrder = Constr 0 | FullMatch = Constr 1 (:67-70). CancelOrder is
txSignedBy the datum's creator (:87-88, :148-149). FullMatch is
correctFull && twoParties (:89-91): the creator's outputs (every output
must carry a key address, else traceError, :108-118) hold the ordered
amount plus 1.5 ADA (:143-144); the own-script inputs hold the ordered
amount plus the spent input's value plus 1.5 ADA, asset by asset (Value
geq, :145-146); exactly two inputs are own-script inputs, i.e. carry a
datum hash and sit at the spent input's whole address (:124-129,
:151-156).

The source is a V1 script and was not executed on this wire. Every row
verdict is derived from the cited source lines (a source-derived oracle),
fed through V3-shaped contexts. The V1 "has a datum hash" test (:127-129)
is Just only for an output that carries a datum HASH, so an own-script
input counts only with an OutputDatumHash; a V3 input with an inline datum
or no datum has no datum hash and is not counted (:127-128). A datum-less
spend cannot decode the strict OrderDatum argument (:85-86) and a
non-Spending purpose makes findOwnInput Nothing (:105, :121), which the
FullMatch case has no branch for. Rows NOT fed (the pinned source does not
fix their verdict): extra constructor fields on the redeemer, the Order or
the OrderDatum (the generated unstable IsData decoders' tolerance depends on
the plutus-tx release, not pinned here). Dual-verdict rows: each row carries the ORIGINAL's verdict
(derived from the cited lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
"""
import json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-127-muesliswap-order-book-contracts"
TAG = "cu127"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

CREATOR = bytes.fromhex("c1" * 28)
OTHER = bytes.fromhex("e5" * 28)
BUYER = bytes.fromhex("b7" * 28)
SELLER = bytes.fromhex("5e" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
OTHER_SCRIPT = bytes.fromhex("5d" * 28)
STAKE = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("aa" * 32)
TX2 = bytes.fromhex("ab" * 32)
TX3 = bytes.fromhex("ac" * 32)
CUR = bytes.fromhex("77" * 28)
TOK = b"MUESLI"
OCUR = bytes.fromhex("66" * 28)
OTOK = b"OFFER"
FLOOR = 1_500_000

CANCEL = C.Constr(0, ())
FULL = C.Constr(1, ())
BADR = C.Constr(2, ())


def order(creator=CREATOR, cur=CUR, tok=TOK, amt=100):
    return C.Constr(0, (C.b(creator), C.b(cur), C.b(tok), C.i(amt)))


def datum(o=None):
    return C.Constr(0, (o if o is not None else order(),))


D = datum()


def value(lov, *assets):
    """Value Map: lovelace first, then (policy, name, qty) sorted by policy."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for pol, name, q in sorted(assets):
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


def addr_key(pkh, stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE),)),))) if stake else C.nothing()
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def addr_script(h, stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE),)),))) if stake else C.nothing()
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


SADDR = addr_script(SCRIPT)
NOD = C.Constr(0, ())
HASHD = C.Constr(1, (C.b(bytes([0xEE]) * 32),))


def txout(addr, val, dat=NOD):
    return C.Constr(0, (addr, val, dat, C.nothing()))


def txin(txid, idx, addr, val, dat=HASHD):
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout(addr, val, dat)))


# own order input: the spent ref; it offers 10 OFFER and holds 2 ADA
OWN = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10)))
# the counterparty order: pays the 100 MUESLI the own order buys
CTR = txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100)))
# creator payout: ordered amount plus the floor
PAY = txout(addr_key(CREATOR), value(FLOOR, (CUR, TOK, 100)))


def sctx(inputs, outputs, signers=(), redeemer=FULL, dat=D):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     signatories=list(signers), tx_id=bytes.fromhex("dd" * 32))
    si = C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


def cctx(signers, dat=D, redeemer=CANCEL, inputs=None):
    return sctx(inputs if inputs is not None else [OWN], [], signers, redeemer, dat)

def mctx(inputs, outputs, signers=(), dat=D):
    return sctx(inputs, outputs, signers, FULL, dat)

RED_PURPOSE = None

OWN_ND = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10)), dat=NOD)
CTR2 = txin(TX3, 2, SADDR, value(2_000_000, (OCUR, OTOK, 10)))
CTR_X = txin(TX3, 2, SADDR, value(2_000_000))
BUYER_OUT = txout(addr_key(BUYER), value(2_000_000, (OCUR, OTOK, 10)))
ADA_ORD = order(cur=b"", tok=b"", amt=5_000_000)
ADA_D = datum(ADA_ORD)
OWN_ADA = OWN
CTR_ADA = txin(TX2, 1, SADDR, value(6_500_000))
PAY_ADA = txout(addr_key(CREATOR), value(6_500_000))

def pair(inputs=(OWN, CTR), outs=(PAY, BUYER_OUT), signers=(), dat=D):
    return mctx(list(inputs), list(outs), signers, dat)

cases = [
    # ---- CancelOrder: the creator signs (OrderValidator.hs:87-88, 148-149)
    ("cancel creator signs", cctx([CREATOR]), D, CANCEL, "accept", "accept"),  # OrderValidator.hs:87-88,148-149 txSignedBy creator
    ("cancel creator among other signers", cctx([OTHER, CREATOR, BUYER]), D, CANCEL, "accept", "accept"),  # OrderValidator.hs:149 txSignedBy is list membership
    ("cancel creator signs, ADA-priced order", cctx([CREATOR], ADA_D), ADA_D, CANCEL, "accept", "accept"),  # OrderValidator.hs:148-149 cancel reads only the creator
    ("cancel creator signs, zero-amount order", cctx([CREATOR], datum(order(amt=0))), datum(order(amt=0)), CANCEL, "accept", "accept"),  # OrderValidator.hs:52,148-149 amount is not read by cancel
    ("cancel creator signs, no own input in the tx", cctx([CREATOR], inputs=[CTR]), D, CANCEL, "accept", "accept"),  # OrderValidator.hs:87-88 cancel does not look at inputs
    ("cancel creator signs, short creator bytes", cctx([b"alice"], datum(order(creator=b"alice"))), datum(order(creator=b"alice")), CANCEL, "accept", "accept"),  # OrderValidator.hs:49 PubKeyHash is plain bytes, no width
    ("cancel other party signs", cctx([OTHER]), D, CANCEL, "reject", "reject"),  # OrderValidator.hs:88,149 signature must be the creator's
    ("cancel unsigned", cctx([]), D, CANCEL, "reject", "reject"),  # OrderValidator.hs:88,149 no signatory
    ("cancel buyer and seller sign, not creator", cctx([BUYER, SELLER], D), D, CANCEL, "reject", "reject"),  # OrderValidator.hs:149 creator must be among signers
    ("cancel creator is a prefix of the signer", cctx([CREATOR + b"\x00"]), D, CANCEL, "reject", "reject"),  # OrderValidator.hs:149 bytes equality, not prefix
    # ---- datum decode (OrderDatum nests Order, strict fields)
    ("cancel flat datum Constr 0 [B,B,B,I] creator signs", cctx([CREATOR], order()), order(), CANCEL, "reject", "reject"),  # OrderValidator.hs:72-76 datum is Constr 0 [Order]; the flat order is not an Order
    ("cancel datum tag 1 nested order creator signs", cctx([CREATOR], C.Constr(1, (order(),))), C.Constr(1, (order(),)), CANCEL, "reject", "reject"),  # OrderValidator.hs:72-77 only constructor 0
    ("cancel datum is an integer creator signs", cctx([CREATOR], C.i(7)), C.i(7), CANCEL, "reject", "reject"),  # OrderValidator.hs:72-77 datum must be a Constr
    ("cancel order too short (3 fields) creator signs", cctx([CREATOR], C.Constr(0, (C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK))),))), C.Constr(0, (C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK))),)), CANCEL, "reject", "reject"),  # OrderValidator.hs:48-53 four fields needed
    ("cancel creator is an integer", cctx([CREATOR], datum(C.Constr(0, (C.i(5), C.b(CUR), C.b(TOK), C.i(100))))), datum(C.Constr(0, (C.i(5), C.b(CUR), C.b(TOK), C.i(100)))), CANCEL, "reject", "reject"),  # OrderValidator.hs:49,64 strict PubKeyHash field decodes bytes
    ("cancel buyAmount is bytes, creator signs", cctx([CREATOR], datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b"x"))))), datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b"x")))), CANCEL, "reject", "reject"),  # OrderValidator.hs:52,64 strict Integer field decodes an integer
    ("cancel buyCurrency is an integer, creator signs", cctx([CREATOR], datum(C.Constr(0, (C.b(CREATOR), C.i(1), C.b(TOK), C.i(100))))), datum(C.Constr(0, (C.b(CREATOR), C.i(1), C.b(TOK), C.i(100)))), CANCEL, "reject", "reject"),  # OrderValidator.hs:50,64 strict CurrencySymbol field decodes bytes
    # ---- redeemer decode (OrderAction = CancelOrder | FullMatch)
    ("redeemer Constr 2 creator signs", cctx([CREATOR], D, BADR), D, BADR, "reject", "reject"),  # OrderValidator.hs:67-70 only constructors 0 and 1
    ("redeemer integer creator signs", cctx([CREATOR], D, C.i(0)), D, C.i(0), "reject", "reject"),  # OrderValidator.hs:67-70 redeemer must be a Constr
    # ---- FullMatch accepts (correctFull + twoParties, :89-91)
    ("match canonical pair", pair(), D, FULL, "accept", "accept"),  # OrderValidator.hs:89-91,141-156 every leg holds
    ("match no signature needed", pair(signers=[OTHER]), D, FULL, "accept", "accept"),  # OrderValidator.hs:89-91 FullMatch checks no signature
    ("match counterparty input listed first", pair(inputs=(CTR, OWN)), D, FULL, "accept", "accept"),  # OrderValidator.hs:131-136,153 input order is irrelevant
    ("match creator paid more than ordered", pair(outs=(txout(addr_key(CREATOR), value(3_000_000, (CUR, TOK, 150))), BUYER_OUT)), D, FULL, "accept", "accept"),  # OrderValidator.hs:139,143-144 geq, not equality
    ("match creator payout split over two outputs", pair(outs=(txout(addr_key(CREATOR), value(1_000_000, (CUR, TOK, 60))), txout(addr_key(CREATOR), value(500_000, (CUR, TOK, 40))), BUYER_OUT)), D, FULL, "accept", "accept"),  # OrderValidator.hs:113-118,143-144 getsValue sums every creator output
    ("match creator output with a staking part", pair(outs=(txout(addr_key(CREATOR, stake=True), value(FLOOR, (CUR, TOK, 100))), BUYER_OUT)), D, FULL, "accept", "accept"),  # OrderValidator.hs:117 toPubKeyHash ignores the staking credential
    ("match extra output to another key", pair(outs=(PAY, BUYER_OUT, txout(addr_key(OTHER), value(1_000_000)))), D, FULL, "accept", "accept"),  # OrderValidator.hs:113-118 other key outputs are skipped
    ("match exact floors (counterparty lovelace 1.5 ADA)", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(FLOOR, (CUR, TOK, 100))))), D, FULL, "accept", "accept"),  # OrderValidator.hs:145-146 inputs cover exactly ordered + own + 1.5 ADA
    ("match third input at another script address", pair(inputs=(OWN, CTR, txin(TX3, 2, addr_script(OTHER_SCRIPT), value(2_000_000)))), D, FULL, "accept", "accept"),  # OrderValidator.hs:129 only the own script address counts
    ("match third input at the order address without datum", pair(inputs=(OWN, CTR, txin(TX3, 2, SADDR, value(9_000_000), dat=NOD))), D, FULL, "accept", "accept"),  # OrderValidator.hs:127-128 no datum hash: not an own-script input
    ("match third input at the order credential with another staking part", pair(inputs=(OWN, CTR, txin(TX3, 2, addr_script(SCRIPT, stake=True), value(2_000_000)))), D, FULL, "accept", "accept"),  # OrderValidator.hs:129 whole address equality
    ("match third input at a key address", pair(inputs=(OWN, CTR, txin(TX3, 2, addr_key(OTHER), value(2_000_000)))), D, FULL, "accept", "accept"),  # OrderValidator.hs:129 only the own script address counts
    ("match zero-amount order, creator gets the floor", pair(outs=(txout(addr_key(CREATOR), value(FLOOR)),), dat=datum(order(amt=0))), datum(order(amt=0)), FULL, "accept", "accept"),  # OrderValidator.hs:101-102,139 singleton 0 is covered by anything
    ("match ADA-priced order", pair(inputs=(OWN, CTR_ADA), outs=(PAY_ADA, BUYER_OUT), dat=ADA_D), ADA_D, FULL, "accept", "accept"),  # OrderValidator.hs:101-102,144 ADA ordered value sums with the floor
    ("match own input without datum, other asset covered by counterparties", pair(inputs=(OWN_ND, CTR, CTR2)), D, FULL, "accept", "accept"),  # OrderValidator.hs:127-128,145-146 uncounted own input: its assets are covered by the two counted inputs
    ("match third input at the order address with an inline datum", pair(inputs=(OWN, CTR, txin(TX3, 2, SADDR, value(9_000_000), dat=C.Constr(2, (C.i(1),))))), D, FULL, "accept", "accept"),  # OrderValidator.hs:127-128 txOutDatumHash is Nothing for an output without a datum hash: not an own-script input
    ("match own input with an inline datum, two hashed counterparties", pair(inputs=(txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10)), dat=C.Constr(2, (C.i(1),))), CTR, CTR2)), D, FULL, "accept", "accept"),  # OrderValidator.hs:104-106,127-128 ownInValue is the spent input's value, but only the two hashed inputs are counted
    # ---- FullMatch rejects
    ("match creator short by one token", pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (CUR, TOK, 99))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:143-144 creator must get the ordered amount
    ("match creator short by one lovelace", pair(outs=(txout(addr_key(CREATOR), value(FLOOR - 1, (CUR, TOK, 100))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:144 plus 1500000 lovelace
    ("match creator gets no token", pair(outs=(txout(addr_key(CREATOR), value(5_000_000)), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:143-144 token leg
    ("match creator gets only the token", pair(outs=(txout(addr_key(CREATOR), value(0, (CUR, TOK, 100))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:144 lovelace floor leg
    ("match no output to the creator", pair(outs=(BUYER_OUT,)), D, FULL, "reject", "reject"),  # OrderValidator.hs:113-118,143 empty sum
    ("match a different asset instead of the ordered one", pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (OCUR, TOK, 100))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:102 policy must match
    ("match same policy, different token name", pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (CUR, b"OTHER", 100))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:102 token name must match
    ("match payout to another key only", pair(outs=(txout(addr_key(OTHER), value(FLOOR, (CUR, TOK, 100))), BUYER_OUT)), D, FULL, "reject", "reject"),  # OrderValidator.hs:117 creator key
    ("match valid payout plus a script-address output", pair(outs=(PAY, BUYER_OUT, txout(addr_script(OTHER_SCRIPT), value(1_000_000)))), D, FULL, "reject", "reject"),  # OrderValidator.hs:108-118 traceError on any non-key output
    ("match script output at the order address", pair(outs=(PAY, txout(SADDR, value(1_000_000)))), D, FULL, "reject", "reject"),  # OrderValidator.hs:111,117 script output errors the whole sum
    ("match creator hash used as a script credential", pair(outs=(PAY, txout(addr_script(CREATOR), value(1_000_000)))), D, FULL, "reject", "reject"),  # OrderValidator.hs:109-111 script credential is not a pubkey hash
    ("match only the own order input", pair(inputs=(OWN,)), D, FULL, "reject", "reject"),  # OrderValidator.hs:151-156 exactly two parties
    ("match three own-script inputs", pair(inputs=(OWN, CTR, CTR_X)), D, FULL, "reject", "reject"),  # OrderValidator.hs:155-156 [_,_] only
    ("match counterparty holds 99 tokens", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 99))))), D, FULL, "reject", "reject"),  # OrderValidator.hs:145-146 inputs must carry the ordered amount
    ("match counterparty holds no tokens", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000)))), D, FULL, "reject", "reject"),  # OrderValidator.hs:145-146 inputs must carry the ordered amount
    ("match lovelace short by one in the inputs", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(FLOOR - 1, (CUR, TOK, 100))))), D, FULL, "reject", "reject"),  # OrderValidator.hs:145-146 inputs cover ordered + own + 1.5 ADA
    ("match own offer covered by the own input alone, one output", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100)))), outs=(PAY,)), D, FULL, "accept", "accept"),  # OrderValidator.hs:145-146 own offer 10 OFFER is covered by the own input itself
    ("match own input missing from the tx", pair(inputs=(CTR, CTR2)), D, FULL, "reject", "reject"),  # OrderValidator.hs:105-106,121-122 findOwnInput is Nothing: pattern failure
    ("match spent ref index differs from the own input", pair(inputs=(txin(TXID, 5, SADDR, value(2_000_000, (OCUR, OTOK, 10))), CTR)), D, FULL, "reject", "reject"),  # OrderValidator.hs:105,121 findOwnInput matches the whole out-ref
    ("match own input without datum, other asset not covered", pair(inputs=(OWN_ND, CTR, CTR_X)), D, FULL, "reject", "reject"),  # OrderValidator.hs:127-128,145-146 own offer 10 OFFER is not covered by the counted inputs
    ("match payout to the old creator while the datum names another creator", pair(dat=datum(order(creator=OTHER))), datum(order(creator=OTHER)), FULL, "reject", "reject"),  # OrderValidator.hs:143 payout goes to oCreator of the datum
    ("match ADA-priced, creator short by one lovelace", pair(inputs=(OWN, CTR_ADA), outs=(txout(addr_key(CREATOR), value(6_499_999)), BUYER_OUT), dat=ADA_D), ADA_D, FULL, "reject", "reject"),  # OrderValidator.hs:101-102,144 ADA amount and floor are one lovelace entry
    ("match ADA-priced, inputs short by one lovelace", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(6_499_999))), outs=(PAY_ADA, BUYER_OUT), dat=ADA_D), ADA_D, FULL, "reject", "reject"),  # OrderValidator.hs:145-146 inputs cover amount + own + floor in lovelace
    ("match ADA-priced, creator gets the amount without the floor", pair(inputs=(OWN, CTR_ADA), outs=(txout(addr_key(CREATOR), value(5_000_000)), BUYER_OUT), dat=ADA_D), ADA_D, FULL, "reject", "reject"),  # OrderValidator.hs:144 floor on top of the ordered lovelace
    ("match flat datum", pair(dat=order()), order(), FULL, "reject", "reject"),  # OrderValidator.hs:72-76 datum is Constr 0 [Order]
    ("match datum tag 1", pair(dat=C.Constr(1, (order(),))), C.Constr(1, (order(),)), FULL, "reject", "reject"),  # OrderValidator.hs:72-77 only constructor 0
    ("match buyAmount is bytes", pair(dat=datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b"x"))))), datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b"x")))), FULL, "reject", "reject"),  # OrderValidator.hs:52,64 strict Integer field
    ("match redeemer Constr 2", sctx([OWN, CTR], [PAY, BUYER_OUT], [], BADR, D), D, BADR, "reject", "reject"),  # OrderValidator.hs:67-70 only constructors 0 and 1
    ("match counterparty carries an inline datum", pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100)), dat=C.Constr(2, (C.i(1),))))), D, FULL, "reject", "reject"),  # OrderValidator.hs:127-128,151-156 an inline-datum input has no datum hash, so only one input counts
    ("cancel without a datum, creator signs", sctx([OWN], [], [CREATOR], CANCEL, None), None, CANCEL, "reject", "reject"),  # OrderValidator.hs:85-86,72-76 the validator takes OrderDatum as a strict argument; an absent datum cannot decode
    ("match without a datum", sctx([OWN, CTR], [PAY, BUYER_OUT], [], FULL, None), None, FULL, "reject", "reject"),  # OrderValidator.hs:85-86,72-76 an absent datum cannot decode
    ("match under a minting purpose", C.script_context(C.tx_info(inputs=[OWN, CTR], outputs=[PAY, BUYER_OUT], signatories=[], tx_id=bytes.fromhex("dd" * 32)), FULL, C.minting_script_info(CUR)), None, FULL, "reject", "reject"),  # OrderValidator.hs:105,121 findOwnInput is Nothing off a Spending purpose and the case has no Nothing branch
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
