# CABOL Codebase Cleanup Plan

## Overview

This document provides a detailed, step-by-step plan to clean up the CABOL codebase based on the comprehensive analysis performed. The plan is organized into phases that can be executed sequentially to minimize risk and ensure proper testing at each stage.

## Phase 1: Fix Critical Parser Issues (Days 1-2)

### 1.1 Fix PIC Clause Parsing

**Goal**: Enable proper parsing of COBOL picture clauses like `PIC 9(10)` and `PIC X(30)`.

**Steps**:

1. **Modify lexer to handle picture strings** (`src/lexer/lexer.mll`):
   ```ocaml
   (* Add new lexer state *)
   let picture_mode = ref false
   
   (* Add rule to detect PIC/PICTURE keyword *)
   | "PIC" | "PICTURE" 
     { picture_mode := true; PIC }
   
   (* Add special handling for picture strings *)
   | ['0'-'9' 'A' 'B' 'P' 'S' 'V' 'X' 'Z' '9']+ '(' ['0'-'9']+ ')' as pic_str
     when !picture_mode
     { picture_mode := false; PICTURE_STRING pic_str }
   ```

2. **Update parser to accept PICTURE_STRING** (`src/parser/parser.mly`):
   ```ocaml
   picture_clause:
     | PIC ps = PICTURE_STRING { Picture ps }
     | PICTURE ps = PICTURE_STRING { Picture ps }
   ```

3. **Add comprehensive picture string patterns**:
   - Support for `X(n)`, `9(n)`, `A(n)`, `Z(n)`
   - Mixed patterns: `999-99-9999`, `$$$,$$9.99`
   - Decimal patterns: `9(5)V99`, `S9(4)V9(2)`

4. **Test all failing contracts**:
   ```bash
   make test-parser
   make test-contracts
   ```

### 1.2 Fix Level 88 Support

**Goal**: Properly implement COBOL Level 88 condition names.

**Steps**:

1. **Add Level88 to AST** (`src/common/ast.ml`):
   ```ocaml
   type level_number =
     | Level01 | Level03 | Level05 | Level07 | Level10
     | Level66 | Level77 | Level78 | Level88
   ```

2. **Update parser for Level 88** (`src/parser/parser.mly`):
   ```ocaml
   level_number:
     | LEVEL88 { Level88 }
   ```

3. **Update field analysis** (`src/cps/field_analysis.ml`):
   - Remove dead code checking for non-existent Level88
   - Update pattern matching to handle new variant

## Phase 2: Clean Up UPLC Directory (Days 3-4)

### 2.1 Identify and Remove Dead Code

**Goal**: Remove ~70% of unused code in src/uplc/.

**Steps**:

1. **Keep only these files**:
   - `uplc_ast.ml` - Main AST definition
   - `uplc_pp.ml` - Standard pretty printer
   - `uplc_pp_compact.ml` - Compact pretty printer
   - `codegen.ml` - Main code generation
   - `codegen_textual.ml` - Textual code generation
   - `optimize.ml` - Optimization passes
   - `span_final_complete.ml` - Source mapping
   - `source_map_v3.ml` - Source map generation
   - `dune` - Build configuration

2. **Delete these files**:
   ```bash
   # Pretty printer variants
   rm src/uplc/uplc_pp_with_locs.ml
   rm src/uplc/uplc_pp_with_locs_v2.ml
   rm src/uplc/uplc_pp_comprehensive.ml
   rm src/uplc/uplc_pp_enhanced.ml
   rm src/uplc/uplc_pp_final.ml
   rm src/uplc/uplc_pp_complete.ml
   rm src/uplc/uplc_pp_span_based.ml
   
   # Span/source map variants
   rm src/uplc/span_codegen.ml
   rm src/uplc/span_codegen_enhanced.ml
   rm src/uplc/span_codegen_final.ml
   rm src/uplc/span_tree.ml
   rm src/uplc/span_tree_enhanced.ml
   rm src/uplc/span_flatten_stack.ml
   rm src/uplc/span_flatten_with_resets.ml
   rm src/uplc/source_map_gen.ml
   rm src/uplc/source_map_with_resets.ml
   
   # Duplicate AST definitions
   rm src/uplc/uplc_ast_loc.ml
   rm src/uplc/uplc_loc_ast.ml
   ```

3. **Update imports** in remaining files to use consolidated modules

4. **Update dune file** to remove references to deleted modules

### 2.2 Consolidate AST Definitions

**Goal**: Single, clean AST definition with optional locations.

**Steps**:

1. **Merge location tracking into main AST** (`src/uplc/uplc_ast.ml`):
   ```ocaml
   type location = {
     start_pos : Lexing.position;
     end_pos : Lexing.position;
   }
   
   type 'a with_loc = {
     node : 'a;
     loc : location option;
   }
   ```

