# CABOL Implementation State

> Last updated: 2026-02-21

## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X), display |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE |
| IF / ELSE | DONE | Nested conditionals |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation |
| PERFORM VARYING | DONE | Loop with index FROM BY UNTIL |
| PERFORM UNTIL | DONE | Condition-based loops via fix combinator |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | With RETURNING clause |
| VALIDATE SIGNATURE | DONE | NullList-based iteration via EqualsData, V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Character counting |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via add_locations.ml pipeline |
| Transform error handling | DONE | Descriptive error messages |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | — |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with UnConstrData/SndPair/HeadList/TailList |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts currencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 10 test cases with reference maps |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |

## Test Coverage

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 27 | .cabol source files |
| Golden UPLC | 27 | Reference output files |
| Golden source maps | 2 | Reference .uplc.map files |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 8 | End-to-end UPLC evaluation via pluc |
| LSP tests | 12 | Server feature tests |
| Unit tests | 2 | Basic lexer/parser tests |
