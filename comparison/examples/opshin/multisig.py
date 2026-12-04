# Source: OpShin examples
# Multi-signature wallet requiring M of N signatures

from opshin.prelude import *

@dataclass
class MultisigDatum(PlutusData):
    signatories: List[PubKeyHash]
    threshold: int

def validator(datum: MultisigDatum, redeemer: None, context: ScriptContext) -> None:
    """
    Multi-signature validator requiring threshold signatures
    """
    # Count valid signatures
    valid_signatures = 0
    for signatory in datum.signatories:
        if signatory in context.tx_info.signatories:
            valid_signatures += 1
    
    # Check threshold is met
    assert valid_signatures >= datum.threshold, f"Need {datum.threshold} signatures, got {valid_signatures}"