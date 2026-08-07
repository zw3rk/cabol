# Product-hard residual parity — living status

**Goal:** [`GOAL-PRODUCT-HARD-PARITY.md`](./GOAL-PRODUCT-HARD-PARITY.md)  
**Defects:** [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)  
**Critique:** [`../critical-review/qwen38-t12-residual-review.md`](../critical-review/qwen38-t12-residual-review.md)  
**Updated:** 2026-08-07 (Wave 1 substrate landing)  

Legend: `open` | `partial` | `done` | `wontfix`  
**product-hard `done` requires commit + named test + log.**

---

## CRIT / HIGH

| DEF | Status | Evidence (commit, test, log) | Notes |
|-----|--------|------------------------------|-------|
| DEF-001 X1 CABOL residual SC product path | **done** | Residual_c01 family residual; c01-agreement leads with Residual_c01; family X1 tests | host-IF teaching only |
| DEF-002 Map-shaped Value | **done** | `data_map_value_ada`; `test_sc_fixture_map_value_def002`; `test_def002_unmap_data` | teaching Constr retained as secondary |
| DEF-003 CardaLog SC relations | **open** | — | FE wave |
| DEF-004 Karda Constr-row recursive | **open** | — | FE wave |
| DEF-005 Status vocabulary | **done** | TIER12 process vs product-hard columns; PRODUCT-HARD-STATUS | honesty reopen |

## MED (006–013)

| DEF | Status | Evidence | Notes |
|-----|--------|----------|-------|
| DEF-006 AdaBasic FOR EACH sugar | **open** | — | FE |
| DEF-007 PasCard surface recursive | **open** | — | FE |
| DEF-008 K2 multicol bytes | **open** | — | FE |
| DEF-009 CardaLog N>8 X6 | **open** | — | FE |
| DEF-010 Generic recursive walk API | **done** | `compile_recursive_fold` / `eval_recursive_fold`; `test_def010_recursive_fold_api` | alias of X6 sum |
| DEF-011 Teaching inputs list | **done** | `project_input_lovelaces*`; `test_sc_fixture_inputs_list_def011` | — |
| DEF-012 source_map honesty | **open** | — | FE/backend |
| DEF-013 A5 non-stub when pluc | **open** | — | FE |

## LOW (014–017) — optional

| DEF | Status |
|-----|--------|
| DEF-014…017 | **open** (polish) |

## Goal complete?

| Check | State |
|-------|-------|
| CRIT/HIGH all done or wontfix | **no** (003, 004 open) |
| MED 006–013 done or wontfix | **no** |
| Suites green | Wave1 kernel 57 + backend 28 OK |

## Session log

- Phase A: honesty reopen.
- Wave 1: DEF-002/005/010/011/001 (family residual product path).
