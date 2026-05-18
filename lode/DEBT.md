# CABOL Technical Debt

> Last updated: 2026-05-13

**2026-05 cleanup:** `src/lsp/analysis_engine.ml` and four stale test
files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) were deleted. The dead-code section below
reflects the pre-cleanup state for historical context.

## Dead Code

### Stale Test Files

4 `.ml` files in `test/` are not referenced by any `dune` file:

| File | Lines | Notes |
|------|-------|-------|
| `test/debug_parse.ml` | ~50 | Ad-hoc parse debugging script |
| `test/test_paren_lexer.ml` | ~30 | Parenthesization lexer experiment |
| `test/test_parser_fix.ml` | ~40 | Parser fix verification |
| `test/trace_parser.ml` | ~60 | Parser trace output |

Additionally, 6 compiled `(executable)` targets in `test/dune` exist as debug tools
that never run automatically (`debug_lexer`, `test_lexer_debug`, `test_parser_debug`,
`test_parser_raw`, `test_with_all_divisions`, `test_level88_debug`). These compile
but are not `(test)` stanzas — they require manual invocation.

**Recommendation:** Delete the 4 stale files. Convert useful debug executables to
proper `(test)` stanzas or delete if superseded.

### LSP Analysis Engine Dead Code

`src/lsp/analysis_engine.ml` (279 lines) references non-existent type constructors
(TInt, TBool, EVar, EInt, SLet, etc.) — remnants of a failed refactoring. The module
compiles but these code paths are unreachable. Should be rewritten or deleted.

---

## Resolved Dead Code

Previously identified dead code has been cleaned up:

| Item | Resolution |
|------|-----------|
| Abandoned CPS variants (transform_fixed/refactored/loc, cps_ast_loc) ~1,384 lines | Deleted |
| Sourcemap viz proliferation (6 variants → 1) ~1,853 lines | Consolidated to single `sourcemap_viz.ml` |
| Parser dead files (parse_enhanced.ml, error_report_enhanced.mli) | Deleted |

---

## Global Mutable State

### Counter State (CPS/UPLC Name Generation)

| Location | Variable | Type | Purpose |
|----------|----------|------|---------|
| `cps_ast.ml` | `fresh_var_counter` | `ref int` | Generate unique CPS variable names |
| `cps_ast.ml` | `loop_counter` | `ref int` | Generate unique loop identifiers |
| `cps_ast.ml` | `fresh_cont_counter` | `ref int` | Generate unique continuation names |
| `uplc_ast.ml` | `name_counter` | `ref int` | Generate unique UPLC names |
| `codegen_textual.ml` | `counter` | `ref int` | Local counter for codegen |
| `transform_utils.ml` | `var_counter` | `ref int` | Transform utility counter |
| `statement_locations.ml` | `counter` | `ref int` | Location tracking counter |
| `span_tree_enhanced.ml` | `span_counter` | `ref int` | Span ID generation |

**Status:** All 8 counters are reset at pipeline start (Phase 1.2 fix). Deterministic
across runs within a single process invocation.

**Ideal fix:** Thread a counter through function parameters or use a state monad.
Current reset approach is acceptable for correctness but fragile if new compilation
entry points are added without remembering to call reset.

### Acceptable Mutable State

- **CLI Arguments** (`cli_args.ml`) — 16 `ref` variables, standard OCaml `Arg` pattern
- **LSP Server State** (`cabol_lsp_server.ml`, `lsp_state.ml`) — inherent to LSP protocol
- **Optimization Statistics** (`cps/optimize.ml`) — diagnostic counters, intentional
- **Source Map Builders** (`source_map_v3.ml`, `position_tracker.ml`, `span_final_complete.ml`) —
  performance-justified incremental building

---

## Design Issues

### DEBT-D1: Monolithic CPS Transform (Mostly Addressed)

`transform.ml` was 1,492 lines; trimmed in steps to:
- `transform_expr.ml` (698 lines) — expression/condition transformations
- `transform_validate.ml` (787 lines) — VALIDATE/ASSERT/INSPECT transformations
- `transform_context.ml` (112 lines) — V3 ScriptContext role assignment
- `transform_perform.ml` (333 lines, 2026-05-15) — PERFORM stmt + paragraph
  markers + loop accumulator helpers. Takes `transform_stmts` as a callback so
  it lives outside the main mutual recursion group.
- `transform_evaluate.ml` (120 lines, 2026-05-15) — EVALUATE / WHEN dispatch.
  Same callback approach.

`transform.ml` itself is now 1,025 lines — at the boundary of the
1,000-line guideline. Remaining responsibilities: STRING / UNSTRING,
SET, SEARCH, CALL, MOVE CORRESPONDING, ON SIZE ERROR wrapping,
DATA / PROCEDURE / V3 preamble assembly. Further extraction
(SEARCH, V3 preamble) is feasible but each carries its own callback
plumbing.

### DEBT-D2: Missing Desugaring Stage

No explicit desugaring pass between parsing and CPS transformation. The CPS
transform directly handles comparison operator normalization, VALIDATE SIGNATURE
loop expansion, SEARCH expansion, and complex statement lowering.

