# Wave 8 — living status (authentic FE + vault S3)

**Goal:** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Plan:** [`WAVE8-PLAN.md`](./WAVE8-PLAN.md)  
**Blueprint:** [`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md)  
**Baseline closed:** Wave 7  
**Updated:** 2026-08-08 (skeptic-hard surface residual + stamp honesty)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W8-001 | FE residual SC wrappers ×4 | **done** | Surface forms → `Residual_sc_pred`: PasCard `require-tx-*` (`residual_sc_surface` + `Smoke.compile_source`); AdaBasic `HAS_SIGNER` / `TX_LOWER_BOUND` / `VALUE_PAID_TO` (`Surface.parse_and_compile`); CardaLog `tx_signed_by` / `tx_lower_bound` / `tx_paid_to` (`Surface.compile`); Karda vector `ASSERT…IN SIGNERS` / `PAID-TO` / `VALID-LOWER` (`Surface.compile_auto`, multi-leg prefer paid). Suite −/+ BE-009 + surface source tests. |
| W8-002 | Vault S3 demos ×4 + multi-blob | **done** | `examples/*/vault_s3_residual_sc.*` multi-leg residual SC; `eval_vault_s3_claim` multi-blob accept/reject; CLI `stamp=[RESIDUAL-SC]`; `docs/family-site/vault.html` S3 honesty (product UPLC strongest leg; matrix in suite). |
| W8-003 | Karda K/APL vector residual | **done** | Multi-line vector residual (prefer paid); JOIN/GROUP BY refuse; SCHEMA dual-parse green. |
| W8-004 | CLI honesty stamps | **done** | `Backend_artifacts.cli_stamp_of_*` → `[HOST-FOLD]` / `[FIXTURE-RESIDUAL]` / `[RESIDUAL-SC]`; FE CLIs print `stamp=`; host-fold markers explicit (`mode: host-fold` / `teaching host-fold vault`) so S2 comments do not false-positive. |
| W8-005 | CardaSQL backlog doc only | **done** | `BACKLOG-CARDASQL.md` — **no impl** |

## Deferred (not implemented)

| Item | Doc |
|------|-----|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` |
| CardaSQL package | `BACKLOG-CARDASQL.md` |

## Process note

FE packages updated on controller integration branch for W8 delivery (glm-lane optional recovery path); substrate + surface residual + tests green. Skeptic pass required real FE surface parse→residual SC (not re-export-only theater).

## Verification (SCRATCH)

| Suite | Log | Result |
|-------|-----|--------|
| kernel | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-kernel.log` | OK 66 |
| backend | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-backend.log` | OK 40 |
| pascard | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-pascard.log` | OK 270 |
| adabasic | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-adabasic.log` | OK 192 |
| karda | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-karda.log` | OK 193 |
| cardalog | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-cardalog.log` | OK 152 |
| c01-agreement | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-suite-c01-agreement.log` | OK 16 |
| honesty stamps | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave8-honesty-stamps.log` | 8/8 OK |

## Goal complete?

| Check | State |
|-------|-------|
| W8-001…004 done or wontfix | **yes** |
| Suites + honesty | **yes** (implementer SCRATCH) |
| No LINQ / CardaSQL product impl | **yes** |

## Session log

- Wave 0–5: Residual_sc ×4, vault S3, karda vector, CLI stamps.
- Skeptic rejection: re-exports / host-fold theater insufficient.
- Hardening: `residual_sc_surface` ×3 + pascard/adabasic/cardalog routing; karda multi-leg vector; residual S3 demos; host-fold marker fix; full suite re-verify + stamp smoke.
- **Next:** Wave 9 composite single-script claim — [`WAVE9-PLAN.md`](./WAVE9-PLAN.md) (LINQ/CardaSQL still deferred).
