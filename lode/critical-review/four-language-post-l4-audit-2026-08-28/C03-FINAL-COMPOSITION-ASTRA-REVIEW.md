**REQUEST CHANGES — final scoped C03 local harness composition.**

Exact candidate: `e2929ed73d408aecff15b08555412aca5f7e6c1e`, clean in `/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908`. Reviewed the complete C03 delta against controller parent `9afe6a345d2dc3d1d8c78a83767ed1688b8d63ed`: 112 files, 6,335 insertions and 715 deletions. SHA-256 of `git diff --no-ext-diff 9afe6a345 e2929ed73` is `44ffa62c2b58565c9556a08343938964205a798797b132665abddfa6f438ea84`.

One medium-priority local test-harness defect remains. Both controller-observed full selected-shell suites are GREEN and their evidence is verified. The defect below concerns an observation-failure branch that those successful runs do not exercise. No attributable live writer or lock was found in their retained identities.

**Finding C03-FINAL-01, P2: failed process observations can satisfy the shared cleanup checks.** The primary location is [glm_test_process_cleanup.sh:13](/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908/scripts/test/family/glm_test_process_cleanup.sh:13). Its all-process `ps` pipeline returns nonzero both when no group member matches and when process enumeration fails. `glm_test_cleanup_drain` treats both outcomes as “group absent,” including its final check at [line 163](/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908/scripts/test/family/glm_test_process_cleanup.sh:163). It therefore returns 0 after failed observations without proving the registered group drained.

The pidfile check at [line 103](/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908/scripts/test/family/glm_test_process_cleanup.sh:103) has the same ambiguity. Its failed `ps` assignment does not stop the function when invoked through `if` or `||`; an empty `stat` then returns success. These are actual caller contexts. The four-launcher EXIT cleanup uses `set +e` for drain and `||` for the pidfile check at [test_glm_four_launchers.sh:19](/Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908/scripts/test/family/test_glm_four_launchers.sh:19). With retention disabled, a zero original status plus these false-success cleanup results permits workdir removal and exit 0 despite an unverified process state. The shared helper also serves the lane-dispatch, installer and installed-client tests.

This is a bounded local harness correctness finding. It does not establish that a process escaped any retained GREEN run, and it is not a proposed root cause for the historical aggregate or timing failures.

I reproduced the branch using only shell-function mocks and a synthetic registration. `ps` was mocked; `kill` and `wait` were replaced with inert review controls. No writer, provider, or process group was launched or signalled by the probe. Both actual interpreters gave the same results:

| Observation control | Drain result | Pidfile result | Required result |
|---|---:|---:|---|
| Successful empty process table; selected PID absent | 0 | 0 | Success |
| All observations fail with status 1 | 0 | 0 | Failure |
| All observations fail with status 2 | 0 | 0 | Failure |

Each probe exits 1 with four failed negative assertions. The positive selected-PID control returns the usual `ps -p` status 1 for an absent PID. The finding therefore does **not** call for treating every `ps -p` status 1 as an error. A successful full process-table observation can distinguish valid absence from an unreadable process table.

Exact reproduction, from the candidate worktree:

```bash
timeout --kill-after=2s 10s /bin/bash \
  /private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/probe_cleanup_observation.sh \
  /Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908 \
  /private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence

timeout --kill-after=2s 10s bash \
  /private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/probe_cleanup_observation.sh \
  /Users/angerman/Projects/zw3rk/cabol-c03-diagnostics-20260908 \
  /private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence
```

Saved commands, exits and log hashes: [cleanup-observation-results.json](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/cleanup-observation-results.json). Raw results: [Bash 3](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/cleanup-observation-bash3.log), [Bash 5](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/cleanup-observation-bash5.log).

The required repair is small: preserve process-observation errors through drain and pidfile checks; return failure with a diagnostic and retain the workdir when absence cannot be established. Keep identity checks and refusal to signal an unknown generation. Add paired successful-absence and failed-observation regressions under both shells. Preserve all current exit, ownership, lock, residue, stubborn, signal and post-mock assertions. The registration unreadable test currently injects failure only into the first registration-time `ps -o pgid= -p ...` call; it does not cover the cleanup-time observations above. The post-mock test's explicit successful process-table snapshot is good and remains intact.

