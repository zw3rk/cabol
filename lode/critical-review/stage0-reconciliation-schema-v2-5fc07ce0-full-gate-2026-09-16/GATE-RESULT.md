# Schema v2 `5fc07ce0` full-gate result

**FAIL. Do not integrate.**

Command:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`

Candidate: `5fc07ce0fe5cb07b3185d0de992038ccabc37eb1`

Results:

- Migration suite: 61 tests in 10.674 seconds, OK.
- Occurrence suite: 157 tests in 659.045 seconds, 2 failures.
- Command exit: 2.

Failures:

```text
FAIL: test_deep_json_is_structured_at_shared_public_boundaries
  first["checker.subprocess"][flag] != second["checker.subprocess"][flag]
  publication snapshot SHA values differed between repeated runs.

FAIL: test_merge_evidence_embedded_status_is_typed_before_membership
  first["checker.subprocess"][flag] != second["checker.subprocess"][flag]
  publication snapshot SHA values differed between repeated runs.
```

The complete occurrence suite reached its ordinary end and reported no other failed tests. The many diagnostics printed during the suite are expected negative-case command output; the two assertion failures above are the gate blockers.

Required next step: establish whether the subprocess changes the destination or the test compares distinct initial bytes, fix the smallest verified cause, run the two failures and adjacent publication controls, obtain bounded Astra review, then rerun the serialized full gate. This receipt grants no integration approval.
