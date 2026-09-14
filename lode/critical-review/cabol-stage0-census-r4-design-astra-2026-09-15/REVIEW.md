**WORK ORDER — CABOL Stage 0 census R4**

Luna owns this bounded correction package. Produce a source-derived CABOL census, an independent provenance checker, and a faithful projection into the accepted shared-ledger schema.

Work only under `/tmp/cabol-baseline-r4-work/`. Publish the verified candidate to `/tmp/cabol-baseline-r4.json`. Preserve earlier candidates and evidence. Do not edit repository files, compiler behavior, tests, fixtures, generated artifacts or the shared checker. Do not commit or push.

Read the active goal, applicable instructions, Phase 8 authority and:

```text
lode/critical-review/stage0-four-language-census-r3-astra-2026-09-15/REVIEW.md
```

Freeze these identities:

```text
Source commit:
e6827f7ef3aca40b685f08f7de10c36af280540e

Active goal:
lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal

Phase 8 authority:
lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html

Rejected R3 candidate:
/tmp/cabol-baseline-r3.json
SHA-256 5db35de51589be921e7e007a579f4cc5bd3488341f99d7588705a8b04b91ddfe

Accepted shared checker:
commit 4165d737020635cc9ba6d8843b897ef8ef87382a
scripts/test/family/check_locked_surface_migration_ledger.py
SHA-256 5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d
```

R3 and its review define regression requirements. They must not supply production discovery, classifications, expected reports or checker answers.

**1. Establish the denominator independently from Git.**

Use `git ls-tree -rz --name-only PIN`, then read exact blobs through `git cat-file --batch` or `git show PIN:PATH`. Do not enumerate the dirty checkout or select rows from any existing ledger.

Verified counts at the pin are:

| Inventory | Count |
|---|---:|
| All tracked paths | 4,896 |
| Paths outside `lode/` | 3,096 |
| `.cabol` files outside `lode/` | 512 |
| `.cpy` files outside `lode/` | 14 |
| OCaml implementations outside `lode/` | 736 |
| OCaml interfaces outside `lode/` | 248 |

All 984 non-`lode` OCaml implementations and interfaces parse successfully with installed compiler-libs.

Derive the **740 CABOL-owned paths** as the union of:

```text
Every non-lode .cabol and .cpy file

src/parser/**
src/preprocessor/**
src/validation/**
src/cps/**
src/lsp/**
editors/vscode/**
test/contracts/**
test/cps/**
test/fixtures/**
test/integration/**
test/lsp/**
test/property/**
test/unit/**

src/cabol.ml
src/batch_compile.ml
src/cli_args.ml
src/cli_support.ml
src/common/ast.ml
src/common/ast.mli
src/common/ast_pp.ml
src/common/ast_pp.mli
src/common/type_expansion.ml
src/common/linkage_role.ml
```

This independently constructed set equals the accepted schema’s 740 `cabol:` rows. It contains 526 source/copybook paths and 214 consumer paths.

The SHA-256 of sorted paths, UTF-8 encoded with one LF after each path, is:

```text
7b41939532d3dd14aab36e14646b267066f2c663b79ea7493d09837baa7b4551
```

The 740 rows are not the complete CABOL consumer scope. Applying the frozen shared checker’s membership and ownership rules to pinned blobs also yields **714 `shared:` paths involving CABOL**: 545 artifacts and 169 consumers. Their sorted LF path-list digest is:

```text
fc801183935f580860ad3a5cab7871f8b1cceae641ead7aa3c15e4fa6997920d
```

Thus the existing schema projection has **1,454 paths involving CABOL**. Use shared-checker discovery only to establish projection membership, never semantic truth.

Retain the complete Git path index and inspect the broader source/consumer envelope independently. A relevant interface, builder or consumer outside those 1,454 paths remains a mandatory graph dependency. Do not omit it to satisfy the existing projection.

The pin contains another 102 `.cabol` files under `lode/`: 92 under `lode/language-family/packages/` and 10 under critical-review dossiers. Record their archive fences and identities separately. Do not promote them to live programs or use archived conclusions as current behavior.

