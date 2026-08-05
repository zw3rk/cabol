# Glossary

This glossary defines terms as used in this dossier. It is not a replacement for the Cardano ledger, Plutus Core, or individual language specifications.

## A

### ABI

Application Binary Interface. Here, the public encoding contract for validator parameters, datum, redeemer, witnesses, and relevant generated artifacts. It includes Plutus `Data` constructor tags, field order, primitive encoding, collection structure/bounds, and version identity.

### ABI profile

A named set of canonical schema/encoding rules shared by the language family, for example `family-v1`.

### Accept

The normalized semantic outcome that a validator permits the transaction/action. The exact UPLC return/error convention is backend-specific; the corpus compares a normalized outcome.

### Admitted subset

The precisely documented part of a language accepted for on-chain compilation. A language may have richer off-chain/interpreter features that are not admitted on chain.

### Aggregate

An operation that reduces a finite relation/table/group to a value, such as `count`, `sum`, `min`, or `max`. CardaLog and Karda aggregates require explicit semantics for duplicates, emptiness, bounds, and cost.

### Aiken

An existing Cardano smart-contract language used as an ecosystem comparison point. The family should not duplicate it without a distinct value proposition.

### ArrayCore

Proposed typed, bounded, language-specific intermediate representation for Karda. It retains arrays, tables, axes, keys, sparse values, group/join/reduction operations, shapes, and bounds until Karda-specific analysis and optimization are complete.

### Artifact manifest

A machine-readable file tying source hashes, language/compiler/backend/target/ABI versions, configuration, schemas, generated UPLC, source map, validation/cost capabilities, and reproducibility metadata together.

### Audit-normal form

A compiler-generated expanded representation intended to expose the operational meaning of concise source. Most important for Karda; analogous structured explanation forms exist for other languages. It is an audit aid, not an independent proof.

## B

### Backend

The shared compiler portion that accepts a well-formed CPS program plus metadata and produces validated/optimized UPLC and associated artifacts.

### Backend API

The narrow versioned interface around `compile_from_cps`, not every OCaml module in `cabol.cps` or `cabol.uplc`.

### Bag

A multiset relation/table where duplicate rows have multiplicity and may affect aggregates or joins. CardaLog defaults to set semantics in the proposal; bags are explicit.

### BasicCore

Proposed typed, bounded domain IR for AdaBasic. It retains structured BASIC-like control flow and language-level requirement/diagnostic provenance before CPS lowering.

### Blaster

The existing CABOL formal-scaffold path that generates Lean projects concerning compiled UPLC. It currently walks CABOL AST plus UPLC and is not automatically reusable by other frontends.

### Bound

A maximum cardinality, iteration count, recursion/witness depth, bytes length, or related resource dimension used to make on-chain work finite and costable. Bounds may be static, parameterized, or runtime-guarded, but never silently truncate input.

### Blueprint

A CIP-57 Plutus blueprint describing validator interfaces and schemas. In the proposed architecture it is generated from shared schema metadata.

## C

### CABOL

Cardano Business Oriented Language, the existing COBOL-inspired DSL and compiler. In the family: **CABOL narrates**. It is the compatibility anchor and current owner of the mature CPS→UPLC Cardano path.

### Canonical encoding

The single preferred byte/`Data` representation for a schema value under an ABI profile. A decoder’s treatment of noncanonical forms must be explicit.

### CardaLog

The proposed typed finite logic/relational language. In the family: **CardaLog infers**. Its slogan is “contracts as relations, transactions as proofs,” with “proofs” carefully qualified as derivations or checked witnesses unless formally machine-proved.

### Cardano semantic kernel

The proposed language-neutral OCaml packages defining nominal ledger types, V3 purpose views, schemas, interval operations, sparse `Value`, context operations, bounds, and stable rejection classes.

### CEK

A common evaluator-machine formulation for lambda calculi/Plutus Core. The handoff reports no in-tree CABOL UPLC CEK; execution currently relies on external `pluc`.

### Certifying

A Plutus V3 script purpose concerning certificate actions. It needs a dedicated context view and executable fixture before the family claims support.

### ChurchEncoded

The encoding used for some CABOL working-storage structures through Church pairs. It is part of current CABOL internals and not the proposed representation contract for new frontend records.

### Closed world

A relational assumption under which facts not derivable from the finite input database/rules are considered absent for admitted negation. CardaLog uses a controlled, stratified policy rather than unrestricted Prolog negation-as-failure.

### Compiler defect

An internal failure such as free variables, invalid CPS/UPLC, miscompilation, wrong source map, or uncaught decoder path. It is not reported as an ordinary user policy rejection.

### Compiler target

The output platform/version, initially Cardano Plutus V3/UPLC. CABOL source currently declares a compiler target; the family manifest/backend config also records it.

