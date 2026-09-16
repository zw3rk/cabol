# Stage 0 reconciliation schema v2 — deep-JSON full gate

**PASS.** The `2bb047e54` schema-v2 candidate passed the complete serialized
reconciliation-schema gate after the deep-JSON structured-refusal correction.

## Candidate binding

- Commit: `2bb047e54ea4d3ca6a9b718ec43e0885d2e9c308`
- Tree: `389d6cd56eeaeeb6d94b9139c053b2c73235cabb`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`
- Worktree status after the gate: clean
- Independent Astra scheduling acceptance:
  `lode/critical-review/stage0-reconciliation-schema-v2-2bb047e54-astra-2026-09-16/REVIEW.md`

The six qualified package files had these SHA-256 values after the gate:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `ecd694d9c6fb306ad5159c04c6687255cdb16536468b163cef6f169f4ae408aa` |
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

- Migration suite: `61` tests passed in `23.585s`.
- Occurrence-schema suite: `143` tests passed in `1166.051s`.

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
