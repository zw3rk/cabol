verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
round: 1
author: controller (claude-opus-5-5)
scope: git diff 6a81f331c fd68a3985 -- scripts/cost/loop.py scripts/test/cost/test_loop.py USAGE.md

Findings

1. **P1 — Saving executes worker-controlled code.**
   `scripts/cost/loop.py:993-995` runs an ordinary commit-to-worktree
   `git diff`. `--no-ext-diff` and `--no-textconv` do not disable clean
   filters or fsmonitor hooks. In a real temporary repository, a new
   `.gitattributes` assigning `filter=probe` to the modified tracked file,
   together with `filter.probe.clean` in repository config, executed the
   probe script during `save_worker_patch`. That script created a file
   inside the slot: saving itself changed the tree. The same clean-filter
   execution occurred with configuration stored in a linked worktree's
   `config.worktree`. A separate `core.fsmonitor` command also executed.
   These calls happen after the refusal checks but before the known
   refusal is finalized. The claim at `scripts/cost/loop.py:986` that this
   uses no index and therefore runs no clean filter is false.
   Evidence: `results.json:clean_filter`,
   `extra-results.json:worktree_clean_filter` and `fsmonitor`.

2. **P1 — The cap neither bounds capture nor covers tracked-only patches.**
   `scripts/cost/loop.py:993-1016` uses `run_bytes`, whose
   `communicate()` at line 677 captures all output before returning.
   The only length check is inside the untracked-file loop. With a
   modified tracked file and no untracked files, the helper successfully
   wrote **20,972,715 bytes**, exceeding the **20,971,520-byte** limit.
   With a new untracked file, it captured **20,972,711 bytes** in memory
   before raising the size error. Both probes used real Git output and
   the production limit. Still larger files have the same unbounded
   capture path. `scripts/test/cost/test_loop.py:2148-2156` checks only a
   small untracked-file case and cannot detect either defect.
   Evidence: `results.json:cap_tracked` and `cap_untracked`.

3. **P2 — Repository/worktree diff configuration can make the saved patch
   inapplicable.** `scripts/cost/loop.py:991-1007` leaves the patch format
   subject to Git configuration. With `diff.noprefix=true`, saving
   succeeds, but `git apply --binary` at the baseline exits **128**:
   `git diff header lacks filename information when removing 1 leading
   pathname component (line 5)`. Reproduced both in repository config
   and in a linked worktree's config. The fresh baseline tree remains
   different from the worker's tree. This violates the documented apply
   command at `USAGE.md:818`.
   Evidence: `results.json:diff_noprefix` and `worktree_diff_noprefix`.

4. **P1 — A symlink at the output directory lets saving change the slot.**
   `scripts/cost/loop.py:1019-1020` follows directory symlinks. The worker
   receives the order path and can derive `<work>/patches`. In a real
   `run_one` probe it linked that directory to `slot/src`. Saving then
   created `slot/src/output-symlink.<uuid>.patch`; the terminal row still
   reported a successful `worker_patch`. The UUID does not protect the
   parent directory. The slot changed after the recorded diff/refusal
   checks, solely because the new save operation wrote through the link.
   Evidence: `output-symlink-result.json`.

5. **P2 — Filesystem failures change the experiment result and stop the
   loop.** `scripts/cost/loop.py:2816` catches only `LoopError`, while
   `mkdir`/`write_bytes` at lines 1019-1020 can raise `OSError`. A real
   non-directory at `<work>/patches` made an otherwise refused experiment
   raise `LoopError("internal error in experiment: ...")`, append an
   `error` decision, and leave `worker_patch=null`. It should retain the
   refusal and record the archive failure in `worker_patch`. The control
   probe raising an ordinary `LoopError` from saving did preserve the
   refusal and record the error, so the failure is specific to the
   incomplete exception handling.
   Evidence: `results.json:output-io-error` and `looperror-control`.

6. **P2 — Deadline expiry during saving loses the patch error and known
   refusal state.** `scripts/cost/loop.py:2813-2817` stores a save timeout,
   then proceeds to deadline-bound Git calls at lines 2819/2828. When the
   total deadline has expired, the surrounding handler returns
   `exhausted_row` at lines 2860-2865 without the attempt state. A real
   repository probe with a controlled delay at the save boundary and
   the actual monotonic deadline produced `worker_patch=null`, empty
   diff/refusal lists, and a generic budget reason instead of the known
   refusal plus archive error. The deadline was respected; the recorded
   error and attempt information were lost. A deterministic injected
   timeout probe produced the same result.
   Evidence: `real-deadline-result.json` and
   `extra-results.json:deadline_after_save_timeout`.

