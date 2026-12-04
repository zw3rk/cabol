# Source: https://github.com/orcfax/vesting-oracle-smart-contract-example
# Oracle contract that publishes data on-chain

from opshin.prelude import *

@dataclass
class OracleDatum(PlutusData):
    oracle_nft: bytes          # NFT that identifies the oracle
    value: int                 # Current oracle value (e.g., price)
    timestamp: POSIXTime       # When value was updated
    
@dataclass
class OracleRedeemer(PlutusData):
    CONTINUE: ClassVar[int] = 0
    UPDATE: ClassVar[int] = 1
    action: int
    new_value: int
    new_timestamp: POSIXTime

def validator(datum: OracleDatum, redeemer: OracleRedeemer, context: ScriptContext) -> None:
    """
    Oracle validator that allows updates from oracle operator
    """
    if redeemer.action == OracleRedeemer.UPDATE:
        # Check oracle NFT is present in input
        has_oracle_nft = False
        for inp in context.tx_info.inputs:
            if datum.oracle_nft in inp.output.value:
                has_oracle_nft = True
                break
        
        assert has_oracle_nft, "Oracle NFT not found"
        
        # Check new timestamp is after old one
        assert redeemer.new_timestamp > datum.timestamp, "Invalid timestamp"
        
        # Check output has updated datum
        continuing_output = None
        for output in context.tx_info.outputs:
            if output.address == context.spending_input.output.address:
                continuing_output = output
                break
        
        assert continuing_output is not None, "No continuing output"
        
        # Verify new datum
        new_datum = OracleDatum(
            oracle_nft=datum.oracle_nft,
            value=redeemer.new_value,
            timestamp=redeemer.new_timestamp
        )
        assert continuing_output.datum == OutputDatum(new_datum), "Invalid output datum"
        
    elif redeemer.action == OracleRedeemer.CONTINUE:
        # Just reference the oracle value - no changes needed
        pass
    else:
        assert False, "Invalid action"