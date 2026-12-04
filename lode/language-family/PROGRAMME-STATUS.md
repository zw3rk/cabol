# Programme status (living)

**Updated:** 2026-08-06 (programme residual drive + concurrent four-lane GLM)  
**Integration branch:** `audit/2026-06-17-findings`  
**Long goal:** [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md)  
**Related:** [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md) MVP landed with NR-* residuals

## Residual matrix

| Phase | Status | Notes |
|-------|--------|-------|
| M0 | **Done** | Baseline discipline; known fails inventoried |
| M1 residual | **Done (honesty-bounded)** | BE-009 residual + honest CONF; BE-010 determinism tests; Class A family harness |
| M2a | **Done** | MVP kernel for C01 |
| M2b residual | **Advanced / honesty-blocked** | Purpose_view; KERN-009b; KERN-010 design + suite skeleton; SC-decode vectors still blocked |
| M3 host verticals | **Done** | GLM worktrees historically |
| M3 semantic exit | **Done (exercised classes)** | C01/C06 PasCard accept+reject BE-009; AdaBasic C01; CLOG vault; Karda residual; SC-decode blocked |
| M4 product depth | **Advanced** | C01→C02 residual PLte→C03 schema→C06; family C00–C06 + C01 reject Class A **8/8**; full SC multi-sig still open |
| M5 | **Minimum** | PasCard CLI; uncosted labeling (`m5/TOOLING-STATUS.md`) |
| M6 | **Preview** | `m6/ASSURANCE-PREVIEW.md` outline |

## Phase checklist (GOAL-PROGRAMME-FULL §4)

| Phase | Bar | Evidence |
|-------|-----|----------|
| A Substrate | ✅ honesty-blocked where required | `m1/BE-009-CONF.md`, `m1/BE-010-DETERMINISM.md`, Class A `make test-class-a-family`, `m2/KERN-010-DESIGN.md` |
| B M3 semantic (exercised classes) | ✅ | Observational Eval_reference; `m3/PORTFOLIO-GATE.md` |
| C M4 depth | ✅ residual (not full SC multi-sig) | C02/C03/C06 tests; family fixtures; `m4/PORTFOLIO-GATE.md` |
| D M5 tooling | ✅ minimum / uncosted | `m5/TOOLING-STATUS.md` |
| E M6 preview | ✅ outline | `m6/ASSURANCE-PREVIEW.md` |

## Concurrent FE law (this drive)

| Lane | Worktree | Branch | Dispatch |
|------|----------|--------|----------|
| PasCard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | guarded task WO |
| AdaBasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | guarded task WO |
| Karda | `…/cabol-karda-<task>` | `family/karda-<task>` | guarded task WO |
| CardaLog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | guarded task WO |

Controller **never** implements `src/{pascard,adabasic,karda,cardalog}`.  
Each WO freezes one lowercase task identifier. Dispatch only through
`m3/scripts/fe-task-guard.sh` or a launcher that invokes it. The old shared
lane worktrees and `family/*-dev` branches are retired.

## Ambitious MVP inventory (already landed — do not re-claim as programme-only)

| Bar | Status |
|-----|--------|
| PasCard PASC-0…3 Menhir + C01/C06 SC residual accept+reject | done (166 tests) |
| AdaBasic ABAS-0…2 + BE-009 + source_map | done (29 tests) |
| CardaLog CLOG-0…2 vault BE-009 | done (19 tests) |
| Karda KARD-0…2 library exit + BE-009 residual | narrowed/done (23 tests) |
| S-036 observational agreement | done (`test/family/test_c01_agreement.ml`, pass=5) |
| Class A dedicated family C00–C06 + C01 reject | done 8/8 |

## Still open (honest — programme residual)

| ID | Residual | Blocks |
|----|----------|--------|
| **NR-SC-DATA-CEK** | Full V3 ScriptContext CEK Data decode | Full C02 multi-sig observational; identical binary SC Data agreement |
| **NR-CONSTR-CEK** | Constr payload field projection in CPS | `when Claim(amount)` binds host-doc only |
| **NR-BULK-UPLC** | On-chain list fold / ArrayCore bulk | Costed Karda kernels |
| **NR-PASC-ART** | Full source maps/blueprint/LSP dossier | M5 product polish |
| KERN-010 category agreement | Executable ADR-036 category suite | Full cross-language category match |
| M6 independent reviewers | Not booked | External release only |

## Product claim

Through M4: **CABOL + PasCard** product; A/C/D **prototypes** (M3+M4 gates).

## Session log

- 2026-08-06: M3 host verticals; programme long goal.
- 2026-08-06: Phases A–E residual; skeptic rejected over-claimed C02 host-fold + missing CABOL fixtures.
- 2026-08-06: Fix — residual PLt/PLte, C03 schema fixture, Class A family harness.
- 2026-08-06: Ambitious four-language MVP (dossier) + C06 reject BE-009; readiness NR-*.
- 2026-08-06 (this drive): Refresh status for programme residual; concurrent four-lane GLM WOs for M4 FE residual slices.
- 2026-08-06 (harvest): Four concurrent FE lanes merged —
  PasCard C02 surface msig (**168 OK**); AdaBasic surface EVALUATE BE-009 (**30 OK**);
  Karda library conservation/obligation spikes (**29 OK**); CardaLog signer_role + vault residual (**20 OK**).
  Gates: Class A 8/8; c01-agreement pass=5; kernel 50 (KERN-010 skeleton); portfolio gates + M6 maintenance cost.