**The supplied approvals and composition history were checked.** Merge `692b3dd28bb47650b64c654fcb19464fffb2693c` has the specified controller parent and immutable candidate `5740e3a145d130177654bb39ffe5841c52bc4a91`. The approved scanner/template head `019902d8a4a2dc8d499f9a71c74b78348eb6192f` and post-mock repair head `bb73923ab17198f8905d08a49012bd172bfaa630` are ancestors of the final candidate.

I read current root CLAUDE's Astra and resource overrides, APPROVAL-PACKET C03-TB-01, `C03-R15-COMPOSITION-SCANNER-TEMPLATE-CLEARED-APPROVE-2026-09-08.md`, `c03-post-mock-independent-final-review.md`, and `C03-POST-MOCK-ASTRA-REPAIR.md`. I also checked the earlier scoped lifecycle/composition dispositions and retained evidence. Repository skill documents were reviewed as supporting artifacts; their historical provider instructions were not executed.

The four manual composition decisions remain as approved: Makefile retains the controller D03 targets and C03 targets; the two CardaLog WORK ORDERs retain current product/approval text with task-qualified paths; the newer H12 identity remains without a duplicate header. No `src/`, product `test/`, or `examples/` file changes in this C03 range.

The guard still validates exact linked worktree root, controller common repository, branch, task-qualified basename, full base commit/ancestry and cleanliness before launch. The runtime retains generation-token checks, the child launch handshake, child identity and drain checks, explicit stale recovery, and conventional signal/result handling. The later runtime change adds the cooperative-signal mask at normal EXIT retirement. Its normal-release 0 and forced-timeout 124 pair is unchanged at the final head.

The scanner and authoritative template are byte-identical to their approved `019902d8a` versions. Inspection and the fresh 44-test gate support the approved nonexecuting static-expansion, assignment-flow, bounded-start/matching-wait and template-identity behavior. This does not claim the scanner implements arbitrary shell execution semantics.

The installer, dispatcher, bounded manager, isolation test, installer test, installed-client test, and receipt installed-client plumbing were compared with the immutable candidate. Those scoped files remain byte-identical. The receipt script changes build its generated test-client module and supply the fresh installed stub directory; they do not change receipt rejection or identity expectations. Previous installer/client/isolation/receipt results remain supporting evidence at their original scope. I did not qualify the user's global installed skill or perform installation.

**C03-TB-01 was applied exactly.** The preserved proposed patch hashes to `762b3cb4e98a84f0427071c180bf01b03777618181829d5710548bffe866a351`. Reconstructing the unified source diff from `bb73923ab` to the final launcher test gives those exact patch bytes. Reversing only its four budget substitutions reproduces the preceding file byte-for-byte. The Makefile has only the separately approved recipe replacement in the final commit: `timeout --kill-after=15s 600` replaces `timeout 180`. The approval is recorded in root commit `961a03c26cb986d00c4a7a8b68063cc82b2af044` before application.

Success and aggregate inner budgets change 5→15 and outer budgets 15→45. Every other launcher-test byte remains unchanged by that commit. All three stubborn cases, nine signal cases, expected lane exits, success metadata checks, aggregate collection, and residue assertions remain. The older actual `glm-four-launchers.J51YvN/phases.txt` contains `SECONDS=178 CASE=signal-9:start`. This supports the global-suite budget rationale. Artifact mtimes were not used as phase durations, and no claim is made that the new limits qualify arbitrary host load.

**Both final full selected-shell results are valid retained GREEN evidence.** The root dossier manifest records clean head `e2929ed73d408aecff15b08555412aca5f7e6c1e` and exit 0 for both complete Make invocations:

```bash
GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 \
  timeout --kill-after=30s 900s make GLM_TEST_BASH=bash test-glm-four-launchers

GLM_TEST_KEEP_WORKDIR=1 GLM_TEST_TRACE_PHASES=1 \
  timeout --kill-after=30s 900s make GLM_TEST_BASH=/bin/bash test-glm-four-launchers
```

| Log | Verified SHA-256 |
|---|---|
| `c03-tb01-full-bash5.log` | `ce4bb1a66b382db11027ccdbc4fd5c806c56f0e334e142badeb532c9bce8315f` |
| `c03-tb01-full-bash3.log` | `0cbbca73d428a9c2ade060de3d74a19c8a230d251c6e81ccac2e2e7ea05af6b8` |

