**REJECT — one retained test correction remains.**

Reviewed clean `d48f0231ddc90f7b9091fc95a6a9ea0f84f68c2f` against `6a7a180681c753c20078cd24215f36893d1d6674`: **52 commits, two authorized files**. I read the active goal, preserved schema reviews, frozen constructor work order, focused d48 acceptance, and full-gate receipt.

1. **P2 — the retained multi-argument test uses an invalid constructor proof and masks its source/product negative.**

   In [the modified test](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3318), the accepted control contains:

   ```text
   host:                 let x = 1
   constructor/proof:    let x
   constructor argument: l
   enrolled sink:        Cabol.compile
   occurrence expression: x = 1
   ```

   The new constructor span selects an incomplete declaration, not a constructor expression. OCaml 5.3.0 parsing of that exact expression exits **2**; the paired valid-expression control exits **0**. The permanent test nevertheless passes.

   Its final source/product negative also retains the preceding invalid proof producer. Removing **only** the occurrence unknown-source guard leaves the entire permanent method passing:

   ```text
   tests: 1; failures: 0; errors: 0
   ```

   Starting from the clean positive and applying only that source/product mutation demonstrates the missing sensitivity:

   ```text
   d48:    ["occurrence call-1 names an unknown source input"]
   mutant: []
   ```

   This concerns constructor-supporting code changed within the reviewed range, not the deferred real-source tranche.

   **Required correction:** give this retained test a valid, typed source/product example with exact application and constructor spans. Derive each negative independently from its accepted control and require its intended diagnostic. Include the fixture in the relevant compiler controls. No production expansion is needed.

   [Reproducer, captured authorities, parser commands and mutation results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d48-cumulative-uok1ffdw/retained-fixture-results.json).

2. **The previous repairs remain verified.**

   - Eight focused permanent tests pass in **35.564s**, including C01–C10/A01–A15, constructor controls, graph/compiler tests, malformed inputs and catalog refusal.
   - Independent capture records **154 public-route results**, **66 fresh expected-document validations**, and **22 unchanged-ledger checks**.
   - Twelve authority-bound compiler cases give the expected results: two controls pass; ten false type/application claims reject.
   - **169 malformed constructor cases** return structured errors without digest-only rejection.
   - Fixed-catalog proof substitution rejects through both CLI flags; paired controls pass and ledgers remain unchanged.

   Independent narrow mutations were all caught:

   | Mutation | Assertion failures | Test errors |
   |---|---:|---:|
   | Remove ordinary graph edges | 21 | 0 |
   | Retain only the last ordinary output | 7 | 0 |
   | Remove foreign constructor edges | 14 | 0 |
   | Restore null-qualifier edge loss | 7 | 0 |
   | Remove constructor alias agreement | 1 | 0 |
   | Remove constructor declaration refusal | 2 | 0 |

   Canonical direct-proof exclusivity, explicit nullary refusal, source/host/output bindings, projections, source-changing DAGs, and exact mixed application checks remain intact. No compatibility adapter or new name-based admission was introduced.

3. **Integrity and full-gate evidence match.**

   The receipt records **48 legacy + 93 schema tests passing** at this exact commit. I did not rerun the full gate. Test inventory is **74 → 93**, with no removed methods or duplicate definitions.

   ```text
   schema:
   e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
   tests:
   1db8084a46c8d08c08d9e7afc4879e95fb0ddb1fe5c2881acf47c32e0c742d11
   checker:
   b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
   candidate ledger:
   e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
   controller ledger:
   8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
   ```

   Ancestry and diff checks pass. HEAD, clean status and all six protected hashes remain unchanged.

4. **Commands and limits are retained.**

   All collectors exited **0** under these bounds:

   ```text
   timeout --kill-after=5s 60 python3 -B …/probe.py capture
   timeout --kill-after=5s 60 python3 -B …/probe.py mutants
   timeout --kill-after=5s 30 python3 -B …/shapes.py
   timeout --kill-after=5s 30 python3 -B …/retained_fixture.py
   ```

   Commands used `PYTHONDONTWRITEBYTECODE=1`; individual compiler calls had 15-second limits. [Exact commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d48-cumulative-uok1ffdw/verification.json), [evidence hashes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d48-cumulative-uok1ffdw/evidence-sha256.json).

No repository edit, integration, heavyweight build, push or deployment occurred. Compiler controls establish individual hosts with typed peer stubs, not cyclic-module execution or real language qualification. The remaining correction needs focused immutable review before constructor-tranche acceptance.
