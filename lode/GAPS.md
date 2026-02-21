# CABOL Implementation Gaps

> Last updated: 2026-02-21

## Severity Levels

- **CRITICAL** — Produces incorrect UPLC; will fail on-chain
- **HIGH** — Feature compiles but behavior is wrong or incomplete
- **MEDIUM** — Missing feature or quality issue
- **LOW** — Improvement opportunity

---

## CRITICAL — Correctness Issues

### ~~GAP-C1: Boolean Encoding Mismatch~~ — RESOLVED

Fixed in Phase 1.2. Now uses native UPLC `Constant (Bool true/false)`.

### ~~GAP-C2: Comparison Operators Crash in Codegen~~ — RESOLVED

Fixed in Phase 1.3. Removed PGt/PGte/PNeq from primop type — they are desugared in CPS transform.

### ~~GAP-C3: Plutus Context Accessors Are Stubs~~ — RESOLVED

Fixed in Phase 2.5. V3 single-parameter validators destructure ScriptContext via `UnConstrData`/`SndPair`/`HeadList`/`TailList`. Obsolete primops (PGetDatum etc.) removed.

### ~~GAP-C4: Assertion Primops Crash~~ — RESOLVED

Fixed in Phase 3.1. Assertion primops removed — ASSERT statements are now expanded entirely in CPS transform using V3 txInfo field access (outputs field 2, mint field 4). No codegen primops needed.

---

## HIGH — Behavioral Issues

### ~~GAP-H1: Hardcoded Field Indices in Codegen Fallback~~ — RESOLVED

Fixed in Phase 1.4. Removed hardcoded fallback, now emits compilation error if field analysis fails.

### ~~GAP-H2: VALIDATE SIGNATURE Hardcoded Bounds~~ — RESOLVED

Fixed in Phase 2.6. Uses NullList-based iteration over signatories extracted from V3 txInfo field 8.

### ~~GAP-H3: SEARCH ALL Not Binary~~ — RESOLVED

Fixed in Phase 4.3. Replaced single-condition stub with iterative list scan via fix combinator using NullList/HeadList/TailList. Linear scan — lists don't support random access.

### ~~GAP-H4: UNSTRING Doesn't Split~~ — RESOLVED

Fixed in Phase 4.2. Proper byte-level scan using SliceByteString/EqualsByteString with recursive delimiter search via fix combinator. Generates static code for each target variable.

### ~~GAP-H5: INSPECT ALL and INSPECT ANY ASSET Are Stubs~~ — RESOLVED

Fixed in Phase 3.2 (INSPECT ANY ASSET — inspects txInfo.mint field) and Phase 4.4 (INSPECT ALL — recursive occurrence counting via EqualsData).

### ~~GAP-H6: Record vs Data Encoding Ambiguity~~ — RESOLVED

Fixed in Production Readiness Phase 1.1. Added explicit `value_encoding = ChurchEncoded | PlutusData` type to CPS AST. Codegen now uses type-safe encoding map instead of string-based `linkage_param_names` heuristic.

---

## MEDIUM — Missing Features

### ~~GAP-M1: No Type System~~ — RESOLVED

Basic type checker added in `src/validation/type_checker.ml`. Classifies PIC strings into Numeric/Alphanumeric/Group/Condition, builds symbol table from WORKING-STORAGE and LINKAGE, checks MOVE type compatibility, verifies arithmetic operands are numeric. Reports warnings (does not block compilation).

### ~~GAP-M2: No Plutus V3 Script Purpose~~ — RESOLVED

Fixed in Phase 2.2-2.5. Added `SCRIPT-PURPOSE. SPENDING/MINTING.` declaration. V3 single-param validators with purpose-specific ScriptInfo destructuring.

### ~~GAP-M3: No PERFORM UNTIL~~ — RESOLVED

Fixed in Phase 4.1. Condition-based loops via fix combinator. Parser rule, AST variant, CPS transform, and all pattern-matching sites updated.

### ~~GAP-M4: No Qualified Field Reference~~ — RESOLVED

Parser already supported `field OF record` and multi-level `field OF group OF record`. CPS transform now resolves LINKAGE qualified fields via Field_resolver and WORKING-STORAGE qualified fields as simple variable lookups (qualifiers are for disambiguation only).

### ~~GAP-M5: No ON SIZE ERROR~~ — RESOLVED

Implemented ON SIZE ERROR / NOT ON SIZE ERROR for ADD, SUBTRACT, COMPUTE. Since UPLC has unbounded integers, overflow cannot occur natively — the normal path always executes. Parser supports END-ADD/END-SUBTRACT/END-COMPUTE scope terminators.

### ~~GAP-M6: No EVALUATE WHEN Ranges~~ — RESOLVED

Implemented WHEN low THRU high in EVALUATE statements. Generates `low <= expr AND expr <= high` comparison in CPS.

### ~~GAP-M7: Validation Not in Pipeline~~ — RESOLVED

Fixed in Phase 1.6. Validation integrated into `compile_command` — runs after parsing, before CPS transform.

### ~~GAP-M8: Dynamic CALL Unsupported~~ — RESOLVED

Implemented compile-time dispatch for CALL with identifier targets. Generates a chain of `equalsByteString` comparisons against known builtin names (sha256, blake2b, etc.) with `TError` fallback for unknown functions. UPLC has no function pointers, so this is the correct approach.

---

## LOW — Quality Issues

### ~~GAP-L1: No Negative Tests~~ — RESOLVED

Added negative tests for parser error paths (missing END-IF, invalid PICTURE clause, unterminated string) and compiler error paths (undefined variable references, invalid CPS transforms). Test file: `test/test_errors.ml`.

### ~~GAP-L2: No Roundtrip Testing~~ — RESOLVED

Added roundtrip testing in `test/test_roundtrip.ml`. All 27 test contracts are parsed, pretty-printed via `ast_pp.ml`, and reparsed. Required ~15 fixes to `ast_pp.ml` to produce parseable output (comparison operators, statement keywords, section formatting, etc.).

### GAP-L3: No Property-Based Testing

No randomized/property-based tests for parser, CPS transform, or codegen.

### ~~GAP-L4: No Watch Mode~~ — RESOLVED

Implemented in Production Readiness Phase 5.4. Uses `find | entr -c` pattern to watch directories for `.cabol` file changes and re-run batch compilation.

### ~~GAP-L5: Scattered Top-Level Test Files~~ — RESOLVED

Removed 12 ad-hoc test files and 21 stale documentation files from repository root. All test contracts are in `test/contracts/`, documentation in `lode/`.
