# Product-hard residual parity — living status

**Goal:** [`GOAL-PRODUCT-HARD-PARITY.md`](./GOAL-PRODUCT-HARD-PARITY.md)  
**Defects:** [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)  
**Critique:** [`../critical-review/qwen38-t12-residual-review.md`](../critical-review/qwen38-t12-residual-review.md)  
**Updated:** 2026-08-07 (verify wave: suites + c01-agreement re-run; DEF-012 PasCard tip)  
**Controller tip:** `b4e560f9`  

Legend: `open` | `partial` | `done` | `wontfix`  

---

## CRIT / HIGH

| DEF | Status | Evidence (commit, test, log) | Notes |
|-----|--------|------------------------------|-------|
| DEF-001 X1 CABOL residual SC | **done** | `b8aa4fb5`; Residual_c01 family path; c01-agreement product residual lead; family X1 tests; `.scratch/c01-agreement.log` | host-IF teaching only |
| DEF-002 Map-shaped Value | **done** | `b8aa4fb5`; `data_map_value_ada`; `test_sc_fixture_map_value_def002`; `test_def002_unmap_data`; suite-kernel/backend logs | teaching Constr secondary |
| DEF-003 CardaLog SC outputs residual | **done** | `1274ad1c`; `eval_residual_sc_outputs_sum`; multi-out accept/reject; suite-cardalog | not redeemer-only |
| DEF-004 Karda Constr-row recursive | **done** | `51d54231`; `constr_row_recursive_sum_*`; N≥9 CEK; suite-karda | flat K1 teaching alias |
| DEF-005 Status vocabulary | **done** | TIER12 process vs product-hard; this file | honesty reopen |

## MED (006–013)

| DEF | Status | Evidence | Notes |
|-----|--------|----------|-------|
| DEF-006 FOR EACH SC.OUTPUTS sugar | **done** | `7227681f`; `test_def006_for_each_sc_outputs_*`; suite-adabasic | alias of SC_OUTPUTS_SUM residual |
| DEF-007 PasCard surface recursive P1 | **done** | `1b744c03`; `eval_surface_recursive_sum` N=12/N=9; suite-pascard | — |
| DEF-008 K2 multicol bytes | **done** | `1c30f2ed` + `51d54231`; biloc B+I CEK thr 10/20; suite-karda | observational field1 project |
| DEF-009 CardaLog N>8 X6 | **done** | `4662b912`; N=12 recursive fold; suite-cardalog | — |
| DEF-010 Generic recursive fold API | **done** | `b8aa4fb5`; `eval_recursive_fold`; suite-backend | — |
| DEF-011 Teaching inputs list | **done** | `b8aa4fb5`; `project_input_lovelaces*`; suite-kernel | — |
| DEF-012 source_map honesty | **done** | residual_c01/list_rec + FE residuals `emit_source_map=false`; PasCard bound_coll `b4e560f9`; `test_def012_*` | no empty skeleton on product residuals |
| DEF-013 A5 non-stub when pluc | **done** | `7227681f`; CLI blueprint pluc non-stub / skip_if absent | — |

## LOW (014–017)

| DEF | Status |
|-----|--------|
| DEF-014…017 | **open** (out of AC; polish only) |

## Goal complete?

| Check | State |
|-------|-------|
| CRIT/HIGH all done or wontfix | **yes** |
| MED 006–013 done or wontfix | **yes** |
| Anti-theater | **yes** (`.scratch/product-hard-antitheater.log`) |
| Suites green + scratch logs | **yes** (re-verify 2026-08-07) |

## Verification (§ plan) — re-run this wave

| Suite | Result | Log |
|-------|--------|-----|
| kernel | 57 OK | `.scratch/product-hard-suite-kernel.log` |
| backend | 30 OK | `.scratch/product-hard-suite-backend.log` |
| pascard | 249 OK | `.scratch/product-hard-suite-pascard.log` |
| adabasic | 158 OK | `.scratch/product-hard-suite-adabasic.log` |
| karda | 156 OK | `.scratch/product-hard-suite-karda.log` |
| cardalog | 121 OK | `.scratch/product-hard-suite-cardalog.log` |
| c01-agreement | pass=5 fail=0 | `.scratch/c01-agreement.log` |

## Session log

- Phase A honesty reopen.
- Wave 1 substrate DEF-001/002/005/010/011 (`b8aa4fb5`).
- Wave 2 FE MMs: pascard 007, adabasic 006/013, karda 004/008, cardalog 003/009/012.
- Wave 3 tooling: DEF-012 empty-map + DEF-008 biloc CEK (`1c30f2ed`); PasCard residual maps (`b4e560f9`).
- Verify wave: all suites + c01-agreement re-green; anti-theater log refreshed; TIER12 product-hard columns updated.
