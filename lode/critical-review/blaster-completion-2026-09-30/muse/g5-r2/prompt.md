# Muse Gate 5 round 2 — identity delta review + repin decision

You are an independent reviewer who has not seen round 1. **Read-only: no
edits, no builds, no Lean/Lake/Nix runs; do NOT run the generator** (cheap
grep/sed/python3 -c ok).

## Candidate

- This worktree's HEAD. Round 1 (different fresh reviewer; verbatim at
  `muse/g5/final-review.md`) returned REVISE with 5×P1. The controller
  applied every documentation correction (identity-review/ANALYSIS.md now:
  ctf-08's 2 extra Spec hunks classified; manifest delta described as
  `uplcTextBytes`/`uplcTextLines` metric-only; artifact attribution
  narrowed to CPS/binder fixes; G3-sequencing recorded; repin acceptance
  law anchored to independently-computed digests over the REVIEWED trees).
  G3 has since ACCEPTed (r2) after the D-INT corrective, and candidates
  were REGENERATED at the post-D-INT revision with a round-2 addendum
  (census shape unchanged: 22×6, ctf-08×8, ctf-09×4; D-INT only modifies
  already-classified hunk contents).

## Verify (round-2 gate)

1. Every round-1 P1 resolved: re-check ANALYSIS.md claims against the r2
   diff pack (`identity-review/r2/*.diff`) — classification completeness,
   manifest metric-only description, G3 ACCEPT recorded (ledger +
   muse/g3-r2/), ListTail defect fixed (G3-r2's subject), anchored repin
   procedure present.
2. Independent spot-checks (as in round 1): recompute the census from the
   r2 diffs; verify Prepared/Optimize/Diagnostics/lakefile/toolchain
   byte-identical; verify the prelude hunk is byte-identical 24/24 and now
   contains the ListTail `(_ :: tail)` arm; verify ctf-08's guard text is
   `Data.Constr _ fields` shape-only; verify manifest hunks are
   metric-embedding only.
3. The repin decision: with every delta classified and G3 ACCEPT recorded,
  is the repin (per the anchored acceptance law in ANALYSIS.md) now
   authorized? ACCEPT = repin may proceed exactly per that law.

End with exactly `VERDICT: ACCEPT | REVISE | REJECT`; before it:
prioritized findings, commands run, frozen-syntax + claims statements.
