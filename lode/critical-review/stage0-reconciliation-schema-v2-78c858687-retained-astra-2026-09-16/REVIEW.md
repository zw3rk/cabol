**REJECT — the new compiler control still accepts false source and argument-span claims.**

Reviewed clean `78c8586874890472bc47a89e7d940cc9ffc1339b` against `d48f0231d`, including the preserved rejection.

1. **P2: the compiler helper does not bind all enrolled source and span claims.**

   At [the new helper](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3357), these independent coherent mutations pass both `validate_authority` and compilation:

   | Mutation | Schema errors | Compiler exit |
   |---|---|---:|
   | Change the first argument span from `[114,120)` to `[4,10)`, selecting the earlier declaration’s `source` | `[]` | 0 |
   | Change enrolled `source-1` bytes from `source` to `other!`; refresh its content, predicate and registry hashes | `[]` | 0 |

   The first span lies outside the application `[98,135)`. The helper compares selected spellings without verifying their positions within that application. The second mutation survives because the helper never reads the resolved `source-1` record.

   Both mutants produce **identical compiler-input bytes** to the accepted control:

   ```text
   bf64e25dedb559a856a89f2fe51bffd6b3a32d2b5a84964ea4c119e97a3bb23e
   ```

   **Required correction:** bind each source resolution to its enrolled bytes and the corresponding host binding; verify exact argument positions within the enrolled application. Add permanent paired controls for these two mutations. This can remain a test-only repair; it does not require expanding the production schema or implementing the deferred general source resolver.

   [Reproducer and captured inputs](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-78c-retained-review-7a1gsov1/probe.py), [mutation results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-78c-retained-review-7a1gsov1/mutants.json).

2. **The original repair is otherwise verified.**

   The positive compiles with OCaml **5.3.0**. Its current application, constructor and argument spans select complete expressions. `Fixture.make_plan origin` has type `Fixture.plan`; `Fixture.combine` consumes the two strings and that product. Product, producer, proof and output type/hash bindings agree.

   Both source/product negatives now derive independently from the clean positive. Each returns exactly:

   ```text
   occurrence call-1 names an unknown source input
   ```

   Removing **only** the production occurrence unknown-source guard makes the permanent method fail with **2 assertion failures, 0 errors**.

   Independent malformed-module, constructor-declaration, coherent wrong-type, changed-sink and different-spelling argument controls reject as expected.

3. **Focused regression checks pass.**

   **9 tests passed in 35.864 seconds**, covering the repaired method and prior constructor matrix, enrolled compiler, graph, mixed-application, malformed-input and fixed-catalog controls.

   Commands used:

   ```text
   PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py <nine focused methods>
   PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B …/probe.py
   ```

   Both exited **0**; individual compiler calls had 15-second limits. [Exact commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-78c-retained-review-7a1gsov1/verification.json).

4. **Integrity and limits.**

   Production is unchanged from `d48f0231d`. The cumulative range contains **53 commits and exactly the two authorized files**. Test inventory remains **93**, with no removed or duplicate methods. Ancestry and diff checks pass; HEAD, clean status and protected hashes remain unchanged.

   ```text
   schema:
   e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
   tests:
   6dcb7807849aaa94de7e8357efc090fa9615dd28955d3f0aa0c2ca1e6fb6b8b1
   candidate ledger:
   e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
   controller ledger:
   8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
   ```

   The repaired fixture clears receipts, stages and outcome obligations at [line 3349](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3349). It therefore supplies no receipt-binding coverage itself; the separate sidecar/public-route controls still pass.

No repository edits, full gate, heavyweight build, integration, push or deployment occurred.
