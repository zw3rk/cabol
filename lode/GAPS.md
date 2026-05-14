# CABOL Implementation Gaps

> Last updated: 2026-05-14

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

All previously identified HIGH gaps (H1–H9) are **RESOLVED** as of 2026-05-14.

### GAP-H7: LINKAGE Positional Field Mapping for V3 Context (Resolved)

Multi-level hierarchical codegen chains UnConstrData destructuring
at each FIELD-INDEX group level. For `SCR-MINTED-QUANTITY(1)` within
`SCR-MINTED-VALUE FIELD-INDEX MINT`:
1. Group access: UnConstrData → SndPair → TailList^4 → HeadList (MINT)
2. Array index: HeadList (COBOL 1-based → 0-based)
3. Sub-field destructure: per Map-vs-Constr classification (GAP-N1).

### GAP-H8: INSPECT TALLYING Type Mismatch for TxInInfo (Resolved)

`InspectIdentifier` now uses `PEqualsData` (not the integer-only
`PEq`), projects field 0 of each `TxInInfo` head when `for_what` is a
SELECT UTXO-REFERENCE binding, and extracts the iterated list via
`with_iter_list` when the target carries a FIELD-INDEX clause. Fixing
this exposed three latent bugs (sequence preservation, loop
accumulator threading for LINKAGE-bound mutables, bytestring hex
rendering) which were resolved alongside.

### GAP-H9: Array Element Assignment (Resolved)

`ListUpdate.update_at_index` builds a fresh list via `headList` /
`tailList` / `mkCons` chains and binds it to the array's name for
`MOVE value TO arr(N)` plus the corresponding ADD / SUBTRACT forms.
The dynamic-index counterpart emits a fix-combinator that walks the
list with a counter, swapping the target element when the counter
reaches zero. Both static and dynamic writes round-trip end-to-end at
O1 and O3.

---

## MEDIUM — Missing Features

### GAP-M9: Named V3 TxInfo Field Access (Resolved)

Resolved by FIELD-INDEX clause. LINKAGE sub-fields specify their
txInfo field position by name (`FIELD-INDEX MINT`) or integer
(`FIELD-INDEX 4`). Names resolve at parse time via
`Plutus_v3.txinfo_field_of_name`.

### GAP-M10: SELECT SCRIPT-HASH (Resolved)

`SelectScript` binds the named identifier to a Data ByteString
(`B hash_bytes`) via `PBData`, mirroring `SelectUtxo`. The bound
value is directly comparable via `PEqualsData` against script hashes
pulled from `TxInInfo.outputs` / reference scripts. Tested via
`test/contracts/select_script_hash.cabol`.

---

## LOW — Quality Issues

### GAP-L3: No Property-Based Testing

No randomized/property-based tests for parser, CPS transform, or
codegen. Requires QCheck dependency (flake.nix change + environment
reload). Deferred until there's a concrete need.

### GAP-L6: Test Coverage Gaps (Partially Resolved)

Added since 2026-05-13:
- `string_unstring_test.cabol` — STRING DELIMITED BY SIZE + UNSTRING
  DELIMITED BY (runtime-passing).
- `perform_thru_test.cabol` — PERFORM ... THRU with shared accumulator.
- `move_corresponding_test.cabol` — MOVE CORRESPONDING across WS
  groups with overlapping subordinate names.
- `array_assign_test.cabol`, `array_assign_dynamic_test.cabol` —
  static and dynamic-index array writes + reads.
- `search_test.cabol`, `search_all_test.cabol` — SEARCH WHEN over an
  OCCURS table.
- `inspect_all_test.cabol` — INSPECT TALLYING FOR ALL.
- `inspect_replacing_test.cabol` — INSPECT REPLACING ALL with output
  verification.
- `call_test.cabol` — CALL "sha256" determinism check.
- `bytestring_eq_test.cabol` — bytestring equality dispatch.
- `assert_test.cabol` — ASSERT OUTPUT N HAS-DATUM (parse-only;
  fabricating a runtime ScriptContext for V3 assertions is its own
  scope).

ASSERT is the remaining feature with parse-only coverage. Its
runtime scenarios need hand-crafted V3 ScriptContexts (output
arrays, datum hashes, minted value maps) — same fixture work as
nft-mint required.

### GAP-L7: Parser Error Accumulation (Resolved)

`Parse.validate_program_all` returns every diagnostic without
short-circuiting; the `parse_result` wrapper prints the trailing
errors via `Parse.print_errors` before surfacing the first.

### GAP-L8: LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted (no dune target referenced
it and it referenced non-existent AST type constructors). Four stale
test files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) flagged in DEBT.md were also removed.

---

## "N-series" Gaps (2026-05 correctness rounds)

All resolved.

### GAP-N1: Map-Field Navigation (Resolved)

`Plutus_v3.txinfo_field_is_map` / `txinfo_field_is_nested_map`
classify TxInfo field positions; `Transform_expr.classify_occurs_group`
threads that into the OpArrayAccess OCCURS-subfield path, which
selects between three destructuring strategies (Constr list, flat
Map, nested Map for Value / votes). nft-mint accepts end-to-end at
both O1 and O3.

### GAP-N2: WS-OCCURS Initialization (Resolved)

`Transform_perf.build_data_list_init` emits a Plutus Data list of N
copies of the scalar default via `PMkNilData + PIData + PMkCons`.
`default_value_of_desc` routes OCCURS descriptors through it.
Companion changes (`PIData` wrap inside `ListUpdate`, and
`is_linkage_field_expr` reporting `OpArrayAccess` as Data-encoded)
make WS-array reads / writes / comparisons round-trip end-to-end.

