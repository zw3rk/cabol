# Shared Compiler Architecture

## 1. Architectural objective

Enable independent frontend teams to parse, type-check, test, and lower different languages in parallel while preserving one trusted Cardano compilation path and one definition of shared ledger semantics.

The architecture must avoid both failure modes:

- **false sharing:** forcing CardaLog or Karda through a scalar AST that erases their useful semantics before analysis;
- **backend cloning:** allowing each frontend to copy CPS construction, UPLC orchestration, source maps, context decoding, and cost integration.

## 2. Proposed layer model

```text
┌──────────────────────────────────────────────────────────────────────┐
│ Language products                                                    │
│ CABOL | PasCard | AdaBasic | CardaLog | Karda                       │
├──────────────────────────────────────────────────────────────────────┤
│ Language-owned layers                                                │
│ lexer/parser → surface AST → typed AST → domain IR                  │
│                Cabol IR | PasCore | BasicCore | RelCore | ArrayCore │
├──────────────────────────────────────────────────────────────────────┤
│ Shared Cardano Semantic Kernel                                       │
│ nominal ledger types, schemas, purposes, interval/value semantics,  │
│ context views, builtins, bounds, diagnostics, ABI lock model        │
├──────────────────────────────────────────────────────────────────────┤
│ Shared lowering support                                              │
│ Cps_builder, deterministic names, source spans, primitive wrappers, │
│ bounded folds, V3 entry wrapper, encoding metadata                  │
├──────────────────────────────────────────────────────────────────────┤
│ Existing CABOL substrate, productized                                │
│ CPS IR/validation/optimization → UPLC codegen/validation/optimization│
├──────────────────────────────────────────────────────────────────────┤
│ Artifact services                                                    │
│ UPLC text/flat, source map, blueprint, schema lock, manifest, costs │
├──────────────────────────────────────────────────────────────────────┤
│ External execution and proof tools                                   │
│ pluc; optional CABOL-specific Blaster path; future generic verifier │
└──────────────────────────────────────────────────────────────────────┘
```

## 3. Why not one universal typed AST

A small shared scalar IR may eventually be useful, but it should not be the architecture’s first promise.

- CardaLog needs variables with modes, relation schemas, rule strata, joins, aggregates, and proof constructors.
- Karda needs shapes, axes, keys, table schemas, sparse alignment, and fusion opportunities.
- PasCard and AdaBasic can plausibly share many scalar constructs, but their diagnostics and control-flow rules remain different.
- CABOL already has a mature source AST and transform whose compatibility should not be endangered by a premature rewrite.

The common semantic level is therefore a **kernel of types and operations**, not necessarily one tree representation. Each domain IR lowers through a shared CPS builder.

## 4. Proposed OCaml packages

Names are provisional; public interfaces are more important than directory spelling.

### 4.1 Foundation packages

```text
cabol.loc
cabol.diagnostic
cabol.name_supply
cabol.optimization_level
cabol.cardano_types
cabol.cardano_schema
cabol.cardano_semantics
cabol.cardano_v3
cabol.abi
cabol.artifact
cabol.costing
```

Responsibilities:

- `loc`: source file IDs, byte offsets, line/column ranges, synthetic spans, and span merging;
- `diagnostic`: stable codes, severity, primary/secondary labels, notes, help, and machine JSON;
- `name_supply`: deterministic fresh names scoped to one compilation;
- `cardano_types`: nominal host-side model for hashes, credentials, values, intervals, purposes, and context views;
- `cardano_schema`: Data constructor/field definitions and schema locks;
- `cardano_semantics`: language-neutral definitions of interval, Value, address, signature, output, and purpose predicates;
- `cardano_v3`: ScriptContext layout indices and safe CPS destructuring/builders;
- `abi`: blueprint and schema compatibility checks;
- `artifact`: UPLC, source maps, blueprint, manifest, and reports;
- `costing`: pluc capability detection, evaluation, and budget parsing.

