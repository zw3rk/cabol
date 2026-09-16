# Stage 0 reconciliation schema v2 `ed6c14468` full-gate result

Date: 2026-09-16  
Candidate: `ed6c1446854de63cb320d028fa5c68ad66e6da72`  
Candidate tree: `0dc5d2151eadb5447fdeaa3ccc0909a20a46f6dc`  
Schema correction: `0eedf2929622a917de4aa4805f23cb517c083a1f`  
Bounded correction review: `82652aaef9f8f3faa22a553d79473da28c80b17b`  
Gate-driver correction: `ed6c1446854de63cb320d028fa5c68ad66e6da72`  
Full-gate verdict: **PASS**

## Protected state

- Candidate worktree was clean before and after the gate.
- Candidate ledger SHA-256: `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256: `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`
- No ledger or schema source changed during qualification.

## Timeout measurement

The old Make recipe allowed 120 seconds for the occurrence suite. The expanded
136-method suite cannot complete in that bound. A contended 600-second run was
terminated and classified as inconclusive. After contention cleared, methods
59 through 136 passed as a sequential partition:

```text
Ran 78 tests in 547.010s

OK
```

The Make driver now exposes
`LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500`. The committed target uses
that value directly. This leaves bounded headroom over the measured full-suite
duration without removing or splitting assertions from the official gate.

## Official Make gate

Command:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1600 make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

Migration-ledger suite:

```text
Ran 58 tests in 1.767s

OK
```

Occurrence-schema suite:

```text
Ran 136 tests in 713.888s

OK
```

Expected refusal diagnostics were printed by negative CLI cases. Unittest
reported no errors or failures.

## Frozen file hashes

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
47427fc24ffb6420e3f66506956df2bccb77e28d922b35f56ec0b036e8100c96  scripts/test/family/locked_surface_occurrence_schema.py
49b79f3f665d8756bd6f919fae51e424cfd545a199ec85e332bcbd46f2f826b8  scripts/test/family/test_locked_surface_occurrence_schema.py
fcd8c8cd09fcbe767c3ead33fe81812060983049b5fed74f0393877c4e869924  scripts/test/family/check_locked_surface_migration_ledger.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277  scripts/test/family/migrate_locked_surface_reconciliation.py
```

This receipt qualifies the complete bounded gate. It does not replace the
required fresh cumulative review of the full branch from `6a7a180681c753c20078cd24215f36893d1d6674`
through `ed6c1446854de63cb320d028fa5c68ad66e6da72`.
