# Cardano Language Family — Engineering Dossier

**Status:** Draft for senior engineering review and parallel implementation planning  
**Primary target:** Cardano Plutus V3 / UPLC 1.1.0  
**Implementation host:** OCaml 5 + Dune, extending the existing CABOL repository  
**Languages covered:** CABOL, PasCard, AdaBasic, CardaLog, Karda  
**Prepared from:** the prior design discussions plus the attached CABOL compiler handoff snapshot

## Purpose

This package turns the family-level language ideas into an implementable engineering programme. It is written for two audiences:

1. a senior compiler or smart-contract engineer asked to challenge the design before work begins; and
2. several implementation teams expected to work in parallel on separate frontends without destabilising CABOL’s existing Cardano backend.

It deliberately separates three kinds of statement:

- **Established** — a decision already made in the prior discussions or a fact reported by the CABOL repository handoff;
- **Proposed** — a concrete design added here so that implementers have something precise enough to review and prototype;
- **Open** — a decision that should remain unresolved until a prototype, benchmark, or architectural review supplies evidence.

The examples are **language-design examples**, not production contracts. Their purpose is to pin semantics, diagnostics, ABI behaviour, and compilation paths. They must not be deployed without review, testing, and an independent audit.

## The family in one sentence

> **CABOL narrates; AdaBasic teaches; PasCard structures; CardaLog infers; Karda balances.**

A longer formulation is:

- **CABOL** expresses institutional obligations and record-oriented business procedures.
- **AdaBasic** expresses bounded authorization policy in an approachable, BASIC-shaped form.
- **PasCard** expresses audit-first, strongly typed, structured validator logic.
- **CardaLog** expresses authorization and state rules as finite relations and proof-producing derivations.
- **Karda** expresses transaction reconciliation, aggregation, allocation, and conservation as keyed array and table equations.

These are not intended to be five cosmetic syntaxes over one surface AST. They are five different user-facing computational models sharing a Cardano semantic kernel, ABI, backend, artifacts, costing conventions, and verification infrastructure where that sharing is real.

## Recommended reading order

### Senior reviewer fast path

1. [01 — Context, decisions, and provenance](01-CONTEXT-DECISIONS-AND-PROVENANCE.md)
2. [02 — Language-family overview](02-LANGUAGE-FAMILY-OVERVIEW.md)
3. [03 — CABOL baseline and integration constraints](03-CABOL-BASELINE-AND-INTEGRATION.md)
4. [04 — Shared compiler architecture](04-SHARED-COMPILER-ARCHITECTURE.md)
5. [12 — Parallel implementation plan](12-PARALLEL-IMPLEMENTATION-PLAN.md)
6. [16 — Senior engineering review guide](16-SENIOR-ENGINEERING-REVIEW-GUIDE.md)
7. [17 — ADR register and open questions](17-ADR-REGISTER-AND-OPEN-QUESTIONS.md)

### Frontend implementer path

Read documents 03–05, then the relevant language plan, followed by documents 11–15.

### Backend implementer path

Read documents 03–05, 12–15, and the attached handoff in `references/`.

## Document map

