// Source: https://github.com/Anastasia-Labs/aiken-multisig
// Multi-signature wallet requiring M of N signatures

use aiken/hash.{Blake2b_224, Hash}
use aiken/list
use aiken/transaction.{ScriptContext}
use aiken/transaction/credential.{VerificationKey}

type MultisigDatum {
  signatories: List<Hash<Blake2b_224, VerificationKey>>,
  threshold: Int,
}

validator {
  fn multisig(datum: MultisigDatum, _redeemer: Data, context: ScriptContext) -> Bool {
    let signatures_present =
      list.filter(
        datum.signatories,
        fn(signatory) {
          list.has(context.transaction.extra_signatories, signatory)
        },
      )
    
    list.length(signatures_present) >= datum.threshold
  }
}