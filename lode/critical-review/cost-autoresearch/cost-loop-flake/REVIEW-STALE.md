verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
round: 1 (stale PasCard objects follow-up)
author: controller (claude-opus-5-5)
scope: git diff 372b348ca..a9ccdd702 (one commit)

Findings:

F1 [P2] — The slot itself can be a symlink, contrary to the required boundary.
At `scripts/cost/loop.py:1218-1222`, the first `lstat()` is on `slot/_build`,
not on `slot`. If `slot` is a symlink to another directory with the expected
objects path, every checked component is a real directory. At line 1230,
both sides resolve through that same slot symlink, so containment passes.
The helper returns True and removes the target's objects. The static probe
reproduces this with two sibling directories under the probe directory.
The existing registration/binding helpers canonicalize slot paths and do not
establish a no-symlink precondition for this helper. The helper's promise of
"no symbolic link on any component" is therefore not met.

F2 [P2] — A checked ancestor can change before path-based removal.
`scripts/cost/loop.py:1230-1232` resolves the path, then passes the original
multi-component path to `shutil.rmtree`. Swapping an intermediate directory
for a symlink after validation redirects the removal outside the slot.
Python 3.12.10 on this host reports `shutil.rmtree.avoids_symlink_attacks=True`;
that protects the final directory and recursive traversal, but does not pin
the intermediate components of the initial path supplied here.

This is not premised on the worker parent still running. I read the actual
isolation path: `run_worker` calls `run_process_group` / `_run_captured`;
`_run_captured` uses `start_new_session=True` and kills the process group on
timeout, but its normal-success path returns after `communicate()` without
terminating descendants. A child with its standard streams redirected can
survive a successfully exited worker parent.

The deterministic probe uses authentic `run_worker` to start such a bounded
child. After the worker returns exit 0, the child remains alive. A hook at
the entry to the real `rmtree` models a scheduler pause after all helper
checks: the child renames `_build` to `_build.saved` and substitutes an
external `_build` symlink. The real removal then deletes the external
`.pascard_main.eobjs`, returns True, and leaves the original objects in
`_build.saved` intact. All targets are disposable fixtures under the authorized
probe directory. This is a reviewer-created race reproducer, not an observed
production incident. Worker exit alone does not make this sequence safe.

F3 [P2] — The symlink tests do not discriminate the required protection.
At `scripts/test/cost/test_loop.py:658-678`, both tested symlinks point outside
the slot. The independent containment check refuses these even if every
component check is removed. All 13 `BuildSlotTest` tests pass with either
of these in-memory mutations:

- Remove the component-validation loop, retaining the fixed path,
  containment check, and `rmtree` error handling.
- Replace the helper's `lstat()` with link-following `stat()`.

Both mutants have zero test errors or assertion failures. By contrast,
dropping only the removal call from `build_slot` fails the new pre-build
removal test at line 655 (`[True] != [False]`), with zero setup errors.
Thus the removal-call regression is covered; the symlink-check regression
required by this review is not.

Exact changes required:

1. Refuse a symlinked slot itself before traversing it. Do not resolve the
   slot first and thereby erase the evidence that it was a symlink.
2. Replace the check-then-remove-by-full-path sequence with deletion anchored
   to opened directory descriptors: open the real slot and descend each
   fixed component without following links, then remove the final directory
   relative to its pinned parent descriptor. Preserve the refusal of final
   symlinks and non-directories. If the platform cannot provide the needed
   operations safely, skip this best-effort cleanup instead of falling back
   to the current vulnerable sequence. Preserve OSError handling, the single
   pre-attempt call site, and the existing allowance/snapshot behavior.
3. Add regressions for the symlinked slot, links to destinations inside the
   slot at each intermediate component, and a controlled intermediate swap
   between validation and removal. Assert that the external target survives.
   Keep the existing removal-call test and ensure the new tests fail when
   component symlink protection is removed or made link-following. Retain
   absent/file/error behavior and unchanged-tree retry tests.

What I checked:

