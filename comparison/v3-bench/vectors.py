"""Plutus V3 ScriptContext batteries for the v3-bench workloads.

One language-neutral battery per workload. Every compiler is measured on
the *same* wire contexts, so a verdict mismatch is a defect in a contract,
never a difference in test data. Data shapes follow the ledger's V3
encoding (Constr tags, Maybe/Interval/Value/Address layout) through
scripts/cost/contexts.py.

Wire ABIs (identical across all seven compilers)
------------------------------------------------
auction (CU-005 English Auction, spending)
  Datum    Constr 0 [seller:pkh28, policy:b28, token:bytes, minBid:int,
                     deadline:int, topBid]
           topBid = Constr 0 [Constr 0 [bidder:pkh28, amount:int]]  (SomeBid)
                  | Constr 1 []                                     (NoBid)
  Redeemer Constr 0 [bidder:pkh28, amount:int]                      (PlaceBid)
         | Constr 1 []                                              (Close)
  PlaceBid: bidder signed; validity upper bound finite and < deadline;
    NoBid: amount >= minBid / SomeBid: amount > prev and previous bidder
    paid >= prev amount (sum over all outputs to that key); exactly one
    output at the own script address holding >= amount lovelace and >= 1 of
    the auction token, whose inline datum equals the input datum with
    topBid = SomeBid(bidder, amount).
  Close: validity lower bound finite and >= deadline; SomeBid: seller or
    winner signed, seller paid >= winning amount, winner holds >= 1 token
    in outputs paid to it; NoBid: seller signed and holds >= 1 token.
vesting (spending)
  Datum    Constr 0 [beneficiary:pkh28, deadline:int]
  Redeemer any (Constr 0 [] used)
  Accept iff beneficiary signed and validity lower bound is finite with
  deadline < lower.
escrow (spending)
  Datum    Constr 0 [buyer:pkh28, seller:pkh28, price:int]
  Redeemer Constr 0 [] (Release) | Constr 1 [] (Refund)
  Release: buyer signed and outputs to the seller key sum to >= price.
  Refund : seller signed and outputs to the buyer key sum to >= price.
minting (minting policy, owner key baked in)
  OWNER = 0x0a * 28 ; token name "TKN"
  Redeemer any (Constr 0 [] used)
  Accept iff OWNER signed and the own policy mints exactly {"TKN": 1}.
"""

from __future__ import annotations

import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))

from cost import contexts as C  # noqa: E402

I, B, Constr, List, Map = C.i, C.b, C.Constr, C.List, C.Map

# ---------------------------------------------------------------- constants
SELLER = b"S" * 28
BIDDER_A = b"A" * 28
BIDDER_B = b"B" * 28
RANDOM = b"R" * 28
BUYER = b"U" * 28
BENEFICIARY = b"V" * 28
OWNER = bytes([0x0A]) * 28
POLICY = b"P" * 28
OTHER_POLICY = b"Q" * 28
TOKEN = b"NFT"
MINT_TOKEN = b"TKN"
SCRIPT_HASH = b"H" * 28
OTHER_SCRIPT = b"O" * 28
TXID = b"t" * 32
REF = C.tx_out_ref(TXID, 0)

DEADLINE = 1000
MIN_BID = 100
PRICE = 1000


# ------------------------------------------------------------------ shapes
def addr_pkh(pkh: bytes) -> Constr:
    return Constr(0, (Constr(0, (B(pkh),)), C.nothing()))


def addr_script(h: bytes) -> Constr:
    return Constr(0, (Constr(1, (B(h),)), C.nothing()))


def value(lovelace: int, assets=()) -> Map:
    """Canonical output Value. An absent ADA entry denotes zero lovelace."""
    pairs = [(B(b""), Map(((B(b""), I(lovelace)),)))] if lovelace else []
    by_policy: dict[bytes, list] = {}
    for pol, tok, qty in assets:
        if qty:
            by_policy.setdefault(pol, []).append((tok, qty))
    # The ledger always emits Values sorted by policy id, then token name;
    # sorted-map lookups (Aiken stdlib) depend on it.
    for pol in sorted(by_policy):
        pairs.append((B(pol), Map(tuple((B(t), I(q)) for t, q in sorted(by_policy[pol])))))
    return Map(tuple(pairs))


def txout(addr, lovelace: int, assets=(), inline=None) -> Constr:
    datum = Constr(2, (inline,)) if inline is not None else Constr(0, ())
    return Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def txin(out) -> Constr:
    return Constr(0, (REF, out))


def interval(lo, hi) -> Constr:
    return Constr(0, (lo, hi))


NEG, POS = Constr(0, ()), Constr(2, ())


