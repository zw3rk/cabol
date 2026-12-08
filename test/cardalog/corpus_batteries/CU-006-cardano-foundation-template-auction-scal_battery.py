# PROVENANCE (lane w3d3-cardalog, mechanically checked):
#   unit: CU-006-cardano-foundation-template-auction-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : auction/fullstack/scalus/Auction.scala
#   fetched blob sha: b079f78ab25e857ee71e0b60283f20a576c376c5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc (== SOURCE.md / .clog header)
# DEPLOYMENT (lane w3d3-cardalog): the source validator is parameterised over
# the one-shot TxOutRef (Auction.scala:104-112, DataParameterizedValidator).
# The battery instantiates the one-shot UTxO bb..bb:5. `:- param(one_shot, data)`
# is bound from this sidecar (SUB-PARAM-1; deployment configuration, never
# source literals).
# (CU-006-cardano-foundation-template-auction-scal.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: indexed tx_input/tx_output,
# decode_data whole-address equality, out_value_data/map_entry NFT sums, tx_mint).
# WIRE SHAPE (verified row-by-row against the fetched original
# Auction.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: Auction.scala:34-41 KIND Datum { seller: PubKeyHash, highestBidder: Option[PubKeyHash], highestBid: BigInt, auctionEndTime: PosixTime, itemId: ByteString } (Constr tag 0 arity 5)
#   redeemer: Auction.scala:57-93 KIND data Action = Start { itemId, seller, startingBid, auctionEndTime } | Bid { amount, bidder, inputIdx, outputIdx, refundOutputIdx } | End { inputIdx, sellerOutputIdx, winnerOutputIdx } (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=5)|int|none @ Auction.scala:34-41
# WIRE-REDEEMER: Constr(tags=0;arity=4)|Constr(tags=1;arity=5)|Constr(tags=2;arity=3)|Constr(tags=3;arity=0)|int @ Auction.scala:57-93
#   row 1: Auction.scala:117-255 (bid over starting bid: first bidder, no refund)
#   row 2: Auction.scala:236-252 (bid outbids BIDA, exact refund at output 1)
#   row 3: Auction.scala:199,244 (bid refund output first, continuing output second)
#   row 4: Auction.scala:119-120 (bid spent input at index 1 behind a foreign input)
#   row 5: Auction.scala:253-255 (bid refund index ignored without a previous bidder)
#   row 6: Auction.scala:231-234 (bid continuing lovelace exactly the bid amount)
#   row 7: Auction.scala:109 (bid spending datum absent, inline datum drives)
#   row 8: Auction.scala:109 (bid spending datum is an unrelated integer)
#   row 9: Auction.scala:240-243 (bid refund missing: refund index -1 with a previous bidder)
#   row 10: Auction.scala:244 (bid refund index out of range)
#   row 11: Auction.scala:249-252 (bid refund one lovelace too high)
#   row 12: Auction.scala:249-252 (bid refund one lovelace too low)
#   row 13: Auction.scala:245-248 (bid refund to the wrong key)
#   row 14: Auction.scala:246 (bid refund address carries a stake credential)
#   row 15: Auction.scala:245-252 (bid refund index points at the continuing output)
#   row 16: Auction.scala:199 (bid continuing output index out of range)
#   row 17: Auction.scala:202-205 (bid continuing output at another script hash)
#   row 18: Auction.scala:203 (bid continuing output carries a stake credential)
#   row 19: Auction.scala:202-205 (bid continuing output at a key address)
#   row 20: Auction.scala:207-209 (bid continuing output without datum)
#   row 21: Auction.scala:207-209 (bid continuing output with a datum hash)
#   row 22: Auction.scala:212-222 (bid continuing datum names another bidder)
#   row 23: Auction.scala:214 (bid continuing datum keeps no bidder)
#   row 24: Auction.scala:215 (bid continuing datum records another amount)
#   row 25: Auction.scala:213 (bid continuing datum changes the seller)
#   row 26: Auction.scala:216 (bid continuing datum changes the end time)
#   row 27: Auction.scala:217 (bid continuing datum changes the item id)
#   row 28: Auction.scala:208 (bid continuing datum is an integer)
#   row 29: Auction.scala:225-228 (bid continuing output lacks the auction NFT)
#   row 30: Auction.scala:226 (bid continuing output holds two auction NFTs)
#   row 31: Auction.scala:226 (bid continuing output holds another token name of the policy)
#   row 32: Auction.scala:231-234 (bid continuing lovelace below the bid amount)
#   row 33: Auction.scala:181-184 (bid bidder did not sign)
#   row 34: Auction.scala:181-184 (bid no signers)
#   row 35: Auction.scala:187-190 (bid seller bids on own auction)
#   row 36: Auction.scala:193-196 (bid amount equals the highest bid)
#   row 37: Auction.scala:193-196 (bid amount below the highest bid)
#   row 38: Auction.scala:175-178 (bid validity entirely after the end time)
#   row 39: Auction.scala:175-178 (bid validity straddles the end time)
#   row 40: Auction.scala:119 (bid input index out of range)
#   row 41: Auction.scala:120 (bid input index points at a foreign input)
#   row 42: Auction.scala:122-130 (bid spent input sits at a key address)
#   row 43: Auction.scala:126,130 (bid spent input carries no inline datum)
#   row 44: Auction.scala:34-41 (bid spent input datum has four fields)
#   row 45: Auction.scala:159-160 (start redeemer in a spend)
#   row 46: Auction.scala:57-93 (redeemer tag 3)
#   row 47: Auction.scala:116 (integer redeemer)
#   row 48: Auction.scala:286-340 (end winner: NFT to winner, seller paid with id tag)
#   row 49: Auction.scala:323-326 (end winner: seller paid more than the bid, indices swapped)
#   row 50: Auction.scala:144-145 (end winner: foreign input and spent input at index 1)
#   row 51: Auction.scala:276-284 (end winner: second input at the script address holds no NFT)
#   row 52: Auction.scala:277 (end winner: NFT of the same policy at another script address ignored)
#   row 53: Auction.scala:299-315 (end winner: winner output holds extra lovelace)
#   row 54: Auction.scala:342-365 (end no bids: item back to the seller, seller signed)
#   row 55: Auction.scala:342-365 (end no bids: winner index ignored)
#   row 56: Auction.scala:268-271 (end winner: validity before the end time)
#   row 57: Auction.scala:268-271 (end no bids: validity before the end time)
#   row 58: Auction.scala:281-284 (end winner: two auction NFTs spent at the script address)
#   row 59: Auction.scala:289-292 (end winner: datum names the seller as winner)
#   row 60: Auction.scala:295-298 (end winner: winner index -1)
#   row 61: Auction.scala:299 (end winner: winner index out of range)
#   row 62: Auction.scala:300-303 (end winner: NFT sent to another key)
#   row 63: Auction.scala:301 (end winner: winner address carries a stake credential)
#   row 64: Auction.scala:308-315 (end winner: winner output has no NFT)
#   row 65: Auction.scala:306-311 (end winner: winner output bundles two NFTs)
#   row 66: Auction.scala:312-315 (end winner: winner output holds another item of the policy)
#   row 67: Auction.scala:318 (end winner: seller index out of range)
#   row 68: Auction.scala:319-322 (end winner: seller payout to another key)
#   row 69: Auction.scala:323-326 (end winner: seller payout one lovelace short)
#   row 70: Auction.scala:334-336 (end winner: seller payout without the id datum)
#   row 71: Auction.scala:334-336 (end winner: seller payout with a datum hash)
#   row 72: Auction.scala:337-340 (end winner: seller payout tagged with another hash)
#   row 73: Auction.scala:337-340 (end winner: seller payout tag is an integer)
#   row 74: Auction.scala:345-348 (end no bids: seller did not sign)
#   row 75: Auction.scala:351-354 (end no bids: item sent to another key)
#   row 76: Auction.scala:358-361 (end no bids: seller output has no NFT)
#   row 77: Auction.scala:356-361 (end no bids: seller output bundles two NFTs)
#   row 78: Auction.scala:362-365 (end no bids: seller output holds another item of the policy)
#   row 79: Auction.scala:145 (end: spent input index points at a foreign input)
#   row 80: Auction.scala:151,155 (end: spent input carries no inline datum)
#   row 81: Auction.scala:105 (bid in a rewarding context)
#   row 82: Auction.scala:105 (bid in a certifying context)
#   row 83: Auction.scala:376-455 (start mint: one-shot spent, seller signed, one NFT, one script output)
#   row 84: Auction.scala:457-466 (burn mint: every amount of the policy negative)
#   row 85: Auction.scala:399-402 (start mint: seller did not sign)
#   row 86: Auction.scala:410-413 (start mint: two NFTs minted)
#   row 87: Auction.scala:463-466 (burn mint: a positive amount among the policy tokens)
#   row 88: Auction.scala:394 (start mint: one-shot ref not spent)
#   row 89: Auction.scala:424 (start mint: starting bid zero)
#   row 90: Auction.scala:418 (start mint: validity after the end time)
#   row 91: Auction.scala:410-413 (start mint: wrong token name minted)
#   row 92: Auction.scala:429-433 (start mint: two script outputs)
#   row 93: Auction.scala:429-431 (start mint: script output carries a stake credential)
#   row 94: Auction.scala:449-452 (start mint: script output datum names a bidder)
#   row 95: Auction.scala:455 (start mint: script output has no inline datum)
#   row 96: Auction.scala:437 (start mint: script output lacks the NFT)
#   row 97: Auction.scala:457-466 (burn mint: foreign positive alongside own burn)
#   row 98: Auction.scala:457-466 (burn mint: empty mint)
#   row 99: Auction.scala:377-381 (burn mint: Bid redeemer with a positive mint)
#!/usr/bin/env python3
"""Battery CU-006 auction-scalus (CardaLog Wave 3d-3 open-world rewrite, FAITHFUL).

Oracle: pinned original Auction.scala @ cbc86fc5, object AuctionValidator
(DataParameterizedValidator, :104-105). Its spend handler (:107-365) reads
the auction state from the INLINE datum of the spent input selected by
the redeemer's input index (:119-130), not from the spending datum
(:109); Action = Start | Bid | End is Constr 0 / 1 / 2 with four / five /
three fields (:57-93) and the datum is Constr 0 with five fields whose
Option[PubKeyHash] bidder is Some = Constr 0 / None = Constr 1 (:34-41).
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
The artifact has two entry clauses: the spend handler and the mint handler (START mints
the auction NFT, any other action may only burn, :367-466). The instance's
one-shot parameter is the TxOutRef (bb..bb, 5) bound from the --params sidecar. The interval helpers isEntirelyBefore
and isEntirelyAfter are library code, not part of the pinned source, so
rows keep every validity bound well clear of the end time and none uses
an open-ended interval. Purposes the original does not handle reject
through the Validator trait defaults.
"""
import hashlib, os, sys
import json as _json
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-006-cardano-foundation-template-auction-scal"
TAG = "cu006"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SELLER = bytes([0x11]) * 28
BIDA = bytes([0x22]) * 28
BIDB = bytes([0x33]) * 28
SCRIPT = bytes([0x55]) * 28      # the auction script hash is also the NFT policy
SCRIPT2 = bytes([0x56]) * 28
STAKE = bytes([0x66]) * 28
FPOL = bytes([0x77]) * 28        # a foreign mint policy
ITEM = b"nft-1"
ITEM2 = b"nft-2"
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
E = 1753939940000

