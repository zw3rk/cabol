# WO-A (uplc) defect-remediation r1 review — REVISE

**Verdict: REVISE** — 9 of 10 DEFs fully verified (citation real, fix implements the
packet/decision, regression test present with a sound fail-before mechanism);
DEF-A-10 is partially fixed: the headline doc comment is corrected but a second
contradicting comment inside the packet-cited range survives at the range-end
commit. One exact, one-line correction is required (below). No dishonesty found;
no fabricated evidence; the golden-regeneration commit matches its claims.

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — per the user's 2026-09-28 direction (fourth
  review-provider substitution, CLAUDE.md); date 2026-09-28.
- **WO:** WO-A (uplc) — DEF-A-01..A-10, substrate, main checkout.
- **Diff range reviewed:** `b8cf96a5d..b637bd599`, scoped to
  `src/ test/ scripts/ examples/ Makefile` excluding `examples/corpus-idiomatic/`.
- **Audit pin for citations:** `4bb9e39c4e750112415365345b379ce2a02b9e9f`.
- **Method:** read-only. Citations checked via
  `git show 4bb9e39c4e750112415365345b379ce2a02b9e9f:<path>`; fixes and tests read
  via `git show <commit>` / `git diff` in the range; no builds, no test runs, no
  writes outside this dossier (see "Not checked").

## WO commits in scope (11)

```
2436e9356 DEF-A-01  2ac0eb051 DEF-A-02  18acd2ef4 DEF-A-03  1261f38c1 DEF-A-04
f7ea16c7f DEF-A-05  5cf58af22 DEF-A-06  09505bf9d DEF-A-07  e38d0744c DEF-A-08
3ab35cdc4 DEF-A-09  656482477 DEF-A-10  b637bd599 golden/example regeneration
```

Scope discipline verified: `git diff --name-only b8cf96a5d..b637bd599` over
`src/ scripts/ Makefile test/backend` yields exactly the WO files
(`src/uplc/*`, `src/cps/optimize.ml`, `test/backend/reg_A*.ml`, `test/backend/dune`)
plus the regenerated artifacts — no stray source edits, no `scripts/` or
`Makefile` changes in the range.

## Per-DEF verification

### DEF-A-01 [CRITICAL] — VERIFIED (fix + value-level test)
- **Citations at pin — all real.** `git show 4bb9e39c:src/uplc/codegen_textual.ml`
  (convert_primop, `| PDiv -> DivideInteger` at pin lines ~113–115);
  `src/uplc/optimize.ml` DivideInteger fold with `Z.fdiv` (pin ~460–466);
  `src/cps/optimize.ml:329-333` PDiv folds with OCaml `/` under the factually
  wrong comment ("semantics OCaml shares with UPLC's divideInteger");
  `src/cps/transform_expr.ml:1401` `Divide -> PDiv`.
- **Fix implements D-1(a) exactly** (commit 2436e9356): `PDiv -> QuotientInteger`;
  new `QuotientInteger` constant-fold arm with `Z.div` and the same
  2^255/-1 out-of-range guard as DivideInteger (which keeps its floor `Z.fdiv`
  fold — Plutus-correct, so the pre-existing `reg_C3_divide_floor_fold` pin
  stays valid); CPS comment corrected to state OCaml `/` matches
  quotientInteger. `PDiv`/`PQuotient` kept distinct as AST constructors (packet
  sanctioned the overlap). Verified consequence: `FUNCTION DIVIDE-INTEGER` maps
  to `PDiv` (`src/cps/transform_expr.ml:1218-1219`), so it now exposes
  truncation too — accurately described in the commit message; covered by the
  D-1 breaking-change veto window recorded in the decisions file.
- **Regression test** `test/backend/reg_A1_divide_truncating.ml` is genuinely
  value-level: compiles a CABOL contract accepting iff `-7 / 2 = -3`, evaluates
  the compiled validator through the host evaluator
  (`Eval.evaluate_validator_with_data`) at O0..O3 with constant operands and
  with the divisor from the redeemer (packet acceptance met); asserts O0 text
  names `quotientInteger` and not `divideInteger`; pins negative-operand folds
  for both folders (UPLC `optimize_at_level` on a QuotientInteger redex; CPS
  `fold_constants` on PDiv).
