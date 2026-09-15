**REJECT — the tuple correction passes, but retained qualified-constructor fixtures still enroll outputs absent from their source.**

Candidate: `d950e006e68cf7cf2ada13ba8f3f62e9210ca901`.

**P1:** [qualified_constructor_graph_fixture, line 1099](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:1099) adds `constructor-plan` to both A and B with `producer: call`. Neither exact host binds `constructor_plan`. The foreign-module stubs supply that missing value and conceal the mismatch.

Independent compiler probes referencing every enrolled output exit **2** for A and B in both `qualified_constructor_graph_fixture` and `constructor_graph_matrix_fixture`:

```text
Error: Unbound value "constructor_plan"
```

All four authorities return `[]` from schema validation. The retained matrix also passes **all seven public routes** despite those missing bindings. This fixture was introduced within the cumulative review range. The strengthened [compiler test](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5488) does not enumerate these retained factories. Bind their products to actual source outputs and include them in the compiler controls before acceptance.

The requested correction itself passes:

- All **12 exact ordinary/multi-output cycle/DAG hosts** compile with their exact enrolled Fixture bytes.
- All **12 declared sink-type probes**, **12 typed output-binding probes**, and **three combined DAG compilations** pass.
- In `namespaced_multi_output_cycle_fixture`, only A owns two outputs. Its sink has exact type `Fixture.plan * Fixture.plan`; both distinct trusted projections match the actual tuple bindings and refreshed cycle/DAG source hashes.
- All six source states preserve seven public routes. Cycles report the exact diagnostic `namespaced product provenance contains a cycle`. DAGs produce five empty error lists and two CLI statuses **0**, with empty stderr, including independently refreshed `expected_document` validation.
- DAG rewrites remove exactly the intended edges; no product edges are added. Scratch ledgers remain unchanged.
- Reintroducing the wrong sink type, B’s phantom output, or enrolled Fixture drift causes **four assertion failures each, zero errors**.

| Independent mutation | Assertion failures | Errors |
|---|---:|---:|
| Omit inferred ordinary edges | 21 | 0 |
| Keep only the last ordinary output | 7 | 0 |
| Drop A’s `plan` edge | 14 | 0 |
| Drop A’s `constructor-plan` edge | 7 | 0 |
| Omit qualified constructor edges | 15 | 0 |
| Unsafe malformed-kind membership | 14 | 0 |
| Remove nullary refusal | 28 | 0 |
| Remove declaration refusal | 16 | 0 |
| Remove alias refusal | 2 | 0 |

Separate baselines passed: **3 tests in 12.073s**, then **9 tests in 20.131s**. Retained C01–C10 and related controls cover **140 public calls**; A01–A15 cover **105**; malformed kinds cover **14**; nullary refusals cover **28**. Helper, argument-graph, sidecar, and constructor controls pass. Fixed-catalog substitution is rejected by the loader and both CLI modes; its seven clean controls pass.

Both specified bases are ancestors; both diff checks pass. Correction: **69 insertions, 12 deletions, test file only**. Cumulative ACL: exactly the schema and test files. No test methods were removed: **86 → 87** for the correction, **74 → 87** cumulatively.

Initial and final candidate status are empty. HEAD and these SHA-256 values remain unchanged:

```text
schema:
5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test:
a11ac92e655b45eb9a8e57bf91d5a11d4479bfeacdfd40d4bc2474144a181a10
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger — 10,818,856 bytes:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger — 11,628,007 bytes:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

[Exact commands, bounds, exits, and logs](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d950-independent-ro6z2jlm/commands.json), [compiler evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d950-independent-ro6z2jlm/source-probe.json), [retained seven-route acceptance](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d950-independent-ro6z2jlm/retained-routes.json), and [evidence hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d950-independent-ro6z2jlm/evidence-sha256.json) are preserved.

Collectors used **60-second bounds**, except catalog/retained-route checks at **30 seconds**. Each `ocamlc` probe used **15 seconds**, compiler **5.3.0**. No combined 13-test command, full shape matrix, Make/full/heavy gate, Dune, Lean, production generation, repository edit or commit, integration, push, or deployment ran.