### 4.2 Backend packages

```text
cabol.cps                    existing, curated
cabol.cps_builder            new
cabol.uplc                   existing, curated
cabol.backend                new orchestration service
cabol.backend_testing        direct CPS fixtures and differential harness
```

### 4.3 Frontend packages

```text
pascard.syntax
pascard.typing
pascard.core
pascard.lowering
pascard.cli
pascard.lsp

adabasic.syntax
adabasic.typing
adabasic.core
adabasic.lowering
adabasic.cli
adabasic.lsp

cardalog.syntax
cardalog.typing
cardalog.relcore
cardalog.planner
cardalog.lowering
cardalog.cli
cardalog.lsp

karda.syntax
karda.typing
karda.arraycore
karda.optimizer
karda.lowering
karda.cli
karda.lsp
```

CABOL remains in its existing packages initially. Refactoring its surface packages is not a prerequisite for new frontends.

## 5. Stable backend API

### 5.1 Configuration

```ocaml
type target = Cardano_uplc_v3

type t = {
  target : target;
  optimization : Optimization_level.t;
  pretty : bool;
  validate_semantics : bool;
  emit_source_map : bool;
  emit_blueprint : bool;
  emit_manifest : bool;
  collect_costs : bool;
  language_id : string;
  language_version : Semver.t;
  compiler_version : string;
  deterministic_seed : string;
}
```

Only Cardano V3 is present initially. The type is still a variant so an unsupported target is explicit rather than silently routed.

### 5.2 Backend input

```ocaml
type symbol = {
  generated_name : Cps_ast.var;
  source_name : string option;
  span : Loc.t option;
  kind : Symbol_kind.t;
}

type t = {
  program : Cps_ast.program;
  source_files : Source_file.t list;
  symbols : symbol list;
  script_purpose : Cardano_types.script_purpose;
  datum_schema : Abi.schema option;
  redeemer_schema : Abi.schema option;
  parameters_schema : Abi.schema option;
  entry_metadata : Entry_metadata.t;
}
```

### 5.3 Backend artifacts

```ocaml
type t = {
  uplc_program : Uplc_ast.program;
  uplc_text : string;
  uplc_compact_text : string option;
  source_map_v3 : Yojson.Safe.t option;
  blueprint : Yojson.Safe.t option;
  schema_lock : Yojson.Safe.t option;
  cip171_manifest : Yojson.Safe.t option;
  cost_report : Cost_report.t option;
  structural_report : Structural_report.t;
  build_fingerprint : string;
}
```

### 5.4 Service

```ocaml
val compile_from_cps :
  Backend_config.t ->
  Backend_input.t ->
  (Backend_artifacts.t, Diagnostic.t list) result
```

The service owns counter initialization, validation order, optimization order, and artifact reproducibility.

## 6. Required compilation order

```text
1. establish per-compilation deterministic name/span supplies
2. validate backend input metadata
3. CPS optimize at selected level
4. CPS well-formedness validation
5. assert or construct language-neutral field information
6. UPLC code generation
7. pre-optimization UPLC structural validation
8. UPLC optimization at selected level
9. post-optimization UPLC structural validation
10. optional semantic validation/evaluation through pluc
11. deterministic pretty/compact printing
12. source-map serialization
13. blueprint/schema/manifest generation
14. optional cost collection
15. build fingerprint and artifact return
```

Any free variable, free continuation, invalid UPLC structure, or source-map ownership conflict is a compiler error, not a user contract rejection.

## 7. `Cps_builder` design

Direct construction of CPS terms should be possible for expert backend code but uncommon in frontends.

### 7.1 Builder goals

- make variable binding and continuation scope safe by construction;
- attach source locations at creation time;
- provide typed wrappers over primops;
- centralise list, Data, Value, interval, signature, and context helpers;
- make accept/reject control explicit;
- avoid `TSelect` until field selection is language-neutral;
- isolate encoding metadata;
- expose cost-relevant operations to frontend analyses.

