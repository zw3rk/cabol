# CABOL Baseline and Integration Constraints

## 1. Purpose

This document converts the attached engineer handoff into explicit constraints for a multi-frontend implementation. It is not a substitute for reading the live repository. Every implementer touching the backend should inspect the exact branch and source files named here before changing code.

## 2. Snapshot facts from the handoff

### 2.1 Surveyed checkout

```text
repository: /Users/angerman/Projects/zw3rk/cabol
branch:     audit/2026-06-17-findings
commit:     685a2959
host:       OCaml 5, Dune, Menhir, Nix flake
```

The report warns that `master` is not the integration tip. At the snapshot, `audit/2026-06-17-findings` was 1,533 commits ahead of master, while the active Midnight field-vector branch was a separate divergent line.

### 2.2 Existing product shape

CABOL is a COBOL-inspired DSL with:

- divisions, PIC-like data declarations, COBOL procedural constructs, and copybooks;
- a mature Cardano path compiling to textual UPLC;
- optional Source Map V3, CIP-57, CIP-171, pluc integration, and Blaster scaffolding;
- an experimental Midnight path that lowers from CABOL AST directly to Midnight IR/ZKIR rather than passing through CPS.

Cardano script purposes already wired by CABOL are:

```text
SPENDING
MINTING
CERTIFYING
REWARDING
VOTING
PROPOSING
```

Generated Cardano validators are single-argument Plutus V3 programs over a `ScriptContext` encoded as Data.

### 2.3 Cardano pipeline

```text
CABOL source
  → COPY/REPLACE preprocessor
  → lexer + Menhir parser
  → hierarchy builder
  → type expansion
  → semantic validator
  → warning-only type checker
  → condition desugaring
  → CABOL-specific CPS transform + V3 context preamble
  → CPS optimization O0–O3
  → CPS well-formedness validation
  → CABOL-shaped field analysis
  → UPLC generation, version 1.1.0
  → structural validation
  → UPLC optimization O0–O3
  → structural validation again
  → optional semantic validation with pluc
  → textual UPLC and optional maps/proof artifacts
```

### 2.4 Current CPS surface

The handoff identifies the CPS IR as the practical handoff for a second frontend:

```ocaml
type program = {
  name : string;
  params : var list;
  body : term;
  var_encodings : (var * value_encoding) list;
}

type term =
  | TValue | TVar | TLet | TLetCont | TApp | TContApp
  | TPrimApp of primop * term list * cont
  | TIf | TSelect | THalt | TError
```

Important consequences:

- `TCase` and `TRecord` are no longer present.
- `TSelect` depends on CABOL-oriented field analysis and should be avoided by new frontends initially.
- the primitive catalogue is already broad and Plutus-oriented;
- `THalt` and `TError` naturally represent accept/reject control.

### 2.5 Existing reusable and non-reusable layers

| Layer | Reuse status | Multi-frontend consequence |
|---|---|---|
| CABOL preprocessor, parser, hierarchy | No | Each language owns its own syntax pipeline. |
| CABOL AST and validator | No | Do not make another language pretend to be CABOL. |
| CABOL-to-CPS transform | No | It contains CABOL semantics and the V3 preamble. |
| CPS AST, optimizer, validator | Yes | Primary existing shared hinge. |
| UPLC AST, codegen, optimizer, validators, printer | Yes, with caveats | Extract curated APIs and eliminate CLI duplication. |
| Source maps | Mostly | Requires language-neutral locations and name→span input. |
| Plutus V3 index tables | Yes | Move into a shared Cardano package. |
| Blaster | No, today | Walks CABOL AST plus UPLC; generic integration is a separate project. |
| Midnight | No, today | CABOL-AST-native target path, not a CPS backend. |

## 3. Integration blockers that must be treated as real work

### 3.1 No stable backend library entry point

There is no authoritative:

```ocaml
compile_cps_to_uplc : Cps_ast.program -> artifact
```

Equivalent orchestration is duplicated across:

- `src/cabol.ml`;
- `src/batch_compile.ml`;
- `src/lsp/compile_helper.ml`.

A copied 30–50-line adapter may be acceptable for an initial spike, but not as the product architecture.

### 3.2 Public surfaces are accidental

The handoff reports missing curated `.mli` files for code generation, optimizers, and structural validation. New frontends must not bind to every internal function exposed by an implementation file.

### 3.3 `cabol.common` mixes language-neutral and CABOL-specific concepts

Locations, optimization levels, and Plutus V3 layout tables are useful to all languages, but the full CABOL AST also lives in `cabol.common`. A second frontend should not depend on the entire CABOL surface merely to obtain `loc` or `Optimization_level.t`.

### 3.4 Field analysis is CABOL-shaped

`Field_analysis.collect_field_info` takes a CABOL `Ast.program`. New frontends should compile without `TSelect` until field information is language-neutral or eliminated from the shared path.

### 3.5 The V3 entry preamble is buried in CABOL lowering

ScriptContext destructuring, purpose-specific synthetic values, and linkage conventions are implemented inside the CABOL transform. They must be extracted or reimplemented once in a language-neutral helper.

