# WORK ORDER — AdaBasic surface retirement (canonical only)

> **Dispatch status:** Historical record only; not dispatchable. This accepted
> retirement packet records its original lane identity; do not rerun it there.

**Lane:** AdaBasic
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic`
**Branch:** `family/adabasic-dev`
**ACL (write only):** `src/adabasic`, `test/adabasic`, `examples/adabasic`
**Policy:** [`../SURFACE-RETIREMENT-POLICY.md`](../SURFACE-RETIREMENT-POLICY.md)
**Test target:** `make test-adabasic` + `make examples-adabasic`

## Goal

Canonical **`CONTRACT`** grammar is the only public surface. Retire legacy
`PROGRAM` parsing from `adabasic compile|check|eval|cost|parse|explain|format`.

## Must do

1. **CLI unification:** `adabasic compile FILE.abas` routes through canonical
   `Syntax_parser` + `Basic_check` (same as `contract compile` today). Remove
   duplicate legacy entry in `adabasic_main.ml`.
2. **Implement missing namespace:** `program compile/check/eval/cost/parse/format/explain`
   as thin aliases to contract routes **or** remove `program` subcommand entirely
   if redundant — document one shape.
3. **`END IF` mandatory:** reject legacy terse IF (W6-020 optional form) at parse
   with located diagnostic; update `vault_host_fold` migration to terminated form.
4. **Migrate examples:** all `examples/adabasic/*.abas` and family `*/adabasic/*`
   to `CONTRACT` form (model: `examples/adabasic/identity/vesting_fc01.abas`).
5. **Remove dead wedges:** `Basic_signer_runtime` and related teaching modules
   from installed API (re-home any still-needed coverage in canonical tests).
6. **Archive** pure host-fold teaching files under `examples/adabasic/legacy/`.

## Acceptance

- No shipped example uses `PROGRAM` header.
- `adabasic check` fails on legacy `PROGRAM` with explicit migration hint.
- Family FC01–FC07 AdaBasic ports compile via canonical CONTRACT validators.
- `make test-adabasic` + `make examples-adabasic` green.

## Non-goals

- VB/LINQ query surface (remains deferred non-goal)
