# Schema v2 `0c76181f6` full-gate result

**PASS.** This receipt qualifies the candidate for cumulative review; it does not grant integration approval.

Command:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

The retained invocation used `tee` only to preserve the complete output and wrote its exit status separately. Its effective gate command is the command above.

Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`

Candidate: `0c76181f6292168ea5e0f703e3956a36cdf1350e`

Results:

- Migration suite: 61 tests in 17.049 seconds, OK.
- Occurrence suite: 158 tests in 643.723 seconds, OK.
- Command exit: 0.
- Retained log SHA-256: `8e159761ad8d9a7959e311dacccc529054d53351af5d646bc578405547024996`.

The diagnostics printed during the occurrence suite are expected negative-case command output. The suite reported no failed tests.

Frozen-package SHA-256 values:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `0c396fb1b685f41fbe6421dd6ebdc3a5ab1e431f2f41cb62183a25a604d567ca` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `61ed0a79a54b5480b2b795c81d73cdc1228daf60eb9d9e7027b01f91ccde1679` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `b2bd0c25cf498a69768a39f6d0fb559772f8a59fd5add671689b0063a9fdbd63` |

The candidate worktree was clean after the gate, and `git diff --check` passed.

Next step: cumulative whole-package Astra review against all preserved schema-v2 findings before any integration. Deferred P/M/R/A work remains open.
