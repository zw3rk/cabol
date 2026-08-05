# Context, Decisions, and Provenance

## 1. Why this document exists

The design emerged across separate discussions about AdaBasic, PasCard, a Prolog-family logic language, and an APL/K-family array language. This document preserves the shared context so that individual implementation teams do not independently reinterpret the family and accidentally build incompatible products.

The repository facts in this dossier come from the attached **CABOL Compiler Infrastructure — Engineer Handoff Overview**, which surveyed the checkout at:

```text
/Users/angerman/Projects/zw3rk/cabol
branch: audit/2026-06-17-findings
commit: 685a2959
```

Those facts are a snapshot. Corpus counts, Blaster status, branch tips, and local worktree topology must be re-checked before implementation begins.

## 2. Established cross-language decisions

### 2.1 The languages are siblings, not syntax themes

The family exists because different people reason about contracts in different ways:

| Language | Unit of thought | Primary promise |
|---|---|---|
| CABOL | records, divisions, business procedures, obligations | institutional policy that reads like operational documentation |
| AdaBasic | named variables and straightforward instructions | low-ceremony policy expression and teaching without unsafe BASIC semantics |
| PasCard | types, records, structured blocks, explicit validators | audit-first executable specification with strong static discipline |
| CardaLog | facts, relations, rules, derivations | authorization and state transitions as explainable proofs |
| Karda | keyed vectors, arrays, tables, reductions, equations | compact and auditable reconciliation over finite transaction data |

The family is not justified by nostalgia alone. COBOL, BASIC, Pascal, Prolog, APL, and K contribute recognisable cognitive models, but every language must be redesigned around Cardano’s eUTxO execution model, determinism, resource limits, and data encodings.

### 2.2 The family slogan

> **CABOL narrates; AdaBasic teaches; PasCard structures; CardaLog infers; Karda balances.**

For Karda, the additional slogan is:

> **Transactions are tables. Values are keyed vectors. Validators are equations.**

For CardaLog:

> **Contracts as relations, transactions as proofs.**

For PasCard:

> **Contracts that look like specifications, behave like programs, and audit like financial controls.**

AdaBasic’s agreed centre is:

> A small, strongly typed, BASIC-shaped language for expressing, testing, explaining, and verifying bounded Cardano authorization policies.

### 2.3 OCaml and the CABOL backend are the common implementation base

The prior discussions consistently converged on independent OCaml frontends sharing CABOL’s backend technology. The attached handoff sharpens that conclusion:

- reuse the CPS AST, CPS optimizers, CPS validator, UPLC AST, UPLC code generation, UPLC optimizers, structural validation, pretty-printing, and much of source-map machinery;
- do not reuse CABOL’s parser, hierarchy builder, source AST, semantic validator, or CABOL-to-CPS transform as the semantic frontend for another language;
- do not translate another language to CABOL source;
- do not assume that CABOL’s Midnight or Blaster paths are reusable merely because UPLC compilation is reusable.

### 2.4 Cardano semantics must be explicit, not disguised as ordinary imperative state

All languages must expose the essential facts of the eUTxO model:

- a validator inspects a proposed transaction and either succeeds or fails;
- it does not mutate global state;
- a state transition is represented by consuming old UTxOs and creating new UTxOs;
- datums, redeemers, transaction fields, script purpose, and continuing outputs are explicit concepts;
- validity is an interval, not a magical current-time variable;
- authorization comes from transaction evidence, such as signatories, consumed references, minted quantities, certificates, votes, and outputs.

Imperative-looking syntax in PasCard and AdaBasic is a presentation model that lowers to pure terms and CPS. It must never imply hidden mutable ledger state.

### 2.5 Strong typing and boundedness are family-wide requirements

The family rejects “historically authentic” features that undermine predictability:

- AdaBasic has no dynamic variant type, implicit string-to-number conversion, line-number control flow, `GOTO`, `GOSUB`, or `ON ERROR RESUME NEXT`.
- PasCard has no pointers, unrestricted recursion, arbitrary exception unwinding, file I/O, or object runtime.
- CardaLog has no cut, assert/retract database, unrestricted negation-as-failure, unbounded term generation, or unconstrained depth-first search.
- Karda has no implicit axis alignment, ambient null, uncontrolled array growth, unbounded rank polymorphism, or opaque tacit expression as the only audit representation.

Every collection operation must either have a static bound, derive a protocol-bound worst case, or insert an explicit runtime guard whose failure is part of validator semantics.

### 2.6 The new frontends target Cardano first

The first shared target is `CARDANO-UPLC-V3`. CABOL’s Midnight path is currently CABOL-AST-native and bypasses CPS. A target-neutral family IR may be considered later, but it must not be invented merely to claim multi-backend support.

## 3. Established language-specific direction

### 3.1 PasCard

