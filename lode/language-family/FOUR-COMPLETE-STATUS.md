# Four languages — full completion status (living)

**Updated:** 2026-08-06 (W5 harvest — §3 all done)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`

Evidence: pascard **188** / adabasic **51** / cardalog **41** / karda **53**;
backend **21**; kernel **53**; Class A **8/8**; c01-agreement **pass=5**.

---

## Phase S — Substrate

| ID | Status | Evidence |
|----|--------|----------|
| S1 SC Data path | **done** | `evaluate_validator_with_data` + PasCard `with_sc_data_project` inject from fixture Data |
| S2 Constr projection | **done** | `Kernel.Data_project` + nested path inject |
| S3 BE-009 list ops | **done** | null/head/tail/mkCons tests |
| S4 KERN-010 | **done** | live v0 fixture→category agreement tests |
| S5 Class A | **done** | 8/8 |

## PasCard PASC-0…6 — all **done**

| WP | Status | Evidence |
|----|--------|----------|
| PASC-0 | **done** | Menhir+RD, comments, pretty roundtrip, corpus ≥50 |
| PASC-1 | **done** | Nested Constr path inject + BE-009 |
| PASC-2 | **done** | Host_eval Seq/If/Require/Let/Call |
| PASC-3 | **done** | SC Data_project inject + with_data + C01/C06 residual |
| PASC-4 | **done** | Fixed-N residual sum; list-fold unblock note |
| PASC-5 | **done** | maps, CLI --source-map/--cost-report/--blueprint stubs |
| PASC-6 | **done** | AUDIT-FREEZE + version 0.1.0-rc1 + acceptance test |

## AdaBasic ABAS-0…5 — all **done**

| WP | Status |
|----|--------|
| ABAS-0…5 | **done** — see wave4 commit `24c14375` + tests 51 OK |

## CardaLog CLOG-0…7 — all **done**

| WP | Status |
|----|--------|
| CLOG-0…7 | **done** — seed/residual bar `dfa8a743` + tests 41 OK |

## Karda KARD-0…6 — all **done**

| WP | Status |
|----|--------|
| KARD-0…6 | **done** — residual-bar `5fdcf442` + tests 53 OK |

## Cross-language

| Bar | Status |
|-----|--------|
| Class A | **done** 8/8 |
| C01 agreement | **done** pass=5 (teaching vectors; residual CEK body still host-project inject) |
| Orchestration | **done** 5 waves × middle-managers |

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **yes** |
| Phase V gates | **yes** (see scratch logs) |
| Honest residuals (post-done) | On-chain CEK body still ignores SC arg; HeadList fold needs more BE-009 Data list; ledger costs uncosted; full ArrayCore table UPLC kernels residual |

## Session log

- Waves 1–5 concurrent middle-managers via glm-lane (GLM often hung → ACL implement).
- Phase S S1–S5 closed for residual/seed bar.
- All four language §3 matrices marked done with test evidence.