2. **Update all AST constructors** to use unified approach

3. **Fix compilation errors** in dependent modules

## Phase 3: Fix Test Infrastructure (Days 5-6)

### 3.1 Clean Up Test Files

**Goal**: Organize test files properly and fix build configuration.

**Steps**:

1. **Move test artifacts from root**:
   ```bash
   mkdir -p test/artifacts
   mv _test*.cabol test/artifacts/
   mv _test*.uplc test/artifacts/
   mv test_*.cmi test/artifacts/
   mv test_*.cmo test/artifacts/
   ```

2. **Fix dune configuration** (`test/dune`):
   - Remove references to missing .ml files
   - Add proper module declarations
   - Enable disabled tests

3. **Clean up duplicate test files**:
   ```bash
   # Remove shell script tests (replaced by dune tests)
   rm test_lex_simple.sh
   rm test_lsp.sh
   ```

### 3.2 Add Missing Test Implementations

**Goal**: Complete test infrastructure.

**Steps**:

1. **Create missing implementations**:
   - `test/unit/test_lexer.ml` (if .mli exists)
   - `test/unit/test_parser_detailed.ml` (if .mli exists)

2. **Add unit tests for**:
   - Preprocessor module
   - CPS transformation
   - UPLC code generation
   - Field analysis

3. **Set up test categories**:
   ```ocaml
   (* test/dune *)
   (tests
    (names test_lexer test_parser test_cps test_uplc)
    (package cabol)
    (libraries cabol ounit2))
   ```

## Phase 4: Remove Code Duplication (Days 7-8)

### 4.1 AST Cleanup

**Goal**: Remove duplicate type definitions and functions.

**Steps**:

1. **Remove Computational5** (`src/common/ast.ml`):
   ```ocaml
   (* Delete *)
   | Computational5
   
   (* Keep only *)
   | Comp5
   ```

2. **Consolidate string conversion**:
   - Keep `string_of_*` functions in ast.ml
   - Remove duplicate `show_*` functions in ast_pp.ml
   - Update ast_pp.ml to import from ast.ml

3. **Standardize blockchain type strings**:
   ```ocaml
   let string_of_blockchain_usage = function
     | PolicyId -> "POLICY-ID"
     | AssetName -> "ASSET-NAME"
     | TxHash -> "TX-HASH"
     | Lovelace -> "LOVELACE"  (* Change to "ADA-AMOUNT" for consistency *)
   ```

### 4.2 CPS Transform Refactoring

**Goal**: Extract common patterns and reduce duplication.

**Steps**:

1. **Create utility module** (`src/cps/cps_utils.ml`):
   ```ocaml
   module ListOps = struct
     let contains item list = List.mem item list
     let count_occurrences item list = 
       List.fold_left (fun acc x -> if x = item then acc + 1 else acc) 0 list
   end
   ```

2. **Extract field resolution logic**:
   ```ocaml
   module FieldResolver = struct
     let resolve_field_path field_path context = ...
     let find_field_in_record field_name record = ...
   end
   ```

3. **Break up large functions**:
   - Split `transform_statement` (300+ lines) into smaller functions
   - Extract condition transformation logic
   - Separate arithmetic operation handling

## Phase 5: Improve Performance (Days 9-10)

### 5.1 Preprocessor Optimization

**Goal**: Reduce file I/O and improve text processing performance.

**Steps**:

1. **Add copybook cache** (`src/preprocessor/preprocessor.ml`):
   ```ocaml
   module CopybookCache = Map.Make(String)
   let copybook_cache = ref CopybookCache.empty
   
   let read_copybook_cached filename =
     match CopybookCache.find_opt filename !copybook_cache with
     | Some content -> content
     | None ->
         let content = read_copybook filename in
         copybook_cache := CopybookCache.add filename content !copybook_cache;
         content
   ```

2. **Pre-compile regexes**:
   ```ocaml
   let copy_stmt_re = 
     lazy (Str.regexp "COPY\\s+\\([A-Za-z0-9-]+\\)\\(?:\\s+REPLACING\\(.*?\\)\\)?\\.")
   
   let get_copy_re () = Lazy.force copy_stmt_re
   ```

3. **Use Buffer for string building**:
   ```ocaml
   let buffer = Buffer.create 1024 in
   Buffer.add_string buffer content;
   (* ... modifications ... *)
   Buffer.contents buffer
   ```

### 5.2 CPS Transform Optimization

**Goal**: Reduce redundant operations and fresh variable generation.

**Steps**:

1. **Add context module** (`src/cps/context.ml`):
   ```ocaml
   type t = {
     fields : field_info StringMap.t;
     fresh_counter : int ref;
     mutable generated_vars : string list;
   }
   ```