### Context view

A typed façade over decoded `ScriptContext`/transaction information. Purpose-typed views expose only operations meaningful to spending, minting, certifying, rewarding, voting, or proposing.

### Continuing output

An output that recreates a stateful spending validator at the relevant script identity/address, often with a next datum. Policies must define exact identification and cardinality.

### Corpus

The canonical cross-language example/test suite containing language-neutral specifications, schemas, vectors, reference models, implementations, expected outcomes, artifacts, and costs.

### Cost model

The protocol/evaluator rules assigning CPU and memory budget to UPLC execution. Cost observations are meaningful only with the exact model/version recorded.

### CPS

Continuation-Passing Style intermediate representation in CABOL. It contains explicit values, variables, lets, continuations, primitive calls, conditionals, halt, and error. It is the proposed shared backend hinge.

### CPS builder

A proposed source-span-aware API for safely constructing CPS terms, context decoders, bounded folds, `Value` operations, and rejection paths without each frontend manipulating raw constructors extensively.

## D

### Datum

Public data associated with a script output or otherwise supplied to a spending validator, according to the ledger/interface. Its exact optionality/form and schema are explicit.

### Derivation

A CardaLog explanation showing which facts and rules establish a query. A derivation is not necessarily serialized on chain and is not automatically a formal theorem.

### Determinism declaration

A CardaLog/Mercury-inspired statement about how many results/proofs a predicate may produce for a call mode, such as deterministic, semideterministic, multi, or nondeterministic. Exact syntax/classes remain subject to design.

### Diagnostic code

A stable namespaced machine identifier for a compile/tooling issue, independent from mutable explanatory prose.

### Differential testing

Executing semantically corresponding representations—reference model, domain interpreter, optimization levels, compiled languages—and checking normalized outcome agreement.

### Domain IR

A language-owned typed intermediate representation preserving the computational concepts needed for static analysis, optimization, diagnostics, and audit before lowering to CPS.

## E

### eUTxO

Extended Unspent Transaction Output model used by Cardano. Validators inspect a transaction context and authorize spending/minting/etc.; they do not mutate global state in the ordinary imperative sense.

### Entry point

A validator/policy declaration compiled as a script for a specific purpose with parameters and public schemas.

### Extensional relation

A CardaLog relation whose rows/facts come directly from input data/context rather than being derived by rules.

## F

### Field info

Metadata used by CABOL UPLC codegen for CPS `TSelect` record paths. It is currently CABOL-AST-shaped. New frontends initially avoid `TSelect` and use explicit shared destructuring.

### Finite relation

A bounded set/bag of typed rows over a finite domain, suitable for predictable on-chain evaluation.

### Flat serialization

A deployable binary encoding of UPLC/Plutus Core, distinct from textual UPLC. Exact tooling support is an implementation item.

### Formatter

A deterministic, idempotent source pretty-printer. It does not change semantics and is part of review/reproducibility UX.

### Frontend

The language-specific lexer/parser, resolver, type/domain checker, domain IR, formatter, interpreter, and CPS lowering.

## G

### Glyph view

Optional editor rendering of Karda ASCII constructs as APL-style glyphs. It is presentation only; canonical source and hashes remain ASCII.

### Golden test

A test comparing generated text/data to a stored expected artifact. Useful for intentional output stability, but weaker than semantic differential testing when optimizer text can change safely.

### Governance purpose

Collective reference to V3 voting/proposing and related governance-context operations. Each exact purpose remains distinct.

## H

### Handoff

The attached engineer-produced snapshot of CABOL repository architecture, pipeline, branch topology, reusable layers, debt, tooling, and suggested second-frontend onboarding.

### Halt

CPS terminal success form (`THalt` in the reported CPS IR). Languages map their accept semantics through backend conventions.

## I

### Independent oracle

A semantic implementation deliberately separate from the compiler lowering it checks, such as a simple OCaml reference predicate.

### Intensonal relation

A CardaLog relation derived by rules from extensional and other intensional relations.

### Interval

A validity range with lower/upper bounds, possible infinity, and open/closed semantics. It is not a trusted point timestamp.

### IR

Intermediate representation. The dossier distinguishes surface AST, typed AST/domain IR, CPS, and UPLC.

## J

### Join

Combining relation/table rows by key/predicate. Join multiplicity, key uniqueness, bounds, ordering, and algorithm/cost must be explicit.

## K

### Karda

The proposed Keyed-Array Relational Data Algebra language. In the family: **Karda balances**. It treats transactions as tables, values as keyed vectors, and validators as equations.

### Keyed axis

An array dimension whose elements are identified/aligned by semantic keys rather than position.

### Keyed table

A table with declared unique or multiplicity-aware key columns supporting lookup/join/group operations.

### Kernel

