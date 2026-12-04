# Source: https://github.com/OpShin/opshin-pioneer-program/src/week05
# NFT minting policy - creates unique NFTs

from opshin.prelude import *

@dataclass
class MintRedeemer(PlutusData):
    utxo_to_spend: TxOutRef  # UTXO that makes this NFT unique

def policy(redeemer: MintRedeemer, context: ScriptContext) -> None:
    """
    NFT minting policy that ensures uniqueness by consuming a specific UTXO
    """
    purpose = context.purpose
    assert isinstance(purpose, Minting), "Wrong script purpose"
    
    # Check that the specified UTXO is being spent
    utxo_spent = False
    for inp in context.tx_info.inputs:
        if inp.out_ref == redeemer.utxo_to_spend:
            utxo_spent = True
            break
    
    assert utxo_spent, "Required UTXO not spent"
    
    # Check only one token is minted
    minted = context.tx_info.mint[purpose.policy_id]
    total_minted = 0
    for token_name, amount in minted.items():
        total_minted += amount
    
    assert total_minted == 1, "Must mint exactly one token"