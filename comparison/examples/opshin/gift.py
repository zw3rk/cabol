# Source: OpShin Book / https://github.com/OpShin/opshin
# Basic gift validator - funds can be claimed by specific beneficiary

from opshin.prelude import *

@dataclass
class GiftDatum(PlutusData):
    beneficiary: PubKeyHash

def validator(datum: GiftDatum, redeemer: None, context: ScriptContext) -> None:
    """
    Simple gift validator that allows only the beneficiary to claim funds
    """
    # Check that the beneficiary has signed the transaction
    assert datum.beneficiary in context.tx_info.signatories, "Beneficiary must sign"