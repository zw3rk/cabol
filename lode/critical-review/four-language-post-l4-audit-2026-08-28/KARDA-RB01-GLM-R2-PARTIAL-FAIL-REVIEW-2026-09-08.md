# Karda RB-01 GLM R2 partial-run review — FAIL

**Review date:** 2026-09-08 KST  
**Reviewer:** Karda lane middle-manager  
**Verdict:** **FAIL — incomplete GLM result; do not replay**

## Exact scope

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-rb01-bounds-20260908`
- Branch: `family/karda-rb01-bounds-20260908`
- Exact dispatch base: `67f29c2ceab2b6ab9a384c1d5921d91c0e4fd6fe`
- Approved shared bounds dependency: original `4099a380d6976b06dee696b1ac0459937d65beb7`, present through the controller-composed base.
- Exact reviewed tip: `7294cfd60c85435ccc7a62afee49351bff78bf51`
- Ordered range: `67f29c2ceab2b6ab9a384c1d5921d91c0e4fd6fe..7294cfd60c85435ccc7a62afee49351bff78bf51`
- Commit: `7294cfd60 test(karda): RED enrolled bounds and purpose matrix`
- Work order: `/private/tmp/cabol-completion-20260908/karda/WO-KARDA-RB01-BOUNDS-PURPOSE-R1.md`, SHA-256 `257b02e46640502ca539bca84efa837fe8c0fba6d36521f6dab2f805bdfc88bc9b`.

The reviewed tip is clean. `git status --porcelain=v2` printed nothing. No process remains in the GLM process group.

## Dispatch and transport result

The first preflight invocation stopped before ZCode because the bounded wrapper detected that the pipeline PGID equalled its own PGID. It made no repository change and was not a model run.

The real retry used `/bin/bash` with job control in the same shell. Liveness inspection established wrapper PGID 349, timeout PID/PGID 363, ZCode PID 401, and descendant PID 1871 in the same bounded process group. The 1800-second outer bound expired with exit 124. The process group was then fully reaped; a post-run `ps` query for PID/PGID 363 printed nothing.

The complete GLM log records two retryable `AI_APICallError: Bad Gateway` responses from `https://api.z.ai/api/anthropic/v1/messages`. Both have HTTP status 502 and `proxy-status: esa; error=http_response_incomplete; detail=inner_error`. The model created and committed only the RED suite before the bounded run expired. It did not create a GREEN production commit or a handoff.

Transport evidence:

- `/private/tmp/cabol-completion-20260908/karda/glm-rb01-r2/karda-rb01-r2.log`, SHA-256 `0bb9f95501a86f9591933a6e9c2cb8287e587987685db59e702180d18122bc9b`.
- `/private/tmp/cabol-completion-20260908/karda/glm-rb01-r2/karda-rb01-r2.meta.env`, SHA-256 `3850c76d8aa3cad879c828da24a085b5affc4f7c7b07a671c0a6e74e04b8e8a2`.
- The outer timeout prevented the wrapper from appending normal end metadata. The observed terminal facts were `GLM_DISPATCH_EXIT=124` and `GLM_END_TIP=7294cfd60c85435ccc7a62afee49351bff78bf51`.

No further GLM retry is authorized on the unchanged HTTP 502 state. A distinct successful transport canary or explicit controller direction is required first. Direct Sol FE authorization is pending.

## Diff and ACL

The only changes are within the Karda test ACL:

```text
M  test/karda/dune                              (+19)
A  test/karda/test_enrolled_bounds_purpose.ml  (+1232)
```

`git diff --check 67f29c2ceab2b6ab9a384c1d5921d91c0e4fd6fe..7294cfd60c85435ccc7a62afee49351bff78bf51` passes. The commit message has no generated-by, assisted-by, co-author, or similar trailer.

## Independent verification

1. `timeout --kill-after=30s 600s nix develop /Users/angerman/Projects/zw3rk/cabol -c dune build ./test/karda/test_enrolled_bounds_purpose.exe`
   - Exit 0.

