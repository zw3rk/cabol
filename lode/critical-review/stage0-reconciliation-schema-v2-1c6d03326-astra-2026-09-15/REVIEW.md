**REJECT — R7 fixes the implementation defects, but constructor qualification still lacks required permanent coverage.**

Candidate: `1c6d0332633c8247d3cc60f8b355582208fc2959`  
Reviewed correction: `8ceafc977..1c6d0332633c8247d3cc60f8b355582208fc2959`  
Evidence: [/tmp/schema-v2-1c6d-review-U5UleP](/tmp/schema-v2-1c6d-review-U5UleP)

I consulted applicable instructions, the active five-language goal, the preserved rejection, frozen constructor work order, earlier nullary review, and nullary design decision. No applicable `CONTEXT.md` was found. The candidate stayed clean and immutable.

1. **P1 — the new foreign-declaration tests do not detect removal of the rule.**

   The negative at [test line 4671](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4671) clears A’s declarations even though A’s ordinary occurrence already requires its B-product declaration. Its broad `cross-authority|untrusted authority` assertion can therefore pass without checking constructor admission.

   The seven-route negative at [line 4796](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4796) selects the nonexistent authority `"foreign"` and accepts either the declaration diagnostic **or** the older unknown-product diagnostic. It also cannot isolate the new rule.

   I removed only the constructor declaration refusal at [schema line 1424](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1424). These three permanent methods still pass: **3 tests, zero failures, zero errors**:

   - `test_constructor_product_inputs_require_exact_alias_and_foreign_edges`
   - `test_faithful_constructor_sidecar_consumes_source_and_typed_product`
   - `test_constructor_proof_argument_graph`

   Independent faithful fixtures demonstrate the distinction. A constructor consumes an existing foreign product whose declaration is unnecessary to the ordinary occurrences. At the candidate, missing declarations reject with the intended constructor diagnostic in both A→B and B→A directions. Adding the declaration produces exactly zero errors. Both direct validation and the real catalog loader agree when started from either authority.

   With only the new refusal removed, the undeclared cases become **eight false accepts**: two directions × two starting authorities × two routes. The declared controls remain valid.

   **Required correction:** permanently retain these paired known-target cases in both directions. Keep all ordinary-occurrence declarations intact. Require the exact constructor declaration diagnostic, with no unknown-target alternative. Exercise complete enrollment through the real catalog loader and the required public routes. Removing only this refusal must fail each selected route’s permanent assertion.

   Evidence: `declaration-schema.py`, `declaration-mutant-permanent.log`, `graph_probe.py`, `graph-results.json`, and retained temporary Git enrollments.

2. **P1 — the frozen constructor graph matrix remains incomplete.**

   The constructor graph method at [line 4567](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4567) remains unchanged. It tests direct validation, substitutes product resolutions into literal-constructor fixtures, and uses whole-expression spans for several supposed arguments. Its qualified cycle still never reaches a catalog enrollment.

   The new sidecar matrix does not supply the missing graph cases:

   - `declared-type-substitution`, [line 4794](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4794), changes a type. It does not add a declared product dependency.
   - `multiple-output-substitution`, [line 4788](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4788), changes one producer’s `output_ref`, leaving its proof inconsistent. It does not test preservation of multiple product outputs from one producer.
   - The qualified case selects an unknown authority rather than a complete enrolled constructor graph.

   **Required correction:** add faithful constructor-specific mixed ordinary/constructor cycles, declared/inferred mixed cycles, multiple-output graph coverage, valid DAGs, and qualified same-local-ID controls. Preserve actual constructor/argument spans and source links. Exercise complete qualified graphs through the real catalog loader and the required public routes, with exact cycle diagnostics and paired zero-error controls.

   My independent faithful mixed DAG passes direct validation and catalog loading from both authorities. Its paired mixed constructor/ordinary/qualified cycle rejects with `namespaced product provenance contains a cycle`. This supports the current implementation; it does not replace the missing permanent tests.

   Evidence: `mixed_graph_checks.py`, `mixed-graph.log`, and `graph-checks.json`.

The remaining prior findings are corrected, within the verification limits below:

- **Product alias agreement:** the implementation now rejects conflicting `product_ref` and `product_id`. Faithful direct/catalog probes reject the previous false accept. Removing only the alias refusal causes both selected permanent methods to fail: **2 tests, 2 failures, zero test errors**.
- **Malformed-result assertions:** shape/hash/span assertions now require structured API errors, intended diagnostics, and integer nonzero CLI statuses. Restoring the former unsafe constructor-kind membership check makes the permanent list/map assertions fail independently on all seven routes: **14 assertion failures, zero test errors**. Baseline list/map cases pass their intended assertions.
- **Reused helper metadata:** [line 5006](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5006) derives expected authority/catalog hashes from each enrollment. The unchanged, renamed-output, and renamed-literal controls now reuse one helper context and pass all seven routes.
- **A01–A15:** all fifteen original identities remain. Their restored seven-route loop produced **105 calls**, all passing the intended negative assertions. No adjacent case or route was dropped.
- **Faithful source-plus-product sidecar:** the new `Fixture.Box source plan` control retains distinct source and typed-product arguments and passes all seven routes. Its five public mutations pass their negative assertions, subject to finding 1’s sensitivity limitation.
- **Fixed catalog:** the new permanent test first accepts the enrolled constructor, then changes proof bytes without repinning and requires `hash drifted` through the real loader. It passes. I did not independently replay this new case through both CLI flags.
- **Nullary:** fail-closed behavior remains intact. All four attacks reject across all seven routes: **28 baseline calls**. Removing only the unconditional refusal makes all four permanent assertions fail independently on each route: **28 assertion failures, zero test errors**. No candidate-selected admission mechanism was introduced.

Focused commands and outcomes:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls \
  OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment \
  OccurrenceSchemaV2Test.test_constructor_proof_argument_graph \
  OccurrenceSchemaV2Test.test_constructor_product_inputs_require_exact_alias_and_foreign_edges \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

Exit 0: **6 tests passed in 11.123 seconds**.

The following collectors each ran under `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B`, with the evidence directory as their script prefix:

```text
review_probe.py declaration
review_probe.py matrix
review_probe.py kind
review_probe.py nullary
review_probe.py alias
graph_probe.py
mixed_graph_checks.py
```

All collectors exited 0. Their recorded unittest failures are deliberate sensitivity results. An initial graph collection used paths outside the expected ownership mapping; those loader results were discarded. The corrected collection uses known CABOL-owned paths and has clean paired controls.

Both diff checks and base ancestry pass. Only the two authorized files changed: **348 insertions, 17 deletions**. Test methods increased from 78 to 81. Final status is empty; HEAD remains the exact candidate, and schema/test/checker bytes match HEAD.

No full Make gate, complete constructor matrix, broad sensitivity sweep, compiler, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran. No build lease was requested or held. **The two remaining findings require correction and fresh review before this tranche can be accepted.**
