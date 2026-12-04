// Time-locked vesting contract.
// Reference implementation matching CABOL's test/contracts/vesting.cabol.
//
// Datum: Constr 0 [ByteArray(beneficiary_pkh), Int(deadline)]
// Logic: accept iff (beneficiary in signatories AND deadline < range_start)
//
// Note: Uses strict less-than (deadline < time) to match CABOL's
// VALIDATE TIME-RANGE IS AFTER which compiles to lessThanInteger.
//
// Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// Licensed under Apache 2.0

use aiken/collection/list
use aiken/interval.{Finite}
use cardano/transaction.{OutputReference, Transaction}

/// Vesting datum — field order matches CABOL LINKAGE encoding.
pub type VestingDatum {
  beneficiary: ByteArray,
  deadline: Int,
}

validator vesting {
  spend(
    datum_opt: Option<VestingDatum>,
    _redeemer: Data,
    _input: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt

    // Check 1: beneficiary must have signed the transaction
    let must_be_signed =
      list.has(self.extra_signatories, datum.beneficiary)

    // Check 2: validity range lower bound must be strictly after deadline
    // Uses strict < to match CABOL's lessThanInteger(deadline, range_start)
    let must_be_after_deadline =
      when self.validity_range.lower_bound.bound_type is {
        Finite(tx_earliest_time) -> datum.deadline < tx_earliest_time
        _ -> False
      }

    must_be_signed && must_be_after_deadline
  }
}
