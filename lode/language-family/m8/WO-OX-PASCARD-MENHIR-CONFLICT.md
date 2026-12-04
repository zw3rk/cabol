# WORK ORDER — PasCard / remove tracked Menhir output collision

> **Retired as stale at `743d22f8c` (2026-08-29).** The current
> `src/pascard/dune` Menhir rule has no `--explain` flag and writes only
> `parser.ml`/`parser.mli`; Makefile `--force` is a Dune rebuild flag, not a
> Menhir flag. A fresh external build of `src/pascard/pascard_main.exe`
> completed with the expected 16-state/26-shift-reduce warnings and no
> permission error. The full external-build-dir gate instead exposed unrelated
> test root/source-map assumptions. Do not delete `parser.conflicts` under this
> work order: the current test deliberately uses it as a conflict-set pin and
> regenerates a separate temporary report with `menhir --table --explain`.

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-menhir-conflict-r1`
**Branch:** `family/pascard-menhir-conflict-r1`
**ACL (write only):** `src/pascard`, `test/pascard`
**Test target:** `make test-pascard`
**Base tip:** `f1153f91`

## Goal

Restore a clean, forced PasCard build. The tracked
`src/pascard/parser.conflicts` is copied read-only into Dune's build tree,
where Menhir `--explain` tries to replace it and raises
`Sys_error("src/pascard/parser.conflicts: Permission denied")`. Treat the
conflict report as generated build output, not source.

## Acceptance (must all hold)

1. Preserve the existing clean-build failure as red evidence. Do not alter
   permissions in `_build` or make Menhir's write silently optional.
2. Remove the tracked generated-output collision and prevent an equivalent
   `parser.conflicts` artifact from being versioned again under the PasCard
   source path. Keep `parser.mly` and its conflict diagnostics intact.
3. Use a fresh isolated `DUNE_BUILD_DIR` outside the worktree for the green
   test. `timeout 1200 env DUNE_BUILD_DIR=<fresh-dir> make test-pascard` must
   run the forced Menhir action and pass rather than reuse a warm artifact.
4. Verify the ordinary `timeout 1200 make test-pascard` target also passes.
5. Tests and build rules must use shipped Dune/Menhir entry points. Do not
   weaken `--explain`, remove `--force`, hide stderr, or turn the product gate
   into a non-building check.
6. Leave no generated build directory or conflict report in the worktree.
   Commit when green.

## Non-goals

- Resolving or suppressing the grammar's existing reported conflicts
- Grammar, AST, policy, artifact, or default-surface changes
- Changes to shared parser/backend/substrate code
- Marking the full PasCard programme complete
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the exact red and clean green commands/outcomes, commit hash, changed
paths, and final `git status --short` output.
