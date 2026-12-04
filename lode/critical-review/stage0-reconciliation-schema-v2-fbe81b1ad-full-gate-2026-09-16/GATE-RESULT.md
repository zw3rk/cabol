# Reconciliation schema v2 `fbe81b1ad` full gate

**PASS.** The exact reviewed constructor-qualifier candidate completed the
serialized full schema gate with exit status 0. This receipt authorizes
cumulative review only. It does not accept or integrate the package, publish a
migration ledger, close Stage 0, or permit Stage 1 work.

Candidate:

```text
commit: fbe81b1ad4e732bc57be9ee500f27bbff84b05c9
tree:   61ec2a44b4f5b5df341c1e806e1e2de3713563d0
branch: controller/stage0-ledger-v2-correction-20260915
cwd:    /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915
```

The bounded review that authorized this run is
`stage0-reconciliation-schema-v2-fbe81b1ad-astra-2026-09-16/REVIEW.md`, report
commit `9ec195c45`.

With the exclusive campaign build lease, the controller ran:

```sh
/usr/bin/time -p make -j1 test-locked-surface-reconciliation-schema
```

Result:

```text
Ran 61 tests in 23.309s
OK

Ran 146 tests in 575.606s
OK

real 599.49
user 273.41
sys 237.21
exit 0
```

The Make target retained its 60-second migration-suite bound and 1,800-second
occurrence-suite bound. The 146-test occurrence count includes the iterative
graph, tuple-identity and constructor-qualifier regressions. Diagnostic output
came from asserted malformed cases; the runner completed successfully.

The candidate worktree remained clean. Six-file package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
939aa4cf813fc1dbcb4f5d055bdd6ebe26cc51cbd4d02936905c974352860afa  scripts/test/family/check_locked_surface_migration_ledger.py
b4ae8a02bd7b33b2f2dae7ddc041b0c90d8fff85774eb8076a66bab8556313d1  scripts/test/family/locked_surface_occurrence_schema.py
1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608  scripts/test/family/migrate_locked_surface_reconciliation.py
8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961  scripts/test/family/test_locked_surface_migration_ledger.py
b4d0ce2cea6efa72cf8a0703726bda5e2ef38ac19161bc8f07d0aaaedb3f1585  scripts/test/family/test_locked_surface_occurrence_schema.py
```

The controller's protected migration ledger remained unstaged and byte-identical:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json
```

Recorded at `2026-09-16T19:44:14+09:00`. No candidate source, frontend source,
real ledger, upstream branch, or deployment was changed.
