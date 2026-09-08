# WORK ORDER — CardaLog surface retirement (typed Datalog only)

> **Dispatch status:** Historical record only; not dispatchable. This accepted
> retirement packet records its original lane identity; do not rerun it there.

**Lane:** CardaLog
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`
**Branch:** `family/cardalog-dev`
**ACL (write only):** `src/cardalog`, `test/cardalog`, `examples/cardalog`
**Policy:** [`../SURFACE-RETIREMENT-POLICY.md`](../SURFACE-RETIREMENT-POLICY.md)
**Test target:** `make test-cardalog` + `make examples-cardalog`

## Goal

Retire legacy line `.clog`. No-flag `cardalog compile` uses typed Horn/Datalog.
Family FC cells use **flagship canonical** sources; general examples use
**native bounded-auth** grammar unless they are FC-shaped.

## Must do

1. **Default route:** `cardalog compile FILE` → native `bounded-auth` parser/lowering
   (today requires `--native bounded-auth`). All eight tooling commands work
   without extra flags.
2. **Family ports:** rewrite `examples/family/contracts/*/cardalog/*` from
   ```
   tx_signed_by(ben).
   :- residual_sc.
   ```
   to flagship canonical plans (`Fc01_live_plan.canonical_source`, FC03/FC05
   equivalents) compiled via `--flagship fc01|fc03|fc05` **or** inline the same
   typed source as the default when policy name matches.
3. **Migrate** `examples/cardalog/*.clog` to typed Horn (model:
   `test/cardalog/fixtures/lc2_bounded_auth.clog` or flagship canonical).
4. **Delete** legacy `Surface.compile` line parser path from public CLI; keep
   module only under `legacy/` test archive if needed for regression archaeology.
5. **Map policy:** freeze actual-input filename in source maps for default route;
   document in README.

## Acceptance

- `cardalog compile examples/cardalog/payment_bare.clog` either migrated or removed;
  no legacy parser reachable.
- `cardalog explain|eval|cost|map` work no-flag on migrated examples.
- Family cardalog cells compile typed sources; census digests updated.
- `make test-cardalog` + `make examples-cardalog` green.

## Non-goals

- General stratified Datalog engine (non-goal)
