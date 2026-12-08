# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-123-plinth-template-auction):
#   unit: CU-123-plinth-template-auction
#   original: IntersectMBO/plinth-template @ af68a89b968f5978758047f6da855ba57553f447 : template/src/AuctionValidator.hs
#   fetched blob sha: 042f85ad5902ab6762fc9ed8ae5967cd46edbb5c (origin: github; bytes fetched at the pinned commit)
#   source sha256: c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over AuctionParams (AuctionValidator.hs:20-38, applied by
# liftCode at :230-233): seller key, auctioned currency symbol and token name,
# minimum bid and end time. The battery instantiates arbitrary values (seller
# a2*28, policy a3*28, token AUCTIONED, min bid 2000000, end time 1000000).
# `:- param(auction_seller, pkh)`, `auction_policy`/`auction_token` (bytes) and
# `auction_min_bid`/`auction_end` (integer) are bound from this sidecar in
# declaration order (SUB-PARAM-1; deployment configuration, never source literals).
# (CU-123-plinth-template-auction.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: Maybe-Bid datum and
# NewBid/Payout redeemer by decode_data, raw-bound validity reads, own-input
# bound continuing-output census, sum-free existential payee outputs).
# WIRE SHAPE (verified row-by-row against the fetched original AuctionValidator.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: newtype AuctionDatum (Maybe Bid) = Just bid Constr 0 [bid] | Nothing Constr 1 [] (AuctionValidator.hs:65)
#   bid: Bid {bAddr, bPkh, bAmount} = Constr 0 [bytes, bytes, int] (AuctionValidator.hs:40-52)
#   redeemer: NewBid bid = Constr 0 [bid] | Payout = Constr 1 [] (AuctionValidator.hs:78-82)
# WIRE-DATUM: Constr(tags=0..1;arity=0..1) @ AuctionValidator.hs:65 | none @ AuctionValidator.hs:103-109
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..1) @ AuctionValidator.hs:78-82 | int @ AuctionValidator.hs:97-100
#   row 1: AuctionValidator.hs:113-123 (first bid exactly the minimum: both ACCEPT)
#   row 2: AuctionValidator.hs:135 (first bid one below the minimum: both REJECT)
#   row 3: AuctionValidator.hs:113-123 (a higher second bid refunds the previous bidder exactly: both ACCEPT)
#   row 4: AuctionValidator.hs:134 (a bid equal to the highest is not strictly higher: both REJECT)
#   row 5: AuctionValidator.hs:138-149 (the previous bidder is not refunded: both REJECT)
#   row 6: AuctionValidator.hs:144-148 (the refund is one lovelace too large: both REJECT)
#   row 7: AuctionValidator.hs:144-148 (a refund to the bidder's staking address counts: both ACCEPT)
#   row 8: AuctionValidator.hs:144-148 (the refund goes to another key: both REJECT)
#   row 9: AuctionValidator.hs:136-137 (the range ends after the deadline: both REJECT)
#   row 10: AuctionValidator.hs:136-137 (the range ends exactly at the deadline: both ACCEPT)
#   row 11: AuctionValidator.hs:136-137 (an open upper bound at the deadline reads as closed: both ACCEPT)
#   row 12: AuctionValidator.hs:136-137 (a +inf upper bound is not within the bid window: both REJECT)
#   row 13: AuctionValidator.hs:156-184 (the continuing datum names a different amount: both REJECT)
#   row 14: AuctionValidator.hs:54-60 (Eq compares key and amount only; a different bAddr: both ACCEPT)
#   row 15: AuctionValidator.hs:156-184 (the continuing datum is Nothing: both REJECT)
#   row 16: AuctionValidator.hs:156-184 (the continuing output carries a datum hash: both REJECT)
#   row 17: AuctionValidator.hs:156-184 (the continuing lovelace differs from the bid: both REJECT)
#   row 18: AuctionValidator.hs:156-184 (the continuing output lacks the auctioned token: both REJECT)
#   row 19: AuctionValidator.hs:156-184 (the continuing output holds two auctioned tokens: both REJECT)
#   row 20: AuctionValidator.hs:156-184 (no continuing output: both REJECT)
#   row 21: AuctionValidator.hs:156-184 (two continuing outputs: both REJECT)
#   row 22: AuctionValidator.hs:156-184 (two byte-identical continuing outputs: both REJECT)
#   row 23: AuctionValidator.hs:156-184 (the output sits at another script address: both REJECT)
#   row 24: AuctionValidator.hs:124-131 (payout at the deadline: seller paid the bid, bidder gets the token: both ACCEPT)
#   row 25: AuctionValidator.hs:185-186 (payout one tick before the deadline: both REJECT)
#   row 26: AuctionValidator.hs:185-186 (an open lower bound at the deadline reads as closed: both ACCEPT)
#   row 27: AuctionValidator.hs:185-186 (a -inf lower bound is before the deadline: both REJECT)
#   row 28: AuctionValidator.hs:188-199 (the seller is not paid: both REJECT)
#   row 29: AuctionValidator.hs:195-198 (the seller is paid one lovelace too little: both REJECT)
#   row 30: AuctionValidator.hs:195-198 (the seller output carries a staking part: both ACCEPT)
#   row 31: AuctionValidator.hs:201-214 (the highest bidder does not get the token: both REJECT)
#   row 32: AuctionValidator.hs:201-214 (the highest bidder gets two tokens: both REJECT)
#   row 33: AuctionValidator.hs:201-214 (the token goes to the seller, not the highest bidder: both REJECT)
#   row 34: AuctionValidator.hs:201-214 (no bid: the asset returns to the seller: both ACCEPT)
#   row 35: AuctionValidator.hs:201-214 (no bid: the asset is not returned to the seller: both REJECT)
#   row 36: AuctionValidator.hs:97-100 (the redeemer is not an AuctionRedeemer: both REJECT)
#   row 37: AuctionValidator.hs:103-109 (the spending datum is absent: both REJECT)
#   row 38: AuctionValidator.hs:103-109 (a minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-123 plinth template auction (FAITHFUL: NewBid and Payout legs exact).