### 3.6 Global counters threaten compositional determinism

The current compile command resets global counters for CPS names, spans, and UPLC names. A library used by batch, LSP, tests, and multiple frontends should receive an explicit deterministic name supply rather than rely on process-global reset order.

### 3.7 Evaluation and costing rely on external pluc

There is no in-tree CEK evaluator in the reported snapshot. The family should wrap pluc cleanly and make absence of the private dependency an explicit capability, not an obscure build failure.

### 3.8 Verification and Midnight are separate active product lines

The handoff explicitly warns against mixing Blaster residual work and Midnight proof-adapter work in one dirty worktree. Multi-frontend Cardano work should be based on the active Cardano line, with carefully selected merges rather than casual branch combination.

## 4. Required baseline procedure before code changes

The integration lead should create a signed or otherwise immutable baseline record containing:

1. exact commit and tree hash;
2. `git status`, worktree list, and branch divergence;
3. compiler and Nix lock versions;
4. result of `make build` and `make test`;
5. result of `make compile-examples` at the default optimization level;
6. optimizer differential and O3 correctness tests;
7. pluc parse/eval/cost integration where credentials permit;
8. source-map fixture hashes;
9. current Blaster status, explicitly marked informational for this programme;
10. license metadata discrepancy status.

Do not begin backend extraction from stale `master` merely because it has the conventional branch name.

## 5. Compatibility contract for CABOL

Backend refactoring is acceptable only if it satisfies a CABOL compatibility gate.

### 5.1 Required compatibility

- existing CABOL syntax remains accepted;
- CLI flags retain meaning;
- compile/run/batch/LSP use one shared backend service;
- existing golden contracts remain semantically equivalent;
- source-map mappings remain correct;
- structural validation still runs before and after optimization;
- free variables and free continuations remain compiler bugs;
- optimization levels retain documented behaviour;
- target dispatch continues to keep Midnight separate.

### 5.2 Byte identity policy

For the extraction-only phase, byte-identical UPLC is the preferred gate for existing golden fixtures. If byte identity changes because orchestration order, naming, or printing changes, the change requires:

- a documented reason;
- semantic differential execution;
- script-size and budget comparison;
- explicit script-hash migration impact;
- approval as a behavioural change rather than being hidden inside a refactor.

### 5.3 Type-checker policy

CABOL’s type checker is warning-only in the reported snapshot. The multi-frontend programme must not silently convert warnings into hard errors for existing CABOL source. Hardening can be proposed as a separately versioned CABOL language change.

## 6. Recommended extraction sequence

1. **Freeze and test the baseline.**
2. **Extract language-neutral locations, optimization levels, and diagnostics.**
3. **Add curated `.mli` files around CPS and UPLC services without moving code.**
4. **Introduce `Backend_config`, `Backend_input`, and `Backend_artifacts`.**
5. **Move duplicated orchestration into `compile_from_cps`.**
6. **Route CABOL compile, batch, run, and LSP through the new service.**
7. **Add direct hand-built CPS fixtures.**
8. **Extract V3 context construction/destructuring helpers.**
9. **Replace global counters with explicit deterministic supplies, or isolate/reset them inside the service under a lock as an interim step.**
10. **Add frontend-support builders and only then merge new frontend compilation paths.**

## 7. Branch and worktree recommendation

### 7.1 Canonical Cardano base

Create a named integration branch from the verified Cardano/Blaster active tip, not from master. Suggested naming:

```text
integration/cardano-language-family
```

Record the originating commit in `lode/FAMILY_BASELINE.md`.

### 7.2 Separate worktrees

```text
cabol-family-backend       feature/family-backend-extraction
cabol-family-cardano       feature/family-cardano-kernel
cabol-family-pascard       feature/pascard-frontend
cabol-family-adabasic      feature/adabasic-frontend
cabol-family-cardalog      feature/cardalog-frontend
cabol-family-karda         feature/karda-frontend
cabol-family-tooling       feature/family-tooling
cabol-family-corpus        feature/family-contract-corpus
```

Keep existing Midnight and Blaster research worktrees separate. Integrate by reviewed commits through a merge queue; do not share `_build` directories between worktrees.

## 8. License and distribution gate

The handoff reports an inconsistency between MIT metadata in `dune-project` and an organisational Apache-2.0 default. Before new packages are distributed:

- determine the intended project licence;
- confirm ownership and contribution terms for existing code;
- update all package manifests, headers, generated artifacts, and documentation consistently;
- confirm compatibility with pluc, Lean/Blaster, editor assets, and copied dependencies.

This is a release blocker, not a documentation cleanup.

## 9. Source-of-truth files for backend engineers

The handoff recommends reading at least:

```text
USAGE.md
src/cabol.ml                     compile_command
src/cps/cps_ast.mli
src/uplc/uplc_ast.mli
src/uplc/codegen_textual.ml
src/common/plutus_v3.ml
src/common/optimization_level.ml
lode/STATE.md
lode/ARCHITECTURE.md             with known drift caveat
lode/GAPS.md
lode/DEBT.md
lode/ROADMAP.md
```

Every assumption in documents 04 and 05 should be checked against those live files before an API is frozen.
