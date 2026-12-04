# Schema v2 full gate result

Candidate commit: `3c3322ffebe615a4c706db1c902b5c3938a4a643`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.035 seconds.
- Schema v2 suite: 98 tests passed in 117.246 seconds.
- The command used the fixed 150-second outer limit and the campaign's single build lease.
- Diagnostic lines are expected negative-case observations; both suites ended `OK`.

Candidate hashes:

```text
schema: 2b20edbdc56faef6fae0efd94facbf694322e373f071eaae5c3841b5d52ed0aa
tests: ea7639f1bbb9f251e788d8ac9636b47adc1846aebe1ebac2ff7312237d0401d8
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
```

The candidate worktree was clean at the tested commit. This receipt qualifies
the full schema test target. It does not by itself qualify Stage 0 or a
language census. Final cumulative Astra acceptance remains required before
integration.
