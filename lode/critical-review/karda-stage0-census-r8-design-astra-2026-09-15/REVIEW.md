# Karda Stage 0 census R8 — Astra architecture review

Use OCaml’s parser with a scoped provenance analyzer and a separate evidence checker. Freeze the 206-file denominator directly from Git before generating any program or consumer records. R8 must accept neither the dirty ledger nor R7’s classifications as inputs.

## Verified basis

- Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- The following Git selection produces exactly 206 physical files, independently of the ledger:
  - Every tracked file under `src/karda/`, `test/karda/`, and `examples/karda/`.
  - Every tracked file under `examples/family/contracts/*/karda/`.
  - `docs/family-site/karda.html`.
  - `test/family/locked_fc01/family_vesting_claim.karda`.
- Counts are 85 source files, 95 test files, 11 native example files, 13 family files, and two additional consumers.
- SHA-256 of the sorted path array serialized with Python `json.dumps(paths, separators=(",", ":"))`, without a trailing newline: `e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`.
- All 122 `.ml` and 36 `.mli` files match that pin and passed `ocamlc -stop-after parsing -dparsetree`, with a ten-second subprocess timeout per file.
- OCaml 5.3.0, `compiler-libs.common`, Yojson, Parsexp, and Ppxlib are installed. A handwritten OCaml parser is unnecessary.
- Existing `_build` has only 54 source and 14 test `.cmt` files. It is incomplete and must not become the census authority.
- Actual compiler-parser extraction shows the installed client’s `narrowing_bad` is **103 bytes** and `script_argument_bad` is **99 bytes**, without final newlines. R7’s 470/535-byte values include unrelated diagnostics.

## Ready work order: `WO-KARDA-STAGE0-CENSUS-R8`

### 1. Ownership and bounded deliverable

Use the persistent Luna Karda lane:

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-locked-surface-20260914`.
- Branch: `family/karda-locked-surface-20260914`.
- Observed worktree HEAD: `15f01615b962c0fb53c20926a8921881294911db`, clean.
- Census source pin remains the separate commit above.

Preserve the existing Stage 0 rule that language sources and the migration ledger are read-only. Give the worker an explicit candidate-tool output ACL under one fresh `/tmp/cabol-karda-stage0-r8.XXXXXX/` directory. Preserve R7 unchanged.

Proposed exact tool files in that directory:

```text
Makefile
ast_inventory.ml
scope_resolution.ml
value_flow.ml
source_recipes.ml
outcome_flow.ml
census_main.ml
freeze_scope.py
validate_census.py
test_census.py
```

The Makefile supplies documented `build`, `freeze-scope`, `generate`, `test`, and `verify` targets. Generated outputs live under `out/`; build products under `build/`.

This is census tooling, with no frontend implementation, route changes, test rewrites, or registry integration. After independent acceptance, the controller adopts the tool and its tests into controller-owned paths.

### 2. Freeze the input authority

`freeze_scope.py` reads the pinned Git tree. It must not import, deserialize, or require either migration ledger.

Produce an immutable `scope.json` containing:

- Schema and source commit.
- Exact selection rule and sorted path set.
- Each path’s Git mode, blob OID, byte count, and SHA-256.
- A physical row ID of `karda:<repository-relative-path>`.
- The path-array digest above.

Require exactly 206 unique physical rows. Virtual OCaml clients are child hosts, never additional physical rows.

Record transitive supporting files separately: Dune library definitions, shared module interfaces and implementations, copied test modules, family fixtures, and other proven dependencies. They do not silently alter the 206-row denominator. Discovering an additional source consumer outside that denominator produces a scope-gap record for controller reconciliation.

Hashes establish identity. They do not establish source semantics or occurrence completeness.

### 3. Build the application inventory with the OCaml AST

Use `Parse.implementation`, `Parse.interface`, and `Ast_iterator` from the installed compiler. Pin the OCaml version in the tool manifest.

First enumerate every actual application node in each physical or proven virtual OCaml host. Retain:

- Host and enclosing binding identities.
- Half-open byte offsets.
- AST node kind and structural path.
- Callee expression.
- Ordered arguments, with `Nolabel`, `Labelled`, and `Optional` preserved.
- The exact pinned expression slice.

Patterns, comments, string contents, and interface value references are not application nodes. In particular, `let (_ : …) = Surface.compile_auto` is an API-reference occurrence, not a source invocation.

Classify application nodes using resolved callees and argument/result flow. Diagnostic strings and assertion labels may be assertion evidence; they never become Karda programs merely because they contain `plutus`, `require`, or another marker.

Maintain a complete partition of applications into source consumers, typed-product consumers/producers, builders, assertion operations, ordinary host operations, or explicit analysis gaps. An independent AST traversal checks that this partition has no omissions or invented nodes.

Documentation snippets and display copies need separate records based on their actual documentation structure. They must not enter the executable application inventory.

### 4. Resolve names within their actual library and lexical scopes

Build module ownership from the pinned Dune stanzas, including:

- Library name, public name, wrapped status, explicit module membership, and private modules.
- Executable/test module membership and library dependencies.
- Copied/generated modules and their source dependencies.

Use identities such as:

```text
cabol.karda / Surface / compile_auto
cabol.cardalog / Surface / compile_auto
```

Resolve module aliases, `open`, local opens, `let module`, includes, nested modules, re-exports, and local value shadowing in source order. `open` follows OCaml’s shadowing rules; it does not merge all same-named modules globally.

Back resolved public functions and product types with their pinned `.mli` declarations. Relevant verified signatures include:

- `Surface.compile_auto`: optional configuration arguments followed by a source string.
- `Narrowing.split`: source string to a result containing an optional split.
- `Narrowing.compile`: labeled path plus `Narrowing.split`.
- `Script_argument.compile`: labeled path plus `Script_argument.split`.
- `Family_policy.recognise`: `Syntax.program -> legs option`.

Local wrappers use lexical binding identities and their actual parameter lists. Never resolve from a global filename-stem map.

This is signature-backed scoped analysis, not a claim to implement the complete OCaml typechecker. Verified, source-bound Typedtree data can provide an additional cross-check. Missing or stale CMTs cannot justify skipping a host or fabricating resolution.

### 5. Track source expressions and typed products separately

Use a small abstract-value domain:

```text
Exact_bytes
Scalar_constant
Tuple / Record / Constructor
Closure(binding, captured_environment, supplied_arguments)
Source_recipe
Typed_product(type_identity, producer, projection)
External_parameter
Analysis_gap
```

Required flow support:

- Lexical `let`, local shadowing, aliases, and pattern-bound values.
- Wrappers and returned closures.
- Partial applications.
- Labeled argument reordering.
- Optional arguments, defaults, and forwarding.
- `|>` and `@@`, after resolving the operator.
- Finite list iteration/map and tuple destructuring used by test tables.
- Result/option projections and record-field flow.
- Proven file-write/read and subprocess argument chains.

Source recipes must replay actual OCaml byte semantics. Initially support literal decoding, raw strings, `^`, `String.concat`, `String.make`, required substring/replacement operations, and the actual `Printf.sprintf` conversions encountered in source-producing expressions. Unsupported conversions produce a precise analysis gap.

Follow source-builder functions through their bodies. `named_locked_source digest` retains a symbolic definition and produces concrete instances when called with known digest bytes. Do not concatenate every literal in a function body.

Register source-input roles against exact resolved functions and signatures. A string-valued `~path` or label is not the source argument. Derive wrapper roles by flow rather than adding wrapper names to a regex list.

Typed products require explicit provenance. For example:

```text
source bytes
  → Narrowing.split application result
  → Ok / Some payload projection
  → Narrowing.split product
  → Narrowing.compile application
