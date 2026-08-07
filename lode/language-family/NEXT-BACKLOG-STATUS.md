# Next backlog — living status (post product-hard)

**Goal:** [`GOAL-NEXT-BACKLOG.md`](./GOAL-NEXT-BACKLOG.md)  
**Authority:** [`NEXT-GOALS-2026-08-07.md`](./NEXT-GOALS-2026-08-07.md)  
**Defects:** DEF-014…017 + DEF-018…032 ([`../critical-review/qwen38-code-review-next.md`](../critical-review/qwen38-code-review-next.md))  
**Baseline closed:** product-hard DEF-001…013 — do not re-open without VERIFY  
**Updated:** 2026-08-07 (Wave 0 honesty reopen)  
**Controller tip:** `982188b3`  

Legend: `open` | `partial` | `done` | `wontfix`

---

## Goals G1…G6

| ID | Status | Evidence | Notes |
|----|--------|----------|-------|
| G1 Surface residual truth | **open** | — | DEF-018 |
| G2 Blaster residual parity | **open** | — | DEF-019; deferral allowed with status note |
| G3 Example credibility | **open** | — | DEF-021 ≥3 each FE |
| G4 Residual policy hardening | **open** | — | DEF-023/025/027/028/029 |
| G5 LSP beachhead | **open** | — | DEF-022; deferral allowed with status note |
| G6 Doc/test trust | **open** | — | DEF-024 + DEF-026 minimum |

---

## CRIT / HIGH (must close or user-wontfix)

| DEF | Sev | Status | Evidence | Notes |
|-----|-----|--------|----------|-------|
| DEF-018 multi-require CABOL surface residual | CRIT | **open** | — | VERIFY; or wontfix Residual_c01 product path |
| DEF-019 Blaster hybrid banks partial | HIGH | **open** | — | full residual or explicit non-product gate |
| DEF-020 Map_ada depth/empty/dup | HIGH | **open** | — | property tests |
| DEF-021 FE examples thin | HIGH | **open** | — | ≥3 + README + CI each of adabasic/karda/cardalog |
| DEF-022 FE LSP missing | HIGH | **open** | — | beachhead or multi-year deferral |
| DEF-023 multi-validator blueprint residual | HIGH | **open** | — | note + negative test or wontfix |

---

## MED

| DEF | Status | Evidence | Notes |
|-----|--------|----------|-------|
| DEF-024 PasCard README C01 “Later” | **open** | — | Wave 1 pascard |
| DEF-025 inputs residual policy | **open** | — | Wave 2 kernel |
| DEF-026 skip manifest | **open** | — | Wave 3 G6 |
| DEF-027 chooseList golden | **open** | — | Wave 2 backend |
| DEF-028 fee-field legacy | **open** | — | Wave 2; extends DEF-017 |
| DEF-029 process ACL residual SC | **open** | — | out of CRIT gate; G4 optional |

---

## LOW polish

| DEF | Status | Notes |
|-----|--------|-------|
| DEF-014 Karda package docs | **open** | Wave 1 karda |
| DEF-015 c01 host-IF lead | **open** | optional |
| DEF-016 PasCard unroll docs | **open** | Wave 1 pascard |
| DEF-017 fee-field legacy | **open** | with DEF-028 |
| DEF-030 c01-agreement breadth | **open** | optional beyond G6 min |
| DEF-031 docs lag | **open** | with 014/016 |
| DEF-032 debug source maps | **open** | optional |

---

## Goal complete?

| Check | State |
|-------|-------|
| CRIT/HIGH DEF-018…023 done or wontfix | **no** |
| G3 examples CI-tested | **no** |
| G1 DEF-018 closed | **no** |
| G6 min (024 + skip manifest) | **no** |
| G2/G5 closed or explicit deferral | **no** |
| Suites green + scratch logs | **pending** |

## Session log

- Wave 0: honesty reopen — all CRIT/HIGH open; product-hard baseline stays closed.
