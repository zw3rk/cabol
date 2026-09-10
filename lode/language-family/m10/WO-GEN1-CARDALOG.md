# WO GEN-1 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

`try_compile_checked` first-matches named contracts (`fc05_claim`,
`beneficiary`, `hashlock`). Generic ports (`try_bound_hex_pkh_policy`,
signer-only, paid-sum, validity-only) already exist **after** those
names.

1. Public typed compile must try **generic Cardano-relation ports**
   (any unary `payment_key_hash::in` fact name, any query head that is
   not a tx_* relation) **before** `try_fc05_claim_exact` /
   `try_fc06_*` name matchers — **or** drop the name matchers when the
   generic port admits the exact body.
2. A program `payee("<56-hex>"). ok :- payee(X), tx_signatory(X).`
   must compile as signer-present. It must not be `CLOG-LC2-E-SHAPE`
   solely because the fact is not named `beneficiary` and the head is
   not `fc05_claim`.
3. Exact extra legs (paid, validity, hashlock) must not be stolen by a
   weaker generic port (existing `residual_program_ok` slot checks).
4. Family FC05/FC06 **examples** that use the old names still compile.

## Tests

- − user fact+head names (`payee` / `ok`) + `tx_signatory` → artifacts.
- − quoted 56-hex still 28-byte compare.
- + `examples` / existing `beneficiary`/`fc05_claim` ports still compile.
- − extra unexplained predicates still fail closed (no vault residual).

Focused dune tests + commit.
