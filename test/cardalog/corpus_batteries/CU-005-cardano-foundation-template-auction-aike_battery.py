# PROVENANCE (lane w3d3-cardalog, mechanically checked):
#   unit: CU-005-cardano-foundation-template-auction-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : auction/onchain/aiken/validators/auction.ak
#   fetched blob sha: 3ebda981da467679191e6cd00028670f13f3906f (origin: github; bytes fetched at the pinned commit)
#   source sha256: eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da (== SOURCE.md / .clog header)
# WIRE SHAPE (verified row-by-row against the fetched original
# auction.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: auction.ak:21-30 KIND AuctionDatum { seller: ByteArray, highest_bidder: ByteArray, highest_bid: Int, expiration: Int, asset_policy: ByteArray, asset_name: ByteArray } (Constr tag 0 arity 6)
#   redeemer: auction.ak:32-36 KIND data Action = BID | WITHDRAW | END (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=5|6)|int|none @ auction.ak:21-30
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0)|Constr(tags=0;arity=1)|int @ auction.ak:32-36
#   row 1: auction.ak:114-173 (bid over sentinel: one continuing output, bidder signed)
#   row 2: auction.ak:145-157 (bid outbids BID1 with exact refund)
#   row 3: auction.ak:149-156 (bid refund output listed before continuing output)
#   row 4: auction.ak:159-173 (bid extra signer and extra output)
#   row 5: auction.ak:172 (bid continuing lovelace equals input lovelace non-decreasing)
#   row 6: auction.ak:94 (bid extra non-own input listed first)
#   row 7: auction.ak:131-141 (bid auction asset under another token name of the policy)
#   row 8: auction.ak:118 (bid script input with stake credential, output matches it)
#   row 9: auction.ak:145-157 (bid refund missing)
#   row 10: auction.ak:152-154 (bid refund lovelace one too high)
#   row 11: auction.ak:152-154 (bid refund lovelace one too low)
#   row 12: auction.ak:152 (bid refund to the wrong key)
#   row 13: auction.ak:152 (bid refund address carries a stake credential)
#   row 14: auction.ak:152 (bid refund is a script output of the same hash)
#   row 15: auction.ak:161 (bid new bid equals highest bid)
#   row 16: auction.ak:161 (bid new bid below highest bid)
#   row 17: auction.ak:162 (bid new bidder did not sign)
#   row 18: auction.ak:162 (bid no signers)
#   row 19: auction.ak:162 (bid empty-bytes new bidder)
#   row 20: auction.ak:121 (bid two continuing outputs)
#   row 21: auction.ak:121-122 (bid no continuing output)
#   row 22: auction.ak:126 (bid continuing output without datum)
#   row 23: auction.ak:126 (bid continuing output with datum hash)
#   row 24: auction.ak:127 (bid continuing datum has five fields)
#   row 25: auction.ak:127 (bid continuing datum is an integer)
#   row 26: auction.ak:163 (bid continuing datum changes the seller)
#   row 27: auction.ak:164 (bid continuing datum changes the asset policy)
#   row 28: auction.ak:165 (bid continuing datum changes the asset name)
#   row 29: auction.ak:169 (bid continuing datum changes the expiration)
#   row 30: auction.ak:137-141 (bid continuing output lacks the auction asset)
#   row 31: auction.ak:137-141 (bid continuing output holds another policy)
#   row 32: auction.ak:131-135 (bid spent input lacks the auction asset)
#   row 33: auction.ak:172 (bid continuing lovelace below input lovelace)
#   row 34: auction.ak:160 (bid validity entirely after expiration)
#   row 35: auction.ak:160 (bid validity straddles far past expiration)
#   row 36: auction.ak:94 (bid spent input absent from inputs)
#   row 37: auction.ak:98 (bid spend without datum)
#   row 38: auction.ak:21-30 (bid datum has five fields)
#   row 39: auction.ak:21-30 (bid datum is an integer)
#   row 40: auction.ak:179 (withdraw on a well-formed bid context)
#   row 41: auction.ak:179 (withdraw on a settlement context)
#   row 42: auction.ak:32-36 (redeemer tag 3)
#   row 43: auction.ak:32-36 (bid redeemer with a field)
#   row 44: auction.ak:32-36 (integer redeemer)
#   row 45: auction.ak:203-215 (end sentinel: item back to seller, seller signed)
#   row 46: auction.ak:216-237 (end winner: item to winner, seller paid, nobody signed)
#   row 47: auction.ak:217-229 (end winner: seller output listed first)
#   row 48: auction.ak:228 (end winner: seller overpaid)
#   row 49: auction.ak:222-223 (end winner: seller gets two outputs, first covers the bid)
#   row 50: auction.ak:225-226 (end winner: item output also carries extra lovelace)
#   row 51: auction.ak:214 (end sentinel: seller did not sign)
#   row 52: auction.ak:204-205 (end sentinel: item to another key)
#   row 53: auction.ak:205 (end sentinel: item address carries a stake credential)
#   row 54: auction.ak:210 (end sentinel: validity before expiration)
#   row 55: auction.ak:231 (end winner: validity before expiration)
#   row 56: auction.ak:225-226 (end winner: item to the seller instead)
#   row 57: auction.ak:227-228 (end winner: seller underpaid)
#   row 58: auction.ak:222 (end winner: no seller output)
#   row 59: auction.ak:222-228 (end winner: first seller output too small, second large)
#   row 60: auction.ak:225-226 (end winner: seller paid inside the item output)
#   row 61: auction.ak:201 (end winner: auction asset split over two outputs)
#   row 62: auction.ak:198 (end sentinel: no output holds the asset)
#   row 63: auction.ak:200 (end winner: continuing script output remains)
#   row 64: auction.ak:200,205 (end sentinel: item kept at the script address)
#   row 65: auction.ak:98 (end winner: datum-less spend)
#   row 66: auction.ak:94 (end: spent input absent from inputs)
#   row 67: auction.ak:245-247 (bid in a rewarding context)
#   row 68: auction.ak:245-247 (bid in a certifying context)
#   row 69: auction.ak:245-247 (bid in a voting context)
#   row 70: auction.ak:245-247 (bid in a proposing context)
#   row 71: auction.ak:43-82 (start: one script output, seller signed, no bidder)
#   row 72: auction.ak:53 (start: second asset-free script output rejected)
#   row 73: auction.ak:74 (start: seller did not sign)
#   row 74: auction.ak:75 (start: datum already names a bidder)
#   row 75: auction.ak:80 (start: validity after expiration)
#   row 76: auction.ak:67-71 (start: output lacks the auction asset)
#   row 77: auction.ak:76 (start: negative starting bid)
#   row 78: auction.ak:57 (start: script output without inline datum)
#   row 79: auction.ak:58-65 (start: script output datum is not an AuctionDatum)
#   row 80: auction.ak:121 (bid two byte-identical continuing outputs)
#   row 81: auction.ak:53 (start two byte-identical script outputs)
#   row 82: auction.ak:222-228 (end winner two byte-identical seller outputs)
#!/usr/bin/env python3
"""Battery CU-005 auction-aiken (CardaLog Wave 3d-3 open-world rewrite, FAITHFUL).

Oracle: pinned original auction.ak @ cbc86fc5. The validator auction
has a mint handler START (:43-83), a spend handler over
AuctionDatum / Action = BID | WITHDRAW | END (:21-36, :85-241) and
else(_) fail (:245-247); the spend handler needs Some(datum) (:98) and
the spent input in the transaction (:94). Every row feeds the original
wire shapes: AuctionDatum is Constr 0 with six fields in source order
and Action is the nullary Constr 0/1/2. Dual-verdict rows: each row
carries the ORIGINAL's verdict (derived from the cited source lines)
and the ARTIFACT's documented verdict; the harness asserts the artifact
behaves as documented at default and -O1. The artifact is the SPENDING
handler (output/input folds over tx_output/tx_input) and the START mint handler (:43-83): the valid START row
matches (accept/accept) and the START rejection rows agree on reject.
The validity
helpers valid_before / valid_after are imported from cocktail and not
pinned in the original, so rows keep every validity bound well clear of
the expiration endpoint and none uses an open-ended interval.
"""
import hashlib, os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-005-cardano-foundation-template-auction-aike"
TAG = "cu005"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

