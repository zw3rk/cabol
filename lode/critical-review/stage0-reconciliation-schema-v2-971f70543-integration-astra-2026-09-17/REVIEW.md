**ACCEPT for rerunning the controller integration gate at `971f705430b10f6e9d96b869f38eecb7027e985a` and, after that gate passes, cherry-picking both `a25c11c98a26ba27fcbc732dc685cbde857767f9` and `971f705430b10f6e9d96b869f38eecb7027e985a` in order.** Do not integrate the six-file parent alone. No new integration-specific blocker remains in this bounded re-review. The full gate was not run here.

Reviewed `/Users/angerman/Projects/zw3rk/cabol-schema-v2-integration-20260916` on 2026-09-17. The prior six-file integration acceptance is superseded by this report and the preserved failed-gate receipt. My previous review established the six selected files' identity but missed the trusted catalog dependency; that was insufficient to establish package completeness. The controller's gate exposed the omission: 61 migration tests ran with seven failures, the occurrence suite did not run, and Make exited 2. This re-review determines completeness from the accepted candidate branch's full delta against its actual merge base.

## Corrected commit and complete scope

- Corrected tip: `971f705430b10f6e9d96b869f38eecb7027e985a`.
- Its single parent: `a25c11c98a26ba27fcbc732dc685cbde857767f9`.
- The parent's single parent remains controller base `2ca2cd660fa8a29dc1a93ba0d3315a27dc4c4702`.
- Corrected integration tree: `7083d23283048f77d0538760a5df470526d88c17`.
- Accepted candidate: `0c76181f6292168ea5e0f703e3956a36cdf1350e`.
- The accepted candidate's merge base with the controller base is `62c5ae19f9863b4fae6cfba67aece75ca65205fa`.

`git diff-tree --no-commit-id --name-status -r 971f70543` shows exactly one addition: `lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json`. No existing file changes in this correction.

The full candidate delta from `62c5ae19f9863b4fae6cfba67aece75ca65205fa` to `0c76181f6292168ea5e0f703e3956a36cdf1350e` and the full integration delta from `2ca2cd660fa8a29dc1a93ba0d3315a27dc4c4702` to `971f705430b10f6e9d96b869f38eecb7027e985a` have exactly the same seven paths. They are Makefile, the catalog, and the five Python files below. No candidate-branch addition is omitted from this integration package. Later controller files remain preserved; the candidate's older repository tree is not substituted wholesale.

## Exact content and catalog dependency

The catalog is 758 bytes, Git blob `955acfef0c9acb74385e426f7552b645da3d0304`. Its corrected-tip bytes, accepted-candidate bytes, and integration worktree bytes are identical. Its SHA-256 is exactly the checker constant `OCCURRENCE_CATALOG_SHA256`:

```text
62132f377b6a7bacde02e26d61d2e1cceeee1b37b6ee073b3efe7ef3df188c04
```

The checker's `OCCURRENCE_CATALOG` path points to that exact added file. The actual `_load_trusted_authority_catalog()` returns the catalog's single entry with no errors.

The catalog references the existing CardaLog authority at `lode/language-family/locked-surface-migration-2026-09-14/cardalog-consumer-occurrences.json`. Its SHA-256 matches the catalog pin `1f4a74ca12a5c1d8a62bf087df372aa8180fbf8a5108711938c1b85c96baf796`; its bytes agree in the controller base, corrected integration, and accepted candidate. The referenced review document also exists and is byte-identical in all three trees.

All five Python files remain byte-identical to both the accepted candidate and parent integration. Their integration worktree bytes agree, and all five parse with Python `ast.parse`:

| File under `scripts/test/family/` | SHA-256 |
|---|---|
| `check_locked_surface_migration_ledger.py` | `0c396fb1b685f41fbe6421dd6ebdc3a5ab1e431f2f41cb62183a25a604d567ca` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `test_locked_surface_migration_ledger.py` | `61ed0a79a54b5480b2b795c81d73cdc1228daf60eb9d9e7027b01f91ccde1679` |
| `test_locked_surface_occurrence_schema.py` | `b2bd0c25cf498a69768a39f6d0fb559772f8a59fd5add671689b0063a9fdbd63` |

