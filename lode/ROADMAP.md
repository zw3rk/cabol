# CABOL Implementation Roadmap

> Last updated: 2026-02-22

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
- Compilation: 29/29 contracts compile; 10 pluc integration tests pass;
  29 golden files pass pluc parse validation; 52 dune tests pass

---

## Remaining Work

### Priority 1: Test Coverage (13 features untested)

The following DONE features lack dedicated contract tests:
- STRING (concatenation with DELIMITED BY)
- UNSTRING (delimiter splitting)
- SEARCH / SEARCH ALL (table lookup)
- CALL literal / CALL identifier (builtin dispatch)
- INSPECT TALLYING / REPLACING / ALL / ANY ASSET
- PERFORM THRU (paragraph range)
- MOVE CORRESPONDING (group-to-group transfer)
- ASSERT (OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE)

Need ~6 new test contracts to cover these features.

### Priority 2: nft-mint Runtime Correctness

nft-mint now compiles with FIELD-INDEX clauses (FIELD-INDEX INPUTS, FIELD-INDEX MINT),
but runtime correctness has remaining issues:
- FIELD-INDEX correctly overrides group-level positions in field_analysis, but codegen
  only uses the override for direct group access — sub-field access
  (e.g., SCR-MINTED-QUANTITY) needs multi-level codegen (GAP-H7 partial)
- INSPECT TALLYING compares whole TxInInfo against TxOutRef (type mismatch, GAP-H8)
- Array assignment (MOVE TO array element) not implemented — TError at runtime (GAP-H9)

### Priority 3: Test Infrastructure Cleanup

- ~20 stale debug/test files in test/ (test_lexer_debug.ml, test_parser_debug.ml, etc.)
- Missing `make test-all` and `make test-lsp` targets
- Shell test scripts (pluc integration, golden sourcemaps) outside dune
- Only 10/29 contracts have golden sourcemap references

### Priority 4: Code Quality

- **Parser**: validate_program only returns first error (should accumulate)
- **LSP**: analysis_engine.ml references non-existent type constructors (TInt, TBool, etc.)
  — dead code from a failed refactoring attempt
- **Syntax helper**: keyword list duplicated in two functions
- **Array assignment**: transform_utils.ml stubs out with TError at runtime

### Priority 5: Future Features

- **Property-based testing (GAP-L3)** — Requires QCheck (flake.nix + env reload)
- **Desugaring pass (DEBT-D2)** — Major refactor, low immediate value
- **Hierarchical codegen for FIELD-INDEX** — Codegen must do multi-level
  UnConstrData chains when accessing sub-fields of FIELD-INDEX groups
- ~~Named txInfo field access~~ — Resolved by FIELD-INDEX clause
- **SELECT SCRIPT-HASH** — Reference script binding not yet implemented
- **UPLC cost profiling** — pluc-based optimization targeting
