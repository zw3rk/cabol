# CABOL Technical Debt

> Last updated: 2026-02-20

## Dead Code

Files that exist in the repository but are not compiled into any executable or library.

### Abandoned CPS Variants

| File | Lines | Status | Notes |
|------|-------|--------|-------|
| `src/cps/transform_fixed.ml` | 6 | Not in dune | Single helper function, never imported |
| `src/cps/transform_refactored.ml` | 825 | Not in dune | Complete but abandoned refactoring of transform.ml |
| `src/cps/transform_loc.ml` | 484 | Not in dune | Location-tracking variant, never finished |
| `src/cps/cps_ast_loc.ml` | 69 | Not in dune | Only imported by transform_loc.ml (also dead) |

**Total dead CPS code: ~1,384 lines**

### Sourcemap Visualization Proliferation

Six separate executables for source map visualization are compiled:

| File | Lines | Public Name |
|------|-------|-------------|
| `src/tools/sourcemap_viz.ml` | 676 | `cabol-sourcemap-viz` |
| `src/tools/sourcemap_viz_spans.ml` | 261 | `cabol-sourcemap-viz-spans` |
| `src/tools/sourcemap_viz_enhanced.ml` | 274 | `cabol-sourcemap-viz-enhanced` |
| `src/tools/sourcemap_viz_complete.ml` | 271 | `cabol-sourcemap-viz-complete` |
| `src/tools/sourcemap_viz_enhanced_final.ml` | 447 | `cabol-sourcemap-viz-enhanced-final` |
| `src/tools/sourcemap_viz_final.ml` | 371 | `cabol-sourcemap-viz-final` |

**Recommendation:** Keep only `sourcemap_viz_enhanced_final.ml` (the most complete version), delete the other 5.

**Total redundant viz code: ~1,853 lines**

### Potentially Redundant Location Modules

`add_locations.ml` and `add_locations_enhanced.ml` appear to be two versions of the same functionality. Both are compiled. Need to verify if both are actually used in the pipeline or if one supersedes the other.

---

## Global Mutable State

The project guidelines call for functional/state-free style. The following mutable state exists:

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

**Impact:** These counters make the compiler non-deterministic across runs if not reset. Multiple compilation passes in the same process accumulate counter values.

**Fix:** Thread a counter through function parameters, or use a state monad. At minimum, add reset functions called at compilation start.

### CLI Arguments (Acceptable)

`cli_args.ml` uses 16 `ref` variables for command-line argument parsing via OCaml's `Arg` module. This is standard OCaml practice for CLI tools and is acceptable.

### LSP Server State (Acceptable)

LSP state in `cabol_lsp_server.ml` and `lsp_state.ml` uses mutable fields. This is inherent to the LSP protocol's stateful nature and is acceptable.

### Optimization Statistics

`cps/optimize.ml` has a mutable `stats` record tracking optimization counts. Acceptable for diagnostics but should be documented as intentional.

### Source Map Builders

`source_map_v3.ml`, `position_tracker.ml`, `span_final_complete.ml` use mutable state for incremental building of source maps. This is a performance-justified use of mutability but should be documented.

---

## Design Issues

### DEBT-D1: Monolithic CPS Transform

`transform.ml` is 1,492 lines — the largest file in the codebase. It handles every statement type, expression form, and special construct in a single module. This makes it hard to:
- Navigate and understand the code
- Test individual transformations
- Add new statement types without risk of regressions

**Recommendation:** Split into focused modules:
- `transform_stmt.ml` — statement transformations
- `transform_expr.ml` — expression/condition transformations
- `transform_validate.ml` — VALIDATE/ASSERT transformations
- `transform_inspect.ml` — INSPECT transformations
- `transform.ml` — orchestrator that ties them together

### DEBT-D2: Missing Desugaring Stage

There is no explicit desugaring pass between parsing and CPS transformation. The CPS transform directly handles:
- Comparison operator normalization (PGt → not PLt)
- VALIDATE SIGNATURE loop expansion
- SEARCH expansion
- Complex statement lowering

A separate desugaring pass would:
- Simplify the CPS transform
- Make the intermediate representations more uniform
- Allow validation between stages
- Reduce the risk of GAP-C2 (primops reaching codegen un-desugared)

### DEBT-D3: cps_ast.ml Has Mixed Concerns

`cps_ast.ml` contains:
1. Type definitions (term, value, primop, etc.)
2. Global mutable counters (fresh_var_counter, loop_counter, fresh_cont_counter)
3. Smart constructors (mk_value, mk_var, etc.)
4. Utility functions (fresh_var, fresh_cont, fresh_loop_id)

These should be separated: types in `cps_ast.ml`, name generation in `cps_names.ml`, constructors in `cps_builders.ml`.

### DEBT-D4: Hardcoded TSelect Fallback

The `generate_term` function in `codegen_textual.ml` has a fallback path for TSelect that maps specific field names to hardcoded indices. This was likely added to make specific test contracts work, but creates a maintenance trap where new contracts silently get wrong field indices.

### DEBT-D5: No Inter-Stage Validation

There are no assertions or checks between compilation stages:
- No check that CPS output is well-formed before codegen
- No check that all primops are desugared
- No check that field analysis covers all field accesses
- No check that UPLC is well-typed before output

The `validator.ml` and `structural_validator.ml` modules exist but aren't integrated into the default pipeline.

### DEBT-D6: Suppressed OCaml Warnings

The root `dune` file suppresses 5 warnings globally:

```
(flags (:standard -w -32-27-26-33-36))
```

| Warning | Meaning | Impact |
|---------|---------|--------|
| 32 | Unused value declaration | Hides dead code |
| 27 | Unused variable binding | Hides unused bindings |
| 26 | Unused module binding | Hides unused opens |
| 33 | Unused open | Hides unnecessary opens |
| 36 | Unused exception | Hides dead exceptions |

**Recommendation:** Re-enable these warnings and fix the code, or suppress them per-module where justified.

### DEBT-D7: Scattered Test Files

~15 test/debug `.ml` files at the repository root are not integrated into the test suite:
- `test_features.ml`, `test_phase6.ml`, `test_pic_parsing.ml`
- `test_call_statement.ml`, `test_call_cps.ml`
- `test_redefines.ml`, `test_search.ml`, `test_validation.ml`
- `test_error_demo.ml`, `test_error_ranges.ml`
- `debug_lexer.ml`, `debug_parse.ml`, `trace_parser.ml`
- etc.

These should either be moved into `test/` or deleted if superseded by integration tests.

---

## Duplication

### Location Tracking Duplication

Three separate approaches to CPS location tracking exist:
1. `add_locations.ml` + `cps_loc_ast.ml` — post-hoc location annotation (compiled)
2. `add_locations_enhanced.ml` — enhanced version (compiled)
3. `transform_loc.ml` + `cps_ast_loc.ml` — inline location tracking (dead)
4. `statement_locations.ml` — statement-level tracking (compiled)

This should be consolidated into a single clear approach.

### Error Reporting Duplication

Two error reporting modules:
1. `error_report.ml` (103 lines)
2. `error_report_enhanced.ml` (130 lines)

Both are compiled. Need to verify which is used in the main pipeline.

### Pretty Printer Duplication

Two UPLC pretty printers:
1. `uplc_pp.ml` (198 lines) — standard format
2. `uplc_pp_compact.ml` (153 lines) — compact format

Both are needed (controlled by `--compact` flag), but share significant code that could be factored out.
