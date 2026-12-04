verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
round: 2 (narrow stale-object follow-up)
author: controller (claude-opus-5-5)
scope: git diff a9ccdd702..e260b99ca

Findings:

F4 [P2] — The new descriptor-close path escapes best-effort OSError handling.
At `scripts/cost/loop.py:1252-1254`, `os.close(fd)` runs in the `finally`
clause, outside the protection of the preceding `except OSError`. If one
close raises, the exception escapes and the loop never attempts the remaining
closes. It also replaces a pending False return after a caught removal error.
This violates the explicitly retained behavior that cleanup OSErrors leave
the build to proceed.

`r2_close_probe.py` opens real disposable directory trees and injects one
`InterruptedError(errno.EINTR)` after actually closing the helper's first
released descriptor. Both successful removal and a caught rmtree
PermissionError then escape with InterruptedError; only one of five helper
closes is attempted, and four descriptors remain open. The probe releases
those remaining descriptors itself. An additional authentic `build_slot`
probe confirms that the exception escapes the caller and no build command
starts. These are injected error cases, not observed host close failures.

Required correction: handle OSError for each descriptor release, continue
attempting to release the remaining owned descriptors, and preserve the
helper's best-effort return behavior. Add a focused regression covering a
close failure after a caught cleanup error and confirming the remaining
closes are attempted. Do not blindly retry the same failed close.

F1 — Resolved. A symlinked slot is refused and its target survives. The
slot lstat plus O_NOFOLLOW open also refuses a slot replaced by a symlink
between those operations.

F2 — Resolved for removal anchoring. The slot and four intermediate components
are opened with O_DIRECTORY | O_NOFOLLOW, each relative to its pinned parent.
The final nofollow stat and symlink-resistant rmtree use the pinned parent
fd and a single component name. Replacing each opened ancestor, including
the slot itself, cannot redirect removal. The round-1 surviving-worker-child
race now preserves the external objects and removes the original pinned
objects. A final-component symlink substituted after stat is refused too.
The remaining issue above concerns error handling, not deletion redirection.

F3 — Resolved. All 14 BuildSlotTest tests pass unmodified. In-memory mutation
runs, each against those same 14 tests, produce:

- Drop the pre-attempt removal call: 1 assertion failure.
- Remove O_NOFOLLOW from the directory-open flags: 8 assertion failures,
  covering all four intermediate components with inside/outside targets.
- Make traversal link-following (remove O_NOFOLLOW, change lstat to stat,
  and use follow_symlinks=True): 9 assertion failures, including the slot.

Every mutation run has zero setup/test errors. Final-component symlinks
remain protected independently by the real rmtree implementation.

What I checked:

- HEAD was exactly `e260b99ca3cf533da192df9b47525b29ae54c45c` on
  `family/cost-loop-stale-pascard`, with a clean starting worktree. Read the
  complete requested one-commit diff, including the preserved round-1 dossier,
  applicable instructions, changed helper/tests and surrounding build,
  allowance and snapshot code. No additional scoped CONTEXT.md was found.
  No earlier implementation or broader compiler behavior was requalified.
- Ran exactly
  `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py`:
  **146 tests passed**, 59.570 seconds, exit 0; `r2-unittest.log`.
- Reran the unchanged round-1 `stale_probes.py`. Its static boundary cases
  pass with the new code. It then stops with TypeError because its old
  `partial(path)` hook cannot accept the new `dir_fd` argument. This is a
  reviewer-probe interface mismatch, not evidence of a product failure;
  see `r2-legacy-probes.log`. The original probe and round-1 evidence remain
  unchanged.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 -B "$PROBES/r2_stale_probes.py"`:
  exit 0. Reused the round-1 static and integration probes directly; adapted
  the worker-race rmtree hook only to accept and forward dir_fd. The real
  worker exits 0, its surviving bounded child performs the same _build swap,
  and the real rmtree leaves the external target intact. New probes cover
  swaps after opening each of the five ancestor descriptors, the slot race
  before open, final-link substitution, and the mutations above. Temporary
  filesystem targets are confined to the probe directory.
- Unsupported-platform simulations remove each of the six required
  capabilities individually: rmtree symlink protection, O_NOFOLLOW,
  O_DIRECTORY, open dir_fd, stat dir_fd, and stat follow_symlinks support.
  All return False before any lstat and preserve the objects sentinel.
  The host is Python 3.12.10 with native anchored removal supported; these
  simulations do not establish execution on other operating systems.
- Normal removal preserves sibling executable objects, library objects,
  and the target of a nested symlink. The slot and all five fixed components
  refuse regular files; all ten inside/outside component links and the
  symlinked slot preserve their targets. Absence returns False. Injected
  lstat, slot/component open, final stat, rmtree permission, partial-removal
  and disappearance errors return False and release all opened descriptors
  when close itself succeeds.
- The sole pre-attempt call and allowance/snapshot implementations are
  unchanged in the diff. Authentic build_slot integration with mocked build
  commands still records `remove, snapshot, build, snapshot, build` once per
  two-attempt build. Charging cleanup three seconds from ten leaves seven
  for each otherwise untimed attempt; charging ten prevents any attempt.
  Cleanup alone leaves the real Git snapshot unchanged; a tracked source
  mutation still refuses retry. These are injected clocks, not performance
  measurements.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 -B "$PROBES/r2_close_probe.py"`:
  exit 0, recording the unresolved close-error behavior described in F4;
  `r2-close.log` and `r2-close-results.json`. Exit 0 means the probe confirmed
  its recorded observations, not that the error-handling requirement passed.
- `git diff --check a9ccdd702..e260b99ca` passed. Only this new dossier and
  probe files were written. No product/test source changes, dune, lake,
  compiler builds, commits, pushes or publication were performed.

`PROBES` is
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-stale-probes/`.
Additional evidence: `r2-probes.log`, `r2-results.json`,
`r2-mutation-{baseline,drop_removal_call,drop_component_nofollow,follow_symlinks}.log`,
and `r2-mutant-{drop_removal_call,drop_component_nofollow,follow_symlinks}.py.txt`.
