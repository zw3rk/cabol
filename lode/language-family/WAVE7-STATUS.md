# Wave 7 — living status (deep idiom + vault S2)

> **Dispatch status:** Historical record only; not dispatchable. “Living”
> described Wave 7 itself; the recorded shared lane tips are now frozen facts.

**Goal:** Wave 7 deep dual-parse + vault S2  
**Authority:** [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md) remaining IDs; Gemini redesign  
**Baseline closed:** Wave 6 gating cut (`WAVE6-STATUS.md` — 6A W6-001…005, dual-parse first batch, vault S1)  
**Updated:** 2026-08-07 (Wave 1+2+3 closed; verification plan re-run)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs (must close)

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W6-010 | PasCard Wirth begin/end dual-parse | **done** | Commit `2e5f0455` / merge `4c0b2d75`; Menhir `wirth_program` + RD fallback; `examples/pascard/wirth_begin_end.pascard`; suite W6-010 (log `wave7-suite-fe-pascard.log` EXIT:0, 267 OK); CLI parse/compile in `wave7-idiom-depth.log` |
| W6-031 | CardaLog goal `:-` residual drive | **done** | Commit `aab240d0` / merge `49e12915`; `RGoalThreshold` residual path + Eval_reference accept/reject; suite tests W6-031 in `test/cardalog` (log `wave7-suite-fe-cardalog.log` EXIT:0, 150 OK); greps in `wave7-idiom-depth.log` |
| W6-040 | Karda SCHEMA residual fold | **done** | Commit `91e7ba12` / merge `3377216e`; real SCHEMA columns + residual fold; suite (log `wave7-suite-fe-karda.log` EXIT:0, 191 OK) |
| W6-052 | Vault S2 fixture-residual ×4 | **done** | `examples/*/vault_fixture_residual.*` ×4; honesty labels; site `docs/family-site/vault.html`; log `wave7-vault-s2.log`; FE suites green |

## Wave 1 dual-parse depth

| ID | Lane | Status | Evidence |
|----|------|--------|----------|
| W6-011 `:=` / var | pascard | **done** | `2e5f0455` let `:=`, bare `:=`, var defaults; suite W6-011 |
| W6-012 case of | pascard | **done** | Wirth `case … of … end` → nest_case/Case AST |
| W6-015 punctuation diags | pascard | **done** | missing `end.`, bad `;`, missing `end-if` located |
| W6-021 FOR EACH NEXT residual | adabasic | **done** | `2e31759f`; dual-parse without RESIDUAL; residual_mode=Residual; `wave7-suite-fe-adabasic.log` mode=residual lines |
| W6-023 SELECT CASE | adabasic | **done** | `2e31759f` SELECT CASE → Evaluate |
| W6-033 context-fact inject | cardalog | **done** | `aab240d0` compile_with_context; flip inject flips residual |
| W6-041 row blocks | karda | **done** | `91e7ba12` |
| W6-043 ASSERT alias | karda | **done** | `91e7ba12` |

## Already done (Wave 6; do not re-litigate)

W6-001…005, W6-013, W6-020, W6-022, W6-030, W6-042, W6-050, W6-051, W6-053 substrate, W6-054, W6-055.

## Vault S2 honesty (×4)

| FE | Example | Label |
|----|---------|--------|
| PasCard | `examples/pascard/vault_fixture_residual.pascard` | bare host-fold teaching; `eval_with_sc_fixture` → `PASC-FIXTURE-RESIDUAL` |
| AdaBasic | `examples/adabasic/vault_fixture_residual.abas` | residual outputs walk; `residual_mode=Residual` / mode=residual |
| CardaLog | `examples/cardalog/vault_fixture_residual.clog` | claim_paid sum-threshold fixture-residual (S2, not S3 SC) |
| Karda | `examples/karda/vault_fixture_residual.karda` | SCHEMA residual vault S2 |

No surface residual-SC stamp on fixture-only paths without residual_mode / warning (`wave7-honesty.log`).

## Verification plan capture (implementer SCRATCH)

Scratch dir (session implementer):  
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/grok-goal-33cf6816c9e1/implementer/`

| Step | Log | Result |
|------|-----|--------|
| 1 gating status | `wave7-status-check.log` | gating IDs **done** |
| 2 FE suites | `wave7-suite-fe-pascard.log` | EXIT:0; Ran: 267; OK |
| 2 FE suites | `wave7-suite-fe-adabasic.log` | EXIT:0; OK; residual modes stamped |
| 2 FE suites | `wave7-suite-fe-cardalog.log` | EXIT:0; Ran: 150; OK |
| 2 FE suites | `wave7-suite-fe-karda.log` | EXIT:0; Ran: 191; OK |
| 3 idiom depth | `wave7-idiom-depth.log` | Wirth CLI + residual greps (W6-031/021) |
| 4 vault S2 | `wave7-vault-s2.log` | ×4 demos + labels + CLI compile |
| 4 honesty | `wave7-honesty.log` | non-claims + residual_mode substrate |
| 5 kernel | `wave7-suite-kernel.log` | EXIT:0; Ran: 66; OK |
| 5 backend | `wave7-suite-backend.log` | EXIT:0; Ran: 38; OK |
| 5 c01-agreement | `c01-agreement.log` | EXIT:0; **pass=5 fail=0** |
| summary | `wave7-verify-summary.log` | all steps present |

Controller tip at verification: `295efd8d` (docs close) + FE merges above.

## FE merge pattern (worktree / family/*-dev)

| Lane | Branch tip | Controller merge |
|------|------------|------------------|
| adabasic | `2e31759f` family/adabasic-dev | merged pre-Wave7 tip |
| cardalog | `aab240d0` family/cardalog-dev | `49e12915` |
| karda | `91e7ba12` family/karda-dev | `3377216e` |
| pascard | `2e5f0455` family/pascard-dev | `4c0b2d75` (hung-MM recovery on worktree tip) |

## Goal complete?

| Check | State |
|-------|-------|
| Gating IDs 010/031/040/052 done or wontfix | **yes** |
| Dual-parse depth FE batch | **yes** |
| Legacy green (require-*, FACT/RULE, TABLE/ROW, END IF, bare Horn) | **yes** (FE suite EXIT:0) |
| Suites green (kernel/backend/FE + c01-agreement) | **yes** (see SCRATCH logs) |

## Explicit non-claims

- Not full Prolog / full SQL / full K residual product.
- Not Gemini full SC library (signers / valuePaidTo / validity FE wrappers optional — deferred).
- S2 is fixture-residual / residual walk honesty, not S3 residual SC vault completeness.

## Session log

- Wave 0: remaining IDs open; Wave 6 baseline closed.
- Wave 1: FE MMs — adabasic/cardalog/karda merged; PasCard MM hung → coordinator recovery → merge `4c0b2d75`.
- Wave 2: vault S2 ×4 + site update.
- Wave 3: four FE suites green; WAVE7 gating closed in docs.
- Verify re-run: full Verification plan steps 1–5 captured under implementer SCRATCH (kernel 66, backend 38, c01 pass=5, FE suites EXIT:0).
