# Four languages — full completion status (living)

**Updated:** 2026-08-07 (W16 — KARD-4/5 closed via **worktree** real fusion maps + MM review)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Evidence: pascard **230** / adabasic **138** / cardalog **106** / karda **128**;
Class A **8/8**; c01-agreement **pass=5**.

Orchestration: W6–W16 four-lane glm-lane; **closing KARD-4/5** review:
`implementer/glm-lane-w16/karda/karda-review.md` (TIP `c2091a2e`).

---

## Phase S — Substrate — **done**

| ID | Status | Evidence |
|----|--------|----------|
| S1–S5 | **done** | Residual SC Data CEK; Constr projection; BE-009+ConstrData; KERN-010 v0; Class A 8/8 |

## PasCard PASC-0…6 — **all done**

W15 surface when-bind + multipath residual; C01/C06 residual SC; list-walk; pluc art; AUDIT-FREEZE.

## AdaBasic ABAS-0…5 — **all done**

Surface+MAP+CLI+C01 residual SC+FOR/Tx.Outputs stand-in residual; AUDIT-FREEZE.

## CardaLog CLOG-0…7 — **all done**

RelCore residual; residual NAF; CLI binary tests; AUDIT-FREEZE.

## Karda KARD-0…6 — **all done**

| WP | Status | Evidence |
|----|--------|----------|
| KARD-0…3 | **done** | Prior waves (surface, lookup, measured residual Constr-row, treasury) |
| KARD-4 | **done** | **W16 worktree** `c2091a2e`: `fusion_source_map_locs` + `compile_bulk_filter_map_*` has `source_map_locs = Some …` (named `filter_keep`/`map_apply`/`acc_add`); test asserts non-skeleton map content; pluc fusion cost; MM review: "KARD-4: done under residual bar" |
| KARD-5 | **done** | Scan residual + `pluc_cost_of_scan_residual`; MM review: "KARD-5: done under residual bar" |
| KARD-6 | **done** | AUDIT-FREEZE |

**Triple gate (strategist):** (a) tip `c2091a2e` on family/karda-dev merged; (b) fusion path `Some (fusion_source_map_locs ~name)` not None; (c) W16 MM review explicit done — **all hold**.

**Honesty:** unbounded recursive multi-column ArrayCore kernels not claimed; residual N≤8 + real fusion locs + pluc costs = GOAL §3.4 residual bar.

## Cross-language — **done**

C01 residual SC suite; Class A 8/8; glm-lane orchestration W6–W16.

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs `done` | **yes** |
| Process AC4 (FE via worktree+MM) | **yes** for KARD-4/5 close (`c2091a2e`) |
| Anti-theater fusion maps | **yes** (named locs, not length-only skeleton) |
