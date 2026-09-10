# GEN-3 — aliases, N-way dispatch, IF over enrolled primitives

**Law (same as GEN-1/GEN-2):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-1 lowered primitive **conjunctions** without English names.
GEN-2 lowered **datum fields** from a declared product.
GEN-3 lets the user **name operands** and **branch** over those primitives.

## Slice 3

1. A user **alias** (const / LET / Karda binding / Horn fact) may stand
   where a literal already may in an enrolled primitive operand
   (signer PKH, validity integer, paid minimum).
2. **N-arm** Constr dispatch (3+ user constructors) of enrolled-primitive
   arms must compile. Unknown tags reject. Two-arm vault/HTLC examples stay.
3. **IF** whose condition is an enrolled primitive (or a comparison of an
   alias/literal/datum field) and whose arms are enrolled conjunctions,
   ACCEPT, or REJECT must compile. Unsupported conditions fail closed.
4. CardaLog named `fc05_claim` / `beneficiary` / `shared_paid_to` matchers
   must not be the only way to lower signer+paid and signer+paid+validity.
   User head/fact names with the same slot graph must compile.

Fail closed if this slice cannot lower the IR. Never emit another
contract’s residual.

Not this slice: full function recursion, full Horn SLD, retiring
`--flagship` / compile-contract as CLI catalogs, Karda `x: 1; require x>=1`
(still not an SC primitive).

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN3-PASCARD.md` |
| AdaBasic | `WO-GEN3-ADABASIC.md` |
| Karda | `WO-GEN3-KARDA.md` |
| CardaLog | `WO-GEN3-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.
