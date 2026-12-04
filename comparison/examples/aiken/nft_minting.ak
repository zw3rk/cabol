// Source: https://aiken-lang.org/example--gift-card
// NFT minting policy for creating unique tokens

use aiken/hash.{Blake2b_224, Hash}
use aiken/list
use aiken/transaction.{Mint, OutputReference, ScriptContext}
use aiken/transaction/credential.{VerificationKey}

type MintRedeemer {
  utxo_ref: OutputReference,
}

validator {
  fn nft_minting(_redeemer: MintRedeemer, context: ScriptContext) -> Bool {
    when context.purpose is {
      Mint(policy_id) -> {
        let minted_tokens = 
          context.transaction.mint
            |> value.from_minted_value
            |> value.tokens(policy_id)
            |> dict.to_list()

        // Check only one token is minted
        when minted_tokens is {
          [(token_name, amount)] -> {
            amount == 1 && 
            // Ensure UTxO is being spent (makes NFT unique)
            list.any(
              context.transaction.inputs,
              fn(input) { input.output_reference == redeemer.utxo_ref }
            )
          }
          _ -> False
        }
      }
      _ -> False
    }
  }
}