# Stage 0 reconciliation schema v2 — full gate result

**PASS.** The accepted `0229f03b0` schema-v2 candidate passed the complete
serialized reconciliation-schema gate.

## Candidate binding

- Commit: `0229f03b0e3c4ec8e11ad5a59c61a002a4827b86`
- Tree: `e0fd39b71cc724e4153976885c260a7739f0a20d`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`
- Worktree status after the gate: clean
- Independent Astra scheduling acceptance:
  `lode/critical-review/stage0-reconciliation-schema-v2-0229f03b0-astra-2026-09-16/REVIEW.md`

The six qualified package files had these SHA-256 values after the gate:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `2ebc16e8ee06fc0a506fe8850330011778d5da1a8c097928506d37f2fb807b36` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `9e0cfd13b0c967375f7597ec07a75dc28df9e1df366322ffef82d9b7ecf2014a` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33` |

## Command and outcome

Run serially under the campaign build lease:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 \
  make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Migration suite: `61` tests passed in `9.876s`.
- Occurrence-schema suite: `141` tests passed in `448.398s`.

The occurrence suite printed the expected diagnostics from negative fixtures.
It finished with `OK`; no traceback, assertion failure, timeout, or stalled
subprocess occurred.

## Immutability

- Candidate ledger SHA-256:
  `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`
- Controller ledger SHA-256:
  `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`

Both hashes match their frozen pre-gate values. The controller's unrelated
untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` was preserved.

This receipt qualifies the complete schema-v2 package gate. It does not accept
any language Stage 0 census, authorize Stage 1, modify the migration ledger, or
authorize a push.
