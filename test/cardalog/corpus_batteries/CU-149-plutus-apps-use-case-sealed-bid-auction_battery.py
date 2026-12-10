# PROVENANCE (lane w3f-cardalog-pa, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-149-plutus-apps-use-case-sealed-bid-auction):
#   unit: CU-149-plutus-apps-use-case-sealed-bid-auction
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs
#   fetched blob sha: 791630e36633383320469b1539c2115a23938b39 (origin: github; bytes fetched at the pinned commit)
#   source sha256: db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f re-expression): the spend is parameterized by
# AuctionParams (SealedBidAuction.hs:80-88). `:- param(machine, data)` binds
# the whole record from the sidecar
# CU-149-plutus-apps-use-case-sealed-bid-auction.params.json (SUB-PARAM-1;
# deployment configuration, sha256 bound by the checker): owner key
# ee*28 with no stake, asset ((ab*28, AS, 1) + 2_000_000 lovelace),
# apEndTime 1000, apPayoutTime 2000. Only the spending purpose exists
# (:250-261); every other purpose rejects.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original
# SealedBidAuction.hs; tags from the unstableMakeIsData declarations):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum AuctionState Ongoing Constr 0 [List SealedBid] | AwaitingPayout
#     Constr 1 [RevealedBid, List SealedBid] | Finished Constr 2 []
#     (:117-124); SealedBid Constr 0 [B, Address] (:93-99); RevealedBid
#     Constr 0 [I, Address] (:106-112)
#   redeemer AuctionInput PlaceBid Constr 0 [SealedBid] | RevealBid
#     Constr 1 [RevealedBid] | Payout Constr 2 [] (:131-138)
#   params AuctionParams Constr 0 [Address, Value, I, I] (:80-88)
# WIRE-DATUM: Constr(tags=0;arity=1) @ SealedBidAuction.hs:117-124 | Constr(tags=1;arity=2) @ SealedBidAuction.hs:117-124 | Constr(tags=2;arity=0) @ SealedBidAuction.hs:117-124 | Constr:0:2 (row 100 wrong arity) @ SealedBidAuction.hs:117-124 | int @ SealedBidAuction.hs:117-124 | none @ SealedBidAuction.hs:117-124
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ SealedBidAuction.hs:131-138 | Constr(tags=1;arity=1) @ SealedBidAuction.hs:131-138 | Constr(tags=2;arity=0) @ SealedBidAuction.hs:131-138 | Constr:3:0 (row 95 no fourth AuctionInput case) @ SealedBidAuction.hs:131-138 | int @ SealedBidAuction.hs:131-138
# FENCES (pinned machinery: StateMachine/OnChain.hs:114-141,
# Constraints/OnChain/V2.hs:43-125, ValidityInterval.hs:61-110): the tx
# validity interval must be contained in the constraint interval.
# Interval.interval is half-open [apEndTime, apPayoutTime): a finite upper
# bound below apPayoutTime at any closure, or equal and open, is contained;
# a finite lower bound at or after apEndTime at any closure is contained
# (the ledger bound order puts (x, closed) <= (x, open) for lower bounds).
# Interval.lessThan t admits -Inf upper, finite < t any closure, or == t
# open. Interval.from a admits +Inf lower or finite >= a any closure.
#   row 1: SealedBidAuction.hs:177-186 (place first bid, exact continuation: both ACCEPT)
#   row 2: SealedBidAuction.hs:182-183 (place second bid prepended: both ACCEPT)
#   row 3: SealedBidAuction.hs:180 (place upper open at fence: both ACCEPT)
#   row 4: SealedBidAuction.hs:180 (place lower unbounded: both ACCEPT)
#   row 5: V2.hs:123-124 (place value overfunded: both ACCEPT)
#   row 6: OnChain.hs:137-139 (place value/datum split outputs: both ACCEPT)
#   row 7: OnChain.hs:137-139 (place value split across outputs: both ACCEPT)
#   row 8: V2.hs:114-118 (place foreign inline datums ignored: both ACCEPT)
#   row 9: SealedBidAuction.hs:179-186 (place unsigned: both ACCEPT)
#   row 10: SealedBidAuction.hs:182-186 (place at staked own address: both ACCEPT)
#   row 11: SealedBidAuction.hs:183 (place continuation datum only on own output: both ACCEPT)
#   row 12: SealedBidAuction.hs:179 (place duplicate bidder: both REJECT)
#   row 13: SealedBidAuction.hs:179 (place identical seal again: both REJECT)
#   row 14: SealedBidAuction.hs:180 (place upper closed at fence: both REJECT)
#   row 15: SealedBidAuction.hs:180 (place upper open past fence: both REJECT)
#   row 16: SealedBidAuction.hs:180 (place upper +Inf: both REJECT)
#   row 17: SealedBidAuction.hs:180 (place validity in reveal window: both REJECT)
#   row 18: SealedBidAuction.hs:183 (place state unchanged: both REJECT)
#   row 19: SealedBidAuction.hs:183 (place appended not prepended: both REJECT)
#   row 20: SealedBidAuction.hs:183 (place old seal dropped: both REJECT)
#   row 21: SealedBidAuction.hs:183 (place other seal in state: both REJECT)
#   row 22: V2.hs:123-124 (place value short one lovelace: both REJECT)
#   row 23: V2.hs:123-124 (place value short the asset token: both REJECT)
#   row 24: OnChain.hs:137-139 (place value paid at other address: both REJECT)
#   row 25: OnChain.hs:137-139 (place staking part differs: both REJECT)
#   row 26: OnChain.hs:137 (place datum hash only: both REJECT)
#   row 27: OnChain.hs:137-139 (place no continuation datum: both REJECT)
#   row 28: OnChain.hs:137-139 (place no outputs: both REJECT)
#   row 29: OnChain.hs:117 (place spent datum absent: both REJECT)
#   row 30: OnChain.hs:118 (place own input missing: both REJECT)
#   row 31: SealedBidAuction.hs:240 (place from AwaitingPayout: both REJECT)
#   row 32: SealedBidAuction.hs:240 (place from Finished: both REJECT)
#   row 33: SealedBidAuction.hs:99 (datum seal hash not bytes: both REJECT)
#   row 34: SealedBidAuction.hs:99 (redeemer seal hash not bytes: both REJECT)
#   row 35: SealedBidAuction.hs:188-197 (reveal first bid: both ACCEPT)
#   row 36: SealedBidAuction.hs:192 (reveal lower open at start: both ACCEPT)
#   row 37: SealedBidAuction.hs:192 (reveal upper open at payout: both ACCEPT)
#   row 38: SealedBidAuction.hs:192 (reveal lower after start: both ACCEPT)
#   row 39: SealedBidAuction.hs:191,196 (reveal second seal removed: both ACCEPT)
#   row 40: SealedBidAuction.hs:145-154,196-197 (reveal negative bid: both ACCEPT)
#   row 41: SealedBidAuction.hs:145-154 (reveal zero bid: both ACCEPT)
#   row 42: SealedBidAuction.hs:196 (reveal removes every equal seal: both ACCEPT)
#   row 43: SealedBidAuction.hs:191 (reveal higher bid overfunded: both ACCEPT)
#   row 44: SealedBidAuction.hs:191 (reveal bidder mismatch: both REJECT)
#   row 45: SealedBidAuction.hs:191 (reveal amount mismatch: both REJECT)
#   row 46: SealedBidAuction.hs:145-150 (reveal little-endian seal: both REJECT)
#   row 47: SealedBidAuction.hs:192 (reveal lower before start: both REJECT)
#   row 48: SealedBidAuction.hs:192 (reveal lower -Inf: both REJECT)
#   row 49: SealedBidAuction.hs:192 (reveal upper closed at payout: both REJECT)
#   row 50: SealedBidAuction.hs:192 (reveal upper past payout: both REJECT)
#   row 51: SealedBidAuction.hs:192 (reveal upper +Inf: both REJECT)
#   row 52: SealedBidAuction.hs:196 (reveal state unchanged: both REJECT)
#   row 53: SealedBidAuction.hs:196 (reveal seal not removed: both REJECT)
#   row 54: SealedBidAuction.hs:197 (reveal value short one lovelace: both REJECT)
#   row 55: OnChain.hs:137 (reveal datum hash only: both REJECT)
#   row 56: SealedBidAuction.hs:240 (reveal from Finished: both REJECT)
#   row 57: SealedBidAuction.hs:201-209 (payout from Ongoing: both ACCEPT)
#   row 58: SealedBidAuction.hs:203 (payout lower later: both ACCEPT)
#   row 59: SealedBidAuction.hs:203 (payout lower open at payout time: both ACCEPT)
#   row 60: SealedBidAuction.hs:203 (payout finite upper: both ACCEPT)
#   row 61: SealedBidAuction.hs:204 (payout owner overpaid: both ACCEPT)
#   row 62: SealedBidAuction.hs:204 (payout owner paid across outputs: both ACCEPT)
#   row 63: SealedBidAuction.hs:202-209 (payout from empty Ongoing: both ACCEPT)
#   row 64: SealedBidAuction.hs:203 (payout lower +Inf: both ACCEPT)
#   row 65: SealedBidAuction.hs:203 (payout lower early: both REJECT)
#   row 66: SealedBidAuction.hs:203 (payout lower -Inf: both REJECT)
#   row 67: SealedBidAuction.hs:204 (payout owner unpaid: both REJECT)
#   row 68: SealedBidAuction.hs:204 (payout owner short one lovelace: both REJECT)
#   row 69: SealedBidAuction.hs:204 (payout owner wrong token: both REJECT)
#   row 70: SealedBidAuction.hs:204 (payout asset to wrong address: both REJECT)
#   row 71: SealedBidAuction.hs:211-226 (outbid reveal higher: both ACCEPT)
#   row 72: SealedBidAuction.hs:217 (outbid upper open at fence: both ACCEPT)
#   row 73: SealedBidAuction.hs:219 (outbid refund overpaid: both ACCEPT)
#   row 74: SealedBidAuction.hs:196,222 (outbid second seal remains: both ACCEPT)
#   row 75: SealedBidAuction.hs:215 (outbid equal bid: both REJECT)
#   row 76: SealedBidAuction.hs:215 (outbid lower bid: both REJECT)
#   row 77: SealedBidAuction.hs:216 (outbid seal already revealed: both REJECT)
#   row 78: SealedBidAuction.hs:216 (outbid bidder mismatch: both REJECT)
#   row 79: SealedBidAuction.hs:217 (outbid upper closed at fence: both REJECT)
#   row 80: SealedBidAuction.hs:217 (outbid upper +Inf: both REJECT)
#   row 81: SealedBidAuction.hs:219 (outbid refund missing: both REJECT)
#   row 82: SealedBidAuction.hs:219 (outbid refund to new bidder: both REJECT)
#   row 83: SealedBidAuction.hs:219 (outbid refund short: both REJECT)
#   row 84: SealedBidAuction.hs:222-223 (outbid continuation short: both REJECT)
#   row 85: SealedBidAuction.hs:222 (outbid seal not removed: both REJECT)
#   row 86: SealedBidAuction.hs:222 (outbid highest unchanged: both REJECT)
#   row 87: SealedBidAuction.hs:228-236 (payout from AwaitingPayout: both ACCEPT)
#   row 88: SealedBidAuction.hs:229 (payout awaiting lower open: both ACCEPT)
#   row 89: SealedBidAuction.hs:230-231 (payout awaiting overpaid/split: both ACCEPT)
#   row 90: SealedBidAuction.hs:229 (payout awaiting early: both REJECT)
#   row 91: SealedBidAuction.hs:230 (payout awaiting owner short: both REJECT)
#   row 92: SealedBidAuction.hs:231 (payout awaiting winner unpaid: both REJECT)
#   row 93: SealedBidAuction.hs:231 (payout awaiting asset to owner: both REJECT)
#   row 94: SealedBidAuction.hs:240 (spend of Finished by Payout: both REJECT)
#   row 95: SealedBidAuction.hs:131-138 (unknown redeemer tag: both REJECT)
#   row 96: SealedBidAuction.hs:131-138 (integer redeemer: both REJECT)
#   row 97: SealedBidAuction.hs:117-124 (integer datum: both REJECT)
#   row 98: SealedBidAuction.hs:250-261 (minting purpose: both REJECT)
#   row 99: SealedBidAuction.hs:250-261 (rewarding purpose: both REJECT)
#   row 100: SealedBidAuction.hs:117-124 (datum wrong arity: both REJECT)
#!/usr/bin/env python3
"""Battery CU-149-plutus-apps-use-case-sealed-bid-auction.

Oracle: pinned SealedBidAuction.hs @ dbafa0ffdc (auctionTransition
:170-240 over SM.mkValidator :250-252) plus the pinned state-machine
machinery. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-149-plutus-apps-use-case-sealed-bid-auction"
TAG = "cu149"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

END = 1000
PAY = 2000
OWNER = bytes.fromhex("ee" * 28)
B1 = bytes.fromhex("b1" * 28)
B2 = bytes.fromhex("b2" * 28)
B3 = bytes.fromhex("b3" * 28)
SH = bytes.fromhex("5c" * 28)
OTHER_TX = bytes.fromhex("32" * 32)
TXID = bytes.fromhex("ef" * 32)
POL = bytes.fromhex("ab" * 28)
TOK = b"AS"
ASSET = (POL, TOK, 1)
NEG_INF = C.Constr(0, ())


def pack_integer(k):
    mag = abs(k)
    body = mag.to_bytes((mag.bit_length() + 7) // 8, "big") if mag else b""
    return bytes([1 if k < 0 else 0]) + body


def seal_hash(k):
    return hashlib.sha256(pack_integer(k)).digest()


def key_addr(pkh):
    return C.Constr(0, (C.pubkey_credential(pkh), C.nothing()))


def sc_addr(h, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else C.just(stake)))


SCRIPT = sc_addr(SH)
OWNER_ADDR = key_addr(OWNER)
B1_ADDR = key_addr(B1)
B2_ADDR = key_addr(B2)
B3_ADDR = key_addr(B3)
STAKE1 = C.Constr(0, (C.Constr(0, (C.b(B1),)),))
SCRIPT_STAKED = sc_addr(SH, STAKE1)


def sealed(amount, addr):
    return C.Constr(0, (C.b(seal_hash(amount)), addr))


def revealed(amount, addr):
    return C.Constr(0, (C.i(amount), addr))


def ongoing(seals):
    return C.Constr(0, (C.List(tuple(seals)),))


def awaiting(rev, seals):
    return C.Constr(1, (rev, C.List(tuple(seals))))


FINISHED = C.Constr(2, ())


def place(seal):
    return C.Constr(0, (seal,))


def reveal(rev):
    return C.Constr(1, (rev,))


PAYOUT = C.Constr(2, ())


def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    for pol in sorted(inner):
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in inner[pol]))))
    return C.Map(tuple(pairs))


def interval(lo, hi=("pos",)):
    def bound(x):
        if x[0] == "neg":
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (bound(lo), bound(hi)))


def fin(t, closed=True):
    return ("fin", t, closed)


def txout(addr, lovelace, assets=(), datum=None, slot=None):
    if slot is not None:
        s = slot
    elif datum is None:
        s = C.Constr(0, ())
    else:
        s = C.Constr(2, (datum,))
    return C.Constr(0, (addr, value(lovelace, assets), s, C.nothing()))


def hash_slot():
    return C.Constr(1, (C.b(bytes([0x77]) * 32),))


def txin(index, out, txid=TXID):
    return C.Constr(0, (C.tx_out_ref(txid, index), out))


_ABSENT = object()


def spend(datum, redeemer, outputs, lo=("neg",), hi=fin(998), in_ada=5_000_000,
          in_assets=(ASSET,), own_addr=SCRIPT, info=None, slot_datum=_ABSENT,
          ref_idx=0, ref_tx=TXID):
    held = datum if slot_datum is _ABSENT else slot_datum
    own = txin(0, txout(own_addr, in_ada, in_assets, datum if isinstance(datum, C.Constr) else None))
    decoy = txin(1, txout(key_addr(bytes.fromhex("99" * 28)), 3_000_000))
    si = info if info is not None else C.spending_script_info(ref_tx, ref_idx, held)
    ti = C.tx_info(inputs=[decoy, own], outputs=list(outputs), validity=interval(lo, hi), tx_id=TXID)
    return C.script_context(ti, redeemer, si)


def row(name, data, datum, redeemer, verdict):
    return (name, data, datum, redeemer, verdict, verdict)


S1 = sealed(500, B1_ADDR)
S2 = sealed(700, B2_ADDR)
R1 = revealed(500, B1_ADDR)
CONT1 = txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S1]))
BAD_SEAL_IN = C.Constr(0, (C.i(5), B1_ADDR))
cases = [
    # ---- PlaceBid from Ongoing (rows 1-11 accept, 12-34 reject) ----
    row("place first bid", spend(ongoing([]), place(S1), [CONT1]), ongoing([]), place(S1), "accept"),
    row("place second bid prepended",
        spend(ongoing([S1]), place(S2), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S2, S1]))]),
        ongoing([S1]), place(S2), "accept"),
    row("place upper open at fence",
        spend(ongoing([]), place(S1), [CONT1], hi=fin(999, False)), ongoing([]), place(S1), "accept"),
    row("place lower unbounded",
        spend(ongoing([]), place(S1), [CONT1], lo=fin(0)), ongoing([]), place(S1), "accept"),
    row("place value overfunded",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 6_000_000, (ASSET,), ongoing([S1]))]),
        ongoing([]), place(S1), "accept"),
    row("place value datum split outputs",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (ASSET,)),
                                        txout(key_addr(B3), 1_000_000, (), ongoing([S1]))]),
        ongoing([]), place(S1), "accept"),
    row("place value split across outputs",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (), ongoing([S1])),
                                        txout(SCRIPT, 2_000_000, (ASSET,))]),
        ongoing([]), place(S1), "accept"),
    row("place foreign inline datums ignored",
        spend(ongoing([]), place(S1), [CONT1, txout(key_addr(B3), 2_000_000, (), C.i(7))]),
        ongoing([]), place(S1), "accept"),
    row("place unsigned",
        spend(ongoing([]), place(S1), [CONT1]), ongoing([]), place(S1), "accept"),
    row("place at staked own address",
        spend(ongoing([]), place(S1), [txout(SCRIPT_STAKED, 5_000_000, (ASSET,), ongoing([S1]))],
              own_addr=SCRIPT_STAKED),
        ongoing([]), place(S1), "accept"),
    row("place continuation datum on own output only",
        spend(ongoing([]), place(S1), [CONT1, txout(SCRIPT, 4_000_000, ())]),
        ongoing([]), place(S1), "accept"),
    row("place duplicate bidder",
        spend(ongoing([S1]), place(sealed(900, B1_ADDR)),
              [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([sealed(900, B1_ADDR), S1]))]),
        ongoing([S1]), place(sealed(900, B1_ADDR)), "reject"),
    row("place identical seal again",
        spend(ongoing([S1]), place(S1), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S1, S1]))]),
        ongoing([S1]), place(S1), "reject"),
    row("place upper closed at fence",
        spend(ongoing([]), place(S1), [CONT1], hi=fin(999)), ongoing([]), place(S1), "reject"),
    row("place upper open past fence",
        spend(ongoing([]), place(S1), [CONT1], hi=fin(1000, False)), ongoing([]), place(S1), "reject"),
    row("place upper posinf",
        spend(ongoing([]), place(S1), [CONT1], hi=("pos",)), ongoing([]), place(S1), "reject"),
    row("place validity in reveal window",
        spend(ongoing([]), place(S1), [CONT1], lo=fin(1000), hi=fin(1500)),
        ongoing([]), place(S1), "reject"),
    row("place state unchanged",
        spend(ongoing([S1]), place(S2), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S1]))]),
        ongoing([S1]), place(S2), "reject"),
    row("place appended not prepended",
        spend(ongoing([S1]), place(S2), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S1, S2]))]),
        ongoing([S1]), place(S2), "reject"),
    row("place old seal dropped",
        spend(ongoing([S1]), place(S2), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S2]))]),
        ongoing([S1]), place(S2), "reject"),
    row("place other seal in state",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([sealed(501, B1_ADDR)]))]),
        ongoing([]), place(S1), "reject"),
    row("place value short lovelace",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 4_999_999, (ASSET,), ongoing([S1]))]),
        ongoing([]), place(S1), "reject"),
    row("place value short asset token",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (), ongoing([S1]))]),
        ongoing([]), place(S1), "reject"),
    row("place value at other address",
        spend(ongoing([]), place(S1), [txout(sc_addr(bytes.fromhex("77" * 28)), 5_000_000, (ASSET,), ongoing([S1]))]),
        ongoing([]), place(S1), "reject"),
    row("place staking part differs",
        spend(ongoing([]), place(S1), [txout(SCRIPT_STAKED, 5_000_000, (ASSET,), ongoing([S1]))]),
        ongoing([]), place(S1), "reject"),
    row("place datum hash only",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (ASSET,), slot=hash_slot())]),
        ongoing([]), place(S1), "reject"),
    row("place no continuation datum",
        spend(ongoing([]), place(S1), [txout(SCRIPT, 5_000_000, (ASSET,))]),
        ongoing([]), place(S1), "reject"),
    row("place no outputs",
        spend(ongoing([]), place(S1), []), ongoing([]), place(S1), "reject"),
    row("place spent datum absent",
        spend(ongoing([]), place(S1), [CONT1], slot_datum=None), ongoing([]), place(S1), "reject"),
    row("place own input missing",
        spend(ongoing([]), place(S1), [CONT1], ref_tx=OTHER_TX), ongoing([]), place(S1), "reject"),
    row("place from awaiting",
        spend(awaiting(R1, [S2]), place(sealed(1, B3_ADDR)), [CONT1]),
        awaiting(R1, [S2]), place(sealed(1, B3_ADDR)), "reject"),
    row("place from finished",
        spend(FINISHED, place(S1), [CONT1]), FINISHED, place(S1), "reject"),
    row("datum seal hash not bytes",
        spend(ongoing([BAD_SEAL_IN]), place(S2),
              [txout(SCRIPT, 5_000_000, (ASSET,), ongoing([S2, BAD_SEAL_IN]))]),
        ongoing([BAD_SEAL_IN]), place(S2), "reject"),
    row("redeemer seal hash not bytes",
        spend(ongoing([]), place(BAD_SEAL_IN), [CONT1]), ongoing([]), place(BAD_SEAL_IN), "reject"),
    # ---- RevealBid from Ongoing (rows 35-43 accept, 44-56 reject) ----
    row("reveal first bid",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "accept"),
    row("reveal lower open at start",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000, False), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "accept"),
    row("reveal upper open at payout",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(2000, False)),
        ongoing([S1]), reveal(R1), "accept"),
    row("reveal lower after start",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1500), hi=fin(2000, False)),
        ongoing([S1]), reveal(R1), "accept"),
    row("reveal second seal removed",
        spend(ongoing([S1, S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [S1]))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1, S2]), reveal(revealed(700, B2_ADDR)), "accept"),
    row("reveal negative bid",
        spend(ongoing([sealed(-5, B1_ADDR)]), reveal(revealed(-5, B1_ADDR)),
              [txout(SCRIPT, 4_999_995, (ASSET,), awaiting(revealed(-5, B1_ADDR), []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([sealed(-5, B1_ADDR)]), reveal(revealed(-5, B1_ADDR)), "accept"),
    row("reveal zero bid",
        spend(ongoing([sealed(0, B1_ADDR)]), reveal(revealed(0, B1_ADDR)),
              [txout(SCRIPT, 5_000_000, (ASSET,), awaiting(revealed(0, B1_ADDR), []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([sealed(0, B1_ADDR)]), reveal(revealed(0, B1_ADDR)), "accept"),
    row("reveal removes every equal seal",
        spend(ongoing([S1, S1]), reveal(R1),
              [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))], lo=fin(1000), hi=fin(1500)),
        ongoing([S1, S1]), reveal(R1), "accept"),
    row("reveal higher bid overfunded",
        spend(ongoing([S1]), reveal(R1),
              [txout(SCRIPT, 6_000_500, (ASSET,), awaiting(R1, []))], lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "accept"),
    row("reveal bidder mismatch",
        spend(ongoing([S1]), reveal(revealed(500, B2_ADDR)),
              [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(revealed(500, B2_ADDR), []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(revealed(500, B2_ADDR)), "reject"),
    row("reveal amount mismatch",
        spend(ongoing([S1]), reveal(revealed(501, B1_ADDR)),
              [txout(SCRIPT, 5_000_501, (ASSET,), awaiting(revealed(501, B1_ADDR), []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(revealed(501, B1_ADDR)), "reject"),
    row("reveal little-endian seal",
        spend(ongoing([C.Constr(0, (C.b(hashlib.sha256(bytes([0]) + (500).to_bytes(2, "little")).digest()), B1_ADDR))]),
              reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([C.Constr(0, (C.b(hashlib.sha256(bytes([0]) + (500).to_bytes(2, "little")).digest()), B1_ADDR))]),
        reveal(R1), "reject"),
    row("reveal lower before start",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(999), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal lower neginf",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=("neg",), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal upper closed at payout",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(2000)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal upper past payout",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(2500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal upper posinf",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=("pos",)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal state unchanged",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), ongoing([S1]))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal seal not removed",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, [S1]))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal value short lovelace",
        spend(ongoing([S1]), reveal(R1), [txout(SCRIPT, 5_000_499, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal datum hash only",
        spend(ongoing([S1]), reveal(R1),
              [txout(SCRIPT, 5_000_500, (ASSET,), slot=hash_slot())], lo=fin(1000), hi=fin(1500)),
        ongoing([S1]), reveal(R1), "reject"),
    row("reveal from finished",
        spend(FINISHED, reveal(R1), [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, []))],
              lo=fin(1000), hi=fin(1500)),
        FINISHED, reveal(R1), "reject"),
    # ---- Payout from Ongoing (rows 57-64 accept, 65-70 reject) ----
    row("payout from ongoing",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout lower later",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(2500)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout lower open at payout time",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(2000, False)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout finite upper",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(2000), hi=fin(3000)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout owner overpaid",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 3_000_000, (ASSET,))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout owner paid across outputs",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000), txout(OWNER_ADDR, 1_000_000, (ASSET,))],
              lo=fin(2000)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout from empty ongoing",
        spend(ongoing([]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        ongoing([]), PAYOUT, "accept"),
    row("payout lower posinf",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=("pos",)),
        ongoing([S1]), PAYOUT, "accept"),
    row("payout lower early",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(1999)),
        ongoing([S1]), PAYOUT, "reject"),
    row("payout lower neginf",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=("neg",)),
        ongoing([S1]), PAYOUT, "reject"),
    row("payout owner unpaid",
        spend(ongoing([S1]), PAYOUT, [txout(B1_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "reject"),
    row("payout owner short lovelace",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 1_999_999, (ASSET,))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "reject"),
    row("payout owner wrong token",
        spend(ongoing([S1]), PAYOUT, [txout(OWNER_ADDR, 2_000_000, ((POL, b"XX", 1),))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "reject"),
    row("payout asset to wrong address",
        spend(ongoing([S1]), PAYOUT, [txout(B2_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        ongoing([S1]), PAYOUT, "reject"),
    # ---- RevealBid from AwaitingPayout / outbid (rows 71-74 accept, 75-86 reject) ----
    row("outbid reveal higher",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "accept"),
    row("outbid upper open at fence",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2001, False), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "accept"),
    row("outbid refund overpaid",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 900)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "accept"),
    row("outbid second seal remains",
        spend(awaiting(R1, [S2, sealed(900, B3_ADDR)]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [sealed(900, B3_ADDR)])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2, sealed(900, B3_ADDR)]), reveal(revealed(700, B2_ADDR)), "accept"),
    row("outbid equal bid",
        spend(awaiting(R1, [sealed(500, B2_ADDR)]), reveal(revealed(500, B2_ADDR)),
              [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(revealed(500, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [sealed(500, B2_ADDR)]), reveal(revealed(500, B2_ADDR)), "reject"),
    row("outbid lower bid",
        spend(awaiting(R1, [sealed(300, B2_ADDR)]), reveal(revealed(300, B2_ADDR)),
              [txout(SCRIPT, 5_000_300, (ASSET,), awaiting(revealed(300, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [sealed(300, B2_ADDR)]), reveal(revealed(300, B2_ADDR)), "reject"),
    row("outbid seal already revealed",
        spend(awaiting(R1, [S2]), reveal(R1),
              [txout(SCRIPT, 5_000_500, (ASSET,), awaiting(R1, [S2])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(R1), "reject"),
    row("outbid bidder mismatch",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B3_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B3_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B3_ADDR)), "reject"),
    row("outbid upper closed at fence",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2001), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid upper posinf",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=("pos",), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid refund missing",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), []))],
              lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid refund to new bidder",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B2_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid refund short",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 499)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid continuation short",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_699, (ASSET,), awaiting(revealed(700, B2_ADDR), [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid seal not removed",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(revealed(700, B2_ADDR), [S2])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    row("outbid highest unchanged",
        spend(awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)),
              [txout(SCRIPT, 5_000_700, (ASSET,), awaiting(R1, [])),
               txout(B1_ADDR, 500)], lo=fin(1000), hi=fin(2000), in_ada=5_000_500),
        awaiting(R1, [S2]), reveal(revealed(700, B2_ADDR)), "reject"),
    # ---- Payout from AwaitingPayout (rows 87-89 accept, 90-93 reject) ----
    row("payout from awaiting",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 500), txout(B1_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        awaiting(R1, [S2]), PAYOUT, "accept"),
    row("payout awaiting lower open",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 500), txout(B1_ADDR, 2_000_000, (ASSET,))], lo=fin(2000, False)),
        awaiting(R1, [S2]), PAYOUT, "accept"),
    row("payout awaiting overpaid split",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 900), txout(B1_ADDR, 1_000_000), txout(B1_ADDR, 1_000_000, (ASSET,))],
              lo=fin(2000)),
        awaiting(R1, [S2]), PAYOUT, "accept"),
    row("payout awaiting early",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 500), txout(B1_ADDR, 2_000_000, (ASSET,))], lo=fin(1999)),
        awaiting(R1, [S2]), PAYOUT, "reject"),
    row("payout awaiting owner short",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 499), txout(B1_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        awaiting(R1, [S2]), PAYOUT, "reject"),
    row("payout awaiting winner unpaid",
        spend(awaiting(R1, [S2]), PAYOUT, [txout(OWNER_ADDR, 500)], lo=fin(2000)),
        awaiting(R1, [S2]), PAYOUT, "reject"),
    row("payout awaiting asset to owner",
        spend(awaiting(R1, [S2]), PAYOUT,
              [txout(OWNER_ADDR, 500 + 2_000_000, (ASSET,))], lo=fin(2000)),
        awaiting(R1, [S2]), PAYOUT, "reject"),
    # ---- misc shapes (rows 94-100 reject) ----
    row("spend of finished by payout",
        spend(FINISHED, PAYOUT, [txout(OWNER_ADDR, 2_000_000, (ASSET,))], lo=fin(2000)),
        FINISHED, PAYOUT, "reject"),
    row("unknown redeemer tag",
        spend(ongoing([]), C.Constr(3, ()), [CONT1]), ongoing([]), C.Constr(3, ()), "reject"),
    row("integer redeemer",
        spend(ongoing([]), C.i(1), [CONT1]), ongoing([]), C.i(1), "reject"),
    row("integer datum",
        spend(C.i(1), place(S1), [CONT1]), C.i(1), place(S1), "reject"),
    row("minting purpose",
        spend(ongoing([]), place(S1), [CONT1], info=C.minting_script_info(POL)),
        ongoing([]), place(S1), "reject"),
    row("rewarding purpose",
        spend(ongoing([]), place(S1), [CONT1], info=C.rewarding_script_info()),
        ongoing([]), place(S1), "reject"),
    row("datum wrong arity",
        spend(C.Constr(0, (C.List(()), C.List(()))), place(S1), [CONT1]),
        C.Constr(0, (C.List(()), C.List(()))), place(S1), "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
