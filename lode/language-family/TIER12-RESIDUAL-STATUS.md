# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (GOAL COMPLETE — all Tier-1+2 done)  
**Goal:** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Baseline:** residual-bar §3 close in [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md)  
**Controller tip at complete:** see session log / `git rev-parse HEAD`

Legend: `open` | `partial` | `done` | `blocked`  
**No silent `done` without commit + test name + log.**

---

## Tier 1 — parity / product-hard

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X1 CABOL residual SC C01 | **done** | `Residual_c01.eval_c01`; family X1 tests; c01-agreement pass=5 | — |
| X2 SC list + multi-asset Value | **done** | `test_sc_fixture_outputs_list_x2`; TxInfo field 2 outputs | — |
| A1 AdaBasic real Tx.Outputs residual | **done** | `eval_tx_outputs_residual` + UnListData CEK unit/Failure | — |
| L2 CardaLog SC residual relations | **done** | SC redeemer residual + BE-009 | — |
| K3 Karda surface language | **done** | `surface.ml` TABLE/ROW/THRESHOLD | — |
| K4 Karda product CLI | **done** | `karda_main.ml` public binary | — |
| A5 AdaBasic blueprint | **done** | CIP-57-shaped blueprint + CLI `--blueprint` | — |
| L5 CardaLog pluc costs | **done** | pluc_cost path; cpu/mem > 0 when pluc present | — |

## Tier 2 — real bulk

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X6 Recursive/bounded-recursive walker | **done** | `Residual_list_rec`; N=12 accept/reject; Z-combinator | — |
| P1 PasCard fold via X6 | **done** | `Bound_coll.compile_recursive_sum` N=12 CEK; c33549cd | — |
| K1 Karda recursive table kernels | **done** | `eval_table_sum_recursive_residual` via X6; 146d483e | — |
| K2 Multi-column row residual | **done** | Constr 0 [I key; I lovelace] residual fold; 146d483e | — |

## Goal complete?

| Check | State |
|-------|-------|
| All Tier-1 `done` | **yes** |
| All Tier-2 `done` or escalated | **yes** (all done) |
| Anti-early-exit | **cleared for complete** |

## Verification (§5) — 2026-08-07

| Check | Result |
|-------|--------|
| `make test-kernel` | 55 OK |
| `make test-backend` | 26 OK (incl. X6) |
| `make test-pascard` | 241 OK |
| `make test-adabasic` | 151 OK |
| `make test-karda` | 148 OK |
| `make test-cardalog` | 114 OK |
| c01-agreement.sh | pass=5 fail=0 |
| Logs | `implementer/tier12-verify.log`, `tier12-full-*.log`, `tier12-c01.log` |

## Session log

- 2026-08-07: Goal opened; residual-bar baseline.
- 2026-08-07: Phase S: **X2** SC outputs/Value; **X1** Residual_c01; **UnListData** BE-009.
- 2026-08-07: Wave-1 FE (GLM 5.2): A1, L2, L5, K3, K4, PasCard outputs residual.
- 2026-08-07: **A5** blueprint; **X6** Residual_list_rec.
- 2026-08-07: T2 FE: **P1**, **K1**, **K2**; optional adabasic X6 FOR adopt; cardalog SKIP optional.
- 2026-08-07: Full §5 green; **Tier-1+2 complete**.
