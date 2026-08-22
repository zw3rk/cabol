# CABOL Architecture

> Last updated: 2026-08-22 (kernel/backend/FE packages added to the module
> inventory — they are ~70% of `src/`; single `compile_from_cps` lowering
> path recorded after the legacy pipeline removal)
>
> For a broader engineer handoff (tooling, worktrees/branches, and
> **reusing the CPS/UPLC substrate for a second frontend**), see
> [`SUBSTRATE_OVERVIEW.md`](./SUBSTRATE_OVERVIEW.md).
>
> For the multi-language programme (PasCard / AdaBasic / CardaLog / Karda),
> see [`language-family/`](./language-family/) (`PROGRAMME-PLAN.md` + dossier).

## Compilation Pipeline

```
CABOL Source (.cabol)
  │
  ├─ Preprocessor ─── COPY directive expansion, REPLACE processing
  │   (src/preprocessor/preprocessor.ml)
  │
  ├─ Lexer ────────── Token stream generation
  │   (src/parser/lexer.mll — OCamllex)
  │
  ├─ Parser ───────── AST construction
  │   (src/parser/parser.mly — Menhir)
  │
  ├─ Hierarchy ────── COBOL level-number hierarchy building
  │   (src/parser/hierarchy_builder.ml)
  │
  ├─ Validation ───── Semantic checks (naming, data, statements)
  │   (src/validation/validator.ml)
  │
  └─ Target Dispatch ─ COMPILER-TARGET is required
      │
      ├─ CARDANO-UPLC-V3
      │    ├─ CPS Transform ── Continuation-Passing Style conversion
      │    │   (src/cps/transform.ml + transform_expr.ml + transform_validate.ml + transform_context.ml)
      │    ├─ Field Analysis ─ Record field position resolution
      │    │   (src/cps/field_analysis.ml, field_resolver.ml)
      │    ├─ CPS Optimize ─── Dead code, constant folding, inlining
      │    │   (src/cps/optimize.ml)
      │    └─ Backend ─────── Single lowering path: Cabol_backend.compile_from_cps
      │        (src/backend/compile.ml) drives, via src/uplc/:
      │        UPLC Codegen (codegen_textual.ml) → UPLC Validate
      │        (structural_validator.ml, runs BEFORE optimization) →
      │        UPLC Optimize (optimize.ml) → Output: .uplc text +
      │        .uplc.map source map (uplc_pp.ml, source_map_v3.ml,
      │        span_final_complete.ml).
      │        The CABOL_LEGACY_COMPILE=1 parallel pipeline was removed
      │        (2026-08-21): every compile runs backend diagnostics.
      │
      └─ MIDNIGHT-ZKIR-V1
           ├─ Midnight validation / privacy analysis
           ├─ CABOL-owned Midnight IR and proof-boundary metadata
           ├─ Compact source emission and managed artifact validation
           ├─ Direct-ZKIR eligibility, draft/wire/encoder artifacts
           └─ Output ──────── .midnight-ir.json, .compact,
                              .midnight-artifacts.json,
                              direct-zkir sidecars and source maps
```

`CARDANO-UPLC-V3` names the current Cardano ledger / Plutus V3 context
backend. `MIDNIGHT-ZKIR-V1` names the Midnight zero-knowledge backend.
`PLUTUS-UPLC-V3` is not a target alias: UPLC already names the Plutus
core artifact, while `CARDANO` records the host ledger semantics that
shape validation and script-context lowering.

The frontend must normalize target-sensitive CABOL syntax before either
backend lowers it:

- deterministic Midnight cryptography such as `PERSISTENT-HASH` is a
  COBOL-85-style `FUNCTION` expression, not a string-named host `CALL`.
  The same expression grammar is used in contract code and property
  `EXPECT` clauses;
- `PIC` plus `USAGE` is the canonical storage record. `OCTET-VECTOR
  LENGTH N` expands to `PIC X(N) USAGE IS OCTET-VECTOR`; `ZK-FIELD-ELEMENT`
  expands to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. These are different
  semantic domains, not interchangeable backend encodings. The
  misspelled `OCTET-ECTOR` is a suggested correction, not accepted
  sugar. `COMPUTATIONAL-X` is scalar-field arithmetic storage, not a
  generic privacy marker; hash preimages, digests, public keys, nonces,
  signatures, and message fragments stay in the byte-vector domain unless
  the source uses an explicit conversion;
- ledger disclosure is source-to-target movement:
  `MOVE source TO ledger-target WITH DISCLOSURE`, with
  `DISCLOSE source TO ledger-target` as an alias. The reversed
  `DISCLOSE ledger-target FROM source` sketch is invalid;
