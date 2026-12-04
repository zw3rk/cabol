# WO-D2 — partial-operation behavior vs CEK (malformed Data, failed conversions, indices)

Incorporates `WORK-ORDER-COMMON.md`. Plan: `lode/BLASTER_NEXT.md` B3.2+B3.4.
CABOL surface frozen. **This lane changes theorem-domain semantics only with
an explicit reviewed justification** — the supervisor reviews every semantic
conclusion before integration; never silently substitute defaults, never
weaken a theorem to keep it provable.

- **Task ID:** D2. **Objective:** differential-test the generated Lean
  model's partial operations against CEK behavior for malformed Data, failed
  conversions, invalid indices, and out-of-range fields; repair the model
  where UPLC fails but the Lean defaults (0, "", empty data/list), or
  require an explicit validated precondition hypothesis instead.
- **Grounding (verified at campaign start):** the default-substituting
  prelude is `src/blaster_spec_internal.ml:906-958` (`cabolDataConstrTag`→0,
  `cabolDataConstrFieldData`→`Data.Constr 0 []`, `…FieldInteger`→0,
  `…FieldBytes`→"", `cabolUnIData`→0, `cabolUnBData`→"",
  `cabolDataListHead/Tail` defaults); the divide family wraps `.error _ => 0`
  at `src/blaster_operand_internal.ml:1534-1538`; emitters at :596-601,
  :1461-1465, :1544-1545, :1671-1694. The FAIL-shaped counterparts:
  `src/backend/eval_reference.ml` (UnIData :494, HeadList/TailList :473,
  UnConstrData :610, divide-by-zero :226) and `src/kernel/data_project.ml`
  (Error on wrong constructor / out-of-range index). The Option-totalling
  pattern that preserves failure already exists in the same file
  (`cabolDataPathField` :723-729, `cabolDatumIntegerPathField` :752-755).
- **Worktree / branch:** `blaster/d2-20260930` @
  `~/Projects/zw3rk/cabol-blaster-d2-20260930` (base at dispatch).
- **Allowed writes:** `src/blaster_spec_internal.ml`,
  `src/blaster_operand_internal.ml`, new `test/blaster_theorem_partial.ml`,
  `test/dune` (ONE additive stanza).
- **Required sequence (audit before changing):**
  1. **Census first:** for each defaulting def above, determine whether the
     24 product rows' generated Lean actually exercises it (scan the
     generated sources for the 24 fixtures — you may run the generator via
     `Blaster_gen.lean_source` on the existing corpus contract strings; no
     Lake). Record the census in your report.
  2. **Red differential tests** (new executable; libs need `cabol.backend`
     + `cabol.kernel` per the dune stanza note): for representative ops —
     integer extraction from non-I Data, bytes extraction from non-B,
     wrong-tag constr access, out-of-range field index, head/tail of empty,
     divide by zero — assert today's generated-model text shows the default
     while `eval_reference` returns Failure for the compiled equivalent.
  3. **Fix, scoped by the census:** for ops NOT exercised by the 24 rows:
     switch the emitted model to Option-totalling failure (match the
     `cabolDataPathField` pattern) or a source-located eligibility error —
     your choice, justified in the report. For ops EXERCISED by the 24 rows:
     prefer adding an explicit validated-precondition hypothesis (the value
     has the expected shape) so the default becomes unreachable in the
     theorem — this is a theorem-domain change: it MUST be flagged in the
     report for supervisor + Muse G3 review, with the exact hypothesis text
     per affected row; never weaken a conclusion or remove a residual check.
  4. **Correct-case tests:** neighboring well-formed cases remain eligible
     and generate the same proofs-relevant statements (no vacuous guard).
- **Bounded verification (sequential, -j 1, no Lake):**
  - `nix develop -c dune build -j 1 test/blaster_theorem_partial.exe`
  - `nix develop -c dune exec -j 1 -- test/blaster_theorem_partial.exe`
  - `timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`
- **Non-goals:** no OCCURS-tail work (D1), no identifiers (D3), no corpus
  edits, no proof runs, no Makefile/CI.
