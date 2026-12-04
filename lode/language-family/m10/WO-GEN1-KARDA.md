# WO GEN-1 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

`Semantic_specialization.fc01` / `fc05` match **binding names**
(`credentials`, `matches`, `claim_ok`, `beneficiary_signed`, …).
That is a contract catalog.

1. Public `compile_auto` / `karda compile` must lower a conjunctive
   family-policy (signer / validity / paid) from **structure**, not from
   those English binding names. `family_policy_impl` already matches
   structure; it must own the Auto path before `Fc01`/`Fc05` name
   classifiers steal the program — or the classifiers must ignore names
   and keep structure only.
2. A well-typed program that is **not** Cardano primitive conjunction
   still fail-closes (`KARD-E2213`). Do not invent array lowering here.
3. Unknown redeemer action stays fail-closed (KARD-E2418). Do not map
   user labels to tag 0.

## Tests

- − signer+paid (or signer-only) program whose bindings are **not**
  `credentials`/`matches`/`paid_ok` still compiles and evals.
- − renaming `claim_ok` / `beneficiary_signed` must not be the difference
  between UPLC and `KARD-E2213` if the graph is the same primitives.
- + existing FC01/FC05 examples still compile (they are examples).
- + `x: 1; require x >= 1` still fail-closes.

Focused dune tests + commit.
