# CABOL Implementation Gaps

> Last updated: 2026-02-20

## Severity Levels

- **CRITICAL** — Produces incorrect UPLC; will fail on-chain
- **HIGH** — Feature compiles but behavior is wrong or incomplete
- **MEDIUM** — Missing feature or quality issue
- **LOW** — Improvement opportunity

---

## CRITICAL — Correctness Issues

### GAP-C1: Boolean Encoding Mismatch

**Location:** `codegen_textual.ml` `generate_value` (VBool case)

The compiler encodes booleans as Church booleans (`λt.λf.t` for true, `λt.λf.f` for false), but UPLC `IfThenElse` is a builtin that operates on native `Bool` constants. Comparison builtins like `EqualsInteger` and `LessThanInteger` return native `Bool`, not Church booleans.

**Impact:** If a boolean value produced by `VBool true` is compared against a builtin result, the representations are incompatible. The `IfThenElse` codegen uses Force/Delay which works for Church booleans but is redundant for native Bool — and mixing the two in the same program will cause runtime failures.

**Fix:** Use native UPLC `Constant (Bool true)` / `Constant (Bool false)` everywhere. Remove Church encoding entirely.

### GAP-C2: Comparison Operators Crash in Codegen

**Location:** `codegen_textual.ml` `convert_primop`

`PGt`, `PGte`, and `PNeq` hit `failwith` in the UPLC codegen. They should be desugared in the CPS transform into `PLt`/`PLte`/`PEq` with argument flipping or negation, but there is no validation that this desugaring actually happened before codegen runs.

**Impact:** Any CABOL program using `>`, `>=`, or `NOT =` comparisons in a context that doesn't get desugared will crash the compiler.

**Fix:** Either (a) desugar in CPS transform and add an inter-stage assertion, or (b) implement them directly in codegen.

### GAP-C3: Plutus Context Accessors Are Stubs

**Location:** `codegen_textual.ml` `convert_primop`

`PGetDatum`, `PGetRedeemer`, `PGetScriptContext`, and `PGetSignatories` are all mapped to `HeadList` with a `(* Simplified *)` comment. Real Plutus V2/V3 scripts receive a single `Data` argument that must be destructured using `UnConstrData`, field indexing into the script context structure, etc.

**Impact:** Any compiled contract that accesses datum, redeemer, or script context will produce incorrect UPLC that accesses the wrong data.

**Fix:** Implement proper Plutus script context destructuring according to the Plutus ledger API data encoding.

### GAP-C4: Assertion Primops Crash

**Location:** `codegen_textual.ml` `convert_primop`

`PAssertOutputHasValue`, `PAssertOutputHasDatum`, `PAssertOutputMatches`, and `PAssertMintedValue` all hit `failwith "Assertions require context access"`.

**Impact:** ASSERT statements in CABOL will crash the compiler at the codegen stage.

**Fix:** Implement context access (depends on GAP-C3) then implement assertion logic on top.

---

## HIGH — Behavioral Issues

### GAP-H1: Hardcoded Field Indices in Codegen Fallback

**Location:** `codegen_textual.ml` TSelect fallback path

When field analysis fails, the codegen falls back to a hardcoded mapping of field names to indices (BENEFICIARY-PKH → 0, DEADLINE-TIMESTAMP → 1, etc.). Unknown fields default to index 0 with a stderr warning.

**Impact:** Any contract using field names not in the hardcoded list silently accesses the wrong field. This is a silent correctness bug.

**Fix:** Remove the hardcoded fallback entirely. If field analysis fails, emit a compilation error.

### GAP-H2: VALIDATE SIGNATURE Hardcoded Bounds

**Location:** `transform.ml` `transform_validate_signature`

The implementation iterates over signatories with `max_signatories = 10`. If a transaction has more than 10 signatories, the check silently fails to find matches beyond index 9.

**Impact:** Contracts checking signatures in transactions with many signatories may incorrectly reject valid transactions.

**Fix:** Use `NullList` to check for list end instead of hardcoded bounds.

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

### GAP-M2: No Plutus V3 Script Purpose

The compiler doesn't handle Plutus V3 script purposes (Spending, Minting, Certifying, Rewarding, Voting, Proposing). All contracts are treated as generic validators.

### GAP-M3: No PERFORM UNTIL

Only PERFORM VARYING (counted loops) is implemented. PERFORM UNTIL (condition-based loops) is not.

### GAP-M4: No Qualified Field Reference

`MOVE x TO field OF record` syntax for disambiguating same-named fields in different records is not implemented.

### GAP-M5: No ON SIZE ERROR

Arithmetic overflow handling via `ON SIZE ERROR` / `NOT ON SIZE ERROR` is not implemented.

### GAP-M6: No EVALUATE WHEN Ranges

EVALUATE WHEN with ranges (`WHEN 1 THRU 5`) is not implemented.

### GAP-M7: Validation Not in Pipeline

`src/validation/validator.ml` implements comprehensive semantic checks (naming, data, statement, linkage validation) but is NOT integrated into the main compilation pipeline. It exists as an independent module.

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
