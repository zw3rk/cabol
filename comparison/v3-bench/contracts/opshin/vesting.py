"""Vesting (v3-bench workload), OpShin Python -> UPLC.

Wire ABI (comparison/v3-bench/vectors.py):
  Datum    Constr 0 [beneficiary: bytes28, deadline: int]
  Redeemer ignored
  Accept iff beneficiary signed and the validity lower bound is finite
  with deadline < lower.
"""

from dataclasses import dataclass

from opshin.prelude import *


@dataclass(unsafe_hash=True)
class VestingDatum(PlutusData):
    CONSTR_ID = 0
    beneficiary: PubKeyHash
    deadline: int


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


def validator(context: ScriptContext) -> None:
    tx = context.transaction
    purpose_raw: Datum = context.purpose
    if isinstance(purpose_raw, SpendingPurpose):
        maybe_datum = purpose_raw.datum
        if isinstance(maybe_datum, SomeDatum):
            datum = maybe_datum.datum
            if isinstance(datum, VestingDatum):
                assert signed_by(tx, datum.beneficiary), "beneficiary must sign"
                lower = tx.validity_range.lower_bound.limit
                assert isinstance(lower, FinitePOSIXTime), "lower bound must be finite"
                assert datum.deadline < lower.time, "deadline not passed"
            else:
                assert False, "bad datum"
        else:
            assert False, "expected an inline datum"
    else:
        assert False, "expected spending purpose"
