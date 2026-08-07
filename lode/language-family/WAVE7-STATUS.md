# Wave 7 — living status (deep idiom + vault S2)

**Goal:** Wave 7 deep dual-parse + vault S2  
**Authority:** [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md) remaining IDs; Gemini redesign  
**Baseline closed:** Wave 6 gating cut (`WAVE6-STATUS.md` — 6A W6-001…005, dual-parse first batch, vault S1)  
**Updated:** 2026-08-07 (Wave 1+2 closed)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs (must close)

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W6-010 | PasCard Wirth begin/end dual-parse | **done** | `2e5f0455` Menhir `wirth_program` + RD fallback; `examples/pascard/wirth_begin_end.pascard`; suite W6-010 |
| W6-031 | CardaLog goal `:-` residual drive | **done** | `aab240d0` `:- threshold(N).` drives residual sum-threshold (not parse-only); `RGoalThreshold` path honesty |
| W6-040 | Karda SCHEMA residual fold | **done** | `91e7ba12` real SCHEMA columns + residual fold (not comment theater) |
| W6-052 | Vault S2 fixture-residual ×4 | **done** | `examples/*/vault_fixture_residual.*` ×4 (pascard/adabasic/cardalog/karda); fixture residual_mode / warnings; site vault.html |

## Wave 1 dual-parse depth

| ID | Lane | Status | Evidence |
|----|------|--------|----------|
| W6-011 `:=` / var | pascard | **done** | `let x := e`, bare `x := e`, `var x: integer` defaults (`2e5f0455`) |
| W6-012 case of | pascard | **done** | Wirth `case … of … end` → same nest_case/Case AST (`2e5f0455`) |
| W6-015 punctuation diags | pascard | **done** | missing `end.`, bad `;`, missing `end-if` located (`2e5f0455`) |
| W6-021 FOR EACH NEXT residual | adabasic | **done** | `2e31759f` dual-parse without RESIDUAL keyword; byte-identical residual UPLC |
| W6-023 SELECT CASE | adabasic | **done** | `2e31759f` SELECT CASE → Evaluate node; END SELECT variants |
| W6-033 context-fact inject | cardalog | **done** | `aab240d0` `compile_with_context`; flip inject flips residual verdict |
| W6-041 row blocks | karda | **done** | `91e7ba12` |
| W6-043 ASSERT alias | karda | **done** | `91e7ba12` ASSERT alias (CONSTRAINT already done W6) |

## Already done (Wave 6; do not re-litigate)

W6-001…005, W6-013, W6-020, W6-022, W6-030, W6-042, W6-050, W6-051, W6-053 substrate, W6-054, W6-055.

## Vault S2 honesty (×4)

| FE | Example | Label |
|----|---------|--------|
| PasCard | `examples/pascard/vault_fixture_residual.pascard` | bare host-fold teaching; `eval_with_sc_fixture` → `PASC-FIXTURE-RESIDUAL` warning |
| AdaBasic | `examples/adabasic/vault_fixture_residual.abas` | residual outputs walk; `residual_mode=Residual` |
| CardaLog | `examples/cardalog/vault_fixture_residual.clog` | claim_paid sum-threshold fixture-residual (S2, not full S3 SC) |
| Karda | `examples/karda/vault_fixture_residual.karda` | SCHEMA residual vault S2 |

No surface residual-SC stamp on fixture-only paths without residual_mode / warning.

## Goal complete?

| Check | State |
|-------|-------|
| Gating IDs 010/031/040/052 done or wontfix | **yes** |
| Dual-parse depth FE batch | **yes** |
| Legacy green (require-*, FACT/RULE, TABLE/ROW, END IF, bare Horn) | **yes** (suites) |
| Suites green | **yes** (`make test-pascard` / `test-adabasic` / `test-cardalog` / `test-karda` exit 0) |

## Explicit non-claims

- Not full Prolog / full SQL / full K residual product.
- Not Gemini full SC library (signers / valuePaidTo / validity FE wrappers optional — deferred).
- S2 is fixture-residual / residual walk honesty, not S3 residual SC vault completeness.

## Session log

- Wave 0: remaining IDs open; Wave 6 baseline closed.
- Wave 1: FE MMs — adabasic `2e31759f`, cardalog `aab240d0`, karda `91e7ba12` merged; PasCard MM hung → coordinator recovery on `family/pascard-dev` → `2e5f0455` / merge `4c0b2d75`.
- Wave 2: vault S2 ×4 + site update.
- Wave 3: four FE suites green; WAVE7 gating closed.
