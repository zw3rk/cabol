verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 2 (NARROW), 2026-10-17. Reviewer assignment: user,
2026-10-13. Implementer: muse. Scope: exactly `git diff 37ce36d20..HEAD`,
13 commits from `fa2d74307` through
`d776eb2c60b91cd0b4c913a56dcd36f912acd0db`, branch `family/cost-loop`.

All 25 original round-1 probe scenarios now refuse, discard, or log as requested.
The fixed-evaluator unit suite passes, and the unchanged smoke still discards
for no improvement with zero flips. Acceptance remains blocked by the confirmed
bytecode bypass and incomplete portions of F5, F9, F10, and F11 below. Accepted
fee, matrix, evaluator, and language semantics are not reopened.

Evidence directory (`P` below):
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-probes/r2/`.
Original-scenario adaptation: `P/review_probes_r2.py`, `P/results.json`,
`P/review-probes-r2.log`. Additional discriminating probes:
`P/additional_probes.py`, `P/additional-results.json`, `P/additional-probes.log`.
The final additional run's real Git fixtures are in `P/narrow-9kz1vllj/`.
Both probe scripts exit 0; their assertions describe the observed behavior,
including the remaining defects. Synthetic lower fees in orchestration probes
establish controller behavior only, not compiler performance.

Findings and exact required changes:

**R2-F3 [P1] The bytecode exception permits worker code in both harness processes.**
`scripts/cost/loop.py:665`, `:698`, `:1009`, `:1023`, `:1046`, `:1061`.
Measurement executes `scripts/cost/measure.py` with the slot as cwd; guard
executes the slot's `scripts/cost/guard.py`. Both import modules from the slot's
`scripts/cost/`, including `fee.py` through `evaluate.py`. They do not run the
controller checkout's harness. The controller's own imported guard is separate
from these subprocesses.

In four real subprocess probes (`bytecode_timestamp_measure`,
`bytecode_timestamp_guard`, `bytecode_checked_hash_measure`, and
`bytecode_checked_hash_guard`), an ignored
`scripts/cost/__pycache__/fee.cpython-312.pyc` executes a local marker payload
under the actual `run_measure` / `run_guard_matrix` commands. One header matches
the protected source's timestamp and size; the other is a checked hash matching
its source bytes. The protected source remains byte-identical. In all four
cases `diff_paths == []`, `refused == []`, and the marker is written despite
`PYTHONDONTWRITEBYTECODE=1`. That flag prevents cache writes, not cache reads.
The benign payload exits before compilation or evaluation; this proves module
replacement, not a full forged-keep demonstration.

Required change: prevent every harness import from consuming worker-controlled
bytecode. For example, refuse bytecode under protected roots instead of exempting
it, run the harness and its imports from a trusted controller checkout, or force
a fresh controller-owned pycache prefix after applying the slot environment.
Add subprocess regressions with valid timestamp and checked-hash caches for both
measurement and guard. Do not rely on `-B` / `PYTHONDONTWRITEBYTECODE` alone.

**R2-F5 [P1] Repository replacement survives the worker check; `judge` omits the final tree check.**
`scripts/cost/loop.py:1654`, `:1677`, `:1726`, `:1741`, `:1957`.
The post-worker check compares only the root pathname and branch name. Probe
`replaced_slot_repository` replaces the fixture slot's `.git` with a separate
repository containing the same baseline object and the expected branch name.
`run_one()` commits and logs a **keep** in that repository; the controller's
claimed branch stays at its old baseline tip. Its two absolute Git common
directories differ. The registration performed before the worker does not bind
the repository that is subsequently staged, committed, or measured.

Separately, `check_recorded_commit()` is called only by `run_one()`, not by the
public `judge` path. Probe `judge_tracked_drift` starts with a clean registered
worktree, modifies tracked `src/compiler.ml` during injected measurement, and
gets `judge` exit **0**, decision **keep**, with the original commit recorded
and `M src/compiler.ml` still present. The existing run-path HEAD-drift test
passes; it does not cover this judge-path omission.

Required change: bind the slot to its controller repository and worktree
administrative identity, and verify that identity plus the exact expected branch
after the worker, before staging/committing. Before retaining results, verify
repository, branch, recorded commit, and tracked-tree identity after build and
after evaluation through the shared path used by both `run` and `judge`.
Refuse a replacement without committing into it. Add real-Git regressions for
same-name repository replacement and judge-path branch/HEAD/tracked-tree drift.

**R2-F9 [P2] Setup operations are outside the monotonic deadline.**
`scripts/cost/loop.py:470`, `:497`, `:656`, `:828`, `:1897`, `:1901`.
Worker, measurement, guard, and build subprocess budgets now receive the total
deadline. Slot preparation, Git operations, direnv approval, and evaluator
resolution still use independent 120/300/600-second timeouts. Probe
`deadline_git_timeouts` records actual preparation and diff commands receiving
120 or 300 seconds with only one second left. Probe `deadline_env_setup` uses
only a real local `.envrc` containing `sleep 1.2`: a one-second experiment
returns after **1.654 seconds**, then logs exhaustion before the worker. No
build or worker ran. Logging exhaustion afterward does not enforce the budget.

Required change: carry the same remaining deadline into preparation, Git,
direnv approval and resolution, and each subsequent blocking operation; stop
before starting a phase with no time left. Use the remaining duration without
rounding a fractional remainder up to a full second. Bound environment/Git
children on timeout as well. Add regressions for slow setup, exhaustion between
setup operations, and the already covered build/retry/evaluation phases.

**R2-F10 [P2] Retry resets the build allowance and its tree snapshot is only status text.**
`scripts/cost/loop.py:886`, `:912`, `:927`, `:946`.
Genuine compiler errors no longer retry, the recognized transient is bounded to
one retry, and both diagnostics survive. However, `retry_shared_timeout` sets
a 10-second build allowance and a total deadline of 100; after the first fake
command consumes nine seconds, the retry still receives **10**, rather than
the one second left in the build allowance. The same renewal happens without
a total deadline, as in `judge`.

Also, `snapshot_slot_tree()` records `(HEAD, porcelain status)`, not source
contents. In `retry_mutated_dirty_content`, the source is dirty at the first
snapshot and changes again during the first fake build. Both status strings
remain `M src/compiler.ml`, so the retry goes green and `build_slot()` reports
OK. This is a direct build-seam probe; it does not claim a normal run's clean
committed tree bypasses its later drift check.

Required change: establish one build deadline shared by approval/setup, the
first attempt, and retry, capped by the overall deadline when present. Require
the expected clean recorded tree for both attempts, or compare actual tracked
content/index identity rather than status strings. Preserve the accepted
transient signature policy and both diagnostics. Add elapsed-first-attempt and
same-status/content-mutation regressions.

**R2-F11 [P2] Error rows lose commit and build state already obtained.**
`scripts/cost/loop.py:1540`, `:1840`, `:1949`, `:1961`.
The original worker-launch failure now leaves exactly one terminal error row
and preserves exit 3. However, `state["commit"]` is assigned only after
`evaluate()` returns; build results remain local to `evaluate()` until then.
Probe `terminal_missing_available_state` makes a real fixture experiment commit,
returns a successful fake build, then supplies invalid measurement JSON.
It gets the required single error row and exit 3, but that row has
`commit: null` and `build: null`, despite both being available before the read
failure. The actual committed tip is retained in the probe result.

Required change: update attempt state as soon as the commit is known and as
each build/measurement/guard phase completes, so exceptional rows retain all
available commit and phase state. Extend output-read/Git-failure regressions to
assert that state, while retaining one terminal row, timestamps, the fatal exit
code, and no hypothesis reselection.

Round-1 required-change disposition:

| Finding | R2 disposition and evidence |
| --- | --- |
| F1 | Met for the requested failure paths. Original stale-output timeout now discards before guard; fresh UUID paths and successful/non-timeout gating are present. Unit regressions also discard failed measure/guard commands that wrote output. |
| F2 | Met. All four original malformed-coverage probes discard: missing scoreless row, error in scoreless row, missing CPU with fee present, worse duplicate followed by improvement. Complete-set validation preserves threshold, per-row nonincrease, and trade-off tests. |
| F3 | Original rename, quoted/newline, ignored protected file, root gitlink, deletion, untracked and intermediate-commit scenarios pass. The d776eb2c6 bytecode exception leaves F3 open as R2-F3. |
| F4 | Met for the requested ownership/pre-reset cases. The original nested path refuses with controller work intact; real-Git unit cases additionally preserve staged work and reject foreign/unrelated worktrees before reset. |
| F5 | Branch switching and detachment refuse; collisions claim distinct names and preserve earlier kept tips. Repository replacement and judge drift remain open as R2-F5. |
| F6 | Met. The four original baseline pin mutations refuse; conflicting candidate row hashes and measure/guard drift refuse. Unit cases cover immutable IDs, matrix pins, missing hashes/paths and changed binary bytes; the actual smoke's five binary hashes are checked below. |
| F7 | Met for the requested local-envrc/pin cases. Original parent lookup refuses in an isolated direnv store. Unit cases cover external symlinks, exact-file approval, pin reassertion after worker/build and explicit absolute `--pluc` on both harness commands. |
| F8 | Met for the requested timeout cases. The original 0.1-second worker timeout kills its descendant: no delayed marker appears. Unit cases also discard worker/build timeouts; the common process-group runner serves measure/guard. |
| F9 | Original command-loop scenario now threads the deadline and caps the four main phases. Setup is still uncapped: R2-F9. |
| F10 | Original source-mutating genuine compile failure now discards after one attempt and retains its diagnostic. Shared build allowance and source identity remain open: R2-F10. |
| F11 | Original launch failure now logs one error, exits 3, and consumes the hypothesis. Git/output-read errors also log once in the unit suite. Available-state retention remains open: R2-F11. |

What I checked:

- Read the applicable instructions, round-1 dossier, implementer report and
  evidence, specified three-file diff, fixed controller and affected tests, and
  the harness imports needed for the bytecode question. No Dune, Lake, Lean,
  compiler build, live AI worker, push, deployment, or reviewed-repository
  commit ran. Temporary Git fixture commits are confined to `P`.
- `git diff --check 37ce36d20..HEAD`: exit 0. The range has 13 commits; HEAD
  stayed at `d776eb2c60b91cd0b4c913a56dcd36f912acd0db` on `family/cost-loop`.
- `PYTHONDONTWRITEBYTECODE=1 python3 P/review_probes_r2.py`, with `TMPDIR=P/tmp`:
  exit 0, **25 original scenarios**. I adapted my own round-1 probe source for
  current signatures, fixed expectations and valid loop-owned fixtures; this
  does not execute muse's `review_probes_fixed.py`. It imports the reviewed
  checkout's actual `loop.py`.
- `PYTHONDONTWRITEBYTECODE=1 python3 P/additional_probes.py`: exit 0,
  **11 additional results**, including four real bytecode/direnv subprocess
  cases, real Git orchestration fixtures, and injected bounded build commands.
  Direnv approval/configuration state is isolated under the probe directory.
- `PYTHONDONTWRITEBYTECODE=1 TMPDIR=P/tmp python3 P/unit_pinned.py`:
  **200 tests, OK**, exit 0, 48.247 seconds (`P/unit-pinned.log`). This discovers
  the unchanged suite exactly as `python3 -m unittest discover -s scripts/test/cost`;
  the probe launcher puts the fixed evaluator first on PATH and maps bare
  `pluc` subprocess requests to its full absolute path. The parent launcher
  imposes a 180-second timeout. Test compiler/build/evaluator fakes remain fakes.
  An initial plain invocation mistakenly inherited a different PATH evaluator
  and failed one real-pluc exit-code assertion; that run is excluded from
  acceptance evidence and retained as `P/unit-all.log` for provenance.
- `PYTHONDONTWRITEBYTECODE=1 TMPDIR=P/tmp python3 P/check_smoke_r2.py`:
  exit 0 (`P/smoke-r2.log`, `P/smoke-check.json`), bounded at 300 seconds.
  Independently checked the fresh `cost-loop-fix1/smoke-judge2.log` and its
  UUID-named measurement/matrix outputs. Baseline commit is
  `ecbcbb70bb7cbaffbb1e40fee7a83b1284f63b5f`; baseline/candidate each have
  **201 rows** with equal identities, **84 scored rows** with identical fees,
  CPU, memory and sizes; recomputed decision is **discard: no improvement**.
  Guard comparison reports **zero flips**; every locked fixture has
  **48 accept / 70 reject**. Checked all 71 baseline matrix source digests
  against that Git commit, the parameter copy hash, and all five actual compiler
  binaries on each side against their recorded hashes.
- Replayed **168 saved scored evaluations** (84 baseline, 84 fresh smoke) with
  the full absolute evaluator
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`,
  each evaluation bounded at 30 seconds. Verdicts, CPU/memory, serialized sizes,
  and recomputed fees match the evidence. No compilers were rebuilt and no
  complete guard matrix was regenerated; guard verification uses the saved
  matrices and current compare/equality functions. This preserves the smoke
  result without claiming a fresh live build-and-judge run.
- Product files and original evidence remain unchanged. Review writes are
  confined to this dossier and probe files/artifacts. No review changes were
  committed.
