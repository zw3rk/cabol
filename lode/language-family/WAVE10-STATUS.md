# Wave 10 — living status (family contract corpus + language expose)

**Goal:** [`GOAL-WAVE10-FAMILY-CORPUS.md`](./GOAL-WAVE10-FAMILY-CORPUS.md)  
**Plan:** [`WAVE10-PLAN.md`](./WAVE10-PLAN.md)  
**Prompt:** [`GOAL-PROMPT-WAVE10.md`](./GOAL-PROMPT-WAVE10.md)  
**Baseline closed:** Wave 9 ([`WAVE9-STATUS.md`](./WAVE9-STATUS.md))  
**Updated:** 2026-08-08 (plan open; no impl)

Legend: `open` | `partial` | `done` | `wontfix`

## Gating IDs

| ID | Title | Status | Evidence |
|----|-------|--------|----------|
| W10-001 | Portfolio skeleton | **open** | — |
| W10-002 | Vectors + harness | **open** | — |
| W10-003 | CABOL reference freeze | **open** | — |
| W10-004 | FE ports T0+T1 | **open** | — |
| W10-005 | FE ports T2 | **open** | — |
| W10-006 | Stretch T3 | **open** | — |
| W10-007 | Observational matrix | **open** | — |
| W10-008 | Language EXPOSE | **open** | — |
| W10-009 | Defect matrix | **open** | — |
| W10-010 | Site + docs | **open** | — |
| W10-011 | Suites green | **open** | — |

## Portfolio snapshot (FC00–FC07)

| ID | Policy | Seed | Ports |
|----|--------|------|-------|
| FC00 | Always accept | teaching / always_accept | open |
| FC01 | Vesting | `examples/aiken/vesting.cabol` | open |
| FC02 | Hello owner | `examples/aiken/hello_world.cabol` | open |
| FC03 | Multisig | `examples/aiken/multisig.cabol` | open |
| FC04 | NFT mint | `examples/aiken/nft_minting.cabol` | open |
| FC05 | Vault claim/cancel | W9 residual vault | open (W9 demos exist) |
| FC06 | HTLC | scalus/complex HTLC | open |
| FC07 | Gift | `examples/opshin/gift.cabol` | open |

## Deferred (not this wave)

| Item | Doc |
|------|------|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` |
| CardaSQL package | `BACKLOG-CARDASQL.md` |

## Process note

Not started. Corpus-first (W10-001) before FE fan-out. Discovering defects is success.

## Goal complete?

| Check | State |
|-------|-------|
| W10-001…011 done or wontfix | **no** |
| EXPOSE + DEFECTS | **no** |
| Suites + honesty | **n/a** |
| No LINQ / CardaSQL product | **yes** (still deferred) |

## Session log

- 2026-08-08: Ambitious plan + goal + status created; multi-language contract body + expose + defect matrix.
