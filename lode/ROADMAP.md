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

### Roadmap Completion

- **Type checker (GAP-M1)** — Basic PIC-type classification, symbol table, MOVE/arithmetic type checks as warnings
- **Roundtrip testing (GAP-L2)** — 27 roundtrip tests, ~15 fixes to ast_pp.ml for parseable output
- **Dynamic CALL (GAP-M8)** — Compile-time dispatch via `equalsByteString` comparison chain
- **cabol run** — Compile + evaluate via pluc with temp file and `--` arg forwarding
- **Menhir conflicts** — Grammar restructured, 4 remaining conflicts documented as inherent LR(1) limitations
- **test_replace_directive.cabol** — Rewritten from V2 to V3 syntax, now compiles correctly

---

## Remaining Work

### Property-Based Testing (GAP-L3)

Add randomized testing for parser, CPS transform, and codegen. Requires QCheck dependency (flake.nix change + environment reload).

### Desugaring Pass (DEBT-D2)

Insert a pass between parsing and CPS that simplifies complex forms:
- Comparison normalization
- Complex statement decomposition
Makes CPS transform simpler and independently testable. Major refactor — low immediate value.

### Optimization (requires pluc stability)

When pluc is stable enough for reliable cost measurement:
- Establish execution unit baselines for all test contracts
- Profile generated UPLC to find costly patterns
- Targeted optimizations: inlining, constant propagation, specialization, size reduction
