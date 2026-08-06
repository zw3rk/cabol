# Four languages — full completion status (living)

**Updated:** 2026-08-06 (matrix initialized)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No `narrowed` under this goal** unless the goal doc is amended.

Baseline: ambitious MVP landed; residual NR-* reopened as **open** for full DoD.

---

## Phase S — Substrate

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| S1 SC Data CEK / shared Data fixtures | **partial** | `evaluate_validator_with_data` + Sc_fixture Data blob tests | Full unConstr in CEK still limited |
| S2 Constr field projection | **done** | `Kernel.Data_project` field_int/bytes/tag + vesting tests | FE surface when-bind still pending |
| S3 BE-009 list/map growth | **open** | Int/if/Delay residual | C02-sc / C04 fold / C05 |
| S4 KERN-010 live category agreement | **partial** | Skeleton + live v0 classifier test | Cross-FE eval-trace classifier |
| S5 Class A family set | **done** | 8/8 dedicated family | Deepen bodies without break |

---

## PasCard — PASC-0…6

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| PASC-0 | **partial** | Menhir + corpus (MVP) | Full dossier surface polish |
| PASC-1 | **partial** | Host_codec + Data_project inject (8ea46162) | Nested Constr encode |
| PASC-2 | **partial** | PasCore + Host_eval + DA | Multi-path edge cases |
| PASC-3 | **partial** | C01/C06 flat-inject BE-009 | Shared SC Data (S1) |
| PASC-4 | **partial** | Host Bound_coll inject | On-chain fold + cost (S3) |
| PASC-5 | **partial** | source_map_v3 emit on compile (8ea46162) | Blueprint/CLI/cost report |
| PASC-6 | **partial** | Error corpus expanded ≥40 | Freeze candidate doc |

## AdaBasic — ABAS-0…5

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| ABAS-0 | **partial** | Surface + EVALUATE (MVP) | Full formatter/keyword surface |
| ABAS-1 | **partial** | Basic_types + explain | Full surface typing |
| ABAS-2 | **partial** | C01 BE-009 + source_map | Shared SC Data (S1) |
| ABAS-3 | **partial** | FOR UP TO + FUNCTION + Eval_reference (d8bc4081) | Real Tx.Outputs FOR EACH |
| ABAS-4 | **partial** | PURPOSE MINTING seed | Full purposes + CLI |
| ABAS-5 | **open** | — | Audit preview |

## CardaLog — CLOG-0…7

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| CLOG-0 | **partial** | RelCore host interpreter | Rich surface syntax |
| CLOG-1 | **partial** | Det/SemiDet | Out-modes complete |
| CLOG-2 | **partial** | Vault/signer BE-009 | SC-backed relations (S1) |
| CLOG-3 | **partial** | count/sum + residual (e02c1178) | Multiset bags |
| CLOG-4 | **partial** | NAF seed + CLOG-E1005 (7bf4b3e0) | Full multi-stratum |
| CLOG-5 | **open** | — | Bounded recursion/closure |
| CLOG-6 | **open** | — | Planner + tooling |
| CLOG-7 | **open** | — | Audit preview |

## Karda — KARD-0…6 (library exit **not** accepted)

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| KARD-0 | **partial** | Host + pretty seed (19a1542a) | Full surface grammar |
| KARD-1 | **partial** | Value/keyed | Surface examples |
| KARD-2 | **partial** | Residual PAdd bulk sum + Eval_reference (19a1542a) | Full ArrayCore table kernels + costs |
| KARD-3 | **open** | Host group spikes | On-chain group + cost report |
| KARD-4 | **open** | — | Joins + fusion |
| KARD-5 | **open** | — | Scans after cost evidence |
| KARD-6 | **open** | — | Tooling + audit |

## Cross-language

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| CABOL family depth | **partial** | Dedicated shapes Class A 8/8 | Richer SC policy bodies |
| C01 agreement shared Data | **partial** | Host/flat agreement pass=5 | S1 shared blobs |
| Orchestration glm-lane | **done** (process) | skill + Agents.md | Use every wave |

---

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **no** |
| Phase V verification | **not run for full DoD** |
| NR-* closed | **no** |

## Session log

- 2026-08-06: Matrix initialized from post-MVP tree; full-completion goal opened.
  Karda library exit recorded as **not** full-complete. Four-lane middle-manager
  + GLM orchestration required via `glm-lane` skill.
- 2026-08-06: Phase S substrate: Data_project + evaluate_validator_with_data; kernel 53 / backend 20.

- 2026-08-06 Wave1: PASC 171 / ABAS 38 / CLOG 30 / KARD 34; middle-managers PASS (GLM hung→ACL implement).
