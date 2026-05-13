# CABOL Implementation Gaps

> Last updated: 2026-05-13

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

All previously identified HIGH gaps (H1–H9) are **RESOLVED** as of 2026-05-13.

### GAP-H7: LINKAGE Positional Field Mapping for V3 Context (Resolved)

Multi-level hierarchical codegen now chains UnConstrData destructuring
at each FIELD-INDEX group level. For `SCR-MINTED-QUANTITY(1)` within
`SCR-MINTED-VALUE FIELD-INDEX MINT`:
1. Group access: UnConstrData → SndPair → TailList^4 → HeadList (MINT)
2. Array index: HeadList (COBOL 1-based → 0-based)
3. Sub-field: UnConstrData → SndPair → TailList^2 → HeadList (QUANTITY)

**Remaining limitation:** Multi-level UnConstrData works for Constr-based
txInfo fields (INPUTS → TxInInfo, OUTPUTS → TxOut). It does NOT work for
Map-based fields (MINT → Value = Map CurrencySymbol (Map TokenName Integer)).
Sub-field access within Map elements requires type-aware codegen with
UnMapData + FstPair/SndPair patterns. Deferred to future work.

### GAP-H8: INSPECT TALLYING Type Mismatch for TxInInfo (Resolved)

`InspectIdentifier` now uses `PEqualsData` (not the integer-only `PEq`),
projects field 0 of each `TxInInfo` head when `for_what` is a SELECT
UTXO-REFERENCE binding (`Constr 0 [TxOutRef, TxOut]` → `TxOutRef`), and
extracts the iterated list via `with_iter_list` when the target carries
a `FIELD-INDEX` clause (`SCR-INPUTS` → `txInfo.inputs` via
`unListData(headList(sndPair(unConstrData txinfo)))`).

Fixing this exposed and required fixing three pre-existing latent bugs:
the `sequence` combinator silently dropped nested `TLet` bodies (so
INSPECT's tally binding was lost); `PERFORM VARYING / UNTIL` passed
LINKAGE-bound accumulators as bare `TVar`, surfacing as free variables
once the loop actually ran; bytestring textual rendering emitted
`\NNN` decimal escapes that the pluc parser rejects.

Three new pluc integration scenarios cover the reject paths (authority
not spent / two assets minted / wrong quantity). The happy-path
acceptance is blocked by Map-field navigation, tracked separately.

### GAP-H9: Array Element Assignment (Resolved for static indices)

`ListUpdate.update_at_index` now builds a fresh list via
`headList` / `tailList` / `mkCons` chains and binds it to the array's
name, allowing `MOVE value TO arr(N)` and the same pattern for ADD /
SUBTRACT into array elements. Dynamic-index updates remain stubbed
(runtime `TError`) — they need a recursive `fix`-based traversal.

A WS-OCCURS initialization issue is left open: `01 G. 05 NUMS PIC 9(5)
OCCURS 3 TIMES VALUE ZERO.` binds `NUMS` to the integer `0` instead of
a Plutus list, so end-to-end runtime acceptance of a fully-WS array
contract is still blocked. The same bug exists for WS-array READ paths
and predates GAP-H9.

---

## MEDIUM — Missing Features

### GAP-M9: Named V3 TxInfo Field Access (Resolved)

Resolved by FIELD-INDEX clause. LINKAGE sub-fields can now specify their
txInfo field position by name (`FIELD-INDEX MINT`) or integer (`FIELD-INDEX 4`).
Names resolve at parse time via `Plutus_v3.txinfo_field_of_name`.

### GAP-M10: SELECT SCRIPT-HASH (Resolved)

`SelectScript` now binds the named identifier to a Data ByteString
(`B hash_bytes`) via `PBData`, mirroring the existing `SelectUtxo`
path. The bound value is directly comparable via `PEqualsData` against
script hashes pulled from `TxInInfo.outputs` / reference scripts /
etc. Tested via `test/contracts/select_script_hash.cabol`.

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

### GAP-L8: LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted (no dune target referenced it
and it referenced non-existent AST type constructors). Four stale test
files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) flagged in DEBT.md were also removed.

### GAP-N1: New — Map-Field Navigation for FIELD-INDEX

`SCR-MINTED-VALUE FIELD-INDEX MINT` types as `Map CurrencySymbol (Map
TokenName Integer)`, but our hierarchical codegen treats every group
field as a Constr (`UnConstrData → SndPair → HeadList` chain). Reading
`SCR-MINTED-QUANTITY(1)` from such a Map blows up at runtime with a
type-mismatch (head of an integer). Needed for nft-mint happy-path
acceptance. Implementation: when the FIELD-INDEX role is a Map field,
emit `UnMapData → headList → FstPair/SndPair` instead.

### GAP-N2: New — WS-OCCURS Initialization

`01 G. 05 NUMS PIC 9(5) OCCURS 3 TIMES VALUE ZERO.` binds `NUMS` to the
integer `0` rather than a 3-element Plutus list, so any READ or WRITE
to a WS array fails at runtime. Doesn't affect LINKAGE arrays, which
come pre-formed.

### GAP-N4: New — PERFORM ... THRU paragraph references

`transform_perform_thru` emits `TApp (mk_var paragraph_name, [])` for
each paragraph in the range, but `transform_procedure` flattens all
paragraph sentences into one stream and never binds the names. Any
real-world PERFORM THRU produces `Free variable: STEP_N_0` from the
structural validator. Fix needs paragraphs compiled as named lambdas
(or inlined for THRU expansion).

### GAP-N5: New — MOVE CORRESPONDING + qualified WS field access

WS group fields are recursively flattened by `build_var_init_list`,
so `01 WS-SRC. 05 ALPHA.` and `01 WS-DST. 05 ALPHA.` both create
bindings for the same flat name `ALPHA` — the later one shadows the
earlier. Consequently MOVE CORRESPONDING emits
`TLet (ALPHA, transform_identifier ctx ALPHA, ...)` (a no-op self-
binding) and `ALPHA OF WS-DST` falls through to the same flat
`ALPHA`. Fix needs qualified WS bindings (e.g. compound names like
`WS_DST.ALPHA`) or proper structured WS records.

### GAP-N3: New — COBOL 1-based Indexing in Flat-Array Path

The OCCURS-subfield read path subtracts 1 from `n` for 1-based COBOL
semantics, but the flat-array read path (and now the write path that
matches it) does not. `arr(1)` resolves to UPLC list index 1, not 0.
Cosmetic for now since read and write agree, but inconsistent with
COBOL.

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
