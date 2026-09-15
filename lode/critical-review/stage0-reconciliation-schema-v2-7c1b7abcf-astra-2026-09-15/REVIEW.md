**REJECT — mutation sensitivity is repaired, but the required source-faithful DAG controls remain missing.**

Candidate: `7c1b7abcffe23ed15b9094c41e4a1be395751070`  
Evidence: [independent probes, sources, results, logs, and hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-7c1-independent-adskpht6)

1. **P1 — the new DAG controls remove dependencies from annotations while retaining them in the enrolled source.**

   At [line 5276](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5276) and [line 5289](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5289), the controls relabel `B.plan` from a qualified product to a source literal. Both retain the exact host:

   ```ocaml
   let plan = Fixture.transform B.plan
   ```

   They also retain its `typed-input` role. The records labelled `literal` contain the unquoted bytes `B.plan`; they provide no source declaration that changes this expression’s meaning. The source dependency remains present.

   The new B hosts have additional verified mismatches:

   - [Line 608](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:608) passes `A.plan` to `Fixture.compile`, whose enrolled definition requires `string`.
   - [Line 658](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:658) inserts the registry ID `constructor-plan` directly into OCaml source as `A.constructor-plan`.

   Independent `ocamlc -c` probes used each exact B host and enrolled Fixture module, with a typed A stub to isolate these defects. Both exited **2**:

   ```text
   A.plan has type Fixture.plan but an expression was expected of type string
   Unbound value "A.constructor"
   ```

   Thus the zero-error controls and refreshed success receipts establish consistency with the edited annotations, but not the required faithful source graph.

   **Required correction:** use matching typed calls and valid host identifiers. Construct DAG controls whose enrolled source actually removes the intended dependency, then update their spans, hashes, census enrollment, and receipts coherently. Keep the repaired exact diagnostics and seven-route assertions.

The graph sensitivity repair itself works:

| Independent mutation | Tests | Assertion failures | Errors |
|---|---:|---:|---:|
| Omit inferred ordinary context edges | 4 | 21 | 0 |
| Keep only the last ordinary output | 4 | 14 | 0 |
| Omit only qualified constructor context edges | 4 | 15 | 0 |
| Omit only A’s `plan` output edge | 1 | 14 | 0 |
| Omit only A’s `constructor-plan` output edge | 1 | 7 | 0 |

The graph snapshots confirm that each selected output edge participates in its intended cycle. The ordinary DAG removes one edge; each multiple-output DAG removes both A output edges.

All three annotated cycle/DAG pairs reach complete enrollment and all seven routes. Cycles produce the exact namespaced-cycle diagnostic. DAGs return five exact empty error lists and two CLI statuses **0**, with empty stderr. Independent validation against freshly computed `checker.expected_document(root)` also passes. Scratch ledgers remain unchanged.

Retained checks passed:

- C01–C10 and ten related cases: **140 public calls**.
- A01–A15: all identities retained, **105 public calls**.
- Malformed list/map kinds: **14 baseline refusals**; unsafe-membership mutation causes **14 assertion failures, zero errors**.
- Nullary: **28 baseline refusals**; refusal-removal mutation causes **28 assertion failures, zero errors**.
- Declaration-removal mutation: **16 assertion failures, zero errors**.
- Alias-refusal mutation: **2 assertion failures, zero errors**.
- Constructor controls, reused enrollment helper, argument graph, and source-plus-product sidecar pass.
- Fixed catalog: seven clean controls pass; unrepinned substitution produces `hash drifted` through the loader and both CLI flags. Ledger unchanged.

The focused baseline exited **0**: **10 tests passed in 12.940 seconds**.

```sh
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_edge_specific_cycles_have_zero_error_dag_controls \
  OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes \
  OccurrenceSchemaV2Test.test_constructor_graph_matrix_has_faithful_dags_cycles_and_multiple_outputs \
  OccurrenceSchemaV2Test.test_constructor_graph_catalog_enrollment_covers_all_public_routes \
  OccurrenceSchemaV2Test.test_constructor_product_inputs_require_exact_alias_and_foreign_edges \
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls \
  OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment \
  OccurrenceSchemaV2Test.test_constructor_proof_argument_graph \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

From the candidate worktree, each collector below used the same environment and **60-second timeout** prefix, with its script under the linked evidence directory. All exited **0**; deliberate mutation failures are reported above.

```text
python3 -B …/probe.py graph
python3 -B …/probe.py controls
python3 -B …/probe.py matrix
python3 -B …/probe.py kind
python3 -B …/probe.py nullary
python3 -B …/probe.py declaration
python3 -B …/probe.py alias
python3 -B …/edge_precision.py
```

`fixed_catalog.py` exited **0** under a **30-second** bound. The two `ocamlc -c` probes each had a **15-second subprocess timeout**.

Both specified bases are ancestors. Diff checks pass. Correction: **338 test-only insertions**. Cumulative tranche: exactly the authorized schema and test files. Test methods: **84 → 85**, with no existing method changed or removed. Initial and final status are empty; HEAD remains exact.

Final SHA-256 values remained unchanged:

```text
schema:
5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test:
54d6036c561b1f875bc265c696f15d6f3ad53b644a4c171ede242cd66b6bfaf9
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger — 10,818,856 bytes:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger — 11,628,007 bytes:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No Make/full/heavy gate, complete shape matrix, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran. Only scratch probe files and bounded compiler probes were created outside the repository.
