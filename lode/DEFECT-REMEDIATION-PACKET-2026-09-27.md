# CABOL Defect Remediation Packet — 2026-09-27

**Status:** authored, awaiting dispatch. **Audience:** GLM-5.3-Flash implementation
workers (fresh context each), controller, Kimi K3 reviewers.

## 1. Provenance

- **Code under audit:** commit `4bb9e39c4e750112415365345b379ce2a02b9e9f` (HEAD of
  the main checkout at report time). All file:line citations are against this pin.
  The working tree carried unrelated WIP (migration ledger, corpus checkouts);
  ignore it.
- **Method:** 16 parallel read-only audit agents covered all of `src/` (~280 kLOC
  OCaml), `scripts/*.py` (53 files), and `scripts/*.sh`. Every finding below was
  evidence-checked by the auditing agent (snippet + trigger + consequence); the
  controller spot-re-verified the headline citations against the pin before
  writing this packet. No builds or tests were run during the audit.
- **Scope of this packet:** every actionable finding from the audit, deduplicated
  and partitioned into work orders (WO-A … WO-K). Findings rated LOW with no
  plausible trigger are collected in §10 "defer" rather than deleted, so the
  record stays complete.

## 2. Execution rules (binding on every worker)

These restate project law from `AGENTS.md` and apply to all WOs:

1. **Provider:** workers are GLM-5.3-Flash dispatched via the guarded glm-lane
   launcher; reviews are Kimi K3 (`moonshot-kimi/k3`, xhigh), fresh context per
   review, reviewer never the author, verdicts ACCEPT | REVISE | REJECT with
   evidence, reviewer identity recorded per dossier.
2. **ACL / worktrees:** FE packages (`src/{pascard,adabasic,karda,cardalog}/`,
   matching `test/` and `examples/`) are implemented **only** in per-task
   worktrees (`cabol-<lane>-<task>`, branch `family/<lane>-<task>`), one worker
   per worktree. Substrate (`src/kernel`, `src/backend`, `src/cps`, `src/uplc`,
   `src/common`, `src/parser`, `src/preprocessor`, `src/validation`,
   `src/midnight`, CLI/LSP top-level, `scripts/`) is controller-owned; the
   controller may assign substrate WOs to workers in the main checkout under
   controller scheduling, or keep them controller-implemented.
3. **Build/test discipline:** serialize heavyweight builds; use `dune build -j 1`
   and sequential OUnit runners. Never weaken semantic, timeout, or cleanup
   assertions for scheduling. Lane gates: `make test-<lane>` where a lane exists;
   otherwise `dune build` + `dune runtest` on the touched packages.
4. **Commits:** no `Co-authored-by:` or any attribution trailers. Commit early
   and often, one fix (or one coherent cluster) per commit, message naming the
   DEF id.
5. **Breaking changes:** the project is pre-public; breaking changes are allowed
   but require user review and must be recorded in the commit message and noted
   back to the controller. §3 lists the findings whose fix is a semantic
   decision — do not implement those before the decision lands.
6. **Honesty:** if a finding does not reproduce (line drift, already fixed,
   misdiagnosed), do not force a patch. Mark it NOT-REPRODUCED with evidence in
   the WO report instead.
7. **No new markdown files** beyond what the WO requires; report back through the
   lane report, not new docs.

## 3. Decision points — controller/user sign-off required BEFORE implementation

| # | Finding | Decision needed | Options |
|---|---------|-----------------|---------|
| D-1 | DEF-A-01 (PDiv) | Pick one division semantics for `PDiv` | (a) COBOL-faithful truncation: map `PDiv -> QuotientInteger`, change UPLC fold to truncating quotient. (b) Plutus-native floor: keep codegen, fix CPS fold to floor. **Recommendation: (a)** — matches COBOL `DIVIDE` and the existing CPS fold. |
| D-2 | DEF-A-03 (dead-binding drop) | How strict should O1 be about observable failure? | (a) gate drop on `is_total arg'` (recommended, minimal). (b) additionally treat `builtin_may_fail` args as non-droppable. |
| D-3 | DEF-A-08 (MissingDelayInRecursion) | Demote SevError→Warning, or narrow the pattern | Recommendation: demote to Warning. |
| D-4 | DEF-F-06 (`--parallel`) | Remove the flag or implement parallelism | Recommendation: remove the flag now (one-line), file a ROADMAP entry. |
| D-5 | DEF-E-13 (plan/emit readiness) | Should plan claim support only what emit lowers? | Recommendation: yes — align plan with emit; the strings are unconditional on the emit side, so plan is the side that moves. |
| D-6 | DEF-H-01 (PasCard teaching datum) | Fix index resolution vs restrict the shortcut shape | Recommendation: resolve indices from the declared record (reuse `record_datum_index`); refuse with a located diagnostic when no unique record matches. |
| D-7 | DEF-B-04 (dynamic OCCURS index) | Implement proper dynamic walk vs hard error | The flat-array path already has a fix-combinator walker; recommendation: implement, else emit a compile-time error instead of the silent head fallback. |

## 4. Verification standards for every fix

- Each DEF ships with: the code fix **and** a regression test that fails before
  and passes after. For miscompiles, the test must be **value-level** (compile a
  source snippet, run the produced UPLC through the existing pluc/test harness or
  the host evaluator, assert the result), not another structural smoke test —
  the audit repeatedly found structural tests passing over value-level bugs.
- Full gate before handoff: `dune build -j 1` clean, `dune runtest` (or
  `make test-<lane>`) green, plus the targeted scripts named per-WO where
  applicable.
- Where a fix changes generated UPLC for existing examples, regenerate golden
  files with the project's own update script and call the delta out in the
  commit message.

---

## WO-A — UPLC codegen/optimizer/validators (substrate: `src/uplc/`)

Gate: `dune build -j 1` + `dune runtest` for `src/uplc`, plus
`scripts/test_opt_differential.sh` (after DEF-G-01 makes it trustworthy) and
`scripts/test_example_sourcemaps.sh` for the sourcemap items.

### DEF-A-01 [CRITICAL] PDiv: codegen floors, CPS fold truncates — O-level-dependent miscompile
- **Where:** `src/uplc/codegen_textual.ml:115` (`| PDiv -> DivideInteger`);
  `src/uplc/optimize.ml:466` (folds with `Z.fdiv` — floor); counterpart
  `src/cps/optimize.ml:329-333` (folds with OCaml `/` — truncation, with a
  comment asserting OCaml and UPLC share rounding — factually wrong);
  `src/cps/transform_expr.ml:1401` (`Ast.Divide → PDiv`).
- **Defect:** Plutus `divideInteger` is floor; `quotientInteger` is truncation.
  `COMPUTE R = A / B` with `A=-7, B=2` folds to **-3** at compile time but
  evaluates to **-4** on-chain when not folded. Program semantics depends on
  operand staticness / -O level.
- **Fix:** implement decision D-1 (recommended: `PDiv -> QuotientInteger`, and
  change the UPLC fold for `PDiv` from `Z.fdiv` to truncating quotient;
  `PQuotient`/`PRemainder` already map to `QuotientInteger`/`RemainderInteger` —
  check for now-redundant overlap and keep both if the AST distinguishes them).
- **Acceptance:** value-level test: compile a contract computing `-7 / 2` (a)
  with both operands constant, (b) with divisor from the redeemer; assert both
  produce the same on-chain result and the result matches COBOL truncation (-3).
  Add negative-operand cases to both constant folders' tests.

### DEF-A-02 [HIGH] `--validate` false-rejects almost every compiled program
- **Where:** `src/uplc/validator.ml:171-185` (`is_valid_force_target` only
  accepts unforced builtin heads); `src/uplc/validator.ml:108`
  (`ChooseData -> 6` — real emission is data + 6 branches = 7 term args, see
  `codegen_textual.ml:357-369`); `src/uplc/validator.ml:247-252`
  (`count_builtin_args` has no `Force` case, so arity checks never fire for
  forced builtins).
- **Evidence:** generated code always emits `Force (Builtin IfThenElse)`
  (`codegen_textual.ml:407`); the sibling `structural_validator.ml:240` was
  fixed for this in M16 and documents exactly why the old pattern can't match.
- **Trigger:** any program with a conditional or double-forced builtin compiled
  with `--validate` → `Invalid [InvalidForceTarget …]`.
- **Fix:** mirror the M16 treatment: accept `Force (Builtin _)` targets and look
  through `Force` when matching builtin application spines; give
  `count_builtin_args` a `Force` case; fix the ChooseData arity to 7.
- **Acceptance:** `cabol compile --validate` succeeds on every contract in
  `examples/` that compiles without the flag; a hand-crafted wrong-arity term is
  still rejected.

### DEF-A-03 [MEDIUM] Dead-binding elimination can turn rejection into acceptance
- **Where:** `src/uplc/optimize.ml:380-390` — drop condition is
  `not (contains_error arg')`, which only sees literal `Error` nodes; an arg
  like `unConstrData redeemer` / `headList []` / `divideInteger x 0` has no
  `Error` node yet fails at runtime. The module already has
  `is_total`/`builtin_may_fail` (`optimize.ml:202-213`) used by `beta_reduce`.
- **Trigger:** unused destructuring of attacker-controlled Data; unoptimized
  script rejects malformed input, O1+ accepts.
- **Fix:** per D-2, gate the drop on `is_total arg'` (recommended also covering
  `builtin_may_fail`).
- **Acceptance:** a contract that destructures but never uses a redeemer field
  rejects malformed Data identically at O0 and O1+.

### DEF-A-04 [MEDIUM, latent] Duplicated `builtin_may_fail` lists
- **Where:** `src/uplc/optimize.ml:202-213` and `src/uplc/cse.ml:108-119`
  (byte-identical today, linked only by a comment).
- **Fix:** `optimize.mli:21` already exports it; make `Cse` reuse
  `Optimize.builtin_may_fail` and delete its copy.
- **Acceptance:** single source compiles; CSE tests green.

### DEF-A-05 [LOW] `List.hd position_chain` trusts a "length 1" invariant
- **Where:** `src/uplc/codegen_textual.ml:461`.
- **Fix:** `match position_chain with [pos] -> … | _ -> failwith "…"` so a
  multi-level chain fails loudly instead of silently extracting the wrong field.

### DEF-A-06 [LOW] Sourcemap v3 writer: unstable sort + unspecified `List.map` order
- **Where:** `src/uplc/source_map_v3_writer.ml:36-42` (`List.sort` on
  (line,column) only; equal keys reorder) and `:93-147` (mutable `delta_state`
  threaded through nested `List.map`).
- **Fix:** `List.stable_sort` with a deterministic tiebreaker; replace the
  state-threading maps with an explicit left fold.

### DEF-A-07 [LOW] Multi-arg builtin spans all borrow the first `_compute_expr_*` loc
- **Where:** `src/uplc/span_final_complete.ml:344-352` — every `Apply` of a
  ≥2-arg builtin is attributed to the first `_compute_expr_` key in the map.
