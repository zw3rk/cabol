# Blaster completion plan review — round 2

**Reviewer:** gpt-6-astra, xhigh

**Review mode:** fresh context, read-only

REVISE — three remaining execution gaps.

1. **P1: Require live axiom checks for every product final.**
   [BLASTER_NEXT.md:139](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:139) specifies live checks only for wired lifts. This leaves the 17 direct rows without an explicit live acceptance criterion. The existing helper checks only CTF-01 and Bank-00 ([print_blaster_product_axioms.sh:110](/Users/angerman/Projects/zw3rk/cabol/scripts/print_blaster_product_axioms.sh:110)), rejects only `sorryAx`, and can accept axiom output despite a nonzero Lake exit. Its Lake commands are also unbounded ([line 42](/Users/angerman/Projects/zw3rk/cabol/scripts/print_blaster_product_axioms.sh:42)).

   Replace the B1.4 live-check bullet with:

   > Run bounded live transitive axiom checks for every generated product final and each wired lift theorem during B5. Require the complete expected declaration set, a zero process exit, and the reviewed axiom allowlist for each role. Missing, partial, unexpected-axiom, or failed output fails the gate. Retain each check’s log and bind its declaration, role, policy version, and theorem-object digest to the corresponding campaign evidence before accepting product closure.

   Add paired tests for successful output versus partial output followed by failure, missing declarations, and an unexpected transitive axiom. This preserves permitted `blasterProven` dependencies without weakening enforcement.

2. **P2: Establish the trees needed for B4’s baseline review.**
   [BLASTER_NEXT.md:244](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:244) requires tree diffs against a “retained baseline.” The checked-in baseline contains only hashes. The identity tool deletes its generated temporary trees when each case finishes ([test_blaster_generator_identity.py:93](/Users/angerman/Projects/zw3rk/cabol/scripts/test_blaster_generator_identity.py:93)). Hash mismatches cannot supply the required file-level review.

   Insert before B4 generation:

   > Locate retained baseline trees or reconstruct them from a recorded baseline source revision and generation command in an isolated checkout. Require all reconstructed trees to match the existing expected hashes before treating them as the baseline. Retain both baseline and candidate trees, generation metadata, and reviewed file diffs. If reconstruction fails, record the gap and obtain an explicit baseline-replacement review; do not silently repin.

3. **P2: Finish campaign tooling before freezing the campaign revision.**
   B5.1 pins the exact revision and runs qualification ([BLASTER_NEXT.md:259](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:259)); B5.2 subsequently requires driver implementation, cap changes, retention, and tests ([line 271](/Users/angerman/Projects/zw3rk/cabol/lode/BLASTER_NEXT.md:271)). Those changes can alter the runner identity that B1 requires receipts to bind.

   Reorder the sections and add:

   > Implement, test, review, and commit the campaign driver, cap handling, and artifact retention before freezing the proof revision. Then pin the final clean source revision, rerun required fast checks, and run qualification and corpus proofs against it. A later proof-relevant source change requires a new revision record and revalidation of affected evidence.

The frozen-syntax boundary, honest partial-result exit, and separation of Bank-09 free-leaf research are sound. I found no remaining generator-identity/status-self-test dependency cycle.

Verification passed:

- `python3 scripts/blaster_status.py --check-drift`
- `python3 scripts/blaster_status.py --check-vacuity`
- `python3 scripts/blaster_status.py --check-anti-fake-close`
- `python3 scripts/check_blaster_axiom_allowlist.py --self-test`
- `python3 scripts/check_blaster_axiom_allowlist.py`

No repository edits or heavyweight Lean/Lake builds were performed.
