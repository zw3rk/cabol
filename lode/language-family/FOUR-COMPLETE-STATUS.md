# Four languages — full completion status (living)

**Updated:** 2026-08-07 (post-skeptic fix: KARD-4/5 evidence + docs + CLOG CLI deps)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`

Evidence: pascard **230** / adabasic **138** / cardalog **106** / karda **128**;
Class A **8/8**; c01-agreement **pass=5**; kernel **54**.

Orchestration: W6–W15 four-lane glm-lane under implementer `glm-lane-w{6..15}/`.

---

## Phase S — Substrate

| ID | Status | Evidence |
|----|--------|----------|
| S1 SC Data CEK | **done** | Residual multi-axis C01/C06 + family residual SC suite |
| S2 Constr projection | **done** | Data_project + residual Constr/Claim + surface when-bind residual |
| S3 BE-009 list | **done** | list + Data + **constrData** CEK |
| S4 KERN-010 | **done** | v0 classifier + residual agreement path |
| S5 Class A | **done** | 8/8 |

## PasCard PASC-0…6 — **all done**

| WP | Status | Evidence |
|----|--------|----------|
| PASC-0…6 | **done** | Menhir; W15 surface when-bind + multipath residual; C01/C06 residual SC; list-walk; pluc blueprint+exunits; AUDIT-FREEZE |

## AdaBasic ABAS-0…5 — **all done**

| WP | Status | Evidence |
|----|--------|----------|
| ABAS-0…5 | **done** | Surface+MAP+CLI+C01 residual SC+FOR residual+Tx.Outputs stand-in residual; AUDIT-FREEZE |

## CardaLog CLOG-0…7 — **all done**

| WP | Status | Evidence |
|----|--------|----------|
| CLOG-0…7 | **done** | RelCore residual; bags; two-stratum residual NAF; bounded closure; **`cardalog` CLI binary tests** (dune deps on `cardalog_main.exe`, no Skip); AUDIT-FREEZE |

## Karda KARD-0…6 — **all done** (GOAL §3.4 residual bars)

| WP | Status | Evidence |
|----|--------|----------|
| KARD-0 | **done** | Host table + surface formatter |
| KARD-1 | **done** | Keyed lookup + mint/payout residual |
| KARD-2 | **done** | Measured residual + **Constr-row table residual** CEK unit/Failure + pluc costs (`W15-TABLE-ROW-RESIDUAL.md` updated for ConstrData CEK) |
| KARD-3 | **done** | Group treasury residual + pluc cost |
| KARD-4 | **done** | Filter+map fusion residual + **source_map_v3 Some** (`test_kard4_fusion_source_map`) + **pluc cost** (`pluc_cost_of_fusion_residual` / `test_kard4_fusion_pluc_cost`); `W14-FUSION-EVIDENCE.md` residual bar met |
| KARD-5 | **done** | Scan residual + **pluc cost** (`pluc_cost_of_scan_residual` / `test_kard5_scan_pluc_cost`); `W14-SCAN-RESIDUAL.md` residual bar met |
| KARD-6 | **done** | AUDIT-FREEZE |

**Honesty:** unbounded recursive multi-column ArrayCore table kernels are **not** claimed; residual N≤8 + pluc measurement is the GOAL §3.4 bar.

## Cross-language

| Bar | Status |
|-----|--------|
| C01 residual SC Data | **done** (family suite + FE residual paths) |
| Class A | **done** 8/8 |
| Orchestration | **done** W6–W15 glm-lane proof |

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **yes** |
| NR-* closed under residual bars | **yes** |
| Skeptic KARD-4/5 source maps + costs | **yes** (this revision) |
| CLOG-6 CLI non-skip | **yes** (dune deps) |

## Docs aligned

- `LANGUAGE-READINESS.md` header: NR-* closed for full goal  
- `karda/KARD-2-LIBRARY-EXIT.md`: measured residual bar met  
- `W15-TABLE-ROW-RESIDUAL.md`: ConstrData CEK unit/Failure (not Unsupported)  
- `W14-FUSION-EVIDENCE.md` / `W14-SCAN-RESIDUAL.md`: residual bars met with maps/costs  
