# S-C Lane Review — gap-closure W2 (substrate combinators)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

- Worktree `/Users/angerman/Projects/zw3rk/cabol-sc-gap01`, branch
  `family/sc-gap01` (local, no upstream, no tags).
- Diff reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
  (4 commits: d93814054, e4ca29bdf, a7d0fe4b2, 30f7e16fd).
- Files in the diff (5, all inside the WO ACL prefixes):
  `src/backend/residual_sc_fragment.ml` (+524/−4),
  `src/backend/residual_sc_fragment.mli` (+117),
  `test/backend/dune` (+9, append-only),
  `test/backend/test_sc_gap_combinators.ml` (new, 631 lines),
  `lode/language-family/gap-closure-2026-10-03/lanes/SC-REPORT.md` (new).

## Verdict

**ACCEPT** — no blocking findings. Four minor findings below; none warrants a
revise round. Every gate I ran is green or matches the report's recorded
pre-existing baseline exactly; the report is honest (its disclosures match
what the diff actually contains; nothing found in the diff is hidden by it).

## Findings

1. **(minor) Stale backstop comment.**
   `src/backend/residual_sc_fragment.ml:6785-6787` still says the S-02
   backstop is "Unreachable through the public API today, because
   `with_decoded_context` — the only way to set `decoded_context` — always
   records a guard." `leaf_term` (added by this lane,
   `residual_sc_fragment.ml:819-832`) is now a second public way to set
   `decoded_context`, and the backstop is a deliberately reachable,
   mli-documented, tested path. Behavior is correct (fail-closed
   `Invalid_argument "A4G-E-UNGATED-CONTEXT"`); only the comment is stale.
   Doc-only fix, can ride any later touch of the module.

2. **(minor) Report cosmetic precision nits.** SC-REPORT §3 says "compare
   binder source-mapped at `file:213`", but the test pins line 203
   (`test/backend/test_sc_gap_combinators.ml:354-355`, site defined at
   `:338` — `site "ge-compare" 203`); the threshold pin "file:305" is
   correct (`:477-478`, site `:445`). §1 says "three exported combinators"
   while the module exports five new entry points (the §1/§2 tables
   themselves list all five correctly). Tables are authoritative; wording
   slips only.

3. **(minor, controller-side at filing) REGISTER PROPOSAL numbering
   collision.** The proposal claims "numbering continues CBL-01..CBL-30" —
   true at the lane's branch point (verified: no `CBL-31` exists in
   `ac04a625e`'s copy of `sections/cabol.md`), but the controller-side
   register already carries a `CBL-31` from another W2 lane. The controller
   must renumber when filing. Not a lane defect (workers may not read or
   edit the controller's live register).

4. **(note, disclosed, precedented — not a violation)**
   `test/backend/dune` was appended to (a stanza registering exactly the new
   test file; no existing stanza touched — verified in the diff). The WO ACL
   reads "`test/backend/` (a NEW test file only)"; the report discloses this
   prominently (SC-REPORT §6.3) and the identical pattern shipped in the
   reviewed, merged W1 wave (commit `8fa7101d6` "gap-closure(rl)":
   `test/cardalog/dune` +9 alongside the new
   `test_constr_redeemer_head.ml`). A new dune test file cannot build
   without its stanza; no out-of-WO path exists, so no controller amendment
   ruling is needed.

## Checks run (by me, in this worktree, serialized per the host-load law)

Build & tests (`DUNE_CACHE=enabled direnv exec .`, `-j 1`):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (full tree).
- `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec --
  test/backend/test_sc_gap_combinators.exe` →
  `Ran: 15 tests in: 0.42 seconds. OK`, exit 0 — the report's "15 tests OK"
  reproduced exactly.
- `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune build -j 1
  @test/backend/runtest --force` → exit 1 with **exactly two** failing
  suites, both the report's recorded pre-existing pair, at the report's
  exact case counts:
  `FAILED: Cases: 10 Tried: 10 Errors: 0 Failures: 2` (test_constant_provenance)
  and `FAILED: Cases: 18 Tried: 18 Errors: 6 Failures: 0`
  (test_cps_producer_seams). Every other backend runner passed, including
  the new suite, the untouched sibling `test_residual_sc_fragment`, and
  `reg_D4_tails_to_guard` (which copy-compiles the modified module).
  Pre-existingness verified two ways: RK-REPORT §6.6 records both suites
  FAILED at the W1 branch base (`RK-REPORT.md:328-329`), and neither
  suite's source references `Residual_sc_fragment` at all (grep over
  `test_constant_provenance.ml` / `test_cps_producer_seams.ml`: zero hits).
  (Note: `dune test -j 1 @test/backend/runtest` errors with "does not match
  any known test" on this dune 3.18 tree; the directory-scoped
  `dune test -j 1 test/backend` and the forced alias build above are the
  working forms.)

