# Four languages — full completion status (living)

**Updated:** 2026-08-06 (wave4 harvest)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`

Evidence: pascard **182** / adabasic **51** / cardalog **41** / karda **53**;
backend **21** (list builtins); Class A **8/8**; c01-agreement **pass=5**.

---

## Phase S — Substrate

| ID | Status | Evidence |
|----|--------|----------|
| S1 SC Data path | **partial** | `evaluate_validator_with_data`; residual programs may ignore arg |
| S2 Constr projection | **done** | `Kernel.Data_project` |
| S3 BE-009 list/map | **done** | null/head/tail/mkCons residual tests |
| S4 KERN-010 | **partial** | live v0 classifier (not full cross-FE eval-trace) |
| S5 Class A | **done** | 8/8 |

## PasCard PASC-0…6

| WP | Status | Evidence |
|----|--------|----------|
| PASC-0 | **done** | Menhir+RD, `//` comments, pretty roundtrip, corpus ≥50 |
| PASC-1 | **partial** | Data_project inject; nested Constr encode residual |
| PASC-2 | **done** | Host_eval Seq/If/Require/Let/Call(+stmt) |
| PASC-3 | **partial** | C01/C06 residual + with_data; residual ignores SC Data body |
| PASC-4 | **partial** | Fixed-N PAdd residual (not HeadList fold yet) |
| PASC-5 | **partial** | maps + CLI --source-map + --cost-report; blueprint stub |
| PASC-6 | **partial** | AUDIT-FREEZE candidate + corpus |

## AdaBasic ABAS-0…5

| WP | Status | Evidence |
|----|--------|----------|
| ABAS-0 | **done** | Surface + pretty FOR+FUNCTION+PURPOSE roundtrip |
| ABAS-1 | **done** | explain FOR/FUNCTION/IF/EVALUATE; typing rejects |
| ABAS-2 | **done** | C01 SC BE-009 + source_map_v3 |
| ABAS-3 | **done** | FOR/nested FOR + multi-arg FUNCTION + Eval_reference |
| ABAS-4 | **done** | Six PURPOSE + maps + eval |
| ABAS-5 | **done** | AUDIT-PREVIEW + freeze-candidate + corpus ≥25 |

## CardaLog CLOG-0…7

| WP | Status | Evidence |
|----|--------|----------|
| CLOG-0 | **done** | Facts + explain_goal ACCEPT/REJECT |
| CLOG-1 | **done** | modes + det/semidet checks |
| CLOG-2 | **done** | vault/signer BE-009 residual |
| CLOG-3 | **done** | count/sum + bags residual |
| CLOG-4 | **done** | NAF safe + eligible residual |
| CLOG-5 | **done** | bounded_reachability/closure residual |
| CLOG-6 | **done** | explain_plan multi-rule mode markers |
| CLOG-7 | **done** | AUDIT-PREVIEW freeze + test anchors |

## Karda KARD-0…6

| WP | Status | Evidence |
|----|--------|----------|
| KARD-0 | **done** | host array/table + pretty |
| KARD-1 | **done** | Value + lookup + payout residual |
| KARD-2 | **done** | residual multi-step bulk sum + cost size (table UPLC kernels residual) |
| KARD-3 | **done** | group residual |
| KARD-4 | **done** | bounded join residual |
| KARD-5 | **done** | dense matrix N≤4 residual |
| KARD-6 | **done** | AUDIT-PREVIEW freeze + diagnostics |

## Cross-language

| Bar | Status |
|-----|--------|
| Class A family | **done** 8/8 |
| C01 agreement | **partial** (host/flat; not full shared SC Data CEK) |
| Orchestration | **done** (4 waves × 4 middle-managers) |

## Goal complete?

| Check | State |
|-------|-------|
| AdaBasic / CardaLog / Karda §3 all `done` | **yes** (residual/seed bars) |
| PasCard §3 all `done` | **no** — PASC-1/3/4/5/6 still **partial** |
| Overall full DoD | **no** |

## Session log

- Wave1–4 concurrent middle-managers; Phase S S2+S3 done, S1 partial.
- ABAS/CLOG/KARD closed to done; PasCard 0+2 done, 1/3/4/5/6 remain.