See Cardano semantic kernel. It is a semantic/API package, not a common source language.

## L

### Language specification version

Version of source syntax/static/dynamic semantics, distinct from compiler implementation and ABI versions.

### Linkage

CABOL terminology for chain/public parameters mapped over ScriptContext data. Current CABOL classifies some names by suffix; new frontends use explicit typed entry declarations.

### Lockfile

A project file pinning resolved local/content-addressed dependencies, hashes, language/backend/ABI compatibility, and module graph.

### Logic language

Here, CardaLog: finite typed relations and Horn/Datalog-like rules, not unrestricted general Prolog.

### Lowering

Translation from a typed/domain IR into a lower representation such as CPS while preserving semantics and source provenance.

### LSP

Language Server Protocol. Each language has language-owned services over a proposed shared transport/workspace/backend-preview foundation.

## M

### Malformed input

Public `Data` or ScriptContext that fails the expected constructor/arity/primitive/bound/schema decode. It is distinct from well-formed input that violates a policy.

### Manifest

See artifact manifest or project manifest, depending on context. A project manifest configures workspace/toolchain; an artifact manifest records compilation provenance.

### Metamorphic property

A relation between test inputs/outputs, such as output reordering preserving aggregate payment semantics, used when deriving an exact oracle for every case is inconvenient.

### Midnight

A separate experimental CABOL target/path producing Compact/Midnight IR/ZKIR artifacts directly from CABOL AST, not through the Cardano CPS→UPLC substrate. It is outside initial new-frontend scope.

### Minting

A script purpose controlling assets under a policy ID. The current policy ID must be obtained through a purpose-typed V3 view.

### Mode

In CardaLog, the input/output binding pattern under which a predicate may be called and compiled predictably.

### Module

A source-level namespace/import/compilation unit with logical identity governed by project/package configuration.

## N

### Named axis

A Karda array dimension carrying a semantic name, potentially with keys, so operations align intentionally rather than by accidental position.

### Negation-as-failure

The Prolog behaviour where failure to prove a goal is treated as negation. General unsafe use is excluded; CardaLog proposes stratified, range-restricted negation over finite relations.

### Nominal type

A type distinct because of its declared identity, not merely representation. `PolicyId` and `PubKeyHash` may both contain bytes but are not interchangeable.

### Noncanonical encoding

A `Data` representation that may decode to a logical value but is not the ABI profile’s unique preferred encoding. Acceptance policy must be explicit.

## O

### Off-chain planner

CardaLog functionality that can search/construct transactions or witnesses outside the validator. Its capabilities may exceed the on-chain admitted subset.

### Optimization level

CABOL currently supports O0–O3 across CPS/UPLC with progressively stronger transformations. Semantics must remain equivalent; exact algorithms are compiler-versioned.

### Oracle

A source of expected semantic truth for tests. No majority-vote oracle is used.

## P

### PasCard

The proposed Pascal-inspired, audit-first Cardano language. In the family: **PasCard structures**. It uses strong nominal typing, structured control, explicit requirements, purpose-specific validators, and bounded computation.

### PasCore

Proposed typed domain IR for PasCard preserving structured control, variants, schemas, bounds, and requirement provenance before CPS lowering.

### Partial operation

An operation not defined for all inputs, such as lookup of an absent key, head of empty list, malformed datum decode, or division by zero. It must be explicit/guarded.

### Pebble

The current Harmonic Labs language lineage formerly associated with plu-ts, used as an ecosystem comparison point.

### Plinth

The current name for the Haskell subset/compiler formerly known as Plutus Tx, used as a semantic/ecosystem comparison point.

### `pluc`

The evaluator/tooling used by CABOL for UPLC parse/eval/cost integration according to the handoff. Access may be private; capability must be reported explicitly.

### Plutus Data

The generic constructor/map/list/integer/bytes representation at validator boundaries.

### Plutus V3

The Cardano script version targeted initially, including six purpose classes noted in the handoff.

### Policy slice

The sub-`Value`/mint map belonging to one policy ID. A minting policy usually constrains its own slice exactly while optionally allowing unrelated policies.

### Proof-carrying redeemer

A redeemer containing a bounded witness (for example, a delegation path) that the validator checks. The witness is not trusted merely because it is supplied.

### Proposing

A Plutus V3 purpose concerning governance proposals/proposal procedures.

### Purpose-typed context

See context view.

## Q

### q-like table

Karda’s table/query influence from q/kdb+: columnar tables, grouping, keyed lookup, selection, and aggregation, adapted to typed bounded Cardano validation.

## R

### Redeemer

Public action/input selecting or parameterizing a validator branch, encoded as Plutus `Data` under a locked schema.

### Reference model

A simple language-neutral implementation of a canonical contract’s intended predicate/transition, independent from frontend lowering.

