**REJECT Stage 1 candidate `f202ce7f549168ed2064ac796c9d120cd5a34f2f`.** One P2 blocker remains: evidence retention is not atomic. The other findings from the rejected `99ba6ed04` review are statically repaired.

I reviewed the exact correction range `99ba6ed046324f3e598c5e3307323bbd62fb510c..f202ce7f549168ed2064ac796c9d120cd5a34f2f`, its interaction with the base, the active locked migration goal, both frozen H1 design reviews, and the preserved rejection. The candidate remained clean at the requested SHA.

1. **P2 — A failed evidence write leaves the final destination published.**

   [source_oracle.py:292](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/source_oracle.py:292) creates the final evidence directory immediately. Subsequent writes populate it directly. [source_oracle.py:323](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/source_oracle.py:323) writes the receipt directly at its final path. There is no staging directory, atomic publication, or failure cleanup.

   I reproduced this with lightweight observation doubles and injected filesystem failures. No compiler or Dune command ran:

   ```text
   write_failure: injected artifact write failure
   final_destination_exists_after_failure: True
   retained_partial_files: ['commands/000.stderr', 'commands/000.stdout']
   same_destination_retry: FileExistsError
   late_write_failure: injected receipt close failure
   valid_final_receipt_after_failed_retention: host-evidence-h1-stage1-controls-v1
   ```

   The first failure leaves partial evidence under the controller’s final destination and prevents retry there. The second simulates an error after receipt bytes are written: retention raises, yet a valid final receipt remains.

   Writing the receipt last is useful, but it does not provide the required atomic retention. Write and validate the complete bundle in a sibling staging directory, then publish it atomically without replacing an existing destination. On any preparation or write failure, keep the final destination absent and preserve existing evidence. Add fault-injection regressions for an intermediate write and the final receipt write, alongside the successful retention and existing-destination controls.

The prior findings have the following status:

- **Ownership mutation and relinking — repaired statically and covered by the passing lightweight regression.** Units retain distinct `Library {name}` compilation groups. Redirecting A’s owning stanza to B no longer collapses their identities. Both certificates decode, both units and contexts remain distinct, B stays unchanged, and the one-fact guard passes. The frozen ownership-key recipe and duplicate-ID checks remain intact. The exact real-control `WRONG_UNIT_OWNER` result still needs the controlled gate.

- **Implementation-artifact authentication — repaired statically.** [authority_inventory.py:30](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/authority_inventory.py:30) now requires each observed library unit to reference its independently expected physical artifact. It checks the physical origin, source identity, logical root, mapped path, bytes, digest, and mode. The lightweight positive and CMI-substitution negative pass. The full oracle regression is present.

- **Selected Typedtree environment — repaired statically.** [compiler_probe.ml:43](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/compiler_probe.ml:43) traverses the actual selected expression’s `Env.summary`. It records the source-local value bindings in order, using their descriptor locations. The frozen witness requires `direct` and `other`, with `selected` absent. The oracle compares fresh typed output with that witness and checks the candidate’s reviewed environment and lookup inventory. Fresh compiler confirmation remains pending.

- **Adapter metadata leak — repaired statically.** Mutation IDs, diagnostic expectations, transport plans, and adversarial adapter registration moved to the harness-only `stage1_manifest.json`. The checker-visible authority and its captured JSON inputs pass the recursive boundary test.

- **Unauthorized rejection phase — repaired.** Candidate-time integrity failures now use `semantic`; constructing a `Rejected` value outside `schema | selection | semantic` raises `INVALID_REJECTION_PHASE`. The lightweight phase regression passes.

- **Aggregate timeout — repaired statically and tested.** [run.py:22](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/h1_contract/run.py:22) supervises a separate worker process group outside unittest. Timeout terminates that group and returns 124. The successful-worker control and later-sentinel regression pass.

- **Successful evidence retention — partly repaired.** Successful command arguments, status, raw streams, observations, captured files, and authority inputs now have a controller-selected retention destination. Existing destinations are refused and expectations remain unchanged. Atomic failure handling remains the blocker above.

- **Isolated span diagnostics — repaired.** Reversed spans now use nonnegative endpoints. Both span mutations recompute identities and assert their exact structural diagnostics. These tests pass.

I found no additional blocker involving candidate-local authority, oracle dependence on the certificate builder, leaked per-case expectations, omitted active identity fields, invalid registered mutation controls, or candidate-byte checks. The README correctly limits the claim to Stage 1; it does not claim H1 completion, product-gap qualification, H2, H3, or replacement of the deferred R3/R4 contracts.

Verification performed:

- `python3 -B test/family/host_evidence/h1_contract/run.py --lightweight` — **20 tests passed**, exit 0.
- `git diff --check 99ba6ed046324f3e598c5e3307323bbd62fb510c..f202ce7f549168ed2064ac796c9d120cd5a34f2f` — passed.
- Parsed all **13 changed Python files** and **3 changed JSON files** from immutable Git objects — passed.
- Lightweight retention fault injection — reproduced the blocker above.
- `git status --short` — clean; HEAD remained `f202ce7f549168ed2064ac796c9d120cd5a34f2f`.

No repository files were changed. No compiler, Dune, product, or full gate ran. After the atomic-retention correction, freeze a new SHA, run the controlled Stage 1 gate with retained evidence, and obtain fresh review of that exact candidate and evidence.