Preserve distinct family variants, example copies, source-map source copies and copybooks. Content equality does not merge occurrences.

**2. Implement a compiler-libs analyzer with scoped provenance.**

Verified installed facilities are OCaml 5.3.0, compiler-libs, Dune 3.18.2, `ocamlfind`, `yojson`, `digestif`, Zarith, `str`, `parsexp`, OUnit2 and QCheck. Use the existing Nix environment.

Use `Parse.implementation` and `Parse.interface`. Preserve physical byte spans and exact source bytes. AST pretty-printing is diagnostic output.

Separate these components:

```text
Git inventory
build and module resolution
lexical binding resolution
bounded value evaluation
call and callback instances
assertion/control-flow contracts
typed-product and artifact provenance
source-language evidence
ledger projection
```

Resolve nested tuple, record, constructor, alias and constrained patterns; simultaneous and recursive bindings; function cases and guards; exception patterns; local modules; aliases; opens/includes; labelled and optional arguments; currying; partial applications; `|>`; `@@`; and finite callbacks.

Resolve primitives to declarations before applying semantics. Local `String`, `List`, formatter, parser and assertion bindings can shadow familiar names.

Inventory every application independently. Distinguish declarations, function-value references, partial applications and saturated calls. Instantiate callbacks through their actual collection elements and arguments.

Bind consumers to formal argument roles. Separate source text, diagnostic text, filenames, source-map origins, typed inputs, command arguments, artifact destinations and test labels. A mention of a parser or source in the same host is not a provenance edge.

Include disconnected or unregistered test definitions in the occurrence inventory, with their reachability status. Do not silently treat their bodies as executed tests.

**3. Account for the actual host and build forms.**

The CABOL scope extends well beyond its 91 owned `.ml` files. Root tests, backend tests, family tests, shell scripts and generated-property hosts contain substantial CABOL input.

Required host families include:

```text
src/parser/test_*.ml
src/test_*.ml
test/test_*.ml
test/reg_*.ml
test/backend/**
test/family/**
test/property/**
scripts/**
README.md
USAGE.md
docs/**
editors/vscode/**
```

Inspect shared consumers in `src/common`, `src/backend`, `src/uplc`, `src/kernel`, `src/midnight`, Blaster modules and family infrastructure without taking implementation ownership.

An independent marker scan found 1,134 OCaml string constants containing `IDENTIFICATION DIVISION` in 48 hosts outside the four other frontend directories. These include fragments, formatter strings and diagnostics. They are discovery leads, not 1,134 programs.

Explicitly inspect:

- `test/test_blaster_theorem.ml`;
- `test/test_call_cps.ml`;
- `test/test_midnight.ml`;
- `test/property/generated_model.ml`;
- `test/property/generated_renderer.ml`;
- `test/property/test_generated_properties.ml`;
- `test/test_negative.ml`;
- `test/test_validation.ml`;
- `test/test_ox_d03_type_errors.ml`;
- `test/backend/test_constant_provenance.ml`.

CABOL syntax targeting Midnight remains CABOL source. Record its target and separate runtime/toolchain obligations. Do not stamp it with a Cardano ABI.

Parse Dune S-expressions and resolve libraries, wrapped modules, executable-only modules, generated modules, `%{dep:…}`, `%{test}`, `setenv`, `chdir`, glob dependencies and source trees.

Required build cases include:

- Menhir and ocamllex generation in `src/parser/dune`;
- `Secure_os_core` insertion through `src/common/dune`;
- the separate copied `secure_os_core_testable.ml` in `test/dune`;
- CLI executable modules in `src/dune`;
- Dune-selected CABOL executable environment variables;
- root-relative execution required by COPY and roundtrip tests.

Represent generated compilation units as virtual hosts with exact recipes, bytes and physical-origin mappings. Grammar actions require grammar-aware extraction or bounded generation; token strings are not CABOL programs.

**4. Replay exact source construction.**

Evaluate the bounded source-producing slice using resolved operations:

