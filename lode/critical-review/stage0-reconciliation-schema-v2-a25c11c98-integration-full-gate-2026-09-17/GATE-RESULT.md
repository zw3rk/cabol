# Schema v2 integration `a25c11c98` full-gate result

**FAIL.** Do not cherry-pick this integration commit.

Command:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

Worktree: `/Users/angerman/Projects/zw3rk/cabol-schema-v2-integration-20260916`

Candidate: `a25c11c98a26ba27fcbc732dc685cbde857767f9`

Results:

- Migration suite: 61 tests in 11.615 seconds; 7 failures.
- Occurrence suite: not run because the first recipe command failed.
- Command exit: 2.
- Retained log SHA-256: `d809717d9badb1b2c8f7476072f2d342f576c8f89b48cdbe1e079ab6fb98286f`.

All seven failures have the same root condition: the integrated checker requires
`lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json`,
but the reviewed six-file integration package omitted it. The file is tracked in the
accepted candidate branch and is part of the candidate's diff from its merge base.
The candidate gate passed because that worktree contained the catalog.

Required correction: add the exact tracked catalog from `0c76181f6`, expand the
integration scope and review to seven files, then rerun the full integration gate.
