# CABOL Implementation Roadmap

> Last updated: 2026-02-20

## Priority 1 — Correctness

These must be fixed before adding any new features. A compiler that produces incorrect output is worse than one with fewer features.

### 1.1 Fix Boolean Encoding (GAP-C1)

Replace Church boolean encoding in `codegen_textual.ml` `generate_value` with native UPLC `Constant (Bool b)`. Verify all conditional paths work with native Bool through `IfThenElse`.

**Files:** `codegen_textual.ml`, potentially `cps/transform.ml` if boolean values are created there.

**Validation:** Compile a contract with boolean operations, verify the UPLC uses `(con bool True)` not `(lam t (lam f t))`.

### 1.2 Fix Comparison Operator Desugaring (GAP-C2)

Ensure `PGt`, `PGte`, `PNeq` are desugared in the CPS transform before reaching codegen. Add an assertion in `codegen_textual.ml` `convert_primop` that these never appear (change `failwith` to a proper compiler error with source location).

**Files:** `cps/transform.ml` (add desugaring), `codegen_textual.ml` (change failwith to error).

**Validation:** Compile a contract using `>`, `>=`, `NOT =` comparisons. Verify it compiles without crashing.

### 1.3 Remove Hardcoded Field Index Fallback (GAP-H1)

Remove the hardcoded field-name-to-index mapping in `codegen_textual.ml`. If field analysis doesn't resolve a field, emit a compilation error with the field name and record context.

**Files:** `codegen_textual.ml` (remove fallback), `field_analysis.ml` (ensure coverage).

**Validation:** Golden tests should still pass (they should use field analysis, not the fallback). If any break, fix the field analysis.

### 1.4 Fix VALIDATE SIGNATURE Bounds (GAP-H2)

Replace the hardcoded `max_signatories = 10` with `NullList` check in the recursive loop.

**Files:** `cps/transform.ml` `transform_validate_signature`.

**Validation:** Compile and inspect the UPLC to verify the loop terminates on NullList, not index comparison.

### 1.5 Implement Plutus Context Access (GAP-C3)

Replace `HeadList (* Simplified *)` stubs for PGetDatum, PGetRedeemer, PGetScriptContext, PGetSignatories with proper Plutus V2 script context destructuring.

**Files:** `codegen_textual.ml` `convert_primop`, possibly new helper module for Plutus data layout constants.

**Validation:** Compile a vesting contract that accesses datum fields. Verify the UPLC destructures the script context correctly.

---

## Priority 2 — Technical Debt Cleanup

These don't affect correctness but make the codebase harder to work with.

### 2.1 Delete Dead Code

Remove unreferenced files:
- `src/cps/transform_fixed.ml`
- `src/cps/transform_refactored.ml`
- `src/cps/transform_loc.ml`
- `src/cps/cps_ast_loc.ml`

Consolidate sourcemap viz tools — keep `sourcemap_viz_enhanced_final.ml`, remove the other 5. Update `src/tools/dune`.

### 2.2 Integrate Validation into Pipeline

Wire `src/validation/validator.ml` into the main compilation path in `cabol.ml`. Run validation after parsing but before CPS transform. Emit warnings/errors to stderr.

### 2.3 Re-enable OCaml Warnings

Remove `-w -32-27-26-33-36` from root `dune`. Fix each warning:
- Warning 32/27: Remove unused bindings or prefix with `_`
- Warning 26/33: Remove unused opens
- Warning 36: Remove unused exceptions

### 2.4 Organize Test Files

Move root-level `test_*.ml` and `debug_*.ml` files into `test/` subdirectories. Delete any that are superseded by existing integration tests.

### 2.5 Refactor CPS Transform

Split `transform.ml` into focused modules:
- Statement transformations
- Expression/condition transformations
- Validation/assertion transformations
- Inspect transformations
- Core orchestrator

### 2.6 Extract Mutable Counters

Move `fresh_var_counter`, `loop_counter`, `fresh_cont_counter` out of `cps_ast.ml` into a dedicated `cps_names.ml` module. Add a `reset` function. Document the intentional use of mutability.

---

## Priority 3 — Complete Stub Implementations

### 3.1 UNSTRING with Delimiter Splitting

Implement actual UNSTRING functionality: split source string by delimiter(s), assign parts to target variables in order. Handle POINTER and TALLYING if specified.

**Dependencies:** Need string manipulation UPLC builtins or helper functions.

### 3.2 SEARCH ALL with Binary Search

Implement proper binary search for SEARCH ALL. Requires the table to be sorted (per COBOL semantics). Generate a binary search loop in CPS that accesses array elements by index.

### 3.3 INSPECT ALL with Actual Counting

Replace the placeholder implementation with real character/substring counting. Generate a loop that iterates through the source string.

### 3.4 INSPECT ANY ASSET

Replace the hardcoded `VInt 1` with actual asset counting logic that inspects the transaction context.

**Dependencies:** Requires proper script context access (Priority 1.5).

### 3.5 Dynamic CALL Support

Design and implement a mechanism for CALL with identifier targets. Options:
- Compile-time resolution (require known targets)
- Table of function pointers
- Generate a switch statement on the identifier value

---

## Priority 4 — New Features

### 4.1 Plutus V3 Script Purpose

Add support for script purposes in LINKAGE SECTION. A Plutus V3 validator receives `(Redeemer, ScriptContext)` where ScriptContext contains the purpose. Support:
- Spending (with datum reference)
- Minting (with policy ID)
- Certifying, Rewarding, Voting, Proposing

### 4.2 Type Checking Pass

Add a type checking pass between parsing and CPS transform:
- Verify MOVE source/target compatibility
- Check arithmetic operand types
- Validate blockchain type usage
- Type-check CALL arguments

### 4.3 PERFORM UNTIL

Implement condition-based loops in addition to PERFORM VARYING.

### 4.4 Qualified Field Assignment

Support `MOVE x TO field OF record` for disambiguating same-named fields in different records.

### 4.5 ON SIZE ERROR

Implement arithmetic overflow detection and handler clauses.

### 4.6 pluc Integration

When `pluc` becomes available:
- Add a `cabol run` command that compiles and executes
- Add execution unit benchmarks to the test suite
- Use execution costs to guide optimization pass development

---

## Priority 5 — Optimization

Defer until pluc is available for measurement.

### 5.1 Measure Baseline Costs

Establish execution unit baselines for all test contracts.

### 5.2 Identify Hot Paths

Profile generated UPLC to find costly patterns.

### 5.3 Targeted Optimizations

Based on measurement:
- Inlining for small functions
- Constant propagation across let bindings
- Specialization of generic patterns
- Size reduction (smaller UPLC = lower fees)
