# WO-D3 — CABOL identifiers that collide with Lean keywords

Incorporates `WORK-ORDER-COMMON.md`. Plan: `lode/BLASTER_NEXT.md` B3.3+B3.4.
CABOL surface frozen — the CABOL name never changes; only generated internal
Lean declaration names may be encoded/quoted, or a source-located Blaster
validation error is issued.

- **Task ID:** D3. **Objective:** CABOL theorem identifiers that coincide
  with Lean keywords must not break generated Lean: encode/quote generated
  declaration names internally or emit a precise source-located Blaster
  validation error, with failing + correct-case tests.
- **Grounding (verified at campaign start):** `sanitize_lean_name`
  (`src/blaster_model_internal.ml:27-42`) filters characters but passes Lean
  keywords through; the main theorem declaration is
  `src/blaster_theorem_internal.ml:3002/3047` `theorem %s :` with
  `lower_lean_name theorem.theorem_name` — e.g. a CABOL theorem named
  `THEOREM` emits `theorem theorem :` which Lean cannot parse as a
  declaration name. Diagnostic/obligation/placeholder names are already
  prefixed (`cabolBlasterDiagnostic_…`, `cabolInteger_…`) and keyword-safe.
  Name-uniqueness validation exists (`blaster_validation_internal.ml`);
  keyword handling does not.
- **Worktree / branch:** `blaster/d3-20260930` @
  `~/Projects/zw3rk/cabol-blaster-d3-20260930` (base at dispatch).
- **Allowed writes:** `src/blaster_model_internal.ml`,
  `src/blaster_theorem_internal.ml` (name emission sites only), new
  `test/blaster_theorem_keywords.ml`, `test/dune` (ONE additive stanza).
- **Design decision (controller-frozen):** use Lean guillemet-escaped
  identifiers for collision cases — emit `«theorem»` for a name that is a
  Lean keyword — applied at the name-emission boundary (a single
  `lean_decl_name` helper beside `sanitize_lean_name`/`lower_lean_name`), so
  every consumer (theorem decl, references in Spec/Prepared/Obligations,
  manifest `leanTheorem.name`) stays consistent. An escaped name must round-
  trip: the manifest records the escaped form; the CABOL-level name is
  untouched. If you find an emission site where escaping cannot stay
  consistent, fall back to a source-located validation error naming the
  keyword and the CABOL location — never a silent mangle.
- **Failing tests to add first:** theorems named for a representative keyword
  set (`THEOREM`, `DEF`, `MATCH`, `END`, `SORRY`, `AXIOM`, `PRIVATE`,
  `EXAMPLE`) currently emit unparseable declaration names (red: assert the
  emitted `theorem … :` line uses the escaped form; also assert every
  cross-module reference uses the same escaped form via
  `Blaster_gen.{spec_source,obligations_source,diagnostics_source}` and the
  manifest `leanTheorem.name` field). Correct-case: ordinary names
  (`ACCEPT-SUCCESS-IS-TRUE` style) emit exactly as before (byte-identical
  for one representative existing fixture source); a non-keyword name
  containing special characters still sanitizes as today; if you implement
  the validation-error fallback for any site, valid neighboring names stay
  eligible.
- **Keyword list:** keep it explicit in the helper (`theorem def lemma
  example instance axiom sorry match end private section namespace mutual
  partial noncomputable unsafe macro syntax set_option open import
  structure inductively fun let #eval #check` at minimum) with a test
  asserting membership handling; unknown-future-keyword safety is NOT
  required (Lean's parser is the final arbiter; escaping known keywords +
  sanitization is the frozen scope).
- **Bounded verification (sequential, -j 1, no Lake):**
  - `nix develop -c dune build -j 1 test/blaster_theorem_keywords.exe`
  - `nix develop -c dune exec -j 1 -- test/blaster_theorem_keywords.exe`
  - `timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`
- **Non-goals:** no OCCURS/partial-op work (D1/D2), no corpus edits, no
  proof runs, no Makefile/CI, no renaming of prefixed diagnostic helpers.
