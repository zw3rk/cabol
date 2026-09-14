**WORK ORDER — PasCard Stage 0 census R4**

Luna owns this bounded correction package. Build a source-derived PasCard census, a separate proof checker, and a checked projection into the accepted shared-ledger schema. Replace blanket classifications and unresolved descriptions with exact evidence or bounded, owned dependencies.

Work only under `/tmp/pascard-baseline-r4-work/`. Publish the frozen candidate to `/tmp/pascard-baseline-r4.json` after local verification. Preserve all R3 files and earlier evidence. Do not edit repository files, frontend behavior, tests, locked fixtures or the shared checker. Do not commit or push.

Read the active goal, applicable project instructions, Phase 8 authority and:

```text
lode/critical-review/stage0-four-language-census-r3-astra-2026-09-15/REVIEW.md
```

The existing R3 candidate is:

```text
/tmp/pascard-baseline-r3.json
SHA-256: a747efcf6d051c02b03692c05204927017aeb05989df44c9cce6de4441320bb4
```

Use R3 and the review only to identify regression requirements. Neither is an input to production discovery, classification or checking.

Freeze these authorities:

```text
Source commit:
e6827f7ef3aca40b685f08f7de10c36af280540e

Active goal:
lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal

Shared checker:
commit 4165d737020635cc9ba6d8843b897ef8ef87382a
scripts/test/family/check_locked_surface_migration_ledger.py
SHA-256 5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d
```

**1. Derive the exact Git denominator.**

Enumerate tracked paths with `git ls-tree -rz --name-only PIN`. Select:

- `src/pascard/**`
- `test/pascard/**`
- `examples/pascard/**`
- `examples/family/contracts/*/pascard/**`
- `docs/family-site/pascard.html`
- `test/family/locked_fc01/family_vesting_claim.pascard`

The independently verified denominator at this pin is **235 paths**:

| Kind | Count |
|---|---:|
| `.pascard` | 80 |
| `.ml` | 114 |
| `.mli` | 29 |
| `.md` | 3 |
| `.html` | 1 |
| Extensionless Dune files | 4 |
| `.mll`, `.mly`, `.conflicts`, `.sh` | 1 each |

Recompute these counts and exact membership. Read bytes through `git show PIN:PATH`; record Git blob identity, SHA-256 and byte length. Reject omissions, extras, duplicate paths and identity drift.

The owned denominator includes 12 family contract files and the separate locked FC01 fixture. Retain claim, refund, cancel, minting and other variants separately.

Resolve supplementary backend, kernel, family-data, build and installed-package evidence from the same pin. Record supplementary files independently; do not silently add them to or remove them from the 235 owned rows.

Do not freeze R3’s 610 embedded programs, 46 populated hosts or 362 programs in `test_pascard.ml` as expected totals. Reconstruct the actual source and consumer inventory. Whole-source files, embedded inputs, generated sources and typed-only inputs have different identities and counts.

**2. Use compiler-libs and account for effective module scopes.**

Verified tooling is OCaml 5.3.0, `compiler-libs.common`, Dune 3.18.2, `ocamlfind`, `yojson`, `digestif`, Zarith, `str`, `parsexp`, OUnit2 and QCheck. Use the existing Nix environment. Do not introduce handwritten cryptography or another OCaml parser.

Parse all 114 physical `.ml` files and 29 interfaces with `Parse.implementation` and `Parse.interface`. Independent inspection has already parsed all 114 implementations successfully. Preserve exact byte locations and original bytes. Pretty-printed OCaml is diagnostic output, never the source-byte authority.

Inventory the actual build transformations:

- `src/pascard/dune` embeds `Datum_bound_core` and `V2_teaching_core` inside both `v2_teaching` and `canonical_v2`.
- It embeds `Script_record_core` inside `product_compile`.
- `test/pascard/legacy_regression/dune` copies parser, lexer and support modules into a distinct test-only wrapped library.
- Those copied modules have distinct module and exception identities even when their bytes originate from the same tracked file.
- The CLI binds private `Product_compile` through its explicit Dune include path.
- Installed public, installed private, executable-only and test-only names are not interchangeable.

