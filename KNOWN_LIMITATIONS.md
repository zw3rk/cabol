# CABOL Known Limitations

This document lists known limitations in the current CABOL implementation.

## Parser Limitations

### 1. Nested Level Numbers
The parser currently does not support COBOL's hierarchical data structures with nested level numbers. For example:

```cobol
01 EMPLOYEE-RECORD.
   05 PERSONAL-INFO.
      10 FIRST-NAME PIC X(30).
      10 LAST-NAME PIC X(30).
```

**Workaround**: Use flat structures and the hierarchy is built post-parsing.

## CPS Transformation Limitations

### 1. Field Access on Array Elements
Cannot access or update fields within array elements. For example:

```cobol
MOVE 5 TO ITEM-VALUE OF ITEM(1).
```

Where `ITEM` is an array and `ITEM-VALUE` is a field within each array element.

**Workaround**: Use temporary variables to hold the array element, update it, and reassign.

### 2. Qualified Field Assignment
Cannot directly assign to qualified fields (fields of records).

```cobol
MOVE 100 TO TX-FEE OF TX-INFO.
```

**Workaround**: This pattern is primarily needed for mutable updates, which is not idiomatic in functional UPLC.

### 3. Multi-dimensional Arrays
Multi-dimensional array access and updates are not yet implemented.

## Language Feature Limitations

### 1. SEARCH ALL (Binary Search)
While SEARCH ALL is parsed, it's currently implemented as a linear search, not a binary search.

### 2. Dynamic CALL
CALL with identifier (dynamic function calls) is not supported. Only literal function names are supported.

### 3. Complex REDEFINES
REDEFINES is supported for simple numeric extraction but not for complex structure redefinition.

## UPLC Backend Limitations

### 1. Array Updates
Array updates in UPLC are expensive as they require rebuilding the entire list. The current implementation may not be optimal for large arrays.

### 2. String Operations
STRING and UNSTRING operations have limited support due to UPLC's limited string manipulation capabilities.