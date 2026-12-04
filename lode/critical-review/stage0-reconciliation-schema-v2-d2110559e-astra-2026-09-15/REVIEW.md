**REJECT — the qualified tuple repair passes, but the retained recursive fixture remains unfaithful to its source.**

Candidate: `d2110559e6720d7f5e6ffe6c66738971bfcb694c`. Reviewed against `d950e006e` and the preserved review findings. Candidate remained clean and immutable.

1. **P1 — recursive argument spans have the wrong type.** At [lines 1369 and 1402](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:1369), `ordinary_inferred_cycle_fixture` selects bare `cycle_boxed` and `cycle_plan`. Both have type `unit -> Fixture.plan`, while their resolutions claim `Fixture.plan`. Independent compiler probes of both exact spans exit **2**:

   ```text
   The value "cycle_boxed" has type "unit -> Fixture.plan"
   but an expression was expected of type "Fixture.plan"
   ```

   The honest spans are the complete nested applications `cycle_boxed ()` and `cycle_plan ()`. Both compile under their declared `Fixture.plan` type. The permanent compiler test passes despite the current mismatch because it does not type-check argument spans.

2. **P1 — the retained DAG removes an annotation edge while keeping the recursive source dependency.** At [line 5549](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5549), the test replaces the ordinary argument’s product resolution with `source_ref: cycle-boxed-literal`. Host and source bytes remain identical; both recursive calls remain. Nevertheless, the cycle diagnostics become `[]`.

   I verified a concrete repair in scratch space:

   ```ocaml
   let rec cycle_plan () = Fixture.transform Fixture.Plan
   and cycle_boxed () = Fixture.transform (cycle_plan ())
   ```

   With exact refreshed source, expression, argument and proof bindings, this DAG validates with zero errors. It removes exactly `cycle-plan → cycle-boxed` and retains `cycle-boxed → cycle-plan`. The metadata-only DAG must be replaced.

3. **P2 — three factory returns still contain stale combined source.** [The ordinary factory](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:654) and [both multi-output variants](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:761) return the original `combined` bytes after changing their enrolled hosts. Those returned bytes omit the actual cycle changes. The new “every retained graph factory” check excludes these factories.

The previous phantom-output finding is closed. Across **22 exact hosts**, all host compilations and typed output checks pass. All **23 declared sink checks** pass. Of **32 typed argument checks**, only the two recursive spans above fail. The retained tuple products and projections are bound to actual source outputs.

The three newer namespaced cycle/DAG pairs pass all seven public routes. Each cycle produces the exact namespaced-cycle diagnostic. Each DAG produces five empty error lists and two CLI statuses **0**, with empty stderr. Fresh `expected_document` validation passes. The retained constructor matrix also passes all seven routes. Scratch ledgers remain unchanged.

| Independent mutation | Assertion failures | Errors |
|---|---:|---:|
| Omit inferred ordinary edges | 21 | 0 |
| Keep only the last ordinary output | 7 | 0 |
| Omit qualified constructor edges | 15 | 0 |
| Drop A’s `plan` edge | 14 | 0 |
| Drop A’s `constructor-plan` edge | 7 | 0 |
| Remove declaration refusal | 16 | 0 |
| Remove alias refusal | 2 | 0 |

Separate focused baselines passed: **5 tests in 8.578s**, then **9 tests in 10.561s**. Constructor, helper, argument-graph and sidecar controls pass. Fixed-catalog substitution rejects through the loader and both CLI modes; its seven clean controls pass.

[Exact commands, bounds, exits and logs](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d211-independent-of77nzvr/commands.json), [complete source probes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d211-independent-of77nzvr/all-source-checks/all-source-probes.json), [unchanged-source DAG evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d211-independent-of77nzvr/all-source-checks/ordinary-retained-dag.json), [verified repair controls](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d211-independent-of77nzvr/repair-controls/results.json), and [evidence hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d211-independent-of77nzvr/evidence-sha256.json) are retained.

Collectors used **60-second bounds**; each `ocamlc` probe used **15 seconds**, compiler **5.3.0**. Whole-composition probes are recorded separately: simple concatenations are not evidence of successful complete-module compilation.

Both bases are ancestors; all diff checks pass. Correction: **179 insertions, 43 deletions, test file only**. Cumulative ACL remains exactly the schema and test files. No test methods were removed: **87 → 89**, cumulatively **74 → 89**.

Initial and final HEAD/status match. Protected hashes are unchanged:

```text
schema:
5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test:
8cc2c199abd1a6c67e34f362f5ca04593da09c13c692da0b3f056132cf7cd7f7
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger — 10,818,856 bytes:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger — 11,628,007 bytes:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No full Make, broad shape matrix, Dune, Lean, production generation, repository edit, commit, integration or push ran. This checkpoint does not qualify the constructor tranche or later schema stages.
