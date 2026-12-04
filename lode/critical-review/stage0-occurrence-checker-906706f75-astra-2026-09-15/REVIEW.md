# Stage 0 occurrence checker `906706f75` — Astra review

**REQUEST CHANGES — one acceptance blocker remains.**

At `check_locked_surface_migration_ledger.py:497`, `_audit_reconciliation` uses reconciliation-manifest source-row IDs to validate typed-product producer IDs. Producers reference authority sink occurrences.

A valid produced product—and a valid acyclic chain—therefore returns:

```text
loader: []
validation: []
stage0/final:
  cardalog:test.ml: reconciliation typed product product-1
  names unknown producer occurrence sink:producer:1
```

Reproduce against immutable `906706f75`:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 /tmp/cabol-stage0-906-review.py
```

Keep pinned-source manifest IDs distinct from authority occurrence IDs. Producer existence is already checked against authority IDs in `validate_document`.

Verification:

- `PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py`: **46 passed**.
- **94 additional probes passed**, with no exceptions.
- Confirmed final open-resolution rejection, missing/null target rejection, producer type checks, cycle rejection, exact product matching, and canonical kinds.
- Valid direct-construction roots and external resolutions pass.
- `git diff c805b278d 906706f75 --check`: passed.

The prior 112-probe script was unavailable. No repository files were edited; stale tracked authority was excluded.