def fin(t: int) -> Constr:
    return Constr(1, (I(t),))


def closed(ext) -> Constr:
    return C.bound(ext, True)


def range_(lo, hi) -> Constr:
    return interval(closed(lo), closed(hi))


def spending(datum, ref=REF) -> Constr:
    return Constr(1, (ref, C.just(datum)))


def ctx(*, inputs, outputs=(), rng, sigs=(), redeemer, info, mint=None) -> Constr:
    tx = C.tx_info(
        inputs=inputs,
        outputs=outputs,
        validity=rng,
        signatories=list(sigs),
        tx_id=TXID,
        mint=mint,
    )
    return C.script_context(tx, redeemer, info)


@dataclass(frozen=True)
class Vector:
    name: str
    accept: bool
    ctx: Constr


# ----------------------------------------------------------------- auction
NFT = (POLICY, TOKEN, 1)


def _bid(who, amt):
    return Constr(0, (B(who), I(amt)))


TOP_NONE = Constr(1, ())


def top_some(who, amt):
    return Constr(0, (_bid(who, amt),))


def adatum(top, seller=SELLER, dl=DEADLINE):
    return Constr(0, (B(seller), B(POLICY), B(TOKEN), I(MIN_BID), I(dl), top))


def place(who, amt):
    return Constr(0, (B(who), I(amt)))


CLOSE = Constr(1, ())


def _auction(datum, outputs, rng, sigs, redeemer, info=None):
    own_in = txin(txout(addr_script(SCRIPT_HASH), 0, [NFT], datum))
    return ctx(
        inputs=[own_in],
        outputs=outputs,
        rng=rng,
        sigs=sigs,
        redeemer=redeemer,
        info=info if info is not None else spending(datum),
    )


def cont(lovelace, datum, addr=None, assets=(NFT,)):
    return txout(addr or addr_script(SCRIPT_HASH), lovelace, list(assets), datum)


R_BEFORE = range_(NEG, fin(999))
R_AT = range_(NEG, fin(1000))
R_POSINF = range_(NEG, POS)
R_AFTER = range_(fin(1000), POS)
R_L999 = range_(fin(999), POS)


