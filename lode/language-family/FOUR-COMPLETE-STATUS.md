# Four languages — full completion status (living)

**Updated:** 2026-08-06 (wave3 harvest)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No `narrowed` under this goal** unless the goal doc is amended.

Evidence (wave3): pascard **178** / adabasic **49** / cardalog **38** / karda **49**; Class A **8/8**; c01-agreement **pass=5**; kernel **53**.

---

## Phase S — Substrate

| ID | Status | Evidence | Residual |
|----|--------|----------|----------|
| S1 SC Data path | **partial** | `evaluate_validator_with_data` + PasCard with_data | Full unConstr CEK residual decode |
| S2 Constr projection | **done** | `Kernel.Data_project` | — |
| S3 BE-009 list/map | **partial** | Residual PAdd chains | HeadList/map builtins |
| S4 KERN-010 | **partial** | live v0 classifier | Cross-FE eval-trace |
| S5 Class A | **done** | 8/8 | Deeper bodies |

## PasCard PASC-0…6

| WP | Status | Notes |
|----|--------|-------|
| PASC-0 | **partial** | Pretty roundtrip multi-stmt |
| PASC-1 | **partial** | Data_project inject |
| PASC-2 | **partial** | PasCore/DA |
| PASC-3 | **partial** | C01/C06 + with_data (arg still ignored by residual) |
| PASC-4 | **partial** | Fixed-N residual sum (not unbounded fold) |
| PASC-5 | **partial** | maps + CLI --source-map + cost/blueprint stubs |
| PASC-6 | **partial** | AUDIT-FREEZE candidate + corpus ≥50 |

## AdaBasic ABAS-0…5

| WP | Status | Notes |
|----|--------|-------|
| ABAS-0…2 | **partial** | MVP + explain + SC fixture |
| ABAS-3 | **partial** | FOR + nested FOR + FUNCTION |
| ABAS-4 | **partial** | Six PURPOSE + source_map |
| ABAS-5 | **partial** | AUDIT-PREVIEW + corpus ≥25 |

## CardaLog CLOG-0…7

| WP | Status | Notes |
|----|--------|-------|
| CLOG-0…2 | **partial** | RelCore + vault/signer |
| CLOG-3 | **partial** | aggregates |
| CLOG-4 | **partial** | NAF + second eligible policy |
| CLOG-5 | **partial** | bounded closure |
| CLOG-6 | **partial** | explain_plan expanded |
| CLOG-7 | **partial** | AUDIT-PREVIEW anchors |

## Karda KARD-0…6

| WP | Status | Notes |
|----|--------|-------|
| KARD-0…1 | **partial** | host + pretty |
| KARD-2 | **partial** | residual bulk sum (not full table kernels) |
| KARD-3 | **partial** | group residual |
| KARD-4 | **partial** | bounded join residual |
| KARD-5 | **partial** | dense matrix N≤4 seed |
| KARD-6 | **partial** | AUDIT-PREVIEW + diagnostics |

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **no** — all remaining **partial** |
| Full SC CEK / ledger costs / full tooling | **no** |
| Anti-early-exit | **do not complete** |

## Session log

- Phase S: Data_project + with_data.
- Wave1–3 concurrent middle-managers (glm-lane; GLM often hung → ACL implement).
- Tests: 178 / 49 / 38 / 49. Still multi-session residual for true dossier `done`.