- fixed-width Midnight boundary violations are local diagnostics. An
  overwide entry argument fails in `input-adapter`, an overwide witness
  value fails in `proof-setup`, and neither path silently truncates or
  becomes an on-chain rejection.

## Language-Family Substrate (shared by CABOL and the four FEs)

CABOL proper and the four family frontends (PasCard, AdaBasic, Karda,
CardaLog) share one lowering substrate. Every FE lowers through:

```
FE source (.pas/.bas/.kar/.clog family sources)
  │
  ├─ FE parser/checker ── located surface parser + language-owned typed IR
  │   (src/pascard/, src/adabasic/, src/karda/, src/cardalog/)
  │
  ├─ Residual fragments ─ shared ScriptContext walk builders with REAL
  │   Plutus V3 ledger-shape decodes (outputs/Address/Credential/Value,
  │   inputs/TxInInfo/TxOutRef, valid_range with closure booleans),
  │   fail-closed, signatories via canonical Plutus_v3.TxInfo indices
  │   (src/backend/residual_sc_fragment.ml, residual_sc_pred.ml,
  │   residual_c01.ml — purpose-gated; residual_line_dsl.ml — shared
  │   line-DSL core; FE residual wrappers are thin)
  │
  ├─ Kernel ───────────── shared AST/interval/schema/value/sc predicates
  │   + ledger-shaped ScriptContext fixtures (src/kernel/)
  │
  └─ Backend ──────────── CPS builder → compile_from_cps → UPLC + map
      (src/backend/cps_builder.ml, compile.ml — same single lowering
      path as CABOL proper, incl. eval_reference observational eval)
```