Fixture pin check (run myself, final tree):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

byte-identical to SC-REPORT §4. All five route commands exit 1 with the
recorded baseline diagnostics (tails captured): cabol → line-10 caret under
the locked `TAG 0` form (Unknown keyword, `10:36` region); pascard →
`[PASC-E2001] …:2:5 syntax error`; adabasic → `[ABAS-E2101] …:2:1 TARGET
requires a dotted target name`; karda → `syntax line 1, column 1 …:
unexpected character`; cardalog → `CLOG-LC2-E-PARSE …:1:33-1:33: invalid
character '['`.

Additive-only corpus spot-check (5 pre-existing cabol units from the
read-only campaign corpus, parsed in this worktree):

| unit | VERIFICATION.md baseline | this worktree |
|---|---|---|
| CU-001 anonymous-da | exit 1, `74:36` Syntax error | exit 1, diag at `74:36` |
| CU-013 decentralize | exit 1, `165:36` | exit 1, `165:36` |
| CU-021 htlc-aiken | exit 1, `66:36` | exit 1, `66:36` |
| CU-025 payment-spli | exit 1, `81:36` | exit 1, `81:36` |
| CU-048 nebula | exit 1, `136:36` | exit 1, `136:36` |

Route behavior unchanged (expected: the lane touches no parser, no frontend,
no grammar — the diff is backend-substrate-only; now verified, not assumed).

Law hygiene:

- `git log --format='%(trailers)'` over the 4 lane commits → empty; grep for
  co-authored/generated-by/assisted-by → 0. Plain messages, configured
  identity only.
- Branch has no upstream (`git rev-parse --abbrev-ref
  family/sc-gap01@{upstream}` → "no upstream configured"); no tags contain
  HEAD; working tree clean.
- No ledger/corpus/campaign paths in the diff (5 files only, listed above);
  `flake.nix`, `migration-ledger.json`, `corpus-idiomatic/`,
  `test/family/locked_fc01/` untouched.
- Test-tree diff is extensions only: the new file plus an appended dune
  stanza; no existing test file or assertion modified anywhere.

Report-vs-diff honesty:

- Every W1 quote the report leans on exists verbatim in the controller's
  merged copies: VP-REPORT.md:274 ("exposing a fragment-from-term seam"),
  VA-REPORT.md:208-209 ("lane-V-A leaf fragment constructor"),
  RK-REPORT.md:380-381 ("strict payload comparisons (`>=`/`>`) await a
  backend bound-vs-bound integer primitive"), RP-REPORT.md:306-308 (the
  CountUnique threshold-from-bound-variable bullet naming
  `bounded_authorized_signer_count_at_least_bound_in_context` — the exact
  name this lane now exports).
- Audit-completeness claim verified: grep over all W1 lane reports shows
  exactly RK/RP/VA/VP mention `Residual_sc_fragment`; R-P §5's third bullet
  (RP-REPORT.md:310-313) is a pascard-surface typed-accessor gap deferred to
  V-P, naming no backend combinator — the report's "record why not" is
  accurate.