Oracle: pinned template/src/AuctionValidator.hs @ af68a89b. NewBid needs
sufficientBid, validBidTime (`to endTime` contains the range), a refund of
the previous highest bid and exactly one correct continuing output; Payout
needs validPayoutTime (`from endTime` contains the range), the seller paid
the highest bid and the highest bidder (the seller when none) holding the
auctioned token. Verdicts are derived from the source text at the cited
lines. Not covered: ledger-impossible empty validity intervals, which
`contains` accepts vacuously.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-123-plinth-template-auction"
TAG = "cu123"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-123-plinth-template-auction.params.json")

SELLER = bytes.fromhex("a2" * 28)
POLICY = bytes.fromhex("a3" * 28)
TOKEN = b"AUCTIONED"
MIN_BID = 2_000_000
END = 1_000_000
BIDDER1 = bytes.fromhex("b1" * 28)
BIDDER2 = bytes.fromhex("b2" * 28)
OTHER = bytes.fromhex("c1" * 28)
STAKE = bytes.fromhex("44" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
OTHER_SCRIPT = bytes.fromhex("34" * 28)
TXID = bytes.fromhex("ab" * 32)


def script_addr(h=SCRIPT_H):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def bid(pkh, amt, addr=b"addr-of-bidder"):
    return C.Constr(0, (C.b(addr), C.b(pkh), C.i(amt)))


def just_bid(b):
    return C.Constr(0, (b,))


NO_BID = C.Constr(1, ())
NEW_BID = lambda b: C.Constr(0, (b,))
PAYOUT = C.Constr(1, ())


def value(ada, tokens=0):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    if tokens:
        pairs.append((C.b(POLICY), C.Map(((C.b(TOKEN), C.i(tokens)),))))
    return C.Map(tuple(pairs))


def inline(d):
    return C.Constr(2, (d,))


def out(addr, ada, tokens=0, datum=None):
    return C.Constr(0, (addr, value(ada, tokens), C.Constr(0, ()) if datum is None else datum, C.nothing()))


def interval(lower=None, upper=None, upper_closed=True, lower_closed=True):
    lo = C.finite(0) if lower is None else lower
    hi = C.finite(END - 1) if upper is None else upper
    return C.Constr(0, (C.bound(lo, lower_closed), C.bound(hi, upper_closed)))


def ctx(datum, red, outputs, validity, ref_idx=0):
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_addr(), 2_000_000, 1, inline(datum))))
    info = C.tx_info(inputs=[own_in], outputs=list(outputs), validity=validity,
                     tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, red, C.spending_script_info(TXID, ref_idx, datum))


