# CABOL Architecture

> Last updated: 2026-02-20

## Compilation Pipeline

```
CABOL Source (.cabol)
  │
  ├─ Preprocessor ─── COPY directive expansion, REPLACE processing
  │   (src/preprocessor/preprocessor.ml)
  │
  ├─ Lexer ────────── Token stream generation
  │   (src/parser/lexer.mll — OCamllex)
  │
  ├─ Parser ───────── AST construction
  │   (src/parser/parser.mly — Menhir)
  │
  ├─ Hierarchy ────── COBOL level-number hierarchy building
  │   (src/parser/hierarchy_builder.ml)
  │
  ├─ Validation ───── Semantic checks (naming, data, statements)
  │   (src/validation/validator.ml)
  │
  ├─ CPS Transform ── Continuation-Passing Style conversion
  │   (src/cps/transform.ml)
  │
  ├─ Field Analysis ─ Record field position resolution
  │   (src/cps/field_analysis.ml, field_resolver.ml)
  │
  ├─ CPS Optimize ─── Dead code, constant folding, inlining
  │   (src/cps/optimize.ml)
  │
  ├─ UPLC Codegen ─── CPS → UPLC term generation
  │   (src/uplc/codegen_textual.ml)
  │
  ├─ UPLC Optimize ── Peephole optimizations on UPLC
  │   (src/uplc/optimize.ml)
  │
  ├─ UPLC Validate ── Well-formedness and structural checks
  │   (src/uplc/validator.ml, structural_validator.ml)
  │
  └─ Output ──────── .uplc text + .uplc.map source map
      (src/uplc/uplc_pp.ml, source_map_v3.ml, span_final_complete.ml)
```

## Module Inventory

### Core Libraries

| Library | Directory | Modules | Purpose |
|---------|-----------|---------|---------|
| `cabol.common` | `src/common/` | ast, ast_pp, source_map, type_expansion, optimization_level | Shared types and utilities |
| `cabol.parser` | `src/parser/` | lexer, parser, parse, hierarchy_builder, error_report, error_report_enhanced, syntax_helper | Frontend parsing |
| `cabol.cps` | `src/cps/` | cps_ast, cps_pp, transform, transform_utils, transform_perf, transform_error, optimize, field_analysis, field_resolver, loc_wrapper, cps_loc_ast, add_locations, statement_locations, add_locations_enhanced, redefines_types, redefines_utils | CPS transformation |
| `cabol.uplc` | `src/uplc/` | uplc_ast, uplc_pp, uplc_pp_compact, codegen_textual, list_helpers, position_tracker, named_debruijn, vlq_encoder, source_map_v3, span_final_complete, span_tree_enhanced, span_flatten_stack, optimize, validator, structural_validator | UPLC backend |
| `cabol.validation` | `src/validation/` | validator | Semantic validation |
| `cabol.preprocessor` | `src/preprocessor/` | preprocessor, preprocessor_cache | COPY/REPLACE preprocessing |
| `cabol.lsp` | `src/lsp/` | cabol_lsp_server, lsp_utils, analysis_engine, diagnostics, lsp_protocol, lsp_state, lsp_folding, document_manager | Language server |

### Executables

| Name | Entry Point | Purpose |
|------|-------------|---------|
| `cabol` | `src/cabol.ml` | Main compiler CLI |
| `cabol-lsp` | `src/lsp/cabol_lsp_main.ml` | Language server |
| `cabol-sourcemap-viz` | `src/tools/sourcemap_viz.ml` | Source map visualization |
| (+ 5 more viz variants) | `src/tools/sourcemap_viz_*.ml` | Alternative viz tools |

### Build Dependencies

- **Menhir** (2.1) — parser generator
- **ppx_deriving**, **ppx_sexp_conv**, **ppx_yojson_conv** — derive macros
- **zarith** — arbitrary precision integers
- **ounit2** — testing framework
- **str** — regex/string utilities
- **linol**, **linol-lwt** — LSP framework

## Key Data Structures

### AST (`src/common/ast.ml`)

The source-level AST models COBOL divisions:

- `program` — top-level: identification, data, linkage, procedure divisions
- `data_entry` — hierarchical records with level numbers (01–88)
- `statement` — MOVE, ADD, SUBTRACT, COMPUTE, IF, EVALUATE, PERFORM, SEARCH, STRING, UNSTRING, CALL, VALIDATE, INSPECT, ACCEPT, REJECT, GOBACK, SET, ASSERT, DISPLAY
- `condition` — comparison, combined (AND/OR/NOT), class conditions
- `pic_type` — COBOL PICTURE clause types (numeric, alphanumeric, etc.)
- `blockchain_type` — PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc.

### CPS AST (`src/cps/cps_ast.ml`)

Continuation-passing style IR:

- `term` — TLet, TLetCont, TApp, TContApp, TIf, TSelect, TError, TSwitch, plus values
- `value` — VInt, VBool, VString, VByteString, VUnit, VLambda, VBuiltin, VList, VData, VPair, VRecord
- `primop` — arithmetic (PAdd, PSub, PMul, PDiv, PMod), comparison (PEq, PLt, PLte, PNeq, PGt, PGte), string ops, blockchain ops, list ops, crypto ops
- `program` — entry point term, field positions map, optimization metadata

### UPLC AST (`src/uplc/uplc_ast.ml`)

Target language representation:

- `term` — Var, Lambda, Apply, Force, Delay, Constant, Builtin, Error, Constr, Case
- `constant` — Integer, ByteString, String, Unit, Bool, List, Pair, Data
- `builtin` — all Plutus builtins (AddInteger, EqualsInteger, IfThenElse, HeadList, TailList, UnConstrData, etc.)
- `name` — Name of (string * int) for de Bruijn-compatible naming

## CLI Entry Point (`src/cabol.ml`)

The main compiler supports:

- `compile` — single file compilation (.cabol → .uplc + .uplc.map)
- `batch` — directory batch compilation
- `watch` — file watching (stubbed)
- `lsp` — start language server

Flags: `-o` output, `--source-map`, `--compact`, `--no-optimize`, `-O0`/`-O1`/`-O2`, `--validate`, `-I` copy dirs, `--stdout`, `--verbose`

## Optimization Levels

| Level | CPS Pass | UPLC Pass |
|-------|----------|-----------|
| O0 | None | None |
| O1 | Dead code elimination, constant folding | Force-Delay reduction |
| O2 | O1 + field access optimization, array optimization | O1 + beta reduction, unused binding removal |

## Source Map System

Source maps follow the V3 specification (same as JavaScript):
- VLQ encoding for compact position deltas (`vlq_encoder.ml`)
- Span tracking through codegen (`span_final_complete.ml`, `span_tree_enhanced.ml`)
- Position tracking for UPLC output (`position_tracker.ml`)
- Final assembly in `source_map_v3.ml`

## Data Encoding

Two encoding strategies coexist (see GAPS.md for implications):

1. **Record encoding** — nested pairs via Church encoding for WORKING-STORAGE records
2. **Data encoding** — Plutus `Data` (ConstrData/ListData) for LINKAGE SECTION parameters

Field access uses `HeadList`/`TailList` for list-based access and `FstPair`/`SndPair` for pair-based records. The `field_analysis.ml` module resolves field names to positional indices.
