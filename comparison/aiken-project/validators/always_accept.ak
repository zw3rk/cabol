// Trivial validator that always accepts.
// Reference implementation for CABOL equivalence testing.
//
// Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// Licensed under Apache 2.0

use cardano/transaction.{OutputReference, Transaction}

validator always_accept {
  spend(
    _datum: Option<Data>,
    _redeemer: Data,
    _input: OutputReference,
    _self: Transaction,
  ) {
    True
  }
}
