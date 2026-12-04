# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (product-hard closes via GOAL-PRODUCT-HARD-PARITY)  
**Goal (process bar):** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Product-hard goal:** [`GOAL-PRODUCT-HARD-PARITY.md`](./GOAL-PRODUCT-HARD-PARITY.md)  
**Product-hard status:** [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md)  
**Defects:** [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)

Legend: `process-closed` | `product-hard` | `partial` | `open`  

Honest framing after qwen3.8-max: process-closed scaffolding ≠ product-hard.
Product-hard closes live in PRODUCT-HARD-STATUS (CRIT/HIGH + MED 006–013).

---

## Tier 1

| ID | Process | Product-hard | Commit / notes |
|----|---------|--------------|----------------|
| X1 CABOL residual SC | **process-closed** | **product-hard** (DEF-001) | Residual_c01 family residual SC CEK; host-IF teaching parallel |
| X2 SC list + Value | **process-closed** | **product-hard** (DEF-002) | outputs list real; Map_ada Value + teaching Constr secondary |
| A1 Tx.Outputs FOR EACH | **process-closed** | **product-hard** (DEF-006) | multi-out sum + `FOR EACH RESIDUAL o IN SC.OUTPUTS` sugar |
| L2 CardaLog SC residual | **process-closed** | **product-hard** (DEF-003) | residual SC **outputs-list** sum — not redeemer-only |
| K3 Karda surface | **process-closed** | **process-closed** | minimal surface OK for process bar |
| K4 Karda CLI | **process-closed** | **process-closed** | public binary OK |
| A5 AdaBasic blueprint | **process-closed** | **product-hard** (DEF-013) | CIP-57; non-stub when pluc; stub when absent |
| L5 CardaLog pluc costs | **process-closed** | **process-closed** | pluc path when present |

## Tier 2

| ID | Process | Product-hard | Commit / notes |
|----|---------|--------------|----------------|
| X6 Recursive walker | **process-closed** | **product-hard** (DEF-010) | generic recursive fold API + size growth note |
| P1 PasCard fold X6 | **process-closed** | **product-hard** (DEF-007) | surface recursive sum path N>8 |
| K1 Karda recursive table | **process-closed** | **product-hard** (DEF-004) | Constr-row recursive bulk; flat K1 teaching alias |
| K2 Multi-column row | **process-closed** | **product-hard** (DEF-008) | Constr [B;I] biloc + CEK accept/reject |

**Substrate unlocks:** UnListData; multi-output fixtures; Map Value; inputs list; recursive fold API (`b8aa4fb5` + earlier).

---

## Goal complete?

| Check | State |
|-------|-------|
| Process-closed Tier-1+2 scaffolding | **yes** (artifacts + suites) |
| Product-hard parity (CRIT/HIGH + MED 006–013) | **yes** — see PRODUCT-HARD-STATUS |
| LOW polish DEF-014…017 | **open** (out of product-hard AC) |

## Session log

- 2026-08-07: Process bar closed with tests green.
- 2026-08-07: **Honesty reopen** after qwen3.8-max: process vs product-hard columns.
- 2026-08-07: Product-hard Wave 1 substrate + Wave 2 FE + Wave 3 tooling; verify suites green; product-hard columns closed for DEF-001…013.
