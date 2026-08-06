# Four languages — full completion status (living)

**Updated:** 2026-08-06 (wave2 harvest)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)  
**HEAD (integration):** post wave2 merges · FE tips: PASC `827dc340` ABAS `d3605d01` CLOG `2fca2295` KARD `6b11b92d`

Legend: `open` | `partial` | `done` | `blocked`  
**No `narrowed` under this goal** unless the goal doc is amended.

---

## Phase S — Substrate

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| S1 SC Data CEK / shared Data fixtures | **partial** | `evaluate_validator_with_data` + Sc_fixture blob tests; PasCard with_data path | Full unConstr CEK in residual programs |
| S2 Constr field projection | **done** | `Kernel.Data_project` + tests | FE when-bind surface still residual inject |
| S3 BE-009 list/map growth | **partial** | Residual PAdd chains for fixed N | HeadList/map builtins |
| S4 KERN-010 live category agreement | **partial** | Skeleton + live v0 classifier | Cross-FE eval-trace classifier |
| S5 Class A family set | **done** | 8/8 | Deepen bodies without break |

---

## PasCard — PASC-0…6

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| PASC-0 | **partial** | Menhir + corpus ≥40 | Full dossier surface polish |
| PASC-1 | **partial** | Data_project inject + Host_codec | Nested Constr encode |
| PASC-2 | **partial** | PasCore + Host_eval + DA | Multi-path edge cases |
| PASC-3 | **partial** | C01/C06 residual + with_data test | Programs still ignore SC Data arg |
| PASC-4 | **partial** | Residual PAdd sum+threshold (N≤8) | Unbounded list fold / HeadList |
| PASC-5 | **partial** | source_map_v3 + CLI `--source-map` | Blueprint/cost report/LSP |
| PASC-6 | **partial** | Error corpus | Freeze candidate + fuzz campaign |

## AdaBasic — ABAS-0…5

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| ABAS-0 | **partial** | Surface + EVALUATE | Full keyword/formatter dossier |
| ABAS-1 | **partial** | Basic_types + explain | Full surface typing |
| ABAS-2 | **partial** | C01 BE-009 + source_map | Shared SC Data CEK |
| ABAS-3 | **partial** | FOR UP TO + FUNCTION | Real Tx.Outputs FOR EACH |
| ABAS-4 | **partial** | All 6 PURPOSE + maps + eval | CLI/LSP tooling |
| ABAS-5 | **partial** | AUDIT-PREVIEW seed | Full external audit pack |

## CardaLog — CLOG-0…7

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| CLOG-0 | **partial** | RelCore host | Rich surface syntax |
| CLOG-1 | **partial** | Det/SemiDet | Out-modes complete |
| CLOG-2 | **partial** | Vault/signer BE-009 | SC-backed relations |
| CLOG-3 | **partial** | count/sum residual | Multiset bags |
| CLOG-4 | **partial** | NAF seed | Full multi-stratum |
| CLOG-5 | **partial** | bounded_reachability + residual | Recursive Horn saturate still forbidden |
| CLOG-6 | **partial** | explain_plan seed | CLI/cost/LSP |
| CLOG-7 | **partial** | AUDIT-PREVIEW seed | External review pack |

## Karda — KARD-0…6 (library exit interim only)

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| KARD-0 | **partial** | Host + pretty seed | Full surface grammar |
| KARD-1 | **partial** | Value/keyed | Surface examples |
| KARD-2 | **partial** | Residual PAdd bulk sum + Eval_reference | Full ArrayCore table UPLC kernels + ledger costs |
| KARD-3 | **partial** | group_pool → residual bulk sum | On-chain group_by UPLC |
| KARD-4 | **open** | — | Joins + fusion |
| KARD-5 | **open** | — | Scans after cost evidence |
| KARD-6 | **partial** | AUDIT-PREVIEW + axis/key diagnostics | Plan viewer / LSP / external review |

## Cross-language

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| CABOL family depth | **partial** | Class A 8/8 | Richer SC policy bodies |
| C01 agreement shared Data | **partial** | pass=5 host/flat | Shared CEK Data blobs |
| Orchestration glm-lane | **done** (process) | 2 waves × 4 middle-managers | Continue WO loop |

---

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **no** (most `partial`; KARD-4/5 `open`) |
| Phase V verification | **gates green for current tree; full DoD not met** |
| NR-* closed | **partial only** |

Evidence snapshot (wave2): pascard **176** / adabasic **39** / cardalog **37** / karda **42**; kernel **53**; Class A **8/8**; c01-agreement **pass=5**.

## Session log

- 2026-08-06: Matrix initialized; full-completion goal opened.
- 2026-08-06: Phase S substrate: Data_project + evaluate_validator_with_data (kernel 53 / backend 20).
- 2026-08-06 Wave1 middle-managers PASS (GLM hung→ACL implement): Constr inject/maps; ABAS-3 FOR/FUNCTION; CLOG-3/4; KARD residual bulk.
- 2026-08-06 Wave2 middle-managers PASS: PASC residual sum+with_data+CLI maps; ABAS-4/5; CLOG-5/6/7 seeds; KARD-3/6 seeds.
- **Not complete:** KARD-4/5 open; all languages still partial on dossier depth; SC CEK full decode open.
