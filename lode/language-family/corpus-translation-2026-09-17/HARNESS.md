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
| Karda | `.karda` | `dune exec karda -- check <file>` |
| CardaLog | `.clog` | `dune exec cardalog -- check <file>` |

The executable names are the short dune public names; the dotted names
(`cabol.pascard`, `cabol.karda`, …) are libraries, not CLIs. `dune exec
<name>.exe` (plan §5 provisional form) does not resolve; use the short form
above.

`parse` is a subcommand of cabol, pascard, and adabasic only. Karda and
CardaLog expose `check` as their syntax route; `dune exec karda -- parse …`
exits 1 with `unknown command "parse"` — a usage error, not a located
diagnostic. (Correction record: Qwen review round 1, stage0-exit dossier
finding F-2, 2026-09-22; the first version of this table recorded `parse`
for all five CLIs.)

Each CLI exits nonzero on syntax errors with a located diagnostic on stderr;
the exact form varies — cabol/pascard/adabasic point at `line:col`, karda
emits a `line 1, column 1-line 1, column 1` range without a file path, and
cardalog prefixes the path with a `:1:33-1:33` range. A scripted gate should
match per-language, not one `file:line:col` regex.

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

## Baseline route evidence (2026-09-22, base commit)

All five routes reject the locked FC01 fixtures at the base commit, each with
a located diagnostic (reproduced again during Qwen review round 1):

- cabol `parse` — exit 1, `10:36 Error: Unknown keyword '0'` (rejects the
  locked tagged `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` LINKAGE boundary)
- pascard `parse` — exit 1, `2:5 [PASC-E2001]` syntax error near unexpected token
- adabasic `parse` — exit 1, `2:1 [ABAS-E2101] TARGET requires a dotted target name`
- karda `check` — exit 1, `karda syntax line 1, column 1: unexpected character`
- cardalog `check` — exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['`

An earlier version of this section claimed `parse` exits with located
diagnostics for all five CLIs; for karda and cardalog that exit 1 was the
`unknown command` usage error, not a syntax diagnostic (Qwen review round 1,
finding F-2).