- **Fix:** key the lookup by the actual expression or drop the heuristic.
- **Acceptance:** sourcemap for a contract with two COMPUTE statements maps each
  application to its own statement (`scripts/test_example_sourcemaps.sh`).

### DEF-A-08 [LOW] `MissingDelayInRecursion` over-broad (SevError on legal UPLC)
- **Where:** `src/uplc/structural_validator.ml:177` + classification at `:283`.
- **Fix:** per D-3, demote to Warning or restrict to the exact combinator shape.

### DEF-A-09 [LOW] `String.escaped` for UPLC string literals
- **Where:** `src/uplc/uplc_pp.ml:56` (vs the same file's hex_of_bytes comment at
  `:6-10` recording that pluc rejects `\NNN`).
- **Fix:** emit only escapes the textual-UPLC grammar defines, or reject
  non-printable characters at the frontend with a located error.

### DEF-A-10 [LOW] `share_forced_builtins` comment contradicts its code
- **Where:** `src/uplc/optimize.ml:726-739` — comment says profitable at N>4
  (w=2), code implements `(count-1)*(w-1) > 2 + w` (N≥6).
- **Fix:** align the comment's arithmetic with the code (code is the intended
  conservative bound).

---

## WO-B — CPS transform (substrate: `src/cps/`)

Gate: `dune build -j 1` + `dune runtest` for `src/cps`, then the full compile of
`examples/` contracts used by `scripts/test_pluc_integration.sh`. These are the
highest-value miscompile fixes in the packet.

### DEF-B-01 [HIGH] `PERFORM paragraph` silently deletes following statements
- **Where:** `src/cps/transform_perform.ml:119-124` splices via
  `Utils.replace_terminal_unit (sub body) (sub rest)`;
  `src/cps/transform_utils.ml:103-116` returns the term unchanged when no
  terminal `TValue VUnit` exists — so `rest` (statements after the PERFORM) is
  discarded. Loop terms never have a terminal VUnit
  (`transform_perform.ml:437-447`; `has_terminal_unit` false for TApp,
  `transform_utils.ml:97`).
- **Trigger:** `PERFORM P.` followed by more statements, where P's last statement
  is `PERFORM VARYING`/`UNTIL` (or transitively ends in such a paragraph).
- **Fix:** when the substituted body has no terminal unit, thread `rest` as the
  loop's exit continuation (or sequence `rest` after the spliced term) instead
  of dropping it; add a validator or structural assertion that no reachable
  statement list is silently discarded.
- **Acceptance:** value-level: `PERFORM P. DISPLAY/SET X.` with P ending in
  `PERFORM VARYING` — X's effect must occur on-chain. Compile-all examples
  unchanged except where the bug was live (call out any golden delta).

### DEF-B-02 [HIGH] O3 `shrink_term` deletes halting/effectful code
- **Where:** `src/cps/optimize.ml:690-708` (rule 2D): drops `TLet (x, t1, t2)`
  when `uses = 0 && not (cps_contains_error t1)`, but `cps_contains_error`
  (`:491-502`) doesn't see `THalt` inside compound terms. Mid-sequence
  statements are wrapped as `TLet (fresh "ignore", s_term, rest)`
  (`src/cps/transform.ml:3806-3811`), so a `TIf` with a `THalt` branch and a
  mutating loop is deleted wholesale. O3 is user-selectable and **forced** for
  residual-mode-without-sourcemap (`src/backend/compile.ml:336-339`).
- **Fix:** make the drop predicate treat `THalt`, and any term that can
  fail/diverge (mirroring the totality analysis in `src/uplc/optimize.ml`), as
  non-droppable.
- **Acceptance:** value-level: `IF c THEN GO-BACK ELSE PERFORM VARYING … END-IF.
  <rest>` compiles at O3 to a script whose accept/reject behavior matches O0.

### DEF-B-03 [HIGH] Numeric REDEFINES reads the wrong end; group/nested/write holes
- **Where:** `src/cps/transform_expr.ml:118-147` (`generate_numeric_extraction`
  computes `(n / 10^offset) mod 10^length`, offset from the **right**; COBOL
  overlays from the **left**); `src/cps/redefines_utils.ml:112-128`
  (`build_redefines_map` keeps only entries with `redefines <> None` — group
  subordinates never enter the map and read as 0-initialized WS vars); the
  write path never consults `ctx.redefines` (only read is
  `transform_expr.ml:184`), so `MOVE 5 TO YEAR` rebinds a shadow.
- **Fixture:** `test/test_redefines.ml:16-21` uses `PIC 9(8) VALUE 20241231` +
  `YEAR REDEFINES … 9(4)` (correct answer 2024; current code yields 1231) but
  asserts nothing about the value.
- **Fix:** compute left-anchored extraction
  (`(n / 10^(total_len - offset - len)) mod 10^len`); register group-redefines
  subordinates with their offsets; route writes through the base field's
  digit-splicing (or reject writes to REDEFINES fields with a clear error until
  implemented).
- **Acceptance:** value-level golden: `YEAR` reads 2024; group subordinate and
  nested REDEFINES reads return the correct digits; write-then-read reflects
  the write. `lode/STATE.md`'s REDEFINES=DONE claim must be re-qualified until
  these pass.

### DEF-B-04 [HIGH] Dynamic OCCURS subfield index silently returns element 1
- **Where:** `src/cps/transform_expr.ml:450-453` — comment admits the stub
  ("Dynamic index falls back to the head element for now"); the flat-array path
  at `:506-560` already implements a proper fix-combinator dynamic walker.
- **Fix:** per D-7: implement the dynamic walk for the OCCURS-group path (reuse
  the flat-array approach), or emit a compile-time error for non-literal
  indices. Silence is not acceptable either way.
- **Acceptance:** `FIELD(I)` with runtime `I=2` reads element 2 on-chain; or a
  located compile error naming the unsupported dynamic index.

### DEF-B-05 [HIGH] `FIELD OF GROUP (I)` (OpQualifiedArray) broken three ways
- **Where:** `src/cps/transform_expr.ml:598-611`: (a) emits
  `TPrimApp (PListNth, …, k)` with `k = fresh_cont "array"` never bound → the
  always-on CPS validator (`src/cps/cps_validator.ml:81-85`) fails compilation;
  (b) arg order `[list; index]` vs codegen's `[index; list]`
  (`src/uplc/codegen_textual.ml:340-344`); (c) literal index 0 makes the O2
  optimizer recurse forever (`src/cps/optimize.ml:240-258`, guard `idx >= 0`
  then `generate_access (idx-1)`) → `Stack_overflow`.
- **Fix:** bind the continuation via `bind_primop` like sibling sites; fix arg
  order; make index-0 handling consistent (the write path already raises a
  proper "not 1-based" error — reads should too).
- **Acceptance:** compile + run `ARR(1)`/`ARR(I)` reads through a qualified
  group; `ARR(0)` produces a located diagnostic, never a stack overflow.

### DEF-B-06 [MEDIUM] `expr IN array` (CondIn): swapped args, no Data lift
- **Where:** `src/cps/transform_expr.ml:1884-1889` emits `[list; elem]`; codegen
  expects `[elem; list]` (`src/uplc/codegen_textual.ml:335-339`); the sibling
  CondContains path got the `lift_operand_to_data` fix (:1878-1883) but CondIn
  didn't, and `generate_list_contains` compares with `EqualsData`
  (`src/uplc/list_helpers.ml:48`). Grammar reachable (`parser.mly:2080-2081`),
  zero test coverage.
- **Fix:** match the CondContains path: correct order + lift.
- **Acceptance:** value-level `IF X IN ARR …` true/false cases on-chain.

### DEF-B-07 [MEDIUM] `CALL … RETURNING x` invisible to loop-scope threading
- **Where:** `src/cps/transform_perform.ml:196-257` (`collect_body_mutations`
  has no `CallStmt` case — falls to `_ -> acc` at :255 — and misses
  `MoveCorresponding` destinations). Post-loop reads resolve to the stale
  pre-loop binding; UNTIL conditions referencing the return var misbehave.
