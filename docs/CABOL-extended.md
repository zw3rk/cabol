> **Historical / Superseded:** this document predates the v0.2.0 open-world Cardano IR compiler and may describe retired syntax or routes.
> Current references: [USAGE.md](../USAGE.md), [lode/ARCHITECTURE.md](../lode/ARCHITECTURE.md) and [lode/STATE.md](../lode/STATE.md).

# CABOL Extended Specification

This document describes extensions to the CABOL language to support full Cardano smart contract development while maintaining COBOL idioms.

## 1. Multi-dimensional Arrays

CABOL now supports multi-dimensional arrays using COBOL syntax:

```cobol
01 MATRIX.
   05 ROW OCCURS 10 TIMES.
      10 COLUMN OCCURS 5 TIMES PIC 9(4).

* Access with:
MOVE 42 TO COLUMN(3, 7)
IF COLUMN(row-idx, col-idx) > 100
   ...
END-IF
```

## 2. Qualified Field References

Use `OF` or `IN` for qualified field access (COBOL-style):

```cobol
* Field qualification
MOVE FIELD-A OF RECORD-1 TO FIELD-B OF RECORD-2
VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM

* Alternative IN syntax
IF BENEFICIARY IN DATUM-RECORD = SIGNATORY IN TX-INFO
   ...
END-IF
```

## 3. Cryptographic Intrinsic Functions

CABOL provides cryptographic operations as intrinsic functions:

### Hash Functions
```cobol
COMPUTE HASH-RESULT = FUNCTION SHA2-256(INPUT-DATA)
COMPUTE HASH-RESULT = FUNCTION SHA3-256(INPUT-DATA)
COMPUTE HASH-RESULT = FUNCTION BLAKE2B-256(INPUT-DATA)
```

### Signature Verification
```cobol
IF FUNCTION VERIFY-ED25519-SIGNATURE(PUBLIC-KEY, MESSAGE, SIGNATURE)
   CONTINUE
ELSE
   REJECT TRANSACTION BECAUSE "Invalid signature"
END-IF

* Also available:
* FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE
* FUNCTION VERIFY-SCHNORR-SECP256K1-SIGNATURE
```

### Encoding Functions
```cobol
COMPUTE ENCODED-DATA = FUNCTION ENCODE-UTF8(STRING-DATA)
COMPUTE DECODED-STRING = FUNCTION DECODE-UTF8(BYTE-DATA)
```

## 4. ByteString Support

ByteStrings are supported using `USAGE BINARY`:

```cobol
01 BYTE-FIELDS.
   05 HASH-VALUE      PIC X(64) USAGE BINARY.
   05 SIGNATURE       PIC X(64) USAGE BINARY.
   05 PUBLIC-KEY      PIC X(32) USAGE BINARY.
```

### ByteString Operations
```cobol
* Concatenation
COMPUTE RESULT = FUNCTION APPEND-BYTES(BYTES-1, BYTES-2)

* Length
COMPUTE LEN = FUNCTION LENGTH-BYTES(BYTE-STRING)

* Slicing
COMPUTE SLICE = FUNCTION SLICE-BYTES(BYTE-STRING, START-POS, LENGTH)

* Comparison (using standard = operator)
IF HASH-VALUE = EXPECTED-HASH
   ...
END-IF

* Conversion
COMPUTE HEX-STRING = FUNCTION BYTES-TO-HEX(BYTE-STRING)
COMPUTE BYTE-STRING = FUNCTION HEX-TO-BYTES(HEX-STRING)
```

## 5. Transaction Structure

CABOL provides a comprehensive TRANSACTION SECTION in the DATA DIVISION:

