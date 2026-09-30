# WO-D-INT — theorem-semantics corrective (Muse G3 P2-1/P2-2)

Incorporates `WORK-ORDER-COMMON.md`. Verbatim review:
`muse/g3/final-review.md` (findings P2-1, P2-2; P3-1/P3-2 are recorded as
tracked follow-ups by the controller, not this lane's scope).

- **Task ID:** D-INT. **Worktree / branch:** `blaster/d-int-20260930` @
  `~/Projects/zw3rk/cabol-blaster-d-int-20260930` (base at dispatch).
- **Allowed writes:** `src/blaster_spec_internal.ml`,
  `src/blaster_theorem_internal.ml`,
  `src/blaster_operand_internal.ml` (comment-only at ~:1737),
  `test/blaster_theorem_partial.ml`, `test/blaster_theorem.ml` (the two
  named pins only).
- **P2-1:** in `src/blaster_spec_internal.ml:942-944` replace
  `| Data.List tail => some (Data.List tail)` with
  `| Data.List (_ :: tail) => some (Data.List tail)` (empty-list tail fails
  like CEK `tailList []`); update the pinned def text in
  `test/blaster_theorem_partial.ml` (`test_model_head_tail_preserves_failure`)
  and `test/test_blaster_theorem.ml:17797`; correct the "empty-list tail
  stays valid (some)" comments in both test files and the stale note at
  `src/blaster_operand_internal.ml:1737`.
- **P2-2:** in `src/blaster_theorem_internal.ml:~330` emit
  `some (Data.Constr _ _)` instead of `some (Data.Constr 0 _)` in the
  precondition guard; update the two pinned strings in
  `test_ctf08_validated_precondition_hypothesis_present`; adjust the comment
  at ~:284-297 to state the guard asserts Constr-shape while the tag value
  comes from the theorem's own predicates.
- **Bounded verification (all green):**
  `nix develop -c dune build -j 1 test/blaster_theorem_partial.exe` ;
  `nix develop -c dune exec -j 1 -- test/blaster_theorem_partial.exe` ;
  `timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential` ;
  `timeout 300 nix develop -c dune exec -j 1 -- test/blaster_theorem_keywords.exe`.
  No Lake/proof runs.
- **Non-goals:** P3-1 residual defaults (tracked follow-up), P3-2 future-use
  eligibility, anything else.
