# Schema v2 `b02fbf2d5` bounded Astra review

**REJECT. `b02fbf2d547cee90a7753c8f57d476c9f5a058cd` is not ready for the full gate.** The test corrections improve diagnostics and publication checks, but the retained delimiter matrix and sensitivity evidence remain incomplete.

Only the occurrence test file changed. The production schema hash is unchanged:

```text
0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae
```

## 1. The enrolled delimiter test contains only one ordinary DAG

Despite its name, `test_enrolled_delimiter_identity_collision_has_dag_and_cycle_controls` at `scripts/test/family/test_locked_surface_occurrence_schema.py:3953` creates no cycle. It also lacks a non-colliding delimiter control, constructor delimiter edges, and declared-dependency delimiter edges. It checks the single collision DAG through enrollment, derivation and commands successfully. The synthetic helper tests and ordinary non-delimiter cycle tests do not replace the missing enrolled cases.

## 2. Graph refusal commands still lack complete assertions

The expanded graph-edge test at `scripts/test/family/test_locked_surface_occurrence_schema.py:8541` checks subprocess failure status and absence of traceback, but does not require the cycle diagnostic or assert the new per-command publication snapshots. Its cycle cases use only existing output.

The public unknown-tail test likewise does not assert the newly collected subprocess hash/inode/mtime snapshots. Collecting these values is not a preservation assertion.

## 3. Required sensitivity evidence is absent

No new narrow mutation controls appear in the diff, and the controller confirmed that no separate sensitivity receipt exists. Restoring Python equality, recursive traversal or delimiter joining—and removing cycle detection—must fail the corresponding intended assertions while valid controls remain valid.

The following corrections are sound on inspection:

- Receipt matching-integer controls now exercise actual commands for existing output.
- Receipt, malformed-reference and malformed-qualifier negatives assert per-command bytes/hash/inode/mtime preservation or continued absence.
- Malformed qualifiers now cover existing and absent outputs.
- Output inventories are checked separately for each authority.
- Malformed `product_ref` cases now require the exact diagnostic `producer local-constructor names an unknown product input`.

That diagnostic correction matches the production validation branch for these local references. It strengthens the former broad assertions; it does not weaken production behavior. The reported earlier 21-case failure has no standalone preserved receipt, so it is not independently verified evidence.

The bounded check completed:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_enrolled_delimiter_identity_collision_has_dag_and_cycle_controls -v
```

**Exit 0; one test passed in 3.352 seconds.** This verifies the single enrolled DAG that the method actually contains.

The smallest remaining correction is test-only: finish the enrolled delimiter DAG/control/cycle cases across all three edge families, require exact graph diagnostics and existing/absent preservation after actual commands, and retain the four requested sensitivity results. No candidate edits or full gate ran. No integration approval is granted.
