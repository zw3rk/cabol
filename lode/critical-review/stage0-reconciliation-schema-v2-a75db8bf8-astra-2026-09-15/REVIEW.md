**REJECT — the source rewrite works, but the multi-output authority still disagrees with the source.**

Candidate: `a75db8bf8bd79c92e87ed95a389834c1952597e6`.

1. **P1 — A declares the wrong sink result type.** At [line 676](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:676), the fixture changes the sink to `Fixture.duplicate` while retaining `result_type: Fixture.plan`. The exact enrolled function returns `Fixture.plan * Fixture.plan`. Compiler probes that enforce the enrolled result type exit **2** for all four multi-output cycle/DAG variants:

   ```text
   This expression has type "Fixture.plan * Fixture.plan"
   but an expression was expected of type "Fixture.plan"
   ```

   Recording the actual tuple type makes the schema reject both products because their required typed projections are absent.

2. **P1 — B enrolls an output absent from its source.** [Line 650](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:650) adds `constructor-plan` to both authorities. B’s [enrolled host](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:682) binds only `plan`. Compiler probes referencing every enrolled output exit **2** in all four multi-output cycle/DAG variants:

   ```text
   Unbound value "constructor_plan"
   ```

Use the actual tuple result type and source-bound projections for A. Remove B’s unmatched product or provide its real source binding. Strengthen the compiler test to read the exact enrolled Fixture module and verify declared sink types and output bindings. The current [test](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:5476) substitutes a handwritten module and checks only whether the host compiles.

Independent verification otherwise passed:

- All **12 exact host snippets** compile with their exact enrolled Fixture module and typed foreign-module stubs.
- All **three complete DAG module combinations** compile.
- Host bytes, hashes, expression spans, argument spans, declarations, receipt identities, and dependency links are coherent.
- Each DAG changes actual source and removes exactly the intended edges: one ordinary edge, or both A multi-output edges. No product edges are added.
- All seven routes reject each cycle with `namespaced product provenance contains a cycle`.
- Every DAG returns five empty error lists and two CLI statuses **0**, with empty stderr. Validation against freshly computed `expected_document(root)` also passes.
- All scratch ledgers remain unchanged.

| Independent mutation | Assertion failures | Errors |
|---|---:|---:|
| Omit inferred ordinary context edges | 21 | 0 |
| Keep only the last ordinary output | 14 | 0 |
| Omit only qualified constructor context edges | 15 | 0 |
| Omit A’s `plan` edge | 14 | 0 |
| Omit A’s `constructor-plan` edge | 7 | 0 |
| Unsafe membership for malformed kinds | 14 | 0 |
| Remove nullary refusal | 28 | 0 |
| Remove declaration refusal | 16 | 0 |
| Remove alias refusal | 2 | 0 |

The separate baselines exited **0**: **2 tests in 29.790 seconds**, then **9 tests in 21.797 seconds**. Retained checks cover C01–C10 and related cases (**140 public calls**), A01–A15 (**105**), malformed list/map kinds (**14**), and nullary refusals (**28**). Helper, constructor, argument-graph, and sidecar controls pass. Fixed-catalog substitution is rejected by the loader and both CLI flags; its seven clean controls pass.

[Exact commands, working directories, bounds, and exits](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-a75-independent-1tggmaiz/commands.json), [compiler probes and diagnostics](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-a75-independent-1tggmaiz/source-probe.json), and [all evidence hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-a75-independent-1tggmaiz/evidence-sha256.json) are preserved. Python collectors used **60-second bounds**, except fixed catalog at **30 seconds**. Each `ocamlc` probe used **15 seconds**; compiler version was **5.3.0**.

Both specified bases are ancestors. Diff checks pass. Correction: **245 insertions, 17 deletions in the test file only**. Cumulative tranche: exactly the authorized schema and test files. Test methods: **85 → 86**, with none removed; only the intended existing route test changed.

Initial and final status are empty; HEAD remains exact. SHA-256 values are unchanged:

```text
schema:
5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test:
4a49cbed0bfdd8f94f1234d6ebaf3a58857f73f70bb1b032f015cfebdd648114
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger — 10,818,856 bytes:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger — 11,628,007 bytes:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No combined 13-test command, Make/full/heavy gate, complete shape matrix, Dune, Lean, production generation, repository edit, commit, integration, push, or deployment ran.
