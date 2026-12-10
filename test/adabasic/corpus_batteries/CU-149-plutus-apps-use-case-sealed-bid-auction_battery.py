# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-149-plutus-apps-use-case-sealed-bid-auction
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs
#   fetched blob sha: 791630e36633383320469b1539c2115a23938b39 (origin: github; bytes fetched at the pinned commit)
#   source sha256: db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# SealedBidAuction.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: SealedBidAuction.hs:116-122 KIND AuctionState Ongoing Constr 0 [[SealedBid]] | AwaitingPayout Constr 1 [RevealedBid, [SealedBid]] | Finished Constr 2 [] (unstableMakeIsData, :124); SealedBid Constr 0 [bytes, Address] (:93-101), RevealedBid Constr 0 [Integer, Address] (:106-114)
#   redeemer: SealedBidAuction.hs:131-138 KIND AuctionInput PlaceBid Constr 0 [SealedBid] | RevealBid Constr 1 [RevealedBid] | Payout Constr 2 [] (unstableMakeIsData, :138)
# WIRE-DATUM: Constr(tags=0;arity=1)|Constr(tags=1;arity=2)|Constr(tags=2;arity=0)|none @ SealedBidAuction.hs:116-122
# WIRE-REDEEMER: Constr(tags=0|1;arity=1)|Constr(tags=2;arity=0) @ SealedBidAuction.hs:131-138
#   row 1: SealedBidAuction.hs:178-187
#   row 2: SealedBidAuction.hs:184
#   row 3: SealedBidAuction.hs:179
#   row 4: SealedBidAuction.hs:180
#   row 5: SealedBidAuction.hs:180
#   row 6: SealedBidAuction.hs:180
#   row 7: SealedBidAuction.hs:182-187
#   row 8: SealedBidAuction.hs:184
#   row 9: SealedBidAuction.hs:185
#   row 10: SealedBidAuction.hs:185
#   row 11: SealedBidAuction.hs:190-199
#   row 12: SealedBidAuction.hs:191
#   row 13: SealedBidAuction.hs:191
#   row 14: SealedBidAuction.hs:192
#   row 15: SealedBidAuction.hs:192
#   row 16: SealedBidAuction.hs:192
#   row 17: SealedBidAuction.hs:197
#   row 18: SealedBidAuction.hs:197
#   row 19: SealedBidAuction.hs:196
#   row 20: SealedBidAuction.hs:194-198
#   row 21: SealedBidAuction.hs:196
#   row 22: SealedBidAuction.hs:146
#   row 23: SealedBidAuction.hs:146
#   row 24: SealedBidAuction.hs:202-210
#   row 25: SealedBidAuction.hs:203
#   row 26: SealedBidAuction.hs:204
#   row 27: SealedBidAuction.hs:204
#   row 28: SealedBidAuction.hs:214-225
#   row 29: SealedBidAuction.hs:215
#   row 30: SealedBidAuction.hs:215
#   row 31: SealedBidAuction.hs:216
#   row 32: SealedBidAuction.hs:219
#   row 33: SealedBidAuction.hs:219
#   row 34: SealedBidAuction.hs:217
#   row 35: SealedBidAuction.hs:217
#   row 36: SealedBidAuction.hs:223
#   row 37: SealedBidAuction.hs:222
#   row 38: SealedBidAuction.hs:219
#   row 39: SealedBidAuction.hs:228-237
#   row 40: SealedBidAuction.hs:230
#   row 41: SealedBidAuction.hs:231
#   row 42: SealedBidAuction.hs:231
#   row 43: SealedBidAuction.hs:229
#   row 44: SealedBidAuction.hs:132-134
#   row 45: SealedBidAuction.hs:120
#   row 46: SealedBidAuction.hs:250-252
#   row 47: SealedBidAuction.hs:250-252
#   row 48: SealedBidAuction.hs:250-252
#!/usr/bin/env python3
"""Battery CU-149 Sealed-bid auction (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original SealedBidAuction.hs @ dbafa0ff, whose mkValidator
is the generic SM.mkValidator over `auctionTransition`
(SealedBidAuction.hs:168-252). The generic validator
(Plutus.Contract.StateMachine.OnChain.mkValidator, same plutus-apps
commit) runs `auctionTransition` on the own input's value and datum and
then requires, for a non-final successor state, an own-address payment of
at least the new value plus an output carrying exactly the new state as
an inline datum, and for a final state a zero new value; the transition's
own constraints (mustValidateInTimeRange, mustPayToAddress) are checked
by checkScriptContext, reading interval containment over the raw
validity range. Deployment (sidecar): owner o1*28, the auctioned asset 2
ADA plus one token, end time 1000, payout time 2000.

denominators count honored rows only: acc=14/14 rej=34/34 disclosed=0 rows=48.
"""
import json
import os
import sys
import hashlib

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B

EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-149-plutus-apps-use-case-sealed-bid-auction"
TAG = "cu149"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER_PK = bytes.fromhex("0a" * 28)
PK1 = bytes.fromhex("b1" * 28)
PK2 = bytes.fromhex("b2" * 28)
PK3 = bytes.fromhex("b3" * 28)
STAKE = bytes.fromhex("f6" * 28)
SCRIPT = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("ef" * 32)
POL = bytes.fromhex("77" * 28)
TOK = b"tok"
END = 1000
PAYOUT = 2000


def cbor_head(major, n):
    if n < 24:
        return bytes([(major << 5) | n])
    for extra, width in ((24, 1), (25, 2), (26, 4), (27, 8)):
        if n < (1 << (8 * width)):
            return bytes([(major << 5) | extra]) + n.to_bytes(width, "big")
    raise ValueError(n)


def cbor(d):
    """Plutus Data -> CBOR (indefinite lists when non-empty, definite maps)."""
    name = d.__class__.__name__
    if name == "Integer":
        return cbor_head(0, d.value) if d.value >= 0 else cbor_head(1, -1 - d.value)
    if name == "Bytes":
        return cbor_head(2, len(d.value)) + d.value
    if name == "List":
        if not d.items:
            return b"\x80"
        return b"\x9f" + b"".join(cbor(x) for x in d.items) + b"\xff"
    if name == "Map":
        return cbor_head(5, len(d.pairs)) + b"".join(cbor(k) + cbor(v) for k, v in d.pairs)
    if name == "Constr":
        tag = 121 + d.tag
        body = (b"\x80" if not d.fields else b"\x9f" + b"".join(cbor(x) for x in d.fields) + b"\xff")
        return cbor_head(6, tag) + body
    raise ValueError(name)


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))] if lovelace is not None else []
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def addr(pk, stake=None):
    sp = C.nothing() if stake is None else C.just(C.Constr(0, (C.pubkey_credential(stake),)))
    return C.Constr(0, (C.pubkey_credential(pk), sp))


SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))
OWNER = addr(OWNER_PK)
A1, A2, A3 = addr(PK1), addr(PK2), addr(PK3)
A2_STAKED = addr(PK2, STAKE)
ASSET = value(2_000_000, [(POL, TOK, 1)])
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu149.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Owner": cbor(OWNER).hex(), "AssetData": cbor(ASSET).hex(),
               "EndTime": END, "PayoutTime": PAYOUT}, _f)

NO_DATUM = C.Constr(0, ())
FINISHED = C.Constr(2, ())
PAYOUT_IN = C.Constr(2, ())


