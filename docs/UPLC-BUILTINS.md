# UPLC Builtins in CABOL

This document describes all UPLC (Untyped Plutus Core) builtin functions available in CABOL. These builtins provide low-level operations that CABOL compiles to when generating UPLC code.

## Integer Arithmetic

### Basic Operations
- `addInteger` - Addition: Integer → Integer → Integer
- `subtractInteger` - Subtraction: Integer → Integer → Integer  
- `multiplyInteger` - Multiplication: Integer → Integer → Integer
- `divideInteger` - Division (truncating): Integer → Integer → Integer
- `quotientInteger` - Integer division quotient: Integer → Integer → Integer
- `remainderInteger` - Integer division remainder: Integer → Integer → Integer
- `modInteger` - Modulo operation: Integer → Integer → Integer

### Comparisons
- `equalsInteger` - Equality: Integer → Integer → Bool
- `lessThanInteger` - Less than: Integer → Integer → Bool
- `lessThanEqualsInteger` - Less than or equal: Integer → Integer → Bool

  CABOL exposes these as `FUNCTION EQ-INTEGER(x, y)` /
  `FUNCTION EQUALS-INTEGER(x, y)`, `FUNCTION LT-INTEGER(x, y)` /
  `FUNCTION LESS-THAN-INTEGER(x, y)`, and
  `FUNCTION LE-INTEGER(x, y)` /
  `FUNCTION LESS-THAN-EQUALS-INTEGER(x, y)`.

## ByteString Operations

### Basic Operations
- `appendByteString` - Concatenation: ByteString → ByteString → ByteString
- `consByteString` - Prepend byte: Integer → ByteString → ByteString
- `sliceByteString` - Extract substring: Integer → Integer → ByteString → ByteString
- `lengthOfByteString` - Get length: ByteString → Integer
- `indexByteString` - Get byte at index: ByteString → Integer → Integer

### Comparisons
- `equalsByteString` - Equality: ByteString → ByteString → Bool
- `lessThanByteString` - Lexicographic less than: ByteString → ByteString → Bool
- `lessThanEqualsByteString` - Lexicographic less than or equal: ByteString → ByteString → Bool

### Bitwise Operations
- `andByteString` - Bitwise AND: ByteString → ByteString → ByteString
- `orByteString` - Bitwise OR: ByteString → ByteString → ByteString
- `xorByteString` - Bitwise XOR: ByteString → ByteString → ByteString
- `complementByteString` - Bitwise complement: ByteString → ByteString
- `shiftByteString` - Bit shift: ByteString → Integer → ByteString
- `rotateByteString` - Bit rotate: ByteString → Integer → ByteString
- `testBitByteString` - Test bit at position: ByteString → Integer → Bool
- `writeBitByteString` - Set bit at position: ByteString → Integer → Bool → ByteString
- `replicateByte` - Create ByteString of repeated byte: Integer → Integer → ByteString

## String Operations

- `appendString` - Concatenation: String → String → String
- `equalsString` - Equality: String → String → Bool
- `encodeUtf8` - Convert to ByteString: String → ByteString
- `decodeUtf8` - Convert from ByteString: ByteString → String

## Cryptographic Operations

### Hash Functions
- `sha2_256` - SHA-256 hash: ByteString → ByteString
- `sha3_256` - SHA3-256 hash: ByteString → ByteString
- `blake2b_256` - BLAKE2b-256 hash: ByteString → ByteString
- `blake2b_224` - BLAKE2b-224 hash: ByteString → ByteString
- `keccak_256` - Keccak-256 hash: ByteString → ByteString

### Signature Verification
- `verifyEd25519Signature` - Ed25519 signature verification: ByteString → ByteString → ByteString → Bool
- `verifyEcdsaSecp256k1Signature` - ECDSA secp256k1 verification: ByteString → ByteString → ByteString → Bool
- `verifySchnorrSecp256k1Signature` - Schnorr secp256k1 verification: ByteString → ByteString → ByteString → Bool

### CABOL V3 Signature Helpers

- `CALL "count-signatures-in" USING present signer ... RETURNING n`
  counts transaction signatories from fixed `(present-flag, signer-pkh)`
  pairs. For each flag equal to `1`, the corresponding signer must be
  present in `txInfo.signatories`; otherwise the validator rejects.
  The returned integer is the number of present-and-valid pairs.

### BLS12-381 Operations

#### G1 Element Operations
- `bls12_381_G1_add` - Point addition: G1Element → G1Element → G1Element
- `bls12_381_G1_neg` - Point negation: G1Element → G1Element
- `bls12_381_G1_scalarMul` - Scalar multiplication: Integer → G1Element → G1Element
- `bls12_381_G1_equal` - Equality check: G1Element → G1Element → Bool
- `bls12_381_G1_hashToGroup` - Hash to curve: ByteString → ByteString → G1Element
- `bls12_381_G1_compress` - Compress point: G1Element → ByteString
- `bls12_381_G1_uncompress` - Decompress point: ByteString → G1Element