- **Fix:** add `CallStmt` returning-destinations and `MoveCorresponding`
  destinations to the mutation collection (same pattern as the fixed #157).
- **Acceptance:** loop body `CALL … RETURNING C`, read C after the loop and in
  the UNTIL condition — both see the loop's last value.

### DEF-B-08 [MEDIUM] `INSPECT target TALLYING c FOR ws-scalar` compares raw vs Data
- **Where:** `src/cps/transform_validate.ml:1215-1217` emits
  `PEqualsData [cmp_var; mk_var item_var]` with no `PIData`/`PBData` lift for a
  plain WS scalar (admitted by the guard at :1166-1170); the ALL path does it
  right (:1474-1478).
- **Fix:** lift as the ALL path does.
- **Acceptance:** value-level INSPECT TALLYING over a WS scalar against a
  1-char match.

### DEF-B-09 [LOW] Systemic binder-capture hygiene
- **Where (non-exhaustive):** literal binders in scope over user code — `"self"`
  (`transform_perform.ml:440,506,530`; `transform_validate.ml:1464`;
  `transform_expr.ml:518`), `"zero"` (`transform_expr.ml:538`),
  `"unsrc_len"`/`"undelim_len"` (`transform.ml:2318-2319`), `"lookup_self"`
  (`transform_v3_helpers.ml:522,537-548`), `"vf_*"`/`"vt_*"`
  (`transform_v3_helpers.ml:2146-2184`), `v3_*` preamble names
  (`transform.ml:4793-4822`). The lexer accepts lowercase/underscore names
  (`lexer.mll:105-107`) and preserves case, so an exact-case user variable is
  capturable.
- **Fix:** route these through `fresh_var` like the rest of the module.

### DEF-B-10 [LOW] Case-sensitivity drift in variable lookup
- **Where:** `src/cps/transform_perform.ml:383` (`List.filter (fun v -> v <>
  counter_var)` — a case-mismatched counter becomes an accumulator); map-loop
  analog ~`:576`; `lookup_var` is case-sensitive
  (`transform_context.ml:208-210`).
- **Fix:** compare case-insensitively (as `transform_expr.ml:157` and
  `transform_v3_helpers.ml:321-322` already do) or normalize at lookup.

### DEF-B-11 [LOW] Constant-fold overflow edge: `min_int * -1`
- **Where:** `src/cps/optimize.ml:302-306` (`mul_no_overflow`: `min_int * (-1)`
  wraps and the `r / n2 = n1` check passes); same for `PDiv min_int -1`.
- **Fix:** special-case `min_int` before the multiply/divide checks.

### DEF-B-12 [LOW] `resolve_qualified_field` never checks the field exists
- **Where:** `src/cps/field_resolver.ml:116-140` — builds a path unconditionally;
  failure surfaces later as a confusing error.
- **Fix:** check existence up front and return a located "unknown field".

### DEF-B-13 [LOW] `pic_length` regex not end-anchored / case-sensitive
- **Where:** `src/cps/redefines_utils.ml:23-27` — `"9(8)X"` matches as length 8;
  lowercase `pic 9(4)` never matches → `max 1 0 = 1`.
- **Fix:** anchor the regex, uppercase first, and handle trailing category chars.

---

## WO-C — Parser / common / preprocessor / validation (substrate)

Gate: `dune build -j 1` + `dune runtest` for the touched packages; the error
message fixes need fixture tests asserting the rendered caret block.

### DEF-C-01 [HIGH] Error printer crashes on column-0 diagnostics
- **Where:** `src/parser/error_report.ml:53` (`spaces (err.column - 1)` →
  `String.make (-1)`), same pattern at `:60`, `:68`, and
  `src/parser/syntax_helper.ml:167`. `main` (`src/cabol.ml:780-789`) doesn't
  catch `Invalid_argument` → raw fatal crash.
- **Trigger:** unindented contract missing COMPILER-TARGET — `CONFIGURATION` at
  column 0 raises at `$startpos` (`parser.mly:225`).
- **Fix:** `max 0 (err.column - 1)` in all four places.
- **Acceptance:** the trigger contract prints the curated diagnostic with the
  caret at column 1, exit code per the normal error path.

### DEF-C-02 [HIGH] CIP-57 blueprint: `PIC X(29)` emitted as `"integer"`
- **Where:** `src/common/cip57.ml:160-168` — `pic_is_digit` (contains '9')
  checked before `pic_is_alpha` (contains 'X'), so the repeat-count digit in
  `X(29)` wins. Sibling `Type_checker.classify_pic` (`type_checker.ml:48-55`)
  checks X/A first and is correct.
- **Fix:** check alpha first (or parse the PIC category properly — share one
  classifier between the two modules if practical).
- **Acceptance:** blueprint for a `PIC X(29)` datum field has
  `{"dataType":"bytes"}`; `PIC 9(29)` stays `"integer"`.

### DEF-C-03 [MEDIUM] Div-by-zero lint doesn't recurse into the `Divide` branch
- **Where:** `src/validation/validator.ml:154-165` — after the literal-zero
  check, neither operand is recursed into (`COMPUTE X = (1 / 0) / Y` passes).
- **Fix:** recurse into both operands in the `Divide` branch.

### DEF-C-04 [MEDIUM] Validation walkers disagree; SEARCH bodies and size-error handlers skipped
- **Where:** `src/validation/validator.ml:225-250` (`iter_statement` skips
  `SearchStmt` → TARGET013 escape), `:296-326` (`statement_has_midnight_only`
  skips `SearchStmt` and `on_size_error` handler lists → TARGET004 escape).
- **Fix:** cover `SearchStmt` when/at_end bodies and
  `on_size_error`/`not_on_size_error` statement lists in all walkers.

### DEF-C-05 [MEDIUM] Type checker skips FOR EACH / EVALUATE MATCHING / SEARCH bodies
- **Where:** `src/validation/type_checker.ml:197-259` — no recursion into
  `PerformStmt (PerformVaryingMap …)`, `EvaluateMatchingStmt` arms, `SearchStmt`
  clauses. Compile-fatal on `require_type_safe` routes (`src/cabol.ml:10-11,335`).
- **Fix:** add the three recursion cases.

### DEF-C-06 [MEDIUM] `InvalidReplacingClause` escapes every handler → fatal crash
- **Where:** raised at `src/preprocessor/preprocessor.ml:132,158`;
  `src/parser/parse.ml:281-285` converts only `CopyFileNotFound`/`CircularCopy`;
  `main` catches only `Failure`; LSP `parse_symbols`
  (`src/lsp/lsp_workspace.ml:77`) also only catches `Failure`.
- **Fix:** convert `InvalidReplacingClause` in `parse.ml` alongside the other
  two, with a located `CABOL-COPY-*` diagnostic (also fixes DEF-C-08's contract
  drift: return `Error`, don't raise, per `parse.mli:33-37`).

### DEF-C-07 [LOW] Lexer PIC period push-back forgets `pos_cnum`
- **Where:** `src/parser/lexer.mll:446-451` — `lex_curr_pos` rewound, `pos_cnum`
  not; subsequent same-line tokens report +1 column. The correct dual-rewind
  pattern is at `:189-193`.
- **Fix:** also decrement `lexbuf.lex_curr_p.pos_cnum`.

### DEF-C-08 [LOW] `parse_file` raises `Failure` instead of returning `Error`
- **Where:** `src/parser/parse.ml:281-285` vs `src/parser/parse.mli:33-37`.
  Folded into DEF-C-06's fix.

### DEF-C-09 [LOW] COPY regex can't express dotted copybook names
- **Where:** `src/preprocessor/preprocessor.ml:20-21` — `COPY foo.cpy.` parses
  as file `foo` + stray `cpy.` left in the text (which can parse as a paragraph
  label in PROCEDURE DIVISION).
- **Fix:** allow one dot in the name group, or detect the extension and reject
  with a clear error.

### DEF-C-10 [LOW] `*` comment rule measures the column after the `*`
- **Where:** `src/parser/lexer.mll:121-126` — uses `lex_curr_p`; a `*` at column
  19 lexes as MULTIPLY. The adjacent level-number rule documents the trap and
  uses `lex_start_p`.
- **Fix:** use `lex_start_p`.

### DEF-C-11 [LOW] `expand_data_entry` doesn't recurse into subordinates
- **Where:** `src/common/type_expansion.ml:40-53` — nested `05 X USAGE PKH …`
  entries keep blockchain usage unexpanded, so e.g. the PIC-width/VALUE check
  (`src/cps/transform.ml:4111`) silently skips them.
- **Fix:** map recursively over `desc.subordinates`.

### DEF-C-12 [LOW] PIC sanity regex rejects PICs the lexer accepts
- **Where:** `src/validation/validator.ml:83` — char class lacks
  `A Z P + - , . $ B C D R * /` and lowercase.
- **Fix:** align with the lexer's `pic_string` (`lexer.mll:112`) or share one
  validator.

### DEF-C-13 [LOW] Preprocessor processed-text cache key omits `copy_dirs`/mtimes
- **Where:** `src/preprocessor/preprocessor_cache.ml:53-54` — key is
  `(content, seen)`; expansions produced with different `--copy-dir`s or before
  a copybook edit can be returned.
- **Fix:** include `copy_dirs` (and copybook mtimes, like `read_file_cached`)
  in the key, or drop the processed-text cache.

---

## WO-D — Backend (substrate: `src/backend/`)

The backend audit found no miscompiles; these are hygiene/latent items.

### DEF-D-01 [LOW, latent] `dispatch_redeemer_int` skips `reserve_term_names`
- **Where:** `src/backend/residual_sc_fragment.ml:3279-3336` — only `context_var`
  reserved (:3320); the normal builder reserves every name in the downstream
  term (:410).
- **Fix:** reserve both branch bodies' names before the `fresh_dispatch` calls.

### DEF-D-02 [LOW, latent] Ad-hoc generated names bypass reservation
- **Where:** `src/backend/residual_sc_fragment.ml:1851-1863` (`project_mint`,
  `"%s_m%d"`) and `:2215-2226` (`tails_to`, `"%s_s%d"`).
- **Fix:** route derived names through the builder's used/reserved tables, or
  document the invariant at the helpers.

### DEF-D-03 [LOW] Documentation corrections (audit-trusted spots)
- `src/backend/eval_reference.ml:136-139` — rewrite the chooseData comment:
  Plutus `chooseData` is scrutinee + 5 branches; the 7-arg shape is the in-tree
  emission convention. Also reconcile `src/cps/cps_ast.ml:55` (says 6) vs
  `src/uplc/uplc_ast.ml:132` (says 5 — correct).
- `src/backend/residual_sc_fragment.ml:4539` and `src/backend/residual_sc_pred.ml:118`
  — inverted Bool-Data comments (code is correct: False=Constr 0, True=Constr 1).
- `src/backend/residual_sc_fragment.mli:238-246` — move the detached
  `dispatch_redeemer_int` doc to the val at :546.
- `src/backend/residual_line_dsl.mli:113` — remove stale `Leg_authority`
  reference.

### DEF-D-04 [LOW] `tails_to` diverges for `count <= 0`
- **Where:** `src/backend/residual_sc_fragment.ml:2226` (unreachable today —
  sole call passes 7).
- **Fix:** `if count < 1 then invalid_arg "tails_to"`.

---

## WO-E — Midnight (`src/midnight/`, substrate)

**STATUS 2026-09-28:** DEF-E-01…E-30 implemented by mus (commits
`caaaa1ad5..57449e0d3`, 23 commits) and verified: full suite 611 tests OK
(isolated `_build_midnight`), both compile modes green, replay consistent.
Controller review of the E-30 diff: ACCEPTED (minimal, gated emission + stale
removal; E-29 rework `1422ac6e4` noted).

**STATUS 2026-09-29 (R12):** DEF-E-31 CLOSED — the pinned `zkir` 2.1.0 binary
was rebuilt from source at rev `b3551952…` (sha256
`ad0ab522f9f513614f21544043e55f3c17d3a8c9c6de667ffad102e64b0f702a`) and
`make midnight-official-audit` re-run at HEAD against a wiped out dir:
serializer + proof-tool PASS, artifacts byte-identical to 2026-08-26
(dossier `lode/critical-review/zkir-real-tool-audit-2026-09-29/EVIDENCE.md`,
commits `db218f8d0` + `3f2df1f56`). The proof-runner leg then executed for
real via the R12 Item 4 Route A adapter (`d2bd26f86`; dossier
`zkir-proof-runner-adapter-2026-09-29`), so the audit directory now holds
fresh verified artifacts including `commit.proof.json` /
`commit.verification.json`. WO-E is fully closed.

Gate: `dune build -j 1` + midnight package tests; targeted repros listed per
finding. Large WO — schedule as its own task.

### DEF-E-01 [HIGH] Exponential expression blow-up in INSPECT/STRING lowering
- **Where:** `src/midnight/midnight_ir.ml:10412-10432`
  (`runtime_inspect_count_expression`); twins `dynamic_loop_inspect_count_expression`
  :5898-5918, `runtime_inspect_replacement_expression` :10484-10582,
  `dynamic_loop_inspect_replacement_expression` :5938-6028. Both ternary
  branches embed the recursive result, so emitted source doubles per byte
  position (~2^width). Related combinatorial (non-exponential but unbounded):
  `runtime_string_width_combinations` :11018,
  `dynamic_loop_runtime_string_combinations_up_to` :4661.
- **Trigger:** `INSPECT … TALLYING`/`REPLACING` over a non-static `PIC X(32)`
  target with a 1-byte needle → compiler hangs/OOMs, no diagnostic.
- **Fix:** share subexpressions via temp bindings (emit one `let c<i> = …` per
  position instead of inlining the recursion twice), or cap the width and fall
  back with a diagnostic (pattern already used at :10405-10410).
- **Acceptance:** the trigger contract compiles in bounded time/memory; emitted
  source size grows linearly with target width.

### DEF-E-02 [HIGH] STRING/UNSTRING with undeclared target silently compiles to nothing
- **Where:** `src/midnight/midnight_ir.ml:11747` (`| None, _ -> []`),
  catch-all :11880; UNSTRING: `target_width_for_unstring` :9744, runtime path
  :10295, static path :11924-11932/:12010. The parallel dynamic-loop lowering
  **does** diagnose ("STRING target %s is not declared", :5122-5126 and
  :5237-5241).
- **Fix:** mirror the dynamic-loop arms — emit a "target is not declared"
  diagnostic in the `None, _` arms.
- **Acceptance:** `STRING "A" INTO UNDECLARED-ITEM` fails compilation with a
  located diagnostic.

### DEF-E-03 [HIGH] Uninitialized WS `Bytes<N>` statically modeled as `""`
- **Where:** `src/midnight/midnight_ir.ml:1940-1948` (`create_privacy_env`
  stores `""` for no-VALUE Working bytes); runtime default is N zero bytes
  (`compact_gen.ml` ~:49,78-81,335-358). Static STRING width accounting then
  computes piece width 0 where runtime contributes N.
- **Fix:** either store the padded default (`String.make n '\000'`) as the
  static value, or record no static value for uninitialized bytes items so
  lowering takes the runtime path.
- **Acceptance:** `STRING "AB" DELIMITED BY SIZE INTO t` with an untouched
  no-VALUE `PIC X(2)` source: static and runtime width accounting agree.

### DEF-E-04 [MEDIUM] `pic_width "XXX" = Some 1` (repeat run without parens ignored)
- **Where:** `src/midnight/midnight_ir.ml:422-438`; consumers
  `compact_type_of_description` :466-473. The CPS counterpart
  (`src/cps/compiler.ml:61-65`) sums repeat runs correctly.
- **Fix:** count the run of the leading picture char when no parens.
- **Acceptance:** `PIC XXX` → `Bytes<3>`, `PIC 999` → corresponding uint width.

### DEF-E-05 [MEDIUM] Lowercase x-pictures mistyped as `Uint<64>`
- **Where:** `src/midnight/midnight_ir.ml:471` (guard `pic.[0] = 'X'`
  uppercase-only; fallthrough :474-475). `boolean_picture` :450-452 already
  uppercases for its own comparison.
- **Fix:** compare `Char.uppercase_ascii pic.[0]`.
- **Acceptance:** `PIC x(32)` → `Bytes<32>`.

### DEF-E-06 [MEDIUM/LOW] HostCall RETURNING name drift for duplicate-named fields
- **Where:** `src/midnight/midnight_ir.ml:12495-12498` uses the raw source name,
  but `assign_unique_compact_names` :555-571 uniquified duplicate decls;
  `mark_private` :12506 resolves by source name (first match) — inconsistent.
- **Fix:** resolve via `find_decl declarations` (as :12501 already does) and use
  the found decl's `compact_name`.

### DEF-E-07 [MEDIUM/LOW] 88-level condition values not padded to field width
- **Where:** `src/midnight/midnight_ir.ml:934-944`, :8243-8260 —
  `VALUE "Y"` under `PIC X(4)` compares `Bytes<4>` against `Bytes<1>`.
- **Fix:** pad/truncate the condition literal to the field's `bytes_width`, or
  diagnose on mismatch.

### DEF-E-08 [LOW] STRING with empty literal delimiter: static accepts, runtime rejects
- **Where:** `src/midnight/midnight_ir.ml:9465` (`find_substring _ "" = Some 0`).
- **Fix:** reject empty delimiters uniformly at parse or lowering.

### DEF-E-09 [LOW] No digit-count guard on numeric pictures
- **Where:** `src/midnight/midnight_ir.ml:474-475` — `PIC 9(20)` silently types
  as `Uint<64>` though it overflows 64 bits.
- **Fix:** width check with a diagnostic in `compact_type_of_description`.

### DEF-E-10 [HIGH] `rewrite_aliases` rewrites identifiers inside string literals
- **Where:** `src/midnight/compact_gen.ml:243` — `copy_string` expects to be
  called **after** the opening quote but is called **at** it; the string body is
  then scanned as code and alias-substituted. Sibling `identifiers_in_compact`
  (:282) and the duplicate in `backend.ml:13670` call `skip_string (i + 1)`
  correctly. Also `\"` desynchronizes quote tracking.
- **Trigger:** a variable aliased to `X__1` (assigned twice), then an expression
  whose Compact text contains a string literal mentioning `X` — e.g.
  `MOVE "value of X" TO MSG` — emits `"value of X__1"` into the circuit.
- **Fix:** `loop (copy_string (i + 1))` with the opening quote copied first;
  make quote tracking escape-aware.
- **Acceptance:** regression test: aliased variable + literal containing its
  source name; emitted Compact keeps the literal verbatim.

### DEF-E-11 [MEDIUM] `usage_of_abi_row` reads field names producers never emit
- **Where:** `src/midnight/input_adapter.ml:391-395` — unprefixed lookup uses
  `"ByteLengthPolicy"` but producers emit `"byteLengthPolicy"`
  (`direct_zkir_boundary.ml:97`); the `prefix="return"` fallback
  `"returnusage"` matches nothing. Consequence: raw-data (`USAGE DATA`) witness
  returns of `Field` type lose Data usage and get falsely rejected with
  MIDNIGHT-INPUT-003.
- **Fix:** use `"byteLengthPolicy"` unprefixed and `"returnUsage"` for the
  fallback; emit `usage` on witness-return rows.

### DEF-E-12 [MEDIUM] Proof-runner pin template validated but never executed
- **Where:** `src/midnight/backend.ml:2621-2644` (validation requires
  ` prove-and-verify ` + five placeholders) vs `:10569-10574`
  (`official_proof_runner_command` hard-codes argv, never reads
  `pin.proof_runner_prove_and_verify_command`). The pin's `binaryToolName` is
  checked only against declared commands, never the executed one. Contrast the
  proof-tool path, which does substitute (:5960).
- **Fix:** substitute the pin template like
  `official_proof_tool_compile_command` does, or drop it from the pin contract
  (decision: prefer substitution — the pin exists to pin the tool invocation).

### DEF-E-13 [MEDIUM] Compile-template validation substring-based, substitution whole-token
- **Where:** `src/midnight/backend.ml:2422-2442` vs `:5519-5540` —
  `--text=<official-zkir-text>` passes validation but survives verbatim into the
  shell command (`<`/`>` are redirection metacharacters).
- **Fix:** substitute by global replacement (or tighten validation to require
  standalone tokens) — validation and execution must agree.

### DEF-E-14 [MEDIUM] Blanket `with exn ->` misreports internal bugs as "invalid-json"
- **Where:** `src/midnight/backend.ml:10552`, `:11695`, `:10748` — the JSON
  parse **and** the whole validation body share one catch. The sibling
  `official_replay_input_expansion` was M53-hardened to catch only
  `Yojson.Json_error`/`Sys_error` (:10226-10230); apply the same law here.
- **Fix:** narrow the catch to the `from_file` call only.

### DEF-E-15 [MEDIUM] Partial IrSource promotion wedges the output directory
- **Where:** `src/midnight/backend.ml:4385-4479` — rollback only covers the
  failing circuit's `.zkir`; circuits 1..N-1 stay promoted; next compile fails
  preflight with `official-irsource-promotion-destination-exists`.
- **Fix:** track successfully promoted paths and remove them all in the
  exception handler.

### DEF-E-16 [MEDIUM] Trailing-slash `output_dir` turns success into spurious failure
- **Where:** `src/midnight/backend.ml:183-197` — `relative_path` builds
  `root ^ dir_sep` but `files_under` uses `Filename.concat` (no doubled
  separator), so `-o build/` yields unstripped paths → required-artifact check
  fails after a successful toolchain run.
- **Fix:** strip a trailing `dir_sep` from `root` in `relative_path`.
- **Acceptance:** `cabol compile --midnight -o build/` succeeds.

### DEF-E-17 [LOW] Toolchain stdout/stderr captured to temp files, never read or deleted
- **Where:** `src/midnight/backend.ml:14902-14904, 14935-14937, 14725-14729` —
  ~10 leaked temp files per compile; failure reports discard the tool's stderr.
- **Fix:** pass explicit paths, read stderr into `failed_toolchain_report`,
  delete both files.

### DEF-E-18 [LOW] Timeout SIGKILLs only the shell, not the process group
- **Where:** `src/midnight/backend.ml:3896`. Compound configured commands leave
  the tool running after the kill.
- **Fix:** kill the process group (setpgid at spawn) or document the
  simple-command limitation.

### DEF-E-19 [LOW] Unbounded recursion / quadratic blowup from source-controlled widths
- **Where:** `src/midnight/backend.ml:437-448` (`repeat_int (width/31)` non-tail;
  `PIC X(100000000)` → ~3.2M frames) and `:8410-8423` (`decimal_power_of_two`
  quadratic in `bits`).
- **Fix:** iterative construction with a cap; memoize/cap the power table.

### DEF-E-20 [HIGH] Witness-callback return width divergence → memory-slot aliasing
- **Where:** `src/midnight/direct_zkir_emit.ml:11468-11547` (candidate-JSON
  `num_inputs` from `proof_input_widths`) vs `:4493`
  (`witness_callback_return_inputs`) / `:4698` (`initialize_proof_inputs`) /
  `:4773-4776`, with arm predicates `:3610` and `:3661`. For a host call
  returning `Bytes<N>` consumed only via byte-split receivers, `num_inputs`
  counts chunked tuple widths (N=64 → 3 slots) while initialization allocates
  per-byte widths (64 slots); `ctx.next_index` seeded at `num_inputs` then
  aliases live inputs. The actual count is `ignore`d at :11547.
- **Fix:** share one width-computation function between the paths (or make
  `initialize_witness_callback_return` honor the tuple widths), and assert the
  returned count equals `num_inputs` instead of `ignore`ing it.
- **Acceptance:** targeted repro (host call returning `Bytes<64>` consumed only
  via slice receivers): `num_inputs` equals allocated input slots.

### DEF-E-21 [MEDIUM] Plan/emit readiness disagreement (plan over-promises)
- **Where:** `src/midnight/direct_zkir_plan.ml:795-817` (`data_constr_*` CALL
  family reported supported) vs `src/midnight/direct_zkir_emit.ml:8045-8047`
  (unconditional blocker) and `:4406-4416`;
  `direct_zkir_plan.ml:1489-1503` (`Uint<64>` `+ - * /` reported supported) vs
  emit blockers `:7400-7422`, `:7666-7841`. Gating still fails closed, but
  `emitterReadiness.allExpressionsSupported` can be true for circuits the
  emitter blocks.
- **Fix:** per D-5, align the plan with emit (plan reports the same unsupported
  reasons).

### DEF-E-22 [MEDIUM] Comparison top-level `status` ignores byte mismatches
- **Where:** `src/midnight/direct_zkir_comparison.ml:1704-1720` (`top_status`
  derives only from `comparisonState`; a circuit with `byte-mismatch` still
  yields `"ready-for-byte-comparison"`).
- **Fix:** either fold mismatch presence into `top_status`, or rename/document
  the field as pipeline position (not verdict) in the `.mli`.

### DEF-E-23 [LOW] Retry loop re-emits producers (bloat)
- **Where:** `src/midnight/direct_zkir_emit.ml:10564-10612`, `:10512` — fresh
  `lowered` Hashtbl per pass re-emits `load_imm`/`copy`/`persistent_hash`.
- **Fix:** persist the lowered table across passes (or dedupe on emission).

### DEF-E-24 [LOW] `Direct_zkir_comparison.render` drops `?source_raw_artifact`
- **Where:** `src/midnight/direct_zkir_comparison.ml:2385-2395` vs `:2137`.
- **Fix:** forward the parameter.

### DEF-E-25 [LOW] `expr_read_reasons` stub always returns `[]`
- **Where:** `src/midnight/direct_zkir_boundary.ml:236` — witness-state reads in
  expressions never contribute direct-ineligibility reasons;
  `assignment_target_reasons` :248 same.
- **Fix:** implement the witness-reference check, or drop the parameters and
  document witness reads as intentionally eligible.

### DEF-E-26 [LOW] Compact string emission escaping gaps
- **Where:** `src/midnight/compact_gen.ml:63` (payload spliced raw into
  `pad(N, "…")`), `:428-429` (`String.escaped` — OCaml decimal escapes — for
  Compact reject messages); `midnight_ir.ml:877` same upstream.
- **Fix:** one shared Compact-literal escaper (`\`, `"`, non-ASCII → hex)
  used at all three sites.

### DEF-E-27 [LOW] `witness_declarations` keeps first signature for duplicate targets
- **Where:** `src/midnight/compact_gen.ml:124-137` (`unique_by compact_target`).
- **Fix:** key uniqueness by the full signature, or emit disambiguated
  declarations; reject conflicting signatures with a diagnostic.

### DEF-E-28 [LOW] Replay summary `skipped_count`/`unsupportedFileCount` excludes erroring unsupported files
- **Where:** `src/midnight/replay_file.ml:5437-5442, 5511-5512`.
- **Fix:** count by `artifact_kind = Unsupported` regardless of errors (or add a
  separate `unsupportedWithErrors` field; keep summary sums consistent).

### DEF-E-29 [LOW] Non-unit circuit with `Return` only inside an `If` emits no return
- **Where:** `src/midnight/compact_gen.ml:487` (`has_exit` scans only top level).
- **Fix:** detect nested returns, or reject non-unit circuits lacking a
  top-level return with a diagnostic.

### DEF-E-30 [MEDIUM] `cabol replay` rejects the compiler's own non-official-mode replay artifacts
- **Where:** surfaced by the 2026-09-27 functional probe: compiling
  `examples/midnight/privacy_bulletin_board.cabol` in the default
  `compact-managed-zkir` (or `experimental-direct-handoff`) mode emits
  `contract.midnight-proof-runner-replay.json`, but `cabol replay` on it exits 1:
  `backendMode expected "official-direct-zkir", got "compact-managed-zbir"`-class
  schema error. Since `official-direct-zkir` mode is hard-gated off at the CLI
  (`src/midnight/backend.ml:15094`), replay validation is green **only** on
  synthetic property fixtures at HEAD.
- **Fix:** either stop emitting the replay envelope in modes the replay validator
  refuses, or teach the replay validator a declared non-official replay schema
  (with `officialSuccessGateStatus` already saying `proof-runner-not-successful`,
  refusal adds no safety). Decision: prefer emitting replay artifacts only when
  the mode can produce a replay-valid bundle.

### DEF-E-31 [LOW] `build/midnight-official-audit/` artifacts are stale (predate the Gate-2 fix)
- **Where:** the checked-out audit artifact set still records the old 6-arg
  proof-tool compile failure (2026-08-26 15:54), superseded by the same-day fix
  and `lode/critical-review/zkir-real-tool-audit-2026-08-26/EVIDENCE.md`.
- **Fix:** re-run `make midnight-official-audit` against the pinned zkir binary
  (requires `CABOL_MIDNIGHT_OFFICIAL_ZKIR`) and refresh the directory, or annotate
  it as superseded pointing at EVIDENCE.md.

---

## WO-F — CLI / batch / LSP / family tooling (substrate)

Gate: `dune build -j 1` + `dune runtest`; add CLI-level tests for the batch
cases (existing `test/test_batch_cli.ml` only passes directories — extend it).

### DEF-F-01 [HIGH] `cabol batch` crashes on its own default invocation
- **Where:** `src/batch_compile.ml:185` — `Sys.is_directory` raises `Sys_error`
  on the glob default `"*.cabol"` (installed by `src/cli_args.ml:392`); the
  `if pattern = "*.cabol" then "."` branch at :189 is unreachable for it.
  `main` doesn't catch `Sys_error`.
- **Fix:** guard with `Sys.file_exists pattern && Sys.is_directory pattern`.
- **Acceptance:** `cabol batch --output-dir out` (no pattern) compiles the cwd's
  contracts; `test/test_batch_cli.ml` gains default-pattern and glob cases.

### DEF-F-02 [HIGH] `cabol watch` forwards a nonexistent `--copy-dir` flag to batch
- **Where:** `src/cabol.ml:429-432`; registered specs are `-I`/`--copy-path`
  (`src/cli_args.ml:181-184`).
- **Fix:** emit `--copy-path`.

### DEF-F-03 [MEDIUM] Batch glob basename never matched; non-`.cabol` file arg compiles whole directory
- **Where:** `src/batch_compile.ml:183-190` — only `Filename.dirname` is used;
  `batch 'bank*.cabol'` compiles everything under the dir; `batch README.txt`
  compiles all `.cabol` beside it.
- **Fix:** implement `*`-glob matching on the basename (small matcher), and
  reject existing non-directory non-`.cabol` paths with usage.

### DEF-F-04 [MEDIUM] Duplicate basenames silently overwrite, reporting success
- **Where:** `src/batch_compile.ml:234-235` — `a/foo.cabol` and `b/foo.cabol`
  both emit `<out>/foo.uplc`; both report Ok.
- **Fix:** detect output-path collisions up front and error, or disambiguate
  via relative-path prefixes.

### DEF-F-05 [MEDIUM] `find_files`: symlink cycles, O(n²) appends, silent `Sys_error`
- **Where:** `src/batch_compile.ml:169-181`.
- **Fix:** track visited `(st_dev, st_ino)`, build with `List.rev`, warn on
  unreadable directories.

### DEF-F-06 [MEDIUM] `--parallel` accepted but unimplemented
- **Where:** `src/cli_args.ml:191`; no reader of `batch_options.parallel`.
- **Fix:** per D-4, remove the flag (and the USAGE mention) and note it in
  `lode/ROADMAP.md`.

### DEF-F-07 [LOW] `blueprint` skips structural UPLC validation
- **Where:** `src/cabol.ml:578-598` vs `run_command`'s pre/post checks
  (`:495-523`).
- **Fix:** call `Structural_validator.validate_program_structure` pre- and
  post-optimization in `blueprint_command`.

### DEF-F-08 [LOW] Single-level `mkdir` + uncaught `Sys_error`/`Unix_error`
- **Where:** `src/cabol.ml:60-62`, `src/batch_compile.ml:209`.
- **Fix:** recursive mkdir (reuse `ensure_dir` from
  `blaster_model_internal.ml:4-12`); catch `Sys_error` in `main` with a clean
  message.

### DEF-F-09 [LOW] Compile/run drop source locations from validator diagnostics
- **Where:** `src/cabol.ml:316-333, 458-470` (hand-rolled copies) vs
  `Cli_support.print_validation_errors` (`cli_support.ml:21-36`).
- **Fix:** call the shared printer in both places.

### DEF-F-10 [LOW] `pluc_flat_encode` can return empty bytes with rc=0
- **Where:** `src/cabol.ml:101-118` — empty pluc output gets CBOR-wrapped into
  artifacts.
- **Fix:** treat empty output as failure.

### DEF-F-11 [LOW] `normalize_source_url` can emit a non-URL
- **Where:** `src/cabol.ml:667-685`.
- **Fix:** validate the normalized result has an `https?://` (or host/path)
  shape; error otherwise.

### DEF-F-12 [MEDIUM] LSP: `dummy_loc` leaks into responses as line −1, empty URI
- **Where:** `src/lsp/lsp_utils.ml:44-52` (`extract_symbols` assigns
  `Ast.dummy_loc` to ENVIRONMENT DIVISION symbols) → `ast_loc_to_range`
  computes `line_start - 1 = -1`; flows to definition/references/hover
  (`cabol_lsp_server.ml:704,145,650-657`).
- **Fix:** omit select-statement symbols or carry their real locations; at
  minimum filter `line < 0` in `Lsp_state.find_definition`.
- **Acceptance:** LSP probe (`scripts/lsp_probe.sh`) on a V3 contract with
  REFERENCE-SCRIPT: definition returns a valid range or null.

### DEF-F-13 [MEDIUM] LSP: ranged didChange corrupts/drops document content
- **Where:** `src/lsp/document_manager.ml:12-46` — no range validation: line
  beyond EOF silently prepends at 0; character beyond EOL raises and linol
  silently drops the change; `character` treated as bytes (LSP is UTF-16).
  Mitigated today by advertising `TextDocumentSyncKind.Full`
  (`cabol_lsp_server.ml:400`).
- **Fix:** clamp/reject out-of-range ranges (error + no-op, never silent
  divergence); convert UTF-16 columns to byte offsets if ranged sync is kept.

### DEF-F-14 [LOW] LSP hygiene: column +1 round-trip; raw URI concat; record-returning setter
- `src/lsp/lsp_utils.ml:335-341` (`find_definition` adds +1 to columns never
  decremented).
- `src/lsp/lsp_workspace.ml:79` (`"file://" ^ path` unencoded — use
  `DocumentUri.of_path`).
- `src/lsp/lsp_state.ml:38-39` (`set_initialization_options` returns a new
  record, never called — make it mutate or delete).

### DEF-F-15 [LOW] Family driver: dead setup-pipe protocol; double-close hazard; dead index
- `src/family_driver/driver_d2_core.ml:1120-1164` — the spawn child never
  writes the setup pipe (`secure_os_stubs.c` closes all descriptors), so
  `exec_confirmed` is always true and the `"S"|"RL"|…` arms are unreachable.
  Either implement the child-side write protocol or delete the pipe and set
  `exec_confirmed` from the spawn result.
- `src/family_driver/driver_d2_core.ml:1000-1027` — remove closed write ends
  from `!descriptors` to avoid closing an `after_spawn` hook's fd.
- `src/family_driver/driver_d1_core.ml:311,442,444` — dead `index` parameter;
  delete it or use it.

---

## WO-G — Blaster generation + scripts (substrate)

Gate: `dune build -j 1` + the touched scripts' own test harnesses
(`scripts/test_blaster*.sh` subsets as named per finding; python checkers have
self-tests — run them).

### DEF-G-01 [HIGH] `scripts/test_opt_differential.sh` passes green on zero evidence
- **Where:** `scripts/test_opt_differential.sh:42-66` — `outcomes_at` pipes the
  suite through grep; if the suite dies immediately, both outcome lists are
  empty, `diff` of empties passes, exit 0. This is the AUDIT-C2/C3 safety net
  for the optimizer passes (WO-A).
- **Fix:** capture the suite's exit code (`PIPESTATUS` or a wrapper) and fail
  if nonzero or if either outcome list is empty.
- **Acceptance:** with pluc removed from PATH, the script exits nonzero with a
  clear message.

### DEF-G-02 [HIGH] `scripts/generate_family_site_portfolio.py` fails every run
- **Where:** `scripts/generate_family_site_portfolio.py:618` references
  nonexistent `examples/karda/array_showcase.karda`; `main()` has already
  written `DEST` before the crash (:661 vs :667), so portfolio updates but
  language/index pages don't.
- **Fix:** point at an existing sample (or remove the reference), and make page
  writes atomic (collect then write).

### DEF-G-03 [HIGH, conditional] Blaster patch scripts can destroy/truncate Lean files
- **Where:** `scripts/patch_blaster_reduction_core.py:122` (`write_utils`
  overwrites the whole file when the marker is absent);
  `scripts/patch_blaster_residual_bridges.py:149-163` (content after the last
  `end …` marker truncated); `:203-208` (import insertion silently no-ops).
- **Fix:** refuse to write when the anchor/marker is absent (fail with a clear
  message); add the else-branch diagnostic for the import case.

### DEF-G-04 [MEDIUM] Sorry/comment audit-gate holes
- `scripts/check_blaster_axiom_allowlist.py:34` — `^\s*(sorry|admit)\b` misses
  term-mode `theorem t : P := sorry` and match arms; drop the `^` anchor and
  extend the self-test.
- `scripts/blaster_status.py:381-385` — `strip_lean_comments` doesn't handle
  nested `/- … -/`; reuse the nesting-aware stripper from
  `check_blaster_axiom_allowlist.py`.
- `scripts/blaster_status.py:593-596` — `body_core` computed but unused; the
  decorative-pin check should search `body_core`, not `body`.
- `scripts/check_glm_dispatch_docs.py:70` — `is_continued` doesn't recognize a
  trailing `|`; add it.

### DEF-G-05 [MEDIUM] Shell `set -e` + `((COUNT++))` kills scripts on first iteration
- **Where:** `scripts/compile_all_contracts.sh:37,44`,
  `scripts/create_golden_files.sh:20` (post-increment of 0 → exit status 1 →
  errexit). `compile_all_contracts.sh` compiles exactly one contract.
- **Fix:** `COUNT=$((COUNT + 1))` (as the newer scripts already do).
- **Acceptance:** `compile_all_contracts.sh` processes all contracts and prints
  its summary.

### DEF-G-06 [MEDIUM] `print_blaster_product_axioms.sh` fallback unreachable under `set -e`
- **Where:** `scripts/print_blaster_product_axioms.sh:39-54` — the guarded
  subshell exits nonzero and errexit kills the script before `local rc=$?`, the
  `lake env lean` fallback, and the diagnostics.
- **Fix:** `if ! ( … ) >"$log" 2>&1; then rc=$?; fi` or `rc=0; ( … ) || rc=$?`.

### DEF-G-07 [MEDIUM] `host_evidence` producer/decoder asymmetry on `untracked:` git_oid
- **Where:** `scripts/host_evidence/trusted_inputs.ml:4` emits
  `"untracked:" ^ sha` when `git hash-object` fails;
  `scripts/host_evidence/wire.ml:59` and `scripts/host_evidence/contract.py:234`
  require exactly 40 lowercase hex → generate→check round-trip broken outside a
  git checkout.
- **Fix:** either reject untracked sources at generation, or teach both
  decoders the `untracked:<64hex>` form. Decision: prefer rejecting at
  generation (evidence over an untracked tree is not anchorable).

### DEF-G-08 [MEDIUM] `bench.sh` flags double improvements as REGRESSION
- **Where:** `scripts/bench.sh:113-120` — regression decision uses cpu sign and
  `abs_mem != 0` (directionless).
- **Fix:** compute `sign_mem`; flag only when the over-threshold axis got worse.

### DEF-G-09 [MEDIUM] `run_blaster_manifest.sh` shared-workspace `lake update` swallowed
- **Where:** `scripts/run_blaster_manifest.sh:9528-9529` — `run_lake … && : >
  .deps-resolved` under `set -e` doesn't fire on failure (non-final list
  command); the build proceeds with unresolved deps.
- **Fix:** `run_lake "update" … || exit $?; : > .deps-resolved` (match the
  strict loop at :9547-9549).

### DEF-G-10 [MEDIUM] Workspace lock released while orphaned build subshell runs
- **Where:** `scripts/run_blaster_manifest.sh:9463-9553` + `:231-237` — parent
  owns traps; killing only the parent releases the lock while the subshell keeps
  building; a second runner can then `rm -rf` the workspace mid-build.
- **Fix:** forward signals to the subshell PGID and wait before releasing.

### DEF-G-11 [LOW] Script hygiene batch (one commit each or one "hygiene" commit)
- `scripts/make_envelope.sh:111` — escape `$DESCRIPTION` for JSON (jq/python)
  or reject quotes/backslashes.
- `scripts/lsp_probe.sh:34` — `Content-Length` must count bytes
  (`LC_ALL=C`/`wc -c`).
- `scripts/bench_opt_levels.sh:88` — guard the pluc assignment
  (`if ! result=$(…)`).
- `scripts/test_single_golden.sh:51,77-91` — compile into a mktemp dir; exit 1
  on golden mismatch.
- `scripts/test_blaster_product_path_demo.sh:25` — drop the dated `/tmp`
  default (require `CABOL_BANK04_WORKDIR`); don't patch the shared tree.
- `scripts/test/family/check_family_contract_coverage.py:999` — catch only the
  oracle's own shape-failure exception.
- `scripts/host_evidence/checker/source_bindings.ml:230-327` — delete the
  inline duplicate of `check_host_integrity`; reuse the function.
- `scripts/rebuild_blaster_universal_lift.sh:305` — `mapfile -d '' arr` +
  `env "${arr[@]}"` instead of `xargs -0` word-splitting.
- `scripts/blaster_provenance.py:1056-1067 vs 1102` — align the 65536 boundary
  (writer allows, reader rejects at the same size).
- `scripts/check_residual_bridge_coverage.py:80-89` — don't double-increment
  names matching both the alias loop and suffix checks.
- `scripts/nest_scriptcontext_linkage.py:51-58` — keep `bump_level` out of the
  fixed set {66,77,88}; add `_build_final`/`_build_iso*` to `SKIP_PATH_PARTS`;
  remove dead `rest`.
- `scripts/write_blaster_evidence_receipt.py:168` — catch `ValueError` from
  `relative_to(REPO)`; remove the dead `not-run` choice.
- `scripts/check_blaster_prep_cek_census.py:86` — raise `ValueError` (caught)
  instead of letting `IndexError` escape on truncated UPLC.
- `scripts/check_golden_sourcemap_candidates.py:285` — return value always 0
  and discarded; wire the real status or delete the return.
- `scripts/generate_family_site_portfolio.py` — pass the sample through
  `re.sub` via a function (backslash hazard); remove dead `js_string`.
- `scripts/generate_family_site_binding.py` — skip leading blank lines when
  stripping comments.
- `scripts/validate_blaster_manifest.py:82` — reject `bool` as `int`
  (consistent with :39).
- `scripts/host_evidence/contract.py:288` — normalize or reject uppercase hex
  `child_id`.
- `scripts/blaster_pin_fidelity.py` — hoist `sys.path.insert` out of the loop.
- `scripts/extract_blaster_bank09_certificate.py:438` — remove dead
  `observations`.
- `scripts/blaster_status.py:1682-84` — make `--print` + `--write` an explicit
  error instead of silently ignoring `--print`.
- `scripts/test/family/check_family_diagnostic_protocol.py` — replace bare
  `assert`s with explicit checks (survive `python -O`).
- `scripts/test/family/locked_surface_occurrence_schema.py:497-508` — propagate
  peer/context decode errors instead of falling back to `sha256(b"")`;
  `:448-450` — fix the `qualified` set literal; `:2251-2261` — guard or remove
  the unreachable `observed` branch.
- `scripts/test/family/check_locked_surface_write_acl.py:73-80` — stop or guard
  after `audit_document` errors (avoid uncaught `TypeError`).
- `scripts/test/kernel/test_ox_d04_qualification.py:58-62,87-91` — tighten
  negative tests to the specific rejection (not any exception/nonzero exit).

### DEF-G-12 [HIGH] Blaster: reference-input script hash emitted as ASCII hex text
- **Where:** `src/blaster_theorem_model_internal.ml:2107-2111` (`lean_string hash`)
  vs every sibling (`lean_bytes_from_hex`,
  `src/blaster_spec_internal.ml:157-177`; CPS side decodes via `hex_to_bytes`,
  `src/cps/transform.ml:4328-4329,4396-4398`). Generated comparison
  `cabolScriptCredentialMatches` compares raw on-chain bytes against ASCII text
  — the guard can never hold; theorems are vacuous/wrong.
- **Fix:** use `lean_bytes_from_hex` for both branches (with a clear error for
  malformed hex).
- **Acceptance:** generated Lean for a reference-input theorem contains the
  hex-decoded byte literal; a round-trip check against the CPS encoding matches.

### DEF-G-13 [MEDIUM] `lean_string` uses OCaml `%S` escaping — invalid Lean 4
- **Where:** `src/blaster_model_internal.ml:46` (`Printf.sprintf "%S"` emits
  `\b`, `\ddd`, which Lean rejects). Affects any non-ASCII asset name / datum
  string reaching the generator.
- **Fix:** Lean-specific escaper (`\"`, `\\`, `\n`, `\t`, `\r`, else `\xHH`).
- **Acceptance:** a theorem over an `ASSET-NAME` with a non-ASCII byte produces
  a `Spec.lean` that `lake env lean` parses.

### DEF-G-14 [LOW] No-op `Hashtbl.replace` (unfinished intent)
- **Where:** `src/blaster_validation_internal.ml:1700-1708`.
- **Fix:** record the latest spelling `(name, kind)` or make the branch `()`.

### DEF-G-15 [LOW] Debug driver hard-codes a developer path
- **Where:** `src/test_move_parse.ml:6`.
- **Fix:** take the file from `Sys.argv` (or delete the driver).

---

## WO-H — PasCard frontend lane (worktree: `cabol-pascard-defect-r1`, ACL: `src/pascard` `test/pascard` `examples/pascard`)

Gate: `make test-pascard` (lane convention) + `dune build -j 1`.

### DEF-H-01 [HIGH] Teaching datum shortcut hardcodes record field indices 0/1 — fail-open variant
- **Where:** `src/pascard/v2_teaching_core.ml:487-492` (legs matched by field
  **name** only, case-insensitive) → `:704-707`
  (`Datum_bound_core.compile ~beneficiary:(Some ("beneficiary", 0))
  ~deadline:(Some ("deadline", 1))` — indices hardcoded, `program.P.records`
  never consulted). Route selection: `src/pascard/canonical_v2.ml:1446-1460`.
  Upstream checks are name/type-only (`surface_resolve.ml:771-800,1283-1294,
  1325-1338`); nothing validates field order/arity. Decode is positional
  (`datum_bound_core.ml:168-176,183`). The check-only route admits the shape
  without building the fragment (:735-738), so `pascard check` passes what
  `pascard compile` miscompiles. Sibling FC05/FC06 routes resolve indices
  correctly via `record_datum_index` (`canonical_v2.ml:923-927,1014-1026,
  1098-1107,1174,1197`).
- **Trigger:** Spending program `[require SignedBy(Datum.beneficiary); require
  Validity.StartsAtOrAfter(Datum.deadline); accept]` with the record declared in
  a different order (`deadline; beneficiary`) → always-reject (locked funds,
  fail-closed); with extra fields (`beneficiary; extra: Integer; deadline`) the
  validity gate reads `extra` as the deadline → **fail-open** when
  `extra ≤ deadline`.
- **Fix:** per D-6 — resolve indices from the single declared record (reuse
  `record_datum_index`); refuse the shortcut with a located diagnostic when no
  unique record matches.
- **Acceptance:** value-level: the swapped-order record compiles to a validator
  that accepts the intended datum shape; the 3-field record decodes the real
  deadline field; `pascard check` and `pascard compile` agree.

### DEF-H-02 [MEDIUM] `Case` definite-assignment contradicts its stated contract
- **Where:** `src/pascard/assign.ml:114-151` — `check_arm` folds each arm with
  the **previous arm's result set** as base (:146); `arms_set` (:148) is the
  last arm's output, not the intersection; final `S.inter arms_set default_set`
  (:151). The `If` case (:53-62) does it correctly.
- **Impact:** DA over-accepts; the lowerer backstops (`lower.ml:297,340`) so
  the fallout is a late confusing error, not a miscompile.
- **Fix:** check each arm from the incoming `assigned` (+ pattern binds), then
  fold `S.inter` across arm results and the default.
- **Acceptance:** arm 1 assigns `x`, arm 2 uses `x` unassigned → precise DA
  diagnostic at the case, not a lowering error.

### DEF-H-03 [LOW] Duplicate-declaration diagnostics stop after the first hit
- **Where:** `src/pascard/surface_resolve.ml:690-705, 707-722, 883-892,
  1569-1576` — the `add` branch never recurses.
- **Fix:** recurse after `add` (match the function/constant duplicate walks).

### DEF-H-04 [LOW] `resolve_tag_patterns` misses `Ne`, left-side `Var`, nested scrutinees
- **Where:** `src/pascard/parse_checked.ml:35-51` — only
  `Eq (scrut, Var name)` with the variable on the right; scrutinee returned
  un-rewritten; `Ne` unmatched. `if x <> Claim` rejects as "unbound variable".
- **Fix:** handle `Eq`/`Ne` symmetrically; recurse into both operands.

### DEF-H-05 [LOW] Fixture codec: `Z.to_int` without range check
- **Where:** `src/pascard/host_codec.ml:89` — out-of-range `Integer` Data raises
  `Z.Overflow` instead of returning `Error`. (Gated correctly at
  `canonical_v2.ml:339-346`.)
- **Fix:** `if Z.fits_int z then … else Error`.

### DEF-H-06 [LOW] `encode_value` stale comment; decimal-ASCII packing
- **Where:** `src/pascard/host_codec.ml:63-65`.
- **Fix:** correct the comment (or encode as documented).

### DEF-H-07 [LOW] `effective_purpose` precedence differs between routes
- **Where:** `src/pascard/v2_teaching_core.ml:248-252` (program wins; same in
  `canonical_v2.ml:1477-1481`) vs `src/pascard/product_compile.ml:170-177`
  (API override wins).
- **Fix:** pick source-wins (v2 convention); rename or document the outlier.

### DEF-H-08 [LOW] CLI quirks
- `src/pascard/pascard_main.ml:491-503` — `cmd_eval` signers default `["ben"]`
  and `--tx-signer` appends, so `ben` is always a signatory (the reject case is
  untestable). Replace the default on the first `--tx-signer`.
- `src/pascard/pascard_main.ml:663-664` — `List.mem "--source" rest` matches
  the string anywhere in argv (including as another flag's value). Route by
  flag position.

### DEF-H-09 [LOW] `Recovery_vault.build` rejects most real PubKeyHash spellings
- **Where:** `src/pascard/recovery_vault.ml:68-73,90-93` — `valid_identifier`
  requires alpha/`_` first char; hex hashes start with a digit ~62% of the time.
- **Fix:** accept the lexer's identifier class for hex runs, or quote/escape
  the hash in the generated source.

---

## WO-I — AdaBasic frontend lane (worktree: `cabol-adabasic-defect-r1`, ACL: `src/adabasic` `test/adabasic`)

Gate: `make test-adabasic` + `dune build -j 1`.

### DEF-I-01 [HIGH] Comment filter treats any line starting with "REM" as a comment
- **Where:** `src/adabasic/residual_sc_legs.ml:159-163` — `is_noise` uses bare
  `String.starts_with ~prefix:"REM"`; `numbered_lines` (:173-177) filters
  **before** any route sees the source, feeding all three ScriptContext routes
  (`residual_sc_surface.ml:25`). Divergence: the real lexer requires `REM` +
  space/EOL (`syntax.ml:322-331`); the other two noise predicates require
  `"REM "` or exactly `"REM"` (`surface.ml:1692`,
  `adabasic_canonical_cli.ml:45`).
- **Trigger:** `REQUIRE HAS_SIGNER alice` + typo'd `REMQIRE TX_LOWER_BOUND >=
  1000` — the typo line vanishes silently; the legs route compiles a
  signer-only validator with the deadline requirement gone.
- **Fix:** require `"REM "` or exact `"REM"` (or `'`), matching the lexer.
- **Acceptance:** a `REMQIRE …` line produces a parse error, not a silently
  weaker validator; `REM comment` and `REM` still comment.

### DEF-I-02 [MEDIUM] Negative VALUE_PAID_TO / TX_LOWER_BOUND accepted — trivially-true checks
- **Where:** `src/adabasic/residual_sc_legs.ml:921-922, 880-881` and
  `src/adabasic/residual_sc_record.ml:255-256` — any `int_of_string_opt`
  result accepted; flows unguarded into the `>=` comparisons
  (`src/backend/residual_sc_pred.ml:1488-1500`). The same parser validates
  `AUTHORITY` index `>= 0` (:697) and rejects `SIGNER_COUNT <= 0` (:549).
- **Fix:** reject negative amounts/deadlines at parse time in both routes.
- **Acceptance:** `REQUIRE VALUE_PAID TO addr >= -5` is a located parse error.

### DEF-I-03 [MEDIUM] Unguarded `int_of_string` on pluc cost output
- **Where:** `src/adabasic/residual.ml:1282` — ≥19-digit cost field raises
  `Failure`; docstring (:1293-1297) promises `Error`.
- **Fix:** `int_of_string_opt` with fallthrough to `None`.

### DEF-I-04 [LOW] `List.hd parameters` in a catch-all arm
- **Where:** `src/adabasic/basic_fc03_residual.ml:292`.
- **Fix:** match `param :: _`; handle `[]` with a span-free error.

### DEF-I-05 [LOW] Duplicate SELECT CASE literals never diagnosed
- **Where:** `src/adabasic/basic_check.ml:1292-1325` — eval picks the first
  match (`basic_eval.ml:835`), so duplicates are silently dead.
- **Fix:** track seen literals in `check_cases`; reject duplicates.

### DEF-I-06 [LOW] Failed compile prints misleading `{"ok":false,…,"error":"no artifacts"}`
- **Where:** `src/adabasic/adabasic_main.ml:364-380`.
- **Fix:** include the diagnostic summary, or suppress the blueprint line on
  `has_error`.

### DEF-I-07 [LOW] Legacy line parser accepts trailing garbage / `REJECTION` as `REJECT`
- **Where:** `src/adabasic/surface.ml:1186-1220` (`parse_residual_for` never
  checks tokens after the threshold), `:415-420` (`starts_with "REJECT"`).
  Retired surface, still exposed via `Adabasic.Surface`.
- **Fix:** exact token count; whole-token `REJECT` match.

### DEF-I-08 [LOW] Evaluator AND/OR doesn't re-validate right operand type
- **Where:** `src/adabasic/basic_eval.ml:438-451` (test-support only; checked
  cores are pre-validated — latent inconsistency).
- **Fix:** mirror the eager path's Boolean check.

---

## WO-J — Karda frontend lane (worktree: `cabol-karda-defect-r1`, ACL: `src/karda` `test/karda`)

Gate: `make test-karda` + `dune build -j 1`. Karda held up best in the audit —
one substantive fix, the rest defensive hardening.

### DEF-J-01 [MEDIUM] `strip_line_comment` not escape-aware, contradicting its docstring
- **Where:** `src/karda/surface.ml:113-125` — toggles in-string on every `"`;
  the canonical lexer supports `\"`/`\\` (`syntax.ml:166-181`). On
  `... "a\"b" % note` the comment is retained; on `"a\\" % x` the line is
  truncated mid-string. Worst case fail-closed (spurious refusal), but
  diagnostics point at the wrong construct.
- **Fix:** make the scan escape-aware (skip the char after `\` in-string).
- **Acceptance:** both example lines above lex/route correctly.

### DEF-J-02 [LOW] REDEEMER-IS message extraction takes raw bytes (no escape processing)
- **Where:** `src/karda/surface.ml:596-603` — `REDEEMER-IS "a\"b"` records
  `a\"b` where the canonical path records `a"b`.
- **Fix:** unescape with the same table as the canonical lexer.

### DEF-J-03 [LOW] Fail-open defaults on broken internal invariants
- **Where:** `src/karda/narrowing_impl.ml:2163` (`field_index` returns 0),
  `src/karda/script_argument_impl.ml:851-857` (same),
  `:1203-1209` (`declared_field` fabricates a field). Guarded today; they
  silently produce wrong indices if the invariant ever breaks.
- **Fix:** raise (or return a typed internal error) instead of defaulting.

### DEF-J-04 [LOW] Legacy `-o` accepts a flag-like token as its value
- **Where:** `src/karda/karda_main.ml:1053-1056` (the other flags check
  `is_flag`).
- **Fix:** add the `is_flag` check.

### DEF-J-05 [LOW] `List.assoc` on binder maps raises bare `Not_found`
- **Where:** `src/karda/constr_dispatch.ml:80,90,98,106-107,124-125`.
- **Fix:** convert to a typed internal error naming the plan/field.

### DEF-J-06 [LOW] Exported partial `fixture_data`
- **Where:** `src/karda/karda_cli_honesty.ml:295`.
- **Fix:** return a result, or document + assert the precondition.

### DEF-J-07 [LOW] Cardinality state not threaded in tuple-evaluated arms
- **Where:** `src/karda/reference.ml:579-580, 667-668, 972-973` (both sides
  evaluated from the same initial cardinalities; `Checked_greater_equal`
  :886-891 threads deliberately). Currently compensated by payload-length
  checks — fragile.
- **Fix:** thread the state like :886-891, or document why each arm is safe.

### DEF-J-08 [LOW] `audit_plan.ml` binds `Checked_lookup` fields swapped
- **Where:** `src/karda/audit_plan.ml:115` vs constructor order
  `(source, key, default)` (`typed.ml:602-610`). Cosmetic, unreachable for
  canonical plans.
- **Fix:** correct the pattern order.

### DEF-J-09 [LOW] `checked_bound` fallback inconsistency
- **Where:** `src/karda/fc05_residual.ml:60-91` (`Dynamic { maximum = Z.zero }`
  vs `T.Unbounded` for the same broken invariant); also redundant `| Some typ ->
  Some typ | None -> None` at :82-83.
- **Fix:** one fabrication (or none — raise); drop the redundant arm.

---

## WO-K — CardaLog frontend lane (worktree: `cabol-cardalog-defect-r1`, ACL: `src/cardalog` `test/cardalog`)

Gate: `make test-cardalog` + `dune build -j 1`.

### DEF-K-01 [MEDIUM] Helper-DAG inliner performs no alpha-renaming
- **Where:** `src/cardalog/family_ports.ml:3497-3510` (`splice_helper`) +
  `:3466-3484` (`env_of_helper_call`): only head variables substituted; helper
  body-local (existential) variables spliced with original names. Two calls to
  one helper share locals (`h(A), h(B)` forces both `tx_output` amounts equal);
  a caller variable colliding with a helper local captures. Also `subst_term`
  (:3376-3384) returns `Compound` terms unchanged — head variables nested in
  compound arguments survive free. Mitigation today: the unfolded program is
  re-run through the exact port matchers (:3733-3738), so the likely outcome is
  a spurious rejection, not a wrong contract — but that is not proved for all
  ports.
- **Fix:** freshen helper-locals per splice (standard alpha-renaming), or
  restrict unfold to helpers with no body-local variables (diagnose otherwise).
- **Acceptance:** `h(A) :- tx_output(A, N).` called twice from one rule compiles
  (or is explicitly refused); the two occurrences don't share `N`.

### DEF-K-02 [LOW-MEDIUM] Line-surface string arguments not unescaped — silent wrong bytes
- **Where:** `src/cardalog/surface.ml:563-566` (`unquote` strips quotes without
  processing `\`), `:542-561` (`policy_args` toggles quote state ignoring
  escapes). `tx_redeemer_message("a\"").` bakes the 3-byte `a\"` into the
  contract (via `compile_redeemer_legs ~message`,
  `src/backend/residual_sc_pred.ml:1415-1419`). The typed-grammar lexer
  unescapes (`syntax.ml:191-211`).
- **Fix:** unescape `\" \\ \n \r \t` in `unquote`; make the splitter
  escape-aware.
- **Acceptance:** compiled contract enforces the 2-byte message `a"`.

### DEF-K-03 [LOW] Negative literals accepted for `tx_lower_bound` / `tx_paid_to` / `THRESHOLD`
- **Where:** `src/cardalog/surface.ml:577-585, 586-590, 302-306` (and the
  scanner route `residual_sc_surface.ml:982-991, 1587-1597`) — no negativity
  guard anywhere downstream; a negative deadline/amount/threshold is
  trivially-true on-chain. The codebase already rejects negative indices
  elsewhere with comments documenting that exact bug class (:614-621,
  :318-321).
- **Fix:** reject negatives at parse time on both routes (mirror DEF-I-02).

### DEF-K-04 [LOW] Public compile route leg-order-sensitive for FC02/FC04
- **Where:** `src/cardalog/cardalog_public_private.ml:190-191, 234-235` (fixed
  order) vs source-order legs (`cardalog_tooling.ml:1962-1985`); reversed legs
  → CLOG-LC2-E-SHAPE refusal. Canonical route is order-insensitive
  (`surface.ml:1512-1520`).
- **Fix:** match legs by kind (`find_map`) like the canonical route.

### DEF-K-05 [LOW] Nits
- `src/cardalog/relcore.ml:2229` — `int_of_string` on pluc output: clamp/guard.
- `src/cardalog/cardalog_public_private.ml:102-121` — `map_variable_origin`
  doesn't account for shadowing (sourcemap attribution only).
- `src/cardalog/residual_sc_surface.ml` — the `with _ ->` catch-alls
  (:742,852,865,1062,1394,1451,1513,1537,1556,1603,1639) mask internal errors
  as parse errors; narrow them to the expected parse exceptions where
  practical.

---

## 5. Cross-cutting test hardening (part of each WO, not separate)

The audit's systemic observation: the miscompile class survived because tests
are structural smoke tests. With each WO's fixes:

- Add the **value-level** regression named in the finding (compile → run →
  assert result), in the package's existing test suite conventions.
- For WO-B items: the CPS validator runs after optimization and only checks
  freeness — do not rely on it to catch semantic deletions; test behavior at
  O0/O1/O2/O3 parity where the finding is optimization-sensitive.
- `scripts/test_opt_differential.sh` (DEF-G-01) must be fixed **first**, since
  it is the safety net for WO-A/WO-B optimizer work.

## 6. Suggested sequencing

1. **Wave 0 (unblocks everything):** DEF-G-01 (differential gate), DEF-C-01
   (column-0 crash — it blocks diagnosing everything else), DEF-F-01/F-02
   (batch/watch broken paths).
2. **Wave 1 (core miscompiles):** D-1 decision → DEF-A-01; DEF-A-02; DEF-B-01,
   DEF-B-02, DEF-B-03, DEF-B-04, DEF-B-05; DEF-A-03 (with D-2).
3. **Wave 2 (parallel lanes):** WO-H (DEF-H-01 first), WO-I (DEF-I-01 first),
   WO-J, WO-K; WO-E scheduled as its own task (DEF-E-01, E-02, E-03, E-10,
   E-20 first).
4. **Wave 3:** WO-C, WO-D, WO-F, WO-G remainder; hygiene batches.

## 7. Defer list (LOW, no plausible trigger today — record, don't implement)

- `src/karda/karda_tooling.ml:131-134` (dead `Z.Overflow` catch),
  `src/karda/hex_literal.ml:42-47` (confusing message, unreachable arm),
  `src/karda/array_ir.ml:809` (dead binding).
- `src/adabasic/basic_eval.ml` DEF-I-08 if the lane is time-boxed (test-support
  only, unreachable from checked cores).
- `scripts/run_qualification_candidate.py:87` (GNU timeout dependency — pinned
  host environment makes it a portability note, not a bug).
- `scripts/test/family/check_locked_fc01_sources.py:31-49`,
  `scripts/test/family/check_plutus_v3_abi_pin.py:26-44` (latent, current
  inputs can't trigger).
- `src/family_driver/driver_d1_core.ml` dead `index` (DEF-F-15 covers if
  convenient; otherwise defer).
- `src/uplc/optimize.ml:726-739` comment drift (DEF-A-10) — trivial, but zero
  behavioral content; fold into any WO-A commit touching that function.

## 8. Verified clean — do NOT "fix" these (intentional/documented)

Audit agents flagged-and-cleared the following; changing them is churn or
regression:

- `src/backend/pluc_process.ml:189` ECHILD→exit-0 mapping — documented at
  `.mli:64`; `:46-64` rejection of zero cost lines — documented strict grammar.
- `src/cps/transform.ml:2690-2694` — `valid-from`/`valid-to` crashing on
  NegInf/PosInf is documented intent (caller enforces Finite bounds).
- Karda KARD-E2501/E2502 dual assignment — pinned by tests on both meanings,
  documented at `src/karda/surface.ml:302`.
- PasCard `list` sugar injecting `<name>_len`/`present` names
  (`parser.mly:1324-1354`) — disclosed surface property; over-length compiles
  to unconditional reject by design.
- PasCard `pluc_data_argument` textual replacement — safe because
  `Uplc_pp.pp_data` hex-encodes byte payloads.
- `src/midnight/direct_zkir_*` blocker strings on partial paths — fail-closed
  design, not stubs.
- `src/cardalog/relcore.ml:1761-1779` residual stubs — never called, exported
  only because relcore has no `.mli`; `:437` `saturate` failwith — documented
  forbidden case.
- `src/cps/cps_ast.ml` chooseData convention vs Plutus arity — covered by
  DEF-D-03 (comment fix only; the emission is correct).
- Areas the audit verified sound (no action): CBOR encode/decode symmetry, all
  Plutus V3 TxInfo/ScriptContext field layouts, VLQ sourcemap encode/decode,
  CSE subsumption/scope filters, beta-reduction strictness gates, the bounded
  shell runner core, map fingerprints/commitments, LSP semantic-token delta
  encoding, family-evidence digest transcripts, the locked-surface Python
  cluster, workspace-lock and process-cleanup shell machinery.

## 9. Finding index (DEF id → location → severity)

| DEF | Where | Sev |
|-----|-------|-----|
| A-01 | uplc/codegen_textual.ml:115 + cps/optimize.ml:329 | CRITICAL |
| A-02 | uplc/validator.ml:171-185,108,247 | HIGH |
| A-03 | uplc/optimize.ml:380-390 | MEDIUM |
| B-01..B-05 | cps/transform_perform, cps/optimize, cps/transform_expr | HIGH |
| B-06..B-08 | cps/transform_expr:1884, transform_perform:196, transform_validate:1215 | MEDIUM |
| C-01 | parser/error_report.ml:53 | HIGH |
| C-02 | common/cip57.ml:160 | HIGH |
| E-01..E-03, E-10, E-20 | midnight_ir.ml, compact_gen.ml, direct_zkir_emit.ml | HIGH |
| F-01, F-02 | batch_compile.ml:185, cabol.ml:429 | HIGH |
| G-01, G-02, G-03, G-12 | scripts + blaster_theorem_model_internal.ml:2107 | HIGH |
| H-01 | pascard/v2_teaching_core.ml:704 | HIGH |
| I-01 | adabasic/residual_sc_legs.ml:159 | HIGH |
| K-01 | cardalog/family_ports.ml:3497 | MEDIUM |
| (remainder) | see per-WO sections | MEDIUM/LOW |

*End of packet. Authored 2026-09-27 from the 16-agent audit of pin
`4bb9e39c4`. Route questions and decision-point resolutions through the
controller.*
