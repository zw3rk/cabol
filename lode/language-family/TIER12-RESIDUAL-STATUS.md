# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (X1+X2 done; FE wave pending)  
**Goal:** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Baseline:** residual-bar §3 close in [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No silent `done` without commit + test name + log.**

---

## Tier 1 — parity / product-hard

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X1 CABOL residual SC C01 | **done** | `Residual_c01.eval_c01` language_id=cabol; tests CABOL residual SC C01 accept/reject redeemer/lovelace (X1); c01-agreement.sh updated | — |
| X2 SC list + multi-asset Value | **done** | `test_sc_fixture_outputs_list_x2`; outputs=TxInfo field 2 teaching TxOut list; fee field 3 legacy; multi-asset teaching Constr 0 [I lov; I tok] | — |
| A1 AdaBasic real Tx.Outputs residual | **open** | TX_OUTPUTS host stand-in only | was X2 — unlocked |
| L2 CardaLog SC residual relations | **open** | Host-heavy SC | was X2 — unlocked |
| K3 Karda surface language | **open** | API + pretty only | — |
| K4 Karda product CLI | **open** | No peer CLI | — |
| A5 AdaBasic blueprint | **open** | No CIP-57 path | — |
| L5 CardaLog pluc costs | **open** | Thin vs peers | — |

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
| All Tier-1 `done` | **no** |
| All Tier-2 `done` or escalated | **no** |
| Anti-early-exit | **do not complete** |

## Session log

- 2026-08-07: Status initialized from Tier-1/2 backlog snapshot (post residual-bar W16).
- 2026-08-07: **X2 done** — `Sc_fixture` encodes teaching TxOut list at TxInfo outputs (field 2); fee still field 3; `project_output_lovelaces(_from_ctx)`; `test_sc_fixture_outputs_list_x2` green (`make test-kernel` 55 OK).
- 2026-08-07: **X1 done** — `src/backend/residual_c01.ml` product CABOL residual SC C01 (redeemer+lovelace via `evaluate_validator_with_data`); family tests + c01-agreement.sh; suite 16 OK.