#### G2 Element Operations
- `bls12_381_G2_add` - Point addition: G2Element → G2Element → G2Element
- `bls12_381_G2_neg` - Point negation: G2Element → G2Element
- `bls12_381_G2_scalarMul` - Scalar multiplication: Integer → G2Element → G2Element
- `bls12_381_G2_equal` - Equality check: G2Element → G2Element → Bool
- `bls12_381_G2_hashToGroup` - Hash to curve: ByteString → ByteString → G2Element
- `bls12_381_G2_compress` - Compress point: G2Element → ByteString
- `bls12_381_G2_uncompress` - Decompress point: ByteString → G2Element

#### Pairing Operations
- `bls12_381_millerLoop` - Miller loop: G1Element → G2Element → MlResult
- `bls12_381_mulMlResult` - Multiply Miller loop results: MlResult → MlResult → MlResult
- `bls12_381_finalVerify` - Final verification: MlResult → MlResult → Bool

## Control Flow

- `ifThenElse` - Conditional: ∀a. Bool → a → a → a
- `chooseUnit` - Unit choice: ∀a. Unit → a → a
- `trace` - Debug trace: ∀a. String → a → a

## Data Type Operations

### Pairs
- `fstPair` - First element: ∀a b. Pair a b → a
- `sndPair` - Second element: ∀a b. Pair a b → b

### Lists
- `chooseList` - List choice: ∀a b. List a → b → b → b
- `mkCons` - Construct list: ∀a. a → List a → List a
- `headList` - First element: ∀a. List a → a
- `tailList` - Rest of list: ∀a. List a → List a
- `nullList` - Check if empty: ∀a. List a → Bool

### Data (Scott-encoded)
- `chooseData` - Data choice: ∀a. Data → a → a → a → a → a → a
- `constrData` - Construct data: Integer → List Data → Data
- `mapData` - Map data: List (Pair Data Data) → Data
- `listData` - List data: List Data → Data
- `iData` - Integer data: Integer → Data
- `bData` - ByteString data: ByteString → Data
- `unConstrData` - Deconstruct constructor: Data → Pair Integer (List Data)
- `unMapData` - Deconstruct map: Data → List (Pair Data Data)
- `unListData` - Deconstruct list: Data → List Data
- `unIData` - Extract integer: Data → Integer
- `unBData` - Extract ByteString: Data → ByteString
- `equalsData` - Data equality: Data → Data → Bool
- `serialiseData` - Serialize to CBOR: Data → ByteString.
  CABOL exposes this as `FUNCTION SERIALISE-DATA(x)` (also accepted
  with American spelling `SERIALIZE-DATA`); native integer/bytes
  operands are lifted to Plutus `Data` before serialization.

### Data Helpers
- `mkPairData` - Make data pair: Data → Data → Pair Data Data
- `mkNilData` - Empty data list: Unit → List Data
- `mkNilPairData` - Empty data pair list: Unit → List (Pair Data Data)

## Type Conversions

- `integerToByteString` - Convert integer to ByteString: Bool → Integer → Integer → ByteString
  - First Bool: use big-endian if True, little-endian if False
  - First Integer: width in bytes (0 for minimal width)
  - Second Integer: the integer to convert
- `byteStringToInteger` - Convert ByteString to integer: Bool → ByteString → Integer
  - Bool: interpret as big-endian if True, little-endian if False

## Usage in CABOL

While CABOL provides high-level COBOL-like syntax, understanding these builtins is important for:

1. **Performance optimization** - Knowing what operations compile to which builtins
2. **Advanced features** - Using cryptographic operations for blockchain applications
3. **Debugging** - Understanding the generated UPLC code
4. **Extending CABOL** - Adding new features that map to specific builtins

### Example: Using Bitwise Operations

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. bitwise-example.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 FLAGS PIC X(4) USAGE BINARY VALUE X"00000000".
    01 MASK  PIC X(4) USAGE BINARY VALUE X"000000FF".

PROCEDURE DIVISION.
    MAIN.
        * In CABOL, bitwise operations would be exposed through
        * COMPUTE statements or special functions
        * (exact syntax to be determined in future phases)
        ACCEPT.

END CONTRACT bitwise-example.
```

### Example: Using BLS12-381 for Zero-Knowledge Proofs

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. zk-verify.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 PROOF-DATA.
        05 G1-POINT PIC X(96) USAGE BINARY.
        05 G2-POINT PIC X(192) USAGE BINARY.

PROCEDURE DIVISION.
    MAIN.
        * BLS operations would be exposed through special
        * CABOL functions for pairing-based cryptography
        * (exact syntax to be determined in future phases)
        ACCEPT.

END CONTRACT zk-verify.
```

## Future Enhancements

As CABOL evolves, we plan to:

1. Add high-level COBOL-style syntax for common builtin patterns
2. Provide standard library functions that combine multiple builtins
3. Create specialized data types for cryptographic operations
4. Add compile-time optimizations that leverage specific builtin properties