Represent each effective compilation unit as a virtual host with its ordered build recipe, scope and mapping to physical source chunks. Preserve `copy_files#` source directives without confusing logical filenames with physical ownership.

Handle `.mll` and `.mly` through their actual grammar/build structure. Retain lexer/parser generation and OCaml action dependencies. Do not parse whole grammar files as OCaml, treat token strings as source programs, or silently exclude action code. Use bounded generation in scratch when effective generated OCaml is needed.

**3. Implement scoped binding, value and call analysis.**

Separate the analyzer into Git inventory, build/module resolution, lexical scopes, bounded evaluation, call/product provenance, assertion contracts, route evidence and serialization.

Resolve:

- nested tuple, record, constructor, alias and constrained patterns;
- function cases, guards and exception patterns;
- simultaneous and recursive bindings;
- local functions, modules, aliases, opens and includes;
- labelled and optional arguments, including nested option values;
- curried and partial applications;
- `|>` and `@@`;
- finite callbacks, collection operations and OUnit registrations.

Identify primitives only after resolving their declarations. Shadowed `String`, `List`, parser, compiler or assertion names retain their actual meanings.

Independently inventory every AST application node. Then derive saturated call instances and callback invocations. Distinguish function definitions, function-value references, partial applications and actual calls.

Installed clients contain first-class signature checks such as:

```ocaml
let (_ : ... -> Compile.compile_outcome) = Pascard.compile_program
```

These are API/type consumers, not compiler invocations.

Trace actual and formal arguments through wrappers. A source passed to `compile_v1_source` in `test_pascard.ml` reaches `Pascard_legacy_regression.Pascard_legacy.compile_source_v1`; it does not reach the installed v2 compiler because an adjacent call does.

Keep source arguments by role. `compile_program_with_source` consumes an AST plus source-origin text. Do not assume that the text produced the AST. Distinguish compilation input, diagnostic/source-map origin, filename, artifact path and output label.

**4. Replay all finite source construction.**

Implement a bounded evaluator for the actual source-construction slice:

- ordinary/raw OCaml strings and escapes;
- concatenation and exact list assembly;
- empty components, empty separators and final newlines;
- finite lists, `List.init`, callbacks and record fields/updates;
- local closures and conditional construction;
- `Printf.sprintf` with the formats actually used;
- character/case operations and integer conversion;
- exact Zarith operations needed by source builders;
- formatter-produced source;
- replacements with the semantics of the resolved implementation.

Do not extract all literals inside `String.concat` and join them. Do not drop variables, format specifiers, closure arguments or nested expressions.

Every evaluation step records the AST occurrence, resolved operation, ordered input identities, argument bindings, exact result bytes and hashes. Preserve distinct calls and intermediate products even when outputs share bytes.

Required actual forms include:

| Host | Required construction |
|---|---|
| `test_b05_source_occurrences.ml:160–165` | Instantiate the selected `first`/`second` predicate and retain each source occurrence |
| `test_ox_e10_subranges.ml` | Exact large positive/negative Zarith bounds and the formatter-emitted declaration |
| `test_ox_e11_nongoal_negatives.ml:71–76` | Complete v1/v2 body builders |
| `test_pascard.ml:2656–2666` | Actual `purpose_line` |
| `test_pascard.ml:2804–2814` | Actual target word |
| `test_pascard.ml:3853–3865` | Every supplied script-purpose word |
| `test_pascard.ml:5925–5931` | Actual body argument |
| `test_threshold_v2.ml:771–778` | Exact huge positive and negative constants |
| `test_p3_surface_core.ml` | Exact `Str.global_replace` transformation and original/reordered sources |

The independent direct-list scan found 12 source-bearing `String.concat` expressions with nonliteral elements. This is a regression count, not a complete source-builder inventory.

In particular, independently reconstruct `test_l_p2_properties.ml`:

```text
List.init 16 specimen
  → make_source
  → Menhir parse
  → Parse.of_string
  → Pretty.wirth_program
  → reparse
  → second formatting
  → legacy compilation
  → host and artifact evaluation
```

