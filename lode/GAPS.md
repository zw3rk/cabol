# CABOL Implementation Gaps

> Last updated: 2026-02-22

## Severity Levels

- **CRITICAL** — Produces incorrect UPLC; will fail on-chain
- **HIGH** — Feature compiles but behavior is wrong or incomplete
- **MEDIUM** — Missing feature or quality issue
- **LOW** — Improvement opportunity

---

## CRITICAL — Correctness Issues

All previously identified CRITICAL gaps (C1–C4) are **RESOLVED**.

---

## HIGH — Behavioral Issues

All previously identified HIGH gaps (H1–H6) are **RESOLVED**.

### GAP-H7: LINKAGE Positional Field Mapping for V3 Context (Partially Resolved)

FIELD-INDEX clause now allows explicit txInfo field position overrides
(e.g., `FIELD-INDEX MINT` → position 4). The AST, parser, field analysis,
and validator all support this clause. However, the codegen only uses
the overridden position for **direct** group field access. Sub-field access
(e.g., `SCR-MINTED-QUANTITY(1)` within `SCR-MINTED-VALUE FIELD-INDEX MINT`)
still uses the leaf's position within its immediate parent, not multi-level
UnConstrData chains through the group's overridden position.

**Remaining:** Codegen needs hierarchical field access — destructure at
each group level using the group's position, then access the sub-field
within the destructured result.

**Impact:** Direct group access uses FIELD-INDEX correctly. Sub-field
access within groups still reads from wrong txInfo position.

### GAP-H8: INSPECT TALLYING Type Mismatch for TxInInfo

INSPECT TALLYING uses `EqualsData` to compare each list element against
the search identifier. For txInfo.inputs (list of TxInInfo), each element
is `Constr 0 [TxOutRef, TxOut]`, but a SELECT UTXO-REFERENCE creates a
standalone TxOutRef. Comparing TxInInfo against TxOutRef always returns false.

**Impact:** nft-mint's authority UTXO check will never find a match at runtime.

**Fix needed:** INSPECT should extract sub-fields before comparison, or
provide a specialized UTXO-lookup primitive.

### GAP-H9: Array Element Assignment Not Implemented

`MOVE value TO array-item(index)` and similar array element writes compile
but produce `TError "Array assignment not yet implemented"` at runtime.

**Impact:** Contracts that write to OCCURS array elements will fail at runtime.

---

## MEDIUM — Missing Features

### GAP-M9: Named V3 TxInfo Field Access (Resolved)

Resolved by FIELD-INDEX clause. LINKAGE sub-fields can now specify their
txInfo field position by name (`FIELD-INDEX MINT`) or integer (`FIELD-INDEX 4`).
Names resolve at parse time via `Plutus_v3.txinfo_field_of_name`.

### GAP-M10: SELECT SCRIPT-HASH Not Implemented

The parser accepts `SELECT name ASSIGN TO SCRIPT-HASH "hash".` but the
CPS transform silently ignores it. Contracts using reference scripts will
compile without error but the script hash won't be bound.

---

## LOW — Quality Issues

### GAP-L3: No Property-Based Testing

No randomized/property-based tests for parser, CPS transform, or codegen.
Requires QCheck dependency (flake.nix change + environment reload).

### GAP-L6: Test Coverage Gaps

13 DONE features lack dedicated contract tests:
STRING, UNSTRING, SEARCH/SEARCH ALL, CALL (literal/identifier),
INSPECT (TALLYING/REPLACING/ALL/ANY ASSET), PERFORM THRU,
MOVE CORRESPONDING, ASSERT.

### GAP-L7: Parser Error Accumulation

`validate_program` in parse.ml only returns the first validation error.
Should accumulate and report all errors for better developer experience.

### GAP-L8: LSP Analysis Engine Dead Code

`analysis_engine.ml` references non-existent type constructors (TInt, TBool,
EVar, EInt, SLet, etc.) — remnants of a failed refactoring. The module
compiles but these code paths are unreachable.

---

## Resolved Gaps (Summary)

| Gap | Resolution |
|-----|------------|
| GAP-C1: Boolean encoding | Native UPLC Bool constants |
| GAP-C2: Comparison operators | Desugared in CPS |
| GAP-C3: Plutus context stubs | V3 ScriptContext destructuring |
| GAP-C4: Assertion primops | CPS-expanded via txInfo fields |
| GAP-H1: Hardcoded field indices | Compilation error on failure |
| GAP-H2: VALIDATE SIGNATURE bounds | NullList iteration |
| GAP-H3: SEARCH ALL | Fix combinator iteration |
| GAP-H4: UNSTRING | Byte-level scan |
| GAP-H5: INSPECT stubs | Full implementations |
| GAP-H6: Encoding ambiguity | Type-safe value_encoding |
| GAP-M1: Type system | Basic PIC-type checker |
| GAP-M2: No V3 script purpose | Purpose-specific preambles |
| GAP-M3: No PERFORM UNTIL | Fix combinator loops |
| GAP-M4: No qualified fields | Field resolver |
| GAP-M5: No ON SIZE ERROR | Scope terminators |
| GAP-M6: No EVALUATE ranges | THRU/THROUGH support |
| GAP-M7: Validation not in pipeline | Post-parse integration |
| GAP-M8: Dynamic CALL | Compile-time dispatch |
| GAP-L1: No negative tests | Parser + compiler error tests |
| GAP-L2: No roundtrip testing | 27 roundtrip tests |
| GAP-L4: No watch mode | find + entr |
| GAP-L5: Scattered test files | Consolidated to test/ + lode/ |
