**REJECT — the type spellings are fixed, but the required compiler check still does not validate the enrolled claims.**

Reviewed clean commit `44a61c535cece36687be2f3b47fca092c54074c1` against `6de4c7c3b7a1c39cd585ce199f0e25a9744c73ba`, using the active goal and preserved rejection.

1. **P1 — the permanent sidecar compiler assertions remain disconnected from the authority.**

   At [line 6199](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:6199), the positive check supplies a literal type tuple. Its negative checks supply other literal tuples. At [line 6191](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:6191), compilation uses local `fixture_module` and `host_bytes` variables. It does not decode the enrolled records or obtain annotation types from them.

   Independent coherent mutations produced these results:

   | Mutation | Permanent sidecar test | Seven public routes | Independent compiler |
   |---|---|---|---|
   | Unchanged authority | Pass | All pass | All five probes exit 0 |
   | Sink, argument and ordinary product falsely claim `Fixture.boxed` | Pass | All pass | Three affected probes exit 2 |
   | Direct product, producer, proof and output falsely claim `Fixture.plan` | Pass | All pass | Direct-result probe exits 2 |
   | Both type groups swapped | Pass | All pass | All four type probes exit 2 |
   | Enrolled module changed to `Plan of int`, retaining its string-valued implementation and refreshing content hashes | Pass | All pass | Exact enrolled source and all annotated probes exit 2 |

   Each mutated permanent test retained its positive and negative assertions. Scratch ledgers remained unchanged.

   **Required correction:** make the compiler helper consume the authority. Decode its exact module and host records, extract the enrolled expression spans, and derive annotations from the sink result, typed argument, ordinary product and direct-product records. Exercise coherent mutations of those records through that helper. The shared schema checker need not interpret OCaml.

   [Mutation sources, complete public results and compiler diagnostics](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-44a-review-qvzvwh4j/mutation-results.json) establish this remaining failure.

The adjacent checks pass:

- All current sidecar type declarations correctly use `Fixture.plan` or `Fixture.boxed`.
- `Fixture.compile source`, constructor and argument spans, distinct source/product roles, product/proof links, receipts, module content and hashes agree.
- Six focused permanent tests pass in **6.494s**.
- Independent malformed-input checks cover **11 cases and 77 route results**. Invalid stages and escaped surrogates return the intended structured diagnostics. Both CLI statuses are integer **1**. Valid controls pass; structurally valid nullary construction retains its explicit refusal. Every scratch ledger remains unchanged. [Results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-44a-review-qvzvwh4j/malformed-public.json).
- No new compatibility alias, hidden interpreter or source-name admission mechanism was introduced.

Verification used Nix-provided OCaml **5.3.0**, 15-second individual compiler limits, and these bounded commands:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 …/review.py
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 …/adjacent.py
```

Both exited **0**. The exact six-test command and all command outcomes are retained in [commands.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-44a-review-qvzvwh4j/commands.json).

The focused diff is exactly **one test file, 30 insertions and 10 deletions**. The cumulative ACL remains exactly the schema and test files: **2,591 insertions and 42 deletions**. Test count remains **92**. Ancestry, `git diff --check` and final clean-tree checks pass.

```text
schema: 18f3e5437408c010866664ce888df6c45ae967e99b0043c8172935b2af50986b
tests:  11d893ca570ca9ffb349b11c406857513d000d44117bb4f95f9d7c74cb6e5390
candidate ledger:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

No repository files were edited. No full schema gate, heavyweight build or complete cumulative review ran. Acceptance remains pending the focused P1 correction and fresh review.
