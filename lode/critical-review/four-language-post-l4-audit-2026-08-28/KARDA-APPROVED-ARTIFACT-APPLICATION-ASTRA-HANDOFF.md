# Karda approved artifact-test application

Candidate: `c74fed19dcd48ad145ebf5783a1280f3206d5692`, clean isolated branch `family/karda-astra-completion-20260908` in `/Users/angerman/Projects/zw3rk/cabol-karda-astra-completion-20260908`.
Base: `d87afcd8a93f3bd2fa491f4552bb9830818d5b9a`.

Applied only the exact supervisor-approved K-ARTIFACT-TEST-01 patch, recorded in root APPROVAL-PACKET before application. Verified proposal SHA256 `7abe1c0fa5a89f16b60684ca3d874f5b419ad12fbb237515dfc60ac9e82bc9db` and detailed report SHA256 `5aa29d6a022752d9c33b6c794ccdf70f915e8c3a68cc7a8c80e9d1ddd8752aef`. `git apply --check` and application succeeded. Independently applied the proposal to copied baseline files and compared every resulting byte to the committed files; all three agree. The git-generated diff has SHA256 `a46ad3796281caaab6ac7cee433afd925f3ae679d08740a34c97856a71a4a7d3`; its file ordering/index/context headers differ from the supplied proposal serialization, but resulting content is exact.

## Scope

- public_compile_profile_suite.ml: canonical FC01 fingerprint `44ca78bfd268c821ccefc94bb54d33a2` → `94e5e4e27c1001c096142070db3049f7`; mutant fingerprint `7bef4f938c98bfefce0b12ff36f5f3e6` → `9ba2af46adf01bbb20cc83434e9ff0d6`.
- audit_fc05.json.golden and audit_fc05.text.golden: map byte size and corresponding ceiling actual, each `8767` → `8795`.

All semantic mutation assertions, other observations, limits (including map ceiling 11000), statuses, source-map checks and other goldens remain unchanged. No production or API pin edits. Commit has no attribution trailers. `git diff --check` passes; final tracked status is clean.

## Focused verification on committed candidate

All commands ran in the candidate worktree, using the existing Nix-provided tools. No full install or heavy gate ran.

1. `timeout 180 dune build -j1 test/karda/test_public_compile_profile.exe test/karda/test_audit_plan.exe` — exit 0, 2.307 s.
2. `OUNIT_RUNNER=sequential timeout 180 _build/default/test/karda/test_public_compile_profile.exe -runner sequential -only-test 'karda-public-compile-profile:15:source mutation changes the public artifact'` — exit 0, one selected pass / 25 skipped, 0.324 s. The existing semantic mutation and evaluation assertions run unchanged.
3. `OUNIT_RUNNER=sequential timeout 180 _build/default/test/karda/test_audit_plan.exe -runner sequential -only-test 'audit-plan:2:FC05'` — exit 0, one selected pass / five skipped, 0.111 s. Both exact JSON and text renderer goldens are checked by this case.

Raw stdout, stderr, exact argv/cwd/exit/duration JSON, native binary hashes, installed CLI target hash, source hashes, final head/status and independent exact-application comparison are retained under `/private/tmp/cabol-completion-20260908/karda-artifact-approved-application/`. Previously retained RED/full-gate evidence and all proposal measurements remain untouched; no new RED rerun was needed for this exact approved test-only migration.

## Review and qualification limits

Ready for independent review of the exact three-file test change and the retained source/artifact/API evidence. Full Karda plus wrappers is still pending its serialized controller slot. These two selected passes do not qualify the whole lane, final D123, PREP_CEK, Wave 6 or published artifacts.

The original proposal records unchanged 34-unit inventory, 29 MLI/Dune files and complete inferred interfaces, but two changed actual self CRCs: Fc05_cps `87ee8251e9d7adb97be0d8be5325e0bf` → `641d631b29343921087a0047a2f8c267`; Smoke `14dc3d1d4c509916909876bfb5a362ea` → `61900a4748c1dd1b64b5caf3d340773a`. These are retained evidence requiring distinct review; this application does not assert raw CMI or old-client binary compatibility. No API oracle change is included.

## Final serialized gate follow-up

Controller granted the full slot after PasCard completed. Frozen candidate remains clean `c74fed19dcd48ad145ebf5783a1280f3206d5692`; no source/test edits occurred.

- `timeout --kill-after=30s 900s make test-karda` — exit 0 in 62.743504 seconds. The Make recipe runs `OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force`. All 44 visible OUnit summaries pass, totaling 875 reported cases without skips.
- The suite includes both 26-case public-profile and WO-named L4 executions, plus the one-case L4 executable wrapper. That wrapper additionally captures and requires success from another full 26-case L4 subprocess. This nested run is not included in the 875 visible count; these totals are executions, not unique assertions. Public publication suite passes 18/18.
- RB-01 passes 13/13: installed/direct identities 10; signatory 40; output/input/policy four each; policy-inner one; noninterference four; purpose positives 10; wrong-purpose rejections 50; diagnosed mutants 10/compiled mutants zero; bound walks 52.
- `timeout --kill-after=30s 900s make test-karda-examples` — exit 0 in 5.091269 seconds. This target is not covered by `test-karda`; all five existing examples compiled (shared_paid_to, shared_signer, shared_signer_count, shared_valid_from, vault_s3_cancel). Existing structural warnings remain visible in the retained log; every compile reports success.

Evidence: `karda-artifact-approved-application/full-gate/` retains start/result JSON, merged full and example logs, exact census, all 43 available per-suite OUnit logs (shared suite name means wrapper runs share the same log name), hashes for 46 present native test/CLI executables, final head/status and log hashes, and copies/hashes of all five emitted example UPLC files. `dune.log` records the final example invocation, not the prior full gate. The full gate command and output are retained separately.

The heavy slot was released immediately after both commands completed. Independent artifact/API evidence review remains separate; the successful gate does not erase or approve the two documented self-CRC changes, nor authorize publication artifacts, PREP_CEK or Wave 6.