Materialize all 16 specimens, including record fields, keyword case, punctuation, parentheses, arithmetic and branch shape. Include its alpha-renaming and derived negative sources. Do not miss a builder because no immediate list element starts with `program`.

For deterministic formatter outputs, replay the pinned formatter with the exact producing product. Preserve original and formatted sources separately. If replay requires a pinned frontend build, schedule that focused build through the controller; do not substitute the original string or assert identity from proximity.

Independently compile and execute isolated pure construction slices for each distinct primitive/builder form. Compare bytes with both analyzer and checker. Do not execute arbitrary test modules to discover source values.

**5. Replace blanket positives with exact assertion contracts.**

Record separately:

1. what the pinned test requires;
2. what a specific implementation trace proves;
3. what a retained command execution observed.

Static assertions do not constitute observed passing tests. An unexecuted stage is not accepted.

Track syntax, resolution/type checking, lowering admission, artifact generation, publication, host evaluation and retained-artifact evaluation independently. Preserve branch guards, exception behavior, diagnostic conditions and artifact predicates. Do not derive results from names, nearby strings, `accept`/`reject` tokens, or whole-host defaults.

Required paired regressions:

- `test_pascard.ml:118/123`: both terminal-continuation strings reach the legacy compiler and `assert_unreachable_lower_error`. The helper requires no artifacts, Error diagnostics and `PC-LOWER` with the terminal-continuation message.
- `:102–114`: directly constructed terminal-continuation ASTs exercise `Pascard.compile_program`. Record typed construction, not invented Pascal source.
- `:125–141`: retain adjacent positive Require/final-Accept and terminal-branch controls.
- GEN2 no-record and unknown-field inputs require located refusal through the actual `assert_fail_closed_located` contract.
- GEN2 valid declared-record inputs compile and have both successful Unit and failure vectors.
- Parse-only success followed by checking refusal in `test_parse_route_ownership.ml` must remain split by stage.
- Purpose-specific lowering refusals must not become parser refusals.
- Public-profile path alias failures occur before source reading/parsing and must remain preflight/publication failures.
- Installed OCaml probe compilation failure is an API-visibility/type-contract result, not Pascal source refusal.
- `pluc` availability guards and `CABOL_REQUIRE_PLUC` branches retain their exact skip/failure conditions.

Correct the ambiguous GEN2 review reference from source:

```text
box_source:                     line 103 — positive
no_record_owner_source:         line 125 — refusal
no_record_beneficiary_source:   line 143 — refusal
missing_field_source:           refusal through lines 354–355
swapped_record_source:          positive, declaration order affects layout
vault_record_source:            positive
```

Never label `box_source` negative merely because line 103 appeared in the old review.

Keep corpus disposition separate from current outcome. Runtime rejection does not make a well-formed compiled source negative. Source existence, parser success, host evaluation, metadata purpose stamps and artifact existence each prove only their own facts.

**6. Build an explicit typed-product graph.**

Use distinct graph entities for source bytes, source instances, assemblies, AST products, checked products, lowering results, compile outcomes, artifacts, formatted sources, runtime inputs and evaluations.

Each product has one exact producer call or direct-construction proof, its pinned declared type, result branch/projection and ordered dependencies. Resolve aliases through interfaces and effective module scopes.

Cover at least:

- `Ast.program`;
- `Surface_ast.program` and `Surface_ast.v2_program`;
- `Pascore` checked products;
- `Canonical_v2.parsed.surface` and `.typed`;
- `Product_compile.parsed_current` alternatives;
- CPS/backend inputs;
- `Compile.compile_outcome` and artifact projections.

Do not collapse syntactically parsed and checked products. In particular, inspect the actual implementations of each `parsed_current` branch rather than transferring a “syntax-only” description to every internal product.

Required graph checks include:

- original versus reparsed products in the generated matrix;
- typed versus surface projections in canonical round trips;
- B05 typed-only compilation and its deliberately absent source locations;
- direct `Script_record.compile` inputs;
- direct AST construction in `test_pascard.ml` and `test_p3_surface_core.ml`;
- artifact identity carried from GEN2 `compile_ok` into each runtime vector;
- optimization-specific artifacts and source-map assertions.