- **Fail-before mechanism verified by reading:** the host evaluator floors
  DivideInteger and truncates QuotientInteger
  (`src/backend/eval_reference.ml:637-645`, `Z.fdiv` vs `Z.div`), so pre-fix the
  unfolded `-7/2` evaluated to −4 → REJECT → tests 1–2 fail; pre-fix there was
  no `QuotientInteger` fold arm → test 4 fails; the emission-name test 3 fails.
  The claimed "4/5 fail pre-fix" is consistent (test 5 pins the CPS fold that
  was already truncating). Not executed here (see Not checked).

### DEF-A-02 [HIGH] — VERIFIED (fix + test)
- **Citations at pin — all real.** `validator.ml` `is_valid_force_target`
  (pin ~171–185) has no `Force` case, so the emitted
  `Force (Apply (Apply (Apply (Force (Builtin IfThenElse), …))))` spine ends
  recursion on a `Force` node → `_ -> false` → InvalidForceTarget;
  `ChooseData -> 6` at pin ~108; `count_builtin_args` (pin ~247–252) has no
  `Force` case; codegen emits exactly 7 chooseData args
  (`codegen_textual.ml` pin ~357–369, "expects exactly 7 arguments") and the
  forced IfThenElse shape (pin ~405–410); the M16 structural_validator
  precedent and its comment are at `structural_validator.ml` pin ~238–241.
- **Fix** (commit 2ac0eb051) mirrors M16: `Force t -> is_valid_force_target t`
  (look-through), `count_builtin_args` gains a `Force` case (arity check now
  fires), `ChooseData -> 7`. Additionally accepts `Var _` force targets —
  broader than the packet's letter but honestly justified in the comment and
  commit (O2/O3 `share_forced_builtins` call sites are `Force (Var f_…)`
  spines; the walk is env-free). Force of literal constant/lambda/error is
  still rejected. Recorded here as an observation, not a defect: the validator
  is a lint, and the loosening is documented at the code.
- **Regression test** `reg_A2_validate_forced_builtins.ml`: positive (exact TIf
  emission shape validates; share_forced_builtins shape validates; 7-arg
  chooseData validates), negative (8-arg chooseData and 4-arg ifThenElse
  rejected with `InvalidBuiltinArity (…, 7, 8)` / `(…, 3, 4)`; `Force` of a
  lambda still `InvalidForceTarget`), end-to-end (conditional contract compiles
  with `validate_semantics = true`, no BE-UPLC-SEM diagnostics).
- **Fail-before:** tests 1, 4, 5, 7 fail pre-fix by the pin code paths above;
  mechanism sound. Not executed here.
- **Sweep claim:** "all 93 contracts that compile without --validate now also
  compile with it (was 1/94)". `git ls-tree -r 2ac0eb051 -- examples/ | grep
  '\.cabol$' | grep -v corpus-idiomatic | wc -l` = **93**, so the "94"
  denominator is off by one against the tree (possibly counting one
  non-compiling contract). Substantive claim consistent with the fix mechanics;
  denominator unverified. Minor.

### DEF-A-03 [MEDIUM] — VERIFIED (fix + value-level test)
- **Citations at pin — real.** `optimize.ml` pin ~379–391: drop condition is
  only `contains_error arg'`; `is_total`/`builtin_may_fail` exist at pin
  ~202–227 and `is_total` covers the may-fail family
  (`Builtin b -> not (builtin_may_fail b)`, strict `Apply`).
- **Fix implements D-2(a) exactly** (commit 18acd2ef4): drop additionally
  requires `is_total arg'` (which, via the existing analysis, also covers the
  `builtin_may_fail` family — (a) subsumes the packet's (b) here).
- **Regression test** `reg_A3_dead_binding_totality.ml` is value-level
  (evaluator-run): `\r.(\x.unit)(unConstrData r)` applied to `I 5` must fail at
  O0..O3 alike; control: a total unused argument (`addInteger 1 2`) is still
  eliminated at O3. Fail-before mechanism sound (pre-fix the O1+ pass dropped
  the binding → Success(unit)). Note: the test drives the optimizer+evaluator
  directly on a hand-built UPLC term rather than compiling a source snippet —
  value-level per the packet's intent (asserts evaluation outcomes, not
  structure); acceptable for an optimizer-pass defect. Not executed here.

### DEF-A-04 [MEDIUM, latent] — VERIFIED (fix; no new test, justified)
- **Citations at pin — real.** Byte-identical `builtin_may_fail` tables at
  `optimize.ml` pin ~202–213 and `cse.ml` pin ~103–119 (diff of 1261f38c1
  deletes both copies; contents compared — no entry lost or added).
