// One-shot NFT minting reference matching examples/aiken/nft_minting.cabol.
//
// Logic:
//   1. The authorising UTxO must be consumed exactly once.
//   2. Exactly one asset under the current policy must be minted.
//   3. That asset's quantity must be 1.

use aiken/collection/list
use cardano/assets
use cardano/transaction.{Input, OutputReference, Transaction}

const mint_auth_ref: OutputReference =
  OutputReference(
    #"a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2",
    0,
  )

fn count_auth_inputs(inputs: List<Input>) -> Int {
  list.count(inputs, fn(input) { input.output_reference == mint_auth_ref })
}

fn policy_asset_count(
  minted_assets: List<(ByteArray, ByteArray, Int)>,
  policy_id: ByteArray,
) -> Int {
  list.count(
    minted_assets,
    fn(minted_asset) {
      let (asset_policy, _asset_name, _quantity) = minted_asset
      asset_policy == policy_id
    },
  )
}

fn policy_quantity(
  minted_assets: List<(ByteArray, ByteArray, Int)>,
  policy_id: ByteArray,
) -> Int {
  list.foldl(
    minted_assets,
    0,
    fn(minted_asset, total) {
      let (asset_policy, _asset_name, quantity) = minted_asset
      if asset_policy == policy_id {
        total + quantity
      } else {
        total
      }
    },
  )
}

validator nft_minting {
  mint(_redeemer: Data, policy_id: ByteArray, self: Transaction) {
    let minted_assets = assets.flatten(self.mint)

    and {
      count_auth_inputs(self.inputs) == 1,
      policy_asset_count(minted_assets, policy_id) == 1,
      policy_quantity(minted_assets, policy_id) == 1,
    }
  }

  else(_) {
    fail
  }
}
