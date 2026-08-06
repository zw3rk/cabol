# Cardano Language Family

Living programme materials for a multi-frontend Cardano compiler platform
hosted in the CABOL monorepo: **CABOL**, **PasCard**, **AdaBasic**,
**CardaLog**, and **Karda** sharing a CPS→UPLC substrate.

## Authoritative execution plan

- **[`PROGRAMME-PLAN.md`](./PROGRAMME-PLAN.md)** — multi-model consensus
  plan (v5.1 FINAL: Opus + Qwen3.8-Max + Codex). Start here for
  implementation sequencing (M0–M6), ADRs, and gates.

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
| Programme plan | FINAL multi-model consensus |
| M0 baseline | **Done** (with known fails) — see [`m0/M0-EXIT.md`](./m0/M0-EXIT.md) |
| M1 backend extract | **In progress on `family/m1-backend-extract`** — minimum bar met; see [`m1/PROGRESS.md`](./m1/PROGRESS.md) |
| M1 backend extract | **Merged** to `audit/2026-06-17-findings` (`d9b51a21`); see [`m1/`](./m1/)
| M2 kernel | **Merged** into `audit/2026-06-17-findings` (`645a4a62`); wave3 Class A + name-supply mutex; see [`m2/`](./m2/)
| Next work | Wire kernel into backend (purpose typing); PasCard vertical; optional true name-supply threading |

Dossier text is design intent; where it and `PROGRAMME-PLAN.md` differ,
**the programme plan wins** (post-review refinements).

## Operating goal (durable)

**Five-pane tmux:** Grok controller + four zcode/glm-5.2 TUIs (AdaBasic, PasCard, Karda, CardaLog).  
See [`m3/TMUX-CONTROLLER-LAYOUT.md`](./m3/TMUX-CONTROLLER-LAYOUT.md) for gates and progression.  
Do **not** open the full layout until wire-kernel + PasCard smoke (documented there).