A separate desugaring pass would simplify the CPS transform and allow inter-stage
validation, but is a major refactor with low immediate value.

### DEBT-D3: cps_ast.ml Mixed Concerns (Resolved 2026-05-18)

The original concern was "types + counters + constructors +
utilities all in one module". The audit revealed the
non-types content was largely DEAD:

- `fresh_var` / `fresh_cont` + counters + `var_names` /
  `loop_var_names` pools — never called externally (every fresh
  name in the pipeline flows through `Transform_utils.fresh_var`).
- `is_value`, `free_vars`, `bound_vars_pattern`, `subst` — zero
  callers anywhere in the source tree.
- `reset_fresh_vars` / `reset_fresh_conts` — called by
  `cabol.ml`'s `reset_all_counters` and `transform.ml`'s
  `transform_program`, but reset counters that were never
  incremented (the dead fresh-name pool).

Removed ~140 lines of dead code from `cps_ast.ml` and the
corresponding declarations from the `.mli`. `cps_ast.ml` now
holds only types and smart constructors — its intended
responsibility. No new modules created; the "split into
cps_names.ml / cps_builders.ml" recommendation became moot
once the dead-code chain was removed.

### DEBT-D5: Inter-Stage Validation (Partial — 2026-05-18)

Three stages of validation now run between the major compilation
phases:

- Post-parse semantic validation (`validator.ml`).
- **CPS well-formedness (`cps_validator.ml`, NEW)** — runs after
  CPS transform + optimize, before UPLC codegen. Reports free
  TVar references with the original CABOL identifier in scope.
  Lambda-builtin pattern (`TApp (TValue (VBuiltin "lambda"),
  [TVar param; body])`) is handled correctly so the lambda
  parameter binds the body.
- Structural validation against UPLC before UPLC-level
  optimization (`structural_validator.ml`).

Deliberately NOT checked in CPS: free continuations
(`TContApp k _`, `TPrimApp _ _ k`). The UPLC codegen for
`TPrimApp` has a documented fallback that silently returns the
primop result when the continuation label isn't in scope — the
optimizer relies on this to drop labels for primops whose
results are immediately consumed. `cps_validator.free_conts` is
implemented but the live `validate_program` doesn't invoke it.

Still missing: a primop-desugaring check (would catch PGt /
PGte / PNeq if they ever re-appear — currently can't happen since
those constructors were removed from the type entirely) and a
field-analysis coverage check.

---

## Resolved Design Issues

| Issue | Resolution |
|-------|-----------|
| DEBT-D4: Hardcoded TSelect fallback (specific field-name → index) | Replaced with a compilation error when field analysis can't resolve a path; commit `a0aa34d` (2026-02). DEBT.md tracker was stale; cleaned up 2026-05-17. |
| DEBT-D6: Suppressed OCaml warnings (-w -32-27-26-33-36) | All warnings re-enabled and fixed |
| DEBT-D7: Scattered test files | Consolidated to test/ with dune integration |

---

## Duplication

### Location Tracking (Resolved 2026-05-17)

Five modules used to coexist for location tracking. An audit showed
the chain was dead end-to-end except for the live
`Add_locations_enhanced` consumer used by `cabol.ml`,
`batch_compile.ml`, and `span_final_complete.ml`:

- `loc_wrapper.ml` (17 lines) — only referenced by `cps_loc_ast.ml`.
- `cps_loc_ast.ml` + `.mli` (103 lines) — only referenced by
  `add_locations.ml`.
- `add_locations.ml` + `.mli` (203 lines) — only referenced by
  `statement_locations.ml`.
- `statement_locations.ml` + `.mli` (186 lines) — neither
  `collect_statement_locations` nor `collect_all_locations` had
  external callers; the only external touchpoint was
  `Statement_locations.reset_statement_counter ()` in
  `cabol.ml`'s `reset_all_counters`, which reset a counter
  consumed only by the dead `fresh_stmt_id`.

Net: ~509 lines of dead OCaml deleted, plus 4 module entries
removed from `src/cps/dune` and one stale counter-reset call
removed from `cabol.ml`. `Add_locations_enhanced` is now the
sole location-tracking module, with `build_enhanced_loc_map`
and `build_split_loc_map` covering both legacy callers and the
GAP-L10 use-site/decl split.

### Pretty Printer (Resolved 2026-05-18)

`uplc_pp_compact.ml` reimplemented the entire builtin-type / data /
constant / term / program walk on a [Buffer]-only path to avoid the
[Format] machinery's wrap behaviour. Replaced with a single
`Uplc_pp.string_of_program_compact` entry point that reuses the
existing [Format]-based printer with margin and max_indent both
pegged to ~10^9 — every `@[<hv N>]` box stays horizontal regardless
of nesting depth.

Output differs slightly from the old form (multi-arg `[f x y z]`
applications instead of binary `[[[f x] y] z]` nesting), which is
equivalent in UPLC semantics and accepted by pluc; net byte count
is marginally smaller. All integration / O3 / sourcemap-golden /
blueprint / bench-check tests pass unchanged.

Deleted `src/uplc/uplc_pp_compact.ml` (154 lines) and its `dune`
entry. Net: ~154 lines removed; no `.mli` to drop (none ever
existed).
