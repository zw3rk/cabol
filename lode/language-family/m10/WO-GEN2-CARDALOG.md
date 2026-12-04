# WO GEN-2 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

`fc05_dispatch_family.ml` forces `claim_tag = 0`, `cancel_tag = 1`, and
datum indices 0/2/3 and 1 (vault ABI).

## Do now

1. Redeemer Constr tags are the **source** `claim_tag` / `cancel_tag`
   integers (or equivalent). Do not refuse a tag solely because it is
   not 0 or 1. Distinct tags still required.
2. Datum field indices come from a **declared layout**, not English
   vault slots. Prefer an ordered fact/declaration, e.g. fields of a
   datum record or the order of unary datum field predicates the
   program declares. Document the rule in the test.
3. A dispatch program whose datum fields are `owner` / `guardian` /
   `unlock` / `floor` (or a shorter owner/unlock pair) must compile
   those indices. Do not require `beneficiary`/`custodian`.
4. Named `try_fc05_claim_exact` may remain as a fallback only when the
   generic dispatch+datum layout admits nothing; it must not be the
   only datum product path.

## Tests

- − owner/unlock (or four-field user names) dispatch compiles; eval
  uses the source tags and declared field order.
- + existing `claim_tag(0)` / `cancel_tag(1)` / beneficiary examples
  still compile (they declare that ABI).
- − unknown extra datum field fail-closes.

Focused dune tests + commit.
