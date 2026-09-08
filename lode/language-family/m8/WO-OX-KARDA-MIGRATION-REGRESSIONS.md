# WORK ORDER — Karda / pin R5 migration regressions

**Lane:** `karda`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda-migration-regressions-r1`
**Branch:** `family/karda-migration-regressions-r1`
**ACL (write only):** `src/karda`, `test/karda`
**Test target:** `make test-karda`
**Base tip:** `f1153f91`

## Goal

Close the exact regression gaps around the already-landed R5 migration guard.
Do not broaden Karda syntax. Pin legal colon bindings and digit-leading
credentials, and pin the same located `KARD-E1008` across every public route
that consumes source.

## Acceptance (must all hold)

1. Exact positive public-route cases accept legal `row:` and `constraint:`
   canonical bindings.
2. An exact positive public-route case accepts a digit-leading credential,
   including `ASSERT 0011ff IN SIGNERS` or the canonical equivalent consumed
   by that route.
3. Tabular input through `compile --flagship`, `plan`, and `audit-normalize`
   fails with exact code `KARD-E1008` and a useful location. Preserve the
   existing `compile`, `eval`, and `cost` coverage.
4. Tests call the shipped library/CLI entry points; do not test only a copied
   detector.
5. No test changes bless a different diagnostic or reject the legal positive
   cases.
6. `timeout 1200 make test-karda` is green. Commit when green.

## Non-goals

- Apply-at-depth, generic expression lowering, serializer, or cost work
- Changes to shared kernel/backend/substrate code
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the green command/output, commit hash, changed paths, and one-line notes
for any honest residual or blocker.
