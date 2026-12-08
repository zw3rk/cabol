# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-135-plutus-apps-use-case-auction):
#   unit: CU-135-plutus-apps-use-case-auction
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Auction.hs
#   fetched blob sha: 0dfa558eb939fff1ca411b4a89e4b9fee6dc65b1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the spend reads the thread-token currency and
# AuctionParams (owner, asset, end). `:- param(machine, data)` is bound from
# this sidecar (SUB-PARAM-1): currency 11*28, owner key 22*28 with no stake,
# asset (44*28, tok, 1), end 1000. ttOutRef is minting-policy state and is
# not read by the spend.
# (CU-135-plutus-apps-use-case-auction.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: data param, thread token, both arms).
# WIRE SHAPE (verified row-by-row against the fetched original Auction.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: AuctionState Ongoing Constr 0 [HighestBid] | Finished Constr 1 [HighestBid]
#   (Auction.hs:80-82). HighestBid is Constr 0 [Ada, Address] (Auction.hs:69-73);
#   Ada encodes as a bare integer. Redeemer: AuctionInput Bid Constr 0 [Ada, Address]
#   | Payout Constr 1 [] (Auction.hs:111-113).
# WIRE-DATUM: Constr(tags=0;arity=1) @ Auction.hs:80-82 | Constr(tags=1;arity=1) @ Auction.hs:80-82 | int (malformed datum) @ Auction.hs:80-82 | none (absent datum) @ Auction.hs:80-82
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ Auction.hs:111-113 | Constr(tags=1;arity=0) @ Auction.hs:111-113 | int (malformed redeemer) @ Auction.hs:111-113
#   row 1: Auction.hs:131-142 (first bid after the deadline, exact continuation: both ACCEPT)
#   row 2: Auction.hs:131-142 (raise bid, refund, closed upper at the end: both ACCEPT)
#   row 3: Auction.hs:138-140 (raise bid, continuation overfunded: both ACCEPT)
#   row 4: Auction.hs:135-141 (continuation value and datum on different outputs: both ACCEPT)
#   row 5: Auction.hs:138-140 (continuation summed across two script outputs: both ACCEPT)
#   row 6: Auction.hs:131 (bid not strictly higher: both REJECT)
#   row 7: Auction.hs:134 (raise, upper bound closed at end plus one: both REJECT)
#   row 8: Auction.hs:134 (raise, upper bound open at end plus one: both ACCEPT)
#   row 9: Auction.hs:133 (raise, previous bidder is not refunded: both REJECT)
#   row 10: Auction.hs:133 (raise, refund paid to the new bidder: both REJECT)
#   row 11: Auction.hs:138-140 (continuation short one lovelace: both REJECT)
#   row 12: Auction.hs:138 (continuation drops the auction token: both REJECT)
#   row 13: Auction.hs:138 (continuation drops the thread token: both REJECT)
#   row 14: Auction.hs:135-137 (continuation datum keeps the previous bidder: both REJECT)
#   row 15: Auction.hs:160 (input has no thread token: both REJECT)
#   row 16: Auction.hs:160 (thread policy carries a second token: both REJECT)
#   row 17: Auction.hs:160 (thread token quantity is two: both REJECT)
#   row 18: Auction.hs:144-150 (payout at the deadline, owner and bidder paid: both ACCEPT)
#   row 19: Auction.hs:146 (payout lower bound open at the deadline: both REJECT)
#   row 20: Auction.hs:146 (payout lower bound one before the deadline: both REJECT)
#   row 21: Auction.hs:148 (payout bidder is not paid the asset: both REJECT)
#   row 22: Auction.hs:147 (payout owner is short one lovelace: both REJECT)
#   row 23: Auction.hs:152-154 (payout from Finished: both REJECT)
#   row 24: Auction.hs:152-154 (bid from Finished: both REJECT)
#   row 25: Auction.hs:80-82 (integer datum: both REJECT)
#   row 26: Auction.hs:111-113 (integer redeemer: both REJECT)
#   row 27: Auction.hs:165-167 (minting purpose: both REJECT)
#   row 28: Auction.hs:165-167 (absent spending datum: both REJECT)
#   row 29: Auction.hs:146 (payout from positive infinity: both ACCEPT)
#   row 30: Auction.hs:134 (raise with a positive-infinity upper bound: both REJECT)
#!/usr/bin/env python3
"""Battery CU-135 Auction (FAITHFUL).

Oracle: pinned Auction.hs @ dbafa0ffdc, plus the state-machine wrapper's
thread-token check and the independent continuation halves. Ada is a bare
integer. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-135-plutus-apps-use-case-auction"
TAG = "cu135"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

END = 1000
TT = bytes.fromhex("11" * 28)
OWNER = bytes.fromhex("22" * 28)
BIDDER = bytes.fromhex("33" * 28)
POL = bytes.fromhex("44" * 28)
SH = bytes.fromhex("5c" * 28)
OTHER = bytes.fromhex("bb" * 28)
TXID = bytes.fromhex("ef" * 32)
TOK = b"tok"
NEG_INF = C.Constr(0, ())
THREAD = (TT, SH, 1)
ASSET = (POL, TOK, 1)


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


def key_addr(pkh):
    return C.Constr(0, (C.pubkey_credential(pkh), C.nothing()))


SCRIPT = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
OWNER_ADDR = key_addr(OWNER)
BIDDER_ADDR = key_addr(BIDDER)


def hb(amount, addr):
    return C.Constr(0, (C.i(amount), addr))


def ongoing(amount, addr):
    return C.Constr(0, (hb(amount, addr),))


def finished(amount, addr):
    return C.Constr(1, (hb(amount, addr),))


def bid(amount, addr):
    return C.Constr(0, (C.i(amount), addr))


PAYOUT = C.Constr(1, ())


def txout(addr, lovelace, assets=(), datum=None):
    slot = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, value(lovelace, assets), slot, C.nothing()))


def txin(index, out):
    return C.Constr(0, (C.tx_out_ref(TXID, index), out))


def spend(in_ada, in_assets, datum, redeemer, outputs, lo=fin(0), hi=("pos",), info=None, slot="datum"):
    """Build one spending context. `slot` is the ScriptInfo datum (`datum` by default, None for absent)."""
    held = datum if slot == "datum" else slot
    own = txin(0, txout(SCRIPT, in_ada, in_assets, datum if isinstance(datum, C.Constr) else None))
    decoy = txin(1, txout(key_addr(OTHER), 3_000_000))
    si = info if info is not None else C.spending_script_info(TXID, 0, held)
    ti = C.tx_info(inputs=[decoy, own], outputs=list(outputs), validity=interval(lo, hi), tx_id=TXID)
    return C.script_context(ti, redeemer, si)


def row(name, data, datum, redeemer, verdict):
    return (name, data, datum, redeemer, verdict, verdict)


FULL = (THREAD, ASSET)
NEXT = ongoing(3_000_000, BIDDER_ADDR)
RAISE_IN = (6_000_000, FULL, ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR))


def raise_out(ada, assets=FULL, datum=NEXT, addr=SCRIPT):
    return txout(addr, ada, assets, datum)


cases = [
    row("first bid after the deadline, exact continuation",
        spend(5_000_000, FULL, ongoing(0, OWNER_ADDR), bid(2_000_000, BIDDER_ADDR),
              [txout(SCRIPT, 7_000_000, FULL, ongoing(2_000_000, BIDDER_ADDR))],
              hi=fin(END + 50)),
        ongoing(0, OWNER_ADDR), bid(2_000_000, BIDDER_ADDR), "accept"),
    row("raise bid, refund, closed upper at the end",
        spend(*RAISE_IN, [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000),
                          txout(key_addr(OTHER), 2_000_000, (), C.i(7))],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "accept"),
    row("raise bid, continuation overfunded",
        spend(*RAISE_IN, [raise_out(9_000_000), txout(OWNER_ADDR, 2_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "accept"),
    row("continuation value and datum on different outputs",
        spend(*RAISE_IN, [txout(SCRIPT, 8_000_000, FULL),
                          txout(key_addr(OTHER), 2_000_000, (), NEXT),
                          txout(OWNER_ADDR, 1_000_000)],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "accept"),
    row("continuation summed across two script outputs",
        spend(*RAISE_IN, [txout(SCRIPT, 3_000_000, (ASSET,), NEXT),
                          txout(SCRIPT, 5_000_000, (THREAD,)),
                          txout(OWNER_ADDR, 1_000_000)],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "accept"),
    row("bid not strictly higher",
        spend(*RAISE_IN[:3], bid(1_000_000, BIDDER_ADDR),
              [raise_out(6_000_000, datum=ongoing(1_000_000, BIDDER_ADDR)), txout(OWNER_ADDR, 1_000_000)],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(1_000_000, BIDDER_ADDR), "reject"),
    row("raise, upper bound closed at end plus one",
        spend(*RAISE_IN, [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=fin(END + 1)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("raise, upper bound open at end plus one",
        spend(*RAISE_IN, [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=fin(END + 1, False)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "accept"),
    row("raise, previous bidder is not refunded",
        spend(*RAISE_IN, [raise_out(8_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("raise, refund paid to the new bidder",
        spend(*RAISE_IN, [raise_out(8_000_000), txout(BIDDER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("continuation short one lovelace",
        spend(*RAISE_IN, [raise_out(7_999_999), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("continuation drops the auction token",
        spend(*RAISE_IN, [raise_out(8_000_000, (THREAD,)), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("continuation drops the thread token",
        spend(*RAISE_IN, [raise_out(8_000_000, (ASSET,)), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("continuation datum keeps the previous bidder",
        spend(*RAISE_IN, [raise_out(8_000_000, datum=ongoing(3_000_000, OWNER_ADDR)),
                          txout(OWNER_ADDR, 1_000_000)],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("input has no thread token",
        spend(6_000_000, (ASSET,), ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR),
              [txout(SCRIPT, 8_000_000, (ASSET,), NEXT), txout(OWNER_ADDR, 1_000_000)],
              hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("thread policy carries a second token",
        spend(6_000_000, (THREAD, (TT, b"x", 1), ASSET), ongoing(1_000_000, OWNER_ADDR),
              bid(3_000_000, BIDDER_ADDR),
              [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("thread token quantity is two",
        spend(6_000_000, ((TT, SH, 2), ASSET), ongoing(1_000_000, OWNER_ADDR),
              bid(3_000_000, BIDDER_ADDR),
              [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("payout at the deadline, owner and bidder paid",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, ((POL, TOK, 2),))],
              lo=fin(END)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "accept"),
    row("payout lower bound open at the deadline",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(END, False)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("payout lower bound one before the deadline",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(END - 1)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("payout bidder is not paid the asset",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000)],
              lo=fin(END)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("payout owner is short one lovelace",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 999_999), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(END)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("payout from Finished",
        spend(6_000_000, FULL, finished(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(END)),
        finished(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("bid from Finished",
        spend(*RAISE_IN[:2], finished(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR),
              [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=fin(END)),
        finished(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
    row("integer datum",
        spend(6_000_000, FULL, C.i(0), PAYOUT, [], lo=fin(END)),
        C.i(0), PAYOUT, "reject"),
    row("integer redeemer",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), C.i(1),
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=fin(END)),
        ongoing(1_000_000, BIDDER_ADDR), C.i(1), "reject"),
    row("minting purpose",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT, [],
              lo=fin(END), info=C.minting_script_info(POL)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "reject"),
    row("absent spending datum",
        spend(6_000_000, FULL, None, PAYOUT, [], lo=fin(END), slot=None),
        None, PAYOUT, "reject"),
    row("payout from positive infinity",
        spend(6_000_000, FULL, ongoing(1_000_000, BIDDER_ADDR), PAYOUT,
              [txout(OWNER_ADDR, 1_500_000), txout(BIDDER_ADDR, 2_000_000, (ASSET,))],
              lo=("pos",)),
        ongoing(1_000_000, BIDDER_ADDR), PAYOUT, "accept"),
    row("raise with a positive-infinity upper bound",
        spend(*RAISE_IN, [raise_out(8_000_000), txout(OWNER_ADDR, 1_000_000)], hi=("pos",)),
        ongoing(1_000_000, OWNER_ADDR), bid(3_000_000, BIDDER_ADDR), "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
