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

### DEBT-D1: Monolithic CPS Transform (Partially Addressed)

`transform.ml` was 1,492 lines; now 1,174 lines after extracting:
- `transform_expr.ml` (368 lines) — expression/condition transformations
- `transform_validate.ml` (650 lines) — VALIDATE/ASSERT/INSPECT transformations
- `transform_context.ml` (92 lines) — V3 ScriptContext role assignment

Total CPS transform logic: 2,284 lines across 4 modules. The main module is now
within the 1,000-line guideline target but still handles many statement types.

**Recommendation:** Further extraction of PERFORM/loop logic and EVALUATE logic
into dedicated modules would improve navigability.

### DEBT-D2: Missing Desugaring Stage

No explicit desugaring pass between parsing and CPS transformation. The CPS
transform directly handles comparison operator normalization, VALIDATE SIGNATURE
loop expansion, SEARCH expansion, and complex statement lowering.

A separate desugaring pass would simplify the CPS transform and allow inter-stage
validation, but is a major refactor with low immediate value.

### DEBT-D3: cps_ast.ml Has Mixed Concerns

`cps_ast.ml` contains type definitions, global mutable counters, smart constructors,
and utility functions. Ideally: types in `cps_ast.ml`, name generation in
`cps_names.ml`, constructors in `cps_builders.ml`.

### DEBT-D4: Hardcoded TSelect Fallback

`generate_term` in `codegen_textual.ml` has a fallback for TSelect that maps
specific field names to hardcoded indices. Creates a maintenance trap for new
contracts with different field names.

### DEBT-D5: No Inter-Stage Validation

No assertions between compilation stages except:
- Post-parse semantic validation (`validator.ml`) — integrated
- Structural validation before UPLC optimization (`structural_validator.ml`) — integrated

Missing: CPS well-formedness check, primop desugaring check, field analysis
coverage check.

---

## Resolved Design Issues

| Issue | Resolution |
|-------|-----------|
| DEBT-D6: Suppressed OCaml warnings (-w -32-27-26-33-36) | All warnings re-enabled and fixed |
| DEBT-D7: Scattered test files | Consolidated to test/ with dune integration |

---

## Duplication

### Location Tracking

Three compiled approaches coexist:
1. `add_locations.ml` + `cps_loc_ast.ml` — post-hoc location annotation
2. `add_locations_enhanced.ml` — enhanced version
3. `statement_locations.ml` — statement-level tracking

`transform_loc.ml` + `cps_ast_loc.ml` (dead inline variant) have been deleted.
The remaining three should be consolidated into a single approach.

### Pretty Printer

Two UPLC pretty printers (`uplc_pp.ml` + `uplc_pp_compact.ml`) share significant
code. Both are needed (controlled by `--compact` flag) but could factor out common
logic.
