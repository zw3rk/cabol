# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (goal opened)  
**Goal:** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Baseline:** residual-bar §3 close in [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No silent `done` without commit + test name + log.**

---

## Tier 1 — parity / product-hard

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| X1 CABOL residual SC C01 | **open** | Product CABOL still host-IF parallel path | Substrate family residual SC |
| X2 SC list + multi-asset Value | **open** | Teaching fee=lovelace still primary | Kernel/fixture materialization |
| A1 AdaBasic real Tx.Outputs residual | **open** | TX_OUTPUTS host stand-in only | X2 |
| L2 CardaLog SC residual relations | **open** | Host-heavy SC | X2 |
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
