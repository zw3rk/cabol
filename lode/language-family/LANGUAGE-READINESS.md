# Language readiness matrix (living)

**Updated:** 2026-08-06  
**Goal:** [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)

Legend: `open` | `partial` | `done` | `narrowed` | `blocked`

## Substrate

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| S-SC ScriptContext fixture Data → host views | **open** | Unit dummy only in `evaluate_validator` | Real Data decode / materialize path |
| S-BE009 residual growth | **partial** | C00, Force/Delay, equalsInteger, ifThenElse, PLte paths | Public suite; full builtins |
| S-036 C01 agreement PasCard↔CABOL | **open** | — | Shared vectors + SC fixtures |
| S-032 Class A family set | **partial** | 7 thematic stand-ins Class A | Dedicated C01–C06 family ports |
| S-COST product labeling | **partial** | m5 uncosted docs | Pinned cost envelopes |

## PasCard (product) — dossier PASC-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| PASC-0 syntax/grammar | **partial** | Line surface only, not Menhir full grammar | Full surface + error corpus |
| PASC-1 types/schemas | **partial** | Host types via kernel; no full records/variants surface | Surface + locks |
| PASC-2 PasCore scalar control | **partial** | Host AST If/Seq/Require/Let | Full PasCore + interpreter |
| PASC-3 C01+C06 + SC eval | **partial** | Host vesting/mint + BE-009 on Unit dummy | SC fixtures |
| PASC-4 bounded collections | **open** | — | |
| PASC-5 purposes/artifacts | **partial** | Purpose metadata; no full 6-purpose surface | |
| PASC-6 audit preview | **open** | — | |

## AdaBasic (prototype) — ABAS-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| ABAS-0 surface grammar | **partial** | Host IR only | Parser/formatter |
| ABAS-1 typing/explain | **partial** | Basic_types + explain host | Full typing |
| ABAS-2 vesting UPLC+eval | **partial** | C01-shaped host compile | SC + surface |
| ABAS-3+ | **open** | — | |

## CardaLog (prototype) — CLOG-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| CLOG-0 finite interpreter | **partial** | facts + RelCore host | Full explain tree |
| CLOG-1 modes/det | **partial** | mode checks in RelCore | Full diagnostics |
| CLOG-2 RelCore CPS MVP | **partial** | policy compile host decision | Extensional context relations |
| CLOG-3+ | **open** | — | |

## Karda (prototype) — KARD-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| KARD-0 types/ops host | **partial** | table + array_core | Formatter/surface |
| KARD-1 Value/keyed | **partial** | Kernel.Value integration | |
| KARD-2 ArrayCore CPS MVP | **partial** | host decision → accept/reject | Real CPS bulk lower + costs |
| KARD-3+ / library exit | **open** | S5 note only | Cost measurement |

## CABOL family

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| Dedicated C01–C06 fixtures | **open** | Thematic stand-ins only | Write real family ports |
| Class A on dedicated set | **open** | Stand-in Class A green | |
| C01 vs PasCard agreement | **open** | — | |

## Session log

- 2026-08-06: Matrix initialized — ambitious goal authored; almost all WPs open/partial.