- Not run by me: the full-tree `dune test -j 1` (the controller runs the
  serialized full suite at merge; the ask scopes me to the lane's tests —
  the report's 183-runner figure is its own record), `make
  test-golden-uplc` and `make compile-examples` (the WO flags no codegen
  impact, so neither is required; the report ran both belt-and-braces with
  at-base demonstrations of the identical failures).

## Correctness assessment (full diff read)

- `bound_int_at_least` / `bound_int_greater_than`
  (`residual_sc_fragment.ml:2950-2995`): exact structural twins of the
  pre-existing `bound_int_equal` (:2935-2948) — same validation set
  (`validate_message`, `validate_context left_var`; `context_var` validated
  inside `builder`, :403), same `compare_bound_core` shape. The operand
  flip is correct: `PLte [right; left]` ≡ `left >= right` (equality
  accepts), `PLt [right; left]` ≡ `left > right` (equality rejects) — both
  pinned by live accept/reject evaluations in the tests, including
  bound-vs-bound with the *same artifact* flipping verdict as the datum
  changes (no operand baked in — the R-K ask).
- `leaf_term` (:819-832): validates scope/context/site and enforces the
  module's total `No_fields` invariant on the supplied term before anything
  composes; wraps the term verbatim with the site as source-map evidence.
  The conservative context scan (`term_mentions_var`, :790-793, reusing
  `reserve_term_names`) routes a context-reading leaf into the pre-existing
  S-02 backstop at `term` (:6780-6790) — fail-closed `invalid_arg`, never a
  purpose-unguarded emission; a shadowing binder counts as reading
  (fail-closed direction, documented in the mli and report §2/§6.1).
  Name-collision safety is the module's existing machinery, verified:
  `builder` reserves every binder/reference of the downstream
  (`success.body`) term (:430) and `fresh` refuses duplicates (:356-362),
  so generated names cannot capture leaf binders. Compose-under-gate
  semantics (outermost guard wins, `finish` :449-452) verified by tests
  including purpose-refusal of a Minting context.
- `bounded_authorized_signer_count_at_least_bound{,_in_context}`
  (:4527-4944): assembly mirrors the int-threshold twins line for line
  (compared :4346-4373 and :4509-4520 against the new bodies), with
  `threshold_nonnegative_guard` (:4527-4544) substituted for
  `core_terms.validation` — the `0 <= threshold_var` check runs before the
  signer-list validation walk, so a negative live threshold rejects with
  the leg's own message even against a fully-matching signer list (tested
  in all three positions). An oversized live threshold is unsatisfiable
  (count ≤ distinct-key cardinality) — rejects, never accepts.
  `max_signatories` overflow behavior preserved. The trailing-`unit`
  amendment (commit a7d0fe4b2) touches only this lane's own new entry
  point and its own test call sites.
- Internal refactor: the private core helper's `~threshold:int` became
  `~threshold_term` (:3888, :3951); both pre-existing wrappers pass
  `i threshold_sp threshold` (:4349, :4512) — the same term at the same
  span as before, so the existing combinators' emitted CPS is unchanged.
  Pinned by the untouched sibling suite and by
  `test_count_int_threshold_sibling_unchanged`.
- Test quality: genuinely value-level — every combinator is compiled
  through the real backend (`Compile.compile_from_cps`) and evaluated
  against concrete ScriptContext Data (`Eval_reference`), with accept AND
  reject vectors; located source-map assertions pin exact lines (203, 305);
  constructor error paths assert the `A4G-E-*` codes; the sibling-unchanged
  case pins additivity. `validate_semantics = false` matches the untouched
  sibling suite's house config (test_residual_sc_fragment.ml:177) — not a
  weakening.

## Report-contract check (COMMON-LAWS §"Return contract")

All seven sections present and in order (summary, semantics table, test
evidence, fixture pin check, GAP-class claim, uncertainties/findings,
REGISTER PROPOSAL). The GAP-class section correctly claims mechanism
unblocking rather than class retirement (substrate lane, no FE wiring — WO
constraint 3 honored: no `src/<language>/` file in the diff). Admitted
limitations (S-02 design decision, free-variable exposure of leaf terms,
dune append, pre-existing breakage) are all real, scoped, and match the
diff; nothing hidden was found.