def pack_integer(k):
    mag = abs(k)
    body = mag.to_bytes((mag.bit_length() + 7) // 8, "big") if mag else b""
    return bytes([1 if k < 0 else 0]) + body


def sealed(amount, a):
    return C.Constr(0, (C.b(hashlib.sha256(pack_integer(amount)).digest()), a))


def revealed(amount, a):
    return C.Constr(0, (C.i(amount), a))


def ongoing(*bids):
    return C.Constr(0, (C.List(tuple(bids)),))


def awaiting(rev, *bids):
    return C.Constr(1, (rev, C.List(tuple(bids))))


def place(s):
    return C.Constr(0, (s,))


def reveal(r):
    return C.Constr(1, (r,))


def interval(lo, hi):
    """lo/hi: ('neg',), ('fin', t, closed) or ('pos',)."""
    def b(x):
        if x[0] == "neg":
            return C.bound(C.Constr(C.NEG_INF_TAG, ()), True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def inline_datum(d):
    return C.Constr(2, (d,))


def hash_datum(h):
    return C.Constr(1, (C.b(h),))


def out(a, val, datum=NO_DATUM):
    return C.Constr(0, (a, val, datum, C.nothing()))


def locked(val, datum, a=SCRIPT_ADDR):
    return out(a, val, inline_datum(datum))


def ada(n):
    return value(n)


def with_ada(n):
    """The asset with its lovelace set to n."""
    return value(n, [(POL, TOK, 1)])


def ctx(state, redeemer, outputs=(), validity=None, cv=ASSET, use_datum=True,
        info=None, own_listed=True):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), out(SCRIPT_ADDR, cv, inline_datum(state))))
    ins = [own] if own_listed else [C.Constr(0, (C.tx_out_ref(TXID, 9), out(SCRIPT_ADDR, cv)))]
    ti = C.tx_info(inputs=ins, outputs=list(outputs), validity=validity, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, state if use_datum else None)
    return (C.script_context(ti, redeemer, si), state if use_datum else None, redeemer)


S1, S2, S3 = sealed(5_000_000, A1), sealed(7_000_000, A2), sealed(3_000_000, A3)
R1, R2, R3 = revealed(5_000_000, A1), revealed(7_000_000, A2), revealed(3_000_000, A3)
BIDDING = interval(("fin", 0, True), ("fin", END - 2, True))
REVEALING = interval(("fin", END, True), ("fin", PAYOUT - 1, True))
PAYING = interval(("fin", PAYOUT, True), ("pos",))
OUTBID = interval(("fin", END, True), ("fin", PAYOUT, True))

