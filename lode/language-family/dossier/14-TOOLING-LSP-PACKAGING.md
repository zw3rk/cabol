# Tooling, LSP, Packaging, and Artifact UX

## 1. Product-tooling objective

The language family should feel like several coherent languages built on one trustworthy platform, not a set of experimental Dune executables requiring repository knowledge. Tooling must expose:

- the same compilation and artifact concepts across languages;
- language-specific vocabulary, diagnostics, formatting, and audit views;
- deterministic, scriptable command behaviour;
- editor services that use the same frontend and backend libraries as the CLI;
- explicit capability reporting when evaluators, proof tools, or private dependencies are unavailable;
- package resolution that is local, locked, reproducible, and free of hidden network access.

The shared UX is a protocol and artifact convention, not a forced identical syntax or diagnostic voice.

## 2. Executable strategy

### 2.1 Primary executables

```text
cabol
pascard
adabasic
cardalog
karda
```

Each is a first-class product name. A shared umbrella executable may be added:

```text
cabol-family
```

but it should orchestrate corpus, toolchain, and cross-language operations rather than hide language identity.

### 2.2 LSP executables

Initially:

```text
cabol-lsp
pascard-lsp
adabasic-lsp
cardalog-lsp
karda-lsp
```

Internally these can share `family.lsp_core`. A single multiplexing `family-lsp --language ...` may be offered later, but separate binaries simplify editor configuration, versioning, logs, and crash isolation.

### 2.3 Naming and file extensions

Provisional canonical extensions:

| Language | Extension | Notes |
|---|---|---|
| CABOL | `.cabol` | preserve existing behaviour |
| PasCard | `.pascard` | explicit, avoids ambiguity with ordinary Pascal |
| AdaBasic | `.adab` | short; `.adabasic` may be accepted as an alias only if tooling supports it cleanly |
| CardaLog | `.clog` | check ecosystem collisions before freeze; `.cardalog` is the unambiguous fallback |
| Karda | `.karda` | avoid `.k`, which would collide with K implementations and obscure language identity |

Extensions are open decisions until registry/editor collision checks are complete. Once public packages are published, extension changes are breaking tooling changes.

## 3. Common command model

Every language executable should provide the following command classes where meaningful:

```text
parse           parse and report syntax tree summary
check           parse, resolve, type/semantic check; no backend required
format          canonical formatting; check/write/stdin modes
ir              print typed AST/domain IR/CPS under explicit stage flag
compile         compile and emit requested artifacts
run             compile and execute with explicit Data/context arguments
test            run language-native test blocks or specified vectors
explain         render policy/audit/derivation/array-normal explanation
blueprint       emit or validate CIP-57 blueprint
manifest        emit source/compiler/artifact manifest
cost            evaluate and report budget when capability exists
lsp             optional alias to exec language server
version         human and machine-readable version/capability output
```

CABOL compatibility may retain existing command names and aliases. New frontends should converge on the common protocol from the start.

## 4. Common CLI contract

### 4.1 Global options

```text
--project PATH
--config PATH
--target cardano-uplc-v3
-O 0|1|2|3
--diagnostic-format human|json|github|sarif
--color auto|always|never
--path-style absolute|relative|workspace
--offline
--locked
--reproducible
--jobs N
--verbose / --quiet
```

`--offline` must be the default for ordinary compile/check unless a future package-fetch command is explicitly invoked. Compilation must never trigger network package resolution.

### 4.2 Compile options

```text
--output-dir DIR
--emit uplc,flat,map,blueprint,manifest,schemas,ir,cps,audit,cost
--pretty-uplc / --compact-uplc
--validate none|structural|semantic
--evaluator NAME
--source-map
--deny-warnings
--profile PROFILE
--bound NAME=VALUE
```

Unsupported combinations fail clearly. For example, semantic validation requested without an evaluator returns a capability error, not a successful compile with a warning hidden in logs.

