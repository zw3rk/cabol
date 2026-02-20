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

### GAP-C4: Assertion Primops Crash

**Location:** `codegen_textual.ml` `convert_primop`

`PAssertOutputHasValue`, `PAssertOutputHasDatum`, `PAssertOutputMatches`, and `PAssertMintedValue` all hit `failwith "Assertions require context access"`.

**Impact:** ASSERT statements in CABOL will crash the compiler at the codegen stage.

**Fix:** Implement context access (depends on GAP-C3) then implement assertion logic on top.

---

## HIGH — Behavioral Issues

### ~~GAP-H1: Hardcoded Field Indices in Codegen Fallback~~ — RESOLVED

Fixed in Phase 1.4. Removed hardcoded fallback, now emits compilation error if field analysis fails.

### ~~GAP-H2: VALIDATE SIGNATURE Hardcoded Bounds~~ — RESOLVED

Fixed in Phase 2.6. Uses NullList-based iteration over signatories extracted from V3 txInfo field 8.

### GAP-H3: SEARCH ALL Not Binary

**Location:** `transform.ml` (SearchAll case)

SEARCH ALL is documented as binary search on a sorted table but is implemented as a simple conditional (TIf on the when-clause condition). It evaluates only the first matching condition, not searching through the table.

**Impact:** SEARCH ALL behaves differently from COBOL specification. May produce incorrect results on unsorted data or when multiple entries could match.

### GAP-H4: UNSTRING Doesn't Split

**Location:** `transform.ml` `transform_unstring_stmt`

UNSTRING should split a source string by delimiters into multiple target variables. Current implementation copies the entire source to the first target only. Remaining targets are ignored.

**Impact:** Any CABOL program using UNSTRING with delimiters gets wrong results.

### GAP-H5: INSPECT ALL and INSPECT ANY ASSET Are Stubs

**Location:** `transform.ml` (InspectAll and InspectAnyAsset cases)

- InspectAll uses a placeholder with `VBuiltin "fix"` and `mk_var "placeholder"` — will crash at runtime
- InspectAnyAsset hardcodes `VInt 1` — always returns 1 regardless of actual assets

### GAP-H6: Record vs Data Encoding Ambiguity

WORKING-STORAGE records are encoded as nested pairs (Church encoding), while LINKAGE parameters are encoded as Plutus `Data` (via `UnConstrData`). There is no clear contract about which encoding is used where, and no validation that code accessing a record uses the correct encoding.

**Impact:** If codegen picks the wrong access pattern for a data structure, the generated UPLC will fail at runtime.

---

## MEDIUM — Missing Features

### GAP-M1: No Type System

There is no type checking at any compilation stage. Type errors (e.g., MOVE of string to numeric field, arithmetic on PKH values) are not caught until UPLC runtime.

### ~~GAP-M2: No Plutus V3 Script Purpose~~ — RESOLVED

Fixed in Phase 2.2-2.5. Added `SCRIPT-PURPOSE. SPENDING/MINTING.` declaration. V3 single-param validators with purpose-specific ScriptInfo destructuring.

### GAP-M3: No PERFORM UNTIL

Only PERFORM VARYING (counted loops) is implemented. PERFORM UNTIL (condition-based loops) is not.

### GAP-M4: No Qualified Field Reference

`MOVE x TO field OF record` syntax for disambiguating same-named fields in different records is not implemented.

### GAP-M5: No ON SIZE ERROR

Arithmetic overflow handling via `ON SIZE ERROR` / `NOT ON SIZE ERROR` is not implemented.

### GAP-M6: No EVALUATE WHEN Ranges

EVALUATE WHEN with ranges (`WHEN 1 THRU 5`) is not implemented.

### ~~GAP-M7: Validation Not in Pipeline~~ — RESOLVED

Fixed in Phase 1.6. Validation integrated into `compile_command` — runs after parsing, before CPS transform.

### GAP-M8: Dynamic CALL Unsupported

CALL with an identifier (variable function name) generates `TError` at compile time. Only CALL with string literals to known builtins works.

---

## LOW — Quality Issues

### GAP-L1: No Negative Tests

The test suite has golden tests for successful compilation but no tests for expected failures (parse errors, validation errors, type mismatches).

### GAP-L2: No Roundtrip Testing

No tests verify that parse → pretty-print → reparse produces the same AST.

### GAP-L3: No Property-Based Testing

No randomized/property-based tests for parser, CPS transform, or codegen.

### GAP-L4: No Watch Mode

`cabol watch` is stubbed with a TODO comment. The `-w` flag exists but the implementation is missing.

### GAP-L5: Scattered Top-Level Test Files

~15 test/debug files at the repository root (test_*.ml, debug_*.ml, trace_*.ml) are not organized into the test/ directory structure.