SELLER = bytes([0x11]) * 28
BID1 = bytes([0x22]) * 28
BID2 = bytes([0x33]) * 28
POL = bytes([0x44]) * 28
POL2 = bytes([0x45]) * 28
SCRIPT = bytes([0x55]) * 28
STAKE = bytes([0x66]) * 28
NAME = b"auction_nft"
NAME2 = b"other_nft"
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
E = 1753939940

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

def AD(seller=SELLER, bidder=b"", bid=3_000_000, exp=E, pol=POL, name=NAME):
    return C.Constr(0, (C.b(seller), C.b(bidder), C.i(bid), C.i(exp), C.b(pol), C.b(name)))

def iv(lo, hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), False)))

BIDV = iv(E - 800000, E - 799700)
ENDV = iv(E + 87000, E + 87300)
EARLYV = iv(E - 1_000_000, E - 999_700)
AFTERV = iv(E + 87000, E + 87300)

BID = C.Constr(0, ())
WITHDRAW = C.Constr(1, ())
END = C.Constr(2, ())

ASSET = ((POL, NAME, 1),)

def spend(datum, redeemer, outputs, signers=(), validity=BIDV, in_lovelace=None,
          in_assets=ASSET, in_addr=None, own_in=True, extra_in=(), purpose=None,
          datum_fed=True):
    ll = datum.fields[2].value if (hasattr(datum, "fields") and len(datum.fields) > 2 and hasattr(datum.fields[2], "value")) else 3_000_000
    if in_lovelace is not None:
        ll = in_lovelace
    ia = script_addr() if in_addr is None else in_addr
    own = txin(TXID, 0, txout(ia, ll, in_assets, inline(datum)))
    ins = list(extra_in) + ([own] if own_in else [])
    info = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum if datum_fed else None)
    return C.script_context(info, redeemer, si)