- HEAD was exactly `a9ccdd70246169f519099591e2cfcc4a5553e2e8`, on
  `family/cost-loop-stale-pascard`, with a clean starting worktree. The requested
  range contains one commit and changes only `scripts/cost/loop.py` and
  `scripts/test/cost/test_loop.py`. Read the exact diff, both earlier dossiers
  (`REVIEW.md`, `REVIEW-R2.md`), applicable agent instructions, the helper,
  surrounding retry/budget/snapshot code, worker isolation, slot identity
  checks, and affected tests. No additional scoped CONTEXT.md was found.
- The source supports the stated dependency mechanism: `src/pascard/dune:63`
  declares private modules, including `product_compile` at line 84. The
  `pascard_main` executable has the raw
  `-I src/pascard/.cabol_pascard.objs/byte` at line 136 and no explicit private
  CMI dependency. `src/pascard/pascard_main.ml:119-127` explicitly documents
  that include and calls `Cabol_pascard.Product_compile.parse_source`;
  lines 205 and 533 also call its `refusal_diagnostic`. This supports an
  untracked private-CMI dependency causing missing/stale executable objects.
  The revised `TRANSIENT_BUILD_FLAKES` comment and `build_slot` docstring
  correctly describe the intended cleanup plus possible retry; the docstring
  does not guarantee retry success. I did not independently reproduce the
  historical failures, two failed staging builds, or successful real rebuilds:
  no compiler/build was permitted. Those historical claims remain author
  observations, rather than new reviewer runtime evidence.
- For a stable real slot, all ten symlink cases below the slot (five
  components, each pointing inside/outside) refuse deletion and preserve
  their targets. A regular file at the slot or any of those five components
  is preserved. An absent target returns False. A normal real directory is
  removed; sibling executable objects, `.cabol_pascard.objs`, and the target
  of a symlink nested inside the removed directory all survive. The Dune
  stanza specifies `(modules pascard_main)`, so the normal cleanup is confined
  to regenerable objects of that executable module; no source or library CMI
  is removed. Real build-result equivalence was not executed under this
  review's no-build rule.
- Injected `lstat`, resolution, permission, partial-removal, and disappearance
  errors return False without escaping the helper. Partial removal can leave
  fewer generated objects; sibling/library fixtures remain intact. These
  probes use the actual helper and real disposable filesystem trees.
- Through authentic `build_slot` with real temporary Git snapshots and mocked
  build commands, cleanup occurs once, before the first snapshot and attempt:
  `remove, snapshot, build, snapshot, build`. Charging cleanup three seconds
  from a ten-second allowance gives the first attempt seven seconds; charging
  ten seconds prevents any attempt. These are injected clock measurements,
  not deletion performance measurements. A tracked source mutation still
  refuses retry after one attempt; removing objects alone leaves the snapshot
  unchanged and allows the known-flake retry.
- `git check-ignore -v
  _build/default/src/pascard/.pascard_main.eobjs/native/dune__exe__Pascard_main.cmx`
  identifies `.gitignore:2:_build/`; `git ls-files _build` is empty. The retry
  snapshot remains HEAD plus a digest of `git diff HEAD --no-renames`, and
  this commit does not modify that implementation.
- Ran exactly
  `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py`:
  **145 tests passed**, 138.353 seconds, exit 0. Output: `unittest.log`.
- Ran
  `PYTHONDONTWRITEBYTECODE=1 python3 -B "$PROBES/stale_probes.py"`:
  exit 0. The script records the filesystem boundary cases, error probes,
  integration traces, surviving-worker-child race, and four in-memory test
  variants. Each variant ran 13 tests; baseline and both symlink mutants
  passed, while dropping the removal call caused exactly one assertion
  failure. Every variant had zero setup/test errors.
- `git diff --check 372b348ca..a9ccdd702` passed. Only this dossier and probe
  files were written. No product/test source was changed; no dune, lake,
  compiler build, review-branch commit, push, or publication was performed.

`PROBES` is
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-stale-probes/`.
Evidence: `stale_probes.py`, `probes.log`, `results.json`, `unittest.log`,
and `mutation-{baseline,drop_removal_call,drop_component_checks,follow_symlinks_with_stat}.log`.
