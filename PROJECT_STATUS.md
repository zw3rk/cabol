# CABOL Project Status

## Overview
CABOL (Cardano Business Oriented Language) is a COBOL-inspired domain-specific language that compiles to UPLC (Untyped Plutus Core) for the Cardano blockchain.

## Compilation Pipeline
```
CABOL Source → Parser → AST → CPS Transformation → CPS AST → UPLC Compiler → UPLC + Source Maps
```

## Current State (Phase 9)

### Completed Features
- ✅ Complete lexer and parser for core CABOL syntax
- ✅ CPS (Continuation-Passing Style) transformation
- ✅ UPLC code generation with source map support
- ✅ Optimization framework (CPS and UPLC levels)
- ✅ CLI with multiple commands (parse, ast, cps, compile, batch)
- ✅ COPY/REPLACE preprocessor directives
- ✅ Basic arithmetic and control flow
- ✅ Arrays with OCCURS clause
- ✅ PERFORM loops with VARYING
- ✅ VALIDATE TIME-RANGE statements
- ✅ REJECT/ACCEPT/GO-BACK statements
- ✅ Integration test suite
- ✅ Batch compilation mode
- ✅ Source map generation for debugging

### Compilation Statistics
- **Total test files**: 95
- **Successfully compiling**: 33 (35%)
- **Compilation failures**: 62 (65%)

### Main Limitations
1. **Group Items** (~40 files affected)
   - Parser doesn't support nested data structures without PIC clauses
   - Example: Multi-level hierarchical data definitions

2. **SEARCH Statement** (2 files affected)
   - CPS transformation issues with array element destinations
   - MOVE to qualified array fields not implemented

3. **Other Syntax** (~20 files)
   - Various advanced COBOL constructs not yet supported

## Successfully Compiling Examples

### Basic Validators
- `always_accept.cabol` - Always accepts transactions
- `minimal.cabol` - Always rejects transactions
- `test_simple_accept.cabol` - Basic acceptance logic

### Arithmetic & Logic
- `arithmetic_check.cabol` - Field arithmetic validation
- `arithmetic_proper.cabol` - Complex arithmetic expressions

### Control Flow
- `simple_loop.cabol` - Basic PERFORM loops
- `loop_test.cabol` - PERFORM VARYING constructs

### Arrays
- `simple_array.cabol` - Array declarations and access
- `array_test.cabol` - Complex array operations

### Blockchain-Specific
- `fortuna.cabol` - Proof-of-work mining contract
- `time_validation_test.cabol` - Time range validation

## Project Structure
```
cabol/
├── src/
│   ├── parser/        # Lexer and parser
│   ├── cps/          # CPS transformation
│   ├── uplc/         # UPLC code generation
│   └── common/       # Shared AST and utilities
├── test/
│   ├── contracts/    # Test CABOL contracts
│   └── integration/  # Integration test suite
├── examples/         # Example contracts
└── docs/            # Documentation
```

## Building and Testing

### Build
```bash
dune build
```

### Run Compiler

#### Single File Compilation
```bash
./cabol compile <input.cabol> -o <output.uplc> --source-map
```

#### Batch Compilation
```bash
# Compile all .cabol files in a directory
./cabol batch test/contracts --output-dir build/

# With source maps
./cabol batch test/contracts --output-dir build/ --source-map

# With validation (placeholder)
./cabol batch test/contracts --output-dir build/ --validate --verbose
```

### Run Tests
```bash
# Compile all test files
./test_all_contracts.sh

# Run integration tests
cd test/integration && ./test_runner.sh

# Validate UPLC output
./validate_uplc.sh
```

## Performance Measurement
Performance is measured in Cardano execution units (CPU/memory) using the `pluc` tool, not compilation time. The goal is to generate efficient UPLC code that minimizes on-chain resource consumption.

## Next Steps

### High Priority
1. Implement group item syntax in parser (~40 files blocked)
2. Expand test coverage to remaining syntax issues

### Medium Priority
1. Implement watch mode for automatic recompilation
2. Add parallel compilation support for batch mode
3. Complete validation framework implementation

### Low Priority
1. CPS transformation performance optimization (waiting for `pluc`)
2. Additional UPLC optimizations
3. Advanced COBOL features (CALL, complex SEARCH, etc.)

## Related Tools
- `pluc` - Plutus Core interpreter (for performance measurement)
- `gtd` - Task management system (integrated via flake.nix)