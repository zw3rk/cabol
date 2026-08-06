# Wave 4 progress

**Last updated:** 2026-08-06  
**Authority:** `WAVE4-BRIEF.md`, `TMUX-CONTROLLER-LAYOUT.md` gates 2–3.

## Status

| Item | State |
|------|--------|
| Gate 2 — wire kernel → backend (typed purpose, `cabol.kernel` dep) | in progress (other slices) |
| Gate 3 — PasCard vertical smoke | **started** |
| `src/pascard/` public_name `cabol.pascard` | **exists** |
| Smoke: `Cps_builder` + `No_fields` → `compile_from_cps` | **green** (`make test-pascard`) |

## PasCard package (Gate 3 start)

- Library: `src/pascard/` → `cabol.pascard`
- Modules: `pascard` facade, `smoke` (C00-style accept via `Cps_builder.c00_accept`)
- Input: `field_strategy = No_fields`, `language_id = "pascard"`, purpose `Some Script_context.Spending`
- Test: `test/pascard/test_pascard.ml` — artifacts `Some`, no Error diagnostics
- Make: `make test-pascard`

## Non-goals (still)

Full PasCard syntax, C01 semantics, four-language split, Blaster/Midnight.

## How to run smoke

```bash
make build
make test-pascard
# or:
dune build @test/pascard/runtest --force
```
