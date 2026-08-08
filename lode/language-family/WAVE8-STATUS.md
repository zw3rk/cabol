# Wave 8 — living status (authentic FE + vault S3)

**Goal:** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Blueprint (Gemini):** [`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md)  
**Baseline closed:** Wave 7 (`WAVE7-STATUS.md`)  
**Updated:** 2026-08-08 (plan + /goal prompt ready; execution not started)  
**Plan:** [`WAVE8-PLAN.md`](./WAVE8-PLAN.md) · **Prompt:** [`GOAL-PROMPT-WAVE8.md`](./GOAL-PROMPT-WAVE8.md)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W8-001 | FE residual SC wrappers ×4 | **open** | — |
| W8-002 | Vault S3 demos ×4 + multi-blob BE-009 | **open** | — |
| W8-003 | Karda K/APL vector track | **open** | — |
| W8-004 | CLI honesty modes (3 stamps) | **open** | — |
| W8-005 | CardaSQL backlog doc only | **done** | `BACKLOG-CARDASQL.md` — **no impl** |

## Deferred (explicit non-work for W8)

| Item | Doc | Status |
|------|-----|--------|
| AdaBasic VB-style 1D LINQ | [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md) | **deferred** — design note only |
| CardaSQL / RelCarda | [`BACKLOG-CARDASQL.md`](./BACKLOG-CARDASQL.md) | **deferred** — backlog only |

Do **not** open FE MMs or commits for LINQ or CardaSQL during Wave 8.

## Engineering corrections (active)

- Dual-parse: do **not** hard-refuse PasCard `require-*` (legacy).  
- Karda: vector **primary** for S3; W7 SCHEMA/TABLE residual stays dual-parse until migration green.  
- CardaLog: bounded residual only; no cut/asserta on-chain product.  
- S3 labels = residual SC Data walk, not fixture inject.

## Goal complete?

| Check | State |
|-------|-------|
| W8-001…004 done or wontfix | **no** |
| Suites + honesty | **pending** |

## Session log

- Wave 0: blueprint saved; goal + status open; start recommendation = W8-001 then S3 demos; W8-003 with wrappers not SQL-delete-first.  
- 2026-08-08: AdaBasic LINQ design recorded then **deferred** (no W8 impl); CardaSQL same — backlog/doc only.  
- 2026-08-08: WAVE8-PLAN.md + GOAL-PROMPT-WAVE8.md; optional copilot-luna ask experiment on Wave 1 API table.
