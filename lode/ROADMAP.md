# CABOL Implementation Roadmap

> Last updated: 2026-05-13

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

### Roadmap Completion

- **Type checker (GAP-M1)** — Basic PIC-type classification, symbol table, MOVE/arithmetic type checks as warnings
- **Roundtrip testing (GAP-L2)** — 27 roundtrip tests, ~15 fixes to ast_pp.ml for parseable output
- **Dynamic CALL (GAP-M8)** — Compile-time dispatch via `equalsByteString` comparison chain
- **cabol run** — Compile + evaluate via pluc with temp file and `--` arg forwarding
- **Menhir conflicts** — Grammar restructured, 4 remaining conflicts documented as inherent LR(1) limitations
- **test_replace_directive.cabol** — Rewritten from V2 to V3 syntax, now compiles correctly

### Correctness Fixes & UPLC Optimization

- **CPS sequence scoping** — Fixed TLetCont mutation scope so ADD TO / SUBTRACT FROM
  bindings are visible to subsequent statements
- **Lambda builtin parameters** — Fixed substitute/subst/free_vars to treat TVar param
  in TApp(VBuiltin "lambda", [TVar param; body]) as a binder, not a reference
- **UPLC codegen sanitization** — Fixed lambda builtin parameter names to be sanitized
  consistently with TVar references (e.g., "I" → "I_v")
- **EVALUATE subject resolution** — Fixed transform_evaluate to use transform_identifier
  for proper LINKAGE field resolution (was using lookup_var, missing TSelect chains)
- **WS subordinate initialization** — build_var_init_list now recurses into subordinates
  so nested fields (level-05, -10, etc.) get TLet bindings
- **Free variable detection** — Added to structural validator (always-on, SevError)
- **UPLC dead binding elimination** — Removes unused Apply(Lambda(x, body), arg) when
  arg contains no Error paths. Runs at O1+. always_accept: 31 lines → 1 line
- **Structural validation ordering** — Moved before UPLC optimization to catch free
  variables before dead binding elimination can mask them

### V3 Preamble, Loop, & Environment Division

- **V3 preamble positional fallback** — LINKAGE parameter role assignment now uses
  suffix-based classification first, then assigns unclaimed roles (LDatum, LRedeemer,
  LContext) to unmatched params in order. Fixes multisig_simple compilation.
- **Loop accumulator threading** — PERFORM VARYING/UNTIL now threads mutated variables
  (ADD TO, SUBTRACT FROM, MOVE, COMPUTE targets) through the fix combinator recursive
  call. Uses `replace_terminal_unit` to place recursion within mutation scope.
- **EVALUATE WHEN range PlutusData unwrapping** — RangeCond comparisons now apply
  `UnIData` to LINKAGE field subjects before integer comparison builtins.
- **Minting CurrencySymbol extraction** — Minting script preamble destructures
  ScriptInfo = `Constr 0 [CurrencySymbol]` and binds CURRENT-POLICY-ID.
- **SELECT UTXO-REFERENCE** — Environment division SELECT statements now processed
  to create TxOutRef Data constants (Constr 0 [B hash, I index]) via builtins.
  Added VByteString and PMkCons/PMkNilData to CPS for Data list construction.
- **Dead parser cleanup** — Removed orphaned parse_enhanced.ml and
  error_report_enhanced.mli (no implementation, not compiled).
- Compilation: 29/29 contracts compile; 13 pluc integration tests pass
  at both O1 and O3; 31 golden files pass pluc parse validation; 64
  dune tests pass.

### 2026-05 Correctness Round

- **GAP-H8 INSPECT TALLYING** — `InspectIdentifier` now compares with
  `PEqualsData` (was `PEq`), projects TxOutRef out of TxInInfo when
  `for_what` is bound by SELECT UTXO-REFERENCE, and resolves
  FIELD-INDEX targets via `with_iter_list`. 3 new pluc reject scenarios.
- **Sequence preservation** — `CpsPatterns.sequence` no longer drops
  nested `TLet` bodies; threads `rest` to the terminal `VUnit` via the
  general `has_terminal_unit` / `replace_terminal_unit` helpers.
- **Loop accumulator threading** — LINKAGE-bound accumulators are now
  read once from the outer context for the initial loop call, then
  shadowed inside the body via `local_overrides` so `ADD I TO TOTAL`
  re-binds the threaded lambda parameter.
- **GAP-M10 SELECT SCRIPT-HASH** — Binds the named identifier to a
  Data ByteString (`B hash_bytes`) via `PBData`.
- **GAP-H9 array assignment (static index)** — `ListUpdate.update_at_index`
  builds the fresh list via `headList` / `tailList` / `mkCons` chains.
  Continuation-style API; all three call sites (MOVE / ADD / SUBTRACT)
  updated.
- **Bytestring hex rendering** — `uplc_pp.ml` and `uplc_pp_compact.ml`
  use raw hex (was decimal `\NNN` escapes; pluc-incompatible).
- **GAP-L8 LSP dead code** — `analysis_engine.ml` deleted; four stale
  test files removed.
- **CI** — `.github/workflows/ci.yml` runs build, dune tests,
  pluc-parse, pluc integration, O3 correctness on every push/PR.

---

## Remaining Work

### Priority 1: nft-mint Runtime Acceptance (Map-Field Navigation)

`SCR-MINTED-VALUE FIELD-INDEX MINT` typed as `Map CurrencySymbol (Map
TokenName Integer)`. Multi-level codegen currently emits
`UnConstrData → SndPair → HeadList` for every group level, but Map
fields require `UnMapData` + `FstPair` / `SndPair`. nft-mint's
`SCR-MINTED-QUANTITY(1)` blows up at runtime with a type-mismatch
without this. (GAP-N1.)

### Priority 2: WS-OCCURS Initialization

`01 G. 05 NUMS PIC 9(5) OCCURS 3 TIMES VALUE ZERO.` currently binds
`NUMS` to the integer `0` rather than a Plutus list. Affects both
READ and WRITE; pre-existing. (GAP-N2.)

### Priority 3: Test Coverage (13 features untested)

The following DONE features lack dedicated contract tests:
- STRING (concatenation with DELIMITED BY)
- UNSTRING (delimiter splitting)
- SEARCH / SEARCH ALL (table lookup)
- CALL literal / CALL identifier (builtin dispatch)
- INSPECT REPLACING / ALL / ANY ASSET
- PERFORM THRU (paragraph range)
- MOVE CORRESPONDING (group-to-group transfer)
- ASSERT (OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE)

INSPECT TALLYING is now covered by the nft-mint reject scenarios.

### Priority 4: Dynamic-Index Array Update

`ListUpdate.update_at_dynamic_index` still emits a runtime `TError`.
Implementation needs a recursive `fix` traversal carrying the target
index alongside a partial list builder.

### Priority 5: Code Quality

- **Parser**: validate_program only returns first error (GAP-L7).
- **Syntax helper**: keyword list duplicated in two functions.
- **COBOL 1-indexing**: the flat-array read & write paths use the
  index `n` directly; only the OCCURS-subfield read path subtracts 1.
  Read/write are mutually consistent but the convention is wrong
  (GAP-N3).

### Priority 6: Future Features

- **Property-based testing (GAP-L3)** — Requires QCheck (flake.nix +
  env reload).
- **Desugaring pass (DEBT-D2)** — Major refactor, low immediate value.
- **UPLC cost profiling** — pluc-based optimization targeting.
