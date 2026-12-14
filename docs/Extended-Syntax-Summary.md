> **Historical / Superseded:** this document predates the v0.2.0 open-world Cardano IR compiler and may describe retired syntax or routes.
> Current references: [USAGE.md](../USAGE.md), [lode/ARCHITECTURE.md](../lode/ARCHITECTURE.md) and [lode/STATE.md](../lode/STATE.md).

# Extended CABOL Syntax Implementation Summary

## Overview

This document summarizes the extended CABOL syntax features that have been implemented to support Cardano smart contract development while maintaining COBOL idioms.

## Implemented Features

### 1. Multi-Dimensional Arrays
- **Syntax**: `ARRAY(idx1, idx2, ...)`
- **Example**: `MOVE MY-MATRIX(2, 3) TO COUNTER`
- **Status**: Parser implemented, code generation needs work for proper list indexing

### 2. Qualified Field References
- **Syntax**: `FIELD OF RECORD` or `FIELD IN RECORD`
- **Example**: `MOVE BENEFICIARY OF DATUM-RECORD TO POLICY-ID`
- **Status**: Parser implemented, CPS transformation working

### 3. Additional Level Numbers
- **Added**: Level 20 and 25 for finer-grained data structuring
- **Example**: 
  ```cobol
  01 MY-RECORD.
      05 FIELD-1 PIC 9(10).
      20 SUB-FIELD PIC X(20).
      25 DETAIL PIC 9(5).
  ```
- **Status**: Fully implemented

### 4. USAGE BINARY
- **Purpose**: Support for ByteString data type
- **Example**: `01 HASH-VALUE PIC X(32) USAGE BINARY`
- **Status**: Parser implemented, type tracking in progress

### 5. Intrinsic Functions
- **Syntax**: `FUNCTION name(args)`
- **Supported Functions**:
  - `SHA2-256`, `SHA3-256`, `BLAKE2B-256`
  - `VERIFY-ED25519`
  - `APPEND-BYTESTRING`, `SLICE-BYTESTRING`
  - `LENGTH-BYTESTRING`, `EQ-BYTESTRING`, `LT-BYTESTRING`
  - `SERIALISE-DATA`
- **Example**: `COMPUTE HASH-RESULT = FUNCTION SHA2-256(MY-BYTES)`
- **Status**: CPS transformation implemented, mapped to UPLC builtins

### 6. Extended Boolean Operations
- **Added**: `AND`, `OR`, `NOT`, `TRUE`, `FALSE`
- **Example**: `IF COUNTER > 0 AND NOT ERROR-FLAG`
- **Status**: Fully implemented with short-circuit evaluation

### 7. IN Operator
- **Syntax**: `item IN array`
- **Example**: `IF TOKEN-ID IN ALLOWED-TOKENS`
- **Status**: Parser implemented, transforms to list contains operation

### 8. EVALUATE TRUE
- **Purpose**: Conditional cascades
- **Example**:
  ```cobol
  EVALUATE TRUE
      WHEN COUNTER = 0 MOVE 10 TO RESULT
      WHEN COUNTER < 5 MOVE 20 TO RESULT
      WHEN OTHER MOVE 99 TO RESULT
  END-EVALUATE
  ```
- **Status**: Implemented, transforms to if-then-else chains

### 9. TRANSACTION SECTION
- **Purpose**: Access transaction data directly
- **Example**:
  ```cobol
  TRANSACTION SECTION.
      01 TX-FEE PIC 9(10).
      01 TX-INPUTS OCCURS 10 TIMES.
  ```
- **Status**: Parser implemented, fields accessible through scriptContext

### 10. VERIFICATION DIVISION / BLASTER SECTION
- **Purpose**: Keep source-level Blaster proof obligations inside
  the `.cabol` contract while leaving generated UPLC unchanged
