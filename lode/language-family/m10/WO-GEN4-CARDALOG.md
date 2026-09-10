# WO GEN-4 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

1. **Helper Horn rule.** One extra non-recursive rule that names an
   enrolled slot must unfold:

   ```
   pred tx_signatory(payment_key_hash::out) is nondet.
   pred payee(payment_key_hash::in) is semidet.
   pred signed(payment_key_hash::in) is semidet.
   pred ok(payment_key_hash::out) is semidet.
   payee("<56-hex>").
   signed(X) :- tx_signatory(X).
   ok(X) :- payee(X), signed(X).
   ```

   Today `family_ports` often requires `rules checked = 1`. Unfold
   `signed` into the query body. Public `Surface.compile` must produce
   artifacts; eval the signer.

2. **CLI product owner.** `cardalog compile FILE` (no `--flagship`)
   currently prefers bounded-auth and only falls through to Surface on
   `Phase_specialization`. A GEN-1/GEN-3 `payee`/`ok` (or helper) source
   must compile from the **CLI** the same way as `Surface.compile`.
   `--flagship` remains an optional catalog overlay; it must not be
   required. Do not swallow parse errors.

3. Recursive helper (`signed(X) :- signed(X)`) fail-closes. Extra ghost
   predicate still fail-closes. GEN-3 generic paid still compiles.

## Tests

- − helper `signed` + `ok` compiles via `Surface.compile`; eval keys.
- + CLI `cardalog compile` of that source (or GEN-1 `payee`/`ok`) with
  only `-o` emits UPLC (dune setenv CLI).
- + GEN-3 `go` paid-sum without helper still compiles.
- − recursive helper / extra ghost fail-closes.

Focused dune tests + commit.
