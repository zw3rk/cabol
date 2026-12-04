**APPROVE — C03-FINAL-01 repair and current-root benign local mock harness composition.**

No blocking finding remains in this focused re-review. C03-FINAL-01 is resolved at `25ffc22723715f003a73d6d9fb0b64dc4a07c0a6`, clean in `/Users/angerman/Projects/zw3rk/cabol-c03-final-composition-20260908`. This decision covers the process-observation repair and its integration into the previously reviewed local C03 harness. It gives no product, source-language, generated-artifact, L4, Wave 6 or PREP_CEK qualification.

The review was independent and bounded. I read root CLAUDE rules, the preserved [C03-FINAL-COMPOSITION-ASTRA-REVIEW.md](C03-FINAL-COMPOSITION-ASTRA-REVIEW.md), and C03-TB-01 in the candidate's APPROVAL-PACKET. The earlier REQUEST CHANGES remains valid for its original candidate: both original full suites were GREEN, but their successful paths did not exercise failed cleanup observations. This report closes that specific finding on the repaired candidate; it does not reinterpret the earlier result.

**Candidate and integration evidence.** Merge `b6a43a846740874643334f2e34ccaa215bb014a2` has exactly the supplied parents: current root base `a93519e7225a216e6324bf9361ac9c598411105e` and original C03 `e2929ed73d408aecff15b08555412aca5f7e6c1e`. The subsequent history contains RED `ff7a2837df55525f99b9a8e56e64d4e06a5e0ed2`, GREEN `0dbdff0f174b26e81e9646b0b904f2c4260ba9d0`, and final assertion `25ffc227…` in order.

The complete repair diff `git diff --no-ext-diff b6a43a846 25ffc227` has SHA-256 `7b2f9da055036d03efe1e6bed015b07db64cd1a29d0bf255d43589e3edc61fe4`. It changes five files: Makefile, the shared cleanup helper, the imported observation fixture, the new observation regression, and the existing cleanup regression. It contains no product compiler, product test or example change.

I compared all 57 previously tracked files under the local harness, lane skill, m3 scripts and m4 scripts against original `e2929ed73`. Only the shared cleanup helper and its existing cleanup regression differ; the new fixture and regression are additions. The launcher driver, post-mock test, registration test, runtime guard, dispatchers, bounded manager, installer/client plumbing, scanner and authoritative template retain their original bytes. Current-root Makefile composition adds the recorded sequential OUnit/small Dune scheduling; the C03 repair adds only the new mock prerequisite and target. Inherited product changes from the root base were not reviewed or qualified. Details are retained in [source-and-syntax-verification.json](c03-final01-independent-review-evidence/source-and-syntax-verification.json).

**Why C03-FINAL-01 is closed.**

- At `scripts/test/family/glm_test_process_cleanup.sh:11`, the complete `ps` snapshot is captured and its status checked before parsing. A live group returns 0; a successfully observed absent or zombie-only group returns 1; a failed `ps` observation returns 2. Empty or partial output from failed `ps` cannot become absence, including when callers suppress errexit through `if` or `||`.
- At line 101, the pidfile check explicitly rejects failed full-table observations. It no longer treats a failed selected-PID query as successful absence. A successful full snapshot is sufficient for absence; a live PID is rejected without signalling it. Parser statuses other than the normal no-match status also fail the check.
- At line 131, every group observation in drain distinguishes absence from error. `observation_failed` survives later successful snapshots and resets of the per-poll liveness flag. The final return includes that persistent failure. The final observation also rejects errors directly.
- TERM and KILL remain gated by both observed liveness and the existing generation identity check. The wait at line 204 is reached only after an actual absent result, never after an observation error or a live unknown generation. A later successful absence can safely permit the existing child wait while the earlier error still makes drain fail.
- The unchanged actual launcher EXIT cleanup captures drain status, accumulates pidfile failure, retains the workdir on either error and returns failure when the original exit was 0. The new regression extracts that function from the real driver; it does not substitute an independently maintained cleanup implementation. With retention explicitly disabled, successful absence removes the test workdir, while ps status 1, status 2 and transient failure each produce exit 1 and retain it.