### GAP-N3: COBOL 1-based Indexing in Flat-Array Path (Resolved)

Both flat-array READ and `ListUpdate.update_at_index` apply
`cobol_idx = max 0 (n - 1)`, aligning with the OCCURS-subfield path
and COBOL's 1-based convention. `arr(1)` resolves to UPLC list index
0 throughout.

### GAP-N4: PERFORM ... THRU paragraph binding (Resolved)

`transform_procedure` pre-transforms non-entry paragraphs in reverse
source order and stashes their CPS bodies in `ctx.paragraph_bodies`.
`PerformParagraph` and `PerformThru` splice those bodies inline at
the call site — not via lambda application — so TLet shadows from
ADD / MOVE flow forward through the sequence combinator.
`perform_thru_test.cabol` exercises a 3-step accumulator.

### GAP-N5: Qualified WS field access (Resolved)

`Transform_perf.build_var_init_list` emits a qualified
`<record>_q_<field>` binding alongside the bare one for every
level-01 subordinate. `OpQualified` resolution falls through to the
qualified WS binding when the LINKAGE path doesn't match, and
`transform_move_corresponding` reads / writes via the qualified
forms. Same-named subordinates across distinct WS groups
(`WS-SRC.ALPHA` and `WS-DST.ALPHA`) no longer shadow each other.
Tested by `move_corresponding_test.cabol`.

### GAP-N6: Dynamic-index Array READ (Resolved)

The flat-array READ path's non-OpInteger branch emits a fix-
combinator mirroring the WRITE side: walk the list while
decrementing a 0-based counter, return `headList lst` when zero,
recurse on `tailList` otherwise. COBOL 1-based-to-0-based conversion
happens once outside the loop.

### GAP-N7: SEARCH / SEARCH ALL semantic implementation (Resolved)

Both SearchBasic and SearchAll were stubs that tested the WHEN
clause once at the initial index. Reimplemented as a static unroll
over the table's OCCURS count: for each position `i`, the index
variable is bound to literal `i` via `local_overrides` and the WHEN
clauses are tested in order; a match short-circuits, otherwise the
next position is tested. After N positions without a match, the AT
END branch runs. Mutations propagate through the surrounding
sequence combinator. SearchAll is treated as a single-WHEN
SearchBasic since the CABOL grammar carries no sort key for binary
search.

### GAP-N8: UNSTRING split-chain terminator (Resolved)

UNSTRING used to leave the result chain dangling on a stray inner
continuation (`k_dp`) whose body was just `TVar dp_neg` — that
continuation never chained back to `k_neg`, so the entire UNSTRING
reduced to the bool from the internal PLt check and the trailing
ACCEPT got dropped. Fix: target `k_neg` directly from the PLt primop
and drop the redundant `k_dp` middleman. `string_unstring_test`
evaluates to `(con unit ())` end-to-end.

### GAP-N9: Bytestring equality dispatch in IF conditions (Resolved)

`transform_condition` now detects bytestring operands (PIC X
identifiers and `OpLiteral` literals — both lower to `VByteString`)
and dispatches `Equal` / `LessThan` / etc. to `PEqualsByteString` /
`PLessThanByteString` (and operand-flipped variants for `>` / `>=`).
The integer-Data `UnIData` unwrap is skipped on the bytestring path
to avoid double-corruption.

### GAP-N11: ASSERT identifier wrapping (Resolved)

`transform_assert` (all four AssertOutput* / AssertMintedValue
forms) used to compare an extracted TxOut field against the raw
runtime value of the COBOL identifier — for WS scalars (PIC X
bytestring or PIC 9 integer) that's NOT Plutus Data and the
subsequent `PEqualsData` failed with a type mismatch. New helper
`lift_identifier_to_data` wraps the identifier via `PBData` /
`PIData` per its PIC clause when it's a WS scalar; LINKAGE fields
and SELECT UTXO bindings pass through unwrapped (they're already
Data). All four ASSERT branches route through the helper.

### GAP-N12: ASSERT outputs iteration as Data (Resolved)

The three `AssertOutput*` branches indexed into `txinfo.outputs`
directly with `PHeadList` / `PTailList`, but `outputs` is a *Data*
value (list-typed Data) extracted from the TxInfo Constr — not a
native `(list a)`. PHeadList on a Data value fails with "Expected
list constant". Inserted `PUnListData` between the field extraction
and the index walk so the access proceeds against a real list of
TxOut Data values. `assert_test.cabol` now runtime-passes
(OUTPUT 0 HAS-DATUM accept vs reject scenarios both green).

### GAP-N10: INSPECT REPLACING mutation escape (Resolved)

INSPECT REPLACING bound `target_var` inside the fix-combinator body,
so the rebind was trapped in the loop's scope and never reached the
caller. The fix-combinator now returns the rebuilt bytestring; the
outer caller does the `TLet (target_var, replace_fn_result, VUnit)`
so the mutation propagates through the sequence combinator's
terminal-VUnit threading. Also fixed a pre-existing typo: the
"remaining < pat_len" check used `PLessThanByteString` on integer
length values; switched to `PLt`. `inspect_replacing_test` verifies
`REPLACING ALL 'A' BY 'X'` on `"ABCABCABCA"` yields `"XBCXBCXBCX"`.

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
</content>
