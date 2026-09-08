# C03 R15 unexplained Bash 3 launcher failure — bounded investigation — 2026-09-08

## Result

The nonzero is reproducible and represents a test-watchdog coordination defect. It is not evidence of a compiler or frontend failure.

At immutable candidate `5740e3a145d130177654bb39ffe5841c52bc4a91`, one authorized bounded `/bin/bash -x` run exited 1 because `run_success_case`'s 15-second outer `timeout` killed `dispatch-four-glm.sh`. `wait` returned 137 and the test emitted:

```text
success: expected success, got 137
```

All four guards dispatched and all four `MOCK_GLM_MODE=ok` logs existed. No `*.result.env` file had been harvested when the outer watchdog killed the launcher. The trace's preserved file times show manager PID files at epoch `1788825406/7`, the four mock output logs at `1788825412/13`, and the parent output at `1788825418`. Thus the mocks reached execution at the five-second per-lane boundary, and the 15-second parent bound expired while manager completion and result harvesting were still in progress.

The cleanup trap drained all 61 registered groups. Its final pidfile census found no live process. The trace workdir was intentionally preserved at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-four-launchers.Nx3bYS
```

Original evidence:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash3-investigation-trace-20260908.log
SHA-256 4dc8cc4257b08d92ebc5cca94e63d9dc405b3ad7698ab7d2bab8a10bb29f7fe9

/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash3-investigation-result-20260908.env
SHA-256 797175dfc8d4441977e07e8cc69fb2e8ff2561eb923eae061b02ecd547dd7056
```

## Bounded watchdog experiment

The authorized experiment changed only the success-case outer watchdog from 15 to 45 seconds. It retained:

- each lane's `GLM_LANE_TIMEOUT_SECONDS=5`;
- required launcher exit 0;
- all four required `EXIT=0` result files;
- all metadata identity assertions;
- all writer-lock and process-residue assertions.

The identical one-file diff first ran under Bash 3 in the composition worktree due a cwd interpretation error. During that run, root advanced the composition head in unrelated scanner files. The Bash 3 full gate passed with exit 0. I then restored only the changed launcher-test file from the composition's current head. Composition ended clean at exact `019902d8a4a2dc8d499f9a71c74b78348eb6192f`.

Bash 3 evidence:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash3-success-watchdog45.log
SHA-256 a56b8db8ecb152d05bf29510dbe679402745b6f08e12f9ba058ed4306a1284f3

/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash3-success-watchdog45.result
SHA-256 418a5c17f33c70e99b0cc0a07fce69191489cfedc94164bfa903785777c5bd4b
```

I created the distinct worktree requested for the repair:

```text
/Users/angerman/Projects/zw3rk/cabol-c03-launcher-watchdog-20260908
branch controller/c03-launcher-watchdog-20260908
base c56e6f78ba902b9ad54a6681e6e3f9cf09288c78
```

The required Bash 5 full gate did not reach the changed success case. It stopped earlier with exit 1:

```text
stubborn-3: wrong timeout result for cardalog
```

Its cleanup removed the case workdir, so the unexpected CardaLog result value is not available. The only established fact is that the existing assertion requiring `EXIT=(124|137)` failed. I did not rerun it, increase another timeout, weaken an assertion, or infer the missing value.

Bash 5 evidence:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash5-success-watchdog45.log
SHA-256 d70965f42591ae2676a230ace520c2f5e15ce7885d437c02fbd134026158b031

/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash5-success-watchdog45.result
SHA-256 4bf4fca02e6eeaf7f1c510b82c756e7f8a3c567a230bae1094b254adc774f38b
```

## Disposition

The 45-second outer watchdog is sufficient for the reproduced Bash 3 success case without weakening the five-second lane limits or semantic assertions. The full repair cannot be called cross-shell green because the one authorized Bash 5 run exposed a separate failure in the unchanged third stubborn-launcher case.

No repair commit was made. The isolated experiment remains at base `c56e6f78b` with only `scripts/test/family/test_glm_four_launchers.sh` modified. The original candidate remains clean at `5740e3a14`; composition remains clean at `019902d8a`.

Historical PID `31347` remains unchanged and was never signalled. PID `57540` remains absent. No process from either investigation run remained in the final read-only process census.

## Final authorized Bash 5 evidence run

A final Bash 5 run used the same one-file 45-second success-watchdog diff, `GLM_TEST_KEEP_WORKDIR=1`, and a 300-second full-gate bound. It exited 1 and preserved:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-four-launchers.rVNGlp
```

This run did not reproduce the earlier `stubborn-3` CardaLog mismatch. It completed `stubborn-1` and `stubborn-2`; every one of their eight result files contains `EXIT=124`. It then exited without a diagnostic before creating the `stubborn-3` directory. The outer 300-second command did not expire. No process referenced the preserved workdir, no mock PID remained live, and no writer lock remained.

The exact bare assertion or command that returned 1 is not recoverable from this non-traced run. The evidence bounds the failure to after successful `stubborn-2` checks and before `run_stubborn_case` created `stubborn-3`. I do not claim a root cause for that second failure.

Evidence:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash5-watchdog45-keep-r2.log
SHA-256 a06c9a67e62641843ab1532c90a3122be819d2087c04d5d8073257d7051db65a

/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash5-watchdog45-keep-r2.result
SHA-256 4bf4fca02e6eeaf7f1c510b82c756e7f8a3c567a230bae1094b254adc774f38b

/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/four-launchers-bash5-watchdog45-keep-r2-artifacts.txt
SHA-256 0e0bf69455ebef8506ee7e9f27216cc1c9079ffcd95d816d4c4f7b34ec7be250
```

The repair remains incomplete and uncommitted. Further work needs a deterministic diagnostic for the bare Bash 5 transition failure before the 45-second success watchdog can be qualified and committed.