- Pascal-inspired, but not a Pascal compiler with Cardano libraries.
- Audit-first, nominally typed, explicit, structured, and intentionally unsurprising.
- Uses units/modules, records, variants/enums, functions, procedures limited to pure local transformations, `case`, `if`, bounded loops, `require`, `reject`, and `accept`.
- Uses purpose-specific validator declarations rather than an untyped generic entry point.
- Correct time policy uses interval relations such as “starts at or after deadline” and “ends before deadline,” never `CurrentTime`.
- Recommended implementation: independent Menhir/OCaml frontend, language-specific typed AST and lowering, shared Cardano semantic package, CPS/UPLC backend, artifacts, source maps, costing, and eventually verification obligations.

### 3.2 AdaBasic

- BASIC-shaped, but small, nominally typed, and deterministic.
- Retains approachable keywords such as `DIM`, `TYPE ... END TYPE`, `ENUM`, `IF ... THEN`, `SELECT CASE`, and simple loops.
- Rejects weak typing, global mutable state, line numbers, unstructured jumps, unbounded loops, and implicit conversions.
- Optimised for teaching, business-rule review, generated policy, and low-ceremony contracts rather than for expert language minimalism.
- The compiler should explain Cardano-specific mistakes in domain language rather than surfacing UPLC errors.

### 3.3 CardaLog

- Prolog-family surface, Mercury-like modes and determinism, Datalog-like finite relational semantics, and a constraint/planning mode off-chain.
- Treats the transaction context as a finite database of typed relations.
- Rules are allowed only when the compiler can prove a finite evaluation plan.
- Supports stratified, ground negation; explicit set/bag semantics; bounded aggregates; proof-labelled derivations; and compact witnesses that are rechecked on-chain.
- The on-chain language is a verifier, not a general interactive Prolog engine.
- The same rules may support an off-chain transaction planner, explanation engine, or witness constructor, but planner output is never trusted without on-chain revalidation.

### 3.4 Karda

- K/q/APL-inspired, but designed around Cardano tables and multi-asset values.
- Name: **Karda**, expanded as **Keyed-Array Relational Data Algebra**.
- Statically typed arrays, keyed axes, sparse vectors, tables, keyed tables, reductions, scans, grouping, joins, and explicit alignment.
- Canonical source uses a restrained ASCII vocabulary. An optional Unicode/APL glyph view may be supplied by the formatter or editor. The language must not require a specialist keyboard to be reviewable.
- Multi-asset `Value` is treated as a sparse keyed vector, not a positional array.
- Concise source must have a deterministic “audit-normal” expansion that names each operation and makes alignment, grouping, defaults, and bounds explicit.

## 4. Decisions added by this dossier

The prior discussions supplied the language intent. The following are concrete proposals added here to make parallel implementation possible:

1. Introduce a shared **Cardano Semantic Kernel** rather than forcing every frontend through a single universal source-level AST.
2. Preserve language-specific typed IRs: PasCore, BasicCore, Relational Core, and Array Core.
3. Add a shared `Cps_builder` and typed primitive catalogue so frontend teams do not hand-assemble fragile CPS terms.
4. Extract `compile_from_cps` before declaring any second frontend production-ready.
5. Make source spans, diagnostics, name supply, schema locks, blueprints, and cost reports shared services.
6. Require cross-language semantic fixtures and generated ScriptContext differential tests.
7. Scope all new frontends to Plutus V3 first; treat Midnight and generic Blaster integration as later programmes.
8. Use stable language and ABI version fields in every compiled artifact.
9. Use separate executables initially, backed by common libraries, rather than one monolithic CLI parser.
10. Treat Karda’s Array IR as a reusable collection-optimisation substrate only after evidence; do not make Karda syntax or semantics the universal family core by assumption.

## 5. Known open questions carried forward

- Should the family have an umbrella product name, or remain a CABOL repository containing named sibling languages?
- Should CABOL’s warning-only type checker be hardened as part of the family work, or preserved for compatibility?
- Should user-defined ADTs use Plutus Data at all internal boundaries in version 1, or use a more efficient internal representation after decoding?
- Should frontends share a compact scalar typed IR before CPS, or only share the Cardano kernel and CPS builder?
- Can the source-map pipeline be made language-neutral without retaining a dependency on CABOL’s `Ast.loc` package?
- How should cost bounds be stated for transaction collections whose cardinality is bounded indirectly by transaction size rather than a fixed ledger constant?
- Should CardaLog witnesses be encoded in redeemers, derived entirely from transaction indices, or support both modes?
- Should Karda permit traditional one-character verbs in canonical source, or reserve them for an optional view?
- How much ABI compatibility is required across languages: identical Data schemas, identical blueprint schemas, identical script hashes, or only equivalent behaviour?
- Can the existing Blaster generator be split into a generic UPLC proof path plus frontend-specific property lowering without destabilising active residual work?

These questions are recorded with decision criteria in document 17.
