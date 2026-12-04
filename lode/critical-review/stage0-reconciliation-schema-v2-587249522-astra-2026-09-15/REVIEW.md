**REJECT — the production null correction is verified, but its permanent regression is not ready for acceptance.**

Reviewed clean commit `587249522d0ec6ddf9930fc0909e57edf5eb73c0`, correction base `3a679cfc0f671d6846289844f40b8a0af2dd7b65`. The cumulative range from `6a7a180681c753c20078cd24215f36893d1d6674` contains 49 commits and only the two authorized schema/test files. I read the active migration goal and preserved 3a67 cumulative rejection. No repository files were edited.

1. **P2 — the new cycle/DAG test enrolls the wrong sink.**

   [Test lines 5827 and 5868](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5827) replace B’s source call and argument with `Fixture.duplicate A.local_boxed`, but leave `sinks[0].resolved` as `Fixture.compile_pair`. All five captured variants have this mismatch, including the passing DAG. Applying the enrolled sink to the exact enrolled argument with the enrolled Fixture module fails OCaml 5.3.0 compilation: `A.local_boxed` has type `Fixture.plan`, while `Fixture.compile_pair` expects `string`. The separate graph compiler test does not include this new mixed-cycle fixture.

   Correct the sink binding and put the exact mixed-cycle and source-rewritten DAG fixtures through permanent compiler checks that verify callee identity as well as source spans and declared argument/result types. Reuse those checked fixtures for the seven-route regression. [Captured fixtures, sink comparison, and compiler diagnostic](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-587-null-review-7x74tr4g/permanent-sink-checks.json), [compiler evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-587-null-review-7x74tr4g/permanent-sink-compiler.json).

2. **P2 — the malformed-qualifier regression does not require rejection on all seven routes.**

   [Test line 5915](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5915) uses `any(...)` over the routes. Unlike its cycle/DAG helper, it checks neither every result’s structure nor CLI status nor unchanged ledger bytes. I replayed the test with a mutant returning `[]` or status 0 on six routes, leaving only `schema.validate_authority` rejecting. The whole test still passes. Its sole malformed value is an unknown foreign string; empty and non-string qualifiers are absent.

   Require structured qualifier diagnostics on each API route, integer nonzero status on both CLI routes, and unchanged ledgers for each malformed control. Cover empty, Boolean, numeric, array, object, and unknown foreign qualifiers alongside omitted/local/null positive controls. [Surviving mutant and results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-587-null-review-7x74tr4g/reference-summary.json).

The production change itself passes this focused review. `_resolved_authority` maps only omitted/explicit-null qualifiers to the local authority; it does not use truthiness. Local validation already treats those two forms alike. The six changed graph/receipt lookup sites now agree. Ordinary and constructor graph snapshots are identical for omitted, explicit-local and explicit-null identities. No new alias, compatibility route, name-based admission, or dropped valid edge was found.

Independent verification:

- **252 route results** across 36 mixed-cycle, source-rewritten DAG, and ordinary-source variants meet expectations. Omitted/local/null cycles report the exact namespaced-cycle diagnostic through all seven routes. Valid DAGs accept. Empty, Boolean, integer, list, object, and unknown foreign qualifiers reject with qualifier diagnostics.
- **245 further route results** cover ordinary source, runtime artifact product, direct product, and coherently resealed receipt identity mutations. Canonical local identities accept explicit-null resolutions; null receipt namespaces remain invalid on the five audit/document/CLI routes that validate receipt correspondence.
- Every public collector uses freshly recomputed `checker.expected_document`; every ledger-byte check passes.
- Four exact cycle/DAG hosts compile with enrolled Fixture modules, typed peer stubs, exact sink identities and argument/result annotations. These are individual host checks, not execution or a complete cyclic-module build.
- Four permanent focused tests pass in **4.015s**. The two collectors pass under separate 60-second bounds; graph probes use 30 seconds and individual compiler probes 15 seconds. [Commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-587-null-review-7x74tr4g/commands.json).

Final tree remains clean at the reviewed commit. Cumulative ACL and `git diff --check` pass. Protected hashes remain:

```text
schema: e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests: 4f1ea2c4cb4c70fe1b7b74b2c1793cbb4836807ba231c8207232baa94d37e61b
checker: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
phase8 ledger: 1fb684e8122956035e1db6d0c96f4d9c81a46f6d3a98ca58d8fdc7eb09689375
controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No full gate, comprehensive cumulative re-review, heavyweight build, integration, push, or deployment ran. The remaining corrections are in the permanent tests; the null-edge production repair need not be broadened.
