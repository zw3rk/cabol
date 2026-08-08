# CABOL language family — full expose package

**Date:** 2026-08-08  
**Purpose:** Hand this archive to Gemini / ChatGPT (or any reviewer) for an
**in-depth language-family review**. It contains living documentation plus
**source sample contracts** for CABOL and the four frontends.

## What this family is

| Language | Spirit | Sources in package |
|----------|--------|--------------------|
| **CABOL** | COBOL-inspired host → UPLC (Cardano Plutus V3) | `08-cabol-seeds/` |
| **PasCard** | Pascal / Wirth-ish FE | `04-pascard/` |
| **AdaBasic** | QBasic / BASIC FE | `05-adabasic/` |
| **CardaLog** | Finite Horn / Datalog FE | `06-cardalog/` |
| **Karda** | K/APL vector FE (not SQL product) | `07-karda/` |

Shared kernel/backend compiles residual SC (signers, validity, valuePaidTo,
vault claim composite) to UPLC. **Not claimed:** full ISO Pascal, unbounded
Prolog, on-chain SQL JOIN, AdaBasic LINQ, CardaSQL (deferred).

## Suggested review order

1. This file + `01-expose/EXPOSE.md` (narrative)
2. `01-expose/DEFECTS.md` (where it still hurts)
3. `03-portfolio/PORTFOLIO.md` + `03-portfolio/contracts/**` (side-by-side policies)
4. Per-language trees `04–07` + CABOL seeds `08`
5. `02-status-plans/` (Wave 8–10 status, readiness)
6. `09-architecture/` + `10-residual-api/` (how residual SC is supposed to work)

## Comparison oracle (important)

Cross-language comparison is **behaviour over pinned ScriptContext Data**
(accept / reject observational BE-009), **not** identical source shape and
**not** byte-identical UPLC to Aiken.

## Anti-claims (do not re-assert)

- Residual SC stamps are honest: Host-fold ≠ Fixture-residual ≠ Residual-SC
- Multi-leg vault claim is **one residual UPLC** (Wave 9) for product paths
- Portfolio N/A contracts (multisig count, mint, HTLC hash, full hello message)
  are **documented defects**, not silent gaps
- LINQ and CardaSQL are **design/deferred only** — not product

## Package layout

```
00-README/          # start here
01-expose/          # EXPOSE + DEFECTS + portfolio index
02-status-plans/    # WAVE8–10 status, goals, readiness
03-portfolio/       # FC00–FC07 multi-lang contract body
04-pascard/         # examples + residual SC surface samples
05-adabasic/
06-cardalog/
07-karda/
08-cabol-seeds/     # Aiken/OpShin/Scalus/… CABOL ports (sources)
09-architecture/    # family architecture snippets
10-residual-api/    # residual SC wrapper API notes
```

## File types

Included: `.md`, `.pascard`, `.abas`, `.clog`, `.karda`, `.cabol` (sources).  
Excluded: `.uplc`, `.uplc.map`, build artefacts, SCRATCH logs, binaries.

## Repo provenance

Built from CABOL monorepo branch tip around Wave 10 close
(`feat(wave10): family multi-language contract portfolio + expose`).
