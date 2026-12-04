**REJECT — the public-control repair works, but ordinary-edge and multiple-output graph qualification remains incomplete.**

Candidate: `4ce2d5a2b0d763ea692c9d3d4266bf628b1463f0`  
Correction base: `4932a6bfab991762c74924650c9a7993a5f1f9f1`  
Evidence: [independent probes, mutation sources, logs, and hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-4ce2-independent-fa7idotw)

1. **P1 — two required graph mutations still survive all three permanent graph methods.**

   I independently recreated the three narrow mutations, patching both the test module’s schema reference and the checker’s schema reference:

   | Mutation | Tests | Assertion failures | Test errors |
   |---|---:|---:|---:|
   | Omit qualified constructor context edges | 3 | 15 | 0 |
   | Keep only the last ordinary output per producer | 3 | **0** | 0 |
   | Omit inferred ordinary-occurrence context edges | 3 | **0** | 0 |

   The qualified-constructor repair is effective: its mutation fails the direct case and both authority directions across all seven public routes.

   The remaining cases do not establish their claimed context-graph obligations:

   - The ordinary case at [line 4933](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4933) requires only `product provenance contains a cycle`. The local graph supplies that diagnostic even when the namespaced ordinary edge is missing.
   - The multiple-output cases at [line 4944](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4944) create `plan → local-boxed → plan` and `constructor-plan → second-boxed → constructor-plan`. Each cycle uses an explicit product dependency and a constructor input. Neither needs an ordinary producer-output edge.
   - The public graph negative at [line 5203](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5203) now needs qualified constructor edges, but neither ordinary edges nor preservation of each producer output. The new ordinary and multiple-output cases remain direct-only.

   **Required correction:** add separately paired graphs whose cycles require the namespaced ordinary edge and each output of the same ordinary producer. Removing the intended edge must yield exactly zero errors. Exercise those cases through complete enrollments and all seven public routes, require the exact namespaced-cycle diagnostic, and demonstrate that both surviving mutants fail.

The prior public-control P1 is repaired. The permanent enrollment now uses a complete document, coherent observed receipt evidence, and closed execution dependencies. Its clean controls pass all seven routes. I additionally validated against a freshly constructed `checker.expected_document(root)`: all five list results were exactly `[]`; both CLI flags returned integer status **0** with empty stderr. The scratch ledger stayed unchanged.

The initial independent control collector reversed `validate_document(expected, actual)` arguments. That result is preserved separately and is **not** finding evidence; the corrected collection passes.

Retained checks remain effective:

- **C01–C10 and ten related constructor cases:** 140 public calls pass their intended refusal assertions.
- **A01–A15:** all fifteen identities remain, with 105 passing public calls.
- **Malformed list/map constructor kinds:** 14 structured baseline refusals. Restoring unsafe membership yields 14 permanent assertion failures across independently selected routes, zero test errors.
- **Nullary:** 28 baseline refusals. Removing only the unconditional refusal yields 28 assertion failures across independently selected routes, zero test errors.
- **Declaration sensitivity:** removing only constructor declaration refusal yields 16 assertion failures, zero errors.
- **Alias agreement:** removing only its refusal yields two assertion failures, zero errors.
- **Reused helper metadata, valid constructor controls, argument graph, and source-plus-typed-product sidecar:** selected permanent methods pass.
- **Fixed catalog:** unchanged control passes all seven routes; unrepinned proof substitution rejects for `hash drifted` through the real loader and both CLI flags. Ledger bytes remain unchanged.
- **Coverage preservation:** 83 → 84 test methods; none removed. Only the existing public graph method changes, plus one new graph method.

The focused baseline exited **0**, with **9 tests passing in 15.061 seconds**:

```sh
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_edge_specific_cycles_have_zero_error_dag_controls \
  OccurrenceSchemaV2Test.test_constructor_graph_matrix_has_faithful_dags_cycles_and_multiple_outputs \
  OccurrenceSchemaV2Test.test_constructor_graph_catalog_enrollment_covers_all_public_routes \
  OccurrenceSchemaV2Test.test_constructor_product_inputs_require_exact_alias_and_foreign_edges \
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls \
  OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment \
  OccurrenceSchemaV2Test.test_constructor_proof_argument_graph \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

Each following collector used `env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B`, with the evidence directory as its script prefix, and exited **0**:

```text
graph_mutants.py
review_probe.py controls
review_probe.py declaration
retained_probe.py matrix
retained_probe.py core
retained_probe.py kind
retained_probe.py nullary
retained_probe.py alias
```

`fixed_catalog_probe.py` exited **0** under the same prefix with a **30-second** bound. Collector success means collection completed; surviving mutants and deliberate assertion failures are reported above.

Both bases are ancestors. Diff checks pass. The correction changes only the authorized test file, **231 insertions and 3 deletions**. The cumulative constructor tranche from `6a7a180681c753c20078cd24215f36893d1d6674` changes exactly the two authorized files. Initial and final candidate status are empty; HEAD remains exact.

Final SHA-256 values, unchanged during review:

```text
schema:
5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test:
cb8b1e84ec9a7b099300cd8af4c10cf93b1cb45f245eb99e3f9ed9e9fe2a0022
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate migration ledger — 10,818,856 bytes:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller migration ledger — 11,628,007 bytes:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No Make/full/heavy gate, complete shape matrix, compiler, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran. No build lease was requested. The bounded constructor tranche remains rejected pending the graph correction above.
