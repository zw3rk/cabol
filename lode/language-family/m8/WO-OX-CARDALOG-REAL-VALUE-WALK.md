# WORK ORDER — CardaLog / replace legacy teaching-Value walk

**Lane:** `cardalog`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`
**Branch:** `family/cardalog-dev`
**ACL (write only):** `src/cardalog`, `test/cardalog`
**Test target:** `make test-cardalog`
**Base tip:** `03beba68`

## Goal

Replace the remaining teaching-Value output walk in
`src/cardalog/relcore.ml` with fail-closed traversal of the real Plutus V3
Value shape, `Map CurrencySymbol (Map TokenName Integer)`. Keep CardaLog's
host-saturation and bounded-residual architecture unchanged.

## Acceptance (must all hold)

1. Add a regression through the shipped CardaLog compile/evaluate path with a
   real nested-Map multi-output Value and the intended positive verdict.
2. Add an opposite-verdict semantic mutation for the relevant
   policy/token/quantity.
3. Add malformed real-Map and old teaching-shape inputs. Both must fail closed
   without being misclassified as successful evaluation.
4. Remove the legacy walk or make it unreachable from shipped CardaLog paths;
   do not keep two semantic implementations.
5. Tests call shipped entry points. Do not reproduce compiler/evaluator logic
   in tests.
6. `timeout 1200 make test-cardalog` is green. Commit when green.

## Non-goals

- General on-chain Datalog, L-C3D, LSP, or external audit work
- Changes to shared kernel/backend/substrate code
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the green command/output, commit hash, changed paths, and one-line notes
for any honest residual or blocker.
