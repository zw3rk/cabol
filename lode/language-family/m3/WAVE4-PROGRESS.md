# Wave 4 progress — wire kernel + PasCard skeleton

**Date:** 2026-08-06  
**Scope:** Gate 2 (`cabol.kernel` → backend consumers) + Gate 3 start (PasCard smoke).

## Done

| Item | Status | Notes |
|------|--------|-------|
| `Script_context.purpose_of_string` | **done** | Case-insensitive inverse of `purpose_to_string`; no aliases; `None` on unknown. Commit `106a5465` + kernel tests. |
| `src/backend/dune` → `cabol.kernel` | **done** | Backend libraries: `… cabol.common cabol.kernel zarith`. |
| `Backend_input.purpose` typed | **done** | `Cabol_kernel.Script_context.purpose option` (was `string option`). |
| Call-site migration | **done** | CLI (`cabol.ml`), batch, LSP, backend tests: `purpose = None` (type-only change). PasCard smoke: `Some Script_context.Spending`. |
| FE-HOWTO typed purpose | **done** | §1 table + "On purpose" rewrite; §5 pseudocode uses ADT; §3 Diagnostic≠Rejection note. |
| PasCard package smoke | **present** | `src/pascard/` + `test/pascard/` vertical path via `Cps_builder` + `No_fields` + `compile_from_cps`. |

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
# optional Gate 3:
make test-pascard
```