cases = [
    ("place bid: first bid, range ends before end - 1, bid listed in the new datum", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=BIDDING), "accept", "accept"),  # SealedBidAuction.hs:178-187
    ("place bid: second bidder goes in front of the first", *ctx(ongoing(S1), place(S2), [locked(ASSET, ongoing(S2, S1))], validity=BIDDING), "accept", "accept"),  # SealedBidAuction.hs:184
    ("place bid: bidder already placed a bid", *ctx(ongoing(S1), place(sealed(6_000_000, A1)), [locked(ASSET, ongoing(sealed(6_000_000, A1), S1))], validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:179
    ("place bid: upper bound closed at end - 1", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=interval(("fin", 0, True), ("fin", END - 1, True))), "reject", "reject"),  # SealedBidAuction.hs:180
    ("place bid: upper bound open at end - 1", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=interval(("fin", 0, True), ("fin", END - 1, False))), "accept", "accept"),  # SealedBidAuction.hs:180
    ("place bid: unbounded upper end", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=interval(("fin", 0, True), ("pos",))), "reject", "reject"),  # SealedBidAuction.hs:180
    ("place bid: no continuing datum", *ctx(ongoing(), place(S1), [out(SCRIPT_ADDR, ASSET)], validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:182-187
    ("place bid: new bid appended at the back instead of the front", *ctx(ongoing(S1), place(S2), [locked(ASSET, ongoing(S1, S2))], validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:184
    ("place bid: locked lovelace short by one", *ctx(ongoing(), place(S1), [locked(with_ada(1_999_999), ongoing(S1))], validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:185
    ("place bid: locked token dropped", *ctx(ongoing(), place(S1), [locked(value(2_000_000), ongoing(S1))], validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:185
    ("reveal: first bid revealed, its lovelace joins the locked value", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1, S2))], validity=REVEALING), "accept", "accept"),  # SealedBidAuction.hs:190-199
    ("reveal: amount does not match the sealed bid", *ctx(ongoing(S2, S1), reveal(revealed(6_000_000, A1)), [locked(with_ada(8_000_000), awaiting(revealed(6_000_000, A1), S2))], validity=REVEALING), "reject", "reject"),  # SealedBidAuction.hs:191
    ("reveal: bidder is not the one who sealed", *ctx(ongoing(S2, S1), reveal(revealed(5_000_000, A3)), [locked(with_ada(7_000_000), awaiting(revealed(5_000_000, A3), S2, S1))], validity=REVEALING), "reject", "reject"),  # SealedBidAuction.hs:191
    ("reveal: range starts before the end time", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1, S2))], validity=interval(("fin", END - 1, True), ("fin", PAYOUT - 1, True))), "reject", "reject"),  # SealedBidAuction.hs:192
    ("reveal: upper bound closed at the payout time", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1, S2))], validity=interval(("fin", END, True), ("fin", PAYOUT, True))), "reject", "reject"),  # SealedBidAuction.hs:192
    ("reveal: upper bound open at the payout time", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1, S2))], validity=interval(("fin", END, True), ("fin", PAYOUT, False))), "accept", "accept"),  # SealedBidAuction.hs:192
    ("reveal: locked value does not grow by the bid", *ctx(ongoing(S2, S1), reveal(R1), [locked(ASSET, awaiting(R1, S2))], validity=REVEALING), "reject", "reject"),  # SealedBidAuction.hs:197
    ("reveal: locked value exceeds the new value", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(8_000_000), awaiting(R1, S2))], validity=REVEALING), "accept", "accept"),  # SealedBidAuction.hs:197 only a lower bound is demanded
    ("reveal: the revealed sealed bid stays listed", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1, S2, S1))], validity=REVEALING), "reject", "reject"),  # SealedBidAuction.hs:196
    ("reveal: continuing datum stays Ongoing", *ctx(ongoing(S2, S1), reveal(R1), [locked(with_ada(7_000_000), ongoing(S2))], validity=REVEALING), "reject", "reject"),  # SealedBidAuction.hs:194-198
    ("reveal: duplicate sealed entries are all filtered out", *ctx(ongoing(S1, S1), reveal(R1), [locked(with_ada(7_000_000), awaiting(R1))], validity=REVEALING), "accept", "accept"),  # SealedBidAuction.hs:196 filter removes every equal entry
    ("reveal: a negative bid hashes with the sign byte", *ctx(ongoing(sealed(-5, A1)), reveal(revealed(-5, A1)), [locked(with_ada(1_999_995), awaiting(revealed(-5, A1)))], validity=REVEALING), "accept", "accept"),  # SealedBidAuction.hs:146
    ("reveal: a zero bid hashes to the sign byte alone", *ctx(ongoing(sealed(0, A1)), reveal(revealed(0, A1)), [locked(ASSET, awaiting(revealed(0, A1)))], validity=REVEALING), "accept", "accept"),  # SealedBidAuction.hs:146
    ("payout without reveals: owner gets the asset back", *ctx(ongoing(S1), PAYOUT_IN, [out(OWNER, ASSET)], validity=PAYING), "accept", "accept"),  # SealedBidAuction.hs:202-210
    ("payout without reveals: range starts before the payout time", *ctx(ongoing(S1), PAYOUT_IN, [out(OWNER, ASSET)], validity=interval(("fin", PAYOUT - 1, True), ("pos",))), "reject", "reject"),  # SealedBidAuction.hs:203
    ("payout without reveals: owner paid one lovelace short", *ctx(ongoing(S1), PAYOUT_IN, [out(OWNER, with_ada(1_999_999))], validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:204
    ("payout without reveals: owner not paid the token", *ctx(ongoing(S1), PAYOUT_IN, [out(OWNER, value(2_000_000))], validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:204
    ("outbid: higher bid replaces the highest and refunds it", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=OUTBID), "accept", "accept"),  # SealedBidAuction.hs:214-225
    ("outbid: same amount is not higher", *ctx(awaiting(R1, sealed(5_000_000, A3)), reveal(revealed(5_000_000, A3)), [out(A1, ada(5_000_000)), locked(with_ada(7_000_000), awaiting(revealed(5_000_000, A3)))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:215
    ("outbid: lower amount is not higher", *ctx(awaiting(R1, S3), reveal(R3), [out(A1, ada(5_000_000)), locked(with_ada(5_000_000), awaiting(R3))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:215
    ("outbid: the new bid is not in the sealed list", *ctx(awaiting(R1, S3), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(9_000_000), awaiting(R2, S3))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:216
    ("outbid: the previous highest bidder is not refunded", *ctx(awaiting(R1, S2), reveal(R2), [locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:219
    ("outbid: refund short by one lovelace", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(4_999_999)), locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:219
    ("outbid: upper bound closed one past the payout time", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=interval(("fin", END, True), ("fin", PAYOUT + 1, True))), "reject", "reject"),  # SealedBidAuction.hs:217
    ("outbid: upper bound open one past the payout time", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=interval(("fin", END, True), ("fin", PAYOUT + 1, False))), "accept", "accept"),  # SealedBidAuction.hs:217
    ("outbid: locked lovelace short of the swapped bids", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(8_999_999), awaiting(R2))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:223
    ("outbid: continuing datum keeps the sealed bid listed", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(5_000_000)), locked(with_ada(9_000_000), awaiting(R2, S2))], cv=with_ada(7_000_000), validity=OUTBID), "reject", "reject"),  # SealedBidAuction.hs:222
    ("outbid: refund split over two outputs", *ctx(awaiting(R1, S2), reveal(R2), [out(A1, ada(2_000_000)), out(A1, ada(3_000_000)), locked(with_ada(9_000_000), awaiting(R2))], cv=with_ada(7_000_000), validity=OUTBID), "accept", "accept"),  # SealedBidAuction.hs:219 valuePaidTo sums over the address
    ("payout with a winner: owner gets the bid, winner gets the asset", *ctx(awaiting(R2, S1), PAYOUT_IN, [out(OWNER, ada(7_000_000)), out(A2, ASSET)], cv=with_ada(9_000_000), validity=PAYING), "accept", "accept"),  # SealedBidAuction.hs:228-237
    ("payout with a winner: owner paid one lovelace short", *ctx(awaiting(R2, S1), PAYOUT_IN, [out(OWNER, ada(6_999_999)), out(A2, ASSET)], cv=with_ada(9_000_000), validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:230
    ("payout with a winner: winner not given the token", *ctx(awaiting(R2, S1), PAYOUT_IN, [out(OWNER, ada(7_000_000)), out(A2, value(2_000_000))], cv=with_ada(9_000_000), validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:231
    ("payout with a winner: asset paid to the winner under another staking part", *ctx(awaiting(R2, S1), PAYOUT_IN, [out(OWNER, ada(7_000_000)), out(A2_STAKED, ASSET)], cv=with_ada(9_000_000), validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:231 addresses compare whole
    ("payout with a winner: range starts before the payout time", *ctx(awaiting(R2, S1), PAYOUT_IN, [out(OWNER, ada(7_000_000)), out(A2, ASSET)], cv=with_ada(9_000_000), validity=interval(("fin", PAYOUT - 1, True), ("pos",))), "reject", "reject"),  # SealedBidAuction.hs:229
    ("place bid after a reveal has no transition", *ctx(awaiting(R1, S2), place(S3), [locked(with_ada(7_000_000), awaiting(R1, S3, S2))], cv=with_ada(7_000_000), validity=BIDDING), "reject", "reject"),  # SealedBidAuction.hs:132-134 PlaceBid has no AwaitingPayout arm
    ("finished state has no transition", *ctx(FINISHED, PAYOUT_IN, [out(OWNER, ASSET)], validity=PAYING), "reject", "reject"),  # SealedBidAuction.hs:120
    ("absent datum", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=BIDDING, use_datum=False), "reject", "reject"),  # SealedBidAuction.hs:250-252
    ("minting purpose twin", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=BIDDING, info=C.minting_script_info(POL)), "reject", "reject"),  # SealedBidAuction.hs:250-252
    ("own input missing from the inputs", *ctx(ongoing(), place(S1), [locked(ASSET, ongoing(S1))], validity=BIDDING, own_listed=False), "reject", "reject"),  # SealedBidAuction.hs:250-252
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
