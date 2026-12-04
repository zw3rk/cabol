# Stage 0 reconciliation schema v2 `225d6dbf` full-gate result

Date: 2026-09-16  
Candidate: `225d6dbfbe03483a9812590b24832f54c177694d`  
Candidate tree: `a3ebdae096203eacdd8efed3e074e585981b50ea`  
Bounded review: `cbd2f87ec` (`ACCEPT`)  
Full-gate verdict: **REJECT**

## Protected state

- Candidate worktree was clean before and after the gate.
- Candidate ledger SHA-256: `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256: `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`
- No candidate or ledger file changed during qualification.

## Command and result

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1600 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `2`.

The migration-ledger suite passed:

```text
Ran 58 tests in 1.220s

OK
```

The occurrence-schema suite completed but failed one retained test:

```text
Ran 139 tests in 1379.950s

FAILED (errors=1)
```

The failing subtest was
`test_implicit_dependency_domain_binds_receipt_to_stage` with
`dependency_domain='validator-sensitivity'`. Its local monkeypatch
`without_implicit_domain_receipt_comparison` still accepts the old dependency
validator signature. Production now passes the canonical `reasons` registry as
a sixth argument, so the test double raised:

```text
TypeError: ...without_implicit_domain_receipt_comparison() takes from 4 to 5
positional arguments but 6 were given
```

## Required correction

Update the retained test double to accept and forward the canonical `reasons`
argument. Do not change production behavior or weaken the test's implicit-domain
receipt comparison. Run the exact retained test and adjacent dependency tests,
then rerun the complete bounded Make gate.
