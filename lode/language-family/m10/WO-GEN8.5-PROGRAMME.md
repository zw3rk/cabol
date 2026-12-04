# GEN-8.5 — unify and clean up after GEN-1…GEN-8

**Owner:** controller only. No frontend DIY. No four-lane implementers.

GEN-1…GEN-8 landed on `integration/four-language-completion-20260908`.
The product is one integration branch. The **checkouts** are still the
old per-task worktrees. This slice removes that split. It does not add
language features.

## Facts (2026-09-12)

Integration HEAD at the time of this WO: `fc01e1bdf` (later docs
commits may sit on top). Working tree clean except untracked `_build_*`.

| Item | Count | Notes |
|------|------:|-------|
| Linked git worktrees | 182 | Whole repo, not only this campaign |
| `cabol-<lane>-gen*` task worktrees | 31 | **All** are ancestors of integration HEAD; **all** dirty=0 |
| Missing | 1 | No `cabol-pascard-gen1` / `family/pascard-gen1` leftover |
| Retired shared lanes still checked out | 4 | `cabol-{pascard,adabasic,karda,cardalog}` on `family/*-dev` |
| Untracked controller `_build_*` | 4 | `_build_final`, `_build_iso{,2,3}` (~0.8 GiB) |

Approx disk: ~5–6 GiB in the 31 gen worktrees (several 500–800 MiB from
local dune `_build`). Retired `*-dev` checkouts ~2.7 GiB more
(`cabol-cardalog` ~1.5 GiB).

## Do now (controller)

1. **Remove the 31 merged gen worktrees.** For each
   `…/cabol-<lane>-gen*` path that is an ancestor of HEAD and has a
   clean worktree:

   ```
   git worktree remove /Users/angerman/Projects/zw3rk/cabol-<lane>-<task>
   ```

   If git refuses because of a leftover lock, inspect
   `git -C <path> rev-parse --git-path cabol-fe-writer.lock` first.
   Never `rm -rf` a worktree.

2. **Keep the `family/<lane>-gen*` branches** unless the user later
   asks to delete them. They are cheap, already merged, and name the
   landed commits. After worktree remove they are ordinary local
   branches.

3. **Do not** remove `cabol-{pascard,adabasic,karda,cardalog}` /
   `family/*-dev` in this slice. Those shared lanes are **retired as
   dispatch targets** (`m3` scripts reject them). Removing them is a
   separate, explicit decision.

4. **Do not** prune the other ~150 worktrees (ox-*, postl4, c03, …).
   Out of campaign scope.

5. **Docs only, in the integration tree:**
   - One short campaign snapshot in `LANGUAGE-READINESS.md` (GEN-1…GEN-8
     landed; public `compile FILE`; named matchers remain fallbacks).
   - This file. Do not invent extra markdown.

6. **Leave** untracked `_build_final` / `_build_iso*` unless the user
   asks to delete them. They are local dune dirs, not git history.

7. **Do not** rewrite FE dune stanzas or `--help` here. Help-text
   honesty is GEN-9. Dune layout (Karda gen4/gen8 standalone vs gen5–7
   in the giant `(tests names)` stanza) is FE ACL.

## Never

- Never `git worktree remove` a dirty tree.
- Never remove a worktree whose HEAD is **not** an ancestor of
  integration.
- Never push. Never force-push. No Co-authored-by.

## Done when

- `git worktree list` has **zero** `cabol-<lane>-gen*` paths.
- Integration branch still has all GEN-1…GEN-8 tests and history.
- `LANGUAGE-READINESS.md` mentions the general-lowering campaign in
  one short, dated paragraph.

## Slice 8.5 landed (2026-09-12)

Controller-only. `git worktree remove` of 31 merged `cabol-<lane>-gen*`
checkouts: removed=31 skipped=0 dirty=0. Remaining gen worktrees: none.
Retired `cabol-{pascard,adabasic,karda,cardalog}` / `family/*-dev` kept.
Local `family/<lane>-gen*` branches kept (31). Untracked `_build_*` left
in the integration tree. No FE source change.