### 4.3 Stdin/stdout discipline

- `check -` reads source from stdin and diagnostics go to stderr unless JSON output explicitly targets stdout.
- `format -` reads stdin and writes formatted source to stdout.
- `compile -` requires a virtual source name for source maps, e.g. `--stdin-name contract.pascard`.
- binary artifacts are not mixed with human logs.
- machine commands have stable exit codes.

### 4.4 Exit-code classes

Proposed:

| Code | Meaning |
|---|---|
| 0 | success |
| 1 | source diagnostics prevented operation |
| 2 | invalid CLI/config/project invocation |
| 3 | requested capability unavailable |
| 4 | compiled program rejected during requested run/test; command-specific and documented |
| 5 | compiler internal error |
| 6 | artifact/schema/version compatibility failure |

Exact numeric values can change before freeze, but classes must be stable and machine-readable.

## 5. Project manifest

Proposed `cardano-languages.toml` at workspace root:

```toml
[workspace]
resolver = "1"
source_roots = ["src"]
test_roots = ["test"]
artifact_dir = "dist"
offline = true

[toolchain]
family = "0.1"
cardano_target = "plutus-v3"
backend_api = "1"
abi_profile = "family-v1"
optimization = 1

[dependencies]
# Local or content-addressed/locked packages only in v1.
common_policies = { path = "lib/common-policies" }

[language.pascard]
entrypoints = ["src/vesting.pascard"]

[language.adabasic]
entrypoints = ["src/tutorial.adab"]

[language.cardalog]
entrypoints = ["src/authorization.cardalog"]

[language.karda]
entrypoints = ["src/payout.karda"]

[artifacts]
source_map = true
blueprint = true
manifest = true
schema_locks = true
```

Single-language projects may use a language-specific manifest later, but one workspace file makes family examples and shared ABI checks practical.

## 6. Lockfile and dependency model

### 6.1 Version-1 policy

Support:

- local path modules/packages;
- repository-vendored standard library;
- content-addressed package archives already present locally;
- a generated lockfile containing exact hashes and compiler compatibility.

Do not initially implement:

- implicit Git dependencies;
- mutable branch/tag dependencies;
- compile-time HTTP imports;
- arbitrary compiler plugins;
- untrusted macros executing host code.

### 6.2 Proposed lockfile

`cardano-languages.lock` records:

```text
package name/version/source/content hash
resolved module map
language compatibility range
schema locks exported/imported
standard-library version
backend and ABI API versions
```

The compiler in `--locked` mode fails if resolution would change the lock.

### 6.3 Module identity

Module identity is logical, not derived solely from ambient file path. The manifest maps roots and package names. Diagnostics show both logical module and normalized path.

### 6.4 Standard library discipline

Each language may have a surface-specific standard library, but ledger-facing primitives resolve to shared kernel operations. A standard-library function should declare:

- semantic kernel operation(s) used;
- complexity/bounds;
- partiality/error behaviour;
- supported script purposes;
- ABI impact, if any.

## 7. Artifact directory contract

For source `src/treasury.pascard`, proposed output:

```text
dist/
  treasury/
    treasury.uplc
    treasury.flat                 optional when supported
    treasury.uplc.map
    treasury.blueprint.json
    treasury.schemas.json
    treasury.schema-lock.json
    treasury.manifest.json
    treasury.cost.json            when evaluated
    treasury.audit.md             language-specific
    debug/
      treasury.typed-ir.json
      treasury.cps.txt
      treasury.preopt.uplc
```

Debug outputs are opt-in and may have weaker compatibility. Deploy artifacts and manifests have stable schemas.

### 7.1 Manifest content

