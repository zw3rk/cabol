# Stage 0 reconciliation schema v2 `e69a2e01` full-gate result

Date: 2026-09-16  
Candidate: `e69a2e01eb14587fe5b8e7e56e161277f9ea69fd`  
Candidate tree: `6b261dbd3c074472a5f49000935937bdef751290`  
Bounded correction review: `8459ab916` (`ACCEPT`)  
Full-gate verdict: **PASS**

## Protected state

- Candidate worktree was clean before and after the gate.
- Candidate ledger SHA-256: `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256: `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`
- No candidate or ledger file changed during qualification.

## Command and result

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

Migration-ledger suite:

```text
Ran 58 tests in 0.454s

OK
```

Occurrence-schema suite:

```text
Ran 139 tests in 895.780s

OK
```

Expected refusal diagnostics were printed by negative CLI cases. Unittest
reported no errors or failures. The Make driver uses the measured, visible
`LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1800` bound.

## Frozen file hashes

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
9cf037f1d2f3266b472aa861744c9318ab20d427a152e8c654dd340b04e33ab6  scripts/test/family/locked_surface_occurrence_schema.py
391cb0517074425537bad8d289f632256a71229dde587c640670c3b12c20d950  scripts/test/family/test_locked_surface_occurrence_schema.py
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
```

This receipt qualifies the complete bounded gate. It does not replace the
required fresh cumulative review of the full branch from
`6a7a180681c753c20078cd24215f36893d1d6674` through this candidate.
