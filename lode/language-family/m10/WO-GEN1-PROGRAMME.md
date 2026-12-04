# GEN-1 — general primitive lowering (four languages)

**Law:** PasCard, AdaBasic, Karda, and CardaLog are general languages
scoped to smart-contract work. They must not hardcode a specific
contract (vault, vesting, HTLC, FC01–FC07, RecoveryVault, Claim/Cancel
factory).

Cardano primitives (signer, value, datum, purpose, validity) are in
bounds. A catalog of named flagships is not.

## Slice 1 (this WO set)

Public `compile` of a checked program that is a **finite conjunction of
enrolled Cardano primitive legs** (and two-arm Constr dispatch of such
conjunctions) must lower those legs from the IR in source order, using
`Enrolled.bounds`.

It must not require:

- validator / constructor / predicate / binding **English names**
  (`Claim`, `beneficiary`, `fc05_claim`, `credentials`, …)
- `--flagship fc01|fc03|fc05` or `--validator Vesting|Claim|Cancel|Authorize`
  as the compile owner
- exact flagship binding counts

Fail closed if the IR has something this slice cannot lower. Never emit
another contract’s residual.

Flagship examples keep working because they **are** those primitives.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN1-PASCARD.md` |
| AdaBasic | `WO-GEN1-ADABASIC.md` |
| Karda | `WO-GEN1-KARDA.md` |
| CardaLog | `WO-GEN1-CARDALOG.md` |

Later slices (not this WO): general IF/functions/Horn recursion, user
datum records without a frozen ABI, retiring `--flagship` / compile-contract
factories from the product path.

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 1 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908` at `5a814886e`.
Focused GEN-1 suites: PasCard `test_gen1_case_arms`, AdaBasic
`test_gen1_source_validator_names`, Karda `test_gen1_family_structure`,
CardaLog `test_gen1_generic_relation_ports`.

Not done: `--flagship` catalog, AdaBasic compile-contract still a
multi-validator CLI, Karda `x: 1` still KARD-E2213, CardaLog named
FC05/FC06 matchers still exist as fallbacks.