2. **Cache field lookups**:
   ```ocaml
   let field_cache = Hashtbl.create 100
   let lookup_field_cached name context =
     match Hashtbl.find_opt field_cache name with
     | Some result -> result
     | None ->
         let result = lookup_field name context in
         Hashtbl.add field_cache name result;
         result
   ```

3. **Minimize fresh variable generation**:
   - Reuse variables where possible
   - Track usage to enable reuse
   - Generate names only when needed

## Phase 6: Add Missing COBOL Features (Days 11-12)

### 6.1 Lexer and Parser Extensions

**Goal**: Support more COBOL constructs.

**Steps**:

1. **Add missing keywords** (`src/lexer/lexer.mll`):
   ```ocaml
   | "STRING" -> STRING
   | "UNSTRING" -> UNSTRING
   | "CALL" -> CALL
   | "INITIALIZE" -> INITIALIZE
   | "GIVING" -> GIVING
   | "ROUNDED" -> ROUNDED
   | "FALSE" -> FALSE  (* Currently missing *)
   ```

2. **Add level number support** (`src/parser/parser.mly`):
   ```ocaml
   level_number:
     | n = INTEGER_LITERAL 
       { match n with
         | 1 -> Level01
         | n when n >= 2 && n <= 49 -> LevelN n
         | 66 -> Level66
         | 77 -> Level77
         | 78 -> Level78
         | 88 -> Level88
         | _ -> error "Invalid level number" }
   ```

3. **Extend OCCURS clause**:
   ```ocaml
   occurs_clause:
     | OCCURS n = INTEGER_LITERAL TIMES
       { Occurs (n, None, None) }
     | OCCURS n = INTEGER_LITERAL TO m = INTEGER_LITERAL TIMES 
       DEPENDING ON id = IDENTIFIER
       { OccursDepending (n, m, id) }
   ```

## Phase 7: Infrastructure Improvements (Days 13-14)

### 7.1 Development Environment

**Goal**: Clean up project structure and tooling.

**Steps**:

1. **Consolidate VSCode extensions**:
   ```bash
   rm -rf vscode-extension/
   # Keep only editors/vscode/
   ```

2. **Update .gitignore**:
   ```
   _build/
   *.cmi
   *.cmo
   *.cmx
   .merlin
   _opam/
   test/artifacts/
   ```

3. **Add Makefile targets**:
   ```makefile
   .PHONY: clean-artifacts
   clean-artifacts:
   	find . -name "*.cmi" -o -name "*.cmo" -o -name "*.cmx" | xargs rm -f
   	rm -f _test*.cabol _test*.uplc
   ```

### 7.2 CI/CD Setup

**Goal**: Automated testing and quality checks.

**Steps**:

1. **Create GitHub Actions workflow** (`.github/workflows/ci.yml`):
   ```yaml
   name: CI
   on: [push, pull_request]
   jobs:
     test:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - uses: cachix/install-nix-action@v22
         - run: nix develop --command make test
   ```

2. **Add code quality checks**:
   ```yaml
   - run: nix develop --command make format-check
   - run: nix develop --command make lint
   ```

## Phase 8: Documentation and Finalization (Day 15)

### 8.1 Update Documentation

**Goal**: Ensure documentation reflects changes.

**Steps**:

1. **Update CLAUDE.md** with new architecture
2. **Document supported COBOL subset**
3. **Add developer guide for contributions**
4. **Update README with build/test instructions**

### 8.2 Final Testing and Validation

**Goal**: Ensure all changes work correctly.

**Steps**:

1. **Run full test suite**:
   ```bash
   make clean
   make test
   make test-contracts
   ```

2. **Test example contracts**:
   ```bash
   for f in examples/*.cabol; do
     ./cabol compile "$f" || echo "Failed: $f"
   done
   ```

3. **Performance benchmarks**:
   - Compare compilation times before/after
   - Measure memory usage
   - Check output size

## Risk Mitigation

1. **Create backups** before major deletions:
   ```bash
   git checkout -b cleanup-backup
   tar -czf uplc-backup.tar.gz src/uplc/
   ```

2. **Test after each phase** to catch regressions early

3. **Keep experimental code** in a separate branch if it contains useful ideas

4. **Document decisions** for future reference

## Success Metrics

- All 21 test contracts compile successfully
- Codebase reduced by 40-50% in size
- No performance regressions
- All tests pass
- Clean build with no warnings

## Timeline Summary

- **Week 1**: Fix critical issues (Phases 1-3)
- **Week 2**: Code cleanup and optimization (Phases 4-5)
- **Week 3**: Features and infrastructure (Phases 6-8)

Total effort: 15 working days (3 weeks)