The supplied reviewer fixture is imported byte-for-byte, SHA-256 `b4fab4c850df45d63a360ca8ef14ed594231c9299ed8c74c754ae0445f69920a`. Its retained RED helper log has the expected four failing negative assertions and successful absence controls. Current runs pass those paired controls. The final three-line addition to `test_glm_test_process_cleanup.sh:80` requires exactly the observed-absent status, strengthening the existing final cleanup check. Owned-descendant termination, unrelated-generation survival and reused-identity rejection remain unchanged and pass.

**Approved budgets and existing assertions remain intact.** I reconstructed the launcher source diff against `bb73923ab`: it matches the exact C03-TB-01 four-edit patch, SHA-256 `762b3cb4e98a84f0427071c180bf01b03777618181829d5710548bffe866a351`. Reversing those budget substitutions reproduces the earlier launcher file. The success/aggregate inner budgets remain 15 seconds, with 45-second outer bounds. The source suite wrapper remains `timeout --kill-after=15s 600`; the new observation target is `timeout --kill-after=5s 30`. The three stubborn cases, nine signal cases, post-mock normal release/forced timeout, registration controls, lane results, ownership, metadata and residue assertions are preserved.

**Both complete selected-shell results were independently verified from retained evidence.** These are controller-recorded executions at the exact final HEAD, not full-suite executions performed by this reviewer:

```bash
GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 \
  timeout --kill-after=30s 900s make GLM_TEST_BASH=bash test-glm-four-launchers
GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 \
  timeout --kill-after=30s 900s make GLM_TEST_BASH=/bin/bash test-glm-four-launchers
```

| Selected shell | Exit | Recorded monotonic elapsed | Verified log SHA-256 |
|---|---:|---:|---|
| Bash 5 | 0 | 118.6283 s | `b866cc555920867e55dbfcc73f5ccc7fc85b88a49b4e1fac6ea04a0a5e7525b2` |
| Bash 3 | 0 | 114.6495 s | `15aa64ad57bf470b888c411af345108f9a147cbb9c2fd02ad2a2de1eee508b68` |

The input is [c03-final01-full-shell-results.json](c03-final01-full-shell-results.json). Both log hashes match. Each log contains both diagnostic passes, registration 0/0/1, post-mock 0/124, all four observation modes with expected caller exits, and full launcher PASS. Each retained launcher tree contains all 56 lane results: 12 stubborn exits of 124, 36 signal exits of 143, four success exits of 0, and aggregate AdaBasic 1 with the other three lanes 0. All 112 results match. Phase order reaches every required case and the final aggregate result. Success metadata matches lane, task, branch, base and controller/worktree identity.

The four post-mock cases retain matching owner/child/command tokens, running-owner state, command status 0, entered/completed markers and expected final status. Their successful saved process snapshots show no non-zombie member of the recorded writer groups. `armed` records actual Bash 3.2.57 and 5.2.37 execution. Registration artifacts confirm both injected conditions. The retained observation callers contain the exact extracted current cleanup function and the required failure diagnostics and workdir retention.

Verified launcher workdirs are `glm-four-launchers.7XtLH2` (Bash 5) and `glm-four-launchers.j39ZKJ` (Bash 3); post-mock workdirs are `glm-post-mock.3lxcZF` and `glm-post-mock.MgXQbn`. All 12 resolved retained paths, complete lane outcomes, phase traces and 752 retained file hashes are in [identity-and-log-verification.json](c03-final01-independent-review-evidence/identity-and-log-verification.json). Its verifier was adapted from the preserved prior verifier after inspection, with this HEAD, manifests and the new observation evidence checked explicitly.

