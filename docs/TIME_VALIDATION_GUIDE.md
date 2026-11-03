# CABOL Time Validation Guide

This guide explains how to implement time-based validation in CABOL contracts.

## Overview

CABOL provides two ways to validate transaction time ranges:
1. Direct field comparison using IF statements
2. VALIDATE TIME-RANGE syntax (requires specific field naming)

## Data Structure Recommendations

Due to current limitations with nested field handling, it's recommended to use flat data structures for script context fields:

```cobol
* RECOMMENDED: Flat structure
01 SCRIPT-TRANSACTION.
   05 TX-VALID-FROM PIC S9(18).
   05 TX-VALID-TO PIC S9(18).
   05 SIGNER-1 PIC X(56).

* CURRENTLY PROBLEMATIC: Nested structure
01 SCRIPT-TRANSACTION.
   05 TX-INFO.
      10 VALID-RANGE.
         15 RANGE-START PIC S9(18).
```

## Method 1: Direct Field Comparison

This is the most flexible approach:

```cobol
* Check transaction starts after deadline
IF TX-VALID-FROM < DEADLINE
    REJECT TRANSACTION BECAUSE "Too early"
END-IF.

* Check transaction ends before expiry
IF TX-VALID-TO > EXPIRY-TIME
    REJECT TRANSACTION BECAUSE "Too late"
END-IF.

* Check transaction is within a window
IF TX-VALID-FROM < START-TIME
OR TX-VALID-TO > END-TIME
    REJECT TRANSACTION BECAUSE "Outside time window"
END-IF.
```

## Method 2: VALIDATE TIME-RANGE Syntax

This syntax works when your script context has fields named `RANGE-START` and `RANGE-END`:

```cobol
LINKAGE SECTION.
01 MY-DATUM.
   05 DEADLINE PIC S9(18).
01 MY-REDEEMER.
   05 FILLER PIC X(1).
01 MY-TRANSACTION.
   05 RANGE-START PIC S9(18).
   05 RANGE-END PIC S9(18).

PROCEDURE DIVISION.
MAIN.
    * This will compare RANGE-START > DEADLINE
    VALIDATE TIME-RANGE IS AFTER DEADLINE.

    * This will compare RANGE-START >= DEADLINE (inclusive fence:
    * lower bound at least the deadline)
    VALIDATE TIME-RANGE IS AT OR AFTER DEADLINE.

    * This will compare RANGE-END < EXPIRY
    VALIDATE TIME-RANGE IS BEFORE EXPIRY.
```

## Complete Example: Time-Locked Vesting

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. TimeLockVesting.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 VESTING-DATUM.
   05 BENEFICIARY PIC X(56).
   05 VESTING-DEADLINE PIC S9(18).

01 WITHDRAWAL.
   05 AMOUNT PIC 9(18).

01 TX-TRANSACTION.
   05 TX-START-TIME PIC S9(18).
   05 TX-END-TIME PIC S9(18).
   05 SIGNER-PKH PIC X(56).

PROCEDURE DIVISION.
MAIN.
    * Check beneficiary signed the transaction
    IF BENEFICIARY IS NOT EQUAL TO SIGNER-PKH
        REJECT TRANSACTION BECAUSE "Not signed by beneficiary"
    END-IF.
    
    * Check vesting period has passed
    IF TX-START-TIME < VESTING-DEADLINE
        REJECT TRANSACTION BECAUSE "Vesting period not complete"
    END-IF.
    
    * All checks passed
    ACCEPT.
```

## Field Naming Conventions

When using custom parameter names (FOO, BAR, BAZ), the field access works the same way:

```cobol
LINKAGE SECTION.
01 FOO.
   05 UNLOCK-AFTER PIC S9(18).
01 BAR.
   05 ACTION PIC X(10).
01 BAZ.
   05 TX-VALID-FROM PIC S9(18).

PROCEDURE DIVISION.
    IF TX-VALID-FROM < UNLOCK-AFTER
        REJECT TRANSACTION
    END-IF.
```

## Important Notes

1. All time values are typically POSIX timestamps (milliseconds since epoch)
2. The script context structure depends on your Cardano node version
3. Nested field structures (GROUP > SUBGROUP > FIELD) have limited support
4. Always test your time validation logic thoroughly

## Generated UPLC

The CABOL compiler generates UPLC that:
- Uses `unConstrData` and `sndPair` to extract fields from Data structures
- Uses `headList` and `tailList` to access specific field positions
- Compares integers using `lessThanInteger` builtin
- Returns `error` for rejected transactions or `unit` for accepted ones