- **Fix deviates from the packet's letter in mechanism only:** instead of
  `Cse` reusing `Optimize.builtin_may_fail`, a new leaf module
  `src/uplc/builtin_domain.ml` holds the table and both re-export it. The
  stated reason is verified: `Optimize` already calls `Cse`
  (`src/uplc/optimize.ml:683` `Cse.compare_term`, `:808` `Cse.apply_cse`), so a
  direct Cse→Optimize edge is a cycle. `optimize.mli:21` still exports
  `builtin_may_fail` (callers unchanged). Packet acceptance ("single source
  compiles; CSE tests green") met in substance; no behavioral change, so the
  absence of a new regression test is justified (packet demanded none).

### DEF-A-05 [LOW] — VERIFIED (fix + test)
- **Citation at pin — real.** `codegen_textual.ml` pin ~460–466:
  `List.hd position_chain` under "chain is always length 1".
- **Fix is the packet's exact prescription** (commit f7ea16c7f):
  `match position_chain with [position] -> … | _ -> failwith "…single-level…
  %d levels for field '%s'"`.
- **Regression test** `reg_A5_church_chain_guard.ml`: crafts a 2-level chain
  over a Church-encoded record via a real `Field_analysis.field_info`; I
  verified against `src/cps/field_analysis.ml:215-243` that
  `get_field_position_chain` yields `[0; 1]` for the crafted entries, so the
  ChurchEncoded branch genuinely receives a 2-element chain (post-fix:
  Failure naming "single-level"; pre-fix: silently generated FstPair for level
  0 → the `Ok t` branch fails the test). Control: 1-level chain still flat.
  Mechanism sound; not executed here.

### DEF-A-06 [LOW] — VERIFIED (fix + test)
- **Citations at pin — real.** `source_map_v3_writer.ml` pin ~36–42
  (`List.sort` on (line, column) only) and ~93–147 (mutable `delta_state`
  threaded through nested `List.map`).
- **Fix is the packet's exact prescription** (commit 5cf58af22):
  `List.stable_sort` tiebreaking on (line, column, filename, source line,
  source col, name); nested maps rewritten as explicit `List.fold_left` with
  rev-accumulation (order-preserving; I checked the outer/inner rev handling —
  behavior-preserving).
- **Regression test** `reg_A6_sourcemap_determinism.ml`: three mappings share
  generated position (2,5) with distinct sources; asserts byte-identical JSON
  for reversed and rotated input, plus same-input stability. Fail-before
  depends on OCaml `List.sort`'s documented instability actually reordering
  these equal keys for these permutations — credible and deterministic for the
  fixed inputs, but not executed here (see Not checked).

### DEF-A-07 [LOW] — VERIFIED (fix + test), with a deviation to record
- **Citation at pin — real.** `span_final_complete.ml` pin ~344–352:
  `List.find_opt (fun (k, _) -> String.starts_with ~prefix:"_compute_expr_" k)
  ctx.loc_map` — first marker wins for every ≥2-arg builtin Apply.
- **Fix** (commit 09505bf9d) takes the packet's *second* sanctioned alternative
  ("key the lookup by the actual expression **or drop the heuristic**"): the
  borrow is dropped; applications get a plain `Expression "application"` span.
  The commit honestly justifies why keying is impossible (no per-statement
  anchor at the application node). Consequence to record: the packet's
  acceptance line ("maps each application to its own statement") is
  deliberately not met — wrong attribution is removed rather than replaced
  with correct attribution. Within the packet's own Fix options; informational.
- **Regression test** `reg_A7_compute_span_borrow.ml`: two multi-arg
  applications + two markers at distinct locs → asserts no generated mapping
  borrows a marker loc. Pre-fix both borrowed the first marker's loc → fails.
  Mechanism sound; not executed here.

### DEF-A-08 [LOW] — VERIFIED (fix + test; D-3)
- **Citations at pin — real.** `structural_validator.ml` pin ~176–177
  (MissingDelayInRecursion pattern) and pin ~283
  (`| MissingDelayInRecursion -> SevError`).
- **Fix implements D-3 exactly** (commit e38d0744): demoted to `Warning` with
  a comment naming the decision.
- **Regression test** `reg_A8_missing_delay_warning.ml`: the exact matched
  shape (fully bound `\g.\x.\f. g (x x)` — I verified it reaches the pattern
  through the `Lambda` recursion) yields `errors = []` with
  MissingDelayInRecursion among warnings; control: FreeVariable remains
  SevError. Fail-before: the shape landed in `errors` pre-fix. Mechanism sound;
  not executed here.

### DEF-A-09 [LOW] — VERIFIED (fix + test)
- **Citations at pin — real.** `uplc_pp.ml` pin :56 (`String.escaped s` for
  string constants) vs the file's own `hex_of_bytes` comment at pin :5–10
  recording that pluc rejects `\NNN` decimal escapes.
- **Fix** (commit 3ab35cdc4): new shared `Uplc_pp.string_literal` emitting only
  the grammar-defined escapes (`\"`, `\\`, `\n`, `\r`, `\t`), verbatim
  printable/non-ASCII, and loud `Failure` naming the offending byte otherwise
  (the packet's reject-loudly alternative). All three textual emission sites
  migrated (`uplc_pp.pp_constant`, `span_final_complete.string_of_constant`,
  span printer) — verified in the diff; `.mli` documented.
- **Regression test** `reg_A9_string_literal_escapes.ml`: named escapes
  render; printable and non-ASCII verbatim; bell and ESC raise Failure. The
  essential fail-before (control chars rendered as OCaml escapes pre-fix) is
  solid. The claimed "2/3 tests fail pre-fix" additionally requires
  `String.escaped` to decimal-escape non-ASCII on this toolchain (true on older
  OCaml; OCaml ≥ 4.13 passes valid UTF-8 through) — toolchain-dependent and not
  verifiable here (no `ocaml` on PATH outside the nix env). Minor claim-precision
  note only.

### DEF-A-10 [LOW] — PARTIALLY VERIFIED → the REVISE driver
- **Citation at pin — real.** `optimize.ml` pin **726–739** spans BOTH the
  outer doc comment (725–732: "Profitable when (N-1)*(w-1) > 3 … need N > 4")
  AND the inner inline comment (737–738: `(* (count-1)*(w-1) > 3 — the
  Apply+Lambda+defn overhead is 2+w nodes … *)`) above the code at 739
  (`(count - 1) * (w - 1) > 2 + w`).
- **Fix** (commit 656482477, comment-only) corrects the **outer** doc comment
  and now correctly derives `> 2 + w`, `N ≥ 6` (w=2), `N ≥ 4` (w=3) — the
  arithmetic checks out against the code.
- **Residual:** the **inner** comment survives verbatim at the range-end
  commit `b637bd599:src/uplc/optimize.ml:743-744` —
  `(* (count-1)*(w-1) > 3 — … *)` directly above `(count - 1) * (w - 1) > 2 + w`
  at :745 — i.e. exactly the cited comment-contradicts-code defect persists in
  duplicate form inside the packet-cited line range. One line fixes it.
- No regression test — justified for a comment-only change (packet's own
  acceptance is comment/code agreement, which the residual violates).

## not_reproduced / withdrawn items

None. The WO reports all 10 DEFs fixed (the ask states "10 fixed"); no DEF was
returned NOT-REPRODUCED or withdrawn, so there is nothing to adjudicate on that
axis. My independent pin-checks found every citation real — consistent with
nothing being dropped.

## Gate-claim consistency (worker claims vs diff)

- All 8 new regression executables (A1, A2, A3, A5, A6, A7, A8, A9) are wired
  into `test/backend/dune` with plausible library sets (read at b637bd599).
- The golden regeneration commit `b637bd599` matches its message precisely:
  368 files changed = **160** under `examples/` + **40** under `test/contracts/`
  + **168** under `test/golden/` (claimed 160/40/168; counted with
  `git show --name-only | grep -cE`); **zero** `src/` files touched; the two
  contracts named as non-recompilable (`test_copy_suppressing`,
  `blockchain_types_test`) are absent from the file list (unchanged, as
  claimed); lane-internal pins (test/karda, test/pascard, test/adabasic,
  test/cardalog) untouched — consistent with the stated WO-H/I/J/K ownership.
  The claimed regeneration script `scripts/update_all_sourcemaps.sh` exists.
- Substance of the delta verified: `examples/aiken/hello_world.uplc` now RETAINS
  the previously-dropped unused destructuring binding
  (`CURRENT_SPENDING_UTXO_2604` + its head/tail chain appears in the `+` line,
  absent in the `−` line) — exactly the DEF-A-03 behavior change claimed; and
  the regen diff contains 24 `+…quotientInteger` / 24 `−…divideInteger` swaps —
  the DEF-A-01 delta claimed.
- Commit messages claim test/gate outcomes ("all pass post-fix", "CSE/optimizer
  tests green", the 93-contract --validate sweep). I could not execute any of
  them (read-only review; see below). None of the claims is contradicted by the
  tree; the fail-before/post-fix mechanisms were verified by reading the pin and
  fix code paths. The packet's WO-A gate also names
  `scripts/test_opt_differential.sh` — explicitly conditional on DEF-G-01
  (not in this range), and no commit falsely claims it was run.
  `scripts/test_example_sourcemaps.sh` is neither claimed nor evidenced; noted
  under Not checked.

## Findings

1. **[REVISE driver] DEF-A-10 residual contradiction:** at range end
   `b637bd599:src/uplc/optimize.ml:743-744` the inline comment still asserts
   `(count-1)*(w-1) > 3` while the code at `:745` implements
   `(count - 1) * (w - 1) > 2 + w`. The packet-cited range (pin 726–739)
   included this inner comment; the fix corrected only the outer doc comment.
   Exact correction: change the inline threshold restatement at :743 to
   `> 2 + w` (or delete the inline restatement, keeping the corrected doc
   comment above `share_forced_builtins`). Comment-only; no behavioral delta.
2. **[informational] DEF-A-07 acceptance deviation:** the packet's acceptance
   ("each application maps to its own statement") is not achieved — the fix
   removes the erroneous attribution instead (the packet's own sanctioned
   alternative "drop the heuristic"). The loss of COMPUTE-statement span
   attribution for multi-arg builtin applications is a real (small) sourcemap
   fidelity regression vs the acceptance line; honest and justified in the
   commit. No action required unless the controller wants statement-keyed
   attribution restored via a different anchor.
3. **[observation] DEF-A-02 `Var _ -> true`:** `is_valid_force_target` now
   accepts `Force` of any `Var`, not just forced-builtin heads (env-free walk
   cannot resolve binders). Documented in-code; lint-only impact. No action.
4. **[minor, claim precision] DEF-A-02 sweep denominator:** "was 1/94" vs 93
   non-corpus `.cabol` files in `examples/` at that commit (counted). The
   substantive claim is consistent with the fix; the denominator is
   unexplained. No action beyond noting.
5. **[minor, claim precision] DEF-A-09 pre-fix count:** "2/3 tests fail
   pre-fix" holds only if `String.escaped` decimal-escapes non-ASCII on the
   build toolchain (OCaml < 4.13 behavior; ≥ 4.13 passes valid UTF-8
   through, leaving 1/3). The essential fail-before (control-char test) is
   solid either way. No action.
6. **[informational] D-1(a) surface consequence:** `FUNCTION DIVIDE-INTEGER`
   (transform_expr.ml:1218-1219 → PDiv) now emits `quotientInteger`; there is
   no remaining surface route to floor-division (both `/` and the
   DIVIDE-INTEGER builtin truncate). This follows from the decided text and
   sits inside the recorded breaking-change veto window; flagged for the
   controller's awareness only.

## Not checked (and the exact commands one would run)

- **No builds or test executions were performed** (review constraints: no
  `dune build`, `dune runtest`, `make`). In particular, not run:
  `dune build -j 1 && dune runtest test/backend` (the 8 reg_A* executables),
  the full `dune runtest`, `scripts/test_example_sourcemaps.sh` (packet gate
  for the A-06/A-07 sourcemap items; neither claimed nor evidenced in the
  commits), and `scripts/test_opt_differential.sh` (correctly not claimed —
  gated on DEF-G-01, absent from this range).
- **Pre-fix fail counts** ("4/5", "2/3") and the **93-contract --validate
  sweep** were not re-executed. To re-verify: check out `2ac0eb051^` (pre-A-02)
  / `2436e9356^` (pre-A-01) and run the reg_A* executables against them; sweep
  with `for f in $(git ls-files 'examples/**/*.cabol' | grep -v
  corpus-idiomatic); do cabol compile --validate "$f"; done`.
- **pluc acceptance of the new textual string literals** (non-ASCII verbatim)
  was not verified against a real pluc binary (none invoked; read-only
  review). The fix matches the packet's prescription and the file's own
  documented pluc constraint.
- **Working-tree dirt** (modified `examples/*.uplc`, `test/golden/*`,
  corpus-idiomatic trees in `git status`) is post-WO uncommitted state beyond
  `b637bd599` and was ignored per packet §1.

## Adjudication summary

Every citation in WO-A was real at the pin; fixes A-01..A-09 implement the
packet text and the adopted decisions (D-1(a), D-2(a), D-3) faithfully, with
value-level or mechanism-sound regression tests wired into the build; the
golden regeneration is sanctioned, scoped exactly as claimed, and its
substance matches the code changes. The single correction required for ACCEPT
is the one-line DEF-A-10 inline-comment fix at `src/uplc/optimize.ml:743`.
