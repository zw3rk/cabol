**ACCEPT — all three findings from the d2110559e review are closed.**

Fresh focused review of immutable candidate `401b626f1ac1cb296899e424bbb080b2e7aedc9f`, compared with `d2110559e6720d7f5e6ffe6c66738971bfcb694c`. The candidate remained clean and unchanged. Applicable agent rules, the active five-language migration goal, and the preserved d211 review were consulted. This acceptance covers the corrections and affected regression surface only; it does not qualify the complete constructor tranche or later schema stages.

1. **Recursive argument types and spans: closed.** At [lines 1369 and 1401](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:1369), the exact spans are now `cycle_boxed ()` and `cycle_plan ()`, each declared `Fixture.plan`. Both exact expressions compile under that type. Independent negative probes of the old bare function names exit **2**, with the expected `unit -> Fixture.plan` versus `Fixture.plan` mismatch. The permanent compiler test now checks typed occurrence and constructor arguments. Separately reverting either span causes both its compiler assertion and its exact-span assertion to fail, with no test errors.

2. **Source-faithful retained DAG: closed.** [The new variant](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:1428) changes exactly `Fixture.transform (cycle_boxed ())` to `Fixture.transform Fixture.Plan` in `cycle_plan`. It preserves `and cycle_boxed () = Fixture.transform (cycle_plan ())`. Independent source and provenance extraction proves that exactly `A:cycle-plan → A:cycle-boxed` disappears, no edge is added, and `A:cycle-boxed → A:cycle-plan` remains. The refreshed host/source hashes, spans, constructor proof, projection bindings, and predicates validate without errors. The DAG hosts and declared values compile. The permanent regression rejects both the previous metadata-only DAG and a mutant that removes the reverse edge. [Exact source and edge evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/dag-edge-proof.json).

3. **All three stale returns: closed.** [The ordinary factory](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:654) and [both multi-output variants](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:761) return freshly combined enrolled source. All three are included in the permanent factory check. Restoring each d211 factory return independently fails that check. All **12 retained factory/variant cases** checked independently return exactly their current combined source.

The qualified tuple repair remains valid. Independent compiler checks pass for **24 hosts, 62 typed outputs, 26 declared sink results, and 39 typed arguments**. Including the two expected negative checks gives **153 probes with zero unexpected outcomes**. Product projections match actual tuple bindings, declared result types, enrolled source hashes, and producers. Compiler evidence uses the enrolled Fixture module and explicit typed peer stubs for each exact host. [Compiler commands, source hashes, and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/source-probes.json), [factory and binding facts](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/source-facts.json).

All seven public routes match for the three namespaced cycle/DAG pairs, the retained qualified constructor graph, and the retained matrix: **56 route results**. Cycle errors contain only the exact namespaced-cycle diagnostic on list routes. Every clean route has an empty error list or CLI status **0** with empty stderr. Validation uses a freshly computed `expected_document`. All scratch ledgers stay unchanged. [Public results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/public-routes.json), [24 fresh validation results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/fresh-validation.json).

| Independent schema mutation | Assertion failures | Errors |
|---|---:|---:|
| Omit inferred ordinary edges | 21 | 0 |
| Keep only the last ordinary output | 7 | 0 |
| Omit qualified constructor edges | 15 | 0 |
| Drop A's `plan` edge | 14 | 0 |
| Drop A's `constructor-plan` edge | 7 | 0 |
| Remove declaration refusal | 16 | 0 |
| Remove alias refusal | 2 | 0 |

All **seven repair-specific mutations** also fail their permanent assertions, with zero test errors. [Repair mutation evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/repair-mutants.json).

Two focused baselines pass: **7 tests in 5.954s**, then **9 tests in 7.925s**. These include constructor, helper, argument-graph, sidecar, fixed-catalog refusal, tuple, source, and all-route controls. Every collector invocation has a **60-second wall-clock bound**; each `ocamlc -c` probe has a **15-second bound**, using Nix-provided OCaml **5.3.0**. [Exact commands, exits, elapsed times, and logs](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/commands.json).

Four initial collector runs failed due to collector assumptions: tuple sink naming (two runs), the separate direct-construction proof shape, and reversed validator arguments. Corrected collectors pass. Initial scripts and failure logs are retained alongside the successful evidence. These were collector defects; no candidate changes were made.

Base ancestry and diff checks pass. The correction changes only the test file: **115 insertions, 9 deletions**. No test methods were removed: **89 → 91**. Initial and final HEAD/status and all protected hashes match. [Git checks](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/git-checks.json), [final immutable snapshot](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/after.json).

```text
HEAD: 401b626f1ac1cb296899e424bbb080b2e7aedc9f
status: clean
schema: 5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test: ea5021a4055acba1ff4400bdcdf6cebf851fec569d97184c4bdf2f1efcaff06d
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger (10,818,856 bytes): e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger (11,628,007 bytes): 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No full Make, broad shape matrix, Dune, Lean, production generation, repository edit, commit, integration, or push ran. All review artifacts are outside the candidate worktree. [Evidence SHA-256 manifest](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-review-otqd612d/evidence-sha256.json).
