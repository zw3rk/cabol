**REJECT — the route assertions are repaired, but the permanent compiler check still does not prove exact callee and argument identity.**

Reviewed clean commit `c2c7a4d5792e826ec4ad793fa6db1c8c3187a98f`, against `587249522d0ec6ddf9930fc0909e57edf5eb73c0`.

**P2:** [Lines 5892–5903](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5892) check the callee with `startswith`, then compile the original expression and the enrolled argument independently. Two independent mutations survive the entire mixed-cycle/DAG test:

- Change B’s enrolled sink from `Fixture.duplicate` to nonexistent `Fixture.dupli`. The prefix assertion passes; OCaml still compiles `Fixture.duplicate`.
- Move B’s enrolled argument span from `A.local_boxed` to the later `A.constructor_plan`, outside the ordinary call. Keep its resolution as product `local-boxed`. Both expressions have type `Fixture.plan`, so the separate annotations pass without detecting the wrong argument occurrence.

Both mutant runs finish with **zero failures and zero errors**. This leaves part of the previous exact-identity finding unresolved. Bind the complete callee and argument span to the same source application, then type-check the application using those enrolled identities. Add permanent negative controls for both mutations. No production broadening is needed.

The remaining requested corrections pass:

- The unmodified B fixture now enrolls `Fixture.duplicate` correctly. Its exact application is `Fixture.duplicate A.local_boxed`, with argument type `Fixture.plan` and result type `Fixture.plan * Fixture.plan`.
- Four captured OCaml compiler invocations use the same A/B host bytes exercised by the mixed-cycle and source-rewritten DAG route tests. All return 0.
- **70 route results** across omitted/local/null cycles, six malformed qualifiers and the DAG meet expectations. All API results are lists of diagnostic strings. CLI statuses are actual integers: 1 for rejection and 0 for the DAG.
- Empty string, Boolean, integer, array, object and unknown foreign qualifiers produce qualifier diagnostics on every route. Every ledger comparison remains unchanged.
- The six-of-seven false-accept mutant is **killed with six route failures**.
- Production code is byte-identical to accepted fix `587249522`. The two new commits change only the test file. The cumulative 51-commit range stays within the two-file ACL.

Focused command, exit **0**, four tests passed in **14.059s**:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes OccurrenceSchemaV2Test.test_ordinary_cycle_dag_rewrites_source_and_keeps_reverse_edge
```

Independent capture and mutation probes each used a separate 60-second bound; individual OCaml invocations retained their 15-second bounds. `git diff --check` passes. Final HEAD and clean status are unchanged.

Final SHA-256 values:

```text
schema: e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests: ffaf13fd9dc38729721c05fbae84260c100d2a02afe7ada89f47acb0189ec192
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
phase8 ledger: 1fb684e8122956035e1db6d0c96f4d9c81a46f6d3a98ca58d8fdc7eb09689375
controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No repository edits, persistent review files, full gate, heavyweight build or integration ran. Compiler evidence covers individual hosts with typed peer stubs; it does not establish cyclic-module execution.
