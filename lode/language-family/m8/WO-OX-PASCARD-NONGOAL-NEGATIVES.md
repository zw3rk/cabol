# WORK ORDER — PasCard / pin general-purpose non-goal negatives

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-nongoal-negatives-r1`
**Branch:** `family/pascard-nongoal-negatives-r1`
**ACL (write only):** `src/pascard`, `test/pascard`
**Test target:** `make test-pascard`
**Base tip:** `f1153f91`

## Goal

Turn PasCard's documented general-purpose Pascal exclusions into tested public
boundaries. The shipped located Wirth route must reject pointers, file types,
objects, exceptions, and unrestricted source recursion deliberately rather
than by a crash, fallback, or accidental later failure.

## Acceptance (must all hold)

1. Begin from a clean green baseline after
   `WO-OX-PASCARD-MENHIR-CONFLICT.md`. Add one fresh source fixture for each
   named exclusion: pointer type, `file of` type, object/class type, exception
   or `raise`, and a directly recursive function/procedure.
2. Send every fixture through the shipped `pascard check` CLI and the same
   located Wirth parser/compiler library route used by accepted Wirth source.
3. Each case fails with one exact stable `PASC-*` code and an exact useful
   filename/line/column at the prohibited construct. No UPLC, map, Flat, CBOR,
   or partial output may remain.
4. Add an adjacent accepted Wirth fixture for each lexical neighborhood so
   the tests prove the valid surface was not broadly rejected.
5. Do not implement any excluded construct. Do not rely on an unrelated
   missing-semicolon or unknown-identifier error when a construct was
   recognized far enough to issue a dedicated boundary diagnostic.
6. Tests invoke shipped entry points and use a fresh filesystem fixture per
   mutation. `timeout 1200 make test-pascard` is green. Commit when green.

## Non-goals

- PasCard subranges, which are required separately
- Full ISO Pascal, runtime I/O, or new execution semantics
- Default-v2 migration
- Shared parser/backend/substrate changes
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the initial red and final green commands, commit hash, changed paths,
and the exact code/location table for all positive and negative cases.