Signer+mint composition is a **per-FE surface policy** (intentional):
PasCard refuses signer+mint mixes ("minting predicates compose with each
other only"); CardaLog conjoins a signer leg under the minting purpose
(FC03) with both legs enforced. Readiness/claim boundaries:
[`language-family/LANGUAGE-READINESS.md`](./language-family/LANGUAGE-READINESS.md).

## Module Inventory

### Core Libraries

| Library | Directory | Key Modules | Purpose |
|---------|-----------|-------------|---------|
| `cabol.common` | `src/common/` | ast, ast_pp, source_map, type_expansion, optimization_level, cip57 | Shared types and AST |
| `cabol.parser` | `src/parser/` | lexer, parser, parse, hierarchy_builder, error_report, syntax_helper | Frontend parsing |
| `cabol.cps` | `src/cps/` | cps_ast, cps_pp, transform, transform_expr, transform_validate, transform_perform, transform_evaluate, transform_context, transform_utils, transform_perf, transform_error, cps_validator, optimize, field_analysis, field_resolver, add_locations_enhanced, redefines_types, redefines_utils | CPS transformation |
| `cabol.uplc` | `src/uplc/` | uplc_ast, uplc_pp, codegen_textual, structural_validator, optimize, cse, validator, source_map_v3 (writer), span_final_complete, span_tree_enhanced, span_flatten_stack, position_tracker, vlq_encoder, list_helpers | UPLC backend |
| `cabol.validation` | `src/validation/` | validator, type_checker | Semantic validation |
| `cabol.preprocessor` | `src/preprocessor/` | preprocessor, preprocessor_cache | COPY/REPLACE preprocessing |
| `cabol.lsp` | `src/lsp/` | cabol_lsp_server, lsp_utils, diagnostics, lsp_protocol, lsp_state, lsp_folding, document_manager, compile_helper, lsp_inlay, lsp_rename, lsp_semantic_tokens, lsp_code_actions, lsp_workspace, lsp_settings, lsp_types, lsp_logger | Language server |

### Substrate (kernel + backend — shared by CABOL and all four FEs)

| Library | Directory | Key Modules | Purpose |
|---------|-----------|-------------|---------|
| `cabol.kernel` | `src/kernel/` | kernel, script_context, purpose_view, spending, interval, bounds, credential, value, schema, types, data_project, rejection, sc_predicates (host-side, real-shape decodes), sc_fixture (ledger-shaped fixture Data from canonical `Plutus_v3` tags) | Shared language-family kernel: ScriptContext views, Plutus-correct intervals (upper-exclusive `before`, closure booleans honored), value/credential primitives, fixtures |
| `cabol.backend` | `src/backend/` | compile (`compile_from_cps` — the single lowering path), backend_input (purpose is load-bearing), backend_config, backend_artifacts, diagnostic, cps_builder, purpose_gate (fails closed), residual_sc_fragment (real-ABI residual walks), residual_sc_pred, residual_c01 (purpose-gated), residual_list_rec, residual_line_dsl (shared FE line-DSL core), eval_reference (full arity table + division family + bitwise/bytes/hash builtins), source_map_v3_reader, source_map_v3, mock | CPS → UPLC lowering, residual fragments, diagnostics, observational evaluation |
| `cabol.family_evidence` | `src/family_evidence/` | cabol_family_evidence | Shared family evidence emission (cell census) |

### Family Frontends (thin over the substrate)

| Library | Directory | Purpose |
|---------|-----------|---------|
| `cabol.pascard` | `src/pascard/` (26 modules) | Pascal-shaped product FE: Menhir + RD parsers, PasCore typed IR, definite assignment (`assign.ml`), `host_codec`/`host_eval`, flagship surfaces (canonical_v2, recovery_vault, vesting_portfolio), general compiler tried FIRST (fixture route only after general refusal), `MODE` directive via shared line DSL |
| `cabol.adabasic` | `src/adabasic/` (40 modules) | BASIC-shaped FE: located parser stack, `basic_check` (definite-assignment/unreachable), BasicCore IR, FC01/FC03/FC05 canonical routes (source-stated policy values must agree with CLI), eval through the compiled artifact, one shared pluc harness |
| `cabol.karda` | `src/karda/` (33 modules) | Array-language FE: typed Array IR, FC01/FC03/FC05 plans, live residuals read the deadline from the datum, `MODE` directive + `--mode` flag (tabular dialect removed — R5; `table.ml` deleted) |
| `cabol.cardalog` | `src/cardalog/` (36 modules) | Datalog-shaped FE: Tarjan SCC stratification, fail-closed NAF, bounded saturation, `MODE HOST-FOLD.` pragma + dispatch by parsed state, `tx_output` Set semantics (residual dedups identical outputs; plan JSON reports the limitation as `supported`) |

### Test Layout

| Directory | Contents |
|-----------|----------|
| `test/kernel`, `test/backend` | Substrate unit tests (incl. residual-SC-fragment ABI boundary tests) |
| `test/pascard`, `test/adabasic`, `test/karda`, `test/cardalog` | Per-FE suites (behavioral, pluc-cost with `CABOL_REQUIRE_PLUC=1` enforceable) |
| `test/family` | Cross-FE harness: Class A set, C01 agreement, cell evidence census (`emit_cell_evidence.ml`) |
| `test/contracts`, `test/golden`, `test/sourcemaps` | CABOL corpus (355 contract sources), golden UPLC (114) and golden source-map trees |
| `test/integration`, `test/equivalence`, `test/property`, `test/unit` | Pipeline, CABOL-vs-Aiken equivalence, QCheck properties, unit tests |
| `test/lsp` | LSP regression suites |
| `test/blaster_*` (dirs) | Formal-corpus fixtures, deep pins, and product evidence |
| `test/test_midnight.ml` (top level) | Midnight/ZKIR suite |
| `test/test_*.ml` (top level) | Per-feature CABOL suites (parser, CPS, v3 preamble, ledger, roundtrip, …) |

### Executables

| Name | Entry Point | Purpose |
|------|-------------|---------|
| `cabol` | `src/cabol.ml` | Main compiler CLI (compile, batch, watch, run, lsp) |
| `cabol-lsp` | `src/lsp/cabol_lsp_main.ml` | Language server |
| `cabol-sourcemap-viz` | `src/tools/sourcemap_viz.ml` | Source map visualization |

### Build Dependencies

- **Menhir** (2.1) — parser generator
- **ppx_deriving**, **ppx_sexp_conv**, **ppx_yojson_conv** — derive macros
- **zarith** — arbitrary precision integers
- **ounit2** — testing framework
- **str** — regex/string utilities
- **linol**, **linol-lwt** — LSP framework

## Key Data Structures

### AST (`src/common/ast.ml`)

The source-level AST models COBOL divisions:

- `program` — top-level: identification, environment, data, linkage, procedure divisions
- `environment_division` — SELECT UTXO-REFERENCE and SCRIPT-HASH bindings
- `data_entry` — hierarchical records with level numbers (01–88)
- `statement` — MOVE, ADD, SUBTRACT, COMPUTE, IF, EVALUATE, PERFORM, SEARCH,
  STRING, UNSTRING, CALL, VALIDATE, INSPECT, ACCEPT, REJECT, GOBACK, SET, ASSERT, DISPLAY
- `condition` — comparison, combined (AND/OR/NOT), class conditions
- `pic_type` — COBOL PICTURE clause types (numeric, alphanumeric, etc.)
- `blockchain_type` — PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc.
- `select_stmt` — SelectUtxo (TxOutRef binding) and SelectScript (reference script)

### CPS AST (`src/cps/cps_ast.ml`)

Continuation-passing style IR:

- `term` — TLet, TLetCont, TApp, TContApp, TIf, TSelect, TError, TSwitch, plus values
- `value` — VInt, VBool, VString, VByteString (raw bytes), VUnit, VLambda, VBuiltin,
  VList, VData, VPair, VRecord
- `primop` — arithmetic (PAdd, PSub, PMul, PDiv, PMod), comparison (PEq, PLt, PLte),
  string ops, data construction (PConstrData, PIData, PBData, PMkNilData, PMkCons),
  list ops (PHeadList, PTailList, PNullList, PListData), crypto ops (PSha2_256, PBlake2b_256),
  blockchain ops (PVerifyEd25519Signature, PEqualsData)
- `program` — entry point term, field positions map, optimization metadata

### UPLC AST (`src/uplc/uplc_ast.ml`)

Target language representation:

- `term` — Var, Lambda, Apply, Force, Delay, Constant, Builtin, Error, Constr, Case
- `constant` — Integer, ByteString, String, Unit, Bool, List, Pair, Data
- `builtin` — all Plutus builtins (AddInteger, EqualsInteger, IfThenElse, HeadList,
  TailList, UnConstrData, MkCons, MkNilData, etc.)
- `name` — Name of (string * int) for de Bruijn-compatible naming

## V3 ScriptContext Handling

### Preamble Generation (`transform_context.ml` + `transform.ml`)

V3 validators receive a single `ctx` parameter containing the full ScriptContext.
The compiler generates a preamble that destructures it:

1. **LINKAGE shape** — one `01` for ScriptContext; immediate `05`s are
   Constr fields 0 TxInfo, 1 Redeemer, 2 ScriptInfo. A named child of
   ScriptInfo is the purpose payload. Extra `01`s are SELECT
   REFERENCE-INPUT records. Names do not claim roles.
2. **ScriptContext destructuring** — `UnConstrData ctx → (tag, fields)`,
   extract `txInfo`, `redeemer`, and `scriptInfo` by Constr index
3. **ScriptInfo specialization**:
   - *Spending* — extract datum from ScriptInfo fields
   - *Minting* — extract CurrencySymbol (bound as CURRENT-POLICY-ID)
   - *Generic* — pass-through

### Environment Division Processing

`SELECT UTXO-REFERENCE` statements create TxOutRef Data constants:
- Parse "hash#index" format
- Construct `Constr 0 [B hash_bytes, I output_index]` via builtins
- Bind to the declared variable name for use in procedure body

## CLI Entry Point (`src/cabol.ml`)

The main compiler supports:

- `compile` — single file compilation (.cabol → .uplc + .uplc.map)
- `batch` — directory batch compilation; **exits 1 when any file fails**
  (2026-08-21)
- `watch` — file watching via find + entr
- `run` — compile + evaluate via pluc with `--` arg forwarding
- `lsp` — start language server

Flags: `-o` output, `--source-map`, `--compact`, `--no-optimize`, `-O0`/`-O1`/`-O2`,
`--validate`, `-I` copy dirs, `--stdout`, `--verbose`

## Optimization Levels

| Level | CPS Pass | UPLC Pass |
|-------|----------|-----------|
| O0 | None | None |
| O1 | Dead code elimination, constant folding | Force-Delay reduction, dead binding elimination |
| O2 | O1 + field access optimization, array optimization | O1 + beta reduction, unused binding removal |

## Source Map System

Source maps follow the V3 specification (same as JavaScript):
- VLQ encoding for compact position deltas (`vlq_encoder.ml`)
- Span tracking through codegen (`span_final_complete.ml`, `span_tree_enhanced.ml`)
- Position tracking for UPLC output (`position_tracker.ml`)
- Final assembly in the writer `src/uplc/source_map_v3.ml`; total fail-closed
  decoding in the reader `src/backend/source_map_v3_reader.ml`
  (stable `SMAP-E001`…`SMAP-E019` errors; modules renamed 2026-08-21 so
  writer and reader are unambiguous)

## Data Encoding

Two encoding strategies coexist:

1. **Record encoding** — nested pairs via Church encoding for WORKING-STORAGE records
2. **Data encoding** — Plutus `Data` (ConstrData/ListData) for LINKAGE SECTION parameters

Field access uses `HeadList`/`TailList` for list-based access and `FstPair`/`SndPair`
for pair-based records. The `field_analysis.ml` module resolves field names to
positional indices.

LINKAGE sub-fields of V3 txInfo currently map by position within the LINKAGE record,
not by semantic name. See GAPS.md (GAP-H7) for implications.
