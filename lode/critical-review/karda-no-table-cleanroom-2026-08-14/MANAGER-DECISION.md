# Karda public TABLE removal clean-room lane — manager decision

Date: 2026-08-14

Verdict: **BLOCKED at GLM dispatch; no implementation candidate**

## Repository boundary

- Controller base: `fc27105c6a142557c0a1df69cfb6c391da856ca1`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814`
- Branch: `family/karda-no-table-20260814`
- Final tip: `fc27105c6a142557c0a1df69cfb6c391da856ca1`
- Tracked source changes: none
- Commits: none
- Push/deploy: none

The rejected dirty `/Users/angerman/Projects/zw3rk/cabol-karda` worktree was
not used, copied, cherry-picked, modified, reset, stashed, or cleaned.

## Baseline

The new Git worktree lacked the repository's intentionally ignored local
`dune-project` marker. The first `timeout 1200 nix develop -c make test-karda`
therefore exited 2 before reaching Karda because Dune could not find a project.
The exact ignored marker was copied byte-for-byte from the controller as local
environment setup. The diagnosed rerun then passed:

- `timeout 1200 nix develop -c make test-karda` — exit 0.
- `timeout 600 nix develop -c make examples-karda` — exit 0.

The source baseline was clean and green before dispatch.

## Work orders

The first complete order froze the exact `KARD-E1900` diagnostic, lexical
comment/string boundary, structured path/span, fail-closed canonical routing,
compatibility-only directives, no-output sentinels, installed API negatives,
six-fixture migration, and bounded full gates:

`.glm-wo/WO-KARDA-NO-TABLE-CLEANROOM-2026-08-14.md`

After the first actual model turn failed without a response, a materially
shorter order selected a lower-blast-radius architecture: preserve the old
table implementation as a private legacy module, replace public `Surface` with
a narrow table-free boundary, and use explicit internal-only seams for any
retained private implementation tests:

`.glm-wo/WO-KARDA-NO-TABLE-ATTEMPT2-2026-08-14.md`

## Dispatcher outcomes

The repository `glm-lane` dispatcher was used with headless ZCode/GLM in yolo
mode. No other implementer ran in this cwd.

1. The asynchronous adapter launch exited immediately with an empty log, no
   tracked edit, and no commit. It did not produce a model response.
2. Actual synchronous attempt 1 ran for about seven minutes, then exited 1:
   `Error: Turn execution failed (traceId: 676c1091-2a27-4980-b450-22e814678dd0)`.
   It made no tracked edit and no commit.
3. Actual synchronous attempt 2 used the shorter, materially different work
   order and exited 1 quickly:
   `Error: Turn execution failed (traceId: f29d7280-6b64-4d0b-a5d3-438e53aa9db3)`.
   It made no tracked edit and no commit.

Both permitted material GLM attempts failed at turn execution before TDD or
frontend implementation began. There is no diff to review, repair, test, or
commit. Middle-manager frontend implementation is prohibited, and no third
dispatch is allowed.

## Exact first blocker and residual

The first blocker is the GLM/ZCode turn-execution service path, not Karda code,
tests, architecture, or authorization. The approved TABLE-removal work remains
entirely unimplemented. In particular, no `KARD-E1900` public boundary, private
legacy split, installed API removal, fixture migration, or red/green test was
created.

Resume only with a new controller-authorized GLM attempt or a different
approved frontend implementer route. Do not treat this lane as a semantic or
architecture failure.
