# Reconciliation schema v2 `e12f151cb` full gate

**PASS.** The exact reviewed encoder-boundary candidate completed the serialized
full schema gate with exit status 0. This receipt authorizes cumulative review
only. It does not accept or integrate the full package, publish a migration
ledger, close Stage 0, or permit Stage 1 work.

Candidate:

```text
commit: e12f151cb145f13ba885ab309618a58091c6c086
tree:   9675ff34daadc4d4a74777286ee234c432ab4e9c
branch: controller/stage0-ledger-v2-correction-20260915
cwd:    /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915
```

The bounded review that authorized this run is
`stage0-reconciliation-schema-v2-e12f151cb-astra-2026-09-16/REVIEW.md`, report
commit `5a46d544a27e6c3f48d6bd3ea950b12a83a65b15`.

With the exclusive campaign build lease, the controller ran:

```sh
/usr/bin/time -p make -j1 test-locked-surface-reconciliation-schema
```

Result:

```text
Ran 61 tests in 18.733s
OK

Ran 145 tests in 689.200s
OK

real 708.40
user 313.87
sys 286.10
exit 0
```

The Make target retained its 60-second migration-suite bound and 1,800-second
occurrence-suite bound. The 145-test occurrence count includes the permanent
encoder-recursion regression. Diagnostic text during the run came from asserted
malformed-input cases; the runner continued to a clean exit.

The candidate worktree remained clean. Six-file package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
939aa4cf813fc1dbcb4f5d055bdd6ebe26cc51cbd4d02936905c974352860afa  scripts/test/family/check_locked_surface_migration_ledger.py
0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458  scripts/test/family/locked_surface_occurrence_schema.py
1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608  scripts/test/family/migrate_locked_surface_reconciliation.py
8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961  scripts/test/family/test_locked_surface_migration_ledger.py
8d550095c2fa31e07a3e92da1cc42a354cfeba8efc8e64b81b2343dc15bc5cbb  scripts/test/family/test_locked_surface_occurrence_schema.py
```

The controller's protected, modified migration ledger remained unstaged and
byte-identical:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json
```

Recorded at `2026-09-16T18:45:17+09:00`. No candidate source, frontend source,
real ledger, upstream branch, or deployment was changed.