Each log contains both diagnostic passes, registration race/live/unreadable outcomes 0/0/1, registration PASS, post-mock 0/124 and PASS, and full four-launcher PASS. I checked the complete retained phase sequences and all 56 lane result files per shell: three four-lane stubborn cases, nine four-lane signal cases, success and aggregate. All 112 results match. Success metadata records exact lane, task, branch, base and controller identities. Post-mock artifacts have matching owner/child/command tokens, command status 0, running-owner state, entered/completed markers and expected results. The `armed` files verify actual Bash 3.2.57 and 5.2.37 guard execution. Registration artifacts prove both injected conditions. No focused source copy substitutes for these runs.

The full-run exit/head association is controller-recorded evidence in `C03-TB01-FULL-SHELL-RESULTS.json`; I independently verified that manifest against the clean candidate, hashes, source assertions and retained artifacts. I did not personally rerun these suites.

**The retained-identity census was read-only.** At `2026-09-08T02:01:08.395456+00:00`, a successful process snapshot was compared with ten retained workdirs, 124 distinct pidfile numbers, eight recorded owner/child start identities, and four post-mock writer groups. No attributable live process and no writer lock or retired-lock residue was found. One stale numeric PID, 16002, had been reused by an unrelated Astra task started at 10:56:17 local, after the full-suite manifest time of 10:54:43 local. Its command and identity did not belong to the retained tests. No process was signalled, including that reused PID.

The verified full-launcher workdirs are `glm-four-launchers.hjSkQX` for Bash 5 and `glm-four-launchers.ZvM72s` for Bash 3 under the manifest's temporary root. Post-mock workdirs are `glm-post-mock.lhyk0D` and `glm-post-mock.REXC0o`. All ten exact resolved paths, results, phase traces, hash checks and the census are preserved in [identity-and-log-verification.json](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/identity-and-log-verification.json). Census absence is an observation at that time, not a universal cleanup proof.

**Fresh lightweight checks completed:**

- `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60s make test-glm-dispatch-docs`: exit 0; 44 unit tests and the repository census passed.
- `GLM_TEST_TRACE_PHASES=1 timeout --kill-after=5s 60s make test-glm-test-diagnostics`: exit 0; both shells passed.
- `/bin/bash -n` and Bash 5.2 `-n` for all 32 changed shell files: all exit 0.
- `node --check scripts/test/family/fixtures/mock_fe_writer.cjs`: exit 0.
- `git diff --no-ext-diff --check 9afe6a345 e2929ed73`: exit 0.
- The independent cleanup-observation characterization above: RED, exit 1 under each shell.

Commands and outputs are in [lightweight-checks.log](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/lightweight-checks.log), [syntax-and-diff-check.json](/private/tmp/cabol-completion-20260908/c03-final-composition-review-evidence/syntax-and-diff-check.json), and the characterization logs. Byte-identity checks and prior evidence hashes are in `unchanged-scoped-source.json` and `retained-prior-evidence.json` in the same evidence directory.

The old isolation, installer, dispatch and installed-client gates were read from retained logs, not repeated or promoted to fresh final-head execution. The earlier isolation log has two PASS results; the earlier receipt gate has its installed API-boundary pass. Heavy installs, builds, full isolation/self-test gates and repeated launchers were not run because the user reserved that resource slot for AdaBasic. The missing proof for C03-FINAL-01 is a paired cleanup-observation regression; its exact current RED commands are above. After repair, the controller should also schedule the existing cleanup regression under both shells:

```bash
timeout --kill-after=5s 30s /bin/bash scripts/test/family/test_glm_test_process_cleanup.sh
timeout --kill-after=5s 30s bash scripts/test/family/test_glm_test_process_cleanup.sh
```

Then schedule the two complete selected-shell Make commands already recorded above on the new clean candidate before final review. These are next checks, not claimed passes. Keep the exact approved budgets and existing assertions.

No repository edit, commit, installation, process signal, real GLM/ZCode/zrun/Sol call, push, or delegated reviewer was performed. Only the requested external review artifacts and local characterization files were written. No automatic review service was invoked; the prior broad rejection was not retried or reframed. This review covers the supplied benign local C03 harness composition. It gives no automatic artifact, L4, Wave 6 or PREP_CEK qualification and requires no unrelated product compiler change.

Disposition: retain the verified GREEN evidence and existing scoped approvals, repair C03-FINAL-01, and return the new exact candidate with paired evidence for final C03 composition review.
