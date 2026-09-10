# WO GEN-5 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

1. Unfold a **finite DAG** of non-recursive helpers, not only one:

   ```
   pred tx_signatory(payment_key_hash::out) is nondet.
   pred payee(payment_key_hash::in) is semidet.
   pred signed(payment_key_hash::in) is semidet.
   pred approved(payment_key_hash::out) is semidet.
   pred ok(payment_key_hash::out) is semidet.
   payee("<56-hex>").
   signed(X) :- tx_signatory(X).
   approved(X) :- payee(X), signed(X).
   ok(X) :- approved(X).
   ```

   GEN-4 `unfold_one_nonrecursive_helper` only handles exactly two rules.
   Unfold until one query remains or no progress. Bound by rule count.
   Cycles fail-close.

2. Minting without FC04 names. A typed program whose body is
   `mints_exactly_one` (or user head `go :- mints_exactly_one`) compiles
   as Minting. Do not require `fc04_*` / `oneshot` / `authority_spent`.

3. Extra ghost predicate still fail-closes. GEN-4 single helper still
   compiles. CLI `compile FILE` still owns the product (library tests
   sufficient unless mint/DAG only work on CLI).

## Tests

- − two-level helper DAG compiles; eval signer keys.
- + mint-only `mints_exactly_one` (user head) compiles as Minting.
- + GEN-4 single `signed` helper still compiles.
- − cyclic helpers / extra ghost fail-close.

Focused dune tests + commit.
