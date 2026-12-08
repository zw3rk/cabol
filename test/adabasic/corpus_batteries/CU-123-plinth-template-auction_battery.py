# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-123-plinth-template-auction
#   original: IntersectMBO/plinth-template @ af68a89b968f5978758047f6da855ba57553f447 : template/src/AuctionValidator.hs
#   fetched blob sha: 042f85ad5902ab6762fc9ed8ae5967cd46edbb5c (origin: github; bytes fetched at the pinned commit)
#   source sha256: c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# AuctionValidator.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: AuctionValidator.hs:40-65 KIND Bid Constr 0 [bAddr, bPkh, bAmount]; AuctionDatum newtype over Maybe Bid: Just Constr 0 [Bid], Nothing Constr 1 []
#   redeemer: AuctionValidator.hs:78-82 KIND AuctionRedeemer NewBid Constr 0 [Bid] | Payout Constr 1 []
# WIRE-DATUM: Constr(tags=0|1;arity=0|1)|int|none @ AuctionValidator.hs:40-65
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1) @ AuctionValidator.hs:78-82
#   row 1: AuctionValidator.hs:133-135
#   row 2: AuctionValidator.hs:135
#   row 3: AuctionValidator.hs:134
#   row 4: AuctionValidator.hs:137
#   row 5: AuctionValidator.hs:137
#   row 6: AuctionValidator.hs:137
#   row 7: AuctionValidator.hs:144-145
#   row 8: AuctionValidator.hs:54-60
#   row 9: AuctionValidator.hs:176-178
#   row 10: AuctionValidator.hs:157-158
#   row 11: AuctionValidator.hs:135
#   row 12: AuctionValidator.hs:134
#   row 13: AuctionValidator.hs:134
#   row 14: AuctionValidator.hs:137
#   row 15: AuctionValidator.hs:137
#   row 16: AuctionValidator.hs:149
#   row 17: AuctionValidator.hs:145
#   row 18: AuctionValidator.hs:144
#   row 19: AuctionValidator.hs:144
#   row 20: AuctionValidator.hs:180-184
#   row 21: AuctionValidator.hs:180-184
#   row 22: AuctionValidator.hs:165-166
#   row 23: AuctionValidator.hs:56-58
#   row 24: AuctionValidator.hs:59-60
#   row 25: AuctionValidator.hs:169-170
#   row 26: AuctionValidator.hs:171-172
#   row 27: AuctionValidator.hs:167-168
#   row 28: AuctionValidator.hs:177
#   row 29: AuctionValidator.hs:178
#   row 30: AuctionValidator.hs:178
#   row 31: AuctionValidator.hs:157
#   row 32: AuctionValidator.hs:78-82
#   row 33: AuctionValidator.hs:78-82
#   row 34: AuctionValidator.hs:65
#   row 35: AuctionValidator.hs:103-109
#   row 36: AuctionValidator.hs:109
#   row 37: AuctionValidator.hs:186
#   row 38: AuctionValidator.hs:188-214
#   row 39: AuctionValidator.hs:186
#   row 40: AuctionValidator.hs:186
#   row 41: AuctionValidator.hs:186
#   row 42: AuctionValidator.hs:194-195
#   row 43: AuctionValidator.hs:209-210
#   row 44: AuctionValidator.hs:186
#   row 45: AuctionValidator.hs:186
#   row 46: AuctionValidator.hs:195
#   row 47: AuctionValidator.hs:192-199
#   row 48: AuctionValidator.hs:194
#   row 49: AuctionValidator.hs:210
#   row 50: AuctionValidator.hs:206
#   row 51: AuctionValidator.hs:205
#   row 52: AuctionValidator.hs:210
#!/usr/bin/env python3
"""Value battery CU-123 Plinth template auction (adabasic).

Oracle: pinned original IntersectMBO/plinth-template @ af68a89b
(template/src/AuctionValidator.hs, sha256 match per SOURCE.md); verdicts
hand-derived from the source lines cited on each row.
Parameters (AuctionParams :20-33): seller, currency symbol, token name,
minimum bid, end time, passed as the --params sidecar written below.
Wire shapes: datum AuctionDatum = Maybe Bid (:65), Just = Constr 0 [bid],
Nothing = Constr 1 []; Bid = Constr 0 [addr, pkh, amount] (:40-52);
redeemer NewBid = Constr 0 [bid] | Payout = Constr 1 [] (:78-82).
Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
import json as _json
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-123-plinth-template-auction"
TAG = "cu123"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

SELLER = bytes.fromhex("5e" * 28)
POLICY = bytes.fromhex("77" * 28)
TOKEN = b"AUCT"
MIN_BID = 2_000_000
END = 10_000
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu123.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"AuctionSeller": SELLER.hex(), "AuctionPolicy": POLICY.hex(),
                "AuctionToken": TOKEN.hex(), "AuctionMinBid": MIN_BID,
                "AuctionEnd": END}, f)

BIDDER1 = bytes.fromhex("b1" * 28)
BIDDER2 = bytes.fromhex("b2" * 28)
STRANGER = bytes.fromhex("3c" * 28)
SH = bytes.fromhex("dd" * 28)
STAKE = bytes.fromhex("ab" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
BADDR = b"addr_bidder1"


def bid(pkh, amt, addr=BADDR):
    return C.Constr(0, (C.b(addr), C.b(pkh), C.i(amt)))


def just(b):
    return C.Constr(0, (b,))


NOTHING = C.Constr(1, ())


def val(lovelace, tokens=0, extra=()):
    ents = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if tokens or extra:
        inner = []
        if tokens:
            inner.append((C.b(TOKEN), C.i(tokens)))
        ents.append((C.b(POLICY), C.Map(tuple(inner))))
        for pol, name, q in extra:
            ents.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(ents))


SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))


def key_addr(pkh, stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE),)),))) if stake else C.nothing()
    return C.Constr(0, (C.pubkey_credential(pkh), st))


def script_cred_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def out(addr, value, datum=NO_DATUM):
    return C.Constr(0, (addr, value, datum, C.nothing()))


NEG = C.Constr(0, ())
POS = C.pos_inf()


def fin(t):
    return C.finite(t)


def iv(lo=NEG, lo_c=True, hi=POS, hi_c=True):
    return C.Constr(0, (C.bound(lo, lo_c), C.bound(hi, hi_c)))


OWN_REF = C.tx_out_ref(TXID, 0)


def actx(redeemer, datum, outs, validity, own_ref=(TXID, 0), inputs=None, purpose=None, datum_none=False):
    own_in = C.Constr(0, (OWN_REF, out(SCRIPT_ADDR, val(10_000_000, 1), inline(datum if datum is not None else NOTHING))))
    info = C.tx_info(inputs=inputs if inputs is not None else [own_in],
                     outputs=list(outs), validity=validity)
    sd = None if datum_none else datum
    si = purpose if purpose is not None else C.spending_script_info(own_ref[0], own_ref[1], sd)
    return C.script_context(info, redeemer, si)


def NEWBID(b):
    return C.Constr(0, (b,))


PAYOUT = C.Constr(1, ())
B_MIN = bid(BIDDER1, MIN_BID)
B_3M = bid(BIDDER1, 3_000_000)
B_4M = bid(BIDDER2, 4_000_000)
B_5M = bid(BIDDER1, 5_000_000)
EARLY = iv(hi=fin(5000))
CONT = lambda b, **kw: out(SCRIPT_ADDR, val(b.fields[2].value, kw.get("tokens", 1), kw.get("extra", ())), inline(just(kw.get("dbid", b))))
REFUND = lambda pkh, amt: out(key_addr(pkh), val(amt))
LATE = iv(lo=fin(END))
SELLER_PAID = lambda amt: out(key_addr(SELLER), val(amt))
BIDDER_ASSET = lambda who: out(key_addr(who), val(1_500_000, 1))

cases = [
    ("acc-first-bid-at-min", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], EARLY), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:133-135 first bid >= apMinBid, :156-179 one continuing output
    ("acc-first-bid-above-min", actx(NEWBID(B_3M), NOTHING, [CONT(B_3M)], EARLY), NOTHING, NEWBID(B_3M), "accept", "accept"),  # AuctionValidator.hs:135 amt >= apMinBid
    ("acc-later-bid-higher-with-refund", actx(NEWBID(B_4M), just(B_3M), [REFUND(BIDDER1, 3_000_000), CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "accept", "accept"),  # AuctionValidator.hs:134,139-149 strictly higher, previous bidder refunded
    ("acc-bid-upper-bound-exactly-end-closed", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], iv(hi=fin(END), hi_c=True)), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:137 to endTime contains the range
    ("acc-bid-upper-bound-exactly-end-open", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], iv(hi=fin(END), hi_c=False)), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:137 closure is unread
    ("acc-bid-upper-bound-neg-inf", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], iv(hi=NEG)), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:137 a NegInf upper bound is contained
    ("acc-bid-refund-output-with-staking-part-and-extra-assets", actx(NEWBID(B_4M), just(B_3M), [out(key_addr(BIDDER1, stake=True), val(3_000_000, 5, extra=[(SH, b"x", 3)])), CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "accept", "accept"),  # AuctionValidator.hs:144-145 toPubKeyHash ignores staking, lovelaceValueOf ignores tokens
    ("acc-bid-continuing-datum-bid-addr-differs", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN, dbid=bid(BIDDER1, MIN_BID, addr=b"other"))], EARLY), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:54-60 Eq ignores bAddr
    ("acc-bid-continuing-output-extra-assets", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN, extra=[(SH, b"y", 9)])], EARLY), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:176-178 only lovelace and the auctioned token are measured
    ("acc-bid-other-outputs-elsewhere", actx(NEWBID(B_MIN), NOTHING, [out(key_addr(STRANGER), val(7_000_000)), CONT(B_MIN), out(script_cred_addr(bytes.fromhex("ee" * 28)), val(1_000_000))], EARLY), NOTHING, NEWBID(B_MIN), "accept", "accept"),  # AuctionValidator.hs:157-158 only own-address outputs are continuing
    ("rej-bid-below-min", actx(NEWBID(bid(BIDDER1, MIN_BID - 1)), NOTHING, [CONT(bid(BIDDER1, MIN_BID - 1))], EARLY), NOTHING, NEWBID(bid(BIDDER1, MIN_BID - 1)), "reject", "reject"),  # AuctionValidator.hs:135 below apMinBid
    ("rej-bid-equal-to-highest", actx(NEWBID(B_3M), just(B_3M), [REFUND(BIDDER1, 3_000_000), CONT(B_3M)], EARLY), just(B_3M), NEWBID(B_3M), "reject", "reject"),  # AuctionValidator.hs:134 amt > amt' is strict
    ("rej-bid-lower-than-highest", actx(NEWBID(bid(BIDDER2, 2_500_000)), just(B_3M), [REFUND(BIDDER1, 3_000_000), CONT(bid(BIDDER2, 2_500_000))], EARLY), just(B_3M), NEWBID(bid(BIDDER2, 2_500_000)), "reject", "reject"),  # AuctionValidator.hs:134
    ("rej-bid-too-late", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], iv(hi=fin(END + 1))), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:137 upper bound after endTime
    ("rej-bid-upper-bound-pos-inf", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], iv()), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:137 a PosInf upper bound is not contained in to endTime
    ("rej-bid-no-refund", actx(NEWBID(B_4M), just(B_3M), [CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "reject", "reject"),  # AuctionValidator.hs:149 Not found: refund output
    ("rej-bid-refund-wrong-amount", actx(NEWBID(B_4M), just(B_3M), [REFUND(BIDDER1, 3_000_001), CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "reject", "reject"),  # AuctionValidator.hs:145 lovelace must equal the previous bid
    ("rej-bid-refund-to-wrong-key", actx(NEWBID(B_4M), just(B_3M), [REFUND(STRANGER, 3_000_000), CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "reject", "reject"),  # AuctionValidator.hs:144 refund to the previous bidder's key
    ("rej-bid-refund-to-script-credential-same-hash", actx(NEWBID(B_4M), just(B_3M), [out(script_cred_addr(BIDDER1), val(3_000_000)), CONT(B_4M)], EARLY), just(B_3M), NEWBID(B_4M), "reject", "reject"),  # AuctionValidator.hs:144 toPubKeyHash is Nothing for a script credential
    ("rej-bid-no-continuing-output", actx(NEWBID(B_MIN), NOTHING, [], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:180-184 Expected exactly one continuing output
    ("rej-bid-two-continuing-outputs", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN), CONT(B_MIN)], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:180-184 two continuing outputs
    ("rej-bid-continuing-datum-nothing", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID, 1), inline(NOTHING))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:165-166 expected Just Bid, got Nothing
    ("rej-bid-continuing-datum-other-bidder", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN, dbid=bid(BIDDER2, MIN_BID))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:56-58,164 bPkh differs
    ("rej-bid-continuing-datum-other-amount", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN, dbid=bid(BIDDER1, MIN_BID + 1))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:59-60,164 bAmount differs
    ("rej-bid-continuing-datum-hash", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID, 1), C.Constr(1, (C.b(bytes.fromhex("11" * 32)),)))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:169-170 Expected OutputDatum, got OutputDatumHash
    ("rej-bid-continuing-no-datum", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID, 1), NO_DATUM)], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:171-172 Expected OutputDatum, got NoOutputDatum
    ("rej-bid-continuing-datum-undecodable", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID, 1), inline(C.i(7)))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:167-168 Failed to decode output datum
    ("rej-bid-continuing-lovelace-wrong", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID + 1, 1), inline(just(B_MIN)))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:177 lovelace must equal bAmount
    ("rej-bid-continuing-lacks-token", actx(NEWBID(B_MIN), NOTHING, [out(SCRIPT_ADDR, val(MIN_BID), inline(just(B_MIN)))], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:178 the auctioned token must be held
    ("rej-bid-continuing-token-quantity-two", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN, tokens=2)], EARLY), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:178 valueOf == 1 is exact
    ("rej-bid-own-input-missing", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], EARLY, own_ref=(TXID2, 3)), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:157 getContinuingOutputs needs the own input
    ("rej-redeemer-bid-malformed", actx(C.Constr(0, (C.Constr(0, (C.b(BADDR), C.b(BIDDER1))),)), NOTHING, [CONT(B_MIN)], EARLY), NOTHING, C.Constr(0, (C.Constr(0, (C.b(BADDR), C.b(BIDDER1))),)), "reject", "reject"),  # AuctionValidator.hs:78-82 fromBuiltinData fails on a two-field Bid: Failed to parse AuctionRedeemer
    ("rej-redeemer-unknown-tag", actx(C.Constr(2, ()), NOTHING, [CONT(B_MIN)], EARLY), NOTHING, C.Constr(2, ()), "reject", "reject"),  # AuctionValidator.hs:78-82 only NewBid 0 and Payout 1
    ("rej-datum-malformed", actx(NEWBID(B_MIN), C.i(5), [CONT(B_MIN)], EARLY), C.i(5), NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:65 Failed to parse AuctionDatum
    ("rej-datum-missing", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], EARLY, datum_none=True), None, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:103-109 Expected SpendingScript with datum
    ("rej-minting-purpose", actx(NEWBID(B_MIN), NOTHING, [CONT(B_MIN)], EARLY, purpose=C.minting_script_info(bytes([5]) * 28)), NOTHING, NEWBID(B_MIN), "reject", "reject"),  # AuctionValidator.hs:109 Expected SpendingScript with datum
    ("acc-payout-no-bid-asset-to-seller", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 1))], LATE), NOTHING, PAYOUT, "accept", "accept"),  # AuctionValidator.hs:186,189-190,203-205 no bid: the asset goes to the seller
    ("acc-payout-with-bid", actx(PAYOUT, just(B_5M), [SELLER_PAID(5_000_000), BIDDER_ASSET(BIDDER1)], LATE), just(B_5M), PAYOUT, "accept", "accept"),  # AuctionValidator.hs:188-214 seller paid the bid, bidder gets the asset
    ("acc-payout-lower-bound-exactly-end-open", actx(PAYOUT, just(B_5M), [SELLER_PAID(5_000_000), BIDDER_ASSET(BIDDER1)], iv(lo=fin(END), lo_c=False)), just(B_5M), PAYOUT, "accept", "accept"),  # AuctionValidator.hs:186 closure is unread
    ("acc-payout-lower-bound-after-end", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 1))], iv(lo=fin(END + 500))), NOTHING, PAYOUT, "accept", "accept"),  # AuctionValidator.hs:186 from endTime contains the range
    ("acc-payout-lower-bound-pos-inf", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 1))], iv(lo=POS)), NOTHING, PAYOUT, "accept", "accept"),  # AuctionValidator.hs:186 a PosInf lower bound is contained
    ("acc-payout-seller-output-extra-assets-and-staking", actx(PAYOUT, just(B_5M), [out(key_addr(SELLER, stake=True), val(5_000_000, 0, extra=[(SH, b"z", 4)])), BIDDER_ASSET(BIDDER1)], LATE), just(B_5M), PAYOUT, "accept", "accept"),  # AuctionValidator.hs:194-195 toPubKeyHash ignores staking, lovelaceValueOf ignores tokens
    ("acc-payout-bidder-output-with-staking-part", actx(PAYOUT, just(B_5M), [SELLER_PAID(5_000_000), out(key_addr(BIDDER1, stake=True), val(1_500_000, 1))], LATE), just(B_5M), PAYOUT, "accept", "accept"),  # AuctionValidator.hs:209-210
    ("rej-payout-too-early", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 1))], iv(lo=fin(END - 1))), NOTHING, PAYOUT, "reject", "reject"),  # AuctionValidator.hs:186 lower bound before endTime
    ("rej-payout-lower-bound-neg-inf", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 1))], iv()), NOTHING, PAYOUT, "reject", "reject"),  # AuctionValidator.hs:186 a NegInf lower bound is not contained in from endTime
    ("rej-payout-seller-paid-wrong-amount", actx(PAYOUT, just(B_5M), [SELLER_PAID(4_999_999), BIDDER_ASSET(BIDDER1)], LATE), just(B_5M), PAYOUT, "reject", "reject"),  # AuctionValidator.hs:195,199 Not found: Output paid to seller
    ("rej-payout-seller-not-paid", actx(PAYOUT, just(B_5M), [BIDDER_ASSET(BIDDER1)], LATE), just(B_5M), PAYOUT, "reject", "reject"),  # AuctionValidator.hs:192-199 no output to the seller
    ("rej-payout-seller-paid-via-script-credential", actx(PAYOUT, just(B_5M), [out(script_cred_addr(SELLER), val(5_000_000)), BIDDER_ASSET(BIDDER1)], LATE), just(B_5M), PAYOUT, "reject", "reject"),  # AuctionValidator.hs:194 toPubKeyHash is Nothing for a script credential
    ("rej-payout-bidder-gets-no-asset", actx(PAYOUT, just(B_5M), [SELLER_PAID(5_000_000), out(key_addr(BIDDER1), val(1_500_000))], LATE), just(B_5M), PAYOUT, "reject", "reject"),  # AuctionValidator.hs:210,214 Not found: Output paid to highest bidder
    ("rej-payout-asset-to-seller-when-bid-exists", actx(PAYOUT, just(B_5M), [out(key_addr(SELLER), val(5_000_000, 1))], LATE), just(B_5M), PAYOUT, "reject", "reject"),  # AuctionValidator.hs:206 with a bid the bidder gets the asset
    ("rej-payout-no-bid-asset-to-stranger", actx(PAYOUT, NOTHING, [out(key_addr(STRANGER), val(1_500_000, 1))], LATE), NOTHING, PAYOUT, "reject", "reject"),  # AuctionValidator.hs:205,209 no bid: the seller is the receiver
    ("rej-payout-asset-quantity-two", actx(PAYOUT, NOTHING, [out(key_addr(SELLER), val(1_500_000, 2))], LATE), NOTHING, PAYOUT, "reject", "reject"),  # AuctionValidator.hs:210 valueOf == 1 is exact
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
