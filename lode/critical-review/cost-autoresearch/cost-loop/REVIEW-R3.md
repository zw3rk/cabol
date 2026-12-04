verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 3 (NARROW, final), 2026-10-17. Implementer: muse.
Scope: exactly `git diff e51e6731e..HEAD`, six commits `ba799ada3`,
`b23454c4c`, `ce05d8232`, `4fd334878`, `7f98175e6`, and `e882b78a1`;
HEAD `e882b78a1e37abd1fe7f19c509e4b1dc122aafae`, branch `family/cost-loop`.
Accepted fee, matrix, evaluator, language, and earlier refusal decisions are
not reopened. R2-F5 and R2-F11 are met. R2-F3, R2-F9, and the allowance portion
of R2-F10 remain incomplete as detailed below.

Evidence directory (`P` below):
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-probes/r3/`.
Final focused fixtures: `P/focused-ujqpoazt/`. Probe files and JSON/logs in P
are reviewer-owned. The implementer's report and evidence were read, not changed.

**Findings and exact required changes**

**R3-ENV [P1] A worker-written .envrc overrides the protected pycache prefix
and controls both harness processes.**
`scripts/cost/loop.py:109`, `:1100`, `:1252`, `:1296`, `:1356`, `:2370`.

`_harness_env()` sets `PYTHONPYCACHEPREFIX` before `direnv exec`. The slot's
`.envrc` runs afterward and can replace it. Only `PYTHONPATH` and `PYTHONHOME`
are removed after direnv. `.envrc` is not refused. A worker can approve its
own edited file; the controller also approves it again in `build_slot()`.
The post-worker pin check runs before diff refusal.

Probe `envrc_pycache_forged_keep` changes `.envrc` to select an ignored cache
directory outside protected roots. It plants a valid checked-hash cache for
the interpreter's unchanged standard-library `argparse.py`. Both actual
archived entrypoints import that cache. Its benign local payload writes
synthetic measurement/matrix documents and exits before compilation or
evaluation. Real pin checks still resolve the fixed evaluator. Real repository
and tracked-tree checks pass. `run_one()` records **keep: fee improved for cabol**,
guard **ok / zero flips**, with **no refused paths**. Build and fixture commit
creation are injected reviewer helpers; Git checks, archive extraction, direnv,
both harness subprocess launches, output reads, hash checks, and the decision
are real. This establishes a controller bypass, not a compiler cost improvement.

Slot-environment inheritance, checked against the command paths:

| Process | Effect of the slot .envrc |
| --- | --- |
| Controller Python and its imported guard/check functions | Do not acquire the child environment. They nevertheless consume the forged harness documents. |
| Controller Git calls, `git archive`, and `tar` | Use the controller environment directly. Slot-only PATH exports do not redirect these commands. |
| `direnv allow` | Runs with the controller environment and records approval of the slot file. |
| `direnv exec SLOT command -v pluc` | Loads the slot environment. PATH can change lookup, but a differing evaluator path refuses. The probe retains the correct pin. |
| `direnv exec SLOT dune build ...` | Loads the slot environment and resolves bare `dune` through its PATH. Worker PATH can select a replacement. `DUNE_*`, `OCAMLPATH`, loader variables, and other exports are not scrubbed. |
| Archived measurement and guard Python | Both load the slot environment, then remove just `PYTHONPATH`/`PYTHONHOME`. Their absolute `sys.executable` prevents a direct PATH replacement of Python, but remaining Python variables can affect imports; the pycache injection is demonstrated. |
| Compiler and evaluator children of either harness | Inherit that environment. Compiler paths and `--pluc` are explicit absolute paths, so PATH alone does not replace those executable filenames. Python/OCaml/loader settings are still passed through. No dynamic-loader injection was attempted. |

The probe also resolves worker PATH stubs for `python3`, `git`, and `dune`
inside the slot while resolving `pluc` to the required store path. It records
the environment inside both real harness processes: the worker pycache prefix,
`PYTHONUSERBASE`, `OCAMLPATH`, and `DUNE_BUILD_DIR` survive. The Nix Python wrapper
disables user sites on this host, so the demonstrated route uses a standard-library
cache instead of relying on user-site support. `LD_*`/`DYLD_*` are not removed by
the controller; their platform-specific execution effects are not claimed here.

Required change:

1. Add `.envrc` to exact refused paths and perform repository/diff refusal
   before any post-worker environment loading or approval.
2. Capture the trusted baseline development environment before the worker.
   Run subsequent build, evaluator-resolution, measurement, and guard commands
   with an explicit environment derived from that snapshot; do not re-evaluate
   worker-mutable `.envrc`, flakes, or sourced environment helpers. Resolve dune
   from the trusted snapshot. Preserve the explicit fixed evaluator path.
3. Start harness Python in isolated mode and set the fresh pycache prefix as
   an interpreter option after environment selection, rather than trusting an
   overrideable pre-direnv variable. Do not pass worker Python or loader settings
   into Python or its evaluator/compiler children.
4. Add a real-subprocess regression using the valid standard-library cache
   above for both entrypoints. Assert that the edited environment refuses
   before it runs, no payload/output is accepted, and changing a helper sourced
   by the baseline environment cannot change the captured harness environment.

**R3-F3 [P1] Full-tree extraction permits committed, unprotected Python modules
to replace harness imports.**
`scripts/cost/loop.py:114`, `:1181`, `:1215`, `:1307`, `:1367`;
`scripts/cost/measure.py:19`, `scripts/cost/guard.py:38` (existing import setup,
newly exposed to the candidate's full-tree archive).

The entrypoints prepend the extracted `scripts/` directory to `sys.path`.
Only `scripts/cost/` and `scripts/test/` are protected. A worker's committed
`scripts/shutil.py` therefore enters the archive and replaces the standard-library
module imported by `cost.evaluate`. This does not edit a protected source or
rely on bytecode, environment changes, or untracked archive contents.

Probe `committed_scripts_stdlib_shadow_forged_keep` leaves `.envrc` unchanged
and has exactly **`diff_paths: ["scripts/shutil.py"]`**, **`refused_paths: []`**.
Both real archived harness subprocesses execute the local module. With the
same synthetic-output technique, `run_one()` records **keep**, guard **ok / zero
flips**. Only the build and fixture commit creation are injected. An isolated
Python flag alone will not fix an explicit `sys.path.insert()` of this directory.

Required change: protect the whole Python import root exposed by these
entrypoints. Add `scripts/` to refused prefixes and bare `scripts` to protected
directory roots, covering tracked, untracked, ignored, and committed changes
through the existing refusal paths. Add a regression that commits
`scripts/shutil.py`, then checks both `run` and `judge` refuse before evaluation;
retain the two actual-entrypoint import probes to ensure worker code cannot run.
The full archive may continue to supply required source programs and fixtures.

**R3-F9/F10 [P2] Deadline threading misses nested setup and snapshot operations;
archive timeout does not reap children.**
`scripts/cost/loop.py:1102`, `:1112`, `:1117`, `:1136`, `:1198`, `:1214`,
`:1231`, `:1897`.

The original setup-deadline probe now passes, and retry no longer receives a
renewed ten-second allowance. These remaining call sites still break the
requested single deadline:

- `evaluate()` calls post-build `assert_pinned_pluc(slot)` without `deadline`.
  `postbuild_pin_exceeds_total_deadline` uses a real local `.envrc` with
  `sleep 0.6`. With a **0.1-second** remaining budget and an injected successful
  build, evaluation returns after **0.834 seconds**, then reports exhaustion
  before measurement. No compiler or evaluator runs.
- `build_slot()` omits `build_deadline` from both `snapshot_slot_tree()` calls.
  It also computes each command budget before its snapshot and does not refresh
  it afterward. `build_snapshot_uncapped_and_stale_budget` records both real Git
  snapshot calls receiving **120 seconds** despite a one-second allowance.
  With a deterministic clock, the first build command is then launched at
  **t=1.2** with the stale **1.0-second** timeout, past **deadline=1.0**. The
  command is intercepted; dune is not executed. Retry has the same call order.
- `extract_trusted_harness()` calls `slot_head(slot)` without its deadline.
  `archive_head_uncapped` records **120 seconds** for that Git call with a
  **one-second** extraction budget.
- New archive/unpack calls use `subprocess.run`, bypassing process-group cleanup.
  `archive_timeout_child_survives` uses a local review-only Git shim with a
  bounded child. The archive times out after **0.1 seconds**, but the child
  subsequently writes its marker. No unrelated process is signaled. The same
  direct-subprocess structure is present for tar; that child case was not run.

Required change:

1. Pass the overall deadline to the post-build pin check. Pass `build_deadline`
   to both build snapshots, then recompute and check the remaining build allowance
   immediately before each attempt. Start neither attempt when its time is gone.
2. Derive one absolute extraction deadline from its received budget. Apply it
   to HEAD resolution, archive, and unpack. Recheck the remaining allowance
   before launching harness Python; a nonpositive remainder must not launch it.
3. Run archive and unpack through a runner that supports binary input/output
   and kills/reaps the whole process group on timeout. Preserve timeout status.
4. Add regressions for the real slow post-build environment, snapshot time
   consumption before both attempts, capped archive HEAD lookup, and descendants
   of timed-out archive/unpack commands. Keep the accepted fractional-budget,
   transient-signature, unchanged-content, and diagnostic-preservation assertions.

**Disposition of the five required R2 changes**

| R2 item | R3 result |
| --- | --- |
| R2-F3 | Original four timestamp/checked-hash cache probes now block the payload and list/refuse the protected cache. Archive membership is correct. Import isolation remains incomplete through R3-ENV and R3-F3. |
| R2-F5 | Met. Same-name repository replacement discards without moving the controller branch. The shared continuity path checks repository/worktree identity, branch, HEAD, and tracked tree after build and evaluation for both run and judge. Original reviewer judge-tree probe discards; unit branch/HEAD/tree cases pass. |
| R2-F9 | Partial. Original slow setup returns an exhausted discard in 1.044 seconds for a one-second budget. All 24 preparation/diff Git budgets in the original probe are fractional and at most one second. Nested gaps remain in R3-F9/F10. |
| R2-F10 | Content-mutation and retry-reset fixes met: original retry budgets are [10.0, 1.0]; same-status content mutation is refused after one attempt. An extra binary-content mutation also refuses. Snapshot cost still falls outside the shared allowance as described above. |
| R2-F11 | Met for the requested exceptional paths. Original invalid-measurement-JSON probe exits 3 with one error row, the actual fixture commit, and the successful build retained. State updates happen before subsequent reads/Git checks; output-read/Git-failure/guard-read unit regressions pass. |

**What I checked**

- Read the exact two-file diff, the R2 dossier, affected controller/harness
  paths, added/changed unit coverage, and muse's fix2 report/evidence. The
  reviewed product checkout was clean at start and stayed at the same HEAD.
- Reran my own R2 probe sources from the reviewer directory, not muse's copies.
  `P/review_probes_r2.py` and `P/additional_probes.py` are reviewer adaptations
  with new optional-deadline mock arguments and assertions changed from the
  old defect to the required result. Their `.adaptation.diff` files preserve
  the exact differences; original R2 files/results were not overwritten.
  Commands: `PYTHONDONTWRITEBYTECODE=1 TMPDIR=P/tmp python3 P/review_probes_r2.py`
  and the same invocation for `P/additional_probes.py`. Both exit **0**:
  **25 original scenarios**, then **11 additional scenarios**. Results/logs:
  `P/results.json`, `P/review-probes-r2.log`, `P/additional-results.json`,
  `P/additional-probes.log`. The original stale-output scenario now stops at
  archive extraction on its nonexistent slot; fresh-output unit regressions
  use real Git harness fixtures. That setup failure is not runtime evidence.
- `PYTHONDONTWRITEBYTECODE=1 python3 P/focused_probes_r3.py`: exit **0**, eight
  discriminating cases in `P/focused-results.json` and `P/focused-probes.log`.
  These assert the observed remaining defects as well as successful refusals;
  exit 0 does not mean the implementation is accepted.
- Confirmed direct protected edits in a worker commit are still refused
  against the baseline, including a committed `scripts/cost/fee.py` change.
  `archive_membership_and_committed_refusal` confirms the extracted protected
  file matches the commit and neither an untracked file nor an ignored `.pyc`
  enters the archive. The committed import-shadow file is a different issue:
  it is tracked and currently allowed.
- Ran exactly `make test-cost-unit` (recipe:
  `python3 -m unittest discover -s scripts/test/cost`) with review-only
  evaluator pinning: `env PYTHONPATH=P PYTHONDONTWRITEBYTECODE=1 TMPDIR=P/tmp
  PATH=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin:$PATH
  make test-cost-unit`. `P/sitecustomize.py` redirects bare real `pluc` launches
  to the required full path, without editing tests. Exit **0**, **216 tests**,
  **60.945 seconds**, **OK** (`P/unit.log`). Fixture fake evaluators remain
  unit-test fixtures, not substitutes for real evaluator evidence.
- Independently cross-checked muse's latest unchanged smoke in fix2
  `smoke-judge2.log` and its UUID-named outputs using the current controller.
  `PYTHONDONTWRITEBYTECODE=1 python3 P/check_smoke_r3.py`: exit **0**
  (`P/smoke-r3.log`, `P/smoke-check.json`). Baseline/candidate each have
  **201 rows**, equal identities and compared fields, **84 scored rows**, and
  **71 matrix cases**. Recomputed verdict: **discard: no improvement**;
  guard **ok, zero flips**; all five locked fixtures **48 accept / 70 reject**.
  Verified 71 baseline source digests against commit
  `ecbcbb70bb7cbaffbb1e40fee7a83b1284f63b5f`, the parameters digest, and the
  five actual compiler binaries on each side against the recorded hashes.
- Replayed **168 saved scored evaluations** (84 baseline and 84 fix2 smoke),
  each bounded at 30 seconds, using only the full evaluator path
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
  Verdicts, CPU/memory, serialized sizes, and recomputed fees match. No dune,
  lake, or compiler build was run; no fresh full judge/guard campaign is
  claimed. Smoke guard verification uses saved matrices and current checks.
- Changes are confined to this dossier and reviewer probe files/artifacts.
  No product/test implementation was edited, and nothing was committed.