def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))

def script_addr(h=SCRIPT, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))

def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    pols = {}
    for pol, name, q in assets:
        pols.setdefault(pol, []).append((C.b(name), C.i(q)))
    for pol, toks in pols.items():
        pairs.append((C.b(pol), C.Map(tuple(toks))))
    return C.Map(tuple(pairs))

NO_DATUM = C.Constr(0, ())

def inline(d):
    return C.Constr(2, (d,))

def txout(addr, lovelace, assets=(), datum=NO_DATUM):
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))

def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))

def DT(seller=SELLER, bidder=None, bid=3_000_000, end=E, item=ITEM):
    opt = C.Constr(1, ()) if bidder is None else C.Constr(0, (C.b(bidder),))
    return C.Constr(0, (C.b(seller), opt, C.i(bid), C.i(end), C.b(item)))

def iv(lo, hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), False)))

BIDV = iv(E - 800000, E - 799700)
ENDV = iv(E + 87000, E + 87300)
EARLYV = iv(E - 1_000_000, E - 999_700)

def START(item=ITEM, seller=SELLER, bid=3_000_000, end=E):
    return C.Constr(0, (C.b(item), C.b(seller), C.i(bid), C.i(end)))

def BID(amt, bidder, ii=0, oi=0, ri=-1):
    return C.Constr(1, (C.i(amt), C.b(bidder), C.i(ii), C.i(oi), C.i(ri)))

