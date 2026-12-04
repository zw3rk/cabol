# Schema v2 full gate result

Candidate commit: `e89ca6206e107e38343123626ca33e235aa593f1`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.026 seconds.
- Schema v2 suite: 94 tests passed in 62.313 seconds.
- The command used the fixed 150-second outer limit and the campaign's single build lease.
- Diagnostic lines are expected negative-case observations; both suites ended `OK`.

Candidate hashes:

```text
schema: a31e984d08e84ba2d1acded9d6f83c755dd9f05a59c75cd0ab543a1d2cd943c2
tests: fe69fd23e7644d97486a84349b7f6fa01ecbf53197c4bec03c2045e5b2882a00
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
```

The candidate worktree was clean at the tested commit. This receipt qualifies
the full schema test target. It does not by itself qualify Stage 0 or a
language census. Final cumulative Astra acceptance remains required before
integration.
