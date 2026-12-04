# Reconciliation schema v2 `da9b6b948` full gate

**PASS.** The exact reviewed candidate completed the serialized full schema gate
with exit status 0. This receipt authorizes cumulative review only. It does not
accept the complete schema-v2 package, integrate it, publish either migration
ledger, close Stage 0, or permit Stage 1 work.

Candidate:

```text
commit: da9b6b948653cfb3aedeb335a14cd59994db34d8
tree:   028005f2d8bce5a8bedcef5f880f8226284062d7
branch: controller/stage0-ledger-v2-correction-20260915
cwd:    /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915
```

The fresh bounded review that authorized this run is
`stage0-reconciliation-schema-v2-da9b6b948-astra-2026-09-16/REVIEW.md`, report
commit `9e2ba693c77f00c49465dd457976313bb90a33cc`.

The controller acquired the single campaign build lease after checking host
load and relevant processes. No other heavy lane gate ran concurrently. It ran:

```sh
/usr/bin/time -p make -j1 test-locked-surface-reconciliation-schema
```

Result:

```text
Ran 61 tests in 22.940s
OK

Ran 144 tests in 975.417s
OK

real 999.29
user 426.48
sys 409.76
exit 0
```

The Make target retained its 60-second migration-suite bound and its
1,800-second occurrence-suite bound. Diagnostic text emitted during the
occurrence suite came from asserted malformed-input cases; the runner continued
and completed all 144 tests.

The candidate worktree was clean after the run. Its six-file package SHA-256
values were:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
0905810f266892efc23205357beac86daefdb8a7b6fe5fd054732818c7bb0318  scripts/test/family/check_locked_surface_migration_ledger.py
0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961  scripts/test/family/test_locked_surface_migration_ledger.py
560ad67ee25717140bab37664b6063f4458d0a3cc02a12fb3a91d4bd05d7b85d  scripts/test/family/test_locked_surface_occurrence_schema.py
```

The controller's protected, modified migration ledger remained unstaged and
byte-identical:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json
```

Recorded at `2026-09-16T18:05:27+09:00`. No candidate file, migration ledger,
frontend source, upstream branch, or deployment was changed.
