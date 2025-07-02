# Sourcemap Test Inventory

This document lists all available CABOL → UPLC compilation examples with sourcemaps that can be used for creating golden tests.

## Complete Test Sets (48 files)

Each entry below has:
- `.cabol` source file
- `.uplc` compiled output
- `.uplc.map` sourcemap

### Simple Tests (Good for initial golden tests)

1. **test/contracts/tiny** - Minimal contract with just REJECT
2. **test/contracts/always_accept** - Simple ACCEPT statement
3. **test/contracts/simple** - Basic contract structure
4. **test/minimal_test** - Minimal functionality test
5. **test/minimal_working** - Another minimal example

### Arithmetic and Computation Tests

6. **test/contracts/arithmetic_check** - Basic arithmetic operations
7. **test/contracts/arithmetic_proper** - More complex arithmetic
8. **test/contracts/optimize_test** - Tests for optimizer

### Control Flow Tests

9. **test/contracts/loop_test** - PERFORM loops
10. **test/contracts/simple_loop** - Simple loop structure
11. **test/search_test** - SEARCH statement
12. **test/set_test** - SET statement variations
13. **test/simple_set_test** - Basic SET operations

### Data Structure Tests

14. **test/contracts/array_test** - Array operations
15. **test/contracts/simple_array** - Basic array handling
16. **test/contracts/many_vars** - Multiple variables
17. **test/contracts/source_vars** - Variable source tracking
18. **test/test_field_destructure** - Field destructuring
19. **test/test_nested_of** - Nested OF qualifiers
20. **test/test_array_assign** - Array assignment
21. **test_flat_group** - Flat group structures
22. **test_indentation** - Indentation handling
23. **test/redefines_test** - REDEFINES clause

### Blockchain-Specific Tests

24. **test/contracts/test_stake_types** - Stake credential types
25. **test/contracts/time_validation_test** - Time validation
26. **test/contracts/multisig_simple** - Simple multisig
27. **test/test_time_before** - Time before validation
28. **examples/test_blockchain_types** - Blockchain type usage

### Feature Tests

29. **test/contracts/test_copy_suppressing** - COPY with SUPPRESSING
30. **test/contracts/test_simple_accept** - Simple accept logic
31. **test/test_custom_linkage** - Custom linkage sections
32. **test/debug_specific** - Specific debug scenarios

### Complex Examples

33. **examples/aiken/fortuna** - Aiken Fortuna example
34. **test/contracts/vesting** - Vesting contract
35. **test/vesting_flat** - Flat vesting structure

## Sourcemap Format

Current sourcemaps use standard v3 format:
```json
{
  "version": 3,
  "file": "<output-file>",
  "sourceRoot": "",
  "sources": ["<source-file>"],
  "names": ["<identifiers>"],
  "mappings": "<base64-vlq-encoded-mappings>"
}
```

## Recommended Golden Test Creation Order

1. Start with **tiny** - simplest possible mapping
2. Move to **always_accept** and **simple** - basic statements
3. Add **arithmetic_check** - expressions and operators
4. Include **array_test** - data structures
5. Test **loop_test** - control flow
6. Verify **test_copy_suppressing** - preprocessor directives
7. Complex case: **multisig_simple** - real-world pattern

## Usage

To create golden tests:
1. Take the .cabol source file
2. Take the .uplc compiled output
3. Manually adjust the .uplc.map to have correct mappings
4. Use the adjusted sourcemap as the golden test expectation

## Notes

- Some older sourcemaps may have incorrect mappings
- The "names" array should include all identifiers from source
- Mappings should accurately track source positions to UPLC positions
- Consider both line and column mappings