```json
{
  "artifact_format": 1,
  "language": {"id": "pascard", "version": "..."},
  "compiler": {"version": "...", "commit": "..."},
  "backend_api": 1,
  "target": {"id": "cardano-uplc-v3", "uplc": "1.1.0"},
  "optimization": 1,
  "source": [{"logical_path": "...", "sha256": "..."}],
  "schema_lock": "sha256:...",
  "uplc": {"sha256": "...", "path": "..."},
  "source_map": {"sha256": "...", "path": "..."},
  "blueprint": {"sha256": "...", "path": "..."},
  "toolchain": {"nix": "...", "ocaml": "...", "pluc": "..."},
  "bounds": {},
  "capabilities": {"semantic_validation": true, "costed": true},
  "reproducible": true
}
```

Absolute host paths, usernames, timestamps, and random IDs are excluded or normalized in reproducible mode.

## 8. Language-specific `explain` products

A shared command name should produce distinct useful artifacts.

### 8.1 CABOL

- divisions/paragraph execution outline;
- business-rule requirements and source locations;
- linkage/context field use;
- compiled rejection map.

### 8.2 PasCard

- validator signature and public schemas;
- structured control-flow tree;
- each `require` with condition, code, and source;
- context fields and bounds used;
- purpose-specific obligations.

### 8.3 AdaBasic

- plain-language ordered policy steps;
- variables and types;
- `SELECT CASE` branches;
- evidence expected from the transaction;
- unreachable or redundant checks;
- bounded loops in beginner-readable form.

### 8.4 CardaLog

- relation and rule dependency graph;
- modes/determinism;
- strata;
- selected join plan;
- derivation tree for a concrete query;
- supplied witness verification steps;
- on-chain admissibility/cost bounds.

### 8.5 Karda

- table schemas and axes;
- inferred shapes and bounds;
- sparse-key alignment operations;
- audit-normal scalar/fold expansion;
- fusion decisions;
- group/join multiplicity;
- worst-case complexity.

These are audit aids, not proof claims. The artifact should say whether it is source-derived, optimizer-derived, or execution-specific.

## 9. Diagnostics architecture

### 9.1 Shared structure

```ocaml
type diagnostic = {
  code : string;
  severity : Error | Warning | Info | Hint;
  message : string;
  primary : label;
  secondary : label list;
  notes : string list;
  help : string option;
  related : related_information list;
  origin : Parser | Resolver | Typing | Domain | Lowering | Backend | Artifact;
}
```

Codes are namespaced:

```text
CAB...
PASC...
ABAS...
CLOG...
KARD...
KERN...
BACK...
ABI...
TOOL...
```

### 9.2 Diagnostic principles

- user source errors must not be reported as internal CPS/UPLC failures;
- compiler defects include a reproducible incident ID and sanitized debug bundle option;
- warnings are never silently promoted differently between CLI and LSP;
- help text suggests only semantics-preserving or clearly described corrections;
- cross-file diagnostics carry related locations;
- bound/cost errors state the inferred and required bound;
- malformed runtime input uses stable public rejection classes, distinct from compile diagnostics.

### 9.3 Language voice

Shared codes need not imply identical prose. AdaBasic may explain more pedagogically, PasCard more specification-oriented, CardaLog in relational terms, and Karda in axis/key terms.

## 10. LSP foundation

### 10.1 Shared services

`family.lsp_core` should provide:

- JSON-RPC transport and lifecycle;
- document store and versioning;
- incremental/cancelable job scheduling;
- normalized diagnostics publication;
- symbol index plumbing;
- semantic-token legend registration;
- workspace/project/lockfile watching;
- backend preview request management;
- capability reporting and logs;
- source-map navigation protocol.

### 10.2 Language-owned services

Each frontend owns:

- parser/incremental reparse strategy;
- syntax/semantic tokens;
- hover content and inferred types/modes/shapes;
- completion and signature help;
- definition/reference/rename semantics;
- code actions;
- formatter;
- language-specific custom requests;
- audit/explanation view.

### 10.3 Minimum preview capabilities

For each advancing frontend:

- syntax and semantic diagnostics;
- hover for declarations and Cardano nominal types;
- go to definition;
- find references;
- document/workspace symbols;
- semantic tokens;
- formatting;
- safe rename within understood module graph;
- compile-to-UPLC command;
- source↔UPLC map navigation;
- show schema lock/blueprint;
- show language-specific explanation.

Completion can be conservative. Incorrect completion that inserts unsafe or invalid code is worse than sparse completion.

## 11. Incremental compilation and cancellation

### 11.1 Phase boundaries

Cache by content hash:

```text
source text
→ tokens/parse tree
→ resolved module
→ typed/domain IR
→ CPS
→ backend artifacts
```

A change should invalidate only dependent stages/modules. However, correctness is more important than premature incremental sophistication.

### 11.2 Cancellation

Long CardaLog planning, Karda analysis, property/cost runs, and backend semantic validation must be cancelable. A canceled job must not publish stale diagnostics or mutate shared compiler counters.

### 11.3 Consistency

LSP `check` and CLI `check` use the same frontend library and configuration resolution. LSP preview uses `cabol.backend`, not a reduced unchecked code path. Differences caused by unsaved buffers are identified in the manifest/preview UI.

## 12. Editor extension strategy

### 12.1 Generalize existing VS Code work

The existing CABOL extension and UPLC side view are valuable substrate. Refactor common pieces into:

```text
editors/vscode-family-core
editors/vscode-cabol
editors/vscode-pascard
editors/vscode-adabasic
editors/vscode-cardalog
editors/vscode-karda
```

A single extension pack can install all language extensions.

### 12.2 Views

Common views:

- source ↔ UPLC side-by-side;
- blueprint/schema browser;
- artifact manifest;
- cost report;
- compiler capability/status.

Language-specific:

- CardaLog relation/rule graph and derivation tree;
- Karda shape/key pipeline and audit-normal view;
- AdaBasic policy explanation;
- PasCard requirement/control-flow view;
- CABOL division/paragraph and existing functionality.

### 12.3 Trust and security

Opening a workspace must not automatically execute project scripts or fetch dependencies. Editor commands that invoke evaluators or proof tools display the exact local command/configuration and respect workspace trust.

## 13. Formatter policy

### 13.1 Canonicality

Each language has one canonical formatter. Formatter output is part of review UX and source-verification reproducibility, but formatting-version changes are not ABI changes.

### 13.2 Stability

- idempotent;
- deterministic;
- comments retained predictably;
- no semantic rewrites except explicitly named `fix` commands;
- line-width and indentation configurable only where it does not fragment canonical source excessively;
- Karda canonical source remains ASCII even when glyph rendering is enabled in the editor.

### 13.3 Audit mode

`format --audit` may choose expanded layout:

- one requirement/rule per line;
- explicit parentheses and type annotations;
- no compressed Karda tacit forms;
- generated comments showing schema/bound metadata.

Audit formatting never becomes the source of record unless the user writes it explicitly.

## 14. REPL, evaluator, and playground

### 14.1 Local REPL

A REPL is useful for:

- kernel types/`Value`/interval exploration;
- pure PasCard/AdaBasic helpers;
- CardaLog relation queries;
- Karda arrays/tables.

It must make on-chain admissibility visible. An off-chain expression that uses an unbounded dataset or unsupported primitive should be labelled accordingly.

### 14.2 Context simulation

Provide a typed scenario format rather than asking users to hand-write raw Plutus `Data`:

```yaml
purpose: spending
validity:
  lower: {closed: 1700000000}
  upper: unbounded
signatories: [...]
inputs: [...]
outputs: [...]
datum: {...}
redeemer: Claim
```

The simulator resolves it through schema locks, encodes Data, runs the validator, and retains both typed and raw representations.

### 14.3 Browser playground

Not first-release critical. If built:

