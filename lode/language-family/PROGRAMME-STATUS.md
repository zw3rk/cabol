# Programme status (living)

**Updated:** 2026-08-06 (full residual drive)  
**Integration branch:** `audit/2026-06-17-findings`  
**Long goal:** [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md)

## Residual matrix

| Phase | Status | Notes |
|-------|--------|-------|
| M0 | Done | Known fails inventoried |
| M1 residual | **Advanced** | BE-009 residual fragment + honest CONF; BE-010 doc; Class A recheck always_accept |
| M2a | Done | MVP kernel |
| M2b residual | **Advanced** | Purpose_view stubs; KERN-009b categories; KERN-010 design; ADR-038 provisional policy |
| M3 host verticals | Done | GLM worktrees |
| M3 semantic exit | **Partial complete** | BE-009 observational C00/peq/mint; PORTFOLIO-GATE; SC-decode/C02-full **blocked** (documented) |
| M4 | **Partial** | C02 host multi-sig fixture + gate; full SC multi-sig deferred |
| M5 | **Minimum** | pascard CLI; uncosted labeling; TOOLING-STATUS |
| M6 | **Preview** | ASSURANCE-PREVIEW outline; reviewers not booked |

## Phase checklist (GOAL-PROGRAMME-FULL)

| Phase | Bar |
|-------|-----|
| A Substrate | ✅ residual BE-009/CONF, Class A, KERN-009b/010/002b, ADR-038 provisional, BE-010 |
| B M3 semantic | ✅ observational on exercised classes + M3 PORTFOLIO-GATE; blocked classes explicit |
| C M4 depth | ✅ C02 host-fold multi-sig + C01/C06 retained + M4 PORTFOLIO-GATE |
| D M5 tooling | ✅ pascard CLI + uncosted rule doc |
| E M6 preview | ✅ ASSURANCE-PREVIEW.md |

**Honest residual still open (not blockers for this residual goal bar):** public Plutus suite, SC-decode, full C02/C05 observational, independent reviewers engaged, SBOM generation, full dossier grammars.

## Product claim

Through M4: **CABOL + PasCard** product; A/C/D **prototypes** (M3+M4 gates).

## FE worktrees

| FE | Worktree | Branch |
|----|----------|--------|
| AdaBasic | `…/cabol-adabasic` | `family/adabasic-dev` |
| PasCard | `…/cabol-pascard` | `family/pascard-dev` |
| Karda | `…/cabol-karda` | `family/karda-dev` |
| CardaLog | `…/cabol-cardalog` | `family/cardalog-dev` |

## Session log (append only)

- 2026-08-06: M3 host verticals merged from GLM worktrees; programme long goal authored.
- 2026-08-06: Phase A–E residual drive — BE-009 Force/Delay/equalsInteger/ifThenElse; evaluate_validator; observational PasCard tests; KERN-009b/Purpose_view/KERN-010; portfolio gates; M4 multi-sig host; M5/M6 docs.
