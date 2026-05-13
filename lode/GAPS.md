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

### GAP-H9: Array Element Assignment (Resolved)

`ListUpdate.update_at_index` builds a fresh list via
`headList` / `tailList` / `mkCons` chains and binds it to the array's
name for `MOVE value TO arr(N)` plus the corresponding ADD / SUBTRACT
forms. The dynamic-index counterpart now emits a fix-combinator
walking the list with a counter, swapping the target element when the
counter reaches zero. WS-OCCURS init (GAP-N2) lifts the scalar
default into a Plutus list of N copies, unblocking the WS-array
runtime test. Both static (`NUMS(1)`) and dynamic (`NUMS(WS-IDX)`)
writes round-trip end-to-end at O1 and O3.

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

### GAP-L6: Test Coverage Gaps (Partially Resolved)

Added since 2026-05-13:
- `string_unstring_test.cabol` — STRING DELIMITED BY SIZE + UNSTRING
  DELIMITED BY (compile + pluc-parse only; runtime semantics need
  follow-up).
- `perform_thru_test.cabol` — PERFORM ... THRU with shared accumulator.
- `move_corresponding_test.cabol` — MOVE CORRESPONDING across WS
  groups with overlapping subordinate names.
- `array_assign_test.cabol`, `array_assign_dynamic_test.cabol` —
  static and dynamic-index array writes + reads.

Still untested: SEARCH / SEARCH ALL, CALL (literal/identifier),
INSPECT REPLACING / ALL, ASSERT (OUTPUT HAS_VALUE / HAS_DATUM /
MATCHES / MINTED VALUE).

### GAP-L7: Parser Error Accumulation (Resolved)

`Parse.validate_program_all` returns every diagnostic without
short-circuiting; the parse_result wrapper prints the trailing errors
via `Parse.print_errors` before surfacing the first.

### GAP-L8: LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted (no dune target referenced it
and it referenced non-existent AST type constructors). Four stale test
files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) flagged in DEBT.md were also removed.

### GAP-N1: Map-Field Navigation (Resolved)

`Plutus_v3.txinfo_field_is_map` / `txinfo_field_is_nested_map`
classify TxInfo field positions; `Transform_expr.classify_occurs_group`
threads that into the OpArrayAccess OCCURS-subfield path, which now
selects between three destructuring strategies (Constr list, flat
Map, nested Map for Value / votes). nft-mint accepts end-to-end at
both O1 and O3.

### GAP-N2: WS-OCCURS Initialization (Resolved)

`Transform_perf.build_data_list_init` emits a Plutus Data list of N
copies of the scalar default via `PMkNilData + PIData + PMkCons`
chain. `default_value_of_desc` routes OCCURS descriptors through it.
The companion changes (`PIData` wrap inside `ListUpdate`, and
`is_linkage_field_expr` reporting `OpArrayAccess` as Data-encoded)
make WS-array reads / writes / comparisons round-trip end-to-end.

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

### GAP-N9: New — Bytestring equality lowers to PEq

`transform_condition`'s `Equal` arm emits `PEq` (UPLC `equalsInteger`)
unconditionally, but CABOL alphanumeric literals are now
`VByteString`. Comparing two bytestrings via PEq fails at runtime
with `Type mismatch: Expected integer constant`. Fix: detect
bytestring operands (PIC X, VByteString literals, etc.) and emit
`PEqualsByteString` instead. Similarly for `<`, `<=`, `>`, `>=`
where `lessThanByteString` would be appropriate.

### GAP-N8: UNSTRING split-chain terminator (Resolved)

UNSTRING used to leave the whole result chain dangling on a stray
inner continuation (`k_dp`) whose body was just `TVar dp_neg` — that
continuation never chained back to `k_neg`, so the entire UNSTRING
reduced to the bool from the internal PLt check and the trailing
ACCEPT got dropped. Fix: target `k_neg` directly from the PLt primop
and drop the redundant `k_dp` middleman. `string_unstring_test` now
evaluates to `(con unit ())` end-to-end.

### GAP-N7: New — SEARCH / SEARCH ALL stub implementations

`transform_search_stmt` for `SearchBasic` initialises the index
variable to 1 and emits a TIf chain over the WHEN clauses — it never
walks the table. `SearchAll` does walk via a fix-combinator but
re-uses the condition term computed once at the top of the loop, so
the per-iteration head element isn't re-evaluated against the WHEN
predicate. Both are essentially "test the condition once at the
initial index" stubs. Implementation needs a fix-combinator threading
the index through each iteration, with the WHEN cond re-evaluated
under a `local_overrides` binding for the index variable.

### GAP-N3: COBOL 1-based Indexing in Flat-Array Path (Resolved)

Both flat-array READ and `ListUpdate.update_at_index` now apply
`cobol_idx = max 0 (n - 1)`, aligning with the OCCURS-subfield path
and COBOL's 1-based convention. `arr(1)` resolves to UPLC list index
0 throughout.

### GAP-N6: Dynamic-index Array READ (Resolved)

The flat-array READ path's non-OpInteger branch now emits a
fix-combinator mirroring the WRITE side: walk the list while
decrementing a 0-based counter, return `headList lst` when zero,
recurse on `tailList` otherwise. COBOL 1-based-to-0-based conversion
happens once outside the loop.

### GAP-N4: PERFORM ... THRU paragraph binding (Resolved)

`transform_procedure` now pre-transforms non-entry paragraphs in
reverse source order and stashes their CPS bodies in
`ctx.paragraph_bodies`. `transform_perform_stmt` (PerformParagraph)
and `transform_perform_thru` splice those bodies inline at the call
site — not via lambda application — so TLet shadows from ADD / MOVE
flow forward through the sequence combinator's terminal-VUnit
threading. `perform_thru_test.cabol` exercises a 3-step accumulator.

### GAP-N5: Qualified WS field access (Resolved)

`Transform_perf.build_var_init_list` now emits a qualified
`<record>_q_<field>` binding alongside the bare one for every
level-01 subordinate. `OpQualified` resolution falls through to the
qualified WS binding when the LINKAGE path doesn't match, and
`transform_move_corresponding` reads / writes via the qualified
forms. Same-named subordinates across distinct WS groups (e.g.
WS-SRC.ALPHA and WS-DST.ALPHA) no longer shadow each other.
Tested by `move_corresponding_test.cabol`.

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
