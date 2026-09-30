# WO-B (CPS transform) — defect-remediation r1 per-WO review

**VERDICT: ACCEPT** (13/13 DEFs fixed and verified against citations at the audit
pin; findings below record follow-up-scale gaps, none lane-invalidating)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max. Review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted;
  packet §2 rule 1 fallback. Date 2026-09-28.
- **Work order:** WO-B — CPS transform (substrate `src/cps/`), DEF-B-01..B-13.
- **Audit pin:** `4bb9e39c4e750112415365345b379ce2a02b9e9f` (packet §1).
- **Diff range:** `b637bd599..e1ba36ea5` — 11 commits, all WO-B-scoped
  (verified: `git log --oneline b637bd599..e1ba36ea5` lists only the 11 WO-B
  commits; `git log -- examples/` in the range is empty, so no out-of-scope
  corpus/midnight interleaving inside the reviewed range).
- **Method:** read-only. Every packet citation re-read at the pin via
  `git show 4bb9e39c…:<path>`; every fix read in the per-commit diffs; every
  regression test read in full at `e1ba36ea5` and its fail-before mechanism
  assessed by code reading. No builds/tests executed (review constraint);
  see "Not checked".

## Per-DEF verification

### DEF-B-01 [HIGH] PERFORM paragraph drops rest — verified-fix+test
- **Citation at pin:** confirmed. `transform_perform.ml` splice
  `Utils.replace_terminal_unit (sub body) (sub rest)` (pin line ~118, packet
  said 119-124 — ±1 drift, code as described); `transform_utils.ml` pin
  ~90-116: `has_terminal_unit` is `| _ -> false` for TApp and
  `replace_terminal_unit` returns the term unchanged (`| _ -> term`) when no
  terminal `TValue VUnit` exists; loop bodies terminate in the fix-combinator
  `TApp` (pin `transform_perform.ml` ~430-447).
- **Fix (a2accbf34):** when `has_terminal_unit body'` is false, keep
  `TLet (x, body', rest')` — the packet's explicitly sanctioned alternative
  ("or sequence `rest` after the spliced term"). The known limitation (body
  mutations do not scope over rest in this fallback) is documented at the
  splice site and matches the pre-existing `CpsPatterns.sequence` /
  `transform.ml` non-terminal-wrapper convention.
- **Test:** `test/reg_WOB_perform_rest.ml` — value-level (packet §4): compiles
  and evaluates via the in-tree host evaluator
  (`Cabol_backend.Eval_reference.evaluate_validator_with_data`,
  `src/backend/eval_reference.mli` — the BE-009 reference evaluator) at
  O0..O3; REJECT after `PERFORM P.` (P ends in PERFORM VARYING) must fire,
  direct + transitive paragraph chains. Fail-before mechanism genuine:
  pre-fix the rest (REJECT included) was deleted → contract accepted → the
  `not (accepted outcome)` assertion fails. Structural companion asserts the
  mutating rest's `VInt 2` survives substitution and no `__cabol_perform_`
  marker remains unresolved.
- **Acceptance met:** "X's effect must occur on-chain" — REJECT effect proven
  at all four levels; mutating-rest survival proven structurally.

### DEF-B-02 [HIGH] O3 shrink deletes halting/effectful code — verified-fix+test
- **Citation at pin:** confirmed. `optimize.ml` rule 2D
  `if uses = 0 && not (cps_contains_error t1') then t2'`; `cps_contains_error`
  (pin ~490-503) returns true only for `TError` — `THalt t` is traversed, not
  treated as observable, so a `TIf` with a `THalt` branch plus a mutating loop
  is droppable; mid-sequence statements wrapped as
  `TLet (fresh "ignore", s_term, rest)` (pin `transform.ml` ~3806-3811);
  residual-mode-without-sourcemap forces O3 (pin `backend/compile.ml`
  ~336-339: `at_least O3`).
