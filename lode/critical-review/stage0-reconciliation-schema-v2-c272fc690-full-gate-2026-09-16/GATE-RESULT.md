# Schema v2 `c272fc690` full-gate result

**PASS.** This receipt qualifies the candidate for cumulative review; it does not grant integration approval.

Command:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`

Candidate: `c272fc690`

Results:

- Migration suite: 61 tests in 10.010 seconds, OK.
- Occurrence suite: 157 tests in 614.152 seconds, OK.
- Command exit: 0.

The diagnostics printed during the occurrence suite are expected negative-case command output. The suite reported no failed tests.

Next step: cumulative whole-package Astra review against all preserved schema-v2 findings before any integration.
