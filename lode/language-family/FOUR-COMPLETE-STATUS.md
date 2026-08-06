# Four languages — full completion status (living)

**Updated:** 2026-08-07 (W7 harvest — real DoD rungs; still incomplete)  
**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

Legend: `open` | `partial` | `done` | `blocked`  
**No seed/residual bars labeled `done`.** Skeptic 2026-08-06 rejected over-claim.

Evidence snapshot (gates green; **DoD incomplete**): pascard **195** /
adabasic **65** / cardalog **53** / karda **67**; Class A **8/8**;
c01-agreement **pass=5** (product C01 still host/flat note; residual
redeemer + deadline project are SC-Data CEK field evidence).

Orchestration:

- W6: `SCRATCH/full-w6/glm-lane/`
- W7: `SCRATCH/full-w7/glm-lane/`

---

## Phase S — Substrate

| ID | Status | Evidence | Blocker |
|----|--------|----------|---------|
| S1 SC Data CEK | **partial** | `evaluate_validator_with_data` + residual **redeemer** (W6) + residual **deadline** from Spending ScriptInfo/VestingDatum (W7) | Combined multi-require residual C01; product C01 agreement still host/flat |
| S2 Constr projection | **done** | `Kernel.Data_project` host path | FE when-bind CEK payload incomplete |
| S3 BE-009 list | **done** | list + Data primops exercised | — |
| S4 KERN-010 | **partial** | v0 classifier table | Cross-FE eval-trace agreement |
| S5 Class A | **done** | 8/8 | |

## PasCard PASC-0…6

| WP | Status | Why not full done |
|----|--------|-------------------|
| PASC-0 | **partial** | Menhir+corpus; dossier polish residual |
| PASC-1 | **partial** | Nested Constr inject; when-bind payload CEK incomplete |
| PASC-2 | **partial** | Host_eval solid; multi-path edge residual |
| PASC-3 | **partial** | **W6–W7:** field-dependent redeemer + deadline residuals from SC Data (`eval_residual_project_*`). Combined redeemer∧deadline residual optional not shipped; full multi-require C01 body still mixed host inject |
| PASC-4 | **partial** | List-walk sum residual; unbounded fold residual |
| PASC-5 | **partial** | pluc blueprint when available; cost text-chars not ledger |
| PASC-6 | **partial** | AUDIT-FREEZE candidate; external review not done |

## AdaBasic ABAS-0…5

| WP | Status | Why not full done |
|----|--------|-------------------|
| ABAS-0…2 | **partial** | Teaching surface strong; not full BASIC product bar |
| ABAS-3 | **partial** | **W6–W7:** residual sum + surface `REQUIRE SUM [..] >= N` → residual path; no Tx.Outputs FOR EACH |
| ABAS-4 | **partial** | PURPOSE + maps; library invoke documented; no product CLI/LSP binary |
| ABAS-5 | **partial** | AUDIT-PREVIEW expanded; external pack incomplete |

## CardaLog CLOG-0…7

| WP | Status | Why not full done |
|----|--------|-------------------|
| CLOG-0…1 | **partial** | Host RelCore + modes; no full surface language |
| CLOG-2…3 | **partial** | **W6–W7:** residual bag sum + conservation/join-obligation residuals; many policies still host-bool |
| CLOG-4…5 | **partial** | Host NAF/closure; no multi-stratum UPLC engine |
| CLOG-6…7 | **partial** | Planner/tooling + audit seed |

## Karda KARD-0…6

| WP | Status | Why not full done |
|----|--------|-------------------|
| KARD-0…1 | **partial** | Host + pretty; surface language residual |
| KARD-2…5 | **partial** | **W6–W7:** list-walk bulk sum + **filter-then-sum** residual (map/filter rung). Full ArrayCore group/table UPLC + ledger cost still **OPEN** |
| KARD-6 | **partial** | test/karda notes; external review incomplete |

## Cross-language

| Bar | Status |
|-----|--------|
| C01 agreement shared SC Data CEK | **partial** — product C01 host/flat; residual field CEK evidence advanced W6–W7 |
| Class A | **done** 8/8 |
| Orchestration glm-lane logs | **better** — W6+W7 four-lane reviews under SCRATCH |

## Goal complete?

| Check | State |
|-------|-------|
| All §3 WPs full DoD `done` | **no** |
| NR-SC-DATA-CEK / NR-BULK-UPLC / NR-PASC-ART closed | **no** (advanced; not closed) |
| Anti-early-exit | **do not complete** |

## Session log

- Skeptic 2026-08-06: reopened false `done`.
- **W6:** four middle-managers PASS — SC redeemer residual; AdaBasic residual sum; Karda list-walk bulk; CardaLog bag residual. Merges + gates green.
- **W7:** four middle-managers PASS —
  - pascard `f496092e` residual deadline from SC Data
  - adabasic `0314d4ed` surface REQUIRE SUM → residual
  - karda `b799f6a3` filter-then-sum residual
  - cardalog `d2902c18` residual conservation/join-sum
  - Merges through `82f0f46a`; gates green (195/65/67/53, Class A 8/8, c01 pass=5).

### Next waves (not done)

- PasCard: combined redeemer∧deadline residual; tooling/cost ledger path; PASC-6 audit pack
- AdaBasic: product CLI; FOR EACH over lists; audit pack
- CardaLog: surface language slice; residual NAF/stratum if feasible
- Karda: group residual / table bulk; escalate if cost-impossible
- Cross: C01 agreement on residual multi-field SC Data path
