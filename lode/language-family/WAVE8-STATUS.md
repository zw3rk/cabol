# Wave 8 — living status (authentic FE + vault S3)

**Goal:** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Plan:** [`WAVE8-PLAN.md`](./WAVE8-PLAN.md)  
**Blueprint:** [`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md)  
**Baseline closed:** Wave 7  
**Updated:** 2026-08-08 (W8-001…005 closed product-hard)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W8-001 | FE residual SC wrappers ×4 | **done** | `Residual_sc` in pascard/adabasic/cardalog/karda; suite tests −/+ BE-009; tip commits |
| W8-002 | Vault S3 demos ×4 + multi-blob | **done** | `examples/*/vault_s3_residual_sc.*`; `eval_vault_s3_claim` multi-blob tests; vault.html S3 |
| W8-003 | Karda K/APL vector residual | **done** | `Surface.compile_auto` SIGNER / PAID-TO / VALID-LOWER / ASSERT IN SIGNERS; JOIN/GROUP BY refuse; SCHEMA dual-parse green |
| W8-004 | CLI honesty stamps | **done** | `Backend_artifacts.cli_stamp_of_*` → `[HOST-FOLD]`/`[FIXTURE-RESIDUAL]`/`[RESIDUAL-SC]`; FE CLIs print stamp= |
| W8-005 | CardaSQL backlog doc only | **done** | `BACKLOG-CARDASQL.md` — **no impl** |

## Deferred (not implemented)

| Item | Doc |
|------|-----|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` |
| CardaSQL package | `BACKLOG-CARDASQL.md` |

## Process note

FE packages updated on controller integration branch for W8 delivery (glm-lane optional recovery path); substrate + wrappers + tests green.

## Goal complete?

| Check | State |
|-------|-------|
| W8-001…004 done or wontfix | **yes** |
| Suites + honesty | **yes** (SCRATCH wave8-suite-*, c01-agreement) |

## Session log

- Wave 0–5 executed 2026-08-08: Residual_sc ×4, vault S3, karda vector, CLI stamps, suites green.