def cont(b, ada=None, tokens=1, datum=None, addr=None):
    return out(script_addr() if addr is None else addr, b.fields[2].value if ada is None else ada, tokens,
               inline(just_bid(b) if datum is None else datum))


cases = []
def add(name, datum, red, outputs, validity, verdict):
    c = ctx(datum, red, outputs, validity)
    cases.append((name, c, datum, red, verdict, verdict))

B1 = bid(BIDDER1, 2_000_000)
B2 = bid(BIDDER2, 3_000_000)
PREV = just_bid(B1)
REFUND = out(key_addr(BIDDER1), 2_000_000)

add("first bid at the minimum", NO_BID, NEW_BID(B1), [cont(B1)], interval(), "accept")  # :113-123
add("first bid below the minimum", NO_BID, NEW_BID(bid(BIDDER1, 1_999_999)), [cont(bid(BIDDER1, 1_999_999))], interval(), "reject")  # :135
add("higher second bid with refund", PREV, NEW_BID(B2), [cont(B2), REFUND], interval(), "accept")  # :113-123
add("equal bid", PREV, NEW_BID(B1), [cont(B1), REFUND], interval(), "reject")  # :134
add("no refund", PREV, NEW_BID(B2), [cont(B2)], interval(), "reject")  # :138-149
add("refund too large", PREV, NEW_BID(B2), [cont(B2), out(key_addr(BIDDER1), 2_000_001)], interval(), "reject")  # :144-148
add("refund at staking address", PREV, NEW_BID(B2), [cont(B2), out(key_addr(BIDDER1, STAKE), 2_000_000)], interval(), "accept")  # :144-148
add("refund to another key", PREV, NEW_BID(B2), [cont(B2), out(key_addr(OTHER), 2_000_000)], interval(), "reject")  # :144-148
add("range ends after the deadline", NO_BID, NEW_BID(B1), [cont(B1)], interval(upper=C.finite(END + 1)), "reject")  # :136-137
add("range ends at the deadline", NO_BID, NEW_BID(B1), [cont(B1)], interval(upper=C.finite(END)), "accept")  # :136-137
add("open upper bound at the deadline", NO_BID, NEW_BID(B1), [cont(B1)], interval(upper=C.finite(END), upper_closed=False), "accept")  # :136-137
add("+inf upper bound", NO_BID, NEW_BID(B1), [cont(B1)], interval(upper=C.pos_inf()), "reject")  # :136-137
add("continuing datum different amount", NO_BID, NEW_BID(B1), [cont(B1, datum=just_bid(bid(BIDDER1, 2_000_001)))], interval(), "reject")  # :156-184
add("continuing datum different bAddr", NO_BID, NEW_BID(B1), [cont(B1, datum=just_bid(bid(BIDDER1, 2_000_000, addr=b"another-address")))], interval(), "accept")  # :54-60
add("continuing datum Nothing", NO_BID, NEW_BID(B1), [cont(B1, datum=NO_BID)], interval(), "reject")  # :156-184
add("continuing datum hash", NO_BID, NEW_BID(B1), [out(script_addr(), 2_000_000, 1, C.Constr(1, (C.b(bytes(32)),)))], interval(), "reject")  # :156-184
add("continuing lovelace differs", NO_BID, NEW_BID(B1), [cont(B1, ada=2_000_001)], interval(), "reject")  # :156-184
add("continuing output lacks token", NO_BID, NEW_BID(B1), [cont(B1, tokens=0)], interval(), "reject")  # :156-184
add("continuing output two tokens", NO_BID, NEW_BID(B1), [cont(B1, tokens=2)], interval(), "reject")  # :156-184
add("no continuing output", NO_BID, NEW_BID(B1), [], interval(), "reject")  # :156-184
add("two continuing outputs", NO_BID, NEW_BID(B1), [cont(B1), cont(B1, tokens=0)], interval(), "reject")  # :156-184
add("two identical continuing outputs", NO_BID, NEW_BID(B1), [cont(B1), cont(B1)], interval(), "reject")  # :156-184
add("output at another script", NO_BID, NEW_BID(B1), [cont(B1, addr=script_addr(OTHER_SCRIPT))], interval(), "reject")  # :156-184