The Makefile remains unchanged from `a25c11c98`, SHA-256 `03328cfdfd36d80ee69a01027eafc46d12d06d38dee075a712388a2c6fa243bb`. Its only changes from the controller base are the schema target's phony declaration, `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1800`, and the accepted two-command recipe. Removing those additions reconstructs the controller base Makefile byte for byte. All existing controller targets remain intact.

## Lightweight verification and applicability

The following completed successfully:

```sh
git merge-base 2ca2cd660 0c76181f6
git diff --name-status 62c5ae19f9863b4fae6cfba67aece75ca65205fa 0c76181f6292168ea5e0f703e3956a36cdf1350e
git diff-tree --no-commit-id --name-status -r 971f705430b10f6e9d96b869f38eecb7027e985a
git diff --check 2ca2cd660 971f70543
make -n test-locked-surface-reconciliation-schema
PYTHONDONTWRITEBYTECODE=1 timeout 30 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py LockedSurfaceMigrationLedgerTest.test_rows_are_sorted_unique_and_audit_accepts_owned_dispositions LockedSurfaceMigrationLedgerTest.test_reconciliation_accepts_closed_program_consumer_link
```

The focused command ran two tests in 0.001 seconds, OK, exit 0. The Make dry run expands to the existing migration test command bounded at 60 seconds and occurrence test command bounded at 1800 seconds.

A bounded Python assertion probe checked commit ancestry, the exact seven-path match, all file bytes and hashes, Python syntax, the checker catalog path and pin, and Makefile reconstruction. An additional assertion that every direct authority loader would return no diagnostics failed; follow-up inspection established that those diagnostics are present identically in the accepted candidate, not introduced by this correction. The same loader functions were then run against both worktrees and compared for complete returned-value and diagnostic equality:

| Actual loader | Corrected integration versus accepted candidate |
|---|---|
| `_load_trusted_authority_catalog()` | Identical values; zero errors |
| `_load_catalog_authority(..., "cardalog")` | Identical values; two existing metadata errors |
| `_load_occurrence_authority()` | Identical values; 186 existing legacy authority diagnostics |

The two catalog-authority diagnostics concern missing/different `authority_id` and invalid/missing `languages` in the legacy authority. The legacy loader diagnostics begin with the registry hash and occurrence-resolution issues. These results are explicitly not authority or language-census acceptance. They preserve the accepted candidate's existing deferred state; no diagnostic was removed or bypassed.

The exact complete binary patch from `git diff --binary 2ca2cd660 971f70543` was passed to `git -C /Users/angerman/Projects/zw3rk/cabol apply --check -`. It returned 0 with empty stdout and stderr against controller HEAD `bdf047b633163a2195884e68e877e4316f1438c3`. No patch was applied. Thus the complete two-commit integration is applicable to the current controller without a detected merge conflict.

No implementation changes, full suite, build, ledger generation, publication, or cherry-pick ran during this review. The next required qualification is the controller's full integration gate on exact tip `971f705430b10f6e9d96b869f38eecb7027e985a`.

## Protected state and retained limits

The protected controller working ledger remains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`. Its pre-existing dirty state is preserved. The integration ledger is unchanged from the controller base and both integration commits; neither integration patch includes a ledger change. The integration worktree remains clean at the reviewed tip.

The four accepted-candidate deferrals remain open: **P**, pinned real-source semantics and complete source census; **M**, the complete migration-conflict grammar and preservation matrix; **R**, permanent retention and mapping of the original 92-case matrix; and **A**, independent acceptance of the original package. Adding the already reviewed catalog restores integration completeness; it does not discharge A or accept the existing CardaLog authority. This review does not authorize working-ledger publication, close Stage 0, or authorize Stage 1. Only this requested report is committed on the controller branch.
