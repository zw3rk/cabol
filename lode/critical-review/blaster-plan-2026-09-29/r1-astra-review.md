# Blaster completion plan review — round 1

**Reviewer:** gpt-6-astra, xhigh

**Review mode:** fresh context, read-only

REVISE.

The 0/24 baseline and frozen-CABOL-syntax boundary are correct. The plan has several execution and evidence gaps that should be resolved before approval.

1. **P1 — The dependency order contains a cycle.**
   [BLASTER_NEXT.md:143](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:143) requires all fast gates, including generator identity and status self-test, to pass before B4/B5. B4 is where identity hashes are renewed. Also, [blaster_status.py:1365](/Users/angerman/Projects/zw3rk/cabol/scripts/blaster_status.py:1365) requires valid UniversalLift receipts in its self-test; B1 deliberately invalidates those receipts before B5 rebuilds them.

   **Exact edit:** Split readiness from campaign results:
   > “B2 completes implementation and hermetic tests for the fast gates. Generator identity becomes a required green gate at B4. Status self-tests must accept an honestly open or stale registry and test valid receipt classification with isolated fixtures; they must not require completed corpus proofs. Refresh the machine registry after B1 changes eligibility, then check drift. Run live theorem axiom checks alongside B5 proofs.”

2. **P1 — B1.3 needs an explicit axiom policy for product SMT proofs.**
   [BLASTER_NEXT.md:114](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:114) adds Lift, UniversalLift, and pin companions to axiom checking without defining their allowed trust boundary. The existing checker forbids every `blaster` tactic in normal targets ([check_blaster_axiom_allowlist.py:40](/Users/angerman/Projects/zw3rk/cabol/scripts/check_blaster_axiom_allowlist.py:40)). Every bank’s PinSpec companion uses `blaster`; for example, [PinSpecModel.lean:19](/Users/angerman/Projects/zw3rk/cabol/test/blaster_bank09_deep_pin/PinSpecModel.lean:19). UniversalLift also imports and uses generated product Theorems ([UniversalLift.lean:95](/Users/angerman/Projects/zw3rk/cabol/test/blaster_bank09_deep_pin/UniversalLift.lean:95)). Blindly extending the current deny-list would require a substantial proof rewrite.

   **Exact edit:**
   > “Define checked theorem roles before extending the target list. Forbid `sorryAx` and undeclared axioms everywhere. Preserve strict constructive checks for pattern finals. Record and review the actual `Blaster.Tactic.blasterProven` dependency of product-SMT pin companions and lifts; do not present them as axiom-free or require constructive replacement as an implicit renewal prerequisite. Add positive approved-role and negative unexpected-axiom tests, including transitive imports and missing required modules.”

3. **P1 — The cited full prepared-CEK matrix currently cannot run a proof-bearing target.**
   [BLASTER_NEXT.md:314](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:314) presents it as an existing campaign entry point. However, [run_ctf_matrix.sh:67](/Users/angerman/Projects/zw3rk/cabol/test/blaster_prep_cek/run_ctf_matrix.sh:67) uses `env -i` and omits `BLASTER_NIX_PROOF_TOOLS`. The runner requires that variable for Theorems ([run_blaster_manifest.sh:473](/Users/angerman/Projects/zw3rk/cabol/scripts/run_blaster_manifest.sh:473)). The matrix also sets `BLASTER_CTF_KEEP_WORKDIR=0` and writes no receipts.

   **Exact edit:** Add to B2.1:
   > “Repair the prepared-CEK matrix’s proof-tool environment handoff. Add paired tests proving the exact approved tool identity reaches the real runner boundary and missing/wrong identities fail before Lake. Treat the existing full matrix as a qualification run, not a receipt writer, until B5.4 adds receipt publication and artifact retention.”

   Also name the bounded live semantic and mutation gates in B5 preflight: `test-blaster-prep-cek-semantics-nix`, `test-blaster-prep-cek-mutation-nix`, and `test-blaster-prep-cek-census`. The listed unit checks alone do not establish PREP_CEK semantic qualification.