PAY_LOWER = lambda t, closed=True: interval(lower=C.finite(t), upper=C.pos_inf(), lower_closed=closed)
SELLER_OUT = out(key_addr(SELLER), 2_000_000)
BIDDER_OUT = out(key_addr(BIDDER1), 1_500_000, 1)
add("payout at the deadline", PREV, PAYOUT, [SELLER_OUT, BIDDER_OUT], PAY_LOWER(END), "accept")  # :124-131
add("payout before the deadline", PREV, PAYOUT, [SELLER_OUT, BIDDER_OUT], PAY_LOWER(END - 1), "reject")  # :185-186
add("open lower bound at the deadline", PREV, PAYOUT, [SELLER_OUT, BIDDER_OUT], PAY_LOWER(END, closed=False), "accept")  # :185-186
add("-inf lower bound", PREV, PAYOUT, [SELLER_OUT, BIDDER_OUT], interval(lower=C.Constr(0, ()), upper=C.pos_inf()), "reject")  # :185-186
add("seller not paid", PREV, PAYOUT, [BIDDER_OUT], PAY_LOWER(END), "reject")  # :188-199
add("seller paid one too little", PREV, PAYOUT, [out(key_addr(SELLER), 1_999_999), BIDDER_OUT], PAY_LOWER(END), "reject")  # :195-198
add("seller at staking address", PREV, PAYOUT, [out(key_addr(SELLER, STAKE), 2_000_000), BIDDER_OUT], PAY_LOWER(END), "accept")  # :195-198
add("bidder gets no token", PREV, PAYOUT, [SELLER_OUT, out(key_addr(BIDDER1), 1_500_000)], PAY_LOWER(END), "reject")  # :201-214
add("bidder gets two tokens", PREV, PAYOUT, [SELLER_OUT, out(key_addr(BIDDER1), 1_500_000, 2)], PAY_LOWER(END), "reject")  # :201-214
add("token to the seller", PREV, PAYOUT, [out(key_addr(SELLER), 2_000_000, 1)], PAY_LOWER(END), "reject")  # :201-214
add("no bid, asset back to seller", NO_BID, PAYOUT, [out(key_addr(SELLER), 2_000_000, 1)], PAY_LOWER(END), "accept")  # :201-214
add("no bid, asset not returned", NO_BID, PAYOUT, [out(key_addr(OTHER), 2_000_000, 1)], PAY_LOWER(END), "reject")  # :201-214
c = ctx(PREV, C.i(5), [SELLER_OUT, BIDDER_OUT], PAY_LOWER(END))
cases.append(("redeemer is not an AuctionRedeemer", c, PREV, C.i(5), "reject", "reject"))  # :97-100
info = C.tx_info(inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_addr(), 2_000_000, 1)))],
                 outputs=[cont(B1)], validity=interval(), tx_id=bytes.fromhex("77" * 32))
cases.append(("absent datum", C.script_context(info, NEW_BID(B1), C.spending_script_info(TXID, 0, None)), None, NEW_BID(B1), "reject", "reject"))  # :103-109
cases.append(("minting purpose", C.script_context(C.tx_info(outputs=[cont(B1)], validity=interval(), tx_id=bytes.fromhex("77" * 32)), NEW_BID(B1), C.minting_script_info(SCRIPT_H)), None, NEW_BID(B1), "reject", "reject"))  # :103-109

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
