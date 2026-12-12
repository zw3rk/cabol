"""Escrow (v3-bench workload), OpShin Python -> UPLC.

Wire ABI: Datum Constr 0 [buyer, seller, price];
Redeemer Release Constr 0 [] | Refund Constr 1 [].
Release: buyer signed, outputs to seller sum >= price.
Refund: seller signed, outputs to buyer sum >= price.
"""

from dataclasses import dataclass

from opshin.prelude import *


@dataclass(unsafe_hash=True)
class EscrowDatum(PlutusData):
    CONSTR_ID = 0
    buyer: PubKeyHash
    seller: PubKeyHash
    price: int


@dataclass(unsafe_hash=True)
class Release(PlutusData):
    CONSTR_ID = 0


@dataclass(unsafe_hash=True)
class Refund(PlutusData):
    CONSTR_ID = 1


EscrowRedeemer = Union[Release, Refund]


# The V3 spending purpose carries the optional datum:
# Spending = Constr 1 [TxOutRef, Maybe Datum]. OpShin's api_v3 Spending
# models only the reference, so the purpose is redeclared here with the
# datum field (isinstance on PlutusData checks the constructor id).
@dataclass(unsafe_hash=True)
class SomeDatum(PlutusData):
    CONSTR_ID = 0
    datum: Datum


@dataclass(unsafe_hash=True)
class NoDatum(PlutusData):
    CONSTR_ID = 1


@dataclass(unsafe_hash=True)
class SpendingPurpose(PlutusData):
    CONSTR_ID = 1
    tx_out_ref: TxOutRef
    datum: Union[SomeDatum, NoDatum]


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


def validator(context: ScriptContext) -> None:
    tx = context.transaction
    purpose_raw: Datum = context.purpose
    if isinstance(purpose_raw, SpendingPurpose):
        maybe_datum = purpose_raw.datum
        if isinstance(maybe_datum, SomeDatum):
            datum = maybe_datum.datum
            if isinstance(datum, EscrowDatum):
                redeemer = context.redeemer
                if isinstance(redeemer, Release):
                    assert signed_by(tx, datum.buyer), "buyer must sign release"
                    assert lovelace_paid_to(tx, datum.seller) >= datum.price, "seller underpaid"
                elif isinstance(redeemer, Refund):
                    assert signed_by(tx, datum.seller), "seller must sign refund"
                    assert lovelace_paid_to(tx, datum.buyer) >= datum.price, "buyer underpaid"
                else:
                    assert False, "unknown redeemer"
            else:
                assert False, "bad datum"
        else:
            assert False, "expected an inline datum"
    else:
        assert False, "expected spending purpose"