- ordinary and raw OCaml strings;
- concatenation, lists, arrays and record fields;
- `String.concat`, including empty elements and separators;
- `Printf.sprintf` and the actual format directives;
- `Buffer` construction;
- finite closures, recursion, branches and collection callbacks;
- integer and Zarith formatting;
- case conversion and character operations;
- exact `Str` replacement semantics;
- formatter output and subsequent file writes.

Record ordered inputs, argument bindings, construction occurrences, result bytes and hashes. Preserve intermediate assemblies.

Required regressions include:

- `test/test_negative.ml:1374` and every call to `neg_lit_contract`;
- the complete source blocks around `test/test_negative.ml:73–84` and `test/test_validation.ml:40–54`;
- generated renderer `concat_lines`, which adds a final LF;
- generated model declarations, target selection and valid/invalid renderers;
- root regression builders with varying bodies or declarations;
- original, formatted, written and reparsed sources in `test/test_roundtrip.ml`.

For roundtrips, bind:

```text
Dune-selected file
→ parse_file with exact copy_dirs
→ original AST
→ Ast_pp.show_contract
→ temporary source bytes
→ second parse_file
→ reparsed AST
```

The test only requires reparsing success. Do not invent AST equality or compilation evidence.

For generated properties, retain the model, seed, count, target, renderer, branch and shrink/replay configuration. Materialize deterministic configured cases. Represent genuinely parameterized families explicitly; a sampled run does not enumerate every possible input.

Independently execute isolated pure construction slices to cross-check each distinct builder form. Do not execute whole test modules to discover their strings.

**5. Analyze shell, generated-client and documentation inputs.**

CABOL’s retained compilation and runtime evidence frequently originates in Bash. Regex extraction of command lines or here-documents is insufficient.

Use a pinned shell parser with structured syntax. Bash is installed; no shell AST library or `shfmt` executable was found during design. Provision an established parser through a scratch Nix environment pinned to the repository’s Nixpkgs input. Verify its AST interface with paired tests before using it. Do not modify the repository flake.

Handle the actual bounded forms: functions, local variables, arrays, positional arguments, loops, conditionals, command substitutions, quoting, here-documents, `printf`, redirections and status propagation. Preserve quoted versus unquoted here-document expansion and command-substitution newline removal.

Parse generated OCaml clients with compiler-libs. Parse embedded Python with Python’s AST where it constructs or checks relevant sources, commands or artifacts. Retain virtual-host nesting.

Required installed-client evidence includes:

```text
scripts/test_ox_d03_lsp_cmi_compat.sh
scripts/test/family/test_common_findlib_link.sh
scripts/test/family/test_enrolled_route_bounds_api.sh
scripts/test/family/test_driver_d2_api_boundary.sh
scripts/test/family/test_driver_d3_api_boundary.sh
scripts/test/family/test_receipt_r1_api_boundary.sh
scripts/test/kernel/test_ox_d04_installed_api.sh
```

Resolve actual CABOL involvement through package and argument flow. An installed orchestration-skill test is not a CABOL language API client.

For the OX-D03 LSP compatibility script, extract the `printf`-built `consumer.ml` exactly. Preserve separate base compilation, candidate linking, runtime diagnostic classification and CMI comparison. Its declared older base is a supplementary revision dependency, not the census pin.

A generated OCaml client’s compile failure is a host-language/API result. It is not CABOL source refusal.

Trace installed executable selection in blueprint, CIP-171, Blaster and LSP scripts. Follow actual calls: a generic helper that could accept a language does not prove that language was invoked.

Parse Markdown fences, HTML code blocks, JSON fields and editor source containers according to their enclosing syntax. Preserve displayed source and partial editor buffers. Exclude labels, error strings and example command output from program identities.

**6. Correct classifications through assertion and control-flow evidence.**

Keep three independent fields:

1. the pinned test’s effective requirement;
2. implementation behavior justified by an exact trace;
3. observations from a retained execution.

Track preprocessing, lexing, parsing, validation, type checking, lowering, artifact generation, publication and runtime separately. Record diagnostics and artifact predicates without promoting one stage into another.

