# Language-Family Overview

## 1. Executive thesis

The family is a bet that Cardano contract correctness is not served by one universal syntax alone. Aiken, Plinth, Pebble, Scalus, and other tools already provide credible ways to write validators. A new family is justified only where it reduces a specific semantic distance:

- between institutional policy and executable control — CABOL;
- between a first-time or non-specialist author and a safe validator — AdaBasic;
- between an audit specification and implementation structure — PasCard;
- between authorization rules and an explainable derivation — CardaLog;
- between transaction-wide financial invariants and scalar loops — Karda.

The product is therefore not “five more Cardano languages.” The product is a **shared assurance-oriented compiler platform with several purpose-built views**.

## 2. Why a family rather than one language with five syntactic modes

A single language can have libraries, syntax sugar, and multiple notations, but the proposed paradigms differ below syntax:

- PasCard’s central static questions concern nominal types, definite assignment, structured control, exhaustive variants, and bounded iteration.
- AdaBasic’s central questions concern low-ceremony statements, simple diagnostics, constrained mutation, and educational traceability.
- CardaLog’s central questions concern modes, variable binding, finite-domain evaluation, strata, join plans, determinism, and proof trees.
- Karda’s central questions concern shape, axis identity, key alignment, sparse values, grouping, fusion, and aggregate cost.
- CABOL’s central questions concern hierarchical records, copybooks, divisions, procedural business vocabulary, and institutional verification statements.

Forcing these into one parser and one giant AST would create a language whose implementation is shared but whose semantics are accidental. Shared backend infrastructure is valuable. Shared source semantics are valuable only when the languages truly mean the same thing.

## 3. User personas

### 3.1 CABOL persona

- regulated or process-heavy organisation;
- business analyst paired with a compiler engineer;
- policies expressed in records, clauses, controls, and procedural sequences;
- high value placed on verbose traceability, stable copybooks, and formal evidence.

### 3.2 AdaBasic persona

- developer, auditor, educator, or domain expert who benefits from familiar imperative keywords;
- small authorization policies, training, generated code, prototypes, and review workshops;
- wants errors stated as “refund interval is not before deadline,” not “unexpected constructor in Data.”

### 3.3 PasCard persona

- professional contract engineer or auditor;
- prefers explicit modules, types, records, variants, functions, and structured blocks;
- needs code that reads like an executable specification rather than a compact functional expression.

### 3.4 CardaLog persona

- protocol designer reasoning about roles, delegation, state transitions, entitlement, reachability, and evidence;
- wants to ask “why did this transaction satisfy the policy?” and receive a derivation;
- may use the same rules off-chain to construct a witness or candidate transaction.

### 3.5 Karda persona

- quantitative protocol engineer, treasury engineer, DEX or batch-settlement designer, or auditor;
- reasons naturally in vectors, keyed values, tables, joins, reductions, and conservation equations;
- wants a concise source plus a mechanically expanded audit form.

## 4. Family design principles

### 4.1 Cardano-native semantics

The languages expose script purpose, datum, redeemer, transaction, interval, value, credential, output reference, continuing output, mint, withdrawals, certificates, votes, and proposals as typed domain concepts.

### 4.2 Auditability before cleverness

Every shorthand must have an unambiguous expansion. Rejected transactions should carry stable diagnostic codes in development artifacts. ABI schemas, constructor tags, and field order are explicit and locked.

### 4.3 Bounded total kernels

The on-chain subset prioritises total or explicitly failing functions. Loops, recursion, joins, and array operations require static or guarded bounds. Partial operations must return `Option`, require a default, or reject with a named diagnostic.

### 4.4 One semantic truth for shared primitives

`Value.covers`, interval comparisons, signature checks, purpose extraction, address credential extraction, datum decoding, and continuing-output selection must not be independently reimplemented by five teams.

### 4.5 Independent frontends, shared assurance

Each language owns its syntax, typed AST, semantic checker, formatter, and domain IR. Shared packages own ledger semantics, ABI, CPS construction, UPLC compilation, artifact generation, deterministic naming, and test harnesses.

### 4.6 Honest ecosystem positioning

The family must not claim superiority by default. It needs evidence that its specialised views reduce defects, review time, or verification effort.

## 5. Ecosystem comparison as of 5 August 2026

This comparison is intentionally candid and is not a procurement scorecard.

### 5.1 Aiken

Aiken is the practical default benchmark for a dedicated Cardano language. Its official materials describe a purely functional, statically typed standalone language focused on robust validator development, strong developer experience, testing, LSP tooling, and direct UPLC compilation. Its advantages are coherence, community adoption, documentation, and a deliberately focused on-chain language.

**Why not simply use Aiken?** In many projects, that is the correct answer. The family only has an advantage where its domain-specific surface materially improves auditability, teaching, institutional policy expression, relational explanation, or array-style reconciliation.

**What the family should copy:** high-quality diagnostics, formatter/LSP as first-class product, low configuration, tests in the language, documentation quality, and modular backend components.

### 5.2 Plinth / Plutus

Plinth is the renamed Plutus Tx path: a subset of Haskell compiled to Plutus Core/UPLC. It remains the semantic authority and provides access to Haskell’s type system and the canonical Plutus ecosystem.

**Strength:** expressive types, established semantics, proximity to the reference implementation, and flexibility for expert teams.

**Weakness relative to the family’s goals:** Haskell and the embedding/compiler boundary can create a larger conceptual surface than a domain specialist or audit reader wants. That does not make Plinth inferior; it makes it optimised for a different audience.

### 5.3 plu-ts / Pebble

