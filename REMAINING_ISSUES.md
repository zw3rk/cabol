# CABOL Remaining Issues Documentation

## Summary After Fixes

- Total files: ~100
- Successfully compiling: ~48 (48%)
- Failed: ~52 (52%)

## Categories of Remaining Issues

### 1. Nested Level Numbers (Group Items) - ~35 files

These files use COBOL's hierarchical data structures with nested level numbers that our parser doesn't support.

#### Example Pattern:
```cobol
01 EMPLOYEE.
   05 PERSONAL-INFO.
      10 FIRST-NAME PIC X(30).
      10 LAST-NAME PIC X(30).
```

#### Affected Files:
- examples/test_nested_fields.cabol (deep nesting: 05->10->15->20)
- test_group_items.cabol
- test_hierarchy_simple.cabol
- Most pluts/plutustx/scalus examples
- Many test contracts

#### Design Decision Needed:
1. **Option A**: Keep current flat parser + hierarchy builder approach
   - Pros: Simpler parser, already implemented
   - Cons: Non-standard COBOL syntax
   
2. **Option B**: Enhance parser to support nested levels
   - Pros: True COBOL compatibility
   - Cons: Complex parser changes, potential conflicts

### 2. Field Access on Array Elements - 3 files

Pattern: `FIELD-NAME OF ARRAY(INDEX)`

#### Affected Files:
- test/simple_search_test.cabol
- test/simple_search_notabs.cabol
- test_move_qual_array.cabol

#### Example:
```cobol
MOVE 5 TO ITEM-VALUE OF ITEM(1)
```

#### Design Decision Needed:
This is complex in functional languages. Options:
1. Keep as unsupported with workarounds
2. Implement complex array update logic
3. Change CABOL design to avoid this pattern

### 3. Missing Features in Examples - ~10 files

Some example files use features or patterns that may need CABOL language adjustments:

#### a) Complex COPY directives
- test/contracts/test_replace_directive.cabol
  - Uses REPLACING directive with complex patterns

#### b) Name clashing
- test/contracts/name_clash_test.cabol
  - Tests edge cases of name resolution

#### c) Advanced PERFORM patterns
- examples/test_simple_perform.cabol
  - PERFORM with multiple paragraphs

### 4. Blockchain-Specific Patterns - ~5 files

Some files expect blockchain-specific features that may need language design:

#### Examples:
- examples/pluts/multisig.cabol - Multi-signature validation
- examples/plutustx/token_minting.cabol - Minting policies
- test/contracts/nft-mint.cabol - NFT minting logic

These might need:
- Special built-in functions
- New statement types
- Modified validation logic

## Recommendations for CABOL Language Design

### 1. Hierarchical Data Structures

**Current Status**: Parser requires flat structure, hierarchy built post-parsing

**Recommendation**: Document this as a CABOL design choice
```cobol
* CABOL style (flat with hierarchy builder):
01 EMPLOYEE.
05 FIRST-NAME PIC X(30).
05 LAST-NAME PIC X(30).
05 EMPLOYEE-ID PIC 9(6).

* Instead of traditional COBOL:
01 EMPLOYEE.
   05 PERSONAL-INFO.
      10 FIRST-NAME PIC X(30).
      10 LAST-NAME PIC X(30).
   05 EMPLOYEE-ID PIC 9(6).
```

### 2. Array Field Updates

**Current Status**: Not supported

**Recommendation**: Provide standard patterns
```cobol
* Instead of:
MOVE 5 TO ITEM-VALUE OF ITEM(1)

* Use:
01 TEMP-ITEM.
   05 TEMP-VALUE PIC 9.
MOVE ITEM(1) TO TEMP-ITEM
MOVE 5 TO TEMP-VALUE
MOVE TEMP-ITEM TO ITEM(1)
```

### 3. Blockchain Operations

**Recommendation**: Add CABOL-specific statements
```cobol
* For signature validation:
VALIDATE SIGNATURE signer-pkh WITH message RETURNING result

* For token operations:
VALIDATE MINTED-VALUE policy-id asset-name amount

* For time operations:
VALIDATE TIME-RANGE AFTER deadline
```

### 4. Simplified COPY

**Recommendation**: Support only basic COPY without REPLACING
```cobol
COPY "common/types.cpy"
```

## Quick Wins

1. **Document flat structure requirement** - Explains ~35 failures
2. **Provide array update patterns** - Addresses 3 failures  
3. **Add blockchain-specific examples** - Shows proper CABOL style
4. **Simplify test cases** - Remove unsupported features

## Language Evolution

CABOL should be "COBOL-inspired" rather than "COBOL-compatible":
- Simpler, more regular syntax
- Blockchain-native operations
- Functional programming friendly
- Clear compilation to UPLC

This positions CABOL as a domain-specific language for Cardano smart contracts, not a general-purpose COBOL implementation.