def cont(newd, lovelace, assets=ASSET, addr=None, kind=None):
    d = inline(newd) if kind is None else kind
    return txout(script_addr() if addr is None else addr, lovelace, assets, d)

def pay(pkh, lovelace, assets=(), stake=None):
    return txout(key_addr(pkh, stake), lovelace, assets)

D0 = AD()                                     # no bids yet
D1 = AD(bidder=BID1, bid=6_000_000)           # BID1 holds the top bid
N1 = AD(bidder=BID2, bid=6_000_000)           # BID2 bids over the sentinel
N2 = AD(bidder=BID2, bid=9_000_000)           # BID2 outbids BID1
MINT = C.minting_script_info(SCRIPT)

cases = [
    ("bid over sentinel: one continuing output, bidder signed", spend(D0, BID, [cont(N1, 6_000_000)], [BID2]), D0, BID, "accept", "accept"),  # auction.ak:114-173 first bid, sentinel skips refund
    ("bid outbids BID1 with exact refund", spend(D1, BID, [cont(N2, 9_000_000), pay(BID1, 6_000_000)], [BID2]), D1, BID, "accept", "accept"),  # auction.ak:145-157 refund == highest_bid
    ("bid refund output listed before continuing output", spend(D1, BID, [pay(BID1, 6_000_000), cont(N2, 9_000_000)], [BID2]), D1, BID, "accept", "accept"),  # auction.ak:149-156 list.any refund
    ("bid extra signer and extra output", spend(D1, BID, [cont(N2, 9_000_000), pay(BID1, 6_000_000), pay(SELLER, 2_000_000)], [SELLER, BID2]), D1, BID, "accept", "accept"),  # auction.ak:159-173 extras ignored
    ("bid continuing lovelace equals input lovelace (non-decreasing)", spend(D0, BID, [cont(N1, 3_000_000)], [BID2]), D0, BID, "accept", "accept"),  # auction.ak:172 out >= in only
    ("bid extra non-own input listed first", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], extra_in=[txin(TXID2, 3, txout(key_addr(BID2), 8_000_000))]), D0, BID, "accept", "accept"),  # auction.ak:94 find_input by reference
    ("bid auction asset under another token name of the policy", spend(D0, BID, [cont(N1, 6_000_000, ((POL, NAME2, 1),))], [BID2], in_assets=((POL, NAME2, 1),)), D0, BID, "accept", "accept"),  # auction.ak:131-141 policy-only presence
    ("bid script input with stake credential, output matches it", spend(D0, BID, [cont(N1, 6_000_000, addr=script_addr(stake=STAKE))], [BID2], in_addr=script_addr(stake=STAKE)), D0, BID, "accept", "accept"),  # auction.ak:118 whole-address equality
    ("bid refund missing", spend(D1, BID, [cont(N2, 9_000_000)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:145-157 check_refund fails
    ("bid refund lovelace one too high", spend(D1, BID, [cont(N2, 9_000_000), pay(BID1, 6_000_001)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:152-154 lovelace == highest_bid
    ("bid refund lovelace one too low", spend(D1, BID, [cont(N2, 9_000_000), pay(BID1, 5_999_999)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:152-154 lovelace == highest_bid
    ("bid refund to the wrong key", spend(D1, BID, [cont(N2, 9_000_000), pay(BID2, 6_000_000)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:152 address == from_verification_key
    ("bid refund address carries a stake credential", spend(D1, BID, [cont(N2, 9_000_000), pay(BID1, 6_000_000, stake=STAKE)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:152 from_verification_key has no stake part
    ("bid refund is a script output of the same hash", spend(D1, BID, [cont(N2, 9_000_000), txout(script_addr(BID1), 6_000_000)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:152 verification-key address required
    ("bid new bid equals highest bid", spend(D0, BID, [cont(AD(bidder=BID2, bid=3_000_000), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:161 strictly higher
    ("bid new bid below highest bid", spend(D1, BID, [cont(AD(bidder=BID2, bid=5_000_000), 9_000_000), pay(BID1, 6_000_000)], [BID2]), D1, BID, "reject", "reject"),  # auction.ak:161 strictly higher
    ("bid new bidder did not sign", spend(D0, BID, [cont(N1, 6_000_000)], [BID1]), D0, BID, "reject", "reject"),  # auction.ak:162 key_signed(new_highest)
    ("bid no signers", spend(D0, BID, [cont(N1, 6_000_000)], []), D0, BID, "reject", "reject"),  # auction.ak:162 key_signed(new_highest)
    ("bid empty-bytes new bidder", spend(D0, BID, [cont(AD(bidder=b"", bid=6_000_000), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:162 empty key never signs
    ("bid two continuing outputs", spend(D0, BID, [cont(N1, 6_000_000), cont(N1, 1_000_000, ())], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:121 exactly one continuing output
    ("bid no continuing output", spend(D0, BID, [pay(BID2, 6_000_000, ASSET)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:121-122 length == 1
    ("bid continuing output without datum", spend(D0, BID, [cont(N1, 6_000_000, kind=NO_DATUM)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:126 InlineDatum expected
    ("bid continuing output with datum hash", spend(D0, BID, [cont(N1, 6_000_000, kind=C.Constr(1, (C.b(bytes(32)),)))], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:126 InlineDatum expected
    ("bid continuing datum has five fields", spend(D0, BID, [cont(C.Constr(0, N1.fields[:5]), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:127 strict AuctionDatum decode
    ("bid continuing datum is an integer", spend(D0, BID, [cont(C.i(7), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:127 strict AuctionDatum decode
    ("bid continuing datum changes the seller", spend(D0, BID, [cont(AD(seller=BID1, bidder=BID2, bid=6_000_000), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:163 seller unchanged
    ("bid continuing datum changes the asset policy", spend(D0, BID, [cont(AD(bidder=BID2, bid=6_000_000, pol=POL2), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:164 asset_policy unchanged
    ("bid continuing datum changes the asset name", spend(D0, BID, [cont(AD(bidder=BID2, bid=6_000_000, name=NAME2), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:165 asset_name unchanged
    ("bid continuing datum changes the expiration", spend(D0, BID, [cont(AD(bidder=BID2, bid=6_000_000, exp=E + 1_000_000), 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:169 expiration unchanged
    ("bid continuing output lacks the auction asset", spend(D0, BID, [cont(N1, 6_000_000, ())], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:137-141 asset in output
    ("bid continuing output holds another policy", spend(D0, BID, [cont(N1, 6_000_000, ((POL2, NAME, 1),))], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:137-141 policy must match
    ("bid spent input lacks the auction asset", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], in_assets=()), D0, BID, "reject", "reject"),  # auction.ak:131-135 asset in input
    ("bid continuing lovelace below input lovelace", spend(D0, BID, [cont(N1, 2_999_999)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:172 out >= in
    ("bid validity entirely after expiration", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], validity=iv(E + 1_000_000, E + 1_000_300)), D0, BID, "reject", "reject"),  # auction.ak:160 valid_before expiration
    ("bid validity straddles far past expiration", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], validity=iv(E - 1_000, E + 1_000_000)), D0, BID, "reject", "reject"),  # auction.ak:160 upper bound beyond expiration
    ("bid spent input absent from inputs", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], own_in=False, extra_in=[txin(TXID2, 3, txout(key_addr(BID2), 8_000_000))]), D0, BID, "reject", "reject"),  # auction.ak:94 expect Some(find_input)
    ("bid spend without datum", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], datum_fed=False), None, BID, "reject", "reject"),  # auction.ak:98 expect Some(datum)
    ("bid datum has five fields", spend(C.Constr(0, D0.fields[:5]), BID, [cont(N1, 6_000_000)], [BID2]), C.Constr(0, D0.fields[:5]), BID, "reject", "reject"),  # auction.ak:21-30 strict AuctionDatum decode
    ("bid datum is an integer", spend(C.i(3), BID, [cont(N1, 6_000_000)], [BID2]), C.i(3), BID, "reject", "reject"),  # auction.ak:21-30 strict AuctionDatum decode
    ("withdraw on a well-formed bid context", spend(D1, WITHDRAW, [cont(N2, 9_000_000), pay(BID1, 6_000_000)], [BID2]), D1, WITHDRAW, "reject", "reject"),  # auction.ak:179 WITHDRAW -> fail
    ("withdraw on a settlement context", spend(D1, WITHDRAW, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=ENDV), D1, WITHDRAW, "reject", "reject"),  # auction.ak:179 WITHDRAW -> fail
    ("redeemer tag 3", spend(D0, C.Constr(3, ()), [cont(N1, 6_000_000)], [BID2]), D0, C.Constr(3, ()), "reject", "reject"),  # auction.ak:32-36 no such constructor
    ("bid redeemer with a field", spend(D0, C.Constr(0, (C.i(0),)), [cont(N1, 6_000_000)], [BID2]), D0, C.Constr(0, (C.i(0),)), "reject", "reject"),  # auction.ak:32-36 Aiken strict nullary decode
    ("integer redeemer", spend(D0, C.i(0), [cont(N1, 6_000_000)], [BID2]), D0, C.i(0), "reject", "reject"),  # auction.ak:32-36 not an Action
    ("end sentinel: item back to seller, seller signed", spend(D0, END, [pay(SELLER, 1_000_000, ASSET)], [SELLER], validity=ENDV), D0, END, "accept", "accept"),  # auction.ak:203-215 no bids
    ("end winner: item to winner, seller paid, nobody signed", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:216-237 no signature required
    ("end winner: seller output listed first", spend(D1, END, [pay(SELLER, 6_000_000), pay(BID1, 1_000_000, ASSET)], [], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:217-229 output order free
    ("end winner: seller overpaid", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 7_500_000)], [], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:228 payment >= highest_bid
    ("end winner: seller gets two outputs, first covers the bid", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000), pay(SELLER, 2_000_000)], [], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:222-223 head of seller outputs
    ("end winner: item output also carries extra lovelace", spend(D1, END, [pay(BID1, 9_000_000, ASSET), pay(SELLER, 6_000_000)], [BID1], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:225-226 only the address is checked
    ("end sentinel: seller did not sign", spend(D0, END, [pay(SELLER, 1_000_000, ASSET)], [BID2], validity=ENDV), D0, END, "reject", "reject"),  # auction.ak:214 key_signed(seller)
    ("end sentinel: item to another key", spend(D0, END, [pay(BID2, 1_000_000, ASSET)], [SELLER], validity=ENDV), D0, END, "reject", "reject"),  # auction.ak:204-205 item to seller
    ("end sentinel: item address carries a stake credential", spend(D0, END, [pay(SELLER, 1_000_000, ASSET, stake=STAKE)], [SELLER], validity=ENDV), D0, END, "reject", "reject"),  # auction.ak:205 from_verification_key has no stake part
    ("end sentinel: validity before expiration", spend(D0, END, [pay(SELLER, 1_000_000, ASSET)], [SELLER], validity=BIDV), D0, END, "reject", "reject"),  # auction.ak:210 valid_after expiration
    ("end winner: validity before expiration", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=BIDV), D1, END, "reject", "reject"),  # auction.ak:231 valid_after expiration
    ("end winner: item to the seller instead", spend(D1, END, [pay(SELLER, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:225-226 item to winner
    ("end winner: seller underpaid", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 5_999_999)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:227-228 seller payment >= bid
    ("end winner: no seller output", spend(D1, END, [pay(BID1, 1_000_000, ASSET)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:222 expect Some(seller_out)
    ("end winner: first seller output too small, second large", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 1_000_000), pay(SELLER, 6_000_000)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:222-228 only the head seller output counts
    ("end winner: seller paid inside the item output", spend(D1, END, [pay(SELLER, 7_000_000, ASSET)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:225-226 item must reach the winner
    ("end winner: auction asset split over two outputs", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000, ASSET)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:201 exactly one asset output
    ("end sentinel: no output holds the asset", spend(D0, END, [pay(SELLER, 1_000_000)], [SELLER], validity=ENDV), D0, END, "reject", "reject"),  # auction.ak:198 expect Some(item_out)
    ("end winner: continuing script output remains", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000), txout(script_addr(), 2_000_000)], [], validity=ENDV), D1, END, "reject", "reject"),  # auction.ak:200 no continuing output
    ("end sentinel: item kept at the script address", spend(D0, END, [cont(D0, 3_000_000)], [SELLER], validity=ENDV), D0, END, "reject", "reject"),  # auction.ak:200,205 item goes to seller, no continuing
    ("end winner: datum-less spend", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=ENDV, datum_fed=False), None, END, "reject", "reject"),  # auction.ak:98 expect Some(datum)
    ("end: spent input absent from inputs", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000)], [], validity=ENDV, own_in=False, extra_in=[txin(TXID2, 3, txout(key_addr(BID2), 8_000_000))]), D1, END, "reject", "reject"),  # auction.ak:94 expect Some(find_input)
    ("bid in a rewarding context", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], purpose=C.rewarding_script_info()), None, BID, "reject", "reject"),  # auction.ak:245-247 else fail
    ("bid in a certifying context", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], purpose=C.certifying_script_info()), None, BID, "reject", "reject"),  # auction.ak:245-247 else fail
    ("bid in a voting context", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], purpose=C.voting_script_info()), None, BID, "reject", "reject"),  # auction.ak:245-247 else fail
    ("bid in a proposing context", spend(D0, BID, [cont(N1, 6_000_000)], [BID2], purpose=C.proposing_script_info()), None, BID, "reject", "reject"),  # auction.ak:245-247 else fail
    ("start: one script output, seller signed, no bidder", spend(D0, BID, [cont(D0, 3_000_000)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "accept", "accept"),  # auction.ak:43-82 START mint handler accepts
    ("start: second asset-free script output rejected", spend(D0, BID, [cont(D0, 3_000_000), cont(D0, 1_000_000, ())], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:53 exactly one script output
    ("start: seller did not sign", spend(D0, BID, [cont(D0, 3_000_000)], [BID1], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:74 key_signed(seller)
    ("start: datum already names a bidder", spend(D1, BID, [cont(D1, 6_000_000)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:75 highest_bidder == empty
    ("start: validity after expiration", spend(D0, BID, [cont(D0, 3_000_000)], [SELLER], validity=iv(E + 1_000_000, E + 1_000_300), in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:80 valid_before expiration
    ("start: output lacks the auction asset", spend(D0, BID, [cont(D0, 3_000_000, ())], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:67-71 has_auction_asset
    ("start: negative starting bid", spend(AD(bid=-1), BID, [cont(AD(bid=-1), 3_000_000)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:76 highest_bid >= 0
    ("start: script output without inline datum", spend(D0, BID, [txout(script_addr(), 3_000_000, ASSET, NO_DATUM)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:57 InlineDatum expected
    ("start: script output datum is not an AuctionDatum", spend(D0, BID, [cont(C.Constr(0, D0.fields[:5]), 3_000_000)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:58-65 strict AuctionDatum decode
    ("bid two byte-identical continuing outputs", spend(D0, BID, [cont(N1, 6_000_000), cont(N1, 6_000_000)], [BID2]), D0, BID, "reject", "reject"),  # auction.ak:121 every output counts, no dedup
    ("start: two byte-identical script outputs", spend(D0, BID, [cont(D0, 3_000_000), cont(D0, 3_000_000)], [SELLER], validity=EARLYV, in_lovelace=3_000_000, purpose=MINT), None, BID, "reject", "reject"),  # auction.ak:53 every output counts, no dedup
    ("end winner: two byte-identical seller outputs", spend(D1, END, [pay(BID1, 1_000_000, ASSET), pay(SELLER, 6_000_000), pay(SELLER, 6_000_000)], [], validity=ENDV), D1, END, "accept", "accept"),  # auction.ak:222-228 head of seller outputs covers the bid
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
