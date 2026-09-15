**ACCEPT — both retained-fixture false-proof gaps are closed within the requested test-only scope.**

Reviewed clean `ef5ec35107254d1f8c40541c9626b70f9c168c07`, correction range `78c8586874890472bc47a89e7d940cc9ffc1339b..ef5ec35107254d1f8c40541c9626b70f9c168c07`, against the preserved [78c rejection](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/stage0-reconciliation-schema-v2-78c858687-retained-astra-2026-09-16/REVIEW.md). No blocking findings in this correction.

1. **The helper now binds source content and exact argument positions.**

   [Application checks](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3367) verify each index and complete byte span in order, the final application boundary, and the application bytes. The same checks cover the consumer and direct constructor. The constructor proof must match the producer span and selected bytes.

   [Binding checks](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3396) require this fixture’s four declarations, derive the two string literals from the enrolled host, require distinct binding names, bind the product and consumer declarations, and compare **every source resolution** in both argument lists with the corresponding enrolled source bytes. Compilation consumes that host and the enrolled module, with explicit type assertions. This is a deliberately narrow fixture helper, not a general OCaml resolver.

   Independent replay reproduced these outcomes:

   | Control | Schema result | Helper/compiler result |
   |---|---|---|
   | Original positive | No errors | OCaml exit 0 |
   | First argument moved from `[114,120)` to declaration `[4,10)` | No errors | Rejected by argument-position assertion |
   | Enrolled `source-1` changed to `other!`, hashes refreshed | No errors | Rejected by source-byte assertion |
   | Only the host string literal changed | No errors | Rejected by source-byte assertion |
   | First source reference changed to `source-2` | No errors | Rejected by source-byte assertion |
   | Second or product argument moved to an earlier same-spelling declaration | No errors | Rejected by argument-position assertion |
   | Constructor argument moved outside its application | Structured rejection | Helper also rejects exact position |
   | Matching `source-1` bytes and host literal changed to `other!` | No errors | OCaml exit 0 |

   The last positive retains variable name `source`, so it proves source content need not equal that variable’s spelling. Its compiler-input SHA-256 is `ca5132d89fcbf4c6d3274373806577ad322311899f44a01bec4d76a2c2033d13`, distinct from the original `bf64e25dedb559a856a89f2fe51bffd6b3a32d2b5a84964ea4c119e97a3bb23e`.

2. **The paired tests are independent and sensitive.**

   Each permanent negative starts from a fresh copy of the accepted authority and refreshes the relevant hashes. Removing **only** the exact argument-span assertion causes the permanent `same-spelling-outside-application` control to fail: **1 failure, 0 errors**. Removing **only** the source-byte comparison causes `changed-enrolled-source` to fail: **1 failure, 0 errors**. Neither failure depends on the other guard.

   Removing only the production occurrence unknown-source guard still causes the two existing source/product-kind negatives to fail: **2 failures, 0 errors**. Independent malformed-module and coherent wrong-type controls reach OCaml and return exit **2**. Changed sink and malformed constructor-declaration controls reject before compilation.

3. **Focused verification passed.**

   From `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`:

   ```text
   PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct OccurrenceSchemaV2Test.test_constructor_proof_valid_controls OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
   ```

   Exit **0**: **5 tests passed in 11.843 seconds**.

   ```text
   PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-retained-review-frkzrwxx/probe.py
   ```

   Final exit **0**: baseline, 16 independent controls, and three guard-removal checks met their asserted outcomes. Each OCaml call has a 15-second timeout; `ocamlc -version` returned **5.3.0**. [Probe and captured authorities](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-retained-review-frkzrwxx/probe.py), [control results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-retained-review-frkzrwxx/mutants.json), [isolated guard sensitivity](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-retained-review-frkzrwxx/guard-sensitivity.json).

   The initial exploratory probe exited 1 because it incorrectly expected a matching `source-2` literal change to pass the unchanged production constructor-source rule. The helper correctly accepts that declaration/content pair, but production still requires constructor source bytes to match the selected token and reports `producer fixture-constructor argument source bytes do not match host`. The final probe records that existing limit explicitly. This correction does not expand that rule or establish general source resolution.

4. **Integrity and scope are verified.**

   Correction: **2 commits, one authorized test file**, 85 insertions and 2 deletions. Cumulative range from `6a7a180681c753c20078cd24215f36893d1d6674`: **55 commits, exactly the two authorized schema/test files**. Production is byte-identical to 78c. No production resolver, language frontend, ledger, or checker changes occur in this correction. Test inventory remains **93**, with no removed or duplicate test methods.

   `git diff --check 6a7a180681c753c20078cd24215f36893d1d6674..HEAD` and both ancestry checks exited **0**. HEAD and clean candidate status were rechecked after verification. Protected hashes remained unchanged:

   ```text
   schema:
   e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
   tests:
   9a3f712d1c65d708ba5ab3d110101486402798ddef4a26bdd8b32aff882e1e3c
   checker:
   b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
   candidate ledger:
   e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
   controller ledger:
   8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
   ```

   [Integrity record](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-retained-review-frkzrwxx/integrity.json).

This is acceptance of the retained-fixture correction. It does not replace the latest full schema gate or final cumulative review. The fixture still clears execution receipts, stages, and outcome obligations, so it supplies no receipt-binding evidence itself. No full gate, heavyweight build, integration, ledger edit, push, or deployment occurred. The only repository file written during this review is this requested report.
