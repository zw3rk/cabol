# Tier-1 + Tier-2 residual status (living)

**Updated:** 2026-08-07 (honesty reopen — process vs product-hard)  
**Goal (process bar):** [`GOAL-TIER12-RESIDUAL-COMPLETE.md`](./GOAL-TIER12-RESIDUAL-COMPLETE.md)  
**Product-hard goal:** [`GOAL-PRODUCT-HARD-PARITY.md`](./GOAL-PRODUCT-HARD-PARITY.md)  
**Product-hard status:** [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md)  
**Defects:** [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)

Legend: `process-closed` | `product-hard` | `partial` | `open`  
**qwen3.8-max:** claiming all IDs product-hard was an **overclaim**. Rows below separate bars.

---

## Tier 1

| ID | Process | Product-hard | Commit / notes |
|----|---------|--------------|----------------|
| X1 CABOL residual SC | **process-closed** | **partial** (DEF-001) | Residual_c01 stamp; host-IF c01 still parallel |
| X2 SC list + Value | **process-closed** | **partial** (DEF-002) | outputs list real; Value teaching Constr [I] not Map |
| A1 Tx.Outputs FOR EACH | **process-closed** | **partial** (DEF-006) | multi-out sum residual; not FOR EACH o IN SC.OUTPUTS sugar |
| L2 CardaLog SC residual | **process-closed** | **partial** (DEF-003) | redeemer-only — not outputs/inputs relations |
| K3 Karda surface | **process-closed** | **process-closed** | minimal surface OK for process bar |
| K4 Karda CLI | **process-closed** | **process-closed** | public binary OK |
| A5 AdaBasic blueprint | **process-closed** | **partial** (DEF-013) | CIP-57 shape; stub when no pluc |
| L5 CardaLog pluc costs | **process-closed** | **process-closed** | pluc path when present |

## Tier 2

| ID | Process | Product-hard | Commit / notes |
|----|---------|--------------|----------------|
| X6 Recursive walker | **process-closed** | **partial** (DEF-010) | Z-combinator sum; not generic fold API |
| P1 PasCard fold X6 | **process-closed** | **partial** (DEF-007) | API recursive; not surface lower |
| K1 Karda recursive table | **process-closed** | **open** (DEF-004) | flat IData via Residual_list_rec — not Constr-row recursive |
| K2 Multi-column row | **process-closed** | **partial** (DEF-008) | Constr [I;I] unrolled; key not bytes |

**Substrate unlocks (process):** UnListData `5c85d353`; multi-output fixtures `7a74e5e0`.

---

## Goal complete?

| Check | State |
|-------|-------|
| Process-closed Tier-1+2 scaffolding | **yes** (artifacts + suites) |
| Product-hard parity | **no** — see PRODUCT-HARD-STATUS |
| Anti-early-exit product-hard | **do not claim complete** without PRODUCT-HARD-STATUS |

## Session log

- 2026-08-07: Process bar closed with tests green.
- 2026-08-07: **Honesty reopen** after qwen3.8-max: process vs product-hard columns; product-hard work in PRODUCT-HARD-STATUS / GOAL-PRODUCT-HARD-PARITY.