Required corrections:

| Source | Required classification and evidence |
|---|---|
| `test/contracts/negative_literal_test.cabol` | Supported program exercising signed arithmetic. Bind compilation at `scripts/test_pluc_integration.sh:2977` and the `R-VAL = -1` success plus `0`, `5`, `-2` failure vectors. |
| `test/contracts/size_error_test.cabol` | Supported `ON SIZE ERROR` program. Preserve arithmetic branches and compilation/source-map assertions. |
| `test/golden/sourcemaps/size_error_test/size_error_test.cabol` | Separate supported source copy with its own compilation and map provenance. |
| `test/contracts/bank_10_transfer_negative_second_output_defect.cabol` | Supported defect-demonstration program. Bind `scripts/test_blaster.sh:9245–9268` compilation and generated artifact checks. Separate defect behavior from source rejection and theorem qualification. |
| `test/family/cabol/c01_vesting_reject.cabol` | Supported validator with a rejecting runtime path. Bind `test/family/test_c01_agreement.ml:107` and `:169` to exact compiled artifacts and the actual Data context. |

Inspect the helper bodies behind those vectors. Do not derive polarity from a helper name or its last Boolean argument without proving its interpretation.

Preserve adjacent positive controls, especially `c01_vesting_shape.cabol`, and the distinction between Unit success, validator failure and malformed application input.

Mandatory additional regression:

```text
test/test_negative.ml:34–43
```

`assert_compile_fails` places both compilation and `assert_failure msg` inside `try … with _ -> ()`. It catches its own assertion failure. Consequently, successful compilation can satisfy this helper.

The analyzer must detect that the effective contract does not prove compilation refusal. Record the assertion weakness and any missing behavior evidence as an exact dependency. Do not fix the test in this package or invent the intended refusal.

Also preserve:

- parser success followed by `Validator.Invalid`;
- warning-only cases that remain supported;
- `Type_checker.check_program` returning diagnostics subsequently interpreted by each caller;
- lowering refusal after successful parsing;
- direct textual code generation versus backend compilation;
- preflight failure before source consumption;
- batch partial success and aggregate exit status;
- unavailable tools, skips, timeouts and actual runtime rejection.

Under the active goal, supported-negative means intentional parse/check refusal. A late lowering failure must retain its actual stage and migration obligation. Runtime rejection never changes a supported validator into a source-negative fixture.

**7. Model COPY, source format and origin transformations.**

Inspect the pinned implementation rather than assuming the locked target behavior is already present.

The pinned `find_copybook` tries:

```text
current working directory first
then supplied copy_dirs

extensions:
.cpy
.copy
.cabol
empty extension
```

The locked LD-C7 rule instead requires containing-source resolution followed by explicit copy paths. Record this difference; do not rewrite baseline resolution to the target rule.

For each COPY instance, record:

- containing source and physical COPY span;
- invocation cwd and ordered search directories;
- requested name and extension attempts;
- chosen file and exact blob;
- nested expansion stack and cycle identity;
- `REPLACING`, `SUPPRESSING`, `REPLACE` and `REPLACE OFF`;
- transformed bytes;
- left- and right-biased byte-boundary origin maps;
- actual exception and diagnostic propagation.

Cover `test/reg_C1_copy_expansion_fail.ml`, `test/reg_M55_replacing_clause.ml`, `test/test_replacing_fix.ml`, source-origin fixtures and roundtrip dependencies.

Preserve fixed/free source layout, columns, continuation and comments exactly. Removing indentation can change COBOL meaning. Do not normalize source before hashing.

Resolve legitimate relative paths against their declared bases. Model source-supported lookup outside a local directory without letting audit execution escape its materialized roots. An unavailable external path becomes an explicit dependency, not substituted content.

Replay pinned preprocessing and formatting in scratch when required. Compare analyzer and independent-checker results against focused executable probes.

**8. Build explicit product, artifact and runtime graphs.**

Use separate entities for:

