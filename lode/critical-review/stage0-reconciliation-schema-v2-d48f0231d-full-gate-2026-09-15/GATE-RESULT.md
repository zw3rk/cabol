# Schema v2 full gate result

Candidate commit: `d48f0231ddc90f7b9091fc95a6a9ea0f84f68c2f`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.026 seconds.
- Schema v2 suite: 93 tests passed in 62.395 seconds.
- Wall time: 59.2 seconds across the yielded command session.
- The command used the fixed 150-second outer limit and the campaign's single build lease.

Candidate hashes:

```text
schema: e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests: 1db8084a46c8d08c08d9e7afc4879e95fb0ddb1fe5c2881acf47c32e0c742d11
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
```

The worktree was clean at the tested commit. This receipt qualifies the full schema test target. It does not by itself qualify Stage 0 or any language census.
