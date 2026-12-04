**ACCEPT — the exact application binding finding is closed.**

Reviewed clean commit `d48f0231ddc90f7b9091fc95a6a9ea0f84f68c2f`, against rejected `c2c7a4d5792e826ec4ad793fa6db1c8c3187a98f`.

The permanent helper at [line 5881](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5881) now checks argument-span containment, reconstructs `<sink.resolved> <exact argument bytes>`, requires byte equality with the occurrence expression, and compiles that reconstructed application with the enrolled types.

Independent capture confirmed four successful OCaml 5.3.0 invocations. Each compiled exactly the enrolled fixture module, peer stub, host, reconstructed application, and type annotations. These are the same A/B hosts exercised by the cycle and source-rewritten DAG controls.

Independent mutations through the **same permanent helper** were rejected:

- `Fixture.duplicate` → `Fixture.dupli`: exact application mismatch.
- Argument span moved to the later `A.constructor_plan`: containment failure.
- Leading/trailing callee whitespace, a tab, and a partial argument: exact application mismatch.
- Argument spans extending before or after the application: containment failure.
- Incorrect argument or result type: OCaml type error.

The two reported mutations also have permanent negative controls.

All **70 route results** remain correct: three cycle variants, six malformed qualifiers, and the DAG across seven routes. API results contain diagnostic strings; CLI statuses are actual integers, 1 for rejection and 0 for the DAG. All ten ledger comparisons remain unchanged. The six-of-seven false-accept mutation is killed with six failures.

Focused command exited **0**; four tests passed in **15.998s**:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes OccurrenceSchemaV2Test.test_ordinary_cycle_dag_rewrites_source_and_keeps_reverse_edge
```

Independent capture and mutation command exited **0**:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 /tmp/schema-d48-application-review.py
```

Evidence: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d48-application-review-yf242487/evidence.json`, with four captured compiler inputs alongside it.

Production remains byte-identical to `587249522`. The correction changes only tests; no assertions were weakened. The cumulative 52-commit constructor tranche stays within the two-file ACL. `git diff --check` passes; HEAD and clean status remain unchanged.

SHA-256 values:

```text
schema: e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests: 1db8084a46c8d08c08d9e7afc4879e95fb0ddb1fe5c2881acf47c32e0c742d11
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
phase8 ledger: 1fb684e8122956035e1db6d0c96f4d9c81a46f6d3a98ca58d8fdc7eb09689375
controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No repository edits, full gate, heavyweight build, or integration ran. Compiler evidence establishes individual hosts with typed peer stubs; it does not establish cyclic-module execution.