```cobol
DATA DIVISION.
TRANSACTION SECTION.
01 TX-INFO.
   05 TX-INPUTS OCCURS 20 TIMES.
      10 TX-INPUT-REF.
         15 TX-ID         PIC X(64) USAGE BINARY.
         15 TX-INDEX      PIC 9(5).
      10 TX-INPUT-OUTPUT.
         15 ADDRESS       PIC X(100).
         15 VALUE-LIST OCCURS 10 TIMES.
            20 POLICY-ID  PIC X(56) USAGE BINARY.
            20 ASSETS OCCURS 10 TIMES.
               25 TOKEN-NAME PIC X(32) USAGE BINARY.
               25 AMOUNT    PIC S9(18) COMP-5.
         15 DATUM-HASH    PIC X(64) USAGE BINARY.
         15 INLINE-DATUM.
            20 DATUM-TYPE PIC X(10).
               88 NO-DATUM   VALUE "NONE".
               88 DATUM-HASH VALUE "HASH".
               88 INLINE     VALUE "INLINE".
            20 DATUM-DATA PIC X(1000).
   
   05 TX-OUTPUTS OCCURS 20 TIMES.
      10 OUTPUT-ADDRESS   PIC X(100).
      10 OUTPUT-VALUE-LIST OCCURS 10 TIMES.
         15 POLICY-ID     PIC X(56) USAGE BINARY.
         15 ASSETS OCCURS 10 TIMES.
            20 TOKEN-NAME PIC X(32) USAGE BINARY.
            20 AMOUNT     PIC S9(18) COMP-5.
      10 OUTPUT-DATUM.
         15 DATUM-TYPE    PIC X(10).
            88 NO-DATUM   VALUE "NONE".
            88 DATUM-HASH VALUE "HASH".
            88 INLINE-DATUM VALUE "INLINE".
         15 DATUM-CONTENT PIC X(1000).
   
   05 TX-SIGNATORIES OCCURS 10 TIMES.
      10 SIGNATORY-PKH    PIC X(56) USAGE BINARY.
   
   05 TX-MINT OCCURS 10 TIMES.
      10 MINT-POLICY-ID   PIC X(56) USAGE BINARY.
      10 MINTED-ASSETS OCCURS 10 TIMES.
         15 TOKEN-NAME    PIC X(32) USAGE BINARY.
         15 MINT-AMOUNT   PIC S9(18) COMP-5.
   
   05 TX-VALID-RANGE.
      10 LOWER-BOUND.
         15 BOUND-TYPE    PIC X(10).
            88 NEG-INFINITY VALUE "NEG-INF".
            88 FINITE-LOWER VALUE "FINITE".
            88 POS-INFINITY VALUE "POS-INF".
         15 BOUND-TIME    PIC S9(18) COMP-5.
         15 BOUND-CLOSED  PIC X.
            88 INCLUSIVE  VALUE "Y".
            88 EXCLUSIVE  VALUE "N".
      10 UPPER-BOUND.
         15 BOUND-TYPE    PIC X(10).
            88 NEG-INFINITY VALUE "NEG-INF".
            88 FINITE-UPPER VALUE "FINITE".
            88 POS-INFINITY VALUE "POS-INF".
         15 BOUND-TIME    PIC S9(18) COMP-5.
         15 BOUND-CLOSED  PIC X.
   
   05 TX-CERTIFICATES OCCURS 10 TIMES.
      10 CERT-TYPE        PIC X(20).
         88 STAKE-REGISTRATION VALUE "STAKE-REG".
         88 STAKE-DEREGISTRATION VALUE "STAKE-DEREG".
         88 STAKE-DELEGATION VALUE "STAKE-DELEG".
         88 POOL-REGISTRATION VALUE "POOL-REG".
         88 POOL-RETIREMENT VALUE "POOL-RETIRE".
      10 CERT-DATA        PIC X(200).
   
   05 TX-WITHDRAWALS OCCURS 10 TIMES.
      10 STAKE-CREDENTIAL PIC X(56) USAGE BINARY.
      10 WITHDRAWAL-AMOUNT PIC S9(18) COMP-5.
```

## 6. Script Context Structure

The complete script context includes purpose and datum/redeemer:

```cobol
01 SCRIPT-PURPOSE.
   05 PURPOSE-TYPE      PIC X(10).
      88 SPENDING       VALUE "SPEND".
      88 MINTING        VALUE "MINT".
      88 REWARDING      VALUE "REWARD".
      88 CERTIFYING     VALUE "CERT".
   05 PURPOSE-DATA.
      10 SPENDING-DATA.
         15 UTXO-REF.
            20 TX-ID     PIC X(64) USAGE BINARY.
            20 OUTPUT-IDX PIC 9(5).
      10 MINTING-DATA.
         15 POLICY-ID   PIC X(56) USAGE BINARY.
      10 REWARD-DATA.
         15 STAKE-CRED  PIC X(56) USAGE BINARY.
      10 CERT-DATA.
         15 CERT-INDEX  PIC 9(3).

01 SCRIPT-TRANSACTION.
   05 TX-INFO           (as defined above).
   05 SCRIPT-PURPOSE    (as defined above).
```

## 7. Special Comparison Operations

The equality operator `=` is overloaded to work with different types:

```cobol
* Numeric comparison
IF AMOUNT = 1000
   ...
END-IF

* String comparison
IF TOKEN-NAME = "MyNFT"
   ...
END-IF

* ByteString comparison (USAGE BINARY)
IF HASH-VALUE = EXPECTED-HASH
   ...
END-IF

* The NOT = operator also works
IF SIGNATURE NOT = EXPECTED-SIGNATURE
   REJECT TRANSACTION
END-IF
```

## 8. Array Membership Testing

The `IN` operator can be used for array membership:

```cobol
* Check if value exists in array
IF BENEFICIARY IN TX-SIGNATORIES
   ...
END-IF

* With OF qualification
IF BENEFICIARY OF DATUM IN SIGNATORIES OF TX-INFO
   ...
END-IF
```

## 9. Special Numeric Functions

Additional numeric operations for blockchain arithmetic:

