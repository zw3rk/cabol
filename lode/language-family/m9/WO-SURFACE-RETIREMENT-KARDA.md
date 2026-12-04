# WORK ORDER — Karda surface retirement (canonical array + honest CLI)

> **Dispatch status:** Historical record only; not dispatchable. This accepted
> retirement packet records its original lane identity; do not rerun it there.

**Lane:** Karda
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda`
**Branch:** `family/karda-dev`
**ACL (write only):** `src/karda`, `test/karda`, `examples/karda`
**Policy:** [`../SURFACE-RETIREMENT-POLICY.md`](../SURFACE-RETIREMENT-POLICY.md)
**Test target:** `make test-karda` + `make examples-karda`

## Goal

Canonical **array** syntax is the authoritative family surface. Vector-leg shorthand
either lowers to the same typed Array IR or is retired. CLI eval/cost defaults are
honest about fixture/ScriptContext requirements. Public API matches the documented
facade.

## Must do

1. **Migrate family ports** (`examples/family/contracts/*/karda/*`) — already largely
   canonical array; ensure `examples/karda/*.karda` vector-leg files (`ASSERT` /
   `PAID-TO`) are migrated or explicitly documented as sugar lowering to canonical
   IR with one parser entry.
2. **Tabular:** confirm `KARD-E1008` remains the only response to any tabular
   token; no dormant table code paths in public API.
3. **CLI:** document and implement one default compile path; `--flagship fc05`
   remains explicit for dispatch specialization. Remove comment-substring mode sniffing
   if any remains.
4. **Eval/cost:** default path uses fixture-backed ScriptContext for FC-shaped
   programs; dummy-unit eval either removed or prints explicit
   `[RESIDUAL-SC:NO-BUSINESS-DECISION]` / unsupported — not silent accept.
5. **API narrow:** hide direct `Array_core` / internal builders from install `.mli`;
   keep `Compatibility` metadata public.

## Acceptance

- Family FC00–FC07 karda ports compile without vector-only shortcuts that bypass
  canonical typing where family SPEC requires canonical form.
- `make test-karda` + `make examples-karda` green.
- README states array-canonical product; tabular mentioned only as retired history.

## Non-goals

- CardaSQL / generic K engine