```text
physical source
source instance
assembly
preprocessed source and origins
Ast.program
expanded Ast.program
validation/check result
Cps_ast.program
location and field-analysis products
Backend_input.t
compile outcome
artifact bundle
formatted source
runtime Data
evaluation
publication
```

Each product requires an exact producer call or direct-construction proof, declared type, branch/projection and ordered inputs.

The current APIs often reuse `Ast.program` after validation. Represent successful validation as evidence attached to that exact product. Do not invent a nominal checked-AST type.

Required distinctions include:

- `Parse.parse_string` versus `parse_file_raw`;
- `parse_file` preprocessing and type expansion;
- `parse_and_validate_file`;
- direct AST and CPS construction;
- transforms with and without location products;
- `Field_analysis.collect_field_info` versus analysis using a specific CPS product;
- `Backend_input.source_files` containing a path versus inline content;
- `Compile.compile_from_cps`;
- direct `Codegen_textual` paths;
- LSP in-memory compilation and publication-free preview;
- optimization-specific artifacts;
- Blaster scaffold, proof artifacts and qualification results.

A nearest parser call, nearby source string or equal artifact hash is not a producer proof.

Bind runtime vectors to the artifact actually produced or read. Distinguish textual UPLC, Flat, CBOR, source maps, fingerprints, blueprints and runtime outputs.

A tracked golden proves retained bytes. It does not prove present reproducibility. Link goldens to source and generator commands where supported; retain missing-generation evidence explicitly.

**9. Prove routes, purpose, ABI and dependencies.**

Derive ownership from pinned Dune files, interfaces, module resolution, exported functions and actual command dispatch.

Include the distinct CLI routes implemented in:

```text
src/cabol.ml
src/cli_args.ml
src/cli_args.mli
src/cli_support.ml
src/cli_support.mli
src/batch_compile.ml
```

Inspect parse, AST output, CPS, preprocessing, compilation, batch/watch, run, replay, blueprint and CIP-171 paths independently. Record only commands actually exposed at the pin.

Do not assume that family compile-profile helpers enroll CABOL. Resolve their call sites and actual argument values.

Purpose evidence must distinguish explicit `SCRIPT-PURPOSE`, parser defaults, linkage interpretation, backend overrides, metadata and runtime enforcement. Record parameter order, raw argument shape, datum/redeemer handling and success result for each route and product.

Inventory exact opens, includes, aliases, imported modules, source reads and build dependencies. Cover interfaces and exhaustive AST consumers, including `level_number`, hierarchy construction, printers, validation, CPS, LSP, Midnight and Blaster. Shared files remain controller-owned.

Required features must be supported by source spans and semantic use. Do not attach a universal feature list or ABI pin as the sole dependency of every row.

**10. Preserve locked FC01 meaning separately from baseline acceptance.**

Preserve exactly:

```text
test/family/locked_fc01/family_vesting_claim.cabol
```

Compare it with the authoritative HTML source block using the established extraction convention.

Its declared meaning comes from tagged positional LINKAGE and explicit procedure control flow:

- `TAG 1` on the Spending information declares purpose;
- `PROCEDURE DIVISION USING` supplies one raw context;
- ordered children and repeated `FILLER` positions define the layout;
- `OPTIONAL` supplies the Maybe wrapper independently of the payload’s `TAG`;
- valid Nothing makes `IS OMITTED` true;
- malformed Maybe rejects before the body;
- payload access requires the `IS NOT OMITTED` branch;
- the explicit ELSE branch rejects absence;
- nominal usages define key and time meaning;
- `OCCURS DYNAMIC` validates every present list element;
- successful validation returns actual UPLC Unit.

Do not require an additional `SCRIPT-PURPOSE`, infer purpose from names, replace OPTIONAL with generic decoder failure, insert hidden decoder source, or claim the old compiler accepts the locked form without evidence.

Retain idiomatic COBOL divisions, levels, qualification, positional data descriptions, PIC/USAGE, periods, statement-specific error phrases, paragraphs and explicit branches.

Keep declared locked obligations, baseline implementation limitations and observed executions separate.

**11. Use stable identities and exact open dependencies.**

Use versioned canonical identity tuples:

