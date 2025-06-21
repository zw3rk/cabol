# Source: https://github.com/OpShin/opshin-starter-kit
# Time-locked vesting contract with fee support

from opshin.prelude import *

@dataclass
class VestingDatum(PlutusData):
    beneficiary: PubKeyHash
    deadline: POSIXTime
    fee_address: Address  # Address to receive fees
    fee_amount: int      # Fee amount in lovelace

def validator(datum: VestingDatum, redeemer: None, context: ScriptContext) -> None:
    """
    Vesting contract that releases funds after deadline with fee payment
    """
    # Check beneficiary has signed
    assert datum.beneficiary in context.tx_info.signatories, "Beneficiary must sign"
    
    # Check deadline has passed
    assert context.tx_info.valid_range.lower_bound.time >= datum.deadline, "Deadline not reached"
    
    # Check fee is paid
    fee_paid = False
    for output in context.tx_info.outputs:
        if output.address == datum.fee_address and output.value.get(b"", {}).get(b"", 0) >= datum.fee_amount:
            fee_paid = True
            break
    
    assert fee_paid, "Fee not paid"