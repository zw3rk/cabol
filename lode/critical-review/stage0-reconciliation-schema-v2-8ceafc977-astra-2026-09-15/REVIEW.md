**REJECT — constructor/direct-proof qualification remains incomplete. No later tranche may proceed.**

Candidate: `8ceafc9771aada42f9839906f291ffc010fa4dac`  
Reviewed range: `6a7a180681c753c20078cd24215f36893d1d6674..8ceafc9771aada42f9839906f291ffc010fa4dac`  
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`  
Evidence: [/tmp/schema-v2-8ceafc-independent-Unygzy](/tmp/schema-v2-8ceafc-independent-Unygzy)

This review consulted applicable instructions, the active locked-five-language goal, preserved checkpoint findings, the frozen constructor work order, and the nullary design decision. No applicable `CONTEXT.md` was found. The candidate remained clean and immutable. This decision concerns the bounded constructor tranche.

1. **P1 — constructor product inputs still bypass alias and qualified-reference rules.**

   [Schema line 1404](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1404) selects `product_ref` with a `product_id` fallback without checking agreement when both are supplied. Lines 1408–1414 resolve foreign products directly from the context index without requiring the corresponding `cross_authority_refs` declaration.

   Ordinary occurrence inputs perform these checks at [line 1535](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1535) and [line 1569](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1569).

   Fresh controlled enrollments demonstrate both defects:

   - A faithful `Fixture.Box plan` constructor accepts `product_ref="plan"` together with contradictory `product_id="absent"`.
   - A constructor accepts an existing foreign product without a matching cross-authority declaration. Adding that declaration also passes, providing the paired valid control.

   Both malformed cases return exactly zero errors through direct context validation and the real catalog loader, starting from either authority. These are eight false accepts across the two cases. The faithful mixed DAG passes; its paired mixed constructor/ordinary/qualified cycle rejects with the namespaced cycle diagnostic.

   Evidence: `graph_checks.py`, `graph-checks.json`, and the retained temporary Git enrollments. These graph probes did **not** replay the other five public routes. They test structural admission under controlled enrollment, not replacement of the production catalog pin.

2. **P1 — malformed-result assertions still accept exceptions.**

   [Test line 4377](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4377) requires only nonempty rendered text. The hash and span families do the same at lines 4391 and 4410. `_public_result_text` turns exception records into nonempty strings and turns successful CLI results into nonempty `status=0` strings at [line 4586](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4586).

   I narrowly restored the former constructor-kind set-membership operation. The exact permanent list/map cases and assertions still pass: **one selected test, zero failures, zero errors**.

   Independent collection confirms that this mutant raises `TypeError` on all seven routes for both shapes: **14 exceptions**. Both CLI results have `status=None`. Scratch ledgers remain unchanged.

   Evidence: `malformed-kind-mutant.py`, `selected-shape-test.py`, `kind-sensitivity.json`, and `kind-mutant-public-results.json`.

   Require structured error lists, reject exception records, check the intended diagnostic, and independently require an integer nonzero exit for each CLI. Rendering a result must not establish refusal.

3. **P1 — expected metadata remains stale in the reusable public helper.**

   `run(candidate)` updates candidate authority/catalog hashes at [test line 4701](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4701), but [line 4719](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4719) still passes the original `expected` document to `validate_document`.

   Fresh results reproduce the f169 finding:

   - Unchanged fixture: all seven routes pass.
   - Consistently renamed output identity: six routes pass; document validation reports three frozen-metadata drift errors.
   - Consistently renamed literal identity: the same result.

   All scratch ledgers remain unchanged. Evidence: `helper-controls.json`.

   The new positive-control method opens a separate helper context for each candidate at [line 4522](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4522). This makes those controls pass, but it does not repair the reused helper exercised by malformed candidates. Expected metadata must reflect each actual controlled enrollment.

4. **P1 — commit 64388 reduces required route coverage; the revert does not restore it.**

   A01–A15 are present again, but [test lines 4342–4354](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4342) call only `schema.validate_authority`.

   `64388fa77` explicitly replaces their seven-route loop with direct-only assertions. Consequently, these fifteen cases lose **90 required route checks**: six omitted routes per case.

   `8ceafc977` fully reverts `9955346be`; the candidate test file is byte-identical to the test file at `64388fa77`. Thus the public positive controls are restored, but the adjacent-case route reduction remains.

   AST inventory remains 78 unique test methods at f169, 501a, 7faa, 64388, 9955, and 8ceafc. Unchanged method counts do not establish unchanged case or route coverage.

5. **P1 — the required faithful constructor chain and constructor graph matrix remain incomplete.**

   The control named `faithful-typed-input-chain` at [test line 4516](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4516) uses `runtime_authority_variant(2)`. That fixture creates two independent literal-only constructors and passes their results to an ordinary runtime occurrence. Its producer arguments at [line 411](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:411) contain only source literals. It does not test a constructor/sidecar consuming source and typed-product inputs.

   The added constructor graph method at [line 4534](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4534) still substitutes product resolutions and whole-expression spans into literal-constructor fixtures. It provides direct graph checks, not the required faithful constructor-specific catalog matrix. The missing product-input cases in finding 1 show the practical consequence.

   The frozen faithful mixed-input/sidecar controls, constructor-specific declared/multiple-output/qualified matrix, and fixed-catalog constructor-substitution regression still need permanent coverage. Existing ordinary graph tests do not replace them.

The nullary correction is a verified improvement. [Schema line 1387](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1387) unconditionally refuses closed nullary direct construction. Candidate-local classification bytes, canonical self-consistency, contradictory payload facts, and arbitrary tool labels no longer grant admission.

The four permanent nullary cases pass across all seven routes. Removing only that refusal makes the selected permanent negative fail independently on every route: **7/7 mutants killed, zero test errors**, including each CLI separately. No new constructor parser, whitelist, interpreter, or candidate-selected trust mechanism was introduced.

The restored positive-control method also passes: eight controls across seven routes, including all five original controls. Exact source/host/output binding checks remain in the implementation. The repaired old direct-occurrence cycle still uses a canonical producer and demands a namespaced cycle diagnostic; its earlier sensitivity experiment was not rerun here.

Focused commands completed:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B /tmp/schema-v2-8ceafc-independent-Unygzy/probe.py
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B /tmp/schema-v2-8ceafc-independent-Unygzy/graph_checks.py
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B /tmp/schema-v2-8ceafc-independent-Unygzy/nullary_sensitivity.py
```

All exited 0 as collectors. A separate 30-second bounded inline collector confirmed the fourteen mutant exceptions. Collector success does not imply candidate acceptance.

Base ancestry and both diff checks pass. Only the two authorized files differ: **774 insertions, 42 deletions**. Before/after schema, test, and checker hashes match. Final status is empty; HEAD remains the exact candidate.

No full Make gate, complete sensitivity sweep, compiler, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran. The full Make result remains inconclusive as directed. No campaign build lease was requested or held.