def auction_vectors() -> list[Vector]:
    first_out = [cont(150, adatum(top_some(BIDDER_A, 150)))]

    def a1(*, rng=R_BEFORE, sigs=(BIDDER_A,), outputs=None, datum=None, redeemer=None):
        return _auction(
            datum or adatum(TOP_NONE),
            first_out if outputs is None else outputs,
            rng,
            sigs,
            redeemer or place(BIDDER_A, 150),
        )

    refund_a = txout(addr_pkh(BIDDER_A), 100)
    new_cont = cont(200, adatum(top_some(BIDDER_B, 200)))

    def outbid(outputs=None, sigs=(BIDDER_B,)):
        return _auction(
            adatum(top_some(BIDDER_A, 150)),
            [refund_a, refund_a, new_cont] if outputs is None else outputs,
            R_BEFORE,
            sigs,
            place(BIDDER_B, 200),
        )

    def close_win(rng=R_AFTER, sigs=(SELLER,), outputs=None):
        outs = (
            [txout(addr_pkh(SELLER), 200), txout(addr_pkh(BIDDER_B), 0, [NFT])]
            if outputs is None
            else outputs
        )
        return _auction(adatum(top_some(BIDDER_B, 200)), outs, rng, sigs, CLOSE)

    def close_nobid(sigs=(SELLER,), outputs=None):
        outs = [txout(addr_pkh(SELLER), 0, [NFT])] if outputs is None else outputs
        return _auction(adatum(TOP_NONE), outs, R_AFTER, sigs, CLOSE)

    def tampered(top, **kw):
        d = adatum(top, **kw)
        return a1(outputs=[cont(150, d)])

    V = Vector
    return [
        V("A1-first-bid", True, a1()),
        V("A2-outbid-split-refund-100+100", True, outbid()),
        V("A3-close-winner", True, close_win()),
        V("A4-close-no-bids", True, close_nobid()),
        V("A5-close-winner-signed-by-winner", True, close_win(sigs=(BIDDER_B,))),
        V("R1-wrong-purpose", False,
          _auction(adatum(TOP_NONE), first_out, R_BEFORE, (BIDDER_A,),
                   place(BIDDER_A, 150), info=Constr(0, (B(POLICY),)))),
        V("R2-missing-sig", False, a1(sigs=())),
        V("R3-at-deadline", False, a1(rng=R_AT)),
        V("R3b-posinf-upper", False, a1(rng=R_POSINF)),
        V("R4-not-greater", False,
          _auction(adatum(top_some(BIDDER_A, 150)),
                   [txout(addr_pkh(BIDDER_A), 100), txout(addr_pkh(BIDDER_A), 100),
                    cont(150, adatum(top_some(BIDDER_B, 150)))],
                   R_BEFORE, (BIDDER_B,), place(BIDDER_B, 150))),
        V("R4b-below-minbid", False,
          a1(outputs=[cont(50, adatum(top_some(BIDDER_A, 50)))],
             redeemer=place(BIDDER_A, 50))),
        V("R5-short-refund", False, outbid(outputs=[txout(addr_pkh(BIDDER_A), 100), new_cont])),
        V("R5b-no-refund", False, outbid(outputs=[new_cont])),
        V("R5c-refund-wrong-pkh", False,
          outbid(outputs=[txout(addr_pkh(RANDOM), 150), new_cont])),
        V("R6-two-continuing", False,
          a1(outputs=[cont(150, adatum(top_some(BIDDER_A, 150)))] * 2)),
        V("R6b-no-continuing", False, a1(outputs=[])),
        V("R7-missing-nft", False,
          a1(outputs=[cont(150, adatum(top_some(BIDDER_A, 150)), assets=())])),
        V("R7b-underpaid-ada", False,
          a1(outputs=[cont(100, adatum(top_some(BIDDER_A, 150)))])),
        V("R7c-datum-wrong-bidder", False, tampered(top_some(BIDDER_B, 150))),
        V("R7c-datum-wrong-amount", False, tampered(top_some(BIDDER_A, 151))),
        V("R7c-datum-wrong-deadline", False, tampered(top_some(BIDDER_A, 150), dl=2000)),
        V("R7c-datum-wrong-seller", False, tampered(top_some(BIDDER_A, 150), seller=RANDOM)),
        V("R7e-other-script", False,
          a1(outputs=[cont(150, adatum(top_some(BIDDER_A, 150)),
                           addr=addr_script(OTHER_SCRIPT))])),
        V("R8-close-early", False, close_win(rng=range_(NEG, fin(999)))),
        V("R8b-close-lower-999", False, close_win(rng=R_L999)),
        V("R9-unauthorized-close", False, close_win(sigs=(RANDOM,))),
        V("R9b-underpaid-seller", False,
          close_win(outputs=[txout(addr_pkh(SELLER), 199), txout(addr_pkh(BIDDER_B), 0, [NFT])])),
        V("R9c-nft-not-to-winner", False,
          close_win(outputs=[txout(addr_pkh(SELLER), 200), txout(addr_pkh(BIDDER_B), 0)])),
        V("R9d-nobid-close-unsigned", False, close_nobid(sigs=(RANDOM,))),
        V("R9e-nft-not-returned", False,
          close_nobid(outputs=[txout(addr_pkh(RANDOM), 0, [NFT])])),
    ]


# ----------------------------------------------------------------- vesting
def vesting_vectors() -> list[Vector]:
    datum = Constr(0, (B(BENEFICIARY), I(DEADLINE)))
    unit = Constr(0, ())

    def v(rng, sigs, info=None):
        return ctx(inputs=[txin(txout(addr_script(SCRIPT_HASH), 5000))], rng=rng,
                   sigs=sigs, redeemer=unit,
                   info=info if info is not None else spending(datum))

    V = Vector
    return [
        V("V1-after-deadline-signed", True, v(range_(fin(1001), POS), (BENEFICIARY,))),
        V("V2-late-multi-signer", True, v(range_(fin(5000), POS), (RANDOM, BENEFICIARY))),
        V("V3-bounded-range", True, v(range_(fin(2000), fin(3000)), (BENEFICIARY,))),
        V("R1-unsigned", False, v(range_(fin(1001), POS), ())),
        V("R2-wrong-signer", False, v(range_(fin(1001), POS), (RANDOM,))),
        V("R3-at-deadline", False, v(range_(fin(1000), POS), (BENEFICIARY,))),
        V("R4-before-deadline", False, v(range_(fin(999), POS), (BENEFICIARY,))),
        V("R5-neg-inf-lower", False, v(range_(NEG, POS), (BENEFICIARY,))),
        V("R6-wrong-purpose", False,
          v(range_(fin(1001), POS), (BENEFICIARY,), info=Constr(0, (B(POLICY),)))),
    ]