2. Mandatory `glm-review-prep.sh` with the focused installed/pluc suite:

   ```text
   timeout --kill-after=30s 1200s nix develop /Users/angerman/Projects/zw3rk/cabol -c dune exec ./test/karda/test_enrolled_bounds_purpose.exe
   ```

   - Exit 1.
   - 13 cases tried; 5 failures; 0 errors; 0 timeouts.
   - The installed retained UPLC accepted the intended missing-bound negatives:
     - FC01 Claim: `S+1` needed signer only at position 9 accepted.
     - FC05 Claim: `O+1` sufficient payment only at output 9 accepted.
     - FC04: `I+1` authority last accepted.
     - FC04: `P+1` current policy last accepted.
   - The counter test also failed because the preceding signatory test exits on its first failed case and never increments its counter.
   - Full output: `/private/tmp/cabol-completion-20260908/karda/glm-rb01-r2/focused-test.log`, SHA-256 `cf9f8803d610fc85bd67529f9b0cbdd79ee29c6a564faa1fe1a106ac812c7f57`.
   - Generated review-prep dossier: `/private/tmp/cabol-completion-20260908/karda/glm-rb01-r2/karda-rb01-r2-review.md`.

3. `timeout --kill-after=30s 1200s nix develop /Users/angerman/Projects/zw3rk/cabol -c make test-karda`
   - Exact exit 2.
   - The new suite has the same 13 tried / 5 failed result. Pre-existing suites shown in the run remain green, but the aggregate gate fails.
   - Full exact-exit log: `/private/tmp/cabol-completion-20260908/karda/glm-rb01-r2/make-test-karda-exact.log`.

The remaining required WO gates were not run because the required GREEN commit does not exist and the focused/full Karda gates already fail. This review does not claim examples, install, findlib, or family portfolio readiness.

## Review findings

### BLOCKER — no implementation or GREEN commit

The work order requires a second commit, `fix(karda): consume sealed enrolled route bounds`, route-to-strict-wrapper evidence, the complete dynamic matrix, and all bounded gates. Tip `7294cfd60` contains test changes only. Replaying this range would make Karda red without implementing RB-01.

### HIGH — the RED counter has a latent 53-versus-52 contradiction

`test_fc05_outputs` adds four Claim executions to `output_count`, then increments the same counter for the separate Cancel control (lines 791–811). `test_counters` calculates:

```text
bound_walks = signatory_count + output_count + input_count + policy_count
            = 40 + 5 + 4 + 4
            = 53
```

It then asserts `bound_walks = 52` at line 1192. The work order correctly defines 52 bound-walk assertions **plus** the FC05 Cancel branch control. Once the production fix lets every preceding matrix finish, this test must fail with 53 versus 52. The repair must track the Cancel control separately or exclude it from `bound_walks`; it must retain the five-output assertion and the independent Cancel execution.

### MEDIUM — source-mutant diagnostics are not pinned to the incompatible operation

The test accepts any exit-2 JSON whose code begins `KARD-E`; it does not assert the diagnostic span or a purpose-specific code. A temporary independent reproduction showed:

```text
FC00 additive Minting header: KARD-E2512 at line 3, `redeemer: _`
FC04 additive Spending header: KARD-E2304 at line 21, `authority_once`
FC07 Spending→Minting token:   KARD-E2610 at line 7, `s`datum`
```

All three builds produced no artifacts. These diagnostics can be valid downstream type/lowering consequences of the changed purpose, but the committed test does not prove that relationship or protect its location. The WO requires one located diagnostic at the incompatible source operation. The repair must assert the expected code/span or otherwise prove that the diagnosed operation is the purpose-dependent operation introduced or invalidated by the mutant.

### MEDIUM — no-op helper controls swallow every exception

`expect_refusal` treats any exception as success. It does not distinguish the intended no-op assertion from an unrelated exception. The control should accept only the helper's expected refusal and fail on unexpected exceptions.

## Dependencies and disposition

- Do not replay `7294cfd60` into the controller or declare RB-01 complete.
- Preserve the RED as recoverable partial work in the isolated branch.
- A future authorized repair must start from this exact clean tip or replace the RED coherently, correct the 53-versus-52 count, tighten mutant/no-op controls, add the production GREEN commit, and run every required bounded gate.
- The later Karda CPS-span composition remains held. It must preserve all strict wrappers and rerun both the RB-01 focused suite and the CPS-span suite after RB-01 has a reviewed GREEN head.
- No push was made. No controller file was changed.