Exact change list required for acceptance

1. Generate the snapshot without executing clean/smudge filters,
   fsmonitor/hooks, external diff drivers, or textconv, and without
   changing the slot or its index. Isolate every new Git operation from
   worker-controlled repository/worktree configuration and attributes
   as needed to enforce that guarantee; disabling just the two diff
   features is insufficient.
2. Enforce the aggregate 20 MiB limit while producing/capturing output,
   before unbounded buffering or writing. Cover tracked-only patches and
   every added-file contribution. Bound diagnostic capture and retain
   process-group cleanup and the existing total deadline on failure.
3. Force a deterministic, applicable binary patch format, including
   usable path prefixes and no color, independent of repository/worktree
   diff settings. Preserve the successfully demonstrated filename,
   binary, symlink, deletion, and mode behavior.
4. Create the archive through a trusted output directory without
   following worker-planted directory/file symlinks. Reject such a
   destination as an archive error without modifying the slot.
5. Convert expected filesystem/output failures into `worker_patch.error`.
   Preserve the existing experiment disposition and continuation behavior.
   Carry the path/error and available attempt state into terminal budget
   rows too; do not extend the total deadline or load an environment to
   finish archive bookkeeping.
6. Add focused regressions for findings 1-6. Keep the existing mutation
   discrimination and add a tracked-only cap case plus a check that the
   cap stops output capture early. Align the claims at `USAGE.md:818` and
   the helper docstring with the verified implementation.

What was checked

- HEAD was `fd68a39854d3b06d574f5aa0faca9903e9a5ea04`; the checkout was
  initially clean. Reviewed exactly the specified three-file diff from
  `6a81f331c` to `fd68a3985`, plus the existing callers/process/deadline
  helpers needed to understand the new code. Git version: **2.49.0**.
- A real repository combined worker-committed edits/new files, staged
  edits/new files, unstaged edits, tracked/new binary files, changed/new
  symlinks, space/newline/leading-dash filenames, a deletion, an executable
  mode change, and an ignored object. The saved patch applied with
  `git apply --binary` at the baseline. Complete filesystem snapshots
  matched, including modes/link text/content and absence of the ignored
  file. After staging only for comparison in the scratch repositories,
  both trees were **d7c2064886beca662efe149cedb6cff8b576c010**.
  The save operation had preserved the original index bytes and slot
  snapshot before those comparison-only staging commands.
- Symlinks to an external **1 GiB sparse file**, `/dev/zero`, and a missing
  external target produced a **1,034-byte** applicable patch in about
  **0.76 seconds**. The targets were not copied; link text and complete
  trees matched. The separate destination-directory symlink case failed
  as described above.
- Harmless marker probes for `diff.external`, an attribute-selected
  external diff command, textconv, and ordinary commit/index/checkout
  hooks did not execute in the corresponding test. The index bytes and
  slot snapshot were unchanged there. This does not negate the proven
  clean-filter/fsmonitor execution.
- The new call is after `diff_paths`/`refused_paths`/`gitlink_paths` and adds
  no `direnv` or other environment-loading call. Normal refused and
  timed-out workers are covered by the committed tests. Failure and
  deadline exceptions to decision/state preservation are listed above.
- Ran exactly:

  ```text
  PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py
  Ran 161 tests in 206.991s
  OK
  ```

- Mutation probes changed source only in the probe process's memory and
  ran the seven committed `WorkerPatchTest` tests. Removing the save call
  caused **3 assertion failures** (kept, refused, worker-timeout rows).
  Removing the untracked-file loop caused **1 assertion failure and
  2 missing-file errors**, specifically from omitted patch contents.
  These are discriminating tests, although they miss the blockers above.
- All persistent probe files, real repositories, scripts, patches, and
  JSON/log evidence are under:

  ```text
  /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-patch-probes/
  ```

  Main probe commands used `PYTHONDONTWRITEBYTECODE=1 python3 -B` with
  `review_probes.py`, `extra_probes.py`, `deadline_probe.py`,
  `output_symlink_probe.py`, and `mutation_probes.py` (arguments
  `remove-save-call` and `remove-untracked-loop`). Evidence includes
  `results.json`, `mixed-tree-oids.json`, `extra-results.json`,
  `real-deadline-result.json`, `output-symlink-result.json`, and the two
  mutation JSON/log pairs. The deadline probes use a controlled delay or
  injected failure; no compiler/evaluator execution is claimed.
- No dune, lake, or compiler build was run. No implementation/test/usage
  file was edited, and no commit was made. This review changes only this
  dossier and the authorized probe files.
