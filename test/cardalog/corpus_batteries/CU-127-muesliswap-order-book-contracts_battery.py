# PROVENANCE (Wave 3d-3 pass 3, open-world re-expression; mechanically checked):
#   unit: CU-127-muesliswap-order-book-contracts
#   original: MuesliSwapTeam/muesliswap-cardano-contracts @ bdd5b2f344697b3d866d12918e1a03c9009bc3e9 : order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs
#   fetched blob sha: 65167e2bc03af6337d05ff6e61fd7840b9fc7441 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748 (== SOURCE.md / .clog header)
# WIRE SHAPE (verified row-by-row against the fetched original OrderValidator.hs;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: OrderValidator.hs:72-77 KIND Constr 0 [Order] (OrderDatum { odOrder }), Order = OrderValidator.hs:48-54 KIND Constr 0 [oCreator: B, oBuyCurrency: B, oBuyToken: B, oBuyAmount: I]
#   redeemer: OrderValidator.hs:67-70 KIND OrderAction = CancelOrder = Constr 0 [] | FullMatch = Constr 1 []
# WIRE-DATUM: Constr(tags=0|1;arity=1|4)|int @ OrderValidator.hs:72-77
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|int @ OrderValidator.hs:67-70
#   row 1: OrderValidator.hs:87-88,148-149 (cancel: creator signs: both ACCEPT)
#   row 2: OrderValidator.hs:149 (cancel: creator among other signers: both ACCEPT)
#   row 3: OrderValidator.hs:148-149 (cancel: ADA-priced order, creator signs: both ACCEPT)
#   row 4: OrderValidator.hs:52,148-149 (cancel: zero-amount order, creator signs: both ACCEPT)
#   row 5: OrderValidator.hs:87-88 (cancel: no own input in the transaction: both ACCEPT)
#   row 6: OrderValidator.hs:49 (cancel: short creator bytes: both ACCEPT)
#   row 7: OrderValidator.hs:88,149 (cancel: other party signs: both REJECT)
#   row 8: OrderValidator.hs:88,149 (cancel: unsigned: both REJECT)
#   row 9: OrderValidator.hs:149 (cancel: buyer and seller sign, not the creator: both REJECT)
#   row 10: OrderValidator.hs:149 (cancel: signer extends the creator bytes: both REJECT)
#   row 11: OrderValidator.hs:72-76 (cancel: flat datum Constr 0 [B,B,B,I]: both REJECT)
#   row 12: OrderValidator.hs:72-77 (cancel: datum tag 1 around the order: both REJECT)
#   row 13: OrderValidator.hs:72-77 (cancel: integer datum: both REJECT)
#   row 14: OrderValidator.hs:48-53 (cancel: order with three fields: both REJECT)
#   row 15: OrderValidator.hs:49,64 (cancel: creator field is an integer: both REJECT)
#   row 16: OrderValidator.hs:52,64 (cancel: buyAmount is bytes: both REJECT)
#   row 17: OrderValidator.hs:50,64 (cancel: buyCurrency is an integer: both REJECT)
#   row 18: OrderValidator.hs:51,64 (cancel: buyToken is an integer: both REJECT)
#   row 19: OrderValidator.hs:67-69 (redeemer Constr 2: both REJECT)
#   row 20: OrderValidator.hs:67-69 (redeemer integer: both REJECT)
#   row 21: OrderValidator.hs:89-91,141-156 (match: canonical pair: both ACCEPT)
#   row 22: OrderValidator.hs:89-91 (match: no signature is needed: both ACCEPT)
#   row 23: OrderValidator.hs:131-136,153 (match: counterparty input listed first: both ACCEPT)
#   row 24: OrderValidator.hs:139,143-144 (match: creator paid more than ordered: both ACCEPT)
#   row 25: OrderValidator.hs:113-118,143-144 (match: creator payout split over two outputs: both ACCEPT)
#   row 26: OrderValidator.hs:117 (match: creator output with a staking part: both ACCEPT)
#   row 27: OrderValidator.hs:113-118 (match: extra output to another key: both ACCEPT)
#   row 28: OrderValidator.hs:145-146 (match: counterparty lovelace exactly the floor: both ACCEPT)
#   row 29: OrderValidator.hs:129 (match: third input at another script address: both ACCEPT)
#   row 30: OrderValidator.hs:127-128 (match: third input at the order address without a datum hash: both ACCEPT)
#   row 31: OrderValidator.hs:129 (match: third input at the order credential with a staking part: both ACCEPT)
#   row 32: OrderValidator.hs:129 (match: third input at a key address: both ACCEPT)
#   row 33: OrderValidator.hs:101-102,139 (match: zero-amount order, creator gets the floor: both ACCEPT)
#   row 34: OrderValidator.hs:101-102,139 (match: negative amount is covered by anything: both ACCEPT)
#   row 35: OrderValidator.hs:101-102,144 (match: ADA-priced order: both ACCEPT)
#   row 36: OrderValidator.hs:127-128,145-146 (match: spent input without datum hash, other asset covered by the two counted inputs: both ACCEPT)
#   row 37: OrderValidator.hs:145-146 (match: offer is covered by the spent input itself: both ACCEPT)
#   row 38: OrderValidator.hs:104-106,145-146 (match: spent input already holds the ordered asset, counterparty tops it up: both ACCEPT)
#   row 39: OrderValidator.hs:143-144 (match: two tokens of one policy, creator paid both: both ACCEPT)
#   row 40: OrderValidator.hs:104-106,145-146 (match: spent input holds two assets, counted itself, counterparty supplies only the ordered one: both ACCEPT)
#   row 41: OrderValidator.hs:104-106,127-128,145-146 (match: spent input without datum hash holds two assets, both covered by the counted inputs: both ACCEPT)
#   row 42: OrderValidator.hs:143-144 (match: creator short by one token: both REJECT)
#   row 43: OrderValidator.hs:144 (match: creator short by one lovelace: both REJECT)
#   row 44: OrderValidator.hs:143-144 (match: creator gets no token: both REJECT)
#   row 45: OrderValidator.hs:144 (match: creator gets only the token: both REJECT)
#   row 46: OrderValidator.hs:113-118,143 (match: no output to the creator: both REJECT)
#   row 47: OrderValidator.hs:102 (match: a different policy instead of the ordered one: both REJECT)
#   row 48: OrderValidator.hs:102 (match: same policy, different token name: both REJECT)
#   row 49: OrderValidator.hs:117 (match: payout to another key only: both REJECT)
#   row 50: OrderValidator.hs:108-118 (match: valid payout plus an output at another script address: both REJECT)
#   row 51: OrderValidator.hs:111,117 (match: valid payout plus an output at the order address: both REJECT)
#   row 52: OrderValidator.hs:109-111 (match: creator hash used as a script credential: both REJECT)
#   row 53: OrderValidator.hs:151-156 (match: only the spent order input: both REJECT)
#   row 54: OrderValidator.hs:155-156 (match: three order inputs: both REJECT)
#   row 55: OrderValidator.hs:145-146 (match: counterparty holds 99 tokens: both REJECT)
#   row 56: OrderValidator.hs:145-146 (match: counterparty holds no tokens: both REJECT)
#   row 57: OrderValidator.hs:145-146 (match: input lovelace short by one: both REJECT)
#   row 58: OrderValidator.hs:104-106,145-146 (match: spent input already holds the ordered asset, top-up short by one: both REJECT)
#   row 59: OrderValidator.hs:104-106,127-128,145-146 (match: spent input without datum hash holds two assets, the second not covered: both REJECT)
#   row 60: OrderValidator.hs:105-106,121-122 (match: spent input absent from the transaction: both REJECT)
#   row 61: OrderValidator.hs:105,121 (match: spent out-ref index differs from the input: both REJECT)
#   row 62: OrderValidator.hs:127-128,145-146 (match: spent input without datum hash, other asset not covered: both REJECT)
#   row 63: OrderValidator.hs:143 (match: datum names another creator than the paid key: both REJECT)
#   row 64: OrderValidator.hs:101-102,144 (match: ADA-priced, creator short by one lovelace: both REJECT)
#   row 65: OrderValidator.hs:145-146 (match: ADA-priced, inputs short by one lovelace: both REJECT)
#   row 66: OrderValidator.hs:144 (match: ADA-priced, creator gets the amount without the floor: both REJECT)
#   row 67: OrderValidator.hs:72-76 (match: flat datum: both REJECT)
#   row 68: OrderValidator.hs:72-77 (match: datum tag 1: both REJECT)
#   row 69: OrderValidator.hs:52,64 (match: buyAmount is bytes: both REJECT)
#   row 70: OrderValidator.hs:67-69 (match: redeemer Constr 2: both REJECT)
#!/usr/bin/env python3
"""Battery CU-127 MuesliSwap order-book validator (FAITHFUL).

Oracle: pinned original OrderValidator.hs @ bdd5b2f3, mkOrderValidator
(OrderValidator.hs:84-156), a Plutus V1 script. The datum is OrderDatum
= Constr 0 [Order], Order = Constr 0 [creator, buyCurrency, buyToken,
buyAmount] with strict fields (:48-54, :72-77); the redeemer is
CancelOrder = Constr 0 | FullMatch = Constr 1 (:67-70). CancelOrder is
txSignedBy the datum's creator (:87-88, :148-149). FullMatch is
correctFull && twoParties (:89-91): the creator's outputs (every output
must carry a key address, else traceError, :108-118) hold, asset by asset,
the ordered amount plus 1.5 ADA (Value geq, :143-144); the inputs carrying a
datum hash at the spent input's whole address hold the ordered amount plus
the spent input's value plus 1.5 ADA (:145-146); exactly two inputs are such
order inputs (:124-129, :151-156).

The source is a V1 script and was not executed on this wire: every row verdict
is derived from the cited source lines (a source-derived oracle) and fed as a
V3-shaped context. The V1 datum-hash test (:127-129) is read as "the output
carries a datum hash". Rows NOT fed (the pinned source fixes no verdict for
them): inline-datum own-script inputs (a V1 TxOut has none), extra constructor
fields on the redeemer, the Order or the OrderDatum (the generated unstable
IsData decoders' tolerance depends on the plutus-tx release), and non-spending
purposes or an absent datum (the V1 validator applies a datum argument and a
Spending context). Dual-verdict rows: (name, data, datum, redeemer, orig, art);
original and artifact verdicts coincide on every row.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-127-muesliswap-order-book-contracts"
TAG = "cu127"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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
OTOK2 = b"OFFER2"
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
    """Value Map: lovelace first, then one entry per policy (tokens grouped)."""
    groups = {}
    for pol, name, q in assets:
        groups.setdefault(pol, []).append((name, q))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for pol in sorted(groups):
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(groups[pol])))))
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


# the spent order input: it offers 10 OFFER and holds 2 ADA
OWN = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10)))
# the counterparty order: pays the 100 MUESLI the spent order buys
CTR = txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100)))
# creator payout: ordered amount plus the floor
PAY = txout(addr_key(CREATOR), value(FLOOR, (CUR, TOK, 100)))
BUYER_OUT = txout(addr_key(BUYER), value(2_000_000, (OCUR, OTOK, 10)))

OWN_ND = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10)), dat=NOD)
CTR2 = txin(TX3, 2, SADDR, value(2_000_000, (OCUR, OTOK, 10)))
CTR_X = txin(TX3, 2, SADDR, value(2_000_000))
# a spent input that already holds 10 MUESLI: the top-up must cover 100 + 10
OWN_HAS = txin(TXID, 0, SADDR, value(2_000_000, (CUR, TOK, 10)))
# a spent input holding two offered assets
OWN2 = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10), (OCUR, OTOK2, 4)))
OWN2_ND = txin(TXID, 0, SADDR, value(2_000_000, (OCUR, OTOK, 10), (OCUR, OTOK2, 4)), dat=NOD)
CTR_BOTH = txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100), (OCUR, OTOK2, 4)))
ADA_ORD = order(cur=b"", tok=b"", amt=5_000_000)
ADA_D = datum(ADA_ORD)
CTR_ADA = txin(TX2, 1, SADDR, value(6_500_000))
PAY_ADA = txout(addr_key(CREATOR), value(6_500_000))


def sctx(inputs, outputs, signers=(), redeemer=FULL, dat=D):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     signatories=list(signers), tx_id=bytes.fromhex("dd" * 32))
    si = C.spending_script_info(TXID, 0, dat)
    return (C.script_context(info, redeemer, si), dat, redeemer)


def cctx(signers, dat=D, redeemer=CANCEL, inputs=None):
    return sctx(inputs if inputs is not None else [OWN], [], signers, redeemer, dat)


def pair(inputs=(OWN, CTR), outs=(PAY, BUYER_OUT), signers=(), dat=D):
    return sctx(list(inputs), list(outs), signers, FULL, dat)


def row(name, triple, verdict):
    data, dat, redeemer = triple
    return (name, data, dat, redeemer, verdict, verdict)


cases = [
    row('cancel: creator signs', cctx([CREATOR]), 'accept'),  # OrderValidator.hs:87-88,148-149
    row('cancel: creator among other signers', cctx([OTHER, CREATOR, BUYER]), 'accept'),  # OrderValidator.hs:149
    row('cancel: ADA-priced order, creator signs', cctx([CREATOR], ADA_D), 'accept'),  # OrderValidator.hs:148-149
    row('cancel: zero-amount order, creator signs', cctx([CREATOR], datum(order(amt=0))), 'accept'),  # OrderValidator.hs:52,148-149
    row('cancel: no own input in the transaction', cctx([CREATOR], inputs=[CTR]), 'accept'),  # OrderValidator.hs:87-88
    row('cancel: short creator bytes', cctx([b'alice'], datum(order(creator=b'alice'))), 'accept'),  # OrderValidator.hs:49
    row('cancel: other party signs', cctx([OTHER]), 'reject'),  # OrderValidator.hs:88,149
    row('cancel: unsigned', cctx([]), 'reject'),  # OrderValidator.hs:88,149
    row('cancel: buyer and seller sign, not the creator', cctx([BUYER, SELLER]), 'reject'),  # OrderValidator.hs:149
    row('cancel: signer extends the creator bytes', cctx([CREATOR + b'\x00']), 'reject'),  # OrderValidator.hs:149
    row('cancel: flat datum Constr 0 [B,B,B,I]', cctx([CREATOR], order()), 'reject'),  # OrderValidator.hs:72-76
    row('cancel: datum tag 1 around the order', cctx([CREATOR], C.Constr(1, (order(),))), 'reject'),  # OrderValidator.hs:72-77
    row('cancel: integer datum', cctx([CREATOR], C.i(7)), 'reject'),  # OrderValidator.hs:72-77
    row('cancel: order with three fields', cctx([CREATOR], C.Constr(0, (C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK))),))), 'reject'),  # OrderValidator.hs:48-53
    row('cancel: creator field is an integer', cctx([CREATOR], datum(C.Constr(0, (C.i(5), C.b(CUR), C.b(TOK), C.i(100))))), 'reject'),  # OrderValidator.hs:49,64
    row('cancel: buyAmount is bytes', cctx([CREATOR], datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b'x'))))), 'reject'),  # OrderValidator.hs:52,64
    row('cancel: buyCurrency is an integer', cctx([CREATOR], datum(C.Constr(0, (C.b(CREATOR), C.i(1), C.b(TOK), C.i(100))))), 'reject'),  # OrderValidator.hs:50,64
    row('cancel: buyToken is an integer', cctx([CREATOR], datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.i(1), C.i(100))))), 'reject'),  # OrderValidator.hs:51,64
    row('redeemer Constr 2', cctx([CREATOR], redeemer=BADR), 'reject'),  # OrderValidator.hs:67-69
    row('redeemer integer', cctx([CREATOR], redeemer=C.i(0)), 'reject'),  # OrderValidator.hs:67-69
    row('match: canonical pair', pair(), 'accept'),  # OrderValidator.hs:89-91,141-156
    row('match: no signature is needed', pair(signers=[OTHER]), 'accept'),  # OrderValidator.hs:89-91
    row('match: counterparty input listed first', pair(inputs=(CTR, OWN)), 'accept'),  # OrderValidator.hs:131-136,153
    row('match: creator paid more than ordered', pair(outs=(txout(addr_key(CREATOR), value(3_000_000, (CUR, TOK, 150))), BUYER_OUT)), 'accept'),  # OrderValidator.hs:139,143-144
    row('match: creator payout split over two outputs', pair(outs=(txout(addr_key(CREATOR), value(1_000_000, (CUR, TOK, 60))), txout(addr_key(CREATOR), value(500_000, (CUR, TOK, 40))), BUYER_OUT)), 'accept'),  # OrderValidator.hs:113-118,143-144
    row('match: creator output with a staking part', pair(outs=(txout(addr_key(CREATOR, stake=True), value(FLOOR, (CUR, TOK, 100))), BUYER_OUT)), 'accept'),  # OrderValidator.hs:117
    row('match: extra output to another key', pair(outs=(PAY, BUYER_OUT, txout(addr_key(OTHER), value(1_000_000)))), 'accept'),  # OrderValidator.hs:113-118
    row('match: counterparty lovelace exactly the floor', pair(inputs=(OWN, txin(TX2, 1, SADDR, value(FLOOR, (CUR, TOK, 100))))), 'accept'),  # OrderValidator.hs:145-146
    row('match: third input at another script address', pair(inputs=(OWN, CTR, txin(TX3, 2, addr_script(OTHER_SCRIPT), value(2_000_000)))), 'accept'),  # OrderValidator.hs:129
    row('match: third input at the order address without a datum hash', pair(inputs=(OWN, CTR, txin(TX3, 2, SADDR, value(9_000_000), dat=NOD))), 'accept'),  # OrderValidator.hs:127-128
    row('match: third input at the order credential with a staking part', pair(inputs=(OWN, CTR, txin(TX3, 2, addr_script(SCRIPT, stake=True), value(2_000_000)))), 'accept'),  # OrderValidator.hs:129
    row('match: third input at a key address', pair(inputs=(OWN, CTR, txin(TX3, 2, addr_key(OTHER), value(2_000_000)))), 'accept'),  # OrderValidator.hs:129
    row('match: zero-amount order, creator gets the floor', pair(outs=(txout(addr_key(CREATOR), value(FLOOR)),), dat=datum(order(amt=0))), 'accept'),  # OrderValidator.hs:101-102,139
    row('match: negative amount is covered by anything', pair(outs=(txout(addr_key(CREATOR), value(FLOOR)),), dat=datum(order(amt=-5))), 'accept'),  # OrderValidator.hs:101-102,139
    row('match: ADA-priced order', pair(inputs=(OWN, CTR_ADA), outs=(PAY_ADA, BUYER_OUT), dat=ADA_D), 'accept'),  # OrderValidator.hs:101-102,144
    row('match: spent input without datum hash, other asset covered by the two counted inputs', pair(inputs=(OWN_ND, CTR, CTR2)), 'accept'),  # OrderValidator.hs:127-128,145-146
    row('match: offer is covered by the spent input itself', pair(inputs=(OWN, CTR), outs=(PAY,)), 'accept'),  # OrderValidator.hs:145-146
    row('match: spent input already holds the ordered asset, counterparty tops it up', pair(inputs=(OWN_HAS, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 100))))), 'accept'),  # OrderValidator.hs:104-106,145-146
    row('match: two tokens of one policy, creator paid both', pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (CUR, TOK, 100), (CUR, b'EXTRA', 7))), BUYER_OUT)), 'accept'),  # OrderValidator.hs:143-144
    row('match: spent input holds two assets, counted itself, counterparty supplies only the ordered one', pair(inputs=(OWN2, CTR)), 'accept'),  # OrderValidator.hs:104-106,145-146
    row('match: spent input without datum hash holds two assets, both covered by the counted inputs', pair(inputs=(OWN2_ND, CTR_BOTH, CTR2)), 'accept'),  # OrderValidator.hs:104-106,127-128,145-146
    row('match: creator short by one token', pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (CUR, TOK, 99))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:143-144
    row('match: creator short by one lovelace', pair(outs=(txout(addr_key(CREATOR), value(FLOOR - 1, (CUR, TOK, 100))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:144
    row('match: creator gets no token', pair(outs=(txout(addr_key(CREATOR), value(5_000_000)), BUYER_OUT)), 'reject'),  # OrderValidator.hs:143-144
    row('match: creator gets only the token', pair(outs=(txout(addr_key(CREATOR), value(0, (CUR, TOK, 100))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:144
    row('match: no output to the creator', pair(outs=(BUYER_OUT,)), 'reject'),  # OrderValidator.hs:113-118,143
    row('match: a different policy instead of the ordered one', pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (OCUR, TOK, 100))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:102
    row('match: same policy, different token name', pair(outs=(txout(addr_key(CREATOR), value(FLOOR, (CUR, b'OTHER', 100))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:102
    row('match: payout to another key only', pair(outs=(txout(addr_key(OTHER), value(FLOOR, (CUR, TOK, 100))), BUYER_OUT)), 'reject'),  # OrderValidator.hs:117
    row('match: valid payout plus an output at another script address', pair(outs=(PAY, BUYER_OUT, txout(addr_script(OTHER_SCRIPT), value(1_000_000)))), 'reject'),  # OrderValidator.hs:108-118
    row('match: valid payout plus an output at the order address', pair(outs=(PAY, txout(SADDR, value(1_000_000)))), 'reject'),  # OrderValidator.hs:111,117
    row('match: creator hash used as a script credential', pair(outs=(PAY, txout(addr_script(CREATOR), value(1_000_000)))), 'reject'),  # OrderValidator.hs:109-111
    row('match: only the spent order input', pair(inputs=(OWN,)), 'reject'),  # OrderValidator.hs:151-156
    row('match: three order inputs', pair(inputs=(OWN, CTR, CTR_X)), 'reject'),  # OrderValidator.hs:155-156
    row('match: counterparty holds 99 tokens', pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 99))))), 'reject'),  # OrderValidator.hs:145-146
    row('match: counterparty holds no tokens', pair(inputs=(OWN, txin(TX2, 1, SADDR, value(2_000_000)))), 'reject'),  # OrderValidator.hs:145-146
    row('match: input lovelace short by one', pair(inputs=(OWN, txin(TX2, 1, SADDR, value(FLOOR - 1, (CUR, TOK, 100))))), 'reject'),  # OrderValidator.hs:145-146
    row('match: spent input already holds the ordered asset, top-up short by one', pair(inputs=(OWN_HAS, txin(TX2, 1, SADDR, value(2_000_000, (CUR, TOK, 99))))), 'reject'),  # OrderValidator.hs:104-106,145-146
    row('match: spent input without datum hash holds two assets, the second not covered', pair(inputs=(OWN2_ND, CTR, CTR2)), 'reject'),  # OrderValidator.hs:104-106,127-128,145-146
    row('match: spent input absent from the transaction', pair(inputs=(CTR, CTR2)), 'reject'),  # OrderValidator.hs:105-106,121-122
    row('match: spent out-ref index differs from the input', pair(inputs=(txin(TXID, 5, SADDR, value(2_000_000, (OCUR, OTOK, 10))), CTR)), 'reject'),  # OrderValidator.hs:105,121
    row('match: spent input without datum hash, other asset not covered', pair(inputs=(OWN_ND, CTR, CTR_X)), 'reject'),  # OrderValidator.hs:127-128,145-146
    row('match: datum names another creator than the paid key', pair(dat=datum(order(creator=OTHER))), 'reject'),  # OrderValidator.hs:143
    row('match: ADA-priced, creator short by one lovelace', pair(inputs=(OWN, CTR_ADA), outs=(txout(addr_key(CREATOR), value(6_499_999)), BUYER_OUT), dat=ADA_D), 'reject'),  # OrderValidator.hs:101-102,144
    row('match: ADA-priced, inputs short by one lovelace', pair(inputs=(OWN, txin(TX2, 1, SADDR, value(6_499_999))), outs=(PAY_ADA, BUYER_OUT), dat=ADA_D), 'reject'),  # OrderValidator.hs:145-146
    row('match: ADA-priced, creator gets the amount without the floor', pair(inputs=(OWN, CTR_ADA), outs=(txout(addr_key(CREATOR), value(5_000_000)), BUYER_OUT), dat=ADA_D), 'reject'),  # OrderValidator.hs:144
    row('match: flat datum', pair(dat=order()), 'reject'),  # OrderValidator.hs:72-76
    row('match: datum tag 1', pair(dat=C.Constr(1, (order(),))), 'reject'),  # OrderValidator.hs:72-77
    row('match: buyAmount is bytes', pair(dat=datum(C.Constr(0, (C.b(CREATOR), C.b(CUR), C.b(TOK), C.b(b'x'))))), 'reject'),  # OrderValidator.hs:52,64
    row('match: redeemer Constr 2', sctx([OWN, CTR], [PAY, BUYER_OUT], [], BADR, D), 'reject'),  # OrderValidator.hs:67-69
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
