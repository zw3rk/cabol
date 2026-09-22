# Corpus idiomatic campaign — verification harness

Authority: `../CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (§5, T-05).
Recorded 2026-09-22 at campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(branch `integration/corpus-idiomatic-translation-20260917`).

## Build

The toolchain loads via direnv/nix flake (`direnv exec . …` from the repo root,
or an already-`direnv allow`ed shell). Builds run serialized per the campaign
scheduling law:

```
dune build -j 1          # builds all five CLIs (exit 0 at base commit)
```

## Public parse routes (single dune project, `(name cabol)`)

| Language | Extension | Invocation |
|---|---|---|
| CABOL | `.cabol` | `dune exec cabol -- parse <file>` |
| PasCard | `.pascard` | `dune exec pascard -- parse <file>` |
| AdaBasic | `.abas` | `dune exec adabasic -- parse <file>` |
| Karda | `.karda` | `dune exec karda -- parse <file>` |
| CardaLog | `.clog` | `dune exec cardalog -- parse <file>` |

The executable names are the short dune public names; the dotted names
(`cabol.pascard`, `cabol.karda`, …) are libraries, not CLIs. `dune exec
<name>.exe` (plan §5 provisional form) does not resolve; use the short form
above.

Each CLI produces a located `file:line:col` diagnostic on stderr and exits
nonzero on syntax errors.

## Surface-baseline caveat (plan §2.2, checklist A6)

At the base commit, **all five routes reject the locked FC01 fixtures**
(`test/family/locked_fc01/family_vesting_claim.<ext>`) with located syntax
errors — the routes still speak the pre-lock surface. Examples observed
2026-09-22:

- cabol `:10:36` — rejects `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (locked
  tagged positional LINKAGE boundary)
- pascard `:2:5` — `[PASC-E2001]` syntax error near unexpected token

Consequence for verification: a mechanical parse gate against today's routes is
necessary but not sufficient. An artifact that uses locked-surface forms and is
rejected by the current route may still be `accepted-pending-route` **only**
when the senior reviewer confirms the form is sanctioned by the locked fixture
and the failure is reproduced and logged (A6). Never weaken an artifact to
satisfy a pre-lock route. Every `accepted-pending-route` row re-verifies at
each wave's integration gate.

## Baseline parse evidence (2026-09-22, base commit)

`dune exec <cli> -- parse test/family/locked_fc01/family_vesting_claim.<ext>`
exited `1` for all of cabol, pascard, adabasic, karda, cardalog, each with a
located diagnostic (stderr captured during Stage 0; full transcripts in the
session log, digests in `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`).
