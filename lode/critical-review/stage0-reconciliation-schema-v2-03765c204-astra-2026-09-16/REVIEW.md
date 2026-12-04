# Schema v2 `03765c204` bounded Astra review

**REJECT. `03765c204a8a974907ff0f0a490d440fac303354` is not ready for the full gate.** The new tests pass, but the retained fixture and assertion requirements are not fully met.

Only the test file changed. The production schema hash remains `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae`.

## 1. Constructor and declared DAG controls are not source-faithful

In the new matrix at `scripts/test/family/test_locked_surface_occurrence_schema.py:4082`, the non-cycle branch changes the foreign constructor input from the qualified product to local `plan`, without changing its source or proof bytes.

A bounded probe extracted the committed fixture builder and confirmed both DAG variants have:

```text
declared_edges: 0
foreign_argument_token: "A.constructor_plan"
foreign_argument_resolution:
  {"kind":"product","product_ref":"plan","type":"Fixture.plan"}
```

Thus `declared-delimiter-control` does not exercise a declared dependency. Both positive fixtures claim a different input from their retained source token. Rewrite the source, spans, proof and hashes consistently, and retain an actual acyclic declared dependency. This is a fixture defect, not a new production-schema finding.

## 2. The sensitivity receipt does not detect delimiter joining

The sensitivity test at line 8788 checks Python tuple/join arithmetic, but its production graph assertions use ordinary identifiers.

The reviewer applied an in-memory mutant that joins graph node and edge tuples with NUL delimiters before traversal:

| Test under that mutant | Result |
|---|---|
| `test_graph_contract_mutation_sensitivity_receipt` | **Passes** |
| `test_graph_traversal_is_iterative_and_qualified_ids_are_structural` | Fails as expected |

The mutation is effective, but the new receipt does not establish its claimed structural-identity sensitivity. Apply each narrow mutation to the production path and require the intended regression assertion to fail, with valid controls checked separately.

## 3. Two assertion gaps remain

The unknown-tail test at line 3927 still does not assert the collected subprocess hash/inode/mtime snapshots.

The new absent-output positive branches at lines 4014 and 4160 omit actual CLI success-status assertions. The preceding in-process write has already created a valid ledger, so all three subprocess commands must return zero.

The ordinary delimiter-cycle negative and expanded ordinary/multiple-output cycle checks now include exact diagnostics and output snapshots.

Bounded verification:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_graph_contract_mutation_sensitivity_receipt \
  OccurrenceSchemaV2Test.test_enrolled_delimiter_identity_collision_has_dag_and_cycle_controls \
  OccurrenceSchemaV2Test.test_enrolled_delimiter_cycle_is_refused_with_output_snapshots \
  OccurrenceSchemaV2Test.test_enrolled_constructor_and_declared_delimiter_matrix -v
```

**Exit 0; four tests passed in 38.293 seconds.** The separate fixture/mutation probe completed under a 20-second bound and confirmed the defects above. `git diff --check` passed.

Finish these test-only corrections and obtain fresh bounded review before scheduling the full gate. No candidate edits or full gate ran. No integration approval is granted.
