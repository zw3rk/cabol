# Muse Gate 3 round 2 — theorem semantics after D-INT

You are an independent reviewer who has not seen round 1. **Read-only: no
edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).

## Candidate

- This worktree's HEAD. Round 1 (different fresh reviewer; verbatim at
  `muse/g3/final-review.md`) returned REVISE with two P2s:
  - P2-1: `cabolDataListTail []` returned `some []` where CEK `tailList []`
    fails (empty-list tail must fail like CEK; the model-HEAD pair was
    inconsistent).
  - P2-2: the ctf-08 precondition guard hardcoded `some (Data.Constr 0 _)`,
    excluding future nonzero-tag CEK-success contexts; should assert
    Constr-shape (`some (Data.Constr _ _)`) with the tag value left to the
    theorem's own predicates.
  Corrective lane D-INT applied both exact edits (single commit; plus the
  authorized byte-identity spec pin update in test_blaster_theorem_keywords.ml
  with both reviewed reasons inline).

## Verify (narrow follow-up)

1. P2-1 fixed: `src/blaster_spec_internal.ml` —
   `| Data.List (_ :: tail) => some (Data.List tail)` (empty/non-list ⇒
   none); pins updated in test_blaster_theorem_partial.ml +
   test/test_blaster_theorem.ml; comments corrected (incl.
   src/blaster_operand_internal.ml ~:1737).
2. P2-2 fixed: `src/blaster_theorem_internal.ml` guard emits
   `some (Data.Constr _ _)`; the two pinned strings in
   `test_ctf08_validated_precondition_hypothesis_present` updated; comment
   states shape-only.
3. Nothing else regressed (spot-check the round-1 PASS items: OCCURS
   denotations, census, keyword gate, byte-identity pins with the two
   documented reviewed reasons).
4. Round-1 P3-1 (residual unaudited defaults: cabolSerialiseData exercised
   by bank-11/12/13 etc.) and P3-2 were parked by the controller as tracked
   follow-ups under B3.4 — confirm parking is lawful (no current corpus
   soundness impact claimed beyond what the census shows) or flag.

All four suites green at this HEAD (controller-run). End with exactly
`VERDICT: ACCEPT | REVISE | REJECT`; before it: prioritized findings,
commands run, frozen-syntax + claims statements. ACCEPT only if no P1/P2
remains.