### 7.2 Sketch

```ocaml
module Cps_builder : sig
  type 'a repr
  type env

  val int : Z.t -> Cardano_types.integer repr
  val bytes : bytes -> Cardano_types.bytes repr
  val bool : bool -> Cardano_types.bool repr

  val let_ : ?span:Loc.t -> string -> 'a repr -> ('a repr -> 'b repr) -> 'b repr
  val if_ : Cardano_types.bool repr -> then_:'a repr -> else_:'a repr -> 'a repr
  val require : ?span:Loc.t -> Diagnostic_code.t -> Cardano_types.bool repr -> unit repr
  val accept : unit -> never repr
  val reject : Diagnostic_code.t -> never repr

  val decode_v3_context : Cps_ast.var -> Cardano_v3.context repr
  val signed_by : Cardano_v3.tx repr -> Cardano_types.payment_key_hash repr -> bool repr
  val value_covers : Cardano_types.value repr -> Cardano_types.value repr -> bool repr
  val fold_bounded : Bound.t -> ('a repr -> 'b repr -> 'a repr) -> 'a repr -> 'b list_repr -> 'a repr

  val finish : name:string -> params:string list -> never repr -> Backend_input.t
end
```

The phantom types are illustrative. The implementation may instead use GADTs or a checked untyped builder, but primitive arity and result categories should not remain stringly typed.

## 8. Frontend contract

A common module signature can standardise tooling without standardising semantics:

```ocaml
module type FRONTEND = sig
  type parse_tree
  type typed_program
  type domain_ir

  val language_id : string
  val language_version : Semver.t

  val parse : Source_file.t -> (parse_tree, Diagnostic.t list) result
  val format : parse_tree -> string
  val check : parse_tree -> (typed_program, Diagnostic.t list) result
  val lower_domain : typed_program -> (domain_ir, Diagnostic.t list) result
  val lower_cps : domain_ir -> (Backend_input.t, Diagnostic.t list) result
  val explain : domain_ir -> Explain_document.t
end
```

LSP and CLI layers depend on this interface plus optional language capabilities.

## 9. Cardano Semantic Kernel

The kernel should contain semantic functions expressed at three levels:

1. **host reference model** for property tests and interpreters;
2. **frontend signature** for type checking and constant evaluation;
3. **CPS implementation** for on-chain lowering.

For example, `interval_starts_at_or_after` must have one normative definition with:

- a host OCaml function over the reference interval model;
- a typed symbol visible to frontends;
- a CPS builder implementation;
- positive, negative, boundary, and malformed-data tests.

This three-level pattern prevents each frontend from independently encoding crucial ledger semantics.

## 10. Domain IR requirements

### 10.1 PasCore

- nominal typed variables;
- records and variants;
- pure expressions;
- statements already checked for definite assignment;
- structured `if`, `case`, bounded iteration;
- explicit `Require`, `Accept`, `Reject`;
- Cardano kernel operations.

### 10.2 BasicCore

May share implementation pieces with PasCore, but preserves:

- source statement boundaries for explanations;
- BASIC-specific diagnostic intent;
- explicit local mutation lowered to SSA;
- simplified type and module rules.

An internal shared scalar IR is acceptable if it does not erase language-specific diagnostics before checking.

### 10.3 Relational Core

- typed predicate declarations;
- modes and determinism;
- facts and rules;
- variable binding graph;
- set/bag relation identity;
- strata and ground negation;
- aggregate nodes;
- witness constructors;
- selected finite join plan;
- cardinality/cost annotations.

### 10.4 Array Core

- scalar and array types;
- dimensions, named axes, key domains, and upper bounds;
- dense/sparse/table/keyed-table representation;
- map/reduce/scan/filter/group/join/lookup/alignment nodes;
- purity and totality information;
- fusion/materialisation decisions;
- audit-normal form;
- cardinality/cost annotations.

