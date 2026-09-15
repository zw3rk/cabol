# Schema v2 full gate result

Candidate commit: `42dfacefc5335a1580f64179d63eeb4e102578ac`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.026 seconds.
- Schema v2 suite: 101 tests passed in 117.444 seconds.
- The command used the fixed 180-second outer limit and the campaign's single build lease.
- Diagnostic lines are expected negative-case observations; both suites ended `OK`.

Candidate hashes:

```text
schema: ee34c5a87d65ead298f774a7fadaa1881dc54bdb82b3958d85aa7fa604a46c57
tests: 4cff0631bfcda115f7a2e2d663578ecf25ae257224b62388d259aba0b6cdf1cc
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
```

The candidate worktree was clean at the tested commit. This receipt qualifies
the full schema test target. It does not by itself qualify Stage 0 or a
language census. Final cumulative Astra acceptance remains required before
integration.
