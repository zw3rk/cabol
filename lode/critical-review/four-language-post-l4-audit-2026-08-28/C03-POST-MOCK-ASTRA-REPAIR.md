# C03 post-mock lifecycle repair

Worktree: `/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908`.
Branch: `controller/c03-diagnostics-20260908`; initial clean HEAD `3b90e07b3`.
Scope: benign local mock compiler-lane lifecycle tests and necessary cleanup repair only. No real provider dispatch, no broad/security review, no push.

## Baseline evidence

Original `/private/tmp/cabol-completion-20260908/c03-diagnostic-bash5-r1.log` and preserved `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-four-launchers.a2UKUZ` retained without mutation. All three stubborn cases, nine signals, and success passed. Aggregate expected 1, actual 124. Exact results: PasCard 124, AdaBasic 1, Karda 124, CardaLog 125. CardaLog manager reports a non-acquiring writer lock. PasCard metadata EXIT=0. Supervisor-provided manager start 1788828812.6403112, mock ok 1788828816.4516315, metadata 1788828817.642064, result 1788828818.3620555. These show the five-second dispatch budget includes post-mock bookkeeping; they do not establish outer15 as the cause.

## Checkpoint 1

Read root CLAUDE Astra override and current CURRENT-STATE, worktree history, launcher/dispatcher/guard, diagnostics and cleanup helpers. No applicable CONTEXT.md exists in the worktree. Added opt-in exact artifact timestamps/result capture and self-documenting paired diagnostics Make target before repair. Native independent-agent spawn failed (`no thread with id`); independent Astra high CLI review will be attempted on the concrete candidate.

## Checkpoint 2

Measurement commit `957a6e81f`; paired tests `e2926ebb6`. `make test-glm-test-diagnostics` passed Bash5/Bash3. New full measurement command `GLM_TEST_TRACE_PHASES=1 GLM_TEST_KEEP_WORKDIR=1 timeout --kill-after=15s 180 bash scripts/test/family/test_glm_four_launchers.sh` exited 124 during stubborn-1 startup, with its unchanged outer15 yielding 137. Preserved `glm-four-launchers.xMwDqa`; no mock pidfiles were published. It did not reach aggregate. This is separate evidence from original aggregate failure.

Registration RED: `timeout --kill-after=2s 40 bash scripts/test/family/test_glm_test_cleanup_registration.sh`, race=1, live=0, unreadable=1 (missing diagnostic). Actual owned mock released at the first ps read after successful kill-0, real ps returned1. Evidence `glm-registration.OBPA4y/race/evidence`. GREEN after narrowly handling the first failed ps read: race=0, live=0, unreadable=1 with required diagnostic, full test exit0 (`c03-registration-green-bash5.log`, `glm-registration.4StnHG`). Other identity read sites remain unchanged; no claim every earlier silent exit has this cause.

Initial post-mock probes were invalid placement trials, preserved in red-bash5/r2/r3 logs and workdirs W7a1ja, jeMJXw, JocVv0. First DEBUG-all instrumentation distorted timing and was replaced by a one-time retirement-function wrapper. R3 completed positive release0 but its second startup exceeded30s before entering the seam (137); it is not evidence of the release bug. New test startup safety bound raised to120s, with controlled GNU timeout ALRM at retirement; existing stubborn/signal/success/aggregate budgets remain unchanged.

At 10:16:21 local, `uptime` reports load averages 321.54 / 253.38 / 184.99. Bash3 registration control run `c03-registration-green-bash3.log` failed live=1 after the bounded mock ended; it is not GREEN. Workdir `glm-registration.Z3wHdN` retained. No existing stubborn/signal case budget has been changed. Requested a quiet host interval asynchronously while continuing bounded work.

## Verified post-mock RED

`GLM_TEST_KEEP_WORKDIR=1 timeout --kill-after=15s 270 bash scripts/test/family/test_glm_post_mock_cleanup.sh` exit1 (`c03-post-mock-red-bash5-r4.log`). Control released=0. Triggered timeout stalled=124, exact expected value, but `test ! -e "$lock"` failed. Workdir `glm-post-mock.LEerL5` retained. All seam assertions passed: command status0, owner state running, matching owner/child/command tokens, no live writer group. This establishes that TERM while normal EXIT retirement is in progress leaves the lock even after writer drain. It does not establish that every earlier aggregate125 shares the cause. Candidate fix masks HUP/INT/TERM at entry to normal EXIT cleanup, matching the existing signal-driven cleanup mask. No lock recovery, token identity, generation checks, or EXIT125 policy changed.

## Checkpoint 3 — committed candidate

