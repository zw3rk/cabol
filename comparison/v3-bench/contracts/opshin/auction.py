"""English auction CU-005 (v3-bench workload), OpShin Python -> UPLC.

Wire ABI (comparison/v3-bench/vectors.py):
  Datum    Constr 0 [seller, policy, token, minBid, deadline, topBid]
           topBid = SomeBid(Bid) Constr 0 | NoBid Constr 1
  Redeemer PlaceBid(bidder, amount) Constr 0 | Close Constr 1 []
"""

from dataclasses import dataclass

from opshin.prelude import *


@dataclass(unsafe_hash=True)
class Bid(PlutusData):
    CONSTR_ID = 0
    bidder: PubKeyHash
    amount: int


@dataclass(unsafe_hash=True)
class SomeBid(PlutusData):
    CONSTR_ID = 0
    bid: Bid


@dataclass(unsafe_hash=True)
class NoBid(PlutusData):
    CONSTR_ID = 1


TopBid = Union[SomeBid, NoBid]


@dataclass(unsafe_hash=True)
class AuctionDatum(PlutusData):
    CONSTR_ID = 0
    seller: PubKeyHash
    policy: PolicyId
    token: TokenName
    min_bid: int
    deadline: int
    top_bid: TopBid


@dataclass(unsafe_hash=True)
class PlaceBid(PlutusData):
    CONSTR_ID = 0
    bidder: PubKeyHash
    amount: int


@dataclass(unsafe_hash=True)
class Close(PlutusData):
    CONSTR_ID = 1


AuctionRedeemer = Union[PlaceBid, Close]


def signed_by(tx: TxInfo, pkh: PubKeyHash) -> bool:
    result = False
    for s in tx.signatories:
        if s == pkh:
            result = True
    return result


def lovelace_paid_to(tx: TxInfo, pkh: PubKeyHash) -> int:
    total = 0
    for o in tx.outputs:
        cred = o.address.payment_credential
        if isinstance(cred, PubKeyCredential):
            if cred.credential_hash == pkh:
                total = total + o.value.get(b"", {b"": 0}).get(b"", 0)
    return total


def tokens_paid_to(tx: TxInfo, pkh: PubKeyHash, policy: PolicyId, token: TokenName) -> int:
    total = 0
    for o in tx.outputs:
        cred = o.address.payment_credential
        if isinstance(cred, PubKeyCredential):
            if cred.credential_hash == pkh:
                total = total + o.value.get(policy, {b"": 0}).get(token, 0)
    return total


def place_bid(context: ScriptContext, datum: AuctionDatum, red: PlaceBid) -> None:
    tx = context.transaction
    assert signed_by(tx, red.bidder), "bidder must sign"
    upper = tx.validity_range.upper_bound.limit
    assert isinstance(upper, FinitePOSIXTime), "upper bound must be finite"
    assert upper.time < datum.deadline, "bid at or after deadline"
    top = datum.top_bid
    if isinstance(top, SomeBid):
        prev = top.bid
        assert red.amount > prev.amount, "bid must outbid previous"
        assert lovelace_paid_to(tx, prev.bidder) >= prev.amount, "previous bidder not refunded"
    else:
        assert red.amount >= datum.min_bid, "bid below minimum"
    purpose = context.purpose
    assert isinstance(purpose, Spending), "expected spending purpose"
    own = own_spent_utxo(tx.inputs, purpose)
    own_addr = own.address
    count = 0
    cont: TxOut = own
    for o in tx.outputs:
        if o.address == own_addr:
            count = count + 1
            cont = o
    assert count == 1, "exactly one continuing output required"
    assert cont.value.get(b"", {b"": 0}).get(b"", 0) >= red.amount, "continuing underpaid"
    assert cont.value.get(datum.policy, {b"": 0}).get(datum.token, 0) >= 1, "continuing missing token"
    cont_datum = cont.datum
    assert isinstance(cont_datum, SomeOutputDatum), "continuing datum must be inline"
    nxt = cont_datum.datum
    assert isinstance(nxt, AuctionDatum), "bad continuing datum"
    assert nxt.seller == datum.seller, "continuing seller changed"
    assert nxt.policy == datum.policy, "continuing policy changed"
    assert nxt.token == datum.token, "continuing token changed"
    assert nxt.min_bid == datum.min_bid, "continuing minBid changed"
    assert nxt.deadline == datum.deadline, "continuing deadline changed"
    ntop = nxt.top_bid
    assert isinstance(ntop, SomeBid), "continuing top bid missing"
    assert ntop.bid.bidder == red.bidder, "continuing bidder changed"
    assert ntop.bid.amount == red.amount, "continuing amount changed"


def close(context: ScriptContext, datum: AuctionDatum) -> None:
    tx = context.transaction
    lower = tx.validity_range.lower_bound.limit
    assert isinstance(lower, FinitePOSIXTime), "lower bound must be finite"
    assert lower.time >= datum.deadline, "close before deadline"
    top = datum.top_bid
    if isinstance(top, SomeBid):
        win = top.bid
        assert signed_by(tx, datum.seller) or signed_by(tx, win.bidder), "seller or winner must sign"
        assert lovelace_paid_to(tx, datum.seller) >= win.amount, "seller underpaid at close"
        assert tokens_paid_to(tx, win.bidder, datum.policy, datum.token) >= 1, "winner missing token"
    else:
        assert signed_by(tx, datum.seller), "seller must sign no-bid close"
        assert tokens_paid_to(tx, datum.seller, datum.policy, datum.token) >= 1, "seller missing token"


def validator(context: ScriptContext) -> None:
    tx = context.transaction
    purpose = context.purpose
    assert isinstance(purpose, Spending), "expected spending purpose"
    own = own_spent_utxo(tx.inputs, purpose)
    datum = resolve_datum_unsafe(own, tx)
    assert isinstance(datum, AuctionDatum), "bad datum"
    redeemer = context.redeemer
    if isinstance(redeemer, PlaceBid):
        place_bid(context, datum, redeemer)
    elif isinstance(redeemer, Close):
        close(context, datum)
    else:
        assert False, "unknown redeemer"
