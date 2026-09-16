**ACCEPT for the controller integration gate and subsequent cherry-pick of exact commit `a25c11c98a26ba27fcbc732dc685cbde857767f9`.** No merge conflict, scope expansion, or implementation drift was found in this integration review. The controller must still run its scheduled integration gate; this review did not run the approximately eleven-minute full gate.

Reviewed `/Users/angerman/Projects/zw3rk/cabol-schema-v2-integration-20260916` on 2026-09-17. This is an integration-only review against cumulatively accepted candidate `0c76181f6292168ea5e0f703e3956a36cdf1350e` and controller base `2ca2cd660fa8a29dc1a93ba0d3315a27dc4c4702`. The accepted candidate's cumulative review and exact-tip gate receipt were read. No implementation or test file was edited. No applicable `CONTEXT.md` was found along the reviewed paths.

## Exact commit and scope

- Integration commit: `a25c11c98a26ba27fcbc732dc685cbde857767f9`.
- Its single parent is exactly controller `2ca2cd660fa8a29dc1a93ba0d3315a27dc4c4702`.
- Integration tree: `8f36a11f95f077db214130a598b3d80e61152b26`.
- The integration worktree is clean at that exact commit.
- `git diff-tree --no-commit-id --name-status -r a25c11c98a26ba27fcbc732dc685cbde857767f9` lists exactly six files: Makefile and the five Python files below. No ledger, catalog, language frontend, or other file is part of the commit.
- Controller HEAD during the checks was `a71f65297015e79b64dc3d5b33d95ff29f02f2d4`. Its only committed change after the integration base was the AdaBasic slice-11 review report. None of the six integration paths differed from the base on the controller.

## Byte identity

For each Python file, `git show` bytes from the integration commit, `git show` bytes from accepted candidate `0c76181f6292168ea5e0f703e3956a36cdf1350e`, and the integration worktree bytes were compared directly and are identical. Git blob IDs also match in both commits. All five files parse with Python `ast.parse` and contain no merge-conflict markers.

| File under `scripts/test/family/` | SHA-256 | Git blob ID in both commits |
|---|---|---|
| `check_locked_surface_migration_ledger.py` | `0c396fb1b685f41fbe6421dd6ebdc3a5ab1e431f2f41cb62183a25a604d567ca` | `29ac6dbbb4ccc111a064614c0fc25bcc88d9c3cd` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` | `bce4004335ffecff2d76af6b5ad1e5a16ad0f5e5` |
| `migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` | `f751bc863f0cd88f123ae76c54c67342c3cfd611` |
| `test_locked_surface_migration_ledger.py` | `61ed0a79a54b5480b2b795c81d73cdc1228daf60eb9d9e7027b01f91ccde1679` | `bc5ddbcff72a402c793cfe8b565d23a4f8b17fad` |
| `test_locked_surface_occurrence_schema.py` | `b2bd0c25cf498a69768a39f6d0fb559772f8a59fd5add671689b0063a9fdbd63` | `d09ddbce03d1b137d0f45d0bdc4f5683e21faae5` |

## Makefile port

The Makefile is deliberately based on the current controller version. Its complete diff adds only:

1. `test-locked-surface-reconciliation-schema` to the existing `.PHONY` declaration.
2. `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1800`.
3. The accepted two-command schema-test recipe, including its existing help description.

The recipe is byte-identical to the accepted candidate's recipe. Removing those three additions reconstructs the controller base Makefile byte for byte. Thus all existing controller targets, recipes, dependencies, and default-target behavior are preserved. The timeout override remains effective.

| Makefile version | SHA-256 |
|---|---|
| Integration | `03328cfdfd36d80ee69a01027eafc46d12d06d38dee075a712388a2c6fa243bb` |
| Controller base | `93d90010ddd88406841fe5f74dfe3396e7992302200e34fca4db26efb392d60e` |
| Accepted candidate | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |

## Lightweight checks

The following commands completed successfully:

```sh
git log -1 --format='%H%n%P%n%T' a25c11c98
git diff-tree --no-commit-id --name-status -r a25c11c98
git diff --check a25c11c98^ a25c11c98
git diff a25c11c98^ a25c11c98 -- Makefile
make -n test-locked-surface-reconciliation-schema
make -n LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS=97 test-locked-surface-reconciliation-schema
```

The default dry run produced exactly:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 scripts/test/family/test_locked_surface_occurrence_schema.py
```

The override dry run changed only `1800` to `97` in the occurrence-suite command.

A `PYTHONDONTWRITEBYTECODE=1 timeout 30 python3` assertion probe completed in 0.649 seconds, exit 0. It checked the exact parent, tree, six-path scope, all byte/blob identities, Python syntax, conflict markers, Makefile reconstruction, unchanged controller integration paths, and protected-ledger identities. It then passed the exact binary patch from `git diff --binary 2ca2cd660fa8a29dc1a93ba0d3315a27dc4c4702 a25c11c98a26ba27fcbc732dc685cbde857767f9` to `git -C /Users/angerman/Projects/zw3rk/cabol apply --check -`. That check returned 0 with empty stdout and stderr; no patch was applied.

A separate ten-second-bounded AST import inspection completed successfully. Static imports in the five Python files are standard-library modules and the identically ported occurrence-schema module. No import statement was changed by integration.

The accepted candidate's preserved gate receipt records 61 migration tests and 158 occurrence tests passing, command exit 0, for `timeout 1860 make -j1 test-locked-surface-reconciliation-schema`. That is prior candidate evidence, not a newly run integration gate. The smallest next qualification is the controller's scheduled gate on this exact integration commit. No test suite, build, migration, ledger generation, publication, or cherry-pick ran during this review.

## Protected state and retained limits

The controller working ledger `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` retains its required SHA-256:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Its observed size is 11,628,007 bytes, inode `233350408`, and mtime_ns `1789392383807807861`. Its pre-existing dirty state was preserved. The integration commit's ledger is byte-identical to its controller base and clean worktree, with SHA-256 `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`. No ledger is included in the integration patch.

The accepted correction package's deferrals remain unchanged:

- **P:** pinned real-source semantics and complete source census.
- **M:** the full one-shot migration-conflict grammar and preservation matrix.
- **R:** permanent retention and exact mapping of the original 92-case matrix.
- **A:** independent acceptance of the original package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`, including its original seven-file/catalog scope.

This integration acceptance does not discharge P/M/R/A, accept any language census, authorize publication of the working ledger, close Stage 0, or authorize Stage 1. Only this requested review report is committed on the controller branch.