Harmonic Labs’ historical `plu-ts` repository now redirects to a repository named **Pebble**. The current README presents Pebble as a functional language with an imperative bias targeting UPLC, while repository metadata still describes an embedded TypeScript DSL and transaction library. The lineage is active and evolving, so exact positioning should be re-checked during review.

**Strength:** TypeScript ecosystem proximity, active UPLC tooling, and a syntax that may feel familiar to web teams.

**Weakness relative to this family:** host/runtime and language-lineage complexity may be less suitable for the family’s goal of several explicitly audit-shaped paradigms. Again, this is a different product centre, not a blanket quality judgment.

### 5.4 Scalus

Scalus is a Scala 3-based full Cardano application platform spanning validator compilation, UPLC optimization, transaction construction, emulator/ledger tooling, testing, debugging, profiling, blueprints, deployment, and multiplatform execution.

**Strength:** a coherent full-stack environment for Scala teams and complex applications where validators are one component among many.

**Weakness relative to the family’s goal:** the family is not trying to provide the entire application runtime in version 1. It is instead trying to provide unusually specialised, review-oriented on-chain languages. Scalus may remain the stronger choice for an integrated Scala application stack.

### 5.5 The honest verdict

- **Aiken** is likely the strongest default for many new standalone validators.
- **Plinth** remains the strongest reference and expert Haskell route.
- **Pebble/plu-ts** is attractive for teams aligned with Harmonic Labs and TypeScript-oriented tooling.
- **Scalus** is compelling for full-stack Scala 3 Cardano development.
- **This family** is a higher-maintenance, higher-specialisation bet. It wins only if each language’s mental model creates measurable review, correctness, education, or automation benefits.

## 6. Portfolio strategy

### 6.1 Do not launch all languages as equal products on day one

The shared architecture should allow parallel implementation, but product maturity should be gated independently.

Recommended maturity ladder:

1. **Experimental parser/interpreter** — syntax and semantics can change.
2. **Compiler preview** — emits UPLC for a restricted subset; no ABI stability promise.
3. **Audit preview** — stable formatter, source maps, schemas, cost reports, and negative test corpus.
4. **Release candidate** — frozen language version, deterministic artifacts, external review, and migration policy.
5. **Supported release** — compatibility guarantees and documented security response.

CABOL starts ahead on the Cardano backend and corpus. New frontends should not inherit that maturity label automatically.

### 6.2 Suggested sequencing by evidence, not taste

- Backend extraction and shared Cardano semantics are mandatory first-order work.
- PasCard is the best test of whether a conventional typed frontend can reuse the substrate cleanly.
- AdaBasic can reuse much of PasCard’s scalar semantic machinery while testing a radically simpler surface and diagnostic model.
- CardaLog and Karda should prototype their domain IRs early, in parallel, because they create the greatest architectural pressure and the greatest risk of false sharing.
- Product investment after prototypes should follow measured evidence: defect detection, source clarity, UPLC cost, implementation complexity, and reviewer feedback.

## 7. Common user journey

Every language should support the following conceptual flow:

```text
source
  → format
  → parse
  → type/semantic check
  → inspect typed/domain IR
  → compile
  → inspect UPLC and source map
  → execute tests with generated or fixture ScriptContexts
  → inspect CPU/memory/size costs
  → emit blueprint, schema lock, and source-verification manifest
```

Language-specific additions:

- CABOL: preprocess/copybook inspection and verification division.
- PasCard: contract interface and ABI report.
- AdaBasic: step-by-step explanation and beginner diagnostics.
- CardaLog: query, derivation explanation, witness plan, and rule-strata report.
- Karda: shape report, key-alignment report, fusion plan, and audit-normal expansion.

## 8. Success metrics

### 8.1 Correctness

- zero known silent miscompilations at supported release;
- optimizer differential tests across O0–O3;
- generated-context semantic agreement with the reference model;
- no free variables or continuations after lowering;
- stable ABI schema locks and deterministic script hashes for identical inputs.

### 8.2 Language value

- domain reviewers can correctly explain contract behaviour from source;
- language-specific diagnostics identify mistakes earlier than generic UPLC evaluation;
- representative contracts are shorter or clearer without hiding important semantics;
- cost is competitive enough that the surface does not make deployment impractical.

### 8.3 Platform value

- most backend fixes are made once;
- shared Cardano primitives have one tested definition;
- frontends do not copy the compile pipeline;
- LSP, artifacts, and test harnesses are shared without reducing language-specific quality.

## 9. Kill or narrow criteria

A language should be paused, merged into another frontend, or kept as a research tool if:

- its code is mostly a keyword substitution over another frontend;
- its backend adapter remains bespoke after the common service exists;
- its contracts are consistently more expensive without a compensating assurance benefit;
- its diagnostics and tooling cannot reach a professional baseline;
- reviewers prefer the audit-normal form but not the source language;
- it requires unsafe or unpredictable semantics to express ordinary contracts;
- it consumes disproportionate maintenance effort relative to adoption.

## 10. Official references checked for ecosystem positioning

- Aiken official site and language materials: <https://aiken-lang.org/>
- Plinth and Plutus Core user guide: <https://plutus.cardano.intersectmbo.org/docs/>
- Official overview of UPLC-targeting language strategies: <https://plutus.cardano.intersectmbo.org/docs/delve-deeper/languages>
- Harmonic Labs Pebble repository, currently receiving the former `plu-ts` URL: <https://github.com/HarmonicLabs/pebble>
- Scalus official repository and platform overview: <https://github.com/scalus3/scalus>
