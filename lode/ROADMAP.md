# CABOL Implementation Roadmap

> Last updated: 2026-02-21

## Completed Work

All Priority 1 (Correctness), Priority 2 (Debt Cleanup), and Priority 3 (Stub Implementations) items from the original roadmap are now resolved. The Production Readiness plan (Phases 1-5) is complete. Key milestones:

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

### Production Readiness (Phases 1-5)

- **Phase 1.1: Encoding ambiguity (GAP-H6)** — Type-safe `value_encoding` in CPS context
- **Phase 1.2: Counter determinism** — All 8 global counters reset at pipeline start
- **Phase 1.3: Source map serialization** — Data/List/Pair constants properly serialized
- **Phase 1.4: Stale API** — Fixed test_cps.ml Parse API call
- **Phase 2: pluc integration** — Added to flake.nix, fixed Makefile targets, structural validation always-on
- **Phase 3: Cleanup** — Deleted orphaned files, consolidated location tracking and error reporting
- **Phase 4.1: PERFORM THRU** — Execute range of paragraphs in declaration order
- **Phase 4.2: MOVE CORRESPONDING** — Group-to-group field transfer by matching leaf names
- **Phase 4.3: INSPECT REPLACING** — Byte-level replacement (ALL/FIRST/LEADING modes)
- **Phase 5.1: LSP type safety** — Replaced Obj.magic with DocumentUri.t_of_yojson
- **Phase 5.2: LSP dead code** — Removed unused parse_error_to_diagnostic stub
- **Phase 5.3: LSP warnings** — Re-enabled and fixed all warnings
- **Phase 5.4: Watch mode** — `cabol watch` via find + entr

---

## Priority 1 — Remaining Quality Issues

### 1.1 Basic Type Checking (GAP-M1)

Add a type checking pass between parsing and CPS transform:
- Verify MOVE source/target type compatibility
- Check arithmetic operand types (numeric only)
- Validate blockchain type usage
- Type-check CALL arguments

**Files:** `src/validation/type_checker.ml` (new)

### 1.2 Roundtrip Testing (GAP-L2)

Add parse → pretty-print → reparse tests to validate AST fidelity. Requires ast_pp.ml to produce parseable output.

### 1.3 Property-Based Testing (GAP-L3)

Add randomized testing for parser, CPS transform, and codegen.

---

## Priority 2 — Language Completeness

### 2.1 Dynamic CALL Support (GAP-M8)

Design mechanism for CALL with identifier targets. Options:
- Compile-time resolution (require all targets to be known)
- Generate a switch statement on identifier value
- Table of function pointers

### 2.2 Desugaring Pass (DEBT-D2)

Insert a pass between parsing and CPS that simplifies complex forms:
- Comparison normalization
- Complex statement decomposition
Makes CPS transform simpler and independently testable.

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

### 4.1 cabol run Command

When pluc is stable, add a `cabol run` command that compiles and executes UPLC with mock data for testing.

### 4.2 Menhir Conflict Resolution

23 parser conflicts (3 shift/reduce, 20 reduce/reduce) are all benign:
- Shift/reduce: NOT token ambiguity in ON SIZE ERROR (standard dangling-else)
- Reduce/reduce: IDENTIFIER ambiguity after IF LPAREN (condition_term vs operand)

These do not affect correctness (Menhir's default resolution is correct for all cases) but could be resolved for cleanliness.
