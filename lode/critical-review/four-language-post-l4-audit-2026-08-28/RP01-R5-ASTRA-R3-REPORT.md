# RP01 R5 Astra R3 report — bounded slice complete; R5 remains open

Scope: bounded RP01 R5 diagnosis and private harness repair. Worktree `/Users/angerman/Projects/zw3rk/cabol-rp01-astra-20260908`, starting HEAD `0d3c67b4a9898bee921c9d616e6670f6d65ffdb3`. Astra high only. No provider dispatch, FE edits, push, R5 normalization, artifact refresh, or broadened expected rejection.

## Findings established without running a gate

1. The initial independent live process snapshot has no RP01 all40 or archive-build descendant. No PID was signaled. Controller C03/mock and later AdaBasic work are separate. Snapshot: `astra-rp01-r5-r3-processes-initial.txt`.
2. The old focused test really failed before R5 comparison. Karda FC00 failed on `abi-always-accept-wrong-known-purpose`; Cardalog FC04 failed on `abi-nft-mint-one-shot-malformed-outer-scriptcontext`. Both errors were `execution-error-evidence`. Previous all40 has no known exit and remains unqualified.
3. Actual observation workspaces are `cabol-live-d123-d2a28d.tmp` (Karda) and `cabol-live-d123-7ab215.tmp` (Cardalog), under `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/`. The six other small workspaces in the WO contain only git HEAD/tree/common-dir outputs.
4. Five Karda predecessor publications and four Cardalog predecessor publications record the named vector as `actual=reject`, matching `expected=reject`. All nine input/context SHA256 values match their retained bytes. Full selected records and context strings: `astra-rp01-r5-r3-retained-vectors.json`.
5. All six Karda compiler observations, including the final unpublished generation, have identical pretty UPLC SHA256 `a02d0871ccba524abbdba0d81d22db105bc0ae8a1e61e8df2999832b05414455`. All five Cardalog observations have identical pretty UPLC SHA256 `aedee4ac06c637d23ba329d2babee669660c8c201a9a5aecc493e57be5323504`. Compiler observation provenance: `astra-rp01-r5-r3-{d2a28d,7ab215}-compiler-hashes.json`.
6. The two archive closure markers and all four executable hashes each verify against the retained binaries. Old tree `48472afbb0a2175fdd04488d6cc700d3a565545f` and current tree `9ca6a8dd39f0178f5d602a77e3496ab2ecae7f88` differ only in the installed R1 API test fixture canonical-path correction. This does not qualify a runtime gate.
7. `test/family/live_d123_composition_seam.ml` (original lines417–439) maps contained execution failures and signals to `Actual_execution_error`, with no retained reason. Normal process exits take the accept/reject branch. Therefore these two failures came through the process-error/signal branch, not an observed FE acceptance versus rejection mismatch. Which precise contained failure or signal occurred is unknown.
8. The harness deletes the evaluator temporary input and discards its argv, status and streams. D2 snapshot bundles retain compiler subprocesses only. The requested original failing evaluator argv/cwd/status/stdout/stderr are not recoverable from these retained bundles. Do not invent them. Known source template is `[resolved_pluc, "--timeout", "15", "--arg", frozen_context_bytes, temporary_input_path]`, cwd `Sys.getcwd()`, wall20s, TERM grace0.25s, KILL grace0.5s. The resolved executable is evidenced elsewhere as `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, version `pluc version 0.2.0`; the exact failed invocation's temporary path and terminal result are lost.
9. Cardalog r4b-1-1 records a separate validated-flat failure `posix_spawn(/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc): No such process`. This proves a process failure occurred in the run, but does not prove that it caused the two discarded evaluator failures. Completed Karda1/1 and1/8 and Cardalog1/8 pairs have identical artifact bytes and vector actual/cost/serialization data. Cardalog1/1 has18 serialization-diagnostic differences. Evidence: `astra-rp01-r5-r3-predecessor-differences.json`. No map byte difference was found in these completed pairs. This is read-only diagnosis, not a substitute for R5.seal.

## Committed repair

Private harness only: optional evaluator observation retention writes exact argv/cwd/input UPLC/process status or contained failure kind/message/stdout/stderr under the existing retained generation observation directory. Temporary evaluator files still clean up. Outcome classification and production APIs are unchanged. Three tests cover successful observation, signal failure without rejection conversion, and missing program failure. Existing expected assertions and test indexes0–28 stay unchanged. Archive and Make Dune commands use `-j 1`; OUnit remains sequential. New small driver target: `make test-live-d123-observation`.

## Scheduling and validation

The initial readiness notice is in `astra-rp01-r5-r3-progress.md`. The controller subsequently granted the small-test slot for the three diagnostic controls and four retained-vector replays only. The grant expressly prohibited full40/archive rebuilds without a further full40 grant. Fresh process snapshots before controls, before replay, and after both checks confirm no conflicting Dune/D123 gate and no surviving owned test/replay descendants. No signals were sent. Slot release is recorded as `RELEASED` in progress.md. No archive rebuild or full40 run occurred.

Local commit: `634bd36de5029b98cbe6b075ee955a8afb0507e2` — `test(family): retain exact evaluator process failure evidence`. Worktree clean after commit. Changed files: Makefile, test/family/live_d123_composition_seam.ml, test/family/test_live_d123_composition.ml. `git diff --check` passed. The original reviewed production source/API remains unchanged; no frontend code/tests/examples or frozen evidence were edited. Controller independent review of this new private harness patch remains pending; no redundant reviewer was launched.

Exact validation commands, run from `/Users/angerman/Projects/zw3rk/cabol-rp01-astra-20260908`:

```sh
timeout --kill-after=10s 180 /bin/bash -o pipefail -c 'make test-live-d123-observation 2>&1 | tee /private/tmp/cabol-completion-20260908/astra-rp01-r5-r3-observation-tests.log'
```

Exit0. Dune-j1; sequential OUnit. Three selected controls passed in0.72s;32 enumerated,29 skipped. Positive control retains successful exact argv/cwd/status/stdout/stderr/input; signal control retains failure even when stdout contains a unit, still returns Actual_execution_error; missing-program control retains contained failure kind/message and empty streams, still returns Actual_tool_unavailable. Temporary evaluator input paths are removed after retention. The target builds only the private composition executable, with no archive closure build.

```sh
timeout --kill-after=10s 120 /bin/bash -o pipefail -c 'python3 /private/tmp/cabol-completion-20260908/astra-rp01-r5-r3-replay.py 2>&1 | tee /private/tmp/cabol-completion-20260908/astra-rp01-r5-r3-replay.log'
```

Exit0. Four sequential real PluC invocations each bounded20s (inner pluc timeout15s), reusing the exact retained UPLC and context bytes. This fresh replay uses Python subprocess capture, not the OCaml contained runner; the private controls exercise that runner. It proves these retained program/context pairs now evaluate as expected, not that the historical lost invocation or a full R5 generation succeeded.

| Vector | Status | Exact stdout | Stderr |
|---|---|---|---|
| abi-always-accept-wrong-known-purpose | exit1 | empty | Located `Evaluation error: Encountered error term` |
| fc00-accept | exit0 | `(program 1.1.0 (con unit ()))` plus LF | `({cpu: 6869246 \| mem: 19457})` plus LF |
| abi-nft-mint-one-shot-malformed-outer-scriptcontext | exit1 | empty | `Type mismatch: unConstrData((B #626164)) failed: expected Constr, got non-tagged data` plus LF |
| fc04-accept | exit0 | `(program 1.1.0 (con unit ()))` plus LF | `({cpu: 16014388 \| mem: 63504})` plus LF |

Exact argv arrays (including the complete context argument), cwd, status, stdout/stderr and input SHA256 are in `astra-rp01-r5-r3-replay-results.json`. Individual input bytes, stdout, stderr, observation.json and tool-version stdout/stderr are under `astra-rp01-r5-r3-replay/`. The Karda rejection stderr starts with the replay input path and `:14:76:`; the full text is retained there. Evaluator path `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, reported version `pluc version 0.2.0`. Replay cwd is the RP01 worktree root. None of these new paths or terminal results is claimed as the lost historical invocation.

## Decision and smallest next check

The bounded diagnosis/diagnostic-repair slice is complete. No FE dependency is established: the old failure classification follows the contained process-error/signal branch; all generations have identical UPLC; both named vectors and positive controls now replay correctly. The precise original contained failure remains unknown because the old harness discarded it. The separate retained ESRCH spawn failure is corroborating process evidence, not proof of that missing cause. No stale binary/UPLC discrepancy was found in the inspected retained closure and snapshot records.

Original source/API APPROVE and installed R1 / D2 50/50 / D3 27/27 remain valid for their reviewed scope. R5 remains OPEN. Neither a new candidate focused1/1,1/8,8/8 R5 gate nor all40 is qualified. Those checks were skipped because the explicit granted slot forbids archive rebuild/full40 without further grant. After controller review and the further scheduling grant, the smallest next runtime check is `timeout --kill-after=30s 1800 make test-live-d123-composition-focused`, which uses Dune-j1 and sequential OUnit and now retains evaluator failure details. Full40 must wait for focused passes and the further explicit grant. No maps, goldens, R5 rules, timeout assertions, PREP_CEK, Wave6 or promotion status were changed.

Progress/checkpoint and reproducible evidence are preserved in the existing campaign temporary directory. The final-message output is separate: `astra-rp01-r5-r3-final.md`.
