# Stage 0 reconciliation schema v2 — repeated full gate

**PASS.** The `a3adf1ccf` schema-v2 candidate passed the complete serialized
reconciliation-schema gate after the oversized-integer boundary correction and
its retained duplicate-member fixture repair.

## Candidate binding

- Commit: `a3adf1ccfdca5eac54f12b52c73ba066a9d3597a`
- Tree: `e57059f6729d721670bcd8b8029aae3c39439c4c`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`
- Worktree status after the gate: clean
- Independent Astra scheduling acceptance:
  `lode/critical-review/stage0-reconciliation-schema-v2-a3adf1ccf-astra-2026-09-16/REVIEW.md`

The six qualified package files had these SHA-256 values after the gate:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `8e186a96e4974abe936c5ace79f84527d7495e32a6e3925efe367de9c8601370` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `9bf01f04c9292d5f3a8db41103440e69ff9751d99af73567572d9c07294e49b3` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33` |

## Command and result

Run serially under the campaign build lease:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 \
  make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Migration suite: `61` tests passed in `35.055s`.
- Occurrence-schema suite: `142` tests passed in `1318.460s`.

The occurrence suite printed expected diagnostics from negative fixtures and
finished with `OK`. No traceback, assertion failure, timeout, or stalled
subprocess occurred.

## Immutability

- Candidate ledger SHA-256:
  `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256:
  `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`

Both hashes match their frozen pre-gate values. The controller's unrelated
untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` was preserved.

This receipt qualifies the repeated package gate. Final whole-package review
and controlled integration remain separate. It does not accept a language
Stage 0 census, authorize Stage 1, modify the migration ledger, or authorize a
push.
