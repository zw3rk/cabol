# Schema v2 `c272fc690` cumulative Astra review

**REJECT — `c272fc6905aaff309eb4fb32d9a8dee96f49e217` is not ready for integration preparation.** The full gate passed, but cumulative review confirmed one active publication defect.

## P2: `--write` republishes a forbidden reconciliation alias

The publication preflight in `scripts/test/family/check_locked_surface_migration_ledger.py:2250` omits `_reject_reconciliation_alias`. `merge_evidence` preserves `consumer_reconciliation`, then `os.replace` publishes it.

Starting from the valid enrolled runtime fixture, adding this field produced:

```python
row["consumer_reconciliation"] = {
    "schema": "cabol.family.reconciliation/v2",
    "authority_id": "absent",
}
```

| Actual subprocess | Status | Result |
|---|---:|---|
| `--stage0-audit` | 1 | Unsupported-field diagnostic; output preserved |
| `--audit` | 1 | Same diagnostic; output preserved |
| `--write` | 0 | Empty stderr; inode changed from `247160961` to `247160969` |

The forbidden field remains in the published bytes. Their SHA-256 remains `49d4e929b6e4aac5c1c2b21cf15b46c4c2fe0f7e47f85435069c9047548c8da9`; unchanged bytes do not establish refusal. The in-process observer records one real replacement. Equal, null, list and empty-object alias values behave identically. The canonical control passes all three commands.

This remains within preserved scope. The earlier `5c8879b3b` review requires alias rejection by presence. The e69 cumulative review requires structural refusal before publication. Deferred migration work does not waive this checker boundary.

## Smallest correction

Reject the alias by presence before evidence merge and publication. Retain canonical refresh controls and add actual `--write` negatives for all alias shapes. Require status 1, the intended diagnostic, no traceback, no replacement, and unchanged bytes/hash/inode/mtime. Legitimate refreshes must remain possible without final semantic closure.

The bounded collector completed with exit 0:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-c272-checker-subreview-8ua_8u2n/publication-probe.py
```

The controller gate receipt reports 61 migration and 157 occurrence tests passing. AST counts match with no duplicate test names. All six package files and both real ledgers retained bytes, hashes, inode and mtime during review.

Existing deferrals remain:

- **P:** pinned real-source semantics and complete source census.
- **M:** complete one-shot migration-conflict grammar and preservation matrix.
- **R:** permanent original 92-case matrix with exact identities and expectations.
- **A:** final independent original-package acceptance from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`.

Verified SHA-256 values:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `check_locked_surface_migration_ledger.py` | `939aa4cf813fc1dbcb4f5d055bdd6ebe26cc51cbd4d02936905c974352860afa` |
| `locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `test_locked_surface_migration_ledger.py` | `8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961` |
| `test_locked_surface_occurrence_schema.py` | `26e5932bcd8837698fa7622278acf072ff28ad792dd8862b7d25e6bf0ed056a0` |

This review does not authorize integration, language census, real-ledger publication, Stage 0 exit or Stage 1.
