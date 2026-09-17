# Schema v2 integration `971f70543` full-gate result

**PASS.** The reviewed seven-file integration package is qualified for controller cherry-pick. This does not close deferred P/M/R/A work or Stage 0.

Command:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

Worktree: `/Users/angerman/Projects/zw3rk/cabol-schema-v2-integration-20260916`

Candidate: `971f705430b10f6e9d96b869f38eecb7027e985a`

Results:

- Migration suite: 61 tests in 15.519 seconds, OK.
- Occurrence suite: 158 tests in 942.711 seconds, OK.
- Command exit: 0.
- Retained log SHA-256: `eb4ab6e15c4114e88d2c97801c938909e107fc96d239e3fcf96e10d9550f830d`.

The diagnostics printed during the occurrence suite are expected negative-case command output. The suite reported no failed tests.

Integrated SHA-256 values:

| File | SHA-256 |
|---|---|
| `Makefile` | `03328cfdfd36d80ee69a01027eafc46d12d06d38dee075a712388a2c6fa243bb` |
| `lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json` | `62132f377b6a7bacde02e26d61d2e1cceeee1b37b6ee073b3efe7ef3df188c04` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `0c396fb1b685f41fbe6421dd6ebdc3a5ab1e431f2f41cb62183a25a604d567ca` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `61ed0a79a54b5480b2b795c81d73cdc1228daf60eb9d9e7027b01f91ccde1679` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `b2bd0c25cf498a69768a39f6d0fb559772f8a59fd5add671689b0063a9fdbd63` |

The integration worktree was clean after the gate, and `git diff --check` passed.
