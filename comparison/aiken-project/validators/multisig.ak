// N-of-5 multisig reference matching examples/aiken/multisig.cabol.
//
// Datum shape:
//   Constr 0 [List<ByteArray> signatories, Int threshold]

use aiken/collection/list
use cardano/transaction.{OutputReference, Transaction}

pub type MultisigDatum {
  signatories: List<ByteArray>,
  threshold: Int,
}

fn present(signers: List<ByteArray>, pkh: ByteArray) -> Int {
  if list.has(signers, pkh) {
    1
  } else {
    0
  }
}

validator multisig {
  spend(
    datum_opt: Option<MultisigDatum>,
    _redeemer: Data,
    _input: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt

    let votes =
      list.foldl(
        datum.signatories,
        0,
        fn(signer, total) { total + present(self.extra_signatories, signer) },
      )

    votes >= datum.threshold
  }

  else(_) {
    fail
  }
}
