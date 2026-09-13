# CABOL Example Contracts Documentation

This document provides an overview of the example CABOL contracts that successfully compile to UPLC.

## Basic Contracts

### 1. Always Accept (`test/contracts/always_accept.cabol`)
**Purpose**: The simplest possible validator that always accepts any transaction.

**Key Features**:
- Minimal contract structure
- Always returns success (ACCEPT)
- Useful as a baseline test

**UPLC Output** (abbreviated; compiled at 2026-09 with the V3 ScriptContext-decoding preamble, version 1.1.0):
```
(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_1177
     [(lam v3_ctx_tag_1178
        [(lam v3_shape_tag_equal_74_1179
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_74_1179
  … (v3 ScriptContext preamble continues; full output in the compiled .uplc)
    [(builtin unConstrData) ctx_0]]))
```

### 2. Minimal Reject (`test/contracts/minimal.cabol`)
**Purpose**: A minimal validator that always rejects transactions.

**Key Features**:
- Always fails with REJECT
- Tests error handling
- Demonstrates rejection flow

**UPLC Output** (abbreviated; V3 preamble, version 1.1.0):
```
(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_1177
     [(lam v3_ctx_tag_1178
        [(lam v3_shape_tag_equal_74_1179
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_74_1179
  … (v3 ScriptContext preamble continues; full output in the compiled .uplc)
    [(builtin unConstrData) ctx_0]]))
```

## Arithmetic Contracts

### 3. Arithmetic Check (`test/contracts/arithmetic_check.cabol`)
**Purpose**: Validates arithmetic calculations between datum fields.

**Key Features**:
- Addition of two numbers
- Comparison with expected result
- Demonstrates basic arithmetic operations

**Contract Logic**:
```cobol
IF NUM1 OF CALCULATION-DATUM + NUM2 OF CALCULATION-DATUM = 
   EXPECTED-RESULT OF CALCULATION-DATUM
    ACCEPT
ELSE
    REJECT
END-IF
```

### 4. Arithmetic Proper (`test/contracts/arithmetic_proper.cabol`)
**Purpose**: More complex arithmetic validation with multiple operations.

**Key Features**:
- Multiple arithmetic operations
- Complex conditionals
- Demonstrates operator precedence

## Control Flow Examples

### 5. Simple Loop (`test/contracts/simple_loop.cabol`)
**Purpose**: Demonstrates PERFORM loop functionality.

**Key Features**:
- Loop with counter
- Array-like operations
- Shows iteration patterns

### 6. Loop Test (`test/contracts/loop_test.cabol`)
**Purpose**: Advanced loop testing with VARYING clause.

**Key Features**:
- PERFORM VARYING syntax
- Counter manipulation
- Loop termination conditions

## Data Structure Examples

### 7. Simple Array (`test/contracts/simple_array.cabol`)
**Purpose**: Demonstrates array handling in CABOL.

**Key Features**:
- OCCURS clause for arrays
- Array element access
- Array validation

### 8. Array Test (`test/contracts/array_test.cabol`)
**Purpose**: Complex array operations and validations.

**Key Features**:
- Multi-element arrays
- Array comparison
- Indexed access

## Blockchain-Specific Contracts

### 9. Fortuna (`examples/aiken/fortuna.cabol`)
**Purpose**: Simplified proof-of-work style mining contract.

**Key Features**:
- Nonce validation
- Mining state management
- Demonstrates blockchain concepts

**Contract Structure**:
```cobol
01 FORTUNA-DATUM.
   05 BLOCK-NUMBER     PIC 9(10).
   05 CURRENT-DIFFICULTY PIC 9(2).
   05 NONCE            PIC X(32).

01 FORTUNA-REDEEMER.
   05 NEW-NONCE        PIC X(32).
   05 PROOF            PIC X(32).
```

### 10. Time Validation (`test/contracts/time_validation_test.cabol`)
**Purpose**: Validates transaction time ranges.

**Key Features**:
- Time range validation
- BEFORE/AFTER operators
- Transaction validity period checks

## Advanced Features

### 11. Optimize Test (`test/contracts/optimize_test.cabol`)
**Purpose**: Tests compiler optimization features.

**Key Features**:
- Complex expressions for optimization
- Dead code scenarios
- Performance testing baseline

### 12. Source Variables (`test/contracts/source_vars.cabol`)
**Purpose**: Tests variable tracking and source mapping.

**Key Features**:
- Multiple variable declarations
- Variable scope testing
- Source map generation validation

## Compilation and Testing

All example contracts can be compiled using:
```bash
./cabol compile <contract_file> -o <output_file> --source-map
```

This generates:
- `.uplc` - The compiled UPLC code
- `.uplc.map` - Source map for debugging

## Contract Patterns

### Common Structure
Most CABOL contracts follow this pattern:
1. IDENTIFICATION DIVISION - Contract metadata
2. DATA DIVISION - Data structures
   - WORKING-STORAGE SECTION - Internal variables
   - LINKAGE SECTION - External parameters (datum, redeemer, context)
3. PROCEDURE DIVISION - Contract logic

### Best Practices
1. Always define the three standard parameters: DATUM, REDEEMER, SCRIPT-TRANSACTION
2. Use meaningful field names
3. Keep validation logic simple and clear
4. Use REJECT with descriptive error messages
5. Test edge cases thoroughly

## Future Examples

The following patterns are planned but not yet fully supported:
- Nested group items (hierarchical data structures)
- SEARCH statement (table lookups)
- Complex CALL statements
- Multi-dimensional arrays

These will be added as the compiler capabilities expand.