| Entity | Identity basis |
|---|---|
| Ledger row | Existing `cabol:<path>` or `shared:<path>` |
| Physical host | Revision, path and blob |
| Virtual host | Generating occurrence, inputs and instance |
| AST occurrence | Host, byte span, node kind and structural path |
| Binding | Declaration, scope and pattern projection |
| Call instance | Application, resolved declaration, arguments and branch/iteration |
| Source instance | Producing occurrence and invocation |
| Assembly | Construction occurrence and evaluation instance |
| Product | Producer and result branch/projection |
| Evaluation | Artifact, runtime arguments and evaluator invocation |

Use established SHA-256 implementations for compact IDs. Keep byte hashes separate from occurrence identity. Never use traversal counters alone.

Check all forward and reverse references, uniqueness, reachability, complete assemblies, producer types and orphan claims.

Every unresolved obligation requires:

```text
id
row_id
host_id
occurrence_ids
owner
work_package
question
required_evidence
evidence_source
blocking_fields
reason_code
```

Distinguish unavailable external inputs, parameterized input families, unsupported analyzer forms, weak assertions, missing route/product proof, unavailable execution and pending language implementation.

Known finite builders, Dune inputs, COPY fixtures and named regression cases must not remain analyzer gaps. Exact unavailable executions or pending locked-language support can remain Stage 0 dependencies.

“Inspect this host” and “which test proves this row?” are not acceptable dependency records. Any nested unresolved obligation must propagate to its consumers; no parent may claim complete provenance over an open child.

**12. Implement independent checking and shared-schema projection.**

Provide separate analyzer and checker semantic implementations. Sharing compiler-libs parsing, schema definitions and hashing is permitted. Sharing evaluator results, scope-resolution results, classifications or generated expected reports is not.

The checker must independently:

- establish path and relevant-occurrence coverage;
- resolve bindings and argument flow;
- replay constructions and transformations;
- verify producer/type links;
- evaluate assertion contracts and their exception paths;
- verify routes, purpose, ABI and dependency claims;
- reject invented extra evidence even after hashes are recomputed.

It must accept source-supported corrections and alternative valid witnesses permitted by the schema. Whole-report equality with a generator is not independent checking.

Deliver a rich checked sidecar and an explicit map from every projected fact to graph identities.

The accepted checker’s occurrence authority is CardaLog-specific. Do not relabel CABOL occurrences as CardaLog or typed products as external source inputs to satisfy it. Use generic fields only where faithful; retain richer obligations in the mandatory checked sidecar.

Construct the dry ledger from pinned Git and the frozen schema. Do not read or merge the dirty ledger or rejected reports.

Dry integration must verify the complete global ID set, preserve unrelated language scope, validate CABOL projections and report exact remaining cross-language obligations. A package-scoped pass must not be reported as a successful global Stage 0 audit.

Any relevant path missing from the accepted projection needs an explicit controller-owned reconciliation dependency. It remains present in the checked census.

**13. Add paired adversarial and correction tests.**

Recompute affected hashes, IDs, summaries and indexes for each document mutation. Rejection must arise from false source/proof claims, not stale serialization.

Required pairs include:

- all four named classification corrections and their positive controls;
- `size_error_test` original versus retained source copy;
- arithmetic-negative values versus source refusal;
- runtime rejection versus parse/check refusal;
- the swallowed assertion in `assert_compile_fails`;
- parser success followed by validation refusal;
- warning-only versus blocking diagnostics;
- local primitive/module shadowing and nested patterns;
- labelled, optional, curried, partial and pipeline calls;
- callbacks and repeated invocations;
- function references versus actual applications;
- changed source-builder arguments, separators, empty elements and final LF;
- original, preprocessed, formatted and reparsed product swaps;
- COPY search order, nested includes, cycles, replacements and origin boundaries;
- wrong Dune cwd, dependency or executable binding;
- generated OCaml clients versus labels and diagnostics;
- installed package lookup and base/candidate identity swaps;
- wrong source/AST/CPS/artifact pairing;
- artifact existence versus retained runtime evidence;
- altered runtime Data and assertion polarity;
- target, purpose, ABI and success-result changes;
- false external inputs, invented dependencies and hidden nested gaps;
- missing programs, missing consumers, orphan products and invented behavior.

