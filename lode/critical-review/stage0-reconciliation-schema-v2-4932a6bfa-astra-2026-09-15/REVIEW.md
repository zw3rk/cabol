**REJECT — declaration sensitivity is repaired, but the required constructor graph qualification remains incomplete.**

Candidate: `4932a6bfab991762c74924650c9a7993a5f1f9f1`  
Reviewed correction: `1c6d0332633c8247d3cc60f8b355582208fc2959..4932a6bfab991762c74924650c9a7993a5f1f9f1`  
Evidence: [independent review probes and results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-4932-independent-_a5uubvw)

I consulted applicable instructions, the active five-language goal, frozen constructor work order, nullary design decision, preserved R7 rejection, and earlier constructor reviews. No applicable `CONTEXT.md` was found. The candidate remained clean and immutable.

1. **P1 — the new graph cases do not exercise the missing qualified, ordinary, or multiple-output cycle obligations.**

   The negative at [test line 4785](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4785), repeated through the catalog at [line 4978](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4978), adds `plan.dependencies = ["local-boxed"]` in both authorities. Each authority then has its own cycle:

   ```text
   plan --declared dependency--> local-boxed
   local-boxed --constructor input--> plan
   ```

   Neither a qualified edge nor an inferred ordinary-occurrence edge is required for either cycle. The multiple-output assertion at [line 4772](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4772) checks the fixture’s product IDs; it does not establish that graph construction preserves both outputs.

   I ran both newly added graph methods against three separate schema mutants, changing only graph-edge handling and patching both test and checker schema references:

   | Narrow mutation | Tests | Failures | Errors |
   |---|---:|---:|---:|
   | Omit qualified constructor input edges | 2 | 0 | 0 |
   | Keep only the last ordinary product from each producer | 2 | 0 | 0 |
   | Omit inferred ordinary-occurrence input edges | 2 | 0 | 0 |

   **All three mutants survive.** The new tests still obtain their exact namespaced-cycle diagnostic from the remaining local cycles.

   The new constructors do improve expression/argument spans and source-hash links. Their valid DAG and same-local-ID controls pass. However, the old constructor graph method at [line 4669](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4669) remains unchanged: it substitutes typed product resolutions into literal-constructor fixtures, uses whole-expression argument spans in several cases, and exercises its qualified cycle only directly.

   **Required correction:** retain faithful, separately paired cases whose cycles actually require the qualified constructor edge, the ordinary inferred edge, and each relevant output from one producer. Exercise these through complete catalog enrollments and all required public paths. Remove one intended edge to obtain the zero-error DAG control. Keep the exact namespaced-cycle assertion. Type substitutions and inconsistent output references cannot supply this coverage.

   Evidence: `review_probe.py`, the three `*-schema.py` mutants, `graph-results.json`, and corresponding mutant logs.

2. **P1 — the new public enrollment still lacks valid final-audit and CLI controls.**

   The method builds a populated `document` at [line 4888](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4888), but never uses it. At [line 4925](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4925), it instead writes `{"rows": rows}` as the ledger. The rows retain an unobserved compile stage at [line 4883](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4883).

   Permanent clean assertions cover direct authority validation, the catalog loader, and non-final schema audit. Document validation, final schema audit, and both CLI controls are omitted.

   I collected those omitted paths immediately before the permanent mutations, using the exact enrolled control:

   | Omitted clean-control path | Actual result |
   |---|---|
   | `checker.validate_document` | `[]`, with the same incomplete document supplied as expected and actual |
   | `schema.audit_document(..., final=True)` | Four errors: two unobserved stages and two unresolved `execute` dependencies |
   | `checker.main --stage0-audit` | Status **1**, missing/frozen metadata diagnostics |
   | `checker.main --audit` | Status **1**, missing/frozen metadata diagnostics |

   CLI diagnostics include `migration ledger frozen field drifted: schema`, omitted authority/catalog metadata, and missing frozen row fields. The scratch ledger remained unchanged during this collection, but the new permanent method contains no before/after ledger assertion.

   **Required correction:** use a complete document derived from the real expected-document construction under each actual enrollment’s pins. Supply coherent observation/dependency evidence for a final-audit positive. Permanently require exactly zero errors/status on all seven control routes, and preserve ledger bytes. Retain the existing exact negative diagnostics.

   Evidence: `control-collector-source.py`, `graph-public-controls.json`, `graph-control-context.json`, and `graph-control-document.json`.

The R7 declaration-sensitivity defect is corrected:

- Both A→B and B→A select the existing foreign `constructor-plan` product.
- Removing its declaration preserves the ordinary occurrence’s `B.plan` declaration.
- Direct negatives require only the exact constructor declaration diagnostic, with no unknown-target alternative.
- Complete two-authority enrollments exercise all seven negative routes.
- Removing **only** the constructor declaration refusal causes **16 assertion failures, zero test errors**: two direct cases plus both directions across seven public routes.

This establishes the negative assertions’ sensitivity. Finding 2 still prevents claiming complete paired public qualification.

The prior repairs and coverage remain intact:

- **Alias agreement:** removing only its refusal causes both selected permanent methods to fail: **2 failures, zero errors**.
- **Structured malformed results:** list/map constructor-kind baselines pass across **14 calls**. Restoring the unsafe membership check causes **14 permanent assertion failures**, independently selecting each route, with zero test errors.
- **Reused helper metadata:** unchanged, renamed-output, and renamed-literal controls still reuse one helper context successfully. The complete positive-helper method passes.
- **A01–A15:** all fifteen identities remain; **105 public calls** pass their intended assertions.
- **Nullary:** all four attacks reject across **28 baseline calls**. Removing only the unconditional refusal causes **28 assertion failures**, independently across all seven routes, with zero test errors.
- **Source-plus-typed-product sidecar:** its permanent positive and five negative cases pass.
- **Fixed catalog:** the permanent loader test passes. An additional unchanged seven-route control passes; changing proof bytes without repinning then produces `hash drifted` through the real loader and both CLI flags. Ledger bytes remain unchanged.
- **No coverage deletion:** AST comparison finds **81 → 83** test methods, none removed. Only the existing declaration method changes; both graph methods are additions. The public constructor matrix remains unchanged.

Focused baseline command, exit **0** — **8 tests passed in 10.870 seconds**:

```sh
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_product_inputs_require_exact_alias_and_foreign_edges \
  OccurrenceSchemaV2Test.test_constructor_graph_matrix_has_faithful_dags_cycles_and_multiple_outputs \
  OccurrenceSchemaV2Test.test_constructor_graph_catalog_enrollment_covers_all_public_routes \
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls \
  OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment \
  OccurrenceSchemaV2Test.test_constructor_proof_argument_graph \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

Additional collectors each exited **0**, under `env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B`, using the evidence directory as their script prefix:

```text
review_probe.py declaration
review_probe.py graph
review_probe.py controls
retained_probe.py matrix
retained_probe.py kind
retained_probe.py nullary
retained_probe.py alias
```

`fixed_catalog_probe.py` also exited **0**, with a 30-second bound. Collector success means collection completed; deliberate assertion failures and surviving mutants are reported above.

Base ancestry and both diff checks pass. The correction changes only the authorized test file: **365 insertions, 66 deletions**. Final status is empty; HEAD remains exact. Schema, test, and checker bytes match HEAD.

No full Make gate, complete constructor matrix, broad sensitivity sweep, compiler, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran. No build lease was requested or held. I created no repository review archive. **The bounded constructor tranche remains rejected pending the graph and public-control corrections.**