- **Fix (155be20bc):** new `primop_may_fail` table (div/rem, list head/tail/
  nth incl. PListNth's head/tail walk lowering, Un*Data, verifies, BLS, …)
  and conservative `cps_may_fail` (TError, THalt, may-fail primops, TSelect
  destructuring, variable-headed applications = fix-combinator recursion),
  gating BOTH the 2D drop and the single-use inline sibling. Matches the
  packet's fix ("treat THalt, and any term that can fail/diverge … as
  non-droppable", mirroring `src/uplc/optimize.ml` totality analysis).
- **Test:** `test/reg_WOB_optimizer_parity.ml` — value-level at O0/O1/O2/O3,
  both arms of the packet's exact shape (`IF WS-I = 5 GO-BACK ELSE PERFORM
  VARYING … COMPUTE WS-Y = WS-Z / WS-ZERO`): false-case must abort (pre-fix
  O3 deleted the loop and accepted → assertion fails pre-fix), true-case
  (GO-BACK arm) must accept at all levels.

### DEF-B-03 [HIGH] REDEFINES wrong-end reads / group / write holes — verified-fix+test
- **Citations at pin:** all three confirmed. `generate_numeric_extraction`
  (pin `transform_expr.ml` ~118-147) shifts by `10^offset` from the right
  (right-anchored window); `build_redefines_map` (pin `redefines_utils.ml`
  ~112-128) admits only `info.redefines = Some _`; sole redefines consult is
  the read at pin `transform_expr.ml` ~184 (write path has none);
  `test/test_redefines.ml` at pin asserts only "parses and transforms" — the
  packet's "asserts nothing about the value" is accurate.
- **Fix (2e3f0ecd8):** (1) `generate_numeric_extraction base total_len offset
  length` computes `(n / 10^p) mod 10^length` with
  `p = total_len - offset - length` — left-anchored as demanded, total width
  from `pic_length` of the base PIC; (2) new `build_group_redefines_map`
  walks the nested AST and registers group subordinates with left-anchored
  offsets from their PICs; `build_full_redefines_map` composes both and
  `transform.ml` routes through it; (3) new `Transform_expr.redefines_splice_write`
  splices `high*10^q + value*10^p + low` into the base field, wired into
  MOVE/ADD/SUBTRACT and single-target COMPUTE (multi-target COMPUTE keeps the
  legacy chain — documented; the packet's fix explicitly allowed splicing or
  a clear rejection, splicing was implemented).
- **Test:** `test/reg_WOB_redefines.ml` — value-level: direct and group reads
  assert 2024/12/31 (pre-fix 1231/0/0 → REJECT → fail-before genuine); MOVE/
  ADD/SUBTRACT write-then-read asserts 20241205/20251231/20240031 through
  both field and base (pre-fix shadow rebind left DATE-FULL at 20241231 →
  fail-before genuine); O3 parity leg; structural registration check
  (YEAR → DATE-FULL, offset 0, length 4). Arithmetic checked by hand:
  all expected values correct.

### DEF-B-04 [HIGH, D-7] dynamic OCCURS subfield index — verified-fix+test
- **Citation at pin:** confirmed. `transform_expr.ml` ~450-453: comment
  "Dynamic index falls back to the head element for now", `walk_to_head 0`;
  flat-path fix-combinator walker at ~506-560.
- **D-7 decided text:** "Implement the dynamic walk (reuse the flat-array
  fix-combinator approach); compile-time located error only if the walk
  proves infeasible." The fix (41f7fb8e5) implements the walker (0-based
  counter, headList at zero, per-shape destructuring, UnListData'd group
  source, LINKAGE index-operand unwrap) — the decided path, no fallback to
  the error option. Non-1-based literal indices raise `UnsupportedPattern`
  on every read path.
- **Test:** `test/reg_WOB_occurs_index.ml` — value-level against a hand-built
  V3 ScriptContext datum: runtime IDX=3 over [10;20;30;40;50] reads 30 on
  flat and group paths (pre-fix head fallback read 10 → `IF … = 30 ACCEPT
  ELSE REJECT` rejects → fail-before genuine), plus a negative control
  (expected 99 rejects — proves the value is real), and index-0 located-
  error assertions on both paths.
- **Nuance (finding #2):** the raised errors are typed `Transform_error`s
  without source locations; see findings.

### DEF-B-05 [HIGH] OpQualifiedArray broken three ways — verified-fix+test (weaker qualified leg)
- **Citations at pin:** all three confirmed. `transform_expr.ml` ~598-611
  emits `TPrimApp (PListNth, [field_term; idx_term], k)` with
  `k = fresh_cont "array"` never bound; `cps_validator.ml` ~81-85 flags the
  free continuation; `codegen_textual.ml` ~340-344 expects `[index; list]`
  (swapped); `optimize.ml` ~237-258 guarded `idx >= 0` then recursed
  `generate_access (idx - 1)` — idx 0 never terminates (Stack_overflow).
- **Fix (41f7fb8e5):** OpQualifiedArray rewritten to the sibling flat-path
  shape — bound continuations (TLetCont via bind_primop / apply_tails),
  1-based literal and dynamic indexing, `PUnListData` unwrap for LINKAGE
  arrays, `UnsupportedPattern` for n < 1; O2 pass now expands only
  `idx >= 1` (optimize.ml hunk in same commit).
- **Test:** qualified read compiles and runs end-to-end (pre-fix: CPS
  validator failure → `Compile_failed` → assertion fails — fail-before
  genuine for the compile leg); O2 no-Stack_overflow regression drives
  `optimize_array_accesses` directly on an idx-0 `PListNth` term.
- **Residual adjudicated (finding #1):** the commit honestly reports that
  the IF-compare consumer unwrap for the qualified form still mismatches
  (`is_linkage_field_expr` has no `OpQualifiedArray` case — verified at
  `e1ba36ea5:src/cps/transform_expr.ml:1686-1704`), so the qualified-form
  test cannot assert the read value and accepts either outcome. Claim
  accurate; scope honest (the cited defect site is fixed; the consumer is a
  distinct pre-existing gap exposed by the newly-compiling form). But it is
  recorded only in a commit message — no new defect/tracking entry.

### DEF-B-06 [MEDIUM] CondIn swapped args, no Data lift — verified-fix+test
- **Citation at pin:** confirmed. `CondIn` (pin ~1884-1889) emits
  `PListContains [list; elem]` with no lift while codegen (~335-339) expects
  `[elem; list]` and the walker compares `EqualsData`; CondContains paths
  (~1878-1883) lift via `lift_operand_to_data`.
- **Fix (0e4002007):** CondIn lifts the item and reuses `cond_contains_walker`
  — exactly the packet's fix ("match the CondContains path: correct order +
  lift").
- **Test:** `reg_WOB_semantics.ml` — value-level both directions (0 IN
  WS-TAB accepts; 7 IN WS-TAB rejects). Fail-before genuine: swapped args +
  raw scalar vs EqualsData fault/mismatch → positive case rejected pre-fix.

### DEF-B-07 [MEDIUM] CALL RETURNING invisible to loop threading — verified-fix+test
- **Citation at pin:** confirmed — `collect_body_mutations` (pin ~196-257)
  has no `CallStmt`/`MoveCorresponding` case; falls to `_ -> acc`.
- **Fix (0e4002007):** `CallStmt { returning }` collects the RETURNING dest;
  `MoveCorresponding` collects the destination record — the packet's fix.
- **Test:** value-level, `sha256` CALL RETURNING inside `PERFORM UNTIL`,
  in-loop value compared against a post-loop recomputation, at O0 and O3.
  Fail-before genuine: unthreaded WS-D2 keeps the stale pre-loop binding →
  digests differ → REJECT pre-fix.

### DEF-B-08 [MEDIUM] INSPECT TALLYING raw vs Data — verified-fix+test
- **Citations at pin:** confirmed — `PEqualsData [cmp_var; mk_var item_var]`
  with no lift (pin ~1215-1217), WS-scalar-admitting guard (~1166-1170), the
  ALL path lifting via `PIData`/`PBData` (~1474-1478).
- **Fix (0e4002007):** the scalar is lifted exactly as the ALL path does
  (PBData for alphanumeric PICs, PIData otherwise); LINKAGE sub-fields and
  SELECT UTXO bindings (already Data) pass through — the packet's fix.
- **Test:** value-level INSPECT TALLYING counts 4 matches over a WS scalar
  (pre-fix: no match possible → WS-CNT = 0 or fault → REJECT → fail-before
  genuine), at O0 and O3.

### DEF-B-09 [LOW] binder-capture hygiene — verified-fix+test (one justified deviation)
- **Citations at pin:** confirmed — literal `"self"`/`"zero"` binders
  (transform_perform ~440, transform_expr flat walker ~516/538),
  `"unsrc_len"`/`"undelim_len"` (transform.ml ~2318-2319), `"lookup_self"`
  (transform_v3_helpers ~522), `vf_*`/`vt_*` (~2146-2184 region).
- **Fix (0e4002007 + d173a3d92):** all cited families fresh_var'd:
  VARYING/UNTIL/VARYING_MAP self binders, flat/group/map/qualified walkers'
  self+zero, cond_contains_walker, INSPECT TALLYING/REPLACING walkers,
  UNSTRING length binders, `lookup_self`, `vf_*`/`vt_*` projection chains.
  `fresh_var` appends a global counter (`transform_utils.ml:53-57`:
  `sprintf "%s_%d"`), so captures are eliminated.
- **Deviation adjudicated acceptable:** the `v3_*` preamble names are left
  literal. Justification verified real: `test/test_call_cps.ml` pins e.g.
  `v3_txinfo_field_2_data` / `v3_txinfo_field_2_list` as the preamble's
  observable surface (`e1ba36ea5:test/test_call_cps.ml:1969-1972`), and the
  names are long prefixed internals outside realistic collision range. The
  packet's Where list is explicitly "non-exhaustive"; the deviation is
  honest and recorded.
- **Tests:** value-level user variable literally named lowercase `self`
  surviving a loop (pre-fix: the fix binder captured it → fault → REJECT →
  fail-before genuine); structural walk asserting no literal
  `unsrc_len`/`undelim_len` binder survives an UNSTRING contract.

### DEF-B-10 [LOW] case-sensitivity drift — verified-fix + partial test
- **Citations at pin:** confirmed — `List.filter (fun v -> v <> counter_var)`
  (transform_perform ~383), map-loop analog, `lookup_var` via `List.assoc`
  (transform_context ~208-210).
- **Fix (0e4002007):** both accumulator filters and `lookup_var` compare
  case-insensitively (`uppercase_ascii` / `same_ident` convention) — the
  packet's fix.
- **Test:** unit-level `lookup_var` case-insensitivity (both spellings);
  honest comment explains why value-level WS spelling is not the exercising
  route (WS variables bind by declared spelling in the preamble, not
  ctx.vars). Gap (finding #3): the accumulator-filter half has no
  regression test — no test uses a case-mismatched PERFORM VARYING counter.

### DEF-B-11 [LOW] min_int constant-fold overflow — verified-fix+test
- **Citation at pin:** confirmed — `mul_no_overflow` (pin ~300-306):
  `min_int * -1` wraps to `min_int` and the `r / n2 = n1` check divides by
  -1 again (wraps identically) so it passes; PDiv fold same hole.
- **Fix (10758c1b4):** identity operands (0/1) still fold; any other
  min_int product defers (`else if n1 = min_int || n2 = min_int then None`);
  `min_int / -1` defers to the runtime bigint primop — the packet's fix
  ("special-case min_int").
- **Test:** unit-level against the exported `Optimize.mul_no_overflow` and
  `fold_constants` at the min_int edges plus safe-fold controls (−7/2 → −3,
  D-1a truncation). The packet's value-level requirement is scoped to the
  HIGH miscompiles; the test comment honestly justifies the unit route
  (the COMPUTE source route cannot deliver two literal VInt operands into
  the fold — literals bind as named temporaries in this CPS form). OCaml
  wrap behavior cited in the commit (`min_int * -1 = min_int`) is correct.

### DEF-B-12 [LOW] resolve_qualified_field never checks existence — verified-fix+test
- **Citation at pin:** confirmed — builds `full_path` unconditionally after
  finding the base record (pin ~116-140).
- **Fix (0e4002007):** new `path_exists` walks the subordinate chain;
  `resolve_qualified_field` returns None for a non-existent chain;
  `base_record_exists` exported; the OpQualified read raises
  `FieldNotFound` when the base record exists but the field does not.
- **Test:** `reg_WOB_hygiene.ml` asserts a located-shaped typed
  `Transform_error.FieldNotFound "NOPE OF SCRIPT-CONTEXT"` (pre-fix: no
  raise → the `assert_failure "must raise"` fires — fail-before genuine).
- **Nuance (finding #2):** the packet said "return a *located* 'unknown
  field'"; the error value carries the field name but no source location.

### DEF-B-13 [LOW] pic_length not end-anchored / case-sensitive — verified-fix+test
- **Citation at pin:** confirmed — single `Str.string_match` of
  `\([9X]\)(\([0-9]+\))` anchored only at 0: "9(8)X" → 8 (trailing X
  dropped), lowercase never matches → `max 1 0 = 1`.
- **Fix (c87724eb7):** uppercases first, scans the whole picture (category
  runs one position each, parenthesised repeat multiplies the preceding
  run, S/V/P occupy no storage) — the packet's fix.
- **Test:** full case table in `reg_WOB_hygiene.ml` including both pre-fix
  failure modes ("9(8)X" → 9, "x(4)" → 4) — fail-before genuine.

## not_reproduced / withdrawn adjudication

None. All 13 DEFs were fixed; the worker claims no NOT-REPRODUCED and no
withdrawals, and none are warranted (every citation reproduced at the pin).
Two forward-looking limitations were declared instead of hidden:

1. **B-01 fallback scoping limitation** (mutations inside the body's own
   statement list do not scope over rest). Honest, documented at the splice,
   and within the packet's own fix text, which offered "sequence rest after
   the spliced term" as an alternative to continuation threading. Sufficient.
2. **B-05 consumer-unwrap residual** — verified accurate in the tree (see
   DEF-B-05 above). Honest and out of the cited scope, but it lacks a
   tracking entry (finding #1).

## Gate-claim consistency (claims vs diff)

- "No golden deltas: no existing example folds a min_int operand" (B-11):
  consistent — zero commits touch `examples/` in the range
  (`git log b637bd599..e1ba36ea5 -- examples/` is empty).
- Karda/Cardalog pin updates (10a4079da) match their claims: audit_fc01
  golden name_count 32→33 and segment/metric deltas within all ceilings
  (read in the diff); Cardalog counts 111/110 → 113/112 with the DEF-B-06/
  B-08 attribution recorded in the test comment; the FC00 Flat identity
  162→192 bytes with a new sha is exactly the on-chain consequence of the
  B-02 fix (residual mode forces O3). The old 162-byte pin is honestly
  re-qualified as having recorded the miscompiled output; the pin's
  "independent Aiken encode" property is temporarily replaced by
  compiler-produced values with the re-establishment flagged as a controller
  follow-up (finding #8).
- reg_H4 matcher update (e1ba36ea5): justified — `fresh_var "self"` yields
  `self_N` (`transform_utils.ml:53-57`), the matcher's `self`-prefix match
  is correct, and the underlying H4 assertion (self-application carries the
  accumulator args) is preserved. "Semantics unchanged" is accurate.
- 65afba5aa drops a leftover `scratch_wob_debug` stanza from `test/dune`;
  no `scratch_wob_debug` module exists at the head — clean.
- All six `reg_WOB_*` tests exist at `e1ba36ea5` and are wired in
  `test/dune` (lines 96-130). The worker's per-commit "Verified value-level"
  and "Verified failing pre-fix" claims are consistent with the tests'
  fail-before mechanisms as read; the actual executions could not be
  re-run by this reviewer (see Not checked).

## Findings

1. **[follow-up, tracking] B-05 residual untracked.** The newly-compiling
   `OpQualifiedArray` form exposes a broken IF-compare consumer unwrap
   (`is_linkage_field_expr`, `src/cps/transform_expr.ml:1686-1704` at range
   head, no `OpQualifiedArray` case) — previously unreachable because the
   form never compiled. Recorded only in commit 41f7fb8e5's message
   ("left for the CondCompare owner"); no defect/tracking entry exists.
   Should be filed as a new defect item.
2. **[wording/acceptance gap] "located" diagnostics are not located.**
   Commit 41f7fb8e5 says the non-1-based index errors "raise a located
   Transform_error", and packet B-05 acceptance says "ARR(0) produces a
   located diagnostic"; B-12's fix text says "return a located 'unknown
   field'". The raised `UnsupportedPattern`/`FieldNotFound` errors carry no
   source location (`src/cps/transform_error.ml` — only the `Located`
   variant renders file:line; CLI prints `to_string` at `src/cabol.ml:237-239`;
   `transform_program_with_locations` adds no wrapping). Typed, named,
   never silent — but not located. Exact correction for a polish round:
   raise via `Error.raise_located` under `with_stmt_loc`/`current_stmt_loc`.
3. **[test gap] DEF-B-10 accumulator-filter half untested.** The
   case-insensitive `transform_perform.ml` accumulator filters (varying and
   map loops) have no regression test; only `lookup_var` is tested
   (unit-level). A value-level `PERFORM VARYING ws-i … UNTIL WS-I > 3` with
   mixed-case counter spellings would cover it.
4. **[test weakness] B-05 qualified-form leg asserts compile+termination
   only** (`Accepted | Rejected _ -> ()` in `test_b05_qualified_array_read`),
   not the read value — honestly justified by the residual in finding #1,
   but weaker than the packet's "reads through a qualified group"
   acceptance. Also the qualified path's own index-0 diagnostic
   (`literal_index n<1` raise) is implemented but untested (index-0 tests
   cover flat and group paths only).
5. **[cosmetic] Test-label drift** in `reg_WOB_semantics.ml`: suite labels
   read "B-06: 30 IN VALUES accepts" / "B-06: 99 IN VALUES rejects" but the
   source is `0 IN WS-TAB` / `7 IN WS-TAB`.
6. **[cosmetic] Comment typo** in `reg_WOB_redefines.ml`
   (`write_subtract_source`): comment says "→ 20241031" while the (correct)
   assertions expect MONTH 0 / DATE-FULL 20240031 for `SUBTRACT 12 FROM
   MONTH` (12−12=0).
7. **[cosmetic] Indentation glitch** in `src/cps/transform_validate.ml`
   (commit 0e4002007): the `let count_body =` binding landed at column 0
   inside its function.
8. **[controller follow-up] Karda FC00 identity independence surrendered.**
   `test/karda/public_compile_profile_suite.ml` now pins compiler-produced
   192-byte/sha-58c503e5… values in place of the independent Aiken encode,
   honestly flagged ("re-establishing an independent Aiken encode of the
   corrected program is a follow-up for the controller"). Controller must
   re-establish it.
9. **[adjudicated deviation, no action] B-09 v3_\* preamble names left
   literal** — justified by the pinned observable surface
   (`test/test_call_cps.ml:1969-1972`) and negligible collision range;
   deviation honest and recorded in d173a3d92.

None of these invalidate the fixes; #1, #2 and #8 deserve controller
disposition (tracking entries / small polish lane / Aiken re-encode).

## Not checked (could not run; exact commands for a future gate)

- `dune build -j 1` — full build of the tree at `e1ba36ea5` (review ran
  read-only; no builds permitted).
- `dune runtest` — in particular the six new suites:
  `dune runtest test` (or per-test:
  `dune build @runtest_reg_WOB_perform_rest @runtest_reg_WOB_optimizer_parity
  @runtest_reg_WOB_redefines @runtest_reg_WOB_occurs_index
  @runtest_reg_WOB_semantics @runtest_reg_WOB_hygiene` — stanza names per
  `test/dune:96-130`).
- Pre-fix failure demonstrations (worker asserts them; I verified the
  mechanisms by reading the pin code): checkout `4bb9e39c…`, copy the six
  `reg_WOB_*.ml` files in, run the same dune targets, expect failures.
- Packet WO-B gate tail — full compile of `examples/` contracts used by
  `scripts/test_pluc_integration.sh` at `e1ba36ea5` (no `examples/` deltas
  exist in the range, so no golden regeneration was required there).
- Karda/Cardalog lane gates over the re-pinned goldens:
  `make test-karda` / `make test-cardalog` (or the lanes' dune equivalents).

## Provenance of this review

All file:line references above were read in this session: pin citations via
`git show 4bb9e39c4e750112415365345b379ce2a02b9e9f:<path>`, fixes via
`git show <commit> -- <path>` over the eleven range commits, tests via
`git show e1ba36ea5:<test path>`. SHA256SUMS in this directory pins the
reviewed artifacts.
