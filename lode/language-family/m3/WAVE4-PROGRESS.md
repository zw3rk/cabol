# Wave 4 progress — wire kernel + PasCard skeleton

**Date:** 2026-08-06  
**Scope:** Gate 2 (`cabol.kernel` → backend consumers) + Gate 3 (PasCard
smoke deepened: host AST → lower → `compile_from_cps`).

## Done

| Item | Status | Notes |
|------|--------|-------|
| `Script_context.purpose_of_string` | **done** | Case-insensitive inverse of `purpose_to_string`; no aliases; `None` on unknown. Commit `106a5465` + kernel tests. |
| `src/backend/dune` → `cabol.kernel` | **done** | Backend libraries: `… cabol.common cabol.kernel zarith`. |
| `Backend_input.purpose` typed | **done** | `Cabol_kernel.Script_context.purpose option` (was `string option`). |
| Call-site migration | **done** | CLI (`cabol.ml`), batch, LSP, backend tests: `purpose = None` (type-only change). PasCard smoke: `Some Script_context.Spending`. |
| FE-HOWTO typed purpose | **done** | §1 table + "On purpose" rewrite; §5 pseudocode uses ADT; §3 Diagnostic≠Rejection note. |
| PasCard package smoke | **done** | `src/pascard/` + `test/pascard/` vertical path via `Cps_builder` + `No_fields` + `compile_from_cps`. |
| PasCard host AST + lower | **done** | `Ast` (Unit/Bool/Int; Accept/Reject/If) → `Lower.to_cps` (Cps_builder only, no TSelect) → `compile_program`. Fixtures: always_accept / always_reject / if_true_accept. `make test-pascard` (8 tests). |

## Explicit non-goals (still deferred)

- Full PasCard syntax / C01 semantics
- `rejections : Rejection.t list` on compile outcome
- Migrating live CPS ScriptContext decode into the kernel
- Four-language FE split, Blaster/Midnight

## Verify

```bash
make build
make test-backend
make test-kernel
make test-pascard
```
