# Programme status (living)

**Updated:** 2026-08-06 (Phase C skeptic fix)  
**Integration branch:** `audit/2026-06-17-findings`  
**Long goal:** [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md)

## Residual matrix

| Phase | Status | Notes |
|-------|--------|-------|
| M0 | Done | Known fails inventoried |
| M1 residual | Advanced | BE-009 residual + honest CONF; BE-010; Class A |
| M2a | Done | MVP kernel |
| M2b residual | Advanced | Purpose_view; KERN-009b; KERN-010 design; ADR-038 provisional |
| M3 host verticals | Done | GLM worktrees |
| M3 semantic exit | Partial | Observational C00/peq/mint; PORTFOLIO-GATE; SC-decode blocked |
| M4 product depth | **Advanced (skeptic-addressed)** | Residual C02 PLte multi-sig; C03 schema+purpose; C01/C06 retained; CABOL family Class A set (7 contracts) via `make test-class-a-family` |
| M5 | Minimum | pascard CLI + uncosted labeling |
| M6 | Preview | ASSURANCE-PREVIEW outline |

## Phase checklist (GOAL-PROGRAMME-FULL)

| Phase | Bar |
|-------|-----|
| A Substrate | ✅ |
| B M3 semantic (exercised classes) | ✅ with blocked SC-decode documented |
| C M4 depth | ✅ residual C01→C02(PLte)→C03→C06 + CABOL family Class A fixtures; **not** full SC multi-sig / full C01–C06 dedicated CABOL ports |
| D M5 tooling | ✅ minimum |
| E M6 preview | ✅ outline |

### Phase C evidence

- PasCard: residual multi-sig (`Let n_signers` + `PLte`); schema_purpose_lock_c03; vesting C01; mint C06
- CABOL: `make test-class-a-family` / `m4/scripts/class-a-family-fixtures.sh` — 7 contracts Class A
- Captures: `{SCRATCH}/phase-c-pascard.log`, `{SCRATCH}/phase-c-cabol.log`

### Still open (honest, not faked as complete)

- ScriptContext Data decode / full on-chain multi-sig over signers list
- Dedicated CABOL C01–C06 ports (stand-in contracts used as thematic family set)
- Public Plutus conformance suite; independent reviewers engaged

## Product claim

Through M4: **CABOL + PasCard** product; A/C/D **prototypes**.

## Session log

- 2026-08-06: M3 host verticals; programme long goal.
- 2026-08-06: Phases A–E residual; skeptic rejected over-claimed C02 host-fold + missing CABOL fixtures.
- 2026-08-06: Fix — residual PLt/PLte, C03 schema fixture, Class A family 7-contract harness + phase-c-cabol.log.
