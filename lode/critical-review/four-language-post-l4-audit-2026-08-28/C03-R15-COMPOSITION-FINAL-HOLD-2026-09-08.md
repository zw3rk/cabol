# HOLD / REQUEST CHANGES — C03 R15 whole composition — 2026-09-08

## Verdict

**Do not integrate or globally qualify the whole C03 composition yet.**

The clean committed composition head is:

```text
019902d8a4a2dc8d499f9a71c74b78348eb6192f
```

Worktree:

```text
/Users/angerman/Projects/zw3rk/cabol-c03-composition-20260908
```

Its scanner, authoritative WORK ORDER template, and four manual merge
resolutions are approved in:

```text
/private/tmp/cabol-completion-20260908/
C03-R15-COMPOSITION-SCANNER-TEMPLATE-CLEARED-APPROVE-2026-09-08.md
```

That focused approval remains valid. Whole-composition approval is held by the
four-launcher lifecycle gate described below.

## Blocking lifecycle finding

### HIGH — the cross-shell four-launcher gate is not stable or fully diagnostic

The independent Bash 3.2 failure from the immutable candidate is now
reproduced and diagnosed. In the success case, the test's 15-second outer
watchdog can kill `dispatch-four-glm.sh` after all four `MOCK_GLM_MODE=ok`
workers have run but before their managers finish and result files are
harvested. The traced run exited 1 with:

```text
success: expected success, got 137
```

The trace found all four mock logs and no harvested result file at watchdog
expiry. Cleanup drained 61 registered groups and left no live attributable
process. This is a test-watchdog coordination defect, not a frontend or
compiler result.

A one-file experiment changed only the success-case outer watchdog from 15 to
45 seconds. It kept each lane's five-second limit and retained every exit,
identity, writer-lock, and residue assertion. The full Bash 3.2 launcher gate
then passed.

That experiment cannot be committed or used to qualify the composition yet.
Two bounded Bash 5.2 runs failed earlier in the unchanged stubborn-case
sequence:

1. The first run exited 1 with
   `stubborn-3: wrong timeout result for cardalog`. Cleanup removed the result
   file, so the unexpected value is unavailable.
2. A retained-workdir run exited 1 after completing `stubborn-1` and
   `stubborn-2`. All eight retained result files contain `EXIT=124`. The test
   then exited without a diagnostic before creating the `stubborn-3`
   directory. Its outer 300-second bound did not expire.

The two Bash 5 results do not establish one root cause. No root cause is
claimed. They establish that the full cross-shell gate is not green and that a
bare transition assertion or command can exit without preserving enough
evidence.

No live mock writer or writer lock remained after either run. Historical PID
`31347` was not signalled, and PID `57540` remains absent.

## Required corrections

1. Add a deterministic RED for the success-case outer-watchdog exhaustion.
   Raise or derive that outer bound with enough manager-harvest and cleanup
   margin while retaining the five-second per-lane limit and all semantic
   assertions.
2. Make the Bash 5 transition failure diagnostic. Preserve the exact failing
   assertion, case name, launcher exit, and unexpected result value before
   cleanup removes the workdir.
3. Reproduce the Bash 5 failure with that evidence, determine its cause, and
   repair it. Do not weaken the required `EXIT=124|137`, identity, lock, or
   residue assertions.
4. Run the final four-launcher gate under macOS Bash 3.2 and Bash 5.2 with
   explicit wall-clock bounds. Both must pass from a clean exact head.
5. Re-run the composed family isolation/self-test gate after the lifecycle
   repair, then obtain a fresh whole-composition review.

## Evidence and exact outcomes

Immutable candidate review:

```text
/private/tmp/cabol-completion-20260908/
C03-R15-CLEARED-REVIEW-2026-09-08.md
```

Lifecycle investigation report:

```text
/private/tmp/cabol-completion-20260908/karda/
C03-R15-SILENT-BASH3-LAUNCHER-INVESTIGATION-2026-09-08.md
SHA-256 17dfb2032fc9e8f018a403842c7cc4f03444b486edd1a51b2fda7852a00584c0
```

Key lifecycle results:

| Gate | Outcome |
|---|---|
| immutable 15-second success watchdog, Bash 3.2 traced | FAIL, exit 1; launcher result 137 |
| 45-second success-watchdog experiment, Bash 3.2 | PASS, exit 0 |
| same 45-second diff, Bash 5.2 | FAIL, exit 1; stubborn-3 CardaLog result assertion |
| same diff, Bash 5.2 with retained workdir | FAIL, exit 1; silent transition after stubborn-2 |
| final process and lock census | PASS; no attributable live writer or lock |

Evidence files:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/
four-launchers-bash3-investigation-trace-20260908.log
four-launchers-bash3-investigation-result-20260908.env
four-launchers-bash3-success-watchdog45.log
four-launchers-bash3-success-watchdog45.result
four-launchers-bash5-success-watchdog45.log
four-launchers-bash5-success-watchdog45.result
four-launchers-bash5-watchdog45-keep-r2.log
four-launchers-bash5-watchdog45-keep-r2.result
four-launchers-bash5-watchdog45-keep-r2-artifacts.txt
```

Retained Bash 5 artifact snapshot:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/
four-launchers-bash5-watchdog45-keep-r2-artifacts.txt
SHA-256 0e0bf69455ebef8506ee7e9f27216cc1c9079ffcd95d816d4c4f7b34ec7be250
```

## Approved work retained at the held head

At exact `019902d8a`, these focused checks passed independently:

- scanner unit suite: 44/44;
- tracked live-Markdown census;
- 23-case static executable direct/bounded/reference/overwrite matrix;
- authoritative template identity guard;
- `git diff --check` against root parent `9afe6a345`;
- review of the Makefile `.PHONY` union and three CardaLog WORK ORDER conflict
  resolutions.

Earlier composition evidence also records green documentation/receipt gates
and a green full FE-isolation gate under both shells. These successes remain
useful evidence, but they do not override the later focused four-launcher
failures.

## Integration disposition

The intended integration remains the full C03 history from common base
`9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d` through immutable candidate
`5740e3a145d130177654bb39ffe5841c52bc4a91`, composed onto root parent
`9afe6a345d2dc3d1d8c78a83767ed1688b8d63ed` by merge `692b3dd28`, plus the
approved scanner/template repair series through `019902d8a`.

Do not merge only the final repair commits or the last four immutable-candidate
commits. The controller guard, bounded launcher, installer, documentation, and
test changes depend on the complete C03 range.

Keep root's active dispatcher unchanged while the pre-existing PasCard GLM is
using it. Do not install or synchronize the global `glm-lane` client from this
held composition. After the lifecycle repair passes fresh cross-shell review,
integrate the reviewed whole composition and then handle installed-client
synchronization under its separate authority.

The composition worktree was clean at exact `019902d8a` after the watchdog
experiment was moved to its isolated worktree. The isolated watchdog experiment
remains uncommitted. No frontend source, root dispatcher, installed skill,
external process, branch, push, or upstream state was changed by this review.