- **Example**:
  ```cobol
  VERIFICATION DIVISION.
  BLASTER SECTION.
  THEOREM REDEEMER-SUCCESS-IMPLIES-CLAIM-WINDOW.
     FOR SPENDING.
     ASSUME VALID LEDGER CONTEXT.
     IF SCRIPT ACCEPTS
        THEN TRANSACTION SIGNED BY BENEFICIARY-PKH OF CLAIM-DATUM
         AND VALIDITY-RANGE START IS AFTER CLAIM-AFTER-TIMESTAMP
             OF CLAIM OF CLAIM-REDEEMER
         AND VALIDITY-RANGE END IS BEFORE EXPIRY-TIMESTAMP
             OF CLAIM-DATUM.
  END-THEOREM.
  ```
  Blaster theorem operands can use selected byte constants:
  ```cobol
  REFERENCE-SCRIPT-CONTROL.
      SELECT SIGNER-PKH ASSIGN TO KEY-HASH "abcdef...".
      SELECT NFT-POLICY ASSIGN TO POLICY-ID "abcdef...".
      SELECT NFT-NAME ASSIGN TO ASSET-NAME "POOL".
      SELECT STATE-DATUM-HASH ASSIGN TO DATUM-HASH "abcdef...".
      SELECT EXPECTED-PAYLOAD ASSIGN TO DATUM "payload".

  THEOREM VOTE-SUCCESS-USES-SIGNER.
     FOR VOTING.
     IF SCRIPT ACCEPTS
        THEN TRANSACTION SIGNED BY SIGNER-PKH.
  END-THEOREM.

  THEOREM MINT-SUCCESS-MINTS-NFT.
     FOR MINTING.
     IF SCRIPT ACCEPTS
        THEN MINT CONTAINING ASSET NFT-POLICY NFT-NAME
             TOTAL-QUANTITY 1.
  END-THEOREM.

  THEOREM SPEND-SUCCESS-USES-PAYLOAD.
     FOR SPENDING.
     IF SCRIPT ACCEPTS
        THEN CURRENT-REDEEMER DATA-FIELD 0 EQUAL TO EXPECTED-PAYLOAD.
  END-THEOREM.
  ```
  Defect/exploit-style obligations can use the opposite implication:
  ```cobol
  THEOREM UNLOCK-CONTEXT-IMPLIES-ACCEPTS.
     FOR SPENDING.
     ASSUME VALID LEDGER CONTEXT.
     IF TRANSACTION SIGNED BY BENEFICIARY-PKH
         AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP
        THEN SCRIPT ACCEPTS.
  END-THEOREM.
  ```
  Endpoint-specific validity predicates can also express timing
  defects:
  ```cobol
  IF TRANSACTION SIGNED BY BENEFICIARY-PKH
      AND VALIDITY-RANGE START IS BEFORE LOCK-UNTIL-TIMESTAMP
      AND VALIDITY-RANGE END IS AFTER LOCK-UNTIL-TIMESTAMP
     THEN SCRIPT ACCEPTS.
  ```
- **Status**: `cabol compile --blaster DIR` emits a Lake project
  with UPLC artifacts, generated `Spec.lean`, and generated
  `Theorems.lean`; theorem predicates can use COBOL `OF`
  qualification to disambiguate datum/redeemer fields and can state
  validity-window lower and upper bounds, selected UTxO membership
  and function-derived `TxOutRef` operands such as
  `CURRENT-SPENDING-UTXO IS FUNCTION CONSTR-DATA(...)`,
  current-policy mint assertions such as `MINT CONTAINING ASSET
  CURRENT-POLICY-ID "POOL" TOTAL-QUANTITY 1` and
  `MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT AT LEAST 1`,
  arbitrary-policy mint asset assertions such as
  `MINT CONTAINS NFT-POLICY ASSET-COUNT AT LEAST 1` and
  `MINT CONTAINING ASSET "abcd" "POOL" TOTAL-QUANTITY 1`,
  output datum assertions such as `OUTPUTS AT
  SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO 42 COUNT 1`,
  whole-current-redeemer assertions such as `CURRENT-REDEEMER IS
  EXPECTED-REDEEMER` or `CURRENT-REDEEMER IS SPEND-DATUM` where
  `SPEND-DATUM` is a top-level datum linkage record,
  script-input datum assertions such as `INPUTS AT SCRIPT-HASH
  MULTISIG-SCRIPT WITH DATUM-FIELD 3 EQUAL TO EXPECTED-SIGNERS
  COUNT 1`,
  address cardinality assertions such as `OUTPUTS AT ADDRESS
  SELLER-ADDRESS COUNT 1`,
  selected address constants such as `SELECT SELLER-ADDRESS ASSIGN TO
  ADDRESS AT SCRIPT-HASH "..."` for `AT ADDRESS` theorem operands,
  seller/buyer payment assertions such as `OUTPUTS AT ADDRESS
  SELLER-ADDRESS WITH LOVELACE AT LEAST PRICE-LOVELACE COUNT 1`,
  address-held lovelace totals such as `OUTPUTS AT ADDRESS
  SELLER-ADDRESS WITH LOVELACE TOTAL-QUANTITY PRICE-LOVELACE`,
  address-held asset assertions such as `OUTPUTS AT ADDRESS
  OWNER-ADDRESS CONTAINING ASSET POLICY-ID ASSET-NAME
  TOTAL-QUANTITY 1`,
  UTxO asset-count assertions such as `OUTPUTS AT SCRIPT-HASH
  POOL-SCRIPT CONTAINING ASSET POLICY-ID ASSET-NAME COUNT 1` and
  `INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET POLICY-ID
  ASSET-NAME COUNT 1`,
  script-input datum-field assertions such as
  `INPUTS AT SCRIPT-HASH MULTISIG-SCRIPT WITH DATUM-FIELD 3
  EQUAL TO OWNERS COUNT 1`,
  integer datum-field comparisons such as `OUTPUTS AT SCRIPT-HASH
  ACCOUNT-SCRIPT WITH DATUM-FIELD 0 IS LESS THAN 0 COUNT 1`,
  current raw-Data field comparisons such as
  `CURRENT-REDEEMER DATA-FIELD 0 IS NOT LESS THAN MINIMUM-BALANCE`,
  current index comparisons such as
  `CURRENT-CERT-INDEX IS NOT GREATER THAN MAX-CERT-INDEX`,
  current certificate data-field assertions such as
  `CURRENT-CERTIFICATE DATA-FIELD 0 EQUAL TO EXPECTED-CERT-PAYLOAD`,
  whole current certificate assertions such as
  `CURRENT-CERTIFICATE IS CERT-CERTIFICATE`,
  current proposal data-field assertions such as
  `CURRENT-PROPOSAL DATA-FIELD 1 EQUAL TO EXPECTED-RETURN-ADDRESS`,
  whole current proposal assertions such as
  `CURRENT-PROPOSAL IS PROPOSAL`,
  whole current proposal action assertions such as
  `CURRENT-PROPOSAL-ACTION IS PROPOSAL-ACTION`,
  current proposal action data-field assertions such as
  `CURRENT-PROPOSAL ACTION DATA-FIELD 0 EQUAL TO EXPECTED-ACTION-DESTINATION`,
  current stake credential data-field assertions such as
  `CURRENT-STAKE-CRED DATA-FIELD 0 EQUAL TO EXPECTED-STAKE-CREDENTIAL`,
  whole current stake credential assertions such as
  `CURRENT-STAKE-CRED IS REWARD-STAKE-CRED`,
  current voter data-field assertions such as
  `CURRENT-VOTER DATA-FIELD 0 EQUAL TO EXPECTED-VOTER-CREDENTIAL`,
  whole current voter assertions such as `CURRENT-VOTER IS VOTE-VOTER`,
  output asset-total assertions, and script-held lovelace assertions
  such as `OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE AT LEAST
  EXPECTED-LOVELACE COUNT 1` or `OUTPUTS AT SCRIPT-HASH POOL-SCRIPT
  WITH LOVELACE TOTAL-QUANTITY EXPECTED-LOVELACE`. Runtime validation can aggregate
  matching address-held assets with
  `CALL "sum-output-value-at-address"`, read raw partner-script
  datum fields with `CALL "read-input-datum-field-data"` or
  reference-input oracle datum fields with
  `CALL "read-reference-input-datum-field-data"`, and compare
  raw `Data` values with `CALL "data-equals"`. `make test-blaster`
  proves the smoke theorem when `lake` is available.

