verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 1, 2026-10-17. Reviewer assignment: user, 2026-10-13.
Implementer: muse. Scope: exactly `git diff ecbcbb70b..HEAD`, ending at
`2c7152b376ec2894dc84599438f729805b410d79` on `family/cost-loop`: commits
`1a3ed05c4`, `be2347b2e`, `a088aedf5`, and `2c7152b37`.

The unchanged smoke result is supported, and the existing tests pass. Acceptance
is blocked by reproducible paths that keep incomplete measurements, bypass the
worker refusal, or operate outside the intended slot. Each finding below states
the exact required change.

Evidence directory (`P` below):
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-probes/`.
Final probe results: `P/results.json` and `P/review-probes-verified.log`;
reproducer: `P/review_probes.py`. Its final run exited 0. The probes use real Git
and an isolated direnv approval store where relevant, and injected command/output
fakes for build and judgment paths. Fabricated fee reductions establish controller
behavior only; they are not compiler performance evidence.

**F1 [P1] Failed measurement and guard processes can keep stale output.**
`scripts/cost/loop.py:576`, `:611`, `:955`, `:959`, `:968`, `:972`.
The runners report an output whenever its pathname exists; `evaluate()` ignores
their return codes and timeout flags when that happens. Output files are never
removed before reuse. Probe `stale_outputs_after_timeouts` preloads output files,
makes both subprocesses return 124 with `timeout=True` without writing anything,
and obtains `decision: keep`, guard OK, zero flips. Repeated `judge --key` calls
and distinct keys with the same sanitized stem can reuse these paths.
Required change: use fresh output paths per attempt or remove old outputs before
launch; require successful, non-timeout completion of both commands before judging.
Record failures and discard even when an output file exists. Add a regression
through `evaluate()` for stale files and for failed commands that wrote output.

**F2 [P1] Row validation silently skips incomplete or erroneous coverage.**
`scripts/cost/loop.py:645`, `:653`, `:664`, `:983`.
Only baseline rows with a fee are checked. The changed-row dictionary overwrites
duplicate keys, and missing raw metrics are accepted if a fee string remains.
Starting with the actual 201-row baseline and injected lower scores, probes
`missing_scoreless_row` (200 rows), `error_in_scoreless_row`,
`fee_present_cpu_missing`, and `duplicate_worse_row` (202 rows, a worse duplicate
followed by a lower one) all return keep. An independent guard pass does not make
a failed measurement valid.
Required change: validate the complete baseline and candidate row sets before
calculating totals: unique identities, matching coverage, no experiment errors,
valid statuses/verdicts, and complete numeric raw metrics for every scored row.
Reject malformed entries rather than filtering them out. Legitimate recorded
rejections/exclusions may remain scoreless, but cannot disappear or turn into
errors unnoticed. Keep the existing per-row nonincrease, exact 0.5% threshold,
and trade-off behavior. Add regressions for these four cases.

**F3 [P1] Git path handling bypasses protected-path refusal.**
`scripts/cost/loop.py:269`, `:402`.
Real Git probes show:

- `Makefile` renamed to `src/old-driver` produces only the destination in
  `diff_paths()`, so refusal is empty (`rename_out_of_protected_path`).
- Newline-containing names under `test/` and a newline-containing `.compact`
  filename are Git-quoted strings; splitting lines and testing prefixes/suffixes
  misses both (`quoted_untracked_paths`).
- A new ignored `test/hidden.ml` is omitted; only `.gitignore` is reported
  (`ignored_protected_file`).
- A gitlink at the protected root `bench` is reported as `bench`, which does not
  match the `bench/` prefix (`protected_root_gitlink`).

Required change: use NUL-delimited Git output; include both sides of renames or
disable rename detection; match protected directory roots as well as descendants;
inspect/reject gitlinks and protected submodule changes; and detect protected
untracked files despite ignore rules. Keep comparison against the immutable
baseline commit. Add real temporary-Git tests for these cases, deletions, and
worker intermediate commits. Ordinary deletion, ordinary untracked paths, and
comparison across an intermediate commit already pass the reviewer controls.

**F4 [P1] An existing subdirectory is mistaken for a slot and resets its parent.**
`scripts/cost/loop.py:358`, `:370`, `:375`, `:381`.
`rev-parse --is-inside-work-tree` accepts any subdirectory of a checkout. The
root-equality check rejects only the exact controller root. In
`slot_subdirectory_resets_controller`, an existing nested directory passes these
checks, then `reset --hard HEAD` destroys the parent fixture checkout's tracked
uncommitted change. A later `git clean` error occurs after that loss.
Required change: before any reset/clean/checkout, verify that the slot is an actual
registered worktree root of the controller repository and is the loop-owned slot;
reject controller descendants, unrelated repositories, and other worktrees.
Test that rejected paths preserve tracked and staged controller work.

**F5 [P1] Worker branch changes and colliding keys break branch ownership.**
`scripts/cost/loop.py:283`, `:379`, `:383`, `:1084`, `:1095`, `:1108`.
No branch check follows the worker. Probe `worker_branch_and_env_change` switches
to `unrelated-controller-branch`: `run_one()` commits/judges there and logs a keep
under `family/cost-exp/switch`. The log names a different branch from the measured
commit's actual branch. Also, valid distinct keys `A B` and `A-B` both map to
`family/cost-exp/a-b`; `branch_key_collision_replaces_keep` shows the next slot
preparation resets the earlier kept branch to baseline.
Required change: validate slot root/repository and exact expected branch after the
worker and before staging or committing; refuse detached/switched/replaced HEADs
without mutating another branch. Recheck the recorded commit/tree after build and
evaluation. Make branch/output identities collision-free and never force-reset a
previous experiment's branch. Add integration tests for switching, detachment,
key collisions, and preservation of kept branch tips.

**F6 [P1] Baseline and binary pins are mostly recorded without validation.**
`scripts/cost/loop.py:239`, `:245`, `:257`, `:801`, `:979`, `:1038`.
`load_baseline()` checks only the parameter copy against its metadata digest and
explicit baseline measurement errors. It accepts a wrong compiler pin, missing
compiler pins, a measurement row with a different parameter digest, and a wrong
metadata evaluator version (four `baseline_*` probes). The baseline commit is
accepted as an arbitrary nonempty value rather than pinned to an immutable ID.
`binary_hashes()` keeps the first digest for a compiler and ignores conflicting
later ones; candidate measurement hashes are never bound to candidate guard
hashes (`candidate_hash_drift_unchecked`). Different baseline and candidate
compiler hashes are expected; inconsistency within either candidate is the gap.
Required change: resolve/validate the baseline commit once as an immutable commit
ID; require all five compiler pins and agreement with the baseline measure/matrix
artifacts; bind their parameter/evaluator identities to the metadata; and reject
inconsistent/missing candidate hashes across measurement rows, guard cases, and
the binaries actually used. Add mismatch-refusal tests for each pin.

**F7 [P1] Direnv approval can escape the slot, and the evaluator check precedes worker edits.**
`scripts/cost/loop.py:486`, `:498`, `:1003`, `:1074`, `:1084`, `:557`, `:591`.
`direnv allow <directory>` searches ancestors when that directory has no `.envrc`.
Real probe `parent_envrc_approved` has no slot `.envrc`, yet approval succeeds and
`direnv exec` loads the parent's marker (`approved-parent`). Its approval store
is entirely inside the probes. Separately, `run_one()` asserts pluc only before
the worker; `.envrc` is editable, and `build_slot()` approves it again afterward.
The event trace in `worker_branch_and_env_change` has one pin check of the old
environment, followed by measurement of the changed environment. Measurement and
guard commands pass no explicit `--pluc`.
Required change: require a slot-local `.envrc`, reject missing/external-symlink
cases, and approve that exact file. Reassert the evaluator pin after worker/build
changes and before evaluation; pass the fixed absolute evaluator path to both
harness commands. Test parent lookup, symlinks, and worker changes to PATH/envrc.

**F8 [P1] A worker timeout leaves descendants able to modify the measured tree.**
`scripts/cost/loop.py:431`, `:439`, `:461`, `:1084`.
`subprocess.run()` terminates the direct process on timeout, not its process tree.
`timeout_descendant_survives` runs a local worker with a 0.1-second timeout. It
returns timeout, but its child subsequently writes the marker after 0.6 seconds.
`run_one()` proceeds to diff/commit/evaluate without treating worker timeout as
a discard. The same process-control pattern is used for bounded commands.
Required change: launch managed process groups, terminate/reap their descendants
on timeout, and establish that the worker has stopped before inspecting Git.
Discard timed-out work; apply the cleanup to build/measure/guard timeouts too.
Add a descendant-writer regression that proves no write can occur after cleanup.

**F9 [P2] Total time is a between-experiments check, not an enforced budget.**
`scripts/cost/loop.py:1135`, `:1139`, `:1152`.
Probe `total_time_not_a_deadline` configures a one-second total budget, but
`run_one()` still receives worker/build/measure/guard allowances of
3600/1800/3600/7200 seconds; stopping occurs only after simulated completion at
200 seconds. No phase receives the remaining total allowance.
Required change: carry a monotonic deadline through slot preparation, worker,
build/retry, measurement and guard; cap each operation by its remaining budget
and stop/log when exhausted. Test exhaustion during an experiment and during a
retry, alongside the existing count and streak boundary tests.

**F10 [P2] The generic build retry can hide a real failure and a changed source tree.**
`scripts/cost/loop.py:509`, `:512`, `:525`.
Every non-timeout failure is retried, regardless of diagnostic. A successful retry
discards the first diagnostic. In `retry_loses_real_failure`, the first injected
build reports `Error: unbound value genuine_compile_error` and changes a source;
the second exits zero, so `build_slot()` reports OK and only “retry green”. No
tree/commit check prevents measuring the changed source under the earlier commit.
This probe does not claim the observed Dune failure's root cause is known.
Required change: retain both attempts and diagnostics; constrain retry to the
specifically justified transient failure, with unchanged source/HEAD and one
shared remaining timeout. A real compiler diagnostic or changed source must
discard. Test persistent failure, genuine compile error, and source mutation as
well as the recognized transient success case.

**F11 [P2] Exceptional experiment failures disappear from the log.**
`scripts/cost/loop.py:1084`, `:1095`, `:1096`, `:1122`, `:1209`.
Appending occurs only after all steps return normally. Probe
`fatal_attempt_not_logged` injects the existing `LoopError(3, ...)` worker-launch
failure path after slot/order preparation. The command aborts with code 3, no
row exists, and the same hypothesis is selected again. Git/environment/output
read exceptions after an experiment starts have the same problem.
Required change: write one terminal discard/error row for every started attempt,
including exceptional exits, with available branch/commit, worker/build state,
reason and timestamps; preserve the documented nonzero fatal exit afterward.
Test launch, Git and output-read failures and ensure no duplicate terminal rows.

What I checked:

- Read the work order, PLAN's Loop/Pins and the applicable rulings, the complete
  specified diff, all of `loop.py` and its 35 tests, and the harness/guard/fee
  dependencies needed to assess these paths. No in-source review markers occur
  in the changed Python files. `git diff --check ecbcbb70b..HEAD`: exit 0.
- From the worktree root, ran `python3 -m unittest discover -s scripts/test/cost
  -p test_loop.py`: **35 tests, OK**, exit 0 (`P/unit-loop.log`). Ran
  `python3 -m unittest discover -s scripts/test/cost`: **131 tests, OK**, exit 0
  (`P/unit-all.log`). Both ran with `PYTHONDONTWRITEBYTECODE=1`, probe-local
  `TMPDIR`, the fixed evaluator's bin directory first on PATH, and a verified
  `shutil.which('pluc')` equality; the launcher bounded each run at 180 seconds.
  This is the Python-only command behind `make test-cost-unit`. These tests do
  not exercise `run_one`, `evaluate`, `load_baseline`, or real `diff_paths`, which
  explains why their passing result does not settle the findings above.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 "$P/review_probes.py"`: exit 0, with
  probe-local TMPDIR. Positive controls confirm ordinary deletion/untracked
  refusal and comparison against baseline across worker intermediate commits.
  Existing tests cover fee increases, exact/below-threshold changes, trade-offs,
  verdict flips, rejection-kind changes, unequal fixtures, count/streak limits,
  normal log shape and pin resolution. Source inspection confirms there is no
  merge or push operation; normal discarded rows are appended rather than erased.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 "$P/check_smoke.py"`: exit 0
  (`P/smoke-check.log`, `P/smoke-check.json`). Independently checked muse's
  baseline/log/saved outputs: baseline commit
  `ecbcbb70bb7cbaffbb1e40fee7a83b1284f63b5f`; 201 baseline and 201 candidate rows;
  all 84 scored rows identical in fee, CPU, memory and all recorded sizes; guard
  comparison zero flips; each locked fixture 48 accept / 70 reject; decision
  **discard: no improvement**. Checked all 71 matrix source digests against that
  Git commit, the parameter hash, and the five actual binary files on each side.
  The earlier build-failure discard remains the first of two log rows.
- Replayed **168 evaluations** of the saved scored UPLC (84 baseline, 84 smoke)
  with the absolute fixed evaluator
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`; all verdicts,
  CPU/memory, serialized sizes and recomputed fees match the evidence. Each
  evaluation had a 30-second timeout. This replay does not rebuild compilers or
  rerun the entire guard matrix; guard verdict evidence is the recorded matrices
  checked with the existing compare/equal code.
- No Dune, Lake, Lean, compiler build, live AI worker, push or deployment ran.
  The reviewed checkout's branch and HEAD stayed unchanged. Writes are confined
  to this dossier and the requested probe directory; Git fixture objects and
  direnv approvals exist only there. No review changes were committed.

For revision, implement F1–F11 and add focused regressions at the public
`run`/`judge` orchestration paths with fake build/evaluation commands and real
temporary Git fixtures. Preserve the supported smoke result and the user's fee,
matrix and byte-pin rulings. No language/compiler behavior change is requested.
