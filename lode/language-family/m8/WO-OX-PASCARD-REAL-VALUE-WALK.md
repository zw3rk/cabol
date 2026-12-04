# WORK ORDER — PasCard / replace legacy teaching-Value walk

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-real-value-walk-r1`
**Branch:** `family/pascard-real-value-walk-r1`
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`
**Test target:** `make test-pascard`
**Base tip:** `f1153f91`

## Goal

Replace the remaining test-only teaching-Value output walk in
`src/pascard/smoke.ml` with fail-closed traversal of the real Plutus V3 Value
shape, `Map CurrencySymbol (Map TokenName Integer)`. Keep the public PasCard
surface and policy semantics unchanged.

## Acceptance (must all hold)

1. Add a regression that reaches the shipped PasCard compile/evaluate path
   with a real nested-Map multi-output Value and proves the intended positive
   verdict.
2. Add a semantic negative that changes the relevant policy/token/quantity
   and proves the opposite verdict.
3. Add malformed real-Map and old teaching-shape inputs. Both must fail closed
   without being misclassified as successful evaluation.
4. Remove the legacy walk or make it unreachable from shipped PasCard paths;
   do not keep two semantic implementations.
5. Tests call shipped entry points. Do not reproduce the compiler or evaluator
   in test code.
6. `timeout 1200 make test-pascard` is green. Commit when green.

## Non-goals

- FC01 ceiling work or parser fuzzing
- Changes to shared kernel/backend/substrate code
- Default-v2 migration
- Marking the full PasCard programme complete
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the green command/output, commit hash, changed paths, and one-line notes
for any honest residual or blocker.
