**REJECT — the cumulative constructor tranche still has a graph-closure bypass.**

Reviewed clean commit `3a679cfc0f671d6846289844f40b8a0af2dd7b65`, cumulative base `6a7a180681c753c20078cd24215f36893d1d6674`: **47 commits, two authorized files**. The active goal, frozen constructor work order, 28 preserved schema reviews, focused 3a67 acceptance and full-gate receipt were consulted.

1. **P1 — a null authority qualifier silently removes a constructor edge from the combined graph.**

   At [schema line 1424](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1424), `authority_id: null` follows local product validation. At [line 1724](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1724), graph construction instead converts it to `"None"`. That target does not resolve, so its dependency edge disappears.

   A source-faithful fixture contains this cycle:

   ```text
   A.local-boxed → A.plan → B.plan → A.local-boxed
   ```

   Changing only the local constructor argument’s qualifier to JSON `null`, then refreshing its semantic digest and enrollment, produces:

   | Variant | Five API routes | Both CLI routes |
   |---|---|---|
   | Qualifier omitted | Exact namespaced-cycle diagnostic | Status 1 |
   | Explicit local qualifier `"A"` | Exact namespaced-cycle diagnostic | Status 1 |
   | Explicit `null` | **All `[]`** | **Status 0, empty stderr** |
   | Actual source-rewritten DAG | All `[]` | Status 0 |

   All **28 route results** preserve ledger bytes. Document validation uses freshly computed `checker.expected_document`. Four exact cycle/DAG hosts compile with enrolled Fixture bytes and typed peer stubs, including declared sink, constructor and argument types. These are individual host checks, not execution or complete cyclic-module compilation.

   The null mutation changes no source, span, type, proof, product or receipt. Its exact differences are the qualifier and the recomputed semantic digest. [Reproducer and complete evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3a67-cumulative-kgus4m7m).

   **Required correction:** validate supplied qualifiers before graph construction and use consistent resolved identities in local and combined graphs. A present null qualifier must not erase an edge. Add this mixed-cycle regression with omitted, explicit-local, malformed and source-rewritten DAG controls through all seven routes.

The earlier repairs remain present: exclusive canonical direct proofs, exact source/host/output bindings, argument aliases and foreign declarations, fail-closed nullary construction, retained outputs and projections, corrected source-changing DAGs, and the authority-bound sidecar compiler helper. C01–C10/A01–A15 remain in the permanent public matrix. No new compatibility mechanism or source-name admission was introduced.

Independent bounded verification passed:

- Five focused tests in **11.367s**: reused enrollment controls, graph compiler checks, sidecar compiler checks, malformed constructor routes, and enrolled cycle/DAG pairs.
- Complete `test_constructor_proof_public_matrix` in **15.738s**.
- Counterexample collector: **28 route results and four compiler probes**, exit 0 as a collector. Its seven false accepts remain the finding above.
- Ancestry, diff checks and final clean-tree checks pass. Test inventory is **74 → 92**, without removals or duplicate definitions.

[Exact commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3a67-cumulative-kgus4m7m/commands.json) are retained. Focused tests used 60-second limits; the collector used 45 seconds; individual OCaml 5.3.0 probes used 15 seconds.

The official full-gate receipt matches the exact current schema, test and checker hashes. It records **48 legacy plus 92 schema tests passing**. I did not rerun that gate.

```text
schema:
18f3e5437408c010866664ce888df6c45ae967e99b0043c8172935b2af50986b
tests:
07bdc44d2260ca7f943d137e50630492d44f1af6852b0434f6769177ca23d3b1
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

An initial collector attempt selected an incompatible DAG helper and stopped with `StopIteration`; its source is preserved. The corrected source-rewritten control completed successfully.

No comprehensive predicate-removal sweep, deferred schema tranche, heavyweight build, repository edit, integration, push or deployment ran. The constructor tranche requires correction and fresh review before acceptance.
