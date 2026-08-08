# Wave 8 — living status (authentic FE + vault S3)

**Goal:** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Blueprint (Gemini):** [`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md)  
**Baseline closed:** Wave 7 (`WAVE7-STATUS.md`)  
**Updated:** 2026-08-08 (Wave 0 — open)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W8-001 | FE residual SC wrappers ×4 | **open** | — |
| W8-002 | Vault S3 demos ×4 + multi-blob BE-009 | **open** | — |
| W8-003 | Karda K/APL vector track | **open** | — |
| W8-004 | CLI honesty modes (3 stamps) | **open** | — |
| W8-005 | CardaSQL backlog doc | **done** | `BACKLOG-CARDASQL.md` |

## Engineering corrections (active)

- Dual-parse: do **not** hard-refuse PasCard `require-*` (legacy).  
- Karda: vector **primary** for S3; W7 SCHEMA/TABLE residual stays dual-parse until migration green.  
- CardaLog: bounded residual only; no cut/asserta on-chain product.  
- S3 labels = residual SC Data walk, not fixture inject.  
- **AdaBasic LINQ:** VB-style 1D `FROM…WHERE…SELECT` + `.Sum` accepted for W8 ([`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md)); not SQL-on-Karda; refuse JOIN/GROUP BY/ORDER BY as residual.

## AdaBasic LINQ (W8 extension)

| Sub-ID | Title | Status |
|--------|-------|--------|
| W8-ABAS-LINQ-001…005 | Parse / residual lower / SC project / refuse / S3 demo | **open** (design recorded) |

## Goal complete?

| Check | State |
|-------|-------|
| W8-001…004 done or wontfix | **no** |
| Suites + honesty | **pending** |

## Session log

- Wave 0: blueprint saved; goal + status open; start recommendation = W8-001 then S3 demos; W8-003 with wrappers not SQL-delete-first.  
- 2026-08-08: AdaBasic VB-style 1D LINQ recorded (`ADABASIC-LINQ-W8.md`); under W8-001/002; CardaSQL remains separate backlog.
