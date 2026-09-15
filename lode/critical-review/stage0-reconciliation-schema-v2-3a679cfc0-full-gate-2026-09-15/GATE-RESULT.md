# Schema v2 full gate result

Candidate commit: `3a679cfc0f671d6846289844f40b8a0af2dd7b65`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.025 seconds.
- Schema v2 suite: 92 tests passed in 50.809 seconds.
- Wall time: 46.6 seconds across the yielded command session.
- The command used the fixed 150-second outer limit and ran under the campaign's single build lease.

Candidate hashes:

```text
schema: 18f3e5437408c010866664ce888df6c45ae967e99b0043c8172935b2af50986b
tests:  07bdc44d2260ca7f943d137e50630492d44f1af6852b0434f6769177ca23d3b1
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
```

The worktree was clean at the tested commit. This receipt qualifies the full schema test target. It does not by itself qualify Stage 0 or any language census.
