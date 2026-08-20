# CABOL - Plutus V3 Update

## Overview

With the introduction of Plutus V3, the architecture of Plutus scripts has been streamlined. The separate `datum` and `redeemer` parameters have been consolidated within the `script context`, resulting in a unified interface for all script types. This document outlines the changes to CABOL to align with Plutus V3.

## Key Changes

### 1. Unified Script Interface

In Plutus V3, all scripts now receive a single parameter - the script context - which contains all necessary information including what was previously passed as separate datum and redeemer values.

### 2. Flexible LINKAGE SECTION

The LINKAGE SECTION in CABOL has been updated to allow programmers complete flexibility in naming their record structures. There are no longer any hardcoded record names like `DATUM-RECORD`, `REDEEMER-RECORD`, or `SCRIPT-TRANSACTION`.

#### Before (Pre-V3):
```cobol
LINKAGE SECTION.
01  DATUM-RECORD.
    05 PRICE PIC 9(10).
01  REDEEMER-RECORD.
    05 ACTION PIC X(10).
01  SCRIPT-TRANSACTION.
    05 TX-INFO.
       10 VALID-RANGE PIC 9(18).
```

#### After (V3+):
```cobol
LINKAGE SECTION.
01  SCRIPT-TRANSACTION.
    05 DATUM.
       10 PRICE PIC 9(10).
    05 REDEEMER.
       10 ACTION PIC X(10).
    05 TX-INFO.
       10 VALID-RANGE PIC 9(18).
```

Or alternatively, with custom naming:
```cobol
LINKAGE SECTION.
01  VALIDATION-PARAMS.
    05 ORACLE-DATA.
       10 PRICE PIC 9(10).
    05 USER-ACTION.
       10 ACTION-TYPE PIC X(10).
    05 TRANSACTION-DATA.
       10 TIME-RANGE PIC 9(18).
```

### 3. Removal of TRANSACTION SECTION

The `TRANSACTION SECTION` has been removed entirely. All transaction-related data should now be accessed through the script context in the LINKAGE SECTION.

### 4. Simplified Compilation

The CABOL compiler now generates UPLC code that expects a single parameter containing the script context. The programmer is responsible for structuring their LINKAGE SECTION to match the expected Plutus Data encoding of their specific use case.

#### UPLC Entry Point (V3):
```
(program 1.1.0  
  (lam script_context_data  
    -- Compiled body of the PROCEDURE DIVISION begins here  
    ...  
  )  
)
```

## Migration Guide

### For Existing CABOL Programs

1. **Consolidate LINKAGE SECTION records**: Combine your existing `DATUM-RECORD`, `REDEEMER-RECORD`, and `SCRIPT-TRANSACTION` into a single record structure.

2. **Update field references**: If you were accessing fields like `PRICE OF DATUM-RECORD`, update them to match your new structure (e.g., `PRICE OF DATUM OF SCRIPT-TRANSACTION`).

3. **Remove TRANSACTION SECTION**: Move any fields from TRANSACTION SECTION into your main LINKAGE SECTION record.

4. **Update ACCEPT/REJECT statements**: The simplified `ACCEPT` and `REJECT` statements no longer require the `TRANSACTION` keyword.

### Best Practices

1. **Use meaningful record names**: Since you're no longer constrained by hardcoded names, choose record names that reflect your business domain.

2. **Structure for clarity**: Organize your LINKAGE SECTION to clearly separate different logical components of your script context.

3. **Document your structure**: Add comments to explain the expected Plutus Data encoding for your LINKAGE SECTION structure.

## Examples

### Simple Validator
```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. SimpleValidator.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01  SCRIPT-PARAMS.
    05 EXPECTED-VALUE PIC 9(10).
    05 PROVIDED-VALUE PIC 9(10).

PROCEDURE DIVISION.
MAIN.
    IF PROVIDED-VALUE OF SCRIPT-PARAMS NOT = EXPECTED-VALUE OF SCRIPT-PARAMS
        REJECT
    END-IF.
    ACCEPT.
END CONTRACT SimpleValidator.
```

### Oracle Validator
```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. OracleValidator.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01  ORACLE-TRANSACTION.
    05 ORACLE-DATA.
       10 PRICE PIC 9(18).
       10 TIMESTAMP PIC 9(18).
    05 REQUEST.
       10 MIN-PRICE PIC 9(18).
    05 TX-INFO.
       10 VALID-FROM PIC 9(18).
       10 VALID-TO PIC 9(18).

PROCEDURE DIVISION.
MAIN.
    IF PRICE OF ORACLE-DATA < MIN-PRICE OF REQUEST
        REJECT BECAUSE "Price below minimum"
    END-IF.
    
    IF TIMESTAMP OF ORACLE-DATA < VALID-FROM OF TX-INFO
        REJECT BECAUSE "Oracle data too old"
    END-IF.
    
    ACCEPT.
END CONTRACT OracleValidator.
```

## Conclusion

The Plutus V3 updates to CABOL provide a cleaner, more flexible approach to smart contract development. By removing the rigid structure of separate datum/redeemer/context parameters and allowing programmers to define their own record structures, CABOL becomes more adaptable to different use cases while maintaining its COBOL-inspired clarity and business orientation.