# Schema v2 full gate result

Candidate commit: `ef5ec35107254d1f8c40541c9626b70f9c168c07`

Command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy schema suite: 48 tests passed in 0.026 seconds.
- Schema v2 suite: 93 tests passed in 59.311 seconds.
- The command used the fixed 150-second outer limit and the campaign's single build lease.
- The diagnostic lines in the output are expected negative-case observations from the mutation tests; both test suites ended `OK`.

Candidate hashes:

```text
schema: e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests: 9a3f712d1c65d708ba5ab3d110101486402798ddef4a26bdd8b32aff882e1e3c
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
```

The candidate worktree was clean at the tested commit. This receipt qualifies
the full schema test target. It does not by itself qualify Stage 0 or any
language census. A final cumulative Astra review remains required before
integration.
