# Muse Gate 2 round 3 — evidence boundary after C-INT5

You are an independent reviewer who has not seen earlier rounds. **Read-only:
no edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).

## Candidate

- Commit: this worktree's HEAD. Round 2 (a different fresh reviewer) found
  exactly one remaining P1: the UL rebuild's `runner_env()` did not set
  `BLASTER_LAKE_REUSE=0`, so UL evidence builds used the shared-workspace
  layout whose sealed paths escape the retained attempt tree (durability).
  Corrective lane C-INT5 fixed it (`runner_env()` exports
  `BLASTER_LAKE_REUSE=0` unconditionally; regression pin
  `RunnerEnvUniversalLiftEvidenceTests` executes the REAL extracted
  `runner_env()` in both modes and requires the flag + mandatory UL vars;
  the obsolete `BLASTER_NIX_DEPS` shared-workspace seed was dropped).

## Your job (narrow, follow-up gate)

1. Verify the C-INT5 fix resolves round-2's P1 exactly
   (scripts/rebuild_blaster_universal_lift.sh `runner_env()`; the pin in
   scripts/test_blaster_evidence_mutation.py).
2. Confirm the fix introduces nothing new (the dropped BLASTER_NIX_DEPS seed
   was ONLY for the shared workspace — check no remaining consumer needs it).
3. Confirm round-2's resolved findings remain resolved (spot-check the P1
   cluster: declared-extras target rule, toolIdentity lookup, driver
   workspace containment + status gates).
4. Any new trust gap in the UL evidence path end-to-end (rebuild env →
   runner UL-evidence mode → stamp/completion → v2 receipt → classifier)?

## Context

All hermetic batteries + `make test-blaster-fast` + the nix-identity script
pass at this HEAD (controller-run, exit 0). Registry honestly 0/24;
proofRevision null until the Wave-G freeze.

End with exactly `VERDICT: ACCEPT | REVISE | REJECT`; before it, prioritized
findings (P1/P2/P3 + exact edit), commands run, frozen-syntax + claims
statements. ACCEPT only if no P1/P2 remains.
