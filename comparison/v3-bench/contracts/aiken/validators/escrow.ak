// Two-party escrow, spending validator.
//
// Datum:    EscrowDatum = Constr 0 [buyer, seller, price]
// Redeemer: Release (Constr 0) | Refund (Constr 1)
//
// Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// Licensed under Apache 2.0

use aiken/collection/list
use cardano/address.{VerificationKey}
use cardano/assets
use cardano/transaction.{Output, OutputReference, Transaction}

pub type EscrowDatum {
  buyer: ByteArray,
  seller: ByteArray,
  price: Int,
}

pub type EscrowRedeemer {
  Release
  Refund
}

/// Total lovelace paid to the given key over all outputs.
fn paid_lovelace(outputs: List<Output>, pkh: ByteArray) -> Int {
  outputs
    |> list.filter(fn(o) { o.address.payment_credential == VerificationKey(pkh) })
    |> list.foldl(0, fn(o, acc) { acc + assets.lovelace_of(o.value) })
}

validator escrow {
  spend(
    datum_opt: Option<EscrowDatum>,
    redeemer: EscrowRedeemer,
    _own_ref: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt
    when redeemer is {
      Release ->
        list.has(self.extra_signatories, datum.buyer) && paid_lovelace(
          self.outputs,
          datum.seller,
        ) >= datum.price
      Refund ->
        list.has(self.extra_signatories, datum.seller) && paid_lovelace(
          self.outputs,
          datum.buyer,
        ) >= datum.price
    }
  }
}