`92b90071f` wires selected-shell Make targets and makes env-bash descendants use the selected Bash. `ccdf03599` handles the reproduced first ps read race. `5eafce760` masks cooperative signals during normal EXIT retirement. `bb73923ab` isolates the diagnostic unit's own tracing flag and preserves failed diagnostic probes. No existing case budget changed.

The first independent Astra high read-only review (`c03-post-mock-independent-review.md` plus full `.log`) approves scoped static correctness, with full lifecycle qualification incomplete. Both reported assertion gaps were addressed: race injection evidence is required; process enumeration must succeed before group-absence assertions. Latest fixture additionally fixes a verified Bash3 distinction: BASH_ENV sees $0=/bin/bash until script execution, unlike Bash5. A tiny bounded reproduction is preserved in `c03-bash-env-probe`.

Bash3 registration GREEN: `c03-paired-green-bash3.log` first target race0/live0/unreadable1 with diagnostic. Its subsequent old fixture failed, explicitly not a full pass. Final Bash3 post-mock GREEN: `GLM_TEST_KEEP_WORKDIR=1 make GLM_TEST_BASH=/bin/bash test-glm-post-mock-cleanup`, log `c03-post-mock-green-bash3-r4.log`, release0/stalled124/PASS, workdir `glm-post-mock.TI06Fl`. Bash5 current full Make prerequisite runs: diagnostics Bash5/Bash3 PASS; registration race0/live0/unreadable1/PASS; final post-mock release0/stalled124/PASS (`c03-lifecycle-candidate-bash5-r2.log`, `glm-post-mock.RNHjln`). Full original-budget launcher gate is in progress.

An earlier full Make invocation with GLM_TEST_TRACE_PHASES=1 failed its diagnostics prerequisite because the unit's off-control inherited the parent trace flag. `bb73923ab` fixes that test isolation; `GLM_TEST_TRACE_PHASES=1 make test-glm-test-diagnostics` now passes both shells. This was not a product lifecycle failure.

## Exact original timing and budget proposal (unapproved)

Read-only nanosecond artifact snapshot: `c03-original-aggregate-artifacts.txt`. PasCard manager.log mtime=1788828812640311206; mock log=1788828816451631573; metadata=1788828817642064129 (EXIT0); result=1788828818362055648 (EXIT124). Relative to manager.log: mock +3.811320367s, metadata +5.001752923s, result +5.721744442s. These are artifact modification times, not instrumented function start/end timers. In particular manager.log mtime is not proven to be the exact timeout start. The original exact results remain PasCard124, AdaBasic1, Karda124, CardaLog125, with CardaLog non-acquiring-lock diagnostic.

Prepared separate `/private/tmp/cabol-completion-20260908/c03-success-aggregate-budget-candidate.patch`, SHA256 `762b3cb4e98a84f0427071c180bf01b03777618181829d5710548bffe866a351`. Exactly four edits: success and aggregate inner5→15, outer15→45. Not applied, not committed, not approved. Threefold inner margin is proposed because the original legitimate completion bookkeeping crossed5s; outer45 allows validation, collection and cleanup beyond inner15. This is a bounded candidate, not proof these numbers qualify every host load. Stubborn5/outer15, signal30, all expected exits/metadata/no-residue assertions, and suite180 remain unchanged. The new deterministic retirement test is independent of these success budgets and still requires timeout124 with no writer/lock. Focused source copies under the report directory omit only the stubborn/signal *invocation* block to measure success/aggregate; they are explicitly not full-gate substitutes.

## Independent review

Final Astra high review `c03-post-mock-independent-final-review.md` (raw `.log`) APPROVES scoped static correctness at exact `bb73923ab17198f8905d08a49012bd172bfaa630`. Full diff SHA256 `4225f2ae0ea7ff9ef2a461f88263cd7bd98ec06c1454a24ff171657eca1f599f`. Reviewer ran syntax checks on eight changed shell files with both shells and diff-check; inspected latest GREEN paired artifacts. It expressly does not qualify full lifecycle integration.

## Full gate attempt 1

`GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 make GLM_TEST_BASH=bash test-glm-four-launchers` at `bb73923ab`: Make exit2, inner lifecycle timeout124. Log `c03-lifecycle-candidate-bash5-r2.log`; retained `glm-four-launchers.J51YvN`. All diagnostic/registration/post-mock prerequisites pass. Three stubborn cases pass exact124. Eight signal cases finish; signal9 begins at SECONDS178 and suite180 expires. Cleanup refused generation-unmatched PGID62097 rather than signalling it. It subsequently drained and retained the workdir. Its trap cleanup exceeded the nominal180s because that existing Make timeout has no KILL grace; subsequent direct gate invocation uses `timeout --kill-after=15s 180` for a hard suite bound without changing any case budget. No cleanup claim is inferred from this failed full gate. Bash3 full direct gate is in progress.
