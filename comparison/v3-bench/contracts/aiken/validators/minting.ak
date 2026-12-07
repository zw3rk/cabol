// Owner-gated single-token minting policy.
//
// Accept iff OWNER signed and the own policy mints exactly {"TKN": 1}.
//
// Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// Licensed under Apache 2.0

use aiken/collection/dict
use aiken/collection/list
use cardano/assets
use cardano/transaction.{Transaction}

/// 28 bytes of 0x0a.
const owner: ByteArray =
  #"0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a"

/// Token name "TKN".
const token_name: ByteArray = #"544b4e"

validator minting {
  mint(_redeemer: Data, policy_id: ByteArray, self: Transaction) {
    let minted = dict.to_pairs(assets.tokens(self.mint, policy_id))
    list.has(self.extra_signatories, owner) && minted == [
      Pair(token_name, 1),
    ]
  }
}
