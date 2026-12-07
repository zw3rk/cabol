// English auction (CU-005), spending validator.
//
// Datum:    AuctionDatum = Constr 0 [seller, policy, token, min_bid, deadline, top_bid]
//           top_bid      = SomeBid(Bid) (Constr 0) | NoBid (Constr 1)
// Redeemer: PlaceBid { bidder, amount } (Constr 0) | Close (Constr 1)
//
// Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// Licensed under Apache 2.0

use aiken/collection/list
use aiken/interval
use cardano/address.{VerificationKey}
use cardano/assets
use cardano/transaction.{InlineDatum, Output, OutputReference, Transaction}

pub type Bid {
  bidder: ByteArray,
  amount: Int,
}

pub type TopBid {
  SomeBid(Bid)
  NoBid
}

pub type AuctionDatum {
  seller: ByteArray,
  policy: ByteArray,
  token: ByteArray,
  min_bid: Int,
  deadline: Int,
  top_bid: TopBid,
}

pub type AuctionRedeemer {
  PlaceBid { bidder: ByteArray, amount: Int }
  Close
}

/// All outputs paid to the given verification key (no de-duplication).
fn outputs_to(outputs: List<Output>, pkh: ByteArray) -> List<Output> {
  list.filter(
    outputs,
    fn(o) { o.address.payment_credential == VerificationKey(pkh) },
  )
}

/// Total lovelace paid to the given key over all outputs.
fn paid_lovelace(outputs: List<Output>, pkh: ByteArray) -> Int {
  list.foldl(
    outputs_to(outputs, pkh),
    0,
    fn(o, acc) { acc + assets.lovelace_of(o.value) },
  )
}

/// Total quantity of the given asset held by outputs paid to the key.
fn paid_tokens(
  outputs: List<Output>,
  pkh: ByteArray,
  policy: ByteArray,
  token: ByteArray,
) -> Int {
  list.foldl(
    outputs_to(outputs, pkh),
    0,
    fn(o, acc) { acc + assets.quantity_of(o.value, policy, token) },
  )
}

validator auction {
  spend(
    datum_opt: Option<AuctionDatum>,
    redeemer: AuctionRedeemer,
    own_ref: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt
    when redeemer is {
      PlaceBid { bidder, amount } -> {
        let signed = list.has(self.extra_signatories, bidder)
        // Upper bound must be finite and strictly before the deadline.
        let in_time =
          interval.is_entirely_before(self.validity_range, datum.deadline)
        let bid_ok =
          when datum.top_bid is {
            NoBid -> amount >= datum.min_bid
            SomeBid(prev) ->
              amount > prev.amount && paid_lovelace(
                self.outputs,
                prev.bidder,
              ) >= prev.amount
          }
        expect Some(own_input) = transaction.find_input(self.inputs, own_ref)
        let own_address = own_input.output.address
        expect [continuing] =
          list.filter(self.outputs, fn(o) { o.address == own_address })
        expect InlineDatum(raw) = continuing.datum
        expect new_datum: AuctionDatum = raw
        let expected =
          AuctionDatum {
            ..datum,
            top_bid: SomeBid(Bid { bidder, amount }),
          }
        signed && in_time && bid_ok && assets.lovelace_of(continuing.value) >= amount && assets.quantity_of(
          continuing.value,
          datum.policy,
          datum.token,
        ) >= 1 && new_datum == expected
      }
      Close -> {
        // Lower bound must be finite and >= deadline.
        let after_deadline =
          interval.is_entirely_after(self.validity_range, datum.deadline - 1)
        after_deadline && when datum.top_bid is {
          SomeBid(win) ->
            (list.has(self.extra_signatories, datum.seller) || list.has(
              self.extra_signatories,
              win.bidder,
            )) && paid_lovelace(self.outputs, datum.seller) >= win.amount && paid_tokens(
              self.outputs,
              win.bidder,
              datum.policy,
              datum.token,
            ) >= 1
          NoBid ->
            list.has(self.extra_signatories, datum.seller) && paid_tokens(
              self.outputs,
              datum.seller,
              datum.policy,
              datum.token,
            ) >= 1
        }
      }
    }
  }
}