```

Preserve the container result type and the projected payload type. Validate each projection. Check producer existence, exact types, product equality, and cycles.

### 6. Handle installed clients and assertions through flow

Discover the installed OCaml client because its bytes flow into a `.ml` write and an OCaml compiler invocation. Parse that proven payload as a virtual OCaml host.

Its identity binds the parent expression, source recipe, and payload hash. Its locations are virtual byte offsets with a mapping back to the parent expression. Do not rely on the spelling `external_client_source`. The 7,085-byte OCaml payload is host code, not a Karda program.

Build control-flow and result-flow edges for `match`, `try`, `if`, sequencing, guards, exceptions, and assertion wrappers. Distinguish:

- Expected parse/check/lowering refusal.
- Required artifact production.
- Expected runtime acceptance or rejection of an artifact.
- Diagnostic/API compatibility assertions.
- Test branches that necessarily fail.

Associate an assertion with the precise result or artifact it observes. Propagate wrapper assertions into each call context.

Two mandatory examples:

- GEN5’s `compile_mint_and_eval` callers inherit its compiler and vector assertions with the correct actual source and label.
- GEN5 mixed spending/mint’s artifact branch performs a rejection assertion and then unconditionally calls `assert_failure`. That branch cannot establish supported runtime compilation.

Disposition and purpose belong to a source **instance and route**, with evidence. Identical bytes can have different expectations through different APIs. Do not impose one global outcome on a content-deduplicated program.

Record static expectations as source-review evidence. Do not label vectors “consumed,” tests “passed,” or baseline behavior “measured” without execution receipts.

### 7. Dependencies, open dependencies, and stable IDs

Each dependency records its kind, source occurrence, resolution chain, exact destination declaration/file, and pinned hash. Distinguish runtime calls, API references, build dependencies, file inputs, and documentation references.

Dune comments are not source calls. Dune `%{dep:…}`, `%{exe:…}`, copied modules, and test environment assignments are real build/input evidence. Follow them to resolve fixture paths before declaring those paths external.

Allowed Stage 0 opens are limited to:

- Actual public caller-supplied source/product parameters with an explicit external contract.
- Actual CLI/environment/file inputs whose values are not fixed by the pinned invocation or Dune action.
- A specific outstanding measurement or policy decision, tied to the affected instance and owning work package.

Every open requires an ID, occurrence, owner, bounded package, question, required evidence, and pinned evidence source. Unsupported analyzer syntax, missing module resolution, malformed records, or exceeded analysis budgets are **blocking analysis gaps**, not automatically acceptable opens. Final closure rejects all remaining opens.

Use separate namespaces:

```text
host:       pinned physical or virtual host
binding:    host + lexical binder location
application: host + AST application location
definition: source-producing expression/binding
program:    SHA-256 of exact decoded bytes
instance:   application + calling context + resolved argument recipe
producer:   application or validated product projection
consumer:   instance + consuming/assertion node + control-flow context
dependency: source occurrence + dependency kind + target
```

Retain full hashes. Never derive identity solely from line numbers, discovery order, mutable counters, or callee spelling. Identical program bytes may share a content ID while keeping distinct definitions and instances.

### 8. Validation and acceptance gates

The checker must load pinned sources and independently verify the report. Recomputing a report’s self-hash is insufficient.

Require:

- Exact 206-row set, not merely row count.
- Exact source/support bytes and virtual-host extraction.
- Complete AST application partition.
- Replayed source recipes matching reported bytes.
- Resolved callee and argument roles matching source scope.
- Complete producer, consumer, assertion, and dependency edges.
- Valid control-flow evidence for each outcome.
- Exact open-dependency set and permitted categories.
- Canonical ordering and deterministic bytes.

Freeze paired regressions for every R7 finding:

- Both MODE concatenations retain their distinct directives; the plain `legs` call remains distinct.
- `test_karda.ml:5370` consumes its local `src`.
- Located-client calls consume `""`, `"TABLE t\n"`, and the exact split inputs.
- Installed-client bad sources are 103 and 99 bytes.
- Diagnostics, wildcard patterns, Dune comments, and unapplied API references produce no source instances.
- Karda `Surface` and `Syntax` resolve to Karda.
- GEN3/GEN5/GEN10 refusal cases retain assertion-derived refusals.
- GEN7 reconstructs the 64-character transaction ID.
- GEN11 preserves builder parameters, concrete calls, purpose evidence, and `Family_policy.recognise` dependencies.

Repeat all eleven coherent R7 mutation attacks with valid recomputed hashes. Also mutate wrapper arguments, optional defaults, module shadowing, product projections, and failure-branch assertions. Every false-evidence mutation must fail.

Add positive transformations: rename local bindings and aliases, reorder labeled arguments, use equivalent direct/partial/pipeline forms, and add unrelated diagnostics/comments. These must preserve the semantic inventory, allowing source-location identities to change.

Generation and verification must succeed from two independently extracted archives with different paths. Deleting or replacing every ledger file must have no effect. Neither command accepts a `--ledger` argument.

Fresh Astra acceptance binds an immutable tool candidate and output digest. Do not freeze R7’s instance/program totals as the expected answer.

### 9. Execution commands and limits

Proposed preparation:

```sh
R8_REPO=/Users/angerman/Projects/zw3rk/cabol
R8_PIN=e6827f7ef3aca40b685f08f7de10c36af280540e
R8_DIR=$(mktemp -d /tmp/cabol-karda-stage0-r8.XXXXXX)

