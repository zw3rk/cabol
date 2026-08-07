# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (wave-1 harvest; UnListData CEK; A5/X6 next)  
**Goal:** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Baseline:** residual-bar §3 close in [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No silent `done` without commit + test name + log.**

---

## Tier 1 — parity / product-hard

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X1 CABOL residual SC C01 | **done** | `Residual_c01.eval_c01` language_id=cabol; family X1 tests; c01-agreement pass=5 | — |
| X2 SC list + multi-asset Value | **done** | `test_sc_fixture_outputs_list_x2`; TxInfo field 2 outputs; fee field 3 legacy | — |
| A1 AdaBasic real Tx.Outputs residual | **done** | `eval_tx_outputs_residual` + UnListData CEK unit/Failure; `adabasic(T12-W1)` d397e788 | — |
| L2 CardaLog SC residual relations | **done** | `residual_sc_redeemer` + evaluate_validator_with_data accept/reject; L5 pluc costs | deeper multi-field optional |
| K3 Karda surface language | **done** | `surface.ml` TABLE/ROW/THRESHOLD parse/pretty; karda(T12-W1) | — |
| K4 Karda product CLI | **done** | `karda_main.ml` public_name karda; tests dep binary (no Skip) | — |
| A5 AdaBasic blueprint | **open** | No CIP-57 path | — |
| L5 CardaLog pluc costs | **done** | pluc_cost path; cpu/mem > 0 when pluc present | — |

## Tier 2 — real bulk

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X6 Recursive/bounded-recursive walker | **open** | N≤8 unroll only | CEK/codegen policy |
| P1 PasCard fold via X6 | **open** | Fixed-N list-walk residual | X6 |
| K1 Karda recursive table kernels | **open** | Unrolled residual bulk only | X6 |
| K2 Multi-column row residual | **open** | Single-field Constr 0 [I lovelace] | — |

## Goal complete?

| Check | State |
|-------|-------|
| All Tier-1 `done` | **no** (A5 open) |
| All Tier-2 `done` or escalated | **no** |
| Anti-early-exit | **do not complete** |

## Session log

- 2026-08-07: Status initialized from Tier-1/2 backlog snapshot (post residual-bar W16).
- 2026-08-07: **X2 done** — teaching TxOut list at TxInfo outputs; `test_sc_fixture_outputs_list_x2`.
- 2026-08-07: **X1 done** — `Residual_c01`; family suite 16 OK; c01-agreement pass=5.
- 2026-08-07: **UnListData/ListData** in BE-009 (`5c85d353`) unlocks outputs residual CEK.
- 2026-08-07: Wave-1 FE (GLM 5.2 + MM finish):
  - pascard: outputs residual full CEK (`75785557`)
  - adabasic: **A1** Tx.Outputs residual (`d397e788`)
  - cardalog: **L5** + **L2** redeemer residual (`b8352733`/`3c465ab6`)
  - karda: **K3**+**K4** (`d4d581cc`)
- Controller merged FE tips; smoke: pascard 236 / adabasic 144 / karda 139 / cardalog 114 / kernel 55 OK.