### Relation

A finite typed set or bag of rows/facts. CardaLog rules derive relations; Karda tables also support relational operations but with an array/table computational model.

### RelCore

Proposed CardaLog domain IR containing relation schemas, facts, rules, modes, determinism, strata, joins, aggregates, witnesses, bounds, and provenance.

### Reject

Normalized outcome for well-formed input that violates contract policy. It may carry a stable code/class.

### Reproducible build

A build where pinned inputs and normalized environment produce identical declared artifacts. The dossier distinguishes source, compiler, validated, and proof reproducibility levels.

### Resource-bound exceeded

A defined rejection/error class when admitted input exceeds compiler/language policy bounds; not silent truncation.

### Rewarding

A Plutus V3 purpose related to reward withdrawals. It needs a dedicated context fixture/view.

## S

### Scalus

A Scala 3 Cardano dApp/compiler platform used as an ecosystem comparison point.

### Schema

The logical public data type and exact encoding definition for parameters, datum, redeemer, or witness.

### Schema lock

A canonical content-addressed representation of a schema’s public encoding contract.

### ScriptContext

The Plutus V3 data supplied to a validator, reported in the handoff as a constructor containing transaction info, redeemer, and script info. Exact layout is centralized and version-pinned.

### Script purpose

The role under which a script runs: spending, minting, certifying, rewarding, voting, or proposing.

### Seminaive evaluation

A Datalog optimization that avoids recomputing already-known derivations during recursive closure. If used, it must agree with the naive finite semantics.

### Set

A relation/collection where duplicates do not change membership. Canonical encoding/uniqueness validation remains explicit.

### Source map

Mapping from generated UPLC spans/nodes to source locations and symbols. It is an audit and debugging artifact whose correctness is tested.

### Sparse vector

A keyed vector storing only relevant/nonzero entries, central to Karda and shared `Value` semantics.

### Spending

A script purpose validating consumption of a script-controlled UTxO, with current input/output reference and datum semantics.

### Stable rejection code

A machine identifier associated with a policy requirement/malformed class intended to survive ordinary diagnostic prose changes and remain useful in source maps/tests.

### Standard library

Language-facing helpers/modules. Ledger-facing operations must resolve to shared kernel semantics and declare bounds/partiality/cost.

### Stratification

A layering of CardaLog predicates that prevents cyclic negative dependencies and gives negation a finite well-defined meaning.

### Structural validation

Compiler checks that CPS/UPLC is well formed, including bound variables and valid shape. The handoff reports pre/post optimization UPLC validation on the compile path.

## T

### `TSelect`

A CPS term for record/field selection requiring CABOL-shaped `field_info`. New frontends initially avoid it.

### Table

A typed columnar finite collection of rows. Karda treats tables as central; CardaLog relations are conceptually similar but have different rule/mode semantics.

### Target schema version

The pinned ledger/Plutus representation revision that determines ScriptContext fields/constructors, separate from language ABI schemas.

### TCB

Trusted Computing Base: compiler/kernel/backend/toolchain components whose correctness affects generated validator semantics.

### Trace

Runtime diagnostic output from UPLC. Incidental trace ordering/text is generally less stable than normalized outcomes and requirement codes.

### Translation validation

Checking a specific optimization/translation result against its input semantics, potentially by tests or generated proof obligations, rather than proving the compiler globally once.

### Typed AST

A source-near representation after name/type checking. It may precede a more semantic domain IR.

## U

### UPLC

Untyped Plutus Core, the on-chain target IR/program representation. CABOL emits version 1.1.0 for Plutus V3 according to the handoff.

### UTxO

Unspent Transaction Output. In eUTxO, state is represented by outputs consumed/recreated under validator rules.

## V

### Validator

An on-chain program authorizing a transaction action for a particular purpose. In the reported CABOL V3 model, the generated program is a single-argument function over ScriptContext `Data`.

### Validity interval

See interval.

### Value

A multi-asset quantity keyed by policy ID/token name (including ADA treatment). It is not a scalar amount and has explicit equality/coverage/alignment semantics.

### Vertical slice

The smallest complete path from source through parser/static semantics/domain IR/CPS/backend/artifacts/execution for one canonical contract.

### Voting

A Plutus V3 governance purpose concerning votes/voter identity.

## W

### Witness

Bounded data supplied to help a validator check a property, such as a delegation path. It is validated, not trusted.

### Working storage

CABOL’s local record/state declaration area, currently often Church-encoded or flattened in bindings. It is not the shared record model for new languages.

### Workstream

A parallel implementation area with explicit ownership and merge/review obligations.

## X–Z

### ZKIR

Zero-knowledge intermediate representation in CABOL’s experimental Midnight path. It is not generated from the Cardano CPS backend and is outside initial frontend-family integration.