- compiler runs locally/WASM or in an explicitly identified service;
- exact compiler version and privacy model shown;
- no production signing keys/transactions requested;
- downloadable self-contained artifact bundle;
- examples pinned to the corpus;
- claims limited when evaluator/cost model unavailable.

## 15. Language-native testing UX

Possible source-level test declarations differ by language, but compile to a common test manifest:

```text
case name
entrypoint
parameters/datum/redeemer
context fixture
expected accept/reject/malformed + code
optional cost ceiling
source span
```

Commands:

```text
LANG test
LANG test --filter vesting
LANG test --update-nonsemantic-snapshots
LANG test --emit-repro DIR
```

Never offer an unqualified `--update` that overwrites semantic expected results after a compiler mismatch.

## 16. Packaging compiler distributions

### 16.1 Distribution shapes

- Nix flake packages per executable plus family bundle;
- source release with locked OCaml/Dune dependencies;
- signed binary archives where supported;
- editor extensions pinned to compatible LSP/compiler ranges;
- container only as an optional CI distribution, not the sole supported local workflow.

### 16.2 Version output

`LANG version --json` returns:

```text
language version
compiler family version
backend API/version
commit and dirty status
targets and purposes
optimization levels
schema/ABI profiles
external evaluator/proof capabilities
OCaml/toolchain versions
```

### 16.3 SBOM and licenses

Every distribution includes:

- SPDX license identifiers;
- resolved project license decision;
- dependency license report;
- SBOM;
- source offer/links as required;
- generated artifact provenance.

## 17. Version compatibility

### 17.1 Independent versions

Track separately:

- language specification version;
- compiler implementation version;
- backend API version;
- Cardano target/ledger schema version;
- ABI profile/schema lock version;
- standard library version;
- artifact schema version;
- editor/LSP protocol extension version.

A single “0.3.2” cannot communicate all compatibility dimensions.

### 17.2 Project constraints

The manifest can express:

```toml
[requires]
pascard = ">=0.2,<0.3"
backend_api = "1"
abi_profile = "family-v1"
artifact_format = "1"
```

Compiler diagnostics should explain which dimension conflicts.

## 18. Migration and fix tooling

Provide explicit commands:

```text
LANG migrate --from SPEC --to SPEC
LANG schema diff OLD NEW
LANG fix --code PASC1234
LANG manifest verify
```

Migration tools:

- never silently change public schema locks;
- produce a patch/diff and migration report;
- retain deprecated syntax long enough only where maintenance is justified;
- distinguish source migration from on-chain script/UTxO migration.

## 19. Telemetry and privacy

Default: no telemetry. Compiler and editor must not send source, hashes, paths, diagnostics, or usage data without explicit opt-in. Crash bundles are generated locally for user inspection and sanitization.

Any future opt-in telemetry design requires an ADR, data dictionary, retention policy, endpoint disclosure, and offline operation guarantee.

## 20. Documentation site

Proposed sections:

```text
Family overview and choosing a language
Shared Cardano semantic model
Per-language tour/reference/cookbook
Canonical contract corpus
Compiler/tooling commands
ABI/schema/versioning
Cost and bounds
Security and audit guidance
Architecture and contributor docs
Release notes and known issues
```

Every example page states:

- language/compiler version;
- target and purpose;
- schema lock;
- static bounds;
- whether executed/costed/proved;
- link to corpus vectors.

## 21. Tooling acceptance criteria

A frontend’s tooling reaches developer-preview quality when:

1. installation provides a documented executable and LSP;
2. `check`, `format`, `compile`, `run/test`, and `version` are stable;
3. compile emits a self-describing artifact directory;
4. no hidden network access occurs;
5. missing evaluator/proof capabilities are reported explicitly;
6. editor diagnostics match CLI semantics;
7. source↔UPLC navigation works for representative optimized constructs;
8. schema/blueprint/manifest versions are visible;
9. deterministic mode passes clean-build checks;
10. language-specific `explain` demonstrates the promised mental model.
