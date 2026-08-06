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

## Karda KARD-0…6 — KARD-4/5 **partial** (real fusion maps pending)

| WP | Status | Evidence |
|----|--------|----------|
| KARD-0 | **done** | Host table + surface formatter |
| KARD-1 | **done** | Keyed lookup + mint/payout residual |
| KARD-2 | **done** | Measured residual + Constr-row table residual CEK + pluc (worktree W15 `95fb3774` + CEK ConstrData) |
| KARD-3 | **done** | Group treasury residual + pluc cost |
| KARD-4 | **partial** | Fusion residual UPLC exists; **real fusion `source_map_locs` not yet** (empty skeleton theater rejected — reopen until worktree WO lands locs + MM review PASS) |
| KARD-5 | **partial** | Scan residual exists; **pluc cost on worktree tip + closing MM review** required (controller DIY a10290f1 not process-valid) |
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
| All §3 WPs `done` | **no** — KARD-4/5 **partial** (reopened skeptic honesty) |
| NR-* closed under residual bars | **partial** — KARD-4 real fusion maps pending worktree WO |
| CLOG-6 CLI non-skip | **yes** (dune deps on controller — OK tooling) |

## Docs / process

- KARD-4/5 reopened **partial** until **cabol-karda** WO lands real `source_map_locs` + MM review says done  
- Controller DIY of `src/karda` (a10290f1) is **not** process-valid for FE ACL  
- Closing path: worktree only → glm-lane MM → merge → status promote