Use isolated source mutations too. Regenerate valid evidence from changed synthetic source and require acceptance. Correcting R3’s false negative classifications must pass.

Prohibit production reads of rejected ledgers, candidates, reviews and reports. Do not embed filename- or line-specific semantic answer tables.

**14. Deliverables, commands and gates.**

Provide:

```text
/tmp/cabol-baseline-r4-work/Makefile
/tmp/cabol-baseline-r4-work/dune-project
/tmp/cabol-baseline-r4-work/src/
/tmp/cabol-baseline-r4-work/check/
/tmp/cabol-baseline-r4-work/tests/
/tmp/cabol-baseline-r4-work/artifacts/
```

Implement and retain exact outcomes for:

```bash
export REPO=/Users/angerman/Projects/zw3rk/cabol
export PIN=e6827f7ef3aca40b685f08f7de10c36af280540e
export R4=/tmp/cabol-baseline-r4-work
export CHECKER_REV=4165d737020635cc9ba6d8843b897ef8ef87382a

make -C "$R4" build
make -C "$R4" inventory REPO="$REPO" PIN="$PIN"
make -C "$R4" test
make -C "$R4" replay-builders REPO="$REPO" PIN="$PIN"
make -C "$R4" replay-copy REPO="$REPO" PIN="$PIN"
make -C "$R4" generate REPO="$REPO" PIN="$PIN" OUT="$R4/run-a.json"
make -C "$R4" check REPO="$REPO" PIN="$PIN" CANDIDATE="$R4/run-a.json"
make -C "$R4" mutations
make -C "$R4" dry-integration \
  REPO="$REPO" PIN="$PIN" CHECKER_REV="$CHECKER_REV" \
  CANDIDATE="$R4/run-a.json"
make -C "$R4" determinism REPO="$REPO" PIN="$PIN"
make -C "$R4" no-oracle REPO="$REPO" PIN="$PIN"
make -C "$R4" freeze \
  CANDIDATE="$R4/run-a.json" OUT=/tmp/cabol-baseline-r4.json
```

Bound process groups: 120 seconds for tool build/inventory, 300 seconds per analysis/check, 30 seconds per isolated construction replay and 1,800 seconds for the tool verification sequence.

Any pinned frontend build needed for formatter/preprocessor replay requires controller scheduling, scratch isolation, `dune -j 1` and an explicit wall-clock bound. Do not run full Blaster, Lean, Midnight or corpus gates for analyzer development.

Require two fresh generator processes with independent caches and identical canonical outputs. Keep timestamps and timing receipts outside the deterministic core.

Acceptance requires:

- exact Git inventories and the independently reconstructed 740-path set;
- complete CABOL treatment of relevant shared consumers;
- no omitted embedded, assembled, generated or installed-client inputs;
- exact source bytes and COPY/source-origin transformations;
- scoped consumer and typed-product provenance;
- all named classification corrections;
- truthful assertion, route, purpose, ABI, artifact and runtime claims;
- complete owned dependencies and no hidden nested gaps;
- independent checker acceptance;
- faithful shared-schema dry integration without package-attributable errors;
- all adversarial and positive-correction tests passing;
- deterministic generation and no rejected-report oracle;
- frozen candidate, tools, proofs, projection and command-log hashes;
- unchanged repository status;
- fresh Astra acceptance before integration.

Principal risks are shell argument flow, swallowed assertions, generated-property families, COPY cwd and origin behavior, mutable OCaml state, shared AST consumers, installed package identity, mixed Cardano/Midnight targets and schema limits. Test these directly.

Non-goals are compiler fixes, source migration, changing tests, changing locked FC01, implementing a general OCaml or shell interpreter, redesigning shared infrastructure, regenerating product goldens, qualifying Blaster or Midnight, retiring routes, importing the external 240-row corpus, or declaring Stage 0 complete from schema validation alone.