def END(ii=0, si=0, wi=-1):
    return C.Constr(2, (C.i(ii), C.i(si), C.i(wi)))

NFT = ((SCRIPT, ITEM, 1),)
MIXED_BURN = C.Map((
    (C.b(SCRIPT), C.Map(((C.b(ITEM), C.i(-1)),))),
    (C.b(FPOL), C.Map(((C.b(b"foreign"), C.i(3)),))),
))

def own(dt, assets=NFT, addr=None, lovelace=None, datum=None, txid=TXID, idx=0):
    ll = lovelace if lovelace is not None else dt.fields[2].value
    return txin(txid, idx, txout(script_addr() if addr is None else addr, ll, assets,
                                 inline(dt) if datum is None else datum))

def other(txid=TXID2, idx=3, addr=None, assets=(), lovelace=8_000_000):
    return txin(txid, idx, txout(key_addr(BIDB) if addr is None else addr, lovelace, assets))

def spend(redeemer, ins, outputs, signers=(), validity=BIDV, sdatum="auto", purpose=None, mint=None):
    info = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers), validity=validity, mint=mint)
    if sdatum == "auto":
        sdatum = ins[0].fields[1].fields[2].fields[0] if ins and ins[0].fields[1].fields[2].tag == 2 else None
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, sdatum)
    return C.script_context(info, redeemer, si)

