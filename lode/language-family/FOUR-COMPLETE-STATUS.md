# Four languages — full completion status (living)

**Updated:** 2026-08-06 (skeptic reopen — residual/seed ≠ full DoD)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No seed/residual bars labeled `done`.** Skeptic 2026-08-06 rejected over-claim.

Evidence snapshot (gates green but **DoD incomplete**): pascard 188 /
adabasic 51 / cardalog 41 / karda 53; Class A 8/8; agreement pass=5
(host/flat NR-SC-DATA-CEK).

---

## Phase S — Substrate

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| S1 SC Data CEK | **partial** | `evaluate_validator_with_data` + host Data_project inject | Residual UPLC still ignores SC arg body |
| S2 Constr projection | **done** | `Kernel.Data_project` | FE surface when-bind uses inject |
| S3 BE-009 list | **done** | null/head/tail/mkCons + iData/unIData/mkNilData/unConstr/fst/snd | — |
| S4 KERN-010 | **partial** | v0 classifier table | Cross-FE eval-trace agreement |
| S5 Class A | **done** | 8/8 | |

## PasCard PASC-0…6

| WP | Status | Why not full done |
|----|--------|-------------------|
| PASC-0 | **partial** | Menhir+corpus advanced; dossier polish residual |
| PASC-1 | **partial** | Nested Constr inject host-side; not CEK Constr field in residual |
| PASC-2 | **partial** | Host_eval solid; multi-path edge residual |
| PASC-3 | **partial** | + residual UnConstrData on ctx (uses SC Data arg); host inject still used for fields |
| PASC-4 | **partial** | HeadList unrolled walk + PAdd unroll; unbounded fold residual |
| PASC-5 | **partial** | Real double-CBOR compiledCode when pluc works; cost still text-chars not ledger |
| PASC-6 | **partial** | AUDIT-FREEZE candidate; external review not done |

## AdaBasic ABAS-0…5

| WP | Status | Why not full done |
|----|--------|-------------------|
| ABAS-0…2 | **partial** | Teaching surface strong; not full BASIC dossier product bar |
| ABAS-3 | **partial** | Host FOR range, not Tx.Outputs FOR EACH |
| ABAS-4 | **partial** | PURPOSE + maps; no product CLI/LSP |
| ABAS-5 | **partial** | AUDIT seed only |

## CardaLog CLOG-0…7

| WP | Status | Why not full done |
|----|--------|-------------------|
| CLOG-0…7 | **partial** | Host RelCore + residual accept/reject only; **seed bar ≠ full dossier** (no surface language, no multi-stratum engine, no on-chain relational UPLC) |

## Karda KARD-0…6

| WP | Status | Why not full done |
|----|--------|-------------------|
| KARD-0…1 | **partial** | Host + pretty; surface language residual |
| KARD-2…5 | **partial** / **blocked** for full | **Library + residual int-fold interim** (`KARD-2-LIBRARY-EXIT.md`); full on-chain ArrayCore bulk UPLC + ledger cost **OPEN** — revoked as full-complete |
| KARD-6 | **partial** | AUDIT seed only |

## Cross-language

| Bar | Status |
|-----|--------|
| C01 agreement shared SC Data CEK | **partial** — NR-SC-DATA-CEK (host/flat) |
| Class A | **done** 8/8 |
| Orchestration glm-lane logs | **partial** — waves ran; many GLM hangs → ACL implement; need real `{SCRATCH}/glm-lane-*` logs |

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs full DoD `done` | **no** |
| NR-SC-DATA-CEK / NR-BULK-UPLC / NR-PASC-ART closed | **no** |
| Anti-early-exit | **do not complete** |

## Session log

- Skeptic 2026-08-06: reopened false `done` (seed/residual/stub claims).
- Continuing real DoD work: list Data builtins, residual SC use, real PASC-5, Karda bulk or escalate.

- Skeptic reopen + progress: list-walk HeadList residual, blueprint hex via pluc, UnConstr SC residual.
