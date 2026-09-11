# WO GEN-11 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

GEN-4/5 unfold a finite acyclic DAG of Horn helpers into one query,
then reuse enrolled ports. Recursion, negation, unused extra Horn, and
aggregate-as-helper still fail-close. That is not full SLD.

1. **One extra enrolled conjunct after DAG unfold.** After unfold,
   admit **one** extra enrolled primitive (signer, validity, paid,
   sha256, mint, authority) in source order if today’s generic ports
   drop it. Example: user-named signer + sha256 + validity.

   ```
   pred payee(payment_key_hash::in) is semidet.
   pred lock(string::in) is semidet.
   pred floor(integer::in) is semidet.
   pred signed(payment_key_hash::out) is semidet.
   pred go(payment_key_hash::out) is semidet.
   payee("<56-hex>").
   lock("<64-hex-digest>").
   floor(1000).
   signed(X) :- payee(X), tx_signatory(X).
   go(X) :- signed(X), lock(D), tx_validity_lower(T), T >= 1000.
   ```

   (Adjust atoms to the enrolled surface you already have: GEN-6
   hashlock uses `lock(Digest)` / sha256 of live redeemer bytes.)
   If the backend cannot compose those legs, fail closed with a
   **shape** code, not an FC06 name.

2. **Negation.** Do **not** add general NAF. A negated enrolled atom
   as the whole policy (`go :- not tx_signatory(X).` or equivalent)
   fail-closes located. Must **not** become always-accept.

3. **Matcher non-steal.** A user-named program that matches a generic
   port (GEN-1 payee/ok, GEN-10 take/drop) must not be stolen by
   `try_fc05_claim_exact` / `try_fc06_*` / `Fc05_dispatch_family` into
   a **different** residual. Extra unexplained predicate still has
   **no** artifacts (GEN-1 extra-ghost).

4. Named matchers stay as fallbacks. Do not delete them. Do not add
   Prolog-complete SLD or recursive Horn.

## Tests

Dedicated stanza `test_gen11_bounded_horn`.

- − one extra enrolled conjunct after unfold compiles **or** shape
  fail-close (not FC06). Prefer compile of signer+sha256 (validity
  optional).
- − `not tx_signatory` as whole policy fail-closes; not always-accept.
- − user-named generic port is not stolen by a named matcher.
- − extra ghost still no artifacts.
- + GEN-5 helper DAG / mint-only still compiles.

Focused dune tests + commit.
