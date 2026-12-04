# Cardano Language Family

Living programme materials for a multi-frontend Cardano compiler platform
hosted in the CABOL monorepo: **CABOL**, **PasCard**, **AdaBasic**,
**CardaLog**, and **Karda** sharing a CPS→UPLC substrate.

## Authoritative execution plan

- **[`PROGRAMME-PLAN.md`](./PROGRAMME-PLAN.md)** — multi-model consensus
  plan (v5.1 FINAL: Opus + Qwen3.8-Max + Codex). Start here for
  implementation sequencing (M0–M6), ADRs, and gates.
- **[`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)** —
  **full** completion of PasCard + AdaBasic + CardaLog + Karda (all dossier
  WPs; closes MVP NR-*); four concurrent middle-managers × GLM via
  `glm-lane` skill. Living matrix:
  [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md).
- [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md) — dossier
  **MVP** only (already largely landed).
- [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md) — M0–M6 programme residual.

## Design dossier

The original engineering dossier (design package for senior review and
parallel implementation) is preserved under [`dossier/`](./dossier/):

| Path | Role |
|------|------|
| [`dossier/00-README.md`](./dossier/00-README.md) | Package purpose, reading order, success criteria |
| [`dossier/01`–`03`](./dossier/) | Context, family overview, CABOL baseline |
| [`dossier/04`–`05`](./dossier/) | Shared architecture + Cardano semantics/ABI |
| [`dossier/06`–`10`](./dossier/) | Per-language plans (CABOL role + four new FEs) |
| [`dossier/11`–`15`](./dossier/) | Corpus, parallel impl, testing, tooling, security |
| [`dossier/16`–`18`](./dossier/) | Review guide, ADR register, glossary |
| [`dossier/references/`](./dossier/references/) | CABOL substrate handoff snapshot |

**Senior reviewer fast path** (from dossier README):
`01` → `02` → `03` → `04` → `12` → `16` → `17`.

## Multi-model review

- **[`REVIEW-LOG.md`](./REVIEW-LOG.md)** — compact consensus log (not full
  model transcripts).

## Related repo docs

- [`../SUBSTRATE_OVERVIEW.md`](../SUBSTRATE_OVERVIEW.md) — current CABOL
  compiler infrastructure / second-frontend substrate
- [`../ARCHITECTURE.md`](../ARCHITECTURE.md) — Cardano compile pipeline

## Status

| Item | Status |
|------|--------|
| Dossier | Imported for reference |
| Programme plan | FINAL multi-model consensus ([`PROGRAMME-PLAN.md`](./PROGRAMME-PLAN.md)) |
| M0 baseline | **Done** (known fails inventoried) — [`m0/M0-EXIT.md`](./m0/M0-EXIT.md) |
| M1 backend | **Merged** (minimum bar); BE-009-CONF still partial — [`m1/`](./m1/) |
| M2 kernel | **M2a largely merged**; M2b / KERN-010 open — [`m2/`](./m2/) |
| M3 FE verticals | **Host verticals landed** (GLM worktrees); **true M3 semantic exit** (BE-009 observational + portfolio gate) still open — [`m3/`](./m3/) |
| M4–M6 | **Open** |

Dossier text is design intent; where it and `PROGRAMME-PLAN.md` differ,
**the programme plan wins** (post-review refinements).

## Operating goals (durable)

| Goal file | Scope | When to use |
|-----------|--------|-------------|
| **[`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)** | **Real languages (dossier MVP + SC fixtures)** | **Most ambitious — use when user wants languages done** |
| [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md) | Programme residual M0→M6 checklist | Broad programme; easier to over-claim FE done |
| [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md) | Living WP matrix | Always update under ambitious goal |
| [`m3/GOAL-FULL-M3-FE.md`](./m3/GOAL-FULL-M3-FE.md) | Nested M3 FE vertical only | Phase slice only |
| [`m3/GOAL-DRIVE-FOUR-FE.md`](./m3/GOAL-DRIVE-FOUR-FE.md) | Early spikes | Historical only |

**Five-pane tmux:** Grok controller + four FE GLM worktrees.  
See [`m3/TMUX-CONTROLLER-LAYOUT.md`](./m3/TMUX-CONTROLLER-LAYOUT.md).  
Do **not** open the full layout until wire-kernel + PasCard smoke (documented there).

