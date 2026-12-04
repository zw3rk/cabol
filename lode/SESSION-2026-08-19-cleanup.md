# Session 2026-08-19 — branch & worktree cleanup

**Dispatch status:** Historical record only; not dispatchable.

Consolidated the repository from **170 branches / 171 worktrees** to
**12 branches / 5 worktrees**. Trunk (`audit/2026-06-17-findings`, tip
`27b329b6`) untouched apart from this session doc; `dune build` and
`dune test` pass at the final state.

## What was removed and why (verified, not guessed)

- **129 branches**: content verified present in trunk by ancestry or
  patch-id (`git cherry`) plus tree-level blob checks — every "merged"
  verdict re-run twice before deletion.
- **29 branches**: superseded/abandoned iterations (final form landed,
  exact blobs did not). Deleted after the full backup bundle; unique
  blobs remain recoverable from the bundle.
- **166 worktrees** (incl. 4 detached, all contained in trunk): removed
  only after uncommitted diffs/untracked files were harvested.
- 3 orphan directories never registered as worktrees
  (`cabol-mv7a/mv8a-manager-evidence-20260813`,
  `cabol-wave9-b-review.11ZLjS`) — contents harvested, then deleted.

## Safety net (keep these)

- **`/Users/angerman/Projects/zw3rk/cabol-full-backup-20260819.bundle`**
  (354 MB, verified): every deleted branch + all worktree HEADs +
  refs/stash. Anything deleted is recoverable from here.
- **`/Users/angerman/Projects/zw3rk/cleanup-quarantine-20260819/`** (30 MB):
  - `<worktree>.unstaged.patch` / `.staged.patch` + `untracked/` per
    harvested worktree (86 worktrees had real content, incl. the
    midnight-zkir 522-file WIP, PasCard `v1_source` module, AdaBasic
    checker rework, CardaLog `test_cp0a_*` battery, K2 live-eval
    fixture batteries, S-03 capability harness, bank09 prefix-overlay
    scripts, compile-examples driver).
  - `stashes/` — all 15 stashes exported as patches with SHAs.
  - `manifests/` — pre-cleanup worktree/branch/stash/dirty-state lists.
  - `orphans/` — the 3 orphan dirs' non-log files.

## Remaining branches (12)

`audit/2026-06-17-findings` (trunk), `master` (fast-forwarded to trunk
tip; stale 2026-06-19 pointer previously), `family/{adabasic,pascard,karda,cardalog}-dev`
(all reset-forward to trunk tip — prior content fully landed; lane WIP
is in quarantine), `family/karda-p0-ref-20260813` (only branch with
unmerged product code), `feature/midnight-zkir-{support,field-vector-index,integrated-next,direct-handoff-replay}`
(parallel proof-adapter lineage, ~60k lines absent from trunk),
`cabol-comparison-compilation` (2025 six-compiler comparison archive).

Worktrees kept: `cabol` (trunk) + the four lane worktrees;
`cabol-pascard` repointed from `family/pascard-s01-evidence-20260809`
to `family/pascard-dev`, matching the AGENTS.md pane table again.

## Open decisions (deliberately not made unilaterally)

1. `family/karda-p0-ref-20260813`: merge the dependency-directed
   reference evaluation work into trunk, or record a rejection.
2. Midnight-zkir lineage: archive-to-bundle and delete refs, or keep
   (refs are cheap; the 9 GB `cabol-midnight-zkir-current` worktree is
   already gone).
3. `cabol-comparison-compilation`: archive or keep indefinitely.
4. Stash triage (15 remain in-repo, also exported): `stash@{0}`
   (signer-present validation) and `stash@{3}` (W11-B FE surface) are
   re-landing candidates.
5. No remote exists; consider adding one. Trunk is still named
   `audit/2026-06-17-findings`; `master` now tracks its tip and can be
   renamed to `main` if desired.

## Disk

zw3rk cabol footprint: ~140 GB of worktrees → 20 GB total (main repo
+ 4 lanes + bundle + quarantine). `.git` compacted 537 MB → 448 MB.