# ------------------------------------------------------------------ escrow
def escrow_vectors() -> list[Vector]:
    datum = Constr(0, (B(BUYER), B(SELLER), I(PRICE)))
    release, refund = Constr(0, ()), Constr(1, ())

    def e(redeemer, sigs, outputs, info=None):
        return ctx(inputs=[txin(txout(addr_script(SCRIPT_HASH), PRICE))],
                   outputs=outputs, rng=range_(fin(0), POS), sigs=sigs,
                   redeemer=redeemer,
                   info=info if info is not None else spending(datum))

    V = Vector
    return [
        V("E1-release", True, e(release, (BUYER,), [txout(addr_pkh(SELLER), PRICE)])),
        V("E2-release-split-outputs", True,
          e(release, (BUYER,), [txout(addr_pkh(SELLER), 600), txout(addr_pkh(SELLER), 400)])),
        V("E3-release-overpay", True, e(release, (BUYER,), [txout(addr_pkh(SELLER), 1500)])),
        V("E4-refund", True, e(refund, (SELLER,), [txout(addr_pkh(BUYER), PRICE)])),
        V("R1-release-unsigned", False, e(release, (), [txout(addr_pkh(SELLER), PRICE)])),
        V("R2-release-signed-by-seller", False,
          e(release, (SELLER,), [txout(addr_pkh(SELLER), PRICE)])),
        V("R3-release-underpaid", False,
          e(release, (BUYER,), [txout(addr_pkh(SELLER), PRICE - 1)])),
        V("R4-release-wrong-payee", False,
          e(release, (BUYER,), [txout(addr_pkh(RANDOM), PRICE)])),
        V("R5-refund-signed-by-buyer", False,
          e(refund, (BUYER,), [txout(addr_pkh(BUYER), PRICE)])),
        V("R6-refund-underpaid", False,
          e(refund, (SELLER,), [txout(addr_pkh(BUYER), PRICE - 1)])),
        V("R7-refund-wrong-payee", False,
          e(refund, (SELLER,), [txout(addr_pkh(SELLER), PRICE)])),
        V("R8-bad-redeemer-tag", False,
          e(Constr(2, ()), (BUYER,), [txout(addr_pkh(SELLER), PRICE)])),
        V("R9-wrong-purpose", False,
          e(release, (BUYER,), [txout(addr_pkh(SELLER), PRICE)],
            info=Constr(0, (B(POLICY),)))),
    ]


# ----------------------------------------------------------------- minting
def mint_value(*entries) -> Map:
    """entries: (policy, token, qty). Minting maps carry no ADA entry."""
    by_policy: dict[bytes, list] = {}
    for pol, tok, qty in entries:
        by_policy.setdefault(pol, []).append((tok, qty))
    return Map(tuple(
        (B(p), Map(tuple((B(t), I(q)) for t, q in sorted(by_policy[p]))))
        for p in sorted(by_policy)))


def minting_vectors() -> list[Vector]:
    unit = Constr(0, ())

    def m(mint, sigs, info=None):
        return ctx(inputs=[txin(txout(addr_pkh(RANDOM), 5000))], rng=range_(fin(0), POS),
                   sigs=sigs, redeemer=unit,
                   info=info if info is not None else Constr(0, (B(POLICY),)),
                   mint=mint)

    V = Vector
    one = mint_value((POLICY, MINT_TOKEN, 1))
    return [
        V("M1-mint-one", True, m(one, (OWNER,))),
        V("M2-mint-one-with-foreign-policy", True,
          m(mint_value((OTHER_POLICY, b"x", 5), (POLICY, MINT_TOKEN, 1)), (OWNER, RANDOM))),
        V("R1-unsigned", False, m(one, ())),
        V("R2-wrong-signer", False, m(one, (RANDOM,))),
        V("R3-quantity-two", False, m(mint_value((POLICY, MINT_TOKEN, 2)), (OWNER,))),
        V("R4-burn", False, m(mint_value((POLICY, MINT_TOKEN, -1)), (OWNER,))),
        V("R5-wrong-token-name", False, m(mint_value((POLICY, b"ABC", 1)), (OWNER,))),
        V("R6-extra-token-same-policy", False,
          m(mint_value((POLICY, MINT_TOKEN, 1), (POLICY, b"ABC", 1)), (OWNER,))),
        V("R7-nothing-minted-under-policy", False,
          m(mint_value((OTHER_POLICY, MINT_TOKEN, 1)), (OWNER,))),
        V("R8-wrong-purpose", False,
          m(one, (OWNER,), info=spending(Constr(0, ())))),
    ]


WORKLOADS = {
    "auction": auction_vectors,
    "vesting": vesting_vectors,
    "escrow": escrow_vectors,
    "minting": minting_vectors,
}

if __name__ == "__main__":
    for name, fn in WORKLOADS.items():
        vs = fn()
        print(name, len(vs), "vectors,", sum(v.accept for v in vs), "accept")