git -C "$R8_REPO" archive \
  --format=tar --output="$R8_DIR/source.tar" "$R8_PIN"
mkdir "$R8_DIR/source"
tar -xf "$R8_DIR/source.tar" -C "$R8_DIR/source"
```

After the candidate Makefile exists:

```sh
timeout 60 make -C "$R8_DIR" build

timeout 120 make -C "$R8_DIR" freeze-scope \
  REPO="$R8_REPO" SOURCE_COMMIT="$R8_PIN"

timeout 120 make -C "$R8_DIR" generate \
  SOURCE_ROOT="$R8_DIR/source"

timeout 120 make -C "$R8_DIR" test

timeout 120 make -C "$R8_DIR" verify \
  REPO="$R8_REPO" SOURCE_ROOT="$R8_DIR/source"
```

The current shell already supplies the Nix toolchain. Document `nix develop -c make …` as the clean environment entry.

Commit the work in bounded stages when the controller adopts it: manifest/application inventory; scoped flow and recipes; assertions/checker/adversarial tests. A timeout or exhausted analysis budget fails explicitly and retains diagnostics.

The main risk is implementing enough OCaml flow analysis without quietly substituting approximations. Keep the parser standard, the analysis operations explicit, and unsupported source-producing flow blocking. Full OCaml interpretation, frontend builds, runtime qualification, language migration, route retirement, and ledger acceptance are outside R8. No repository files were changed.
