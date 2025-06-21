# CABOL Extended Syntax Implementation Plan

## Overview
This plan outlines the implementation of extended CABOL features to support full Cardano smart contract development.

## Phase 1: Parser Extensions (Priority: High)

### 1.1 Multi-dimensional Arrays
- [ ] Update lexer to handle comma in array references
- [ ] Modify parser to support `(idx1, idx2, ...)` syntax
- [ ] Update AST to represent multi-dimensional array access
- [ ] Add tests for array access parsing

### 1.2 Qualified References (OF/IN)
- [ ] Add OF and IN tokens to lexer
- [ ] Extend parser grammar for qualified references
- [ ] Update identifier resolution in AST
- [ ] Add tests for qualified reference parsing

### 1.3 Membership Testing (IN operator)
- [ ] Extend parser to support `operand IN identifier` syntax
- [ ] Update condition AST nodes
- [ ] Add tests for IN operator

### 1.4 TRANSACTION SECTION
- [ ] Add TRANSACTION token to lexer
- [ ] Extend data division parser for transaction section
- [ ] Create comprehensive transaction data structures in AST
- [ ] Add tests for transaction section parsing

## Phase 2: Type System Extensions (Priority: High)

### 2.1 USAGE BINARY Support
- [ ] Add BINARY token to lexer
- [ ] Extend usage clause in parser
- [ ] Add binary type to AST data types
- [ ] Update type checking for binary fields

### 2.2 Extended Level Numbers
- [ ] Add support for level numbers 20, 25
- [ ] Update parser to handle deeper nesting
- [ ] Validate proper hierarchical structure

## Phase 3: Intrinsic Functions (Priority: High)

### 3.1 Function Call Syntax
- [ ] Add FUNCTION keyword to lexer
- [ ] Implement function call parsing
- [ ] Create function AST nodes
- [ ] Add function name validation

### 3.2 Cryptographic Functions
- [ ] Map function names to UPLC builtins
- [ ] Implement SHA2-256, SHA3-256, BLAKE2B-256
- [ ] Implement signature verification functions
- [ ] Add encoding/decoding functions

### 3.3 ByteString Operations
- [ ] Implement APPEND-BYTES, LENGTH-BYTES, SLICE-BYTES
- [ ] Implement EQUALS-BYTES (though = will be preferred)
- [ ] Implement HEX conversion functions

### 3.4 Data Conversion Functions
- [ ] Implement I-DATA, UN-I-DATA for integers
- [ ] Implement B-DATA, UN-B-DATA for bytestrings
- [ ] Implement list operations
- [ ] Implement constructor operations

## Phase 4: CPS Transformation Updates (Priority: Medium)

### 4.1 Multi-dimensional Array Access
- [ ] Transform array(i,j) to nested list access
- [ ] Generate appropriate continuation for array access

### 4.2 Qualified References
- [ ] Resolve field paths in CPS
- [ ] Handle nested record access

### 4.3 Function Calls
- [ ] Transform function calls to primitive operations
- [ ] Handle function arguments in CPS

### 4.4 ByteString Operations
- [ ] Map CABOL operations to CPS primitives
- [ ] Handle USAGE BINARY types in CPS

## Phase 5: UPLC Code Generation (Priority: Medium)

### 5.1 Type-aware Equality
- [ ] Detect operand types for = operator
- [ ] Generate appropriate UPLC equality builtin
- [ ] Handle ByteString equality with equalsByteString

### 5.2 Transaction Data Access
- [ ] Generate proper list traversal for transaction inputs/outputs
- [ ] Handle nested data structures
- [ ] Implement field extraction

### 5.3 Cryptographic Builtins
- [ ] Map CABOL functions to UPLC builtins
- [ ] Handle multi-argument builtins
- [ ] Generate proper error handling

## Phase 6: Testing and Validation (Priority: High)

### 6.1 Parser Tests
- [ ] Test all new syntax additions
- [ ] Test error cases and diagnostics
- [ ] Test complex nested structures

### 6.2 Compilation Tests
- [ ] Test extended contracts compile to valid UPLC
- [ ] Test cryptographic operations
- [ ] Test transaction data access

### 6.3 Example Contracts
- [ ] Update existing examples to use new features
- [ ] Create test contracts for each new feature
- [ ] Validate against Plutus Core specification

## Implementation Order

1. **Week 1-2**: Parser Extensions (Phase 1)
   - Critical for accepting new syntax
   - Foundation for all other features

2. **Week 2-3**: Type System Extensions (Phase 2)
   - Required for proper ByteString handling
   - Enables transaction data structures

3. **Week 3-4**: Intrinsic Functions (Phase 3)
   - Core functionality for crypto operations
   - Essential for real contracts

4. **Week 4-5**: CPS Transformation (Phase 4)
   - Update transformation for new features
   - Ensure correct semantics

5. **Week 5-6**: UPLC Generation (Phase 5)
   - Final code generation
   - Optimization opportunities

6. **Ongoing**: Testing (Phase 6)
   - Continuous throughout implementation
   - Comprehensive test suite

## Key Files to Modify

### Lexer and Parser
- `src/parser/lexer.mll` - Add new tokens
- `src/parser/parser.mly` - Extend grammar
- `src/parser/parse.ml` - Update interface

### AST
- `src/common/ast.ml` - Add new node types
- `src/common/ast.mli` - Update interfaces

### CPS Transformation
- `src/cps/transform.ml` - Handle new constructs
- `src/cps/cps_ast.ml` - Add new primitives

### UPLC Generation
- `src/uplc/codegen.ml` - Generate new builtins
- `src/uplc/codegen_textual.ml` - Textual output

### Type Checking
- Create new module `src/common/types.ml` for type inference
- Track USAGE BINARY fields

## Success Criteria

1. All new syntax parses correctly
2. Extended contracts compile to valid UPLC
3. Cryptographic operations work correctly
4. Transaction data is properly accessible
5. ByteString operations function as expected
6. Type-aware equality works for all types
7. Examples demonstrate all new features

## Risks and Mitigations

1. **Parser Conflicts**: Carefully design grammar to avoid shift/reduce conflicts
2. **Type Ambiguity**: Implement proper type tracking for overloaded operators
3. **UPLC Compatibility**: Ensure all operations map to existing UPLC builtins
4. **Performance**: Optimize generated code for common patterns
5. **Testing Coverage**: Create comprehensive test suite early

## Next Steps

1. Start with lexer modifications for new tokens
2. Extend parser incrementally, testing each addition
3. Update AST structures to support new features
4. Implement CPS transformation for new constructs
5. Generate appropriate UPLC code
6. Create example contracts using new features