| File | Purpose |
|---|---|
| `01-CONTEXT-DECISIONS-AND-PROVENANCE.md` | Preserves the prior cross-conversation decisions, slogans, constraints, and unresolved questions. |
| `02-LANGUAGE-FAMILY-OVERVIEW.md` | Motivation, portfolio strategy, user personas, ecosystem positioning, success and kill criteria. |
| `03-CABOL-BASELINE-AND-INTEGRATION.md` | Repository facts, branch topology, reusable layers, debt, and integration gates derived from the handoff. |
| `04-SHARED-COMPILER-ARCHITECTURE.md` | Proposed packages, stable interfaces, IR boundaries, backend extraction, artifacts, and parallel-development contract. |
| `05-SHARED-CARDANO-SEMANTICS-ABI.md` | Canonical ledger types, script purposes, time semantics, Value semantics, data encodings, schema locks, and errors. |
| `06-CABOL-LANGUAGE-ROLE.md` | CABOL’s role in the family and the compatibility/refactoring plan for the existing language. |
| `07-PASCARD-LANGUAGE-PLAN.md` | Complete PasCard motivation, syntax, types, semantics, examples, compiler plan, tests, and milestones. |
| `08-ADABASIC-LANGUAGE-PLAN.md` | Complete AdaBasic motivation, safe BASIC subset, syntax, examples, compiler plan, tests, and milestones. |
| `09-CARDALOG-LANGUAGE-PLAN.md` | Complete CardaLog relational model, modes, determinism, witnesses, examples, compiler plan, and restrictions. |
| `10-KARDA-LANGUAGE-PLAN.md` | Complete Karda keyed-array/table model, syntax, shapes, Value algebra, examples, compiler plan, and restrictions. |
| `11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md` | Canonical contract corpus and expected semantics across all five languages. |
| `12-PARALLEL-IMPLEMENTATION-PLAN.md` | Workstreams, dependency graph, merge discipline, deliverables, acceptance gates, and effort classes. |
| `13-TESTING-VERIFICATION-COSTING.md` | Test pyramid, differential execution, property tests, Blaster boundary, source maps, and cost regression. |
| `14-TOOLING-LSP-PACKAGING.md` | CLI, formatter, LSP, packages, lockfiles, documentation, playground, and artifact UX. |
| `15-SECURITY-AUDITABILITY-VERSIONING.md` | Threat model, miscompilation controls, ABI/version policy, reproducibility, release gates, and incident handling. |
| `16-SENIOR-ENGINEERING-REVIEW-GUIDE.md` | Structured review questions and requested review outputs. |
| `17-ADR-REGISTER-AND-OPEN-QUESTIONS.md` | Initial decisions, alternatives, open research questions, prototype requirements, and decision owners. |
| `18-GLOSSARY.md` | Shared terminology used throughout the package. |
| `references/CABOL-COMPILER-INFRASTRUCTURE-HANDOFF.md` | The attached engineer handoff preserved as the repository snapshot underlying this plan. |

## Scope and non-scope

### In scope

- Cardano Plutus V3 validators for spending, minting, certifying, rewarding, voting, and proposing.
- Independent parsers, type checkers, semantic analyses, formatters, and language-specific typed IRs.
- A common Cardano semantic package and a stable CPS-to-UPLC compilation service.
- Source maps, CIP-57 blueprints, CIP-171-compatible source-verification artifacts, deterministic builds, and cost reports.
- Common examples and semantic differential testing.
- A future path to generic verification obligations, without pretending today’s CABOL-specific Blaster path is already reusable.

### Explicitly not in the first implementation scope

- Reusing CABOL’s source AST as the AST for other languages.
- Translating PasCard, AdaBasic, CardaLog, or Karda into CABOL source.
- Treating CABOL’s Midnight backend as automatically available to new frontends.
- Promising source-level formal correctness before a shared verification IR exists.
- A general-purpose BASIC, Pascal, Prolog, APL, K, q, Haskell, Scala, or TypeScript replacement.
- Unbounded recursion, unbounded search, dynamic code loading, hidden network package resolution, or nondeterministic compilation.
- A full off-chain application framework in the first release. CardaLog planning and Karda analysis may have off-chain modes, but the initial product remains validator-centred.

## Architectural headline

The attached handoff identifies `cabol.cps` and `cabol.uplc` as the practical reusable substrate, while CABOL’s preprocessor, parser, hierarchy, AST, validator, transform, Midnight backend, and Blaster generator remain surface- or CABOL-specific. The first shared deliverable is therefore not a new language. It is a stable, tested library entry point:

```ocaml
val compile_from_cps :
  Backend_config.t ->
  Backend_input.t ->
  (Backend_artifacts.t, Diagnostic.t list) result
```

All frontend teams can begin against a temporary adapter, but no language should be declared product-ready until it uses the extracted service rather than copied CLI glue.

## Definition of programme success

The programme succeeds only if all of the following become true:

1. CABOL remains behaviourally compatible and its existing corpus stays green.
2. At least one new frontend produces useful, auditable contracts without duplicating the backend.
3. Cross-language contracts agree semantically under generated ScriptContexts.
4. ABI encodings and source artifacts are explicit, locked, and reproducible.
5. Each language is materially better for its stated audience than simply telling that audience to use Aiken, Plinth, Pebble, or Scalus.
6. The maintenance cost of multiple languages is kept below the value created by their distinct mental models.

The programme should stop or narrow if these conditions are not met. A language prototype that is merely novel, concise, or aesthetically pleasing is not enough.