A source-free API remains source-free. Do not attach the nearest literal, parser or artifact to it. Reject missing producers, cycles, self-consumption, incompatible types and product swaps.

**7. Prove routes, purpose and ABI without changing Pascal meaning.**

Derive public/private ownership from pinned Dune files, interfaces, façade exports, implementation calls and installed-client invocations.

Record distinct routes for:

- installed `Pascard.compile_source`/`compile_file`;
- public checks;
- CLI parsing through private `Product_compile.parse_source`;
- canonical v2 parsing/checking/typed compilation;
- script-record/Menhir handling;
- direct AST compilation;
- test-only legacy, RD and residual routes;
- installed public-profile commands and their preflight.

Trace `select_current_route` and the selected owner’s result. Record existing selectors as baseline behavior; do not implement or endorse new filename, token, identifier or policy-name dispatch.

Purpose evidence must distinguish:

- source declaration;
- typed narrowing/cast;
- caller-supplied optional purpose;
- compiler default;
- checked purpose;
- metadata stamping;
- actual runtime purpose enforcement.

Record exact parameter order, raw Data/context arguments, datum/redeemer handling and success result. Do not apply one ABI or one purpose to an entire host. A checked or stamped Spending value does not by itself prove runtime enforcement.

Preserve the locked FC01 source exactly:

```text
test/family/locked_fc01/family_vesting_claim.pascard
```

Its declared meaning comes from `uses PlutusV3, VestingDatumV1`, typed `params ctx`, the cast to `PlutusV3.SpendingScript`, the datum cast, signer membership, validity comparison and `accept`. Do not replace this with “purpose not declared,” infer its role from `Claim`, or claim the old compiler accepts it without evidence.

Retain Pascal fidelity: native `uses`, qualified types, declarations, assignment, casts, semicolons, `begin`/`end`, case behavior, nominal key types and inclusive subranges. The census does not rewrite fixtures into a common language or broaden the old recognizer.

Derive required features per source and consumer. Remove generic all-features lists.

**8. Resolve file inputs, installed clients and generated hosts.**

Parse Dune S-expressions, including `setenv`, `%{dep:…}`, `%{bin:…}`, `%{test}`, glob dependencies, copied files, working directories and preprocessing actions. Resolve statically supplied paths to exact Git bytes.

Distinguish:

- `.pascard` source inputs;
- OCaml client source inputs;
- compiler implementation files read by audit tests;
- frozen semantic JSON;
- stdout/stderr and diagnostics;
- UPLC, maps, fingerprints and blueprints;
- source-copy and artifact-publication operations.

Do not turn `PASCARD_M24_ROUTE_OWNER_SRC`, parser-source audit inputs or an output file into Pascal programs.

Trace installed client copies back to their originals, including:

```text
examples/pascard/v2_const_elements_client.ml
examples/pascard/v2_set_members_client.ml
examples/pascard/v2_teaching_validity_datum_client.ml
examples/pascard/ox_e10_parse_api_client.ml
test/pascard/surface_bridge_public_client.ml
test/pascard/pc03_bound_operand_client.ml
```

Include all retired/private-symbol probes referenced by the actual tests. Resolve their intended OCaml compile success or failure independently of embedded Pascal behavior.

`test_pc03_installed_api.ml:241–265` writes an OCaml matcher and expects a non-exhaustiveness failure under `-warn-error +8`. Parse that generated text as a virtual host. Do not classify its “none”, “datum” and “redeemer” strings as Pascal source.

For generated hosts, retain exact bytes, construction/write/build edges, virtual ASTs and mappings to tracked source. For copied clients, prove byte identity and preserve separate execution contexts.

Normalize legitimate relative paths against the declared base. Reject escape from the materialized input root and unintended absolute/symlink targets. Preserve legitimate sibling traversal in Dune dependencies. For alias-preflight tests, record which paths are intentionally aliased and why compilation is not reached.

Parse Markdown/HTML source containers through their enclosing syntax. Displayed Pascal sources remain inventoried even if duplicated elsewhere. Labels and diagnostics remain non-source consumers.

**9. Use stable separate identities and exact dependencies.**

Define versioned identity tuples:

| Entity | Identity basis |
|---|---|
| Owned row | `pascard:<tracked-path>` |
| Physical host | Pin, path, blob identity |
| Effective/virtual host | Parent inputs, build/generation occurrence and instance |
| AST occurrence | Host, byte span, node kind and structural path |
| Binding | Declaration occurrence, scope and pattern projection |
| Call instance | Application, resolved declaration, arguments and branch/iteration |
| Program instance | Source producer and invocation instance |
| Assembly | Construction occurrence and evaluation instance |
| Typed product | Producer, result alternative/projection and branch |
| Dependency | Affected occurrences, unresolved obligation and owner |

Use SHA-256 of canonical tuples where compact IDs are needed. Keep byte hashes separate from occurrence identity. Never use encounter-order counters alone or coalesce different consumers because their source bytes match.

All indexes must reference declared IDs exactly. Verify forward and reverse links, uniqueness, exact counts, reachability and absence of orphan claims.

Every open dependency requires:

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

Distinguish unavailable input, unresolved call target, unsupported evaluator form, missing type/route proof, unavailable execution and pending language support.

Known finite builders, Dune-selected inputs, installed clients and named regressions may not remain analyzer gaps. A truly external input or pending language feature may remain an exact Stage 0 dependency. Do not claim its bytes or successful outcome.

Questions such as “which test proves this row?” and “mixed or implicit; inspect the host” are not acceptable dependencies.

**10. Deliver an independent checker and faithful ledger projection.**

The checker independently reads pinned bytes, inventories relevant syntax, resolves bindings and replays evidence. It must not import the analyzer’s semantic modules, call it to generate an expected report, or compare whole-report equality.

Sharing compiler-libs parsing, schema types and hashing is permitted. Sharing value evaluation, scope-resolution results, classifications, closure decisions or cached expected reports is not.

Validate exact coverage, source bytes, assemblies, virtual hosts, argument flow, product types/producers, assertion conditions, purpose, ABI, routes, dependencies and all ID links.

The checker must accept source-supported corrections and alternative valid witnesses allowed by the schema. It must reject invented extra facts even when hashes are coherent.

Provide:

```text
/tmp/pascard-baseline-r4-work/Makefile
/tmp/pascard-baseline-r4-work/dune-project
/tmp/pascard-baseline-r4-work/src/
/tmp/pascard-baseline-r4-work/check/
/tmp/pascard-baseline-r4-work/tests/
/tmp/pascard-baseline-r4-work/artifacts/
```

Deliver a rich provenance sidecar, complete 235-row ledger projection, and an explicit map from every projected fact to checked graph IDs.

The accepted checker has a generic ledger schema but CardaLog-specific occurrence authority. Do not disguise PasCard records as CardaLog, typed products as external source inputs, or unobserved outcomes as positive.

Use generic reconciliation only where faithful. Preserve richer facts in the mandatory checked sidecar and projection map. The dry driver must validate that no obligation disappears during projection, then invoke the frozen shared checker.

Build the dry ledger from pinned Git source and the accepted schema. Do not read the dirty migration ledger or inherit R3 baseline facts. Do not manufacture replacement evidence from baseline assertions.

**11. Add paired adversarial and correction tests.**

Retain coherent attacks against program omission, consumer omission, invented dependency, empty outcome, invented preview, invented invocation/behavior and unrelated consumer expression. Recompute all affected hashes, IDs, counts and indexes.

Add paired tests for:

