**REJECT — the sidecar’s source syntax is fixed, but its declared types remain incorrect.**

Reviewed cumulative range `6a7a180681c753c20078cd24215f36893d1d6674..6de4c7c3b7a1c39cd585ce199f0e25a9744c73ba`. The active goal, schema design, frozen constructor work order, and relevant preserved reviews—including the focused and final 401b reviews—were consulted. The candidate remained clean and unchanged.

1. **P1 — the required source-plus-typed-product control still does not establish its enrolled types.**

   At [test line 6134](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:6134), the sidecar retains:

   - Sink result, ordinary product, and typed argument: `Plan`.
   - Constructor, proof, direct product, and output content: `boxed`.

   Its enrolled module actually defines `Fixture.plan` and `Fixture.boxed`. `Plan` is a constructor spelling; it cannot serve as the claimed OCaml type. `boxed` is unbound outside `Fixture`.

   Independent compilation of the exact enrolled module and host passes. However, **five separate probes enforcing the enrolled sink, argument, product, and constructor types exit 2**: three syntax errors for `Plan`, and two `Unbound type constructor "boxed"` errors. Three paired probes using `Fixture.plan` and `Fixture.boxed` exit **0**.

   The new [compiler assertion](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:6181) compiles only the module and host. It never checks these declared types. The sidecar also remains outside the existing compiler matrix that annotates enrolled sink and argument types.

   Both the current authority and a coherently corrected authority pass all seven public routes, including validation against freshly computed `checker.expected_document`. Both preserve scratch ledger bytes. This confirms a fixture qualification defect; it does not require the shared checker to interpret OCaml.

   **Required correction:** bind every sidecar type consistently to the actual qualified module type. Make its permanent compiler checks consume the enrolled module/host bytes and enforce the declared sink result, typed argument, ordinary product, and direct-construction result. Retain the exact `Fixture.compile source` occurrence, existing spans, distinct input roles, and seven-route assertions.

   Evidence: [typed compiler probes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/sidecar-types.json), [current public results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/sidecar-public.json), [corrected-type public control](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/sidecar-repaired-types-public.json).

The previous malformed-input finding **is closed**. Independent checks covered null/Boolean/integer stages, additional map/string stages, escaped surrogates, other constructor text, and paired controls: **13 cases, 91 route results, no exceptions or ledger changes**. Malformed stages include `nullary dependency stages must be a list`; escaped surrogates produce `constructor must be valid UTF-8`. Both CLI statuses are integer **1**. The unchanged control passes, while structurally valid nullary construction retains its explicit refusal.

Removing either new guard independently kills the permanent regression on **each of the seven selected assertion paths**, including both CLIs separately: **14 mutant/path runs, 35 assertion failures, zero test errors**. [Malformed results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/malformed-public.json), [sensitivity results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/new-guard-sensitivity.json).

Retained cumulative checks passed:

- **10 focused tests in 12.561s**, then **5 in 18.451s**. Coverage includes C01–C10/A01–A15, constructor shapes, valid controls, aliases, declarations, graph cases, compiler checks, source returns, and fixed-catalog refusal.
- Three ordinary/multiple-output cycle/DAG pairs: **42 route results**, with 18 fresh expected-document validations. Cycle errors contain only the namespaced-cycle diagnostic; DAG controls have zero errors/status. Ledgers remain unchanged.
- Canonical direct-proof provenance remains exclusive. No compatibility alias, interpreter, constructor-name whitelist, or candidate-selected admission mechanism was added.

[Exact commands and outcomes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-6de4-final-f_flcnqc/commands.json) are retained. Focused commands used 60-second limits; collectors used 45 seconds; individual Nix-provided OCaml **5.3.0** probes used 15 seconds.

Ancestry and diff checks pass. The cumulative ACL is exactly the schema and test files: **2,571 insertions, 42 deletions**. Test methods increase **74 → 92**, without removals or duplicates. All **11 protected hashes** remain unchanged:

```text
HEAD:   6de4c7c3b7a1c39cd585ce199f0e25a9744c73ba
schema: 18f3e5437408c010866664ce888df6c45ae967e99b0043c8172935b2af50986b
tests:  9d9f056ac8571b63a45375d174ac2f3756e0cf196d87c1669b0677bfe9857f7e
candidate ledger:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No full schema gate, heavyweight build, broad historical acceptance matrix, or complete cumulative predicate-removal sweep ran. Those remain outside this bounded verification. No repository edits, commits, integration, push, or deployment occurred. The remaining sidecar correction needs fresh immutable review before constructor-tranche acceptance.
