# Wave 4 — Wire kernel + PasCard skeleton

**Goal:** Gate 2 of `m3/TMUX-CONTROLLER-LAYOUT.md` + start Gate 3.

## Deliverables

1. `cabol.backend` libraries include `cabol.kernel`
2. `Backend_input.purpose : Script_context.purpose option` (or re-export alias)
3. `Script_context.purpose_of_string` for string edges
4. Migrate all `Backend_input.t` constructors in tree (CLI/batch/LSP/tests/mock)
5. Update FE-HOWTO for typed purpose
6. Package `src/pascard/`: public_name `cabol.pascard`, smoke that produces UPLC via `compile_from_cps` + `No_fields` + Cps_builder
7. `make build`, `make test-backend`, `make test-kernel`, pascard smoke green

## Non-goals

Full PasCard syntax, C01 semantics, four-language split, Blaster/Midnight.