```cobol
* Modular arithmetic
COMPUTE RESULT = FUNCTION MOD-INTEGER(DIVIDEND, DIVISOR)
COMPUTE RESULT = FUNCTION QUOTIENT-INTEGER(DIVIDEND, DIVISOR)
COMPUTE RESULT = FUNCTION REMAINDER-INTEGER(DIVIDEND, DIVISOR)

* Integer comparisons as boolean FUNCTION operands
COMPUTE OK-FLAG = FUNCTION EQ-INTEGER(LEFT-VALUE, RIGHT-VALUE)
COMPUTE OK-FLAG = FUNCTION LESS-THAN-INTEGER(LEFT-VALUE, RIGHT-VALUE)
COMPUTE OK-FLAG = FUNCTION LE-INTEGER(LEFT-VALUE, RIGHT-VALUE)
```

## 10. Data Conversion Functions

For working with Plutus Data encoding:

```cobol
* Integer to/from Data
COMPUTE DATA-VALUE = FUNCTION I-DATA(INTEGER-VALUE)
COMPUTE INT-VALUE = FUNCTION UN-I-DATA(DATA-VALUE)

* ByteString to/from Data
COMPUTE DATA-VALUE = FUNCTION B-DATA(BYTE-STRING)
COMPUTE BYTE-VALUE = FUNCTION UN-B-DATA(DATA-VALUE)

* List operations
COMPUTE DATA-LIST = FUNCTION LIST-DATA(ITEM-1, ITEM-2, ITEM-3)
COMPUTE ITEM = FUNCTION HEAD-LIST(DATA-LIST)
COMPUTE REST = FUNCTION TAIL-LIST(DATA-LIST)
IF FUNCTION NULL-LIST(DATA-LIST)
   ...
END-IF

* Constructor data
COMPUTE CONSTR = FUNCTION CONSTR-DATA(TAG-NUMBER, FIELD-LIST)

* Serialize Data to CBOR bytes, useful for signed payloads
MOVE FUNCTION SERIALISE-DATA(AMOUNT) TO SIGNED-MESSAGE
```

## 11. Complete Example

Here's a complete example showing the extended syntax:

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. ADVANCED-MULTISIG.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 DATUM-RECORD.
   05 SIGNATORIES OCCURS 5 TIMES.
      10 PUBKEY-HASH    PIC X(28) USAGE BINARY.
   05 THRESHOLD         PIC 9(2).
   05 VALIDITY-WINDOW   PIC S9(18) COMP-5.

01 REDEEMER-RECORD.
   05 ACTION            PIC X(10).
      88 SPEND          VALUE "SPEND".
      88 UPDATE         VALUE "UPDATE".

TRANSACTION SECTION.
01 SCRIPT-TRANSACTION.
   05 TX-INFO.
      (structure as defined above)
   05 SCRIPT-PURPOSE.
      (structure as defined above)

WORKING-STORAGE SECTION.
01 WS-COUNTERS.
   05 VALID-SIGS        PIC 9(2) VALUE 0.
   05 IDX               PIC 9(2).
   05 IDX2              PIC 9(2).

PROCEDURE DIVISION.
VALIDATE-MULTISIG.
    * Must be spending script
    IF NOT SPENDING IN PURPOSE-TYPE OF SCRIPT-PURPOSE
       REJECT TRANSACTION BECAUSE "Wrong script purpose"
    END-IF.
    
    * Count valid signatures
    PERFORM VARYING IDX FROM 1 BY 1 UNTIL IDX > 5
       IF PUBKEY-HASH(IDX) OF DATUM-RECORD NOT = SPACES
          PERFORM VARYING IDX2 FROM 1 BY 1 UNTIL IDX2 > 10
             IF PUBKEY-HASH(IDX) = SIGNATORY-PKH(IDX2) IN TX-INFO
                ADD 1 TO VALID-SIGS
                EXIT PERFORM
             END-IF
          END-PERFORM
       END-IF
    END-PERFORM.
    
    * Check threshold
    IF VALID-SIGS < THRESHOLD OF DATUM-RECORD
       REJECT TRANSACTION BECAUSE "Insufficient signatures"
    END-IF.
    
    * Check time window if UPDATE action
    IF UPDATE IN REDEEMER-RECORD
       IF BOUND-TIME OF LOWER-BOUND IN TX-VALID-RANGE 
          > VALIDITY-WINDOW OF DATUM-RECORD
          REJECT TRANSACTION BECAUSE "Update window expired"
       END-IF
    END-IF.

END CONTRACT ADVANCED-MULTISIG.
```

## Summary

These extensions provide CABOL with:
1. Full access to Cardano transaction data
2. Cryptographic primitives matching Plutus builtins
3. ByteString support with COBOL idioms
4. Multi-dimensional arrays and qualified references
5. Overloaded equality for different types
6. Comprehensive intrinsic functions

All extensions follow COBOL conventions and maintain the language's verbose, business-oriented style while providing the low-level access needed for blockchain smart contracts.
