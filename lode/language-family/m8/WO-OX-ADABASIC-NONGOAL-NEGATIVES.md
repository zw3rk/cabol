# WORK ORDER — AdaBasic / pin retro-control non-goal negatives

**Lane:** `adabasic`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic-nongoal-negatives-r1`
**Branch:** `family/adabasic-nongoal-negatives-r1`
**ACL (write only):** `src/adabasic`, `test/adabasic`
**Test target:** `make test-adabasic`
**Base tip:** `f1153f91`

## Goal

Turn AdaBasic's documented structured-language exclusions into tested public
boundaries. The shipped source routes must reject numbered-line control flow,
`GOTO`, `ON ERROR RESUME NEXT`, implicit Variant declarations, runtime input/
output, and unbounded loop forms deliberately and with located diagnostics.

## Acceptance (must all hold)

1. Add separate fresh source fixtures for a numbered statement/target,
   `GOTO`, `ON ERROR RESUME NEXT`, implicit Variant use, `INPUT` or runtime
   `PRINT`, and an unbounded `DO`/`LOOP` form.
2. Exercise the ordinary public `adabasic check` CLI plus the matching shipped
   parser/check/compiler library route. Cover the current default surface and
   the canonical route wherever both can lex the construct.
3. Each prohibited case fails with one exact stable `ABAS-*` code and exact
   useful filename/line/column. No UPLC, map, Flat, CBOR, or partial output may
   remain.
4. Add an adjacent valid structured fixture for each lexical neighborhood so
   valid labels, integer literals, `IF`/`FOR`, explicit nominal types, and
   allowed display-free policy statements remain accepted.
5. Do not implement the excluded constructs, silently ignore a line number,
   or fall through to a host-only path. Do not merge multiple mutations into
   one fixture or generic assertion ledger.
6. Tests call shipped entry points. `timeout 1200 make test-adabasic` is green.
   Commit when green.

## Non-goals

- VB-style bounded query work (OX-F06)
- Canonical-default or mandatory-`END IF` migration
- Shared parser/backend/substrate changes
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the initial red and final green commands, commit hash, changed paths,
and the exact code/location table for all positive and negative cases.
