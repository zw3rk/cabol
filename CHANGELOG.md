# CABOL Changelog

All notable changes to the CABOL language and compiler will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## Phase 7 (2025-06-30)

### Added
- **SEARCH Statement**: Standard COBOL table search functionality
  - Basic SEARCH with linear search and VARYING clause
  - SEARCH ALL for binary search on sorted tables
  - AT END clause for not-found handling
  - WHEN clauses for search conditions
  - Example usage:
    ```cobol
    SEARCH table-name VARYING index-name
        AT END
            DISPLAY "Not found"
        WHEN condition
            DISPLAY "Found"
    END-SEARCH
    ```
- **Parser Debugging Utilities**: Tools for troubleshooting parser issues
- **Parser Conflicts Documentation**: Comprehensive guide at docs/PARSER-CONFLICTS.md

### Fixed
- **Optional Divisions**: ENVIRONMENT and DATA divisions are now optional
- **Parser Flexibility**: Programs can now omit divisions they don't need

### Changed
- Parser conflicts increased from 18 to 19 due to SEARCH statement additions

### Known Issues
- Level number positioning in lexer requires specific column alignment
- Some tests fail due to strict indentation requirements

## Phase 6 (Previous)

### Added
- **Complete UPLC Builtin Support**: Added all missing UPLC builtins for full blockchain functionality
  - Bitwise operations: `andByteString`, `orByteString`, `xorByteString`, `complementByteString`, `shiftByteString`, `rotateByteString`, `testBitByteString`, `writeBitByteString`, `replicateByte`
  - BLS12-381 operations: Complete support for G1, G2, and pairing operations for advanced cryptography
  - Conversion operations: `integerToByteString`, `byteStringToInteger`
  - Additional hash functions: `blake2b_224`, `keccak_256`

- **SET Statement**: Standard COBOL statement for setting variables and condition names
  - `SET index-var TO value` for setting index variables
  - `SET condition-name TO TRUE/FALSE` for 88-level condition names
  - Example usage:
    ```cobol
    01 STATUS-FLAG PIC X.
        88 IS-VALID VALUE "Y".
    
    SET IS-VALID TO TRUE
    ```

- **REDEFINES Clause**: Standard COBOL feature for reinterpreting storage
  - Added REDEFINES token to lexer and parser
  - Extended data_description AST to include redefines field
  - Updated pretty printer to display REDEFINES clauses
  - Implemented CPS transformation with numeric field extraction
  - Example usage:
    ```cobol
    05 DATE-YYYYMMDD PIC 9(8).
    05 DATE-PARTS REDEFINES DATE-YYYYMMDD.
        10 YEAR PIC 9(4).
        10 MONTH PIC 99.
        10 DAY PIC 99.
    ```

- **STRING/UNSTRING Statements**: Standard COBOL string manipulation
  - Added STRING statement for concatenating multiple fields
  - Added UNSTRING statement for splitting strings by delimiters
  - Supports DELIMITED BY clause with SIZE option
  - Example usage:
    ```cobol
    STRING FIRST-NAME DELIMITED BY SIZE
           " " DELIMITED BY SIZE
           LAST-NAME DELIMITED BY SIZE
           INTO FULL-NAME
    END-STRING
    
    UNSTRING CSV-LINE
             DELIMITED BY ","
             INTO FIELD1 FIELD2 FIELD3
    END-UNSTRING
    ```

### Fixed
- **Parser Conflicts Eliminated**: Achieved 0 parser conflicts (down from 64)
  - Removed ambiguous grammar rules for qualified identifiers
  - Cleaned up operator precedence declarations
  - Removed unused COPY/REPLACING tokens
  - Simplified level number parsing

### Removed
- **BREAKING**: Removed `IF FUNCTION` syntax from CABOL to maintain standard COBOL compliance
  - The `IF FUNCTION` construct was a non-standard CABOL extension that allowed functions returning boolean values to be used directly in conditions
  - Standard COBOL does not support this syntax - function results must be stored in variables first
  - This removal eliminates parser conflicts between function calls in conditions vs arithmetic expressions
  - Migration: Replace `IF FUNCTION hash-matches(x, y)` with:
    ```cobol
    COMPUTE result = FUNCTION hash-matches(x, y)
    IF result = TRUE
    ```
  - Affected files: parser.mly, ast.ml, ast.mli, transform.ml, ast_pp.ml, lsp_utils.ml, diagnostics.ml, add_locations.ml, add_locations_enhanced.ml, transform_refactored.ml

### Fixed
- Fixed PIC clause parsing with context-sensitive lexing (18/20 tests passing)
- Fixed GO-BACK keyword recognition (was incorrectly recognized as GOBACK)
- Removed COMPUTATIONAL-5 from lexer and parser (only COMP-5 is supported)
- Reduced parser conflicts from 64 to 34 total:
  - Removed IF FUNCTION: 64 → 49 conflicts
  - Removed condition-specific qualified field rules: 49 → 36 conflicts
  - Cleaned up grammar ambiguities: 36 → 34 conflicts