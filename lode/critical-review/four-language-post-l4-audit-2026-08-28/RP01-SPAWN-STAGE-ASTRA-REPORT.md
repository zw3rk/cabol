# RP01 spawn-stage diagnosis — diagnostic repair ready for review

Candidate: `1fce99ef4757a170685cc6d7a4cf29f9f2e31d8a`, clean.
Base: `634bd36de`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-rp01-spawn-diagnosis-20260908`.
Branch: `controller/rp01-spawn-diagnosis-20260908`.

## Result and unresolved cause

The retained RP failure still has an unknown OS stage. It must remain an infrastructure `spawn-failed` failure, not an expected reject, FE mismatch, or qualified RP pass. Its operation string `posix_spawn(...): No such process` was ambiguous: setup, initial spawn, and post-spawn session confirmation all used that label. The candidate repairs this diagnostic defect only. It does not claim to repair the intermittent spawn failure.

Initial retained evidence is unchanged at `/private/tmp/cabol-completion-20260908/rp01-full40-failed-vector/failed/observation.json` and `input.uplc`: empty outputs, failure:spawn-failed. The controller's earlier fresh paired replay had negative exit 1 with expected unConstrData type error and positive exit 0 with unit. The full RP32 31/32 result and full40 40/40 subgate are controller-supplied context, not gates rerun or qualified here.

A fresh native candidate replay again gave those two exact expected outcomes. One subsequent bounded measurement ran 64 sequential exact negative/positive pairs (128 calls), 3.7476 seconds, with no unexpected result. No second measurement was run. This does not establish that the historical failure happened during confirmation, nor that it was a zombie-transition race. That remains a hypothesis requiring a stage-labelled occurrence.

## Commits

1. `b04f02d71`: deterministic native C-backed regression. RED: 8 cases, 5 failures because every distinct confirmation error still reported posix_spawn; initial spawn failure, valid private session, and observed exited-child allowance passed.
2. `1fce99ef4`: accurate stage attribution in `src/common/secure_os_stubs.c` only. Setup operations name their actual posix_spawn action/attribute call; initial spawn retains posix_spawn; confirmation failures identify confirm_spawned_session and capture spawned PID, getsid/getpgid results and errno, whether waitid was checked, its return/errno and observed PID. Details are captured before existing cleanup can alter errno or child state. Fixed-size snprintf formatting checks truncation and falls back to the stage label.

All public OCaml `.ml`/`.mli` signatures are unchanged. No production test hook, global diagnostic switch, external dispatch, retry, signal-target expansion, wait extension, failure reclassification, frontend edit, or expectation weakening. The operation field's failure text intentionally changes to become accurate. Existing error cause and program path remain unchanged.

The original positive test is unchanged: valid PID=session=group succeeds. The original exited-child allowance is unchanged: only the exact spawned PID observed by one WEXITED|WNOHANG|WNOWAIT call succeeds after ESRCH. Unobserved/ambiguous exit and mismatched live ownership remain failures. Failure cleanup still signals only the exact spawned PID, then performs the existing reap loop. No ownership check is removed or bypassed. This patch does not alter that cleanup design or claim new descendant cleanup semantics.

## Deterministic characterization

`test/secure_spawn/spawn_stages_stubs.c` includes the actual production C source in a separate test executable without linking cabol.common. Test-local macro substitutions supply controlled syscall observations and fake owned PID 424242. Fake kill/waitpid reject any unexpected PID, signal, or option immediately; they never signal a real process. No fake or interceptor is compiled into production. The test is registered under Dune's normal runtest alias. Curated C11 warning flags are enabled, and compilation emitted no warnings.

Eight cases retain the original behavior while checking the newly precise diagnostic:

| Observation | Outcome | waitid / kill / reap counts |
|---|---|---|
| PID owns private session and group | success | 0 / 0 / 0 |
| Initial posix_spawn returns ESRCH | ESRCH, posix_spawn stage | 0 / 0 / 0 |
| Both queries ESRCH; waitid succeeds with no observed PID | ESRCH, confirmation stage and empty observation | 1 / 1 / 1 |
| Queries ESRCH; waitid observes exact exited PID | success; later reap preserved | 1 / 0 / 0 |
| Session/group belong to another identity | EPERM, confirmation, no wait | 0 / 1 / 1 |
| Queries ESRCH; waitid interrupted | original ESRCH cause, confirmation, waitid=-1 | 1 / 1 / 1 |
| Session query succeeds; group ESRCH; exit not yet observed | ESRCH, captured mixed query results | 1 / 1 / 1 |
| Non-ESRCH query error | original EPERM, confirmation, no wait | 0 / 1 / 1 |

These are controlled scenarios. They prove the diagnostic ambiguity and its repair, not which scenario caused the historical Darwin failure. No test changes an unexpected spawn failure into a successful evaluator reject.

## Exact checks

All commands used the existing Nix-provided OCaml 5.3.0 and Dune 3.18.2 environment. Each command had a wall-clock timeout. No full install, frontend lane, RP32, or full40 gate ran.

```sh
timeout 180 dune exec -j1 test/secure_spawn/test_spawn_stages.exe -- -runner sequential
```

RED exit 1: 8 cases, 5 expected stage-label failures, 10.03 seconds including build. First GREEN exit 0: 8/8, 13.25 seconds including build.

```sh
timeout 180 dune build -j1 test/secure_spawn/test_spawn_stages.exe test/test_secure_os.exe test/backend/test_pluc_contained.exe
```

Exit 0, 52.25 seconds. This includes the final additional spawned-PID diagnostic field. Production C and test inclusion both built without warnings.

```sh
timeout 180 _build/default/test/secure_spawn/test_spawn_stages.exe -runner sequential
timeout 180 _build/default/test/test_secure_os.exe -runner sequential
timeout 180 _build/default/test/backend/test_pluc_contained.exe -runner sequential
```

Sequential exits 0: respectively 8/8, 10/10, 12/12. The existing contained suite preserves private identity/mask, timeout cleanup, root-before-descendant, unrelated sibling survival, descriptor parity, failure classification and core fault controls. `git diff --check` passed; final worktree clean.

## Attested real native replay and bounded measurement

The native replay source is an exact copy of the controller's retained `replay.ml`. It calls public `Pluc_process.run_contained`; it does not implement business verdicts itself. The actual candidate Dune compile/link command supplied include paths and archive order; the three test-specific .cmx files were replaced by the standalone replay source. Exact native command, candidate archive/stub/input hashes and exit 0 are retained in replay-build.json and replay-attestation.json. No stale bytecode or old installed archive was treated as candidate evidence.

Each invocation used:

```sh
timeout --kill-after=5s 30s <candidate-native-replay.exe> <retained-observation.json> <retained-input.uplc>
```

The inner runner retains wall_seconds=20, term grace 0.25, kill grace 0.5, original pluc program/argument/context bytes and original cwd. Only the old temporary input pathname is replaced by its retained exact bytes, as in the controller's paired replay. No compiler retry exists.

Initial candidate pair: driver exit 0 in both calls. Negative terminal exit:1, empty stdout, exact expected unConstrData type mismatch stderr. Positive terminal exit:0, unit stdout, CPU 16014388 and memory 63504 stderr.

Then ONE bounded measurement admitted at most 64 pairs and stopped admitting after 110 seconds, with each child bounded by 30+5 seconds and stop on the first unexpected driver exit or terminal status. Actual completion was 128 calls in 3.7476 seconds. There were 64 terminal exit:1 negatives and 64 terminal exit:0 positives, zero unexpected stages/results. Every observation retains argv, terminal status, message, stdout/stderr, driver status, elapsed time, input SHA256 and original observation SHA256 in bounded-replay.jsonl. All records are kept; no failure is discarded or relabelled. These repeats are diagnostic measurement, not retries used to qualify the original failure. Parent later authorized up to 200 pairs/120 seconds; this completed measurement was smaller and was not repeated.

## Handoff

Evidence directory: `/private/tmp/cabol-completion-20260908/rp01-spawn-stage/`.
See red/green/focused-build/stage-final/secure-os/contained JSON and stdout/stderr, candidate-attestation.json, paired-replay-results.json, bounded-replay-summary.json and bounded-replay.jsonl. Original RP evidence and replay remain untouched.

Independent review should assess only `634bd36de..1fce99ef4`, especially unchanged return/ownership/cleanup semantics, exception-operation lifetime, fixed diagnostic buffer handling, and absence of test hooks in production. No raw ABI/installed archive qualification is claimed. After approval, the smallest useful next observation is the controller's already scheduled retained RP run with this stage-labelled runner. Preserve the first new unexpected result. If it reports confirmation ESRCH plus waitid success with no observed PID, that would identify the suspected transition; the current evidence does not. Do not relax ownership, add retry masking, or clear the original infrastructure failure without new evidence and an independently reviewed repair.
