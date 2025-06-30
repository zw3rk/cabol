# MOVE vs SET in CABOL

This document explains the difference between the MOVE and SET statements in CABOL, following standard COBOL conventions.

## MOVE Statement

The **MOVE** statement is the general-purpose data transfer statement in COBOL.

### Syntax
```cobol
MOVE source TO destination
```

### Purpose
- Transfer data between any data items
- Automatic type conversion when needed
- Works with numeric, alphanumeric, and group items

### Examples
```cobol
* Moving literals
MOVE 100 TO COUNTER
MOVE "HELLO" TO MESSAGE
MOVE ZEROS TO TOTAL-AMOUNT

* Moving between fields
MOVE CUSTOMER-NAME TO OUTPUT-NAME
MOVE INVOICE-TOTAL TO DISPLAY-AMOUNT

* Moving with type conversion
MOVE 123 TO DISPLAY-FIELD    *> Numeric to alphanumeric
MOVE "456" TO NUMERIC-FIELD   *> Alphanumeric to numeric (if valid)
```

### Key Features
- Handles padding and truncation automatically
- Right-justifies numeric values
- Left-justifies alphanumeric values
- Fills with zeros or spaces as appropriate

## SET Statement

The **SET** statement is used for specialized operations that MOVE cannot handle.

### Syntax
```cobol
SET target TO value
```

### Purpose
1. **Index manipulation** - Setting index values for OCCURS clauses
2. **Condition names** - Setting 88-level condition names to TRUE/FALSE
3. **Pointer operations** - Setting addresses (in some COBOL implementations)

### Examples

#### Setting Index Variables
```cobol
01 PRODUCT-TABLE.
    05 PRODUCTS OCCURS 100 TIMES INDEXED BY PROD-IDX.
        10 PRODUCT-CODE PIC X(10).
        10 PRODUCT-NAME PIC X(30).

* Set index to specific value
SET PROD-IDX TO 1
SET PROD-IDX TO 50

* Increment/decrement index
SET PROD-IDX UP BY 1
SET PROD-IDX DOWN BY 1
```

#### Setting Condition Names (88-level)
```cobol
01 TRANSACTION-STATUS PIC X.
    88 TRANS-VALID VALUE "Y".
    88 TRANS-INVALID VALUE "N".
    88 TRANS-PENDING VALUE "P".

* Set condition to TRUE (sets TRANSACTION-STATUS to "Y")
SET TRANS-VALID TO TRUE

* Set condition to FALSE (implementation-specific behavior)
SET TRANS-VALID TO FALSE

* Note: You CANNOT use MOVE for this
* MOVE TRUE TO TRANS-VALID    *> SYNTAX ERROR!
```

#### Why Condition Names Need SET
When you have:
```cobol
01 STATUS-CODE PIC X.
    88 IS-ACTIVE VALUE "A".
```

- `SET IS-ACTIVE TO TRUE` sets STATUS-CODE to "A"
- `SET IS-ACTIVE TO FALSE` typically sets STATUS-CODE to LOW-VALUES or spaces
- MOVE cannot be used because IS-ACTIVE is not a storage location

## Key Differences

| Feature | MOVE | SET |
|---------|------|-----|
| General data transfer | ✓ | ✗ |
| Type conversion | ✓ | ✗ |
| Works with any data item | ✓ | ✗ |
| Index manipulation | ✗ | ✓ |
| Condition name (88-level) | ✗ | ✓ |
| Pointer operations | ✗ | ✓ |

## Common Mistakes

### ❌ Wrong: Using MOVE with condition names
```cobol
01 FLAG PIC X.
    88 IS-READY VALUE "Y".

MOVE TRUE TO IS-READY        *> SYNTAX ERROR!
MOVE "Y" TO IS-READY         *> SYNTAX ERROR!
```

### ✅ Correct: Using SET with condition names
```cobol
SET IS-READY TO TRUE         *> Sets FLAG to "Y"
MOVE "Y" TO FLAG            *> Alternative: set the underlying field directly
```

### ❌ Wrong: Using SET for general data transfer
```cobol
SET CUSTOMER-NAME TO "JOHN"  *> SYNTAX ERROR!
SET TOTAL TO 100            *> SYNTAX ERROR!
```

### ✅ Correct: Using MOVE for general data transfer
```cobol
MOVE "JOHN" TO CUSTOMER-NAME
MOVE 100 TO TOTAL
```

## CABOL Implementation

In CABOL, both MOVE and SET are implemented as follows:

- **MOVE**: Translates to a simple assignment in the CPS intermediate representation
- **SET**: 
  - For indexes: Direct assignment
  - For condition names: Looks up the associated value and assigns it to the underlying variable

### CPS Transformation Example

CABOL source:
```cobol
MOVE 10 TO COUNTER
SET IS-VALID TO TRUE
```

CPS transformation:
```
TLet (COUNTER, mk_value (VInt 10), ...)
TLet (STATUS-FLAG, mk_value (VString "Y"), ...)  
```

Where IS-VALID is an 88-level condition name associated with STATUS-FLAG having value "Y".

## Best Practices

1. **Use MOVE for**:
   - All general data transfers
   - Initializing variables
   - Copying values between fields

2. **Use SET for**:
   - Working with table indexes
   - Setting condition names to TRUE/FALSE
   - Any operation that specifically requires SET

3. **Remember**:
   - You cannot interchange MOVE and SET
   - Each has its specific purpose
   - When in doubt, check if you're working with indexes or condition names