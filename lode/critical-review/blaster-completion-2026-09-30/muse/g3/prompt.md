# Muse Gate 3 — theorem-semantics implementation review

You are an independent reviewer. You did not author this work. **Read-only:
no edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).

## Candidate

- This worktree's HEAD. Subject: Wave D theorem semantics — plan
  `lode/BLASTER_NEXT.md` B3 (OCCURS bounds ± `ASSUME VALID LEDGER CONTEXT`;
  partial-operation behavior vs CEK; Lean-keyword identifiers) implemented
  by lanes D1, D2 (census/differentials), D2b (model fix), D3 (keyword
  gate), plus one controller integration repair (a D3 byte-identity spec
  pin updated after D2b's prelude change).
- Read: `lode/critical-review/blaster-completion-2026-09-30/WO-D1.md`,
  `WO-D2.md`, `WO-D2b.md`, `WO-D3.md`, the new suites
  `test/blaster_theorem_occurs.ml`, `test/blaster_theorem_partial.ml`,
  `test/blaster_theorem_keywords.ml`, and the touched generator sources
  `src/blaster_spec_internal.ml` (~:906-958 prelude), 
  `src/blaster_operand_internal.ml` (emission sites),
  `src/blaster_theorem_internal.ml` (valid_context_guards +
  `theorem_partial_op_precondition_guards` + name gate),
  `src/blaster_model_internal.ml` (validate_theorem_names).

## THEOREM-DOMAIN CHANGE to review explicitly (B3 law: any theorem-domain
change requires an explicit reviewed explanation)

ctf-08-lending's generated theorem now carries validated-precondition
hypotheses (`theorem_partial_op_precondition_guards`): for theorems whose
integer-FUNCTION hypotheses read datum fields through DATA-CONSTR-TAG over
DATA-CONSTR-FIELD-DATA chains, the hypothesis asserts the field has the
expected Constr-0 shape, making the new none arms unreachable there (the
CEK reference fails on those contexts). The supervisor ACCEPTed the
conclusion (hypotheses strengthened minimally; conclusions unchanged; only
the census-exercised chain preconditioned). Review this reasoning
independently: does the added hypothesis exclude ONLY contexts where the
compiled CABOL fails identically (no strengthening beyond CEK behavior)?
Is the scoping chain-detection sound (no false positives preconditioning
unrelated theorems)?

## Also decide

1. D1: the pinned denotations (full-ledger under the assumption via
   length-at-most guards; bounded-prefix without) match
   `src/cps/transform_v3_helpers.ml`'s compiled walkers; differentials used
   the frozen compile pipeline + Eval_reference.
2. D2b: the 9 audited ops Option-totalled with NO silent defaults; wraps
   preserve failure (`.error _ => none`); 46 theorem-suite pins re-pinned at
   equal-or-higher strength; census says only ctf-08 exercises them — verify
   the census methodology (no other row reads through the audited chains).
3. D3: keyword-colliding theorem names rejected with a source-located error
   at the shared validation gate (plan-conforming fallback); ordinary names
   byte-identical (six pins unchanged; the spec pin's reviewed update is the
   D2b interaction — is its reason sound?).
4. Any place where the frozen CABOL surface changed (forbidden) or a test
   was weakened rather than re-pinned?
5. Claims-vs-evidence across the four lane reports.

All Wave-D gates (three new suites + the 477-test theorem suite) pass at
this HEAD (controller-run, exit 0). End with exactly
`VERDICT: ACCEPT | REVISE | REJECT`; before it, prioritized findings
(P1/P2/P3 + exact edit), commands run, frozen-syntax + claims statements.