def cont(dt, lovelace, assets=NFT, addr=None, datum=None):
    return txout(script_addr() if addr is None else addr, lovelace, assets,
                 inline(dt) if datum is None else datum)

def pay(pkh, lovelace, assets=(), stake=None, datum=NO_DATUM):
    return txout(key_addr(pkh, stake), lovelace, assets, datum)

TAGD = inline(C.b(SCRIPT))
D0 = DT()                                      # no bids yet
DA = DT(bidder=BIDA, bid=5_000_000)            # BIDA leads with 5 ada
NB = DT(bidder=BIDB, bid=6_000_000)            # BIDB opens over the starting bid
NB2 = DT(bidder=BIDB, bid=9_000_000)           # BIDB outbids BIDA
MINTPOL = C.minting_script_info(SCRIPT)

cases = [
    ("bid over starting bid: first bidder, no refund", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "accept", "accept"),  # Auction.scala:117-255 first bid
    ("bid outbids BIDA, exact refund at output 1", spend(BID(9_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 5_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 1), "accept", "accept"),  # Auction.scala:236-252 refund at refundOutputIdx
    ("bid refund output first, continuing output second", spend(BID(9_000_000, BIDB, 0, 1, 0), [own(DA)], [pay(BIDA, 5_000_000), cont(NB2, 9_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 1, 0), "accept", "accept"),  # Auction.scala:199,244 outputs.at indices
    ("bid spent input at index 1 behind a foreign input", spend(BID(6_000_000, BIDB, 1, 0, -1), [other(), own(D0)], [cont(NB, 6_000_000)], [BIDB], sdatum=D0), D0, BID(6_000_000, BIDB, 1, 0, -1), "accept", "accept"),  # Auction.scala:119-120 inputs.at(inputIdx)
    ("bid refund index ignored without a previous bidder", spend(BID(6_000_000, BIDB, 0, 0, 7), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, 7), "accept", "accept"),  # Auction.scala:253-255 None branch
    ("bid continuing lovelace exactly the bid amount", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0, lovelace=1_000_000)], [cont(NB, 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "accept", "accept"),  # Auction.scala:231-234 lovelace >= bid
    ("bid spending datum absent, inline datum drives", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], sdatum=None), None, BID(6_000_000, BIDB, 0, 0, -1), "accept", "accept"),  # Auction.scala:109 spending datum unused
    ("bid spending datum is an unrelated integer", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], sdatum=C.i(0)), C.i(0), BID(6_000_000, BIDB, 0, 0, -1), "accept", "accept"),  # Auction.scala:109 spending datum unused
    ("bid refund missing: refund index -1 with a previous bidder", spend(BID(9_000_000, BIDB, 0, 0, -1), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 5_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:240-243 refund index required
    ("bid refund index out of range", spend(BID(9_000_000, BIDB, 0, 0, 5), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 5_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 5), "reject", "reject"),  # Auction.scala:244 outputs.at out of range
    ("bid refund one lovelace too high", spend(BID(9_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 5_000_001)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 1), "reject", "reject"),  # Auction.scala:249-252 getLovelace === highestBid
    ("bid refund one lovelace too low", spend(BID(9_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 4_999_999)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 1), "reject", "reject"),  # Auction.scala:249-252 getLovelace === highestBid
    ("bid refund to the wrong key", spend(BID(9_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(NB2, 9_000_000), pay(SELLER, 5_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 1), "reject", "reject"),  # Auction.scala:245-248 refund address
    ("bid refund address carries a stake credential", spend(BID(9_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(NB2, 9_000_000), pay(BIDA, 5_000_000, stake=STAKE)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 1), "reject", "reject"),  # Auction.scala:246 Address.fromPubKeyHash has no stake part
    ("bid refund index points at the continuing output", spend(BID(9_000_000, BIDB, 0, 0, 0), [own(DA)], [cont(NB2, 9_000_000)], [BIDB]), DA, BID(9_000_000, BIDB, 0, 0, 0), "reject", "reject"),  # Auction.scala:245-252 refund output is a script output
    ("bid continuing output index out of range", spend(BID(6_000_000, BIDB, 0, 4, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 4, -1), "reject", "reject"),  # Auction.scala:199 outputs.at out of range
    ("bid continuing output at another script hash", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, addr=script_addr(SCRIPT2))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:202-205 same script address
    ("bid continuing output carries a stake credential", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, addr=script_addr(stake=STAKE))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:203 Address.fromScriptHash has no stake part
    ("bid continuing output at a key address", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, addr=key_addr(BIDB))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:202-205 script credential required
    ("bid continuing output without datum", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, datum=NO_DATUM)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:207-209 inline datum required
    ("bid continuing output with a datum hash", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, datum=C.Constr(1, (C.b(bytes(32)),)))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:207-209 inline datum required
    ("bid continuing datum names another bidder", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bidder=BIDA, bid=6_000_000), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:212-222 highestBidder = Some(bidder)
    ("bid continuing datum keeps no bidder", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bid=6_000_000), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:214 highestBidder = Some(bidder)
    ("bid continuing datum records another amount", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bidder=BIDB, bid=6_000_001), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:215 highestBid = bidAmount
    ("bid continuing datum changes the seller", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(seller=BIDA, bidder=BIDB, bid=6_000_000), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:213 seller unchanged
    ("bid continuing datum changes the end time", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bidder=BIDB, bid=6_000_000, end=E + 1), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:216 auctionEndTime unchanged
    ("bid continuing datum changes the item id", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bidder=BIDB, bid=6_000_000, item=ITEM2), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:217 itemId unchanged
    ("bid continuing datum is an integer", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(C.i(7), 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:208 .to[Datum] decode
    ("bid continuing output lacks the auction NFT", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, ())], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:225-228 quantityOf === 1
    ("bid continuing output holds two auction NFTs", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, ((SCRIPT, ITEM, 2),))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:226 quantityOf === 1 exactly
    ("bid continuing output holds another token name of the policy", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000, ((SCRIPT, ITEM2, 1),))], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:226 quantityOf(scriptHash, itemId)
    ("bid continuing lovelace below the bid amount", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 5_999_999)], [BIDB]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:231-234 lovelace >= bidAmount
    ("bid bidder did not sign", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDA]), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:181-184 isSignedBy(bidder)
    ("bid no signers", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], []), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:181-184 isSignedBy(bidder)
    ("bid seller bids on own auction", spend(BID(6_000_000, SELLER, 0, 0, -1), [own(D0)], [cont(DT(bidder=SELLER, bid=6_000_000), 6_000_000)], [SELLER]), D0, BID(6_000_000, SELLER, 0, 0, -1), "reject", "reject"),  # Auction.scala:187-190 bidder !== seller
    ("bid amount equals the highest bid", spend(BID(3_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(DT(bidder=BIDB, bid=3_000_000), 3_000_000)], [BIDB]), D0, BID(3_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:193-196 bidAmount > highestBid
    ("bid amount below the highest bid", spend(BID(4_000_000, BIDB, 0, 0, 1), [own(DA)], [cont(DT(bidder=BIDB, bid=4_000_000), 4_000_000), pay(BIDA, 5_000_000)], [BIDB]), DA, BID(4_000_000, BIDB, 0, 0, 1), "reject", "reject"),  # Auction.scala:193-196 bidAmount > highestBid
    ("bid validity entirely after the end time", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], validity=ENDV), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:175-178 isEntirelyBefore
    ("bid validity straddles the end time", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], validity=iv(E - 1_000_000, E + 1_000_000)), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:175-178 isEntirelyBefore
    ("bid input index out of range", spend(BID(6_000_000, BIDB, 5, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, BID(6_000_000, BIDB, 5, 0, -1), "reject", "reject"),  # Auction.scala:119 inputs.at out of range
    ("bid input index points at a foreign input", spend(BID(6_000_000, BIDB, 0, 0, -1), [other(), own(D0)], [cont(NB, 6_000_000)], [BIDB], sdatum=D0), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:120 outRef === txOutRef
    ("bid spent input sits at a key address", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0, addr=key_addr(SELLER))], [cont(NB, 6_000_000)], [BIDB], sdatum=D0), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:122-130 script credential required
    ("bid spent input carries no inline datum", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0, datum=NO_DATUM)], [cont(NB, 6_000_000)], [BIDB], sdatum=D0), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:126,130 inline datum required
    ("bid spent input datum has four fields", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0, datum=inline(C.Constr(0, D0.fields[:4])))], [cont(NB, 6_000_000)], [BIDB], sdatum=D0), D0, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:34-41 five-field Datum, decoded at :129
    ("start redeemer in a spend", spend(START(), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, START(), "reject", "reject"),  # Auction.scala:159-160 Start is mint-only
    ("redeemer tag 3", spend(C.Constr(3, ()), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, C.Constr(3, ()), "reject", "reject"),  # Auction.scala:57-93 no such Action
    ("integer redeemer", spend(C.i(1), [own(D0)], [cont(NB, 6_000_000)], [BIDB]), D0, C.i(1), "reject", "reject"),  # Auction.scala:116 redeemer.to[Action]
    ("end winner: NFT to winner, seller paid with id tag", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "accept", "accept"),  # Auction.scala:286-340 winner and seller legs
    ("end winner: seller paid more than the bid, indices swapped", spend(END(0, 0, 1), [own(DA)], [pay(SELLER, 7_000_000, datum=TAGD), pay(BIDA, 2_000_000, NFT)], [], validity=ENDV), DA, END(0, 0, 1), "accept", "accept"),  # Auction.scala:323-326 seller lovelace >= highestBid
    ("end winner: foreign input and spent input at index 1", spend(END(1, 1, 0), [other(), own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV, sdatum=DA), DA, END(1, 1, 0), "accept", "accept"),  # Auction.scala:144-145 inputs.at(inputIdx)
    ("end winner: second input at the script address holds no NFT", spend(END(0, 1, 0), [own(DA), txin(TXID2, 4, txout(script_addr(), 2_000_000, (), inline(C.i(0))))], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "accept", "accept"),  # Auction.scala:276-284 only NFTs are counted
    ("end winner: NFT of the same policy at another script address ignored", spend(END(0, 1, 0), [own(DA), txin(TXID2, 4, txout(script_addr(SCRIPT2), 2_000_000, NFT, inline(C.i(0))))], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "accept", "accept"),  # Auction.scala:277 address === scriptAddress filter
    ("end winner: winner output holds extra lovelace", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 20_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [BIDB], validity=ENDV), DA, END(0, 1, 0), "accept", "accept"),  # Auction.scala:299-315 only address and NFT checked
    ("end no bids: item back to the seller, seller signed", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000, NFT)], [SELLER], validity=ENDV), D0, END(0, 0, -1), "accept", "accept"),  # Auction.scala:342-365 no bids
    ("end no bids: winner index ignored", spend(END(0, 0, 99), [own(D0)], [pay(SELLER, 2_000_000, NFT)], [SELLER], validity=ENDV), D0, END(0, 0, 99), "accept", "accept"),  # Auction.scala:342-365 winnerOutputIdx unused
    ("end winner: validity before the end time", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=BIDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:268-271 isEntirelyAfter
    ("end no bids: validity before the end time", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000, NFT)], [SELLER], validity=BIDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:268-271 isEntirelyAfter
    ("end winner: two auction NFTs spent at the script address", spend(END(0, 1, 0), [own(DA), txin(TXID2, 4, txout(script_addr(), 2_000_000, ((SCRIPT, ITEM2, 1),), inline(DT(item=ITEM2))))], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:281-284 exactly one NFT spent
    ("end winner: datum names the seller as winner", spend(END(0, 1, 0), [own(DT(bidder=SELLER, bid=5_000_000))], [pay(SELLER, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DT(bidder=SELLER, bid=5_000_000), END(0, 1, 0), "reject", "reject"),  # Auction.scala:289-292 winner !== seller
    ("end winner: winner index -1", spend(END(0, 1, -1), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, -1), "reject", "reject"),  # Auction.scala:295-298 winnerOutputIdx >= 0
    ("end winner: winner index out of range", spend(END(0, 1, 6), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 6), "reject", "reject"),  # Auction.scala:299 outputs.at out of range
    ("end winner: NFT sent to another key", spend(END(0, 1, 0), [own(DA)], [pay(BIDB, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:300-303 winner address
    ("end winner: winner address carries a stake credential", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT, stake=STAKE), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:301 Address.fromPubKeyHash has no stake part
    ("end winner: winner output has no NFT", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:308-315 exactly one NFT
    ("end winner: winner output bundles two NFTs", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, ((SCRIPT, ITEM, 1), (SCRIPT, ITEM2, 1))), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:306-311 totalNftsInWinnerOutput === 1
    ("end winner: winner output holds another item of the policy", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, ((SCRIPT, ITEM2, 1),)), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:312-315 quantityOf(scriptHash, itemId)
    ("end winner: seller index out of range", spend(END(0, 8, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 8, 0), "reject", "reject"),  # Auction.scala:318 outputs.at out of range
    ("end winner: seller payout to another key", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(BIDB, 5_000_000, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:319-322 seller address
    ("end winner: seller payout one lovelace short", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 4_999_999, datum=TAGD)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:323-326 lovelace >= highestBid
    ("end winner: seller payout without the id datum", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000)], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:334-336 inline datum required
    ("end winner: seller payout with a datum hash", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=C.Constr(1, (C.b(bytes(32)),)))], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:334-336 inline datum required
    ("end winner: seller payout tagged with another hash", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=inline(C.b(SCRIPT2)))], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:337-340 datum == scriptHash.toData
    ("end winner: seller payout tag is an integer", spend(END(0, 1, 0), [own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=inline(C.i(1)))], [], validity=ENDV), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:337-340 datum == scriptHash.toData
    ("end no bids: seller did not sign", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000, NFT)], [BIDA], validity=ENDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:345-348 isSignedBy(seller)
    ("end no bids: item sent to another key", spend(END(0, 0, -1), [own(D0)], [pay(BIDA, 2_000_000, NFT)], [SELLER], validity=ENDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:351-354 seller address
    ("end no bids: seller output has no NFT", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000)], [SELLER], validity=ENDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:358-361 exactly one NFT
    ("end no bids: seller output bundles two NFTs", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000, ((SCRIPT, ITEM, 1), (SCRIPT, ITEM2, 1)))], [SELLER], validity=ENDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:356-361 totalNftsInSellerOutput === 1
    ("end no bids: seller output holds another item of the policy", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000, ((SCRIPT, ITEM2, 1),))], [SELLER], validity=ENDV), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:362-365 quantityOf(scriptHash, itemId)
    ("end: spent input index points at a foreign input", spend(END(0, 1, 0), [other(), own(DA)], [pay(BIDA, 2_000_000, NFT), pay(SELLER, 5_000_000, datum=TAGD)], [], validity=ENDV, sdatum=DA), DA, END(0, 1, 0), "reject", "reject"),  # Auction.scala:145 outRef === txOutRef
    ("end: spent input carries no inline datum", spend(END(0, 0, -1), [own(D0, datum=NO_DATUM)], [pay(SELLER, 2_000_000, NFT)], [SELLER], validity=ENDV, sdatum=D0), D0, END(0, 0, -1), "reject", "reject"),  # Auction.scala:151,155 inline datum required
    ("bid in a rewarding context", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], purpose=C.rewarding_script_info()), None, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:105 only spend and mint are handled
    ("bid in a certifying context", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], purpose=C.certifying_script_info()), None, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:105 only spend and mint are handled
    ("start mint: one-shot spent, seller signed, one NFT, one script output", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "accept", "accept"),  # Auction.scala:376-455 START mint handler accepts
    ("burn mint: every amount of the policy negative", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000)], [], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, -1)), None, END(0, 0, -1), "accept", "accept"),  # Auction.scala:457-466 handleBurn accepts negatives
    ("start mint: seller did not sign", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [BIDA], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:399-402 isSignedBy(seller)
    ("start mint: two NFTs minted", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 2)), None, START(), "reject", "reject"),  # Auction.scala:410-413 exactly one NFT
    ("burn mint: a positive amount among the policy tokens", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000)], [], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, END(0, 0, -1), "reject", "reject"),  # Auction.scala:463-466 burn needs negative amounts
    ("start mint: one-shot ref not spent", spend(START(), [txin(TXID, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:394 one-shot UTxO must be spent
    ("start mint: starting bid zero", spend(START(ITEM, SELLER, 0, E), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(DT(bid=0), 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(ITEM, SELLER, 0, E), "reject", "reject"),  # Auction.scala:424 starting bid must be positive
    ("start mint: validity after the end time", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [SELLER], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:418 end time must be in the future
    ("start mint: wrong token name minted", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM2, 1)), None, START(), "reject", "reject"),  # Auction.scala:410-413 minted name must be the item id
    ("start mint: two script outputs", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000), cont(D0, 3_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:429-433 exactly one output to the auction script
    ("start mint: script output carries a stake credential", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000, addr=script_addr(stake=STAKE))], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:429-431 Address.fromScriptHash has no stake part
    ("start mint: script output datum names a bidder", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(NB, 6_000_000)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:449-452 initial datum must be correct
    ("start mint: script output has no inline datum", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000, datum=NO_DATUM)], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:455 auction output must have inline datum
    ("start mint: script output lacks the NFT", spend(START(), [txin(TXID2, 5, txout(key_addr(SELLER), 10_000_000))], [cont(D0, 3_000_000, ())], [SELLER], validity=EARLYV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, START(), "reject", "reject"),  # Auction.scala:437 auction output must contain the minted NFT
    ("burn mint: foreign positive alongside own burn", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000)], [], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=MIXED_BURN), None, END(0, 0, -1), "accept", "accept"),  # Auction.scala:457-466 burn checks only this policy's tokens
    ("burn mint: empty mint", spend(END(0, 0, -1), [own(D0)], [pay(SELLER, 2_000_000)], [], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=None), None, END(0, 0, -1), "accept", "accept"),  # Auction.scala:457-466 forall over no tokens holds
    ("burn mint: Bid redeemer with a positive mint", spend(BID(6_000_000, BIDB, 0, 0, -1), [own(D0)], [cont(NB, 6_000_000)], [BIDB], validity=ENDV, sdatum=None, purpose=MINTPOL, mint=C.mint_value(SCRIPT, ITEM, 1)), None, BID(6_000_000, BIDB, 0, 0, -1), "reject", "reject"),  # Auction.scala:377-381 non-Start redeemers burn
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