- terminal-continuation refusal and adjacent positive controls;
- GEN2 valid records versus missing records/fields;
- parse success followed by check refusal;
- runtime failure versus source refusal;
- optional argument/default changes;
- local module/primitive shadowing and nested patterns;
- partial, curried, pipeline and callback consumers;
- first-class API references versus applications;
- repeated calls versus comments containing API names;
- changed assembly arguments, separators, empty elements and final newlines;
- all 16 generated specimens and their formatter/reparser products;
- wrong source/typed-product pairing;
- source-origin text attached to directly constructed ASTs;
- generated/copied module identity and exception ownership;
- installed API probe refusal versus Pascal refusal;
- Dune path/environment substitution;
- public-profile refusal before source consumption;
- skipped external tools versus observed runtime success;
- purpose, ABI and validator-entry changes;
- stale/duplicate IDs, orphan products and reconciled graph omissions;
- false dependencies and unjustified external classifications.

Document mutations must fail for source/proof violations, not stale serialization. Source mutations run in isolated synthetic fixtures; regenerate valid evidence from the changed source and require acceptance.

Include positive correction tests that replace R3’s blanket outcomes with the correct terminal-continuation and GEN2 distinctions. Correcting evidence supported by source must pass.

Run generator and checker with reads of old ledgers, candidates, reviews and reports prohibited. Production logic must contain no filename/line-specific classification tables.

**12. Commands, bounds and acceptance.**

Implement these Make targets and retain each exact command, exit, duration and tool identity:

```bash
export REPO=/Users/angerman/Projects/zw3rk/cabol
export PIN=e6827f7ef3aca40b685f08f7de10c36af280540e
export R4=/tmp/pascard-baseline-r4-work
export CHECKER_REV=4165d737020635cc9ba6d8843b897ef8ef87382a

make -C "$R4" build
make -C "$R4" inventory REPO="$REPO" PIN="$PIN"
make -C "$R4" test
make -C "$R4" replay-builders REPO="$REPO" PIN="$PIN"
make -C "$R4" generate REPO="$REPO" PIN="$PIN" OUT="$R4/run-a.json"
make -C "$R4" check REPO="$REPO" PIN="$PIN" CANDIDATE="$R4/run-a.json"
make -C "$R4" mutations
make -C "$R4" dry-integration \
  REPO="$REPO" PIN="$PIN" CHECKER_REV="$CHECKER_REV" \
  CANDIDATE="$R4/run-a.json"
make -C "$R4" determinism REPO="$REPO" PIN="$PIN"
make -C "$R4" no-oracle REPO="$REPO" PIN="$PIN"
make -C "$R4" freeze \
  CANDIDATE="$R4/run-a.json" OUT=/tmp/pascard-baseline-r4.json
```

Use the repository Nix environment for provisioning. Bound process groups: 120 seconds for tool build/inventory, 300 seconds per analysis/check, 30 seconds per isolated replay and 1,800 seconds for the tool verification sequence.

Any required pinned frontend replay build is separately controller-scheduled, serialized with `dune -j 1`, and wall-clock bounded. It runs in scratch. Do not compile clients beside tracked repository sources. Do not run a full corpus build merely to test the analyzer.

Run two fresh generator processes with independent caches/directories. Require identical canonical reports. Keep volatile receipts outside the deterministic core. Freeze candidate, tool, proof, projection and command-log hashes.

Acceptance requires:

- exact independently derived 235-path denominator and bytes;
- complete relevant physical/effective-host inventory;
- exact finite source and assembly replay;
- all named R3 defects corrected from actual source;
- distinct source, typed-product, artifact and runtime evidence;
- complete scoped consumer and producer graphs;
- truthful routes, purposes, ABIs, installed ownership and dependencies;
- all paired adversarial and correction tests passing;
- independent checker acceptance and successful shared-schema dry integration;
- deterministic fresh generation and no earlier-report oracle;
- immutable deliverables and unchanged repository status;
- fresh Astra acceptance before integration.

Remaining product or execution dependencies must be exact and owned. Their presence cannot be presented as observed success or overall Stage 0 completion.

Principal risks are effective module scopes, copied parser exception identities, higher-order finite builders, formatter replay, arbitrary-precision source values, mixed source/typed APIs, installed-client boundaries and shared-schema limits. Test these explicitly.

Non-goals are a general OCaml interpreter, a general Pascal compiler, frontend fixes, source migration, changing locked FC01, route retirement, shared-checker redesign, regenerating product artifacts, full corpus qualification, or closure based solely on schema validation.