At `2026-09-08T02:45:26.790656+00:00`, a successful read-only full process snapshot was compared with those 12 workdirs, 125 distinct pidfile numbers (including the synthetic fixture PID), eight owner/child start identities and four post-mock writer groups. There were no path matches, identity matches or numeric matches requiring attribution, and no writer-lock or retired-lock residue. The census sent no signals. This is evidence of absence at that observation time, not a universal cleanup proof.

**Fresh reviewer checks passed at the exact candidate.** I ran the following sequentially for `/bin/bash` (3.2.57) and the Nix Bash executable (5.2.37), preserving logs and using an ad hoc 120-second command bound:

```bash
GLM_TEST_KEEP_WORKDIR=1 timeout --kill-after=5s 120s "$shell" \
  scripts/test/family/test_glm_cleanup_observation.sh
GLM_TEST_KEEP_WORKDIR=1 timeout --kill-after=5s 120s "$shell" \
  scripts/test/family/test_glm_test_process_cleanup.sh
```

| Fresh check | Bash 3 exit / elapsed | Bash 5 exit / elapsed |
|---|---|---|
| Observation and actual cleanup retention | 0 / 8.00 s | 0 / 12.45 s |
| Owned cleanup, unrelated generation and stale identity | 0 / 11.36 s | 0 / 13.46 s |

Exact executable paths, commands, HEAD, environment, monotonic runner elapsed and log hashes are in [fresh-paired-results.json](c03-final01-independent-review-evidence/fresh-paired-results.json). These reviewer elapsed values include the runner's final HEAD capture, not filesystem timestamps. The existing cleanup regression removes its temporary worker trees through its normal trap; the new observation workdirs and all reviewer logs are retained.

I also ran a separate shell-function-only [conditional probe](c03-final01-independent-review-evidence/probe_conditional_observation.sh) with `timeout --kill-after=5s 120s` under each shell. It passed 44 checks per shell: live, absent, zombie-only, ps status 1, ps status 2 and partial-output failure through both `if` and `||`; persistent errors; a live unknown identity; and transient failure at each of the six baseline drain observation positions. Inert signal/wait controls verify zero signals to unknown identities, zero waits after failed observations, and persistent failure despite subsequent absence. Both exits are 0, with monotonic elapsed 9.89/14.04 seconds. Commands and hashes are in [conditional-results.json](c03-final01-independent-review-evidence/conditional-results.json).

`/bin/bash -n` and Bash 5 `-n` passed for all four changed shell files. `git diff --check b6a43a846 25ffc227` passed. No new defect warranted repeating the complete suites; the exact-head retained full results and fresh focused checks cover this repair and composition.

**Earlier timing evidence remains limited.** I inspected [c03-final01-paired-results.json](c03-final01-paired-results.json), its four PASS logs, and [c03-final01-cleanup-command120-results.json](c03-final01-cleanup-command120-results.json). The first paired manifest does not itself carry a HEAD field, so it remains supporting paired evidence; the later cleanup retry explicitly records final HEAD and exits 0 at 12.7308/13.0198 seconds. Its outer bound changed only the ad hoc invocation. No source or internal poll budget changed.

The earlier final 30-second repeats remain exit 124 at 30.2944/30.6365 seconds, with no PASS marker. They remain inconclusive, including the supplied host-load context of approximately 177. I do not infer a root cause or turn these into passes. Input manifest/log hashes are retained in [supplied-small-checks-verification.json](c03-final01-independent-review-evidence/supplied-small-checks-verification.json). No duration in this review was derived from mtime, and no timing result qualifies arbitrary host load.

No repository edit, commit, installation, provider dispatch, nested agent or push was performed. Only the requested external report and local review evidence were written. The fresh lifecycle regression used its existing controlled mock-process signals; the independent observation probe and retained-process census sent no real signals. The decision is **APPROVE for C03-FINAL-01 and benign current-root local harness composition only**. All separate product, API, artifact and programme approval limits remain in force.
