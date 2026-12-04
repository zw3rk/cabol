# WO-D1 — OCCURS tails ± ASSUME VALID LEDGER CONTEXT; DUMP2 removal

Incorporates `WORK-ORDER-COMMON.md`. Plan: `lode/BLASTER_NEXT.md` B3.1+B3.4.
CABOL surface frozen: tests use existing syntax only; fixes land in Blaster
lowering/model emission or as source-located eligibility errors.

- **Task ID:** D1. **Objective:** establish with red→green tests that the
  generated theorem's bounded collection views mean the same thing as the
  compiled frozen CABOL source, for relevant and irrelevant `OCCURS` tails,
  with and without `ASSUME VALID LEDGER CONTEXT`, including nested
  policy/token-map tails; remove the DUMP2 debug diagnostic.
- **Grounding (verified at campaign start):** bounded prefix views are
  emitted by `src/blaster_predicate_internal.ml` (`lean_bounded_data_*`
  :7-40, :252-331 — tails beyond the bound match `_` and contribute 0;
  nested value-map walks :42-92 default exhausted tails to 0). The
  assumption toggles `valid_context_guards` at
  `src/blaster_theorem_internal.ml:284-325`, whose
  `theorem_list_length_at_most_guard` (:190-203) constrains the FULL ledger
  list to ≤ the OCCURS bound — that is what reconciles the prefix view with
  the whole collection. The compiled twin is
  `src/cps/transform_v3_helpers.ml:1681+` (bounded scan stops after `limit`).
  `compile_to_uplc` (test_blaster_theorem.ml:14207) +
  `src/backend/eval_reference.ml` give the runtime side for differential
  checks.
- **Worktree / branch:** `blaster/d1-20260930` @
  `~/Projects/zw3rk/cabol-blaster-d1-20260930` (base at dispatch).
- **Allowed writes:** `src/blaster_predicate_internal.ml`,
  `src/blaster_theorem_internal.ml`, `test/test_blaster_theorem.ml` (ONLY the
  DUMP2 removal + your new suite registrations; no other edits),
  new `test/blaster_theorem_occurs.ml`, `test/dune` (ONE additive stanza;
  controller serializes stanza conflicts at integration).
- **Failing tests to add first (new executable; copy the
  parse→`Blaster_gen.spec_source`/`lean_source` pattern from
  test_blaster_theorem.ml:15066-15079):**
  1. `OCCURS 1` on inputs/outputs + a relevant second element, WITH the
     assumption: the length-at-most guard must make the second element
     contradictory — assert the guard is emitted and states the full-ledger
     bound, and document (test comment) that the predicate denotes the full
     ledger collection under the assumption.
  2. Same source WITHOUT the assumption: the view is the bounded prefix;
     assert the tail binder is ignored and STATE the denotation in a test
     comment (this is the honesty requirement: the test pins which
     interpretation holds, not that one is silently chosen).
  3. Nested policy/token-map tails (`lean_bounded_data_value_asset_quantity`
     shape): exhausted policy/token beyond bounds contributes 0 in the model;
     differential-check the same source through `compile_to_uplc` +
     `eval_reference` behavior for the corresponding runtime walker.
  4. Irrelevant-tail case: an element beyond the bound that the predicate
     does not mention must not change either interpretation.
  5. If any case shows the generated Lean DISAGREES with the compiled CABOL
     behavior, that is the red test: fix the lowering (bounded view emission
     or guards) — never the corpus source — or, if the frozen source cannot
     be modeled soundly, emit a source-located Blaster eligibility error and
     prove neighboring valid cases remain eligible (correct-case tests).
- **DUMP2:** remove the `DUMP2:` diagnostic at
  `test/test_blaster_theorem.ml:19678` (and only its own call site). Verify
  no other test asserts on it.
- **Bounded verification:** build + run ONLY your new executable and the
  theorem suite, sequentially, with small job limits, under `nix develop -c`:
  - `nix develop -c dune build -j 1 test/blaster_theorem_occurs.exe`
  - `nix develop -c dune exec -j 1 -- test/blaster_theorem_occurs.exe`
  - `timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`
  No Lake; no proof runs; no other dune targets.
- **Non-goals:** no partial-operation semantics (D2), no identifier
  encoding (D3), no corpus/contract edits, no Makefile/CI.
