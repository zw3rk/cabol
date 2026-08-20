# CABOL Data Types Style Guide

This document provides recommended data type patterns for common blockchain concepts in CABOL programs. Since CABOL doesn't support type aliases or COPY statements, this guide helps maintain consistency across contracts.

## Common Data Type Patterns

### 1. Public Key Hash (PKH)
Used for wallet addresses, signatories, beneficiaries, and owner identification.
On chain this is 28 raw bytes. In CABOL source records, the common convention is
hex-text storage, so a 28-byte hash is represented as 56 characters. Use
`PIC X(28)` only when the value has already been decoded into raw bytes.

```cobol
05 BENEFICIARY-PKH        PIC X(56).
05 OWNER-PKH             PIC X(56).
05 SIGNATORY-PKH         PIC X(56).
```

### 2. Timestamps
Unix epoch time in milliseconds, using signed 18-digit integers with computational storage.
```cobol
05 DEADLINE              PIC S9(18) COMP-5.
05 UNLOCK-TIME           PIC S9(18) COMP-5.
05 START-TIME            PIC S9(18) COMP-5.
05 END-TIME              PIC S9(18) COMP-5.
```

### 3. Token/ADA Amounts
Large numeric values for token quantities and ADA amounts (in lovelace).
```cobol
05 AMOUNT                PIC S9(18) COMP-5.
05 MIN-ADA               PIC S9(18) COMP-5.
05 TOKEN-QUANTITY        PIC S9(18) COMP-5.
```

### 4. Policy IDs and Asset Identifiers
For native token policy IDs and currency symbols.
```cobol
05 POLICY-ID             PIC X(56).
05 CURRENCY-SYMBOL       PIC X(56).
```

### 5. Asset Names
Token names within a policy.
```cobol
05 ASSET-NAME            PIC X(64).
05 TOKEN-NAME            PIC X(64).
```

### 6. Transaction and Script Hashes
```cobol
05 TX-HASH               PIC X(64).
05 SCRIPT-HASH           PIC X(56).
05 DATUM-HASH            PIC X(64).
```

### 7. Short Text Fields
For actions, types, and status indicators.
```cobol
05 ACTION                PIC X(10).
05 STATUS                PIC X(10).
05 CONTRACT-TYPE         PIC X(20).
```

### 8. Boolean/Flag Fields
Single character fields with 88-level condition names.
```cobol
05 IS-ACTIVE             PIC X(1).
   88 ACTIVE             VALUE 'Y'.
   88 INACTIVE           VALUE 'N'.

05 VALIDATION-FLAG       PIC X(1).
   88 VALID              VALUE 'Y'.
   88 INVALID            VALUE 'N'.
```

### 9. Counters and Indices
For loops, array indices, and numeric counters.
```cobol
05 COUNTER               PIC 9(10).
05 INDEX-VAR             PIC 9(10).
05 SIGNATURE-COUNT       PIC 9(2).
```

### 10. Arrays and Tables
Using OCCURS clause for repeated elements.
```cobol
05 SIGNATORIES OCCURS 10 TIMES.
   10 SIGNATORY-PKH      PIC X(56).

05 ASSETS OCCURS 100 TIMES INDEXED BY ASSET-IDX.
   10 ASSET-POLICY-ID    PIC X(56).
   10 ASSET-NAME         PIC X(64).
   10 ASSET-QUANTITY     PIC S9(18) COMP-5.
```

## Standard Linkage Section Records

LINKAGE is one `01` for the ScriptContext argument. Immediate `05`s are
Constr fields 0 TxInfo, 1 Redeemer, 2 ScriptInfo. The spending datum is
a child of ScriptInfo.

```cobol
01 SCRIPT-CONTEXT.
   05 CONTRACT-TRANSACTION.
      10 TX-INPUTS OCCURS 10 TIMES.
         15 INPUT-REF.
            20 TX-ID     PIC X(64).
            20 TX-IDX    PIC 9(10).
      10 TX-OUTPUTS OCCURS 10 TIMES.
         15 OUTPUT-ADDRESS PIC X(118).
         15 OUTPUT-VALUE   PIC S9(18) COMP-5.
      10 TX-SIGNATORIES OCCURS 10 TIMES.
         15 SIGNATORY     PIC X(56).
      10 TX-VALID-RANGE.
         15 RANGE-START   PIC S9(18) COMP-5.
         15 RANGE-END     PIC S9(18) COMP-5.
   05 CONTRACT-REDEEMER.
      10 ACTION             PIC X(10).
      10 PROOF-DATA         PIC X(64).
   05 SCRIPT-INFO.
      10 CONTRACT-DATUM.
         15 OWNER              PIC X(56).
         15 BENEFICIARY        PIC X(56).
         15 DEADLINE           PIC S9(18) COMP-5.
         15 AMOUNT             PIC S9(18) COMP-5.
```

## Naming Conventions

1. Use descriptive names that indicate the purpose
2. Use hyphens to separate words (KEBAB-CASE)
3. Suffix PKH fields with `-PKH` for public key hashes
4. Suffix timestamp fields with `-TIME` or `-TIMESTAMP`
5. Use consistent prefixes for related fields (e.g., `TX-` for transaction data)

## Usage Notes

1. Always use `COMP-5` for large numeric values to ensure efficient storage
2. Use `PIC X(56)` for source-level hex public key hashes and policy IDs (28 raw bytes = 56 hex chars)
3. Use `PIC X(64)` for transaction hashes and asset names (32 bytes = 64 hex chars)
4. Consider using 88-level items for named conditions on flag fields
5. Group related fields under higher-level group items (01, 05, 10, etc.)

## Example Contract Data Division

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-VALIDATION-VARS.
   05 WS-SIGNATURE-COUNT    PIC 9(2) VALUE ZERO.
   05 WS-IS-VALID          PIC X(1) VALUE 'N'.
      88 WS-VALID          VALUE 'Y'.
      88 WS-INVALID        VALUE 'N'.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
   05 VESTING-TRANSACTION.
      10 TX-SIGNATORIES OCCURS 10 TIMES.
         15 SIGNATORY-PKH     PIC X(56).
      10 TX-VALID-RANGE.
         15 VALID-FROM        PIC S9(18) COMP-5.
         15 VALID-TO          PIC S9(18) COMP-5.
   05 VESTING-REDEEMER.
      10 ACTION               PIC X(10).
         88 CLAIM-ACTION      VALUE "CLAIM".
         88 CANCEL-ACTION     VALUE "CANCEL".
   05 SCRIPT-INFO.
      10 VESTING-DATUM.
         15 BENEFICIARY-PKH      PIC X(56).
         15 UNLOCK-TIME          PIC S9(18) COMP-5.
         15 VESTED-AMOUNT        PIC S9(18) COMP-5.
```

This style guide should be followed when creating new CABOL contracts to ensure consistency and readability across the codebase.
