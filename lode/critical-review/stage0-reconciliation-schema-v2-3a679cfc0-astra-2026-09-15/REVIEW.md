**ACCEPT — the focused P1 correction is complete.**

Reviewed clean, immutable commit `3a679cfc0f671d6846289844f40b8a0af2dd7b65` against rejected `44a61c535cece36687be2f3b47fca092c54074c1`, using the active goal and preserved rejection. No actionable findings remain within this correction.

1. **The compiler check now consumes the enrolled authority.**
   The [helper](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:6182) decodes enrolled module and host bytes, slices declared expression spans, and derives annotations from all seven claims: sink result, typed argument, ordinary product, direct product, producer, proof and output. The literal expected-type tuple is gone. Baseline and mutations call the same helper.

2. **Independent mutations confirm each dependency.**
   I extracted the helper unchanged and exercised 13 authorities. The baseline compiled; all 12 false authorities failed with OCaml type errors:

   - Each of the seven type claims changed independently.
   - Ordinary, direct and combined type groups swapped coherently.
   - Enrolled module made ill-typed with refreshed content metadata.
   - Enrolled host made ill-typed, preserving spans and refreshing linked hashes.

   **104 separate compiler probes** confirmed the precise affected claims. The seven individual mutations each failed only their corresponding independent annotation probe. [Sources, authorities and compiler diagnostics](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3a67-review-cbzefr6_/mutation-results.json).

3. **Exact sidecar and public-route facts remain correct.**
   `Fixture.compile source`, source/product argument roles, constructor spans, declared types, product/proof links, receipts and content hashes agree. Baseline and five coherent false authorities produced **42 expected public-route results** with unchanged scratch ledgers. The structural routes accept coherent metadata; the corrected compiler helper independently rejects its false type claims.

   Adjacent validation passed **11 malformed/control cases and 77 route results**. Invalid stages and escaped surrogates produce the intended structured diagnostics. Both CLI statuses are integer `1` on rejection; valid controls succeed. Scratch ledgers remain unchanged. [Malformed-input evidence](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3a67-review-cbzefr6_/malformed-public.json).

4. **Verification and integrity pass.**
   Six focused permanent tests passed in **7.500s**. Independent review and adjacent-check scripts both exited **0** under respective **60s** and **45s** wall-clock limits. Individual compiler calls used **15s** limits and Nix-provided OCaml **5.3.0**. [Exact commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3a67-review-cbzefr6_/commands.json).

   The focused diff changes one test file: **63 insertions, 16 deletions**. Cumulative constructor ACL remains exactly the schema and test files: **2,638 insertions, 42 deletions**. All **92** tests remain, without duplicate definitions. Ancestry, diff checks and clean-tree checks pass. No compatibility mechanism or production name-based admission was added.

```text
schema: 18f3e5437408c010866664ce888df6c45ae967e99b0043c8172935b2af50986b
tests:  07bdc44d2260ca7f943d137e50630492d44f1af6852b0434f6769177ca23d3b1
candidate ledger:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No repository files were edited. This acceptance covers the focused correction. No full schema gate, heavyweight build or complete cumulative re-review ran.