## Partially Implemented Features

### 1. Array Indexing
- Current limitation: Only simple array access works
- Multi-dimensional arrays parse but need proper code generation
- List indexing requires implementing tail/head operations

### 2. WHEN OTHER
- Parsing issues remain with WHEN OTHER in EVALUATE statements
- Works in EVALUATE TRUE but not regular EVALUATE

### 3. Pattern Matching
- EVALUATE on variables generates TCase in CPS
- UPLC codegen for TCase not yet implemented

### 4. Field Offset Mapping
- Record field access works but uses placeholder indices
- Need proper field offset calculation

## Usage Examples

### Example 1: Time Validation with TRANSACTION SECTION
```cobol
TRANSACTION SECTION.
    01 TX-VALID-RANGE.
        05 LOWER-BOUND PIC 9(10).
        05 UPPER-BOUND PIC 9(10).

PROCEDURE DIVISION.
    IF LOWER-BOUND > DEADLINE
        REJECT TRANSACTION BECAUSE "Too late"
    END-IF.
```

### Example 2: Cryptographic Operations
```cobol
01 TOKEN-ID PIC X(32) USAGE BINARY.
01 EXPECTED-HASH PIC X(32) USAGE BINARY.
01 COMPUTED-HASH PIC X(32) USAGE BINARY.

COMPUTE COMPUTED-HASH = FUNCTION SHA2-256(TOKEN-ID).
IF COMPUTED-HASH = EXPECTED-HASH
    VALIDATE SIGNATURE OF MINTER
END-IF.
```

### Example 3: EVALUATE TRUE for Complex Logic
```cobol
EVALUATE TRUE
    WHEN IS-MINTING AND AMOUNT > 0
        PERFORM MINT-VALIDATION
    WHEN IS-BURNING AND AMOUNT < 0
        PERFORM BURN-VALIDATION
    WHEN OTHER
        REJECT TRANSACTION BECAUSE "Invalid operation"
END-EVALUATE.
```

## Future Work

1. Complete pattern matching implementation in UPLC codegen
2. Implement proper list indexing with recursive tail operations
3. Add field offset tracking for accurate record access
4. Fix WHEN OTHER parsing in regular EVALUATE
5. Implement INSPECT statement variants
6. Add more intrinsic functions as needed

## Conclusion

The extended CABOL syntax successfully brings COBOL idioms to Cardano smart contract development. While some features need refinement, the core functionality enables writing readable, maintainable smart contracts in a familiar business-oriented style.
