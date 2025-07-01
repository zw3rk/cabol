# CABOL Syntax Issues Summary

This document summarizes the common syntax issues causing compilation failures.

## 1. Reserved Words as Paragraph Names (~20 files)

### Issue
Using reserved keywords like `VALIDATE` as paragraph names causes syntax errors.

### Example
```cobol
PROCEDURE DIVISION.
VALIDATE.  * Error: VALIDATE is a reserved word
    ...
```

### Solution
Rename paragraphs to avoid reserved words:
- `VALIDATE` → `VALIDATE-CONTRACT` or `CHECK-VALIDITY`
- Use hyphenated names like `VALIDATE-INPUTS`

### Affected Files
- test/test_comparison_operators.cabol
- test/test_custom_linkage.cabol
- test/test_time_validation.cabol
- Many others with similar patterns

## 2. Missing LINKAGE SECTION (~5 files)

### Issue
CABOL contracts require a LINKAGE SECTION to define parameters. Files without it fail to compile.

### Example
```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 X PIC 9(3).

PROCEDURE DIVISION.  * Error: Missing LINKAGE SECTION
```

### Solution
Add a LINKAGE SECTION with at least the standard Cardano parameters:
```cobol
LINKAGE SECTION.
01 DATUM.
   05 FIELD1 PIC X(1).
01 REDEEMER.
   05 FIELD1 PIC X(1).
01 SCRIPT-CONTEXT.
   05 FIELD1 PIC X(1).
```

### Affected Files
- test/sourcemaps/complex_expr.cabol
- test/sourcemaps/if_else.cabol
- Other sourcemap test files

## 3. Nested Level Numbers (~40 files)

### Issue
Parser doesn't support COBOL's nested level numbers (e.g., 10 under 05).

### Example
```cobol
01 EMPLOYEE.
   05 NAME.
      10 FIRST-NAME PIC X(30).  * Error: Parser expects 05 level
```

### Solution
Use flat structure:
```cobol
01 EMPLOYEE.
   05 NAME PIC X(60).
   05 FIRST-NAME PIC X(30).
```

### Status
Hierarchical structure is built post-parsing, so functionality is preserved.

## 4. Field Access on Array Elements (~5 files)

### Issue
Cannot access fields within array elements (e.g., `FIELD OF ARRAY(1)`).

### Example
```cobol
MOVE 5 TO ITEM-VALUE OF ITEM(1).  * Error: Not supported
```

### Solution
Use temporary variables:
```cobol
* Store array element in temp var
* Update field
* Put back in array
```

### Affected Files
- test/simple_search_test.cabol
- test/simple_search_notabs.cabol
- test_move_qual_array.cabol

## Summary

Most syntax issues fall into these categories:
1. **Reserved word conflicts** - Easy to fix by renaming
2. **Missing LINKAGE SECTION** - Add standard parameters
3. **Nested levels** - Already handled by hierarchy builder
4. **Array field access** - Documented limitation

Fixing #1 and #2 would resolve ~25 files, significantly improving compilation rate.