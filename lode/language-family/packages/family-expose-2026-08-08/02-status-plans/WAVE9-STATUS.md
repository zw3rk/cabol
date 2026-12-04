# Wave 9 — living status (residual SC composite + vault single-script)

**Goal:** [`GOAL-WAVE9-COMPOSITE-SC.md`](./GOAL-WAVE9-COMPOSITE-SC.md)  
**Plan:** [`WAVE9-PLAN.md`](./WAVE9-PLAN.md)  
**Prompt:** [`GOAL-PROMPT-WAVE9.md`](./GOAL-PROMPT-WAVE9.md)  
**Baseline closed:** Wave 8 ([`WAVE8-STATUS.md`](./WAVE8-STATUS.md))  
**Updated:** 2026-08-08 (product-hard close)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W9-001 | Substrate residual claim compose | **done** | `compile_vault_s3_claim` / `eval_vault_s3_claim_composite`; BE-009 −/+ sig/pay/valid; stamp Residual; `test_w9_001_*` |
| W9-002 | Vault S3 composite demos ×4 | **done** | multi-leg → `compile_residual_sc_legs`; demos + surface composite tests; vault.html; ~22KB composite UPLC honesty |
| W9-003 | Cancel residual path | **done** | `compile_vault_s3_cancel`; `examples/*/vault_s3_cancel.*` ×4; stamp `[RESIDUAL-SC]` |
| W9-004 | Datum residual leg | **wontfix** | Surface deadline/min remain teaching constants; `eval_vault_deadline_eq` substrate exists for a later compose goal (not gated ship this wave) |
| W9-005 | FE dual-parse depth ×4 | **done** | Multi-leg residual compose on each FE surface + cancel residual demos (bounded residual SC depth; **no LINQ/SQL**) |
| W9-006 | CABOL multi-require residual (DEF-018) | **wontfix** | Policy: product path remains `Residual_c01` — [`SKIP-MANIFEST.md`](./SKIP-MANIFEST.md) |
| W9-007 | Docs + matrix honesty | **done** | `residual/W9-COMPOSITE-SC-API.md`, capability-matrix W9 rows, vault.html composite honesty |

## Deferred (not implemented this wave)

| Item | Doc | Status |
|------|-----|--------|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` | **deferred through W9** |
| CardaSQL package | `BACKLOG-CARDASQL.md` | **deferred through W9** |

## Process note

Controller substrate + FE surface wiring on integration branch. Composite UPLC size/nest depth warnings expected and documented.

## Verification (SCRATCH)

| Suite | Log | Result |
|-------|-----|--------|
| kernel | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-kernel.log` | OK 66 |
| backend | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-backend.log` | OK 41 |
| pascard | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-pascard.log` | OK 271 |
| adabasic | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-adabasic.log` | OK 192 |
| karda | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-karda.log` | OK 193 |
| cardalog | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-cardalog.log` | OK 152 |
| c01-agreement | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-c01-agreement.log` | OK 16 |
| honesty stamps | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-honesty-stamps.log` | 9/9 OK |

## Goal complete?

| Check | State |
|-------|-------|
| W9-001…003,005…007 done or wontfix | **yes** |
| W9-004 done or wontfix | **yes** (wontfix) |
| Suites + honesty | **yes** |
| No LINQ / CardaSQL product | **yes** |

## Session log

- 2026-08-08: Plan open.
- 2026-08-08: W9-001 substrate sequential residual claim; FE multi-leg compose; cancel ×4; docs; suites green; DEF-018 wontfix; datum wontfix.
- **Next:** Wave 10 family multi-language contract corpus + expose — [`WAVE10-PLAN.md`](./WAVE10-PLAN.md).