## 11. Representation policy

### 11.1 Boundary representation

Datum, redeemer, parameters, and ScriptContext arrive as Plutus Data. Decoding is explicit and schema-driven.

### 11.2 Internal representation

New frontends should not inherit CABOL’s `WORKING-STORAGE` Church encoding merely for convenience. The initial policy should be:

- use native primitive values for integers, bytes, booleans, lists, and Data where supported;
- decode records/variants once when profitable;
- use explicit tagged internal representation selected by the backend team;
- record encoding decisions in `var_encodings` or a successor metadata structure;
- benchmark representation choices before freezing an ABI-independent internal layout.

### 11.3 No ABI dependence on optimizer details

User-visible Data constructor tags and field order are ABI. Internal let placement, fusion, CPS names, and UPLC optimizer choices are not ABI, although they affect script hashes and therefore require reproducible builds.

## 12. Source maps

### 12.1 Requirements

- source location type independent of CABOL AST;
- generated variables associated with source symbols and expressions;
- multi-file module maps;
- synthetic spans labelled rather than falsely attributed;
- stable mapping across pretty and compact UPLC where supported;
- source-map validation in tests;
- LSP and editor side-view compatibility.

### 12.2 Domain-specific map features

- CardaLog should map join/filter fragments back to rule literals and generated witness checks.
- Karda should map fused loops back to every contributing array verb and expose the fusion group.
- AdaBasic should preserve statement-level stepping/explanation.
- PasCard should preserve expression and `require` clauses.

## 13. Determinism and concurrency

A multi-language compiler will be invoked concurrently by tests, build systems, and LSP workers. Process-global mutable counters are unsafe unless isolated.

Required properties:

- same source, config, dependency lock, and compiler version produce the same artifacts;
- compilation order of files does not change names or script hashes;
- parallel LSP requests do not leak names or spans;
- all generated maps and manifests use stable file ordering;
- timestamps are excluded from hashed artifacts or supplied explicitly.

The preferred fix is explicit name/span supply. A mutex plus counter reset is only an interim compatibility measure.

## 14. Error taxonomy

```text
CARD-*   shared Cardano semantic and schema errors
BACK-*   CPS/UPLC/backend compiler errors
ABI-*    schema and compatibility errors
PASC-*   PasCard syntax/type/semantic errors
ABAS-*   AdaBasic syntax/type/semantic errors
CLOG-*   CardaLog mode/strata/finite-plan errors
KARD-*   Karda shape/axis/key/alignment errors
TOOL-*   CLI/LSP/package errors
```

User errors must never be reported as raw OCaml exceptions. Compiler invariants should retain stack/debug information in developer mode while producing a stable diagnostic envelope.

## 15. Midnight and verification boundaries

### 15.1 Midnight

Do not route new frontends to the existing Midnight backend. It lowers CABOL AST directly and has separate active branches. Supporting Midnight requires either:

- a target-neutral semantic IR rich enough for the language; or
- a separate language-specific lowering.

That is a future architecture decision.

### 15.2 Blaster

The existing generator walks CABOL AST and UPLC. New frontend support requires a generic property/obligation IR and a stable compiled-UPLC proof interface. Until then, new languages may reuse external UPLC verification tools but must not advertise CABOL’s source-level verification features.

## 16. Architecture acceptance gates

The shared architecture is ready for frontend release work when:

1. CABOL CLI, batch, run, and LSP all use `compile_from_cps`;
2. direct CPS fixtures compile without importing CABOL AST;
3. a frontend can depend on location, diagnostics, Cardano schema, CPS builder, and backend without `cabol.common`’s full AST;
4. V3 context decoding is shared and tested;
5. source maps can be emitted from a non-CABOL source file;
6. parallel compilation is deterministic;
7. no frontend copies UPLC orchestration;
8. API surfaces have curated `.mli` files and compatibility tests.
