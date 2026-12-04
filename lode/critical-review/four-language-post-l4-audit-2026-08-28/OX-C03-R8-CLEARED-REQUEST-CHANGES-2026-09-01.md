# OX-C03 R8 — cleared GPT-5.6-sol xhigh review

**Review date:** 2026-09-01  
**Reviewer:** cleared GPT-5.6-sol xhigh context  
**Full series:** `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d..3df02fb8f89040f996cb122c429efccfe65ce731`  
**Repair:** `f6b91ab4e34465a475ad9694f6e6efa95c75f26e..3df02fb8f89040f996cb122c429efccfe65ce731`  
**Verdict:** **REQUEST CHANGES**

The response below is preserved verbatim.

---

# REQUEST CHANGES

Reviewed exact state:

- Full series: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d..3df02fb8f89040f996cb122c429efccfe65ce731` — 19 commits
- Repair: `f6b91ab4e34465a475ad9694f6e6efa95c75f26e..3df02fb8f89040f996cb122c429efccfe65ce731` — 3 commits
- Both merge bases match exactly.
- Review was read-only. Worktree remains clean.

## Findings

1. High — the Markdown scanner still false-greens required safety violations.

[check_glm_dispatch_docs.py](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py:60) treats each physical/backslash-continued line as one command. It does not remove shell comments, strings, `echo`, or split compound commands.

Direct `scan_text` probes returned `[]`, meaning accepted, for all of these:

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  # --task t --branch b --base x --controller-root c
glm_bounded_wait
```

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c # glm_bounded_wait
```

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
echo glm_bounded_wait
```

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync
echo --task t --branch b --base x --controller-root c
glm_bounded_wait
```

The last probe also passes when joined with `;`. Thus identity flags need not belong to the dispatch command, and no real ordered wait is required.

The historical classifier at [lines 34–47](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py:34) skips the whole document when the marker occurs in the preamble. A fixture with the marker followed by `## Current command` and a direct dispatch also returned `[]`. This can mask active sections.

Add negative tests for comments, quoted/echoed waits, compound commands, and active sections after historical material. Parse shell command structure sufficiently to distinguish executable tokens from comments and unrelated commands.

2. High — all three concurrent launchers return from parent signal handling before writer cleanup completes.

The launchers share [dispatch-four-bounded.sh](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/lode/language-family/m4/scripts/dispatch-four-bounded.sh:99). Its manager signal handler calls `glm_bounded_kill TERM`, writes `EXIT=143`, and exits. [glm_bounded_kill](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/glm-bounded-sync.sh:150) waits only for the timeout leader; it does not wait for the guard’s nested writer cleanup.

A bounded adversarial probe used the shipped mock, four exact task worktrees, `MOCK_GLM_MODE=stubborn`, a 30-second lane timeout, and a 1-second kill grace. After all four mock PID files existed, it sent `TERM` to `dispatch-four-glm.sh` and waited for the launcher:

```text
parent_exit=143
after_0s alive=4 locks=4
after_0.25s alive=4 locks=4
after_0.75s alive=0 locks=0
after_2s alive=0 locks=0
```

The `0.75s` sample was cumulative, about one second after parent return. The launcher therefore reports completion while four write-capable children and four locks remain active.

The shipped launcher test covers natural timeout, success, and aggregation, but no parent-signal case: [test_glm_four_launchers.sh](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/test_glm_four_launchers.sh:101). Add HUP/INT/TERM tests that require every manager, child, process group, and lock to be gone before the parent returns. The shared helper means all three promoted launchers are affected.

3. High — the installed-skill update is neither atomic nor interruption/concurrency safe.

[install-reviewed-skill.sh](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh:33) first moves the live target to a backup, then separately moves the staged tree into place. The only trap removes staging; rollback occurs only when the second `mv` returns failure.

A signal or process death between lines 35 and 37 leaves `~/.grok/skills/glm-lane` absent and deletes the staged replacement on exit. Concurrent installers can also race because there is no install lock. This does not satisfy the R6 safe atomic install/rollback requirement.

Use an interruption-safe atomic pointer/version swap or add serialized installation plus signal-aware rollback that guarantees a valid target at every observable completion boundary.

## Passing evidence

- Both previously missed active examples now use bounded start, matching wait, and all four identity flags.
- Repository skill is authoritative; active instructions do not fall back to `~/.grok`.
- Actual `~/.grok/skills/glm-lane` currently matches the repository skill byte-for-byte.
- Installed-client mock proves guard rejection, exact identity, successful bounded dispatch, stubborn timeout cleanup, and no `.glm-wo` copy.
- Natural 1-second timeout cleanup passes with no child, process-group, or lock residue.
- All three launchers use the common guarded bounded dispatcher and aggregate lane results.
- No controller FE implementation paths changed.
- No `src/` or `.mli` changes; compiler public API is unchanged.
- `git diff --check`: PASS.
- No prohibited attribution trailers.
- All 23 changed shell files pass Bash 5.3 and macOS Bash 3.2 syntax checks.
- Protected PID `57540` remains alive with the same August 28 start time and command; it was never signalled.
- No attributable review/test process or lock residue remains.

Commands run:

```text
timeout 180 nix develop -c make \
  test-glm-dispatch-docs test-glm-four-launchers test-glm-installed-client
PASS

timeout 420 nix develop -c \
  bash scripts/test/family/test_glm_lane_dispatch.sh
PASS

timeout 900 nix develop -c \
  make test-family-contract-coverage-self-test
PASS
```

The complete gate passed 44 semantic tests, 11 documentation tests, lane dispatch, all three natural-timeout launcher cases, canary, diagnostics, and FE isolation under Bash 5 and macOS Bash 3.2.
