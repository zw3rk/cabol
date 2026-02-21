# CABOL Implementation Roadmap

> Last updated: 2026-02-21

## Completed Work

All Priority 1 (Correctness), Priority 2 (Debt Cleanup), and Priority 3 (Stub Implementations) items from the original roadmap are now resolved. Key milestones:

- **Boolean encoding** — Native UPLC Bool constants
- **Comparison operators** — PGt/PGte/PNeq removed from primop type, desugared in CPS
- **Hardcoded field indices** — Removed, compilation error if field analysis fails
- **VALIDATE SIGNATURE** — NullList-based iteration over V3 txInfo signatories
- **Plutus V3** — Single-param validators with purpose-specific ScriptContext destructuring
- **Dead code cleanup** — Removed ~3,200 lines of dead code
- **Validation pipeline** — Integrated after parsing, before CPS transform
- **OCaml warnings** — Re-enabled and all fixed
- **UNSTRING** — Byte-level delimiter splitting via SliceByteString
- **SEARCH ALL** — Iterative list scan via fix combinator
- **INSPECT ALL/ANY ASSET** — Recursive counting and txInfo.mint inspection
- **PERFORM UNTIL** — Condition-based loops
- **EVALUATE WHEN ranges** — THRU/THROUGH support
- **ON SIZE ERROR** — ADD/SUBTRACT/COMPUTE with END-ADD/END-SUBTRACT/END-COMPUTE
- **pluc integration** — Parse validation and evaluation targets in Makefile

---

## Priority 1 — Remaining Quality Issues

### 1.1 Resolve Record vs Data Encoding Ambiguity (GAP-H6)

WORKING-STORAGE records use nested pairs (Church encoding), LINKAGE parameters use Plutus Data (via UnConstrData). No compile-time validation prevents mixing the two access patterns.

**Approach:** Add a tagging mechanism in the CPS context that tracks whether a variable holds a Church-encoded record or Plutus Data. Emit a compilation error if the wrong access pattern is used.

**Files:** `src/cps/transform.ml`, `src/uplc/codegen_textual.ml`

### 1.2 Add Negative Tests (GAP-L1)

Add test cases for expected failures:
- Parse errors (missing keywords, malformed syntax)
- Validation errors (duplicate symbols, undefined references)
- CPS transform errors (unsupported patterns)

**Files:** `test/test_errors.ml` (new)

### 1.3 Refactor CPS Transform

`transform.ml` is the largest file (~1,200 lines). Split into focused modules:
- Statement transformations
- Expression/condition transformations
- Validation/assertion transformations
- Core orchestrator

---

## Priority 2 — Language Completeness

### 2.1 Basic Type Checking (GAP-M1)

Add a type checking pass between parsing and CPS transform:
- Verify MOVE source/target type compatibility
- Check arithmetic operand types (numeric only)
- Validate blockchain type usage
- Type-check CALL arguments

### 2.2 Dynamic CALL Support (GAP-M8)

Design mechanism for CALL with identifier targets. Options:
- Compile-time resolution (require all targets to be known)
- Generate a switch statement on identifier value
- Table of function pointers

### 2.3 MOVE CORRESPONDING

Implement MOVE CORRESPONDING for group-to-group field transfer based on matching field names.

---

## Priority 3 — Optimization (requires pluc)

### 3.1 Measure Baseline Costs

Establish execution unit baselines for all test contracts using pluc.

### 3.2 Identify Hot Paths

Profile generated UPLC to find costly patterns.

### 3.3 Targeted Optimizations

Based on measurement:
- Inlining for small functions
- Constant propagation across let bindings
- Specialization of generic patterns
- Size reduction (smaller UPLC = lower fees)

---

## Priority 4 — Developer Experience

### 4.1 Watch Mode (GAP-L4)

Implement `cabol watch` for automatic recompilation on file changes.

### 4.2 Roundtrip Testing (GAP-L2)

Add parse → pretty-print → reparse tests to validate AST fidelity.

### 4.3 Property-Based Testing (GAP-L3)

Add randomized testing for parser, CPS transform, and codegen.

### 4.4 cabol run Command

When pluc is stable, add a `cabol run` command that compiles and executes UPLC with mock data for testing.