4. **P1 — Preserving canonical JSON is insufficient; the plan must preserve its referenced artifacts.**
   [BLASTER_NEXT.md:217](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:217) requires retries not to overwrite valid evidence. The direct driver reuses `$SCRATCH/logs/<id>.log` and the same project directory ([test_blaster_direct_matrix.sh:48](/Users/angerman/Projects/zw3rk/cabol/scripts/test_blaster_direct_matrix.sh:48), [line 108](/Users/angerman/Projects/zw3rk/cabol/scripts/test_blaster_direct_matrix.sh:108)). A failed retry can therefore invalidate the prior receipt without modifying its JSON. Validation requires the live log, generated files, dependency trees, and theorem object to remain present and match ([blaster_status.py:908](/Users/angerman/Projects/zw3rk/cabol/scripts/blaster_status.py:908)).

   **Exact edit:** Move B5.4 driver preparation before proof execution and add:
   > “Allocate immutable per-attempt logs and proof workspaces before execution. Retain every artifact required by a canonical receipt under a documented campaign retention policy. Resume only after validating the complete retained evidence. Test: successful receipt → failed retry → previous receipt and all referenced artifacts remain valid and unchanged.”

5. **P2 — Runner identity is promised for all 24 rows but only planned for UniversalLift.**
   The completion condition at [BLASTER_NEXT.md:45](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:45) requires exact runner binding. Current common provenance has no runner identity field ([blaster_provenance.py:743](/Users/angerman/Projects/zw3rk/cabol/scripts/blaster_provenance.py:743)). B1.1 adds this only to the UniversalLift schema.

   **Exact edit:**
   > “Extend and version the common provenance boundary for both product and UniversalLift receipts. Bind the proof runner and provenance implementation identities, and establish that sealed generated inputs correspond to the reviewed campaign generator revision. Add runner/generator mutation negatives for both paths. UniversalLift must explicitly opt into fresh-object removal, eligible-tool checks, provenance, and terminal completion; arbitrary extra Lake targets remain ineligible.”

6. **P2 — The existing direct matrix overrides the established per-case caps.**
   B5.1 promises existing caps, but [test_blaster_direct_matrix.sh:48](/Users/angerman/Projects/zw3rk/cabol/scripts/test_blaster_direct_matrix.sh:48) exports a global 1800-second default. This overrides the 3600-second CTF-07 and Bank-13 defaults in the Makefile. The reviewed profile table records these exceptions ([ctf-matrix.tsv:7](/Users/angerman/Projects/zw3rk/cabol/test/blaster_prep_cek/ctf-matrix.tsv:7), [line 24](/Users/angerman/Projects/zw3rk/cabol/test/blaster_prep_cek/ctf-matrix.tsv:24)).

   **Exact edit:**
   > “Make the receipt-writing campaign consume the committed per-row profiles and caps. Remove the direct driver’s blanket default override. Add positive checks for both 3600-second rows and a negative cap-drift test.”

7. **P2 — State paired acceptance tests and protect against strengthening assumptions.**
   B1.3, the heartbeat/pin repairs, and most B3 items lack explicit correct-case controls. Also, [BLASTER_NEXT.md:25](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:25) prohibits removing hypotheses, but adding stronger hypotheses is the usual way to weaken the claim.

   **Exact edit:** Replace boundary 3 with:
   > “Do not strengthen hypotheses, weaken conclusions, remove residual checks, or weaken mutation and anti-fake-close controls to recover closure. Any theorem-domain change requires an explicit reviewed explanation.”

   Add:
   > “Every fix requires failing and correct-case tests. B3 covers relevant and irrelevant collection tails, in-range and out-of-range operations, valid and malformed Data, and ordinary and Lean-keyword identifiers. An eligibility error must retain valid neighboring cases. Audit operations used by the 24 rows first; separately track broader language-model coverage unless a shared defect affects corpus soundness.”

8. **P2 — Correct the named Lake input and scheduling command.**
   [BLASTER_NEXT.md:94](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:94) names `lakefile.toml`; generation writes `lakefile.lean` ([blaster_scaffold_internal.ml:924](/Users/angerman/Projects/zw3rk/cabol/src/blaster_scaffold_internal.ml:924)), and provenance requires that file ([blaster_provenance.py:680](/Users/angerman/Projects/zw3rk/cabol/scripts/blaster_provenance.py:680)).

   **Exact edits:** Replace `lakefile.toml` with `lakefile.lean`. Replace the OCaml command with:
   ```sh
   nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential
   ```
   Ensure Make targets used by the aggregate also pass the required small Dune job limit.

Verification performed, both passed:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-drift
PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-vacuity
```

No files changed. No Lean/Lake builds run.
