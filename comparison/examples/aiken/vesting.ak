// Source: https://aiken-lang.org/example--vesting
// Time-locked vesting contract
// Funds can only be withdrawn after the vesting period

use aiken/hash.{Blake2b_224, Hash}
use aiken/interval.{Finite}
use aiken/list
use aiken/transaction.{ScriptContext, Spend, ValidityRange}
use aiken/transaction/credential.{VerificationKey}

type VestingDatum {
  beneficiary: Hash<Blake2b_224, VerificationKey>,
  deadline: Int,
}

validator {
  fn vesting(datum: VestingDatum, _redeemer: Data, ctx: ScriptContext) {
    when ctx.purpose is {
      Spend(_) -> {
        let must_be_signed = 
          list.has(ctx.transaction.extra_signatories, datum.beneficiary)
        
        let must_be_after_deadline = 
          when ctx.transaction.validity_range.lower_bound.bound_type is {
            Finite(tx_earliest_time) -> datum.deadline <= tx_earliest_time
            _ -> False
          }
        
        must_be_signed && must_be_after_deadline
      }
      _ -> False
    }
  }
}