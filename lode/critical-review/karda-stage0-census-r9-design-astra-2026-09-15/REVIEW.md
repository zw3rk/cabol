# WO-KARDA-STAGE0-CENSUS-R9 — replace R8 semantic analysis and validation

Decision: R8 remains REJECTED. R9 must derive a complete source occurrence census with checked semantic provenance. A physical application inventory, a list of gaps, or a validator returning exit 0 does not satisfy this work order.

## 1. Authority, ownership, and dispatch

Read these authorities before work:

- /Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal
- /Users/angerman/Projects/zw3rk/cabol/lode/critical-review/karda-stage0-census-r8-design-astra-2026-09-15/REVIEW.md
- /Users/angerman/Projects/zw3rk/cabol/lode/critical-review/karda-stage0-census-r8-astra-2026-09-15/REVIEW.md
- Applicable AGENTS.md/CONTEXT.md instructions. Preserve Stage 0's read-only lane/source/ledger boundary.

Implementation worker: Luna in the existing logical Karda lane. Use /Users/angerman/Projects/zw3rk/cabol-karda-locked-surface-20260914 as the lane cwd; verify and report its actual branch/HEAD/status before dispatch. Do not change that worktree. The source authority is the separate immutable Git commit e6827f7ef3aca40b685f08f7de10c36af280540e.

Grant writes only under one new /tmp/cabol-karda-stage0-r9.XXXXXX package directory. It contains tool sources, build products, extracted pinned sources, tests, artifacts, and evidence. Do not edit repository files, frontend sources/tests, the dirty migration ledger, R7/R8 candidates, or preserved review evidence. Do not contact previous writers. Do not push.

Dispatch one milestone below at a time, with an 1800-second worker wall-clock bound. A timed-out or unfinished milestone ends with PARTIAL and an exact handover. It does not advance. Independent Astra review is required after milestones 2, 4, and 6. Reserve the review slot before reaching a checkpoint. No milestone is an authorization to modify the shared checker or to integrate the candidate.

Read-only rejected inputs, useful only as failure specimens:

- /tmp/cabol-karda-stage0-r8.YO3Jzf
- /tmp/karda-r8-astra-review.evDf6S

In particular, read audit.py, followup_probes.py, coherent_probes.py, transformations.py, independent_ast.ml, and their JSON results. The old harnesses often exit 0 after recording failures. Do not treat that exit as a passing test.

## 2. Retain verified physical facts; regenerate clean artifacts

Regenerate the physical manifest and syntactic inventory from pinned Git with compiler-libs. Do not reuse the full R8 JSON as an input to semantic analysis. Regeneration is small and removes R8's unverified binding IDs, partitions, support set, invented virtual hosts, and semantic metadata.

The verified R8 originals remain immutable comparison evidence:

- out/census.json SHA-256 b3f7c4b4047672059d16a4bbcd7c0e174775695f600fb908dc2bd7e8368a3049
- out/scope.json SHA-256 aa9542d8340c953a99279dc676ea4c72b72c8e3825c188176062961049c3351b

Only scope.rows and the physical application (host,start,end) multiset were independently verified. The old supporting_files, binding, callee-resolution, structural-path, partition, and virtual-host fields were not accepted. Do not claim their hashes establish their correctness.

Selection:

- Every tracked file under src/karda/, test/karda/, and examples/karda/.
- Every tracked examples/family/contracts/*/karda/ file.
- docs/family-site/karda.html.
- test/family/locked_fc01/family_vesting_claim.karda.

Require 206 distinct physical rows: 85 + 95 + 11 + 13 + 1 + 1. Each row contains repository path, Git mode, blob OID, bytes, SHA-256, and row_id = "karda:" + path. Obtain these from git ls-tree -rz and git cat-file/show at the pin. Check the archive bytes against the Git blobs. The sorted path array, serialized by json.dumps(paths,separators=(",",":")) without a newline, hashes to e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a.

Use OCaml 5.3.0 Parse.implementation/Parse.interface and Ast_iterator. Require 122 implementation and 36 interface parses, and precisely 38,208 physical Pexp_apply nodes. Check the exact span multiset against the independent traversal, not just the count. Regenerate callee and argument spans/labels from AST and cross-check them independently before accepting those new fields. Comments, attribute payload documentation, patterns, and host string contents are excluded from executable applications. Inventory API references and documentation separately.

Freeze two small new files, physical-scope.json and physical-applications.json, with a toolchain manifest and their new SHA-256 values. Semantic tools may read these caches only after checking their pin, source digests, and compiler version. A fresh-archive verification must independently regenerate and compare them. Freeze neither an unexplained caller count nor R8's semantic totals.

## 3. Mandatory architecture

Implement working stages with explicit schemas and proof edges. Empty modules containing only type declarations are not an implementation. Keep generation, proof checking, testing, and acceptance as separate commands.

Suggested package modules:

    dune_graph.ml
    ast_index.ml
    scope_graph.ml
    binding_flow.ml
    value_eval.ml
    product_flow.ml
    assertion_flow.ml
    host_flow.ml
    source_metadata.ml
    census.ml
    check_source_proofs.ml
    check_coverage.ml
    project_shared.py
    test_regressions.py
    test_mutations.py
    test_transformations.py
    Makefile

The checker must not import the generator's resolution/classification/evaluation implementation or trust a report's claimed proof result. Sharing an OCaml parser and serialization definitions is acceptable. Separate source-proof replay and obligation enumeration must establish correctness and completeness.

### Dune and scope graph

Parse pinned Dune S-expressions with the installed parser library, including includes and the constructs actually encountered. Account for libraries, public names, wrapped/private modules, explicit/default module ownership, executables/tests, library dependencies, copy_files/rules, generated modules, and relevant environment/dependency stanzas. The library cabol_karda/public cabol.karda and executable karda_main are different scopes. Resolve copied family_frozen_data/family_strict_json and generated CLI-path modules to their actual source/rule dependencies. Record unsupported Dune constructs as blocking analysis gaps.

Resolve OCaml identifiers by Dune unit ownership and lexical scope in source order: module aliases, nested/local modules, opens/local opens, includes/reexports, top-level and local value bindings, function parameters, and pattern bindings. A local value shadows a library value. Cabol_cardalog.Surface and Cabol_karda.Surface remain distinct. Bind public identities and product types to pinned interface declarations and their implementation/reexport chain. Preserve qualified type constructors, type aliases, argument labels, optionality, and function results.

Use source-backed signature and binding analysis on the relevant slice; do not claim to implement all OCaml typing. Existing _build CMTs are incomplete and are not authority. Do not run a heavyweight full frontend build to obtain them.

Maintain a reviewed sink-contract table keyed by resolved symbol identity and interface/source digests. Each entry declares source/product argument roles, result type, and route. Verify the registry independently against the pinned public/private boundary implementations. Derive wrapper roles from bodies and argument flow. No suffix such as compile_auto, prefix such as assert_, basename, or filename-stem matching may resolve a function or establish a source role. Include a test that removes a true registry entry and all its downstream evidence; the checker must still detect the lost source obligation.

Every physical application belongs to exactly one primary partition, with role edges where one call also produces a product. Assign ordinary_host_operation only after resolving it and proving it irrelevant to source/product/assertion provenance. Unresolved higher-order calls on a relevant flow are blockers, not ordinary operations. Traverse exported symbolic roots and all finite caller contexts so an uncalled public source parameter remains visible without inventing infinitely many instances.

### Binding, call, value, and source graph

Represent lexical bindings, formal parameters, actual applications, captured environments, partial applications, and call contexts explicitly. Values include exact bytes, scalar int/char/bool, tuples/records/constructors, finite lists, closures, source recipes, typed products, exact external parameters, and blocking unknowns.

Implement top-level/local aliases and shadowing; wrappers and returned closures; partial saturation; labels reordered by their formal identity; optional defaults and forwarding; resolved |> and @@ operators; let/match destructuring; finite List.map/iter/table applications used by these tests. Optional arguments must follow OCaml saturation semantics. Do not approximate them by positional zipping.

Evaluate the finite source-building slice, not arbitrary OCaml execution. Support compiler-decoded strings/raw strings, concatenation, String.concat, String.make, actual substring/replacement operations, actual Printf.sprintf formats, scalar parameters, and finite helper bodies encountered at the pin. Capture definitions separately from concrete instances. Include each input and operation in the recipe. Compile tiny closed, side-effect-free builder fixtures with OCaml as an independent byte oracle where useful; do not execute arbitrary discovered source or test suites.

Budget recursion/context expansion and record exact budget exhaustion as a blocking analyzer limitation. Do not silently truncate, collapse different arguments into one caller, or label a finite case external. Add missing bounded primitives only when a source-linked red fixture requires them.

A program is exact bytes with a content ID; a definition is a source-producing expression/function; an instance is a definition in a concrete call context; a consumer is the actual source/product-consuming application. Equal bytes may share a program object but must not merge distinct instances, consumers, or assertions.

Purpose and ABI require source-language syntax, resolved route configuration, or checked result/assertion metadata with a proof. Use the pinned language parser rules where available. Do not derive them from letters, filenames, test names, prefixes/suffixes, adjacent prose, or literal proximity. Intentionally malformed/empty sources may have an explicitly undefined purpose with a proof of why it is undefined. This is distinct from an unresolved analyzer query.

### Product and assertion graph

Model the container result of Narrowing.split separately from the split payload projected through Ok(Some value). Do the same for Script_argument and Family_policy.recognise. A result/option container is not its payload. Record constructor tests, projection patterns, exact types, producer identities, consumer arguments, and context. Reject missing producers, wrong result types, wrong constructor projections, and cycles. A projection may be a non-application AST node; never invent a Pexp_apply to provide a producer.

Build result/control-flow proofs through match, try, if, sequence, guards, short-circuit operators, exceptions, fail branches, and test/assertion wrappers. Attach each assertion to the exact input/result/artifact it observes. Propagate assertions from wrapper bodies into each call context. An assert_ spelling and a nearby string are not assertion semantics.

Separate statically expected outcomes, observed baseline measurements, and future replacement evidence. Distinguish successful parsing/splitting, source/check refusal, compile/lowering exception, produced artifact, runtime acceptance/rejection, and API/diagnostic assertions. A runtime-negative vector still requires a supported program and artifact. Absence of an observation is explicitly unobserved; it is not positive or asserted-refusal.

### File and virtual-host graph

Prove source-to-file-to-compiler dataflow: exact payload/recipe -> write call and target path -> compiler executable/argv -> input filename -> generated executable invocation, with Dune/Unix command context where supplied. Derive installed-client roots from this graph, never from a binding name, .ml-looking text, or string length.

For test/karda/test_installed_source_truth_client.ml, independently reconstruct the 7,085-byte client payload and parse it as OCaml. Require all 93 actual application nodes and the nine relevant Surface/Narrowing/Script_argument calls. Preserve parent recipe/definition identity, payload hash, virtual byte spans, and a mapping to the original literal/assembly.

The narrowing_bad and script_argument_bad inputs must replay to 103 and 99 bytes, respectively, without a final newline. Their split calls must have the expected success path Ok(Some split), with Error and Ok None failing. Their compile calls must have the expected Invalid_argument exception. Do not report a split refusal. The 17 R8 documentation/comment “clients” must not be virtual executable hosts.

Track file reads/writes/copies and CLI arguments through resolved functions and actual values. A port.karda mention does not create edges to every same-basename file. Supporting files form a source-proven Dune/module/data dependency closure separate from the 206 physical rows. A newly found consumer outside that denominator produces a controller-owned scope discrepancy and blocks completeness; do not silently add or omit it.

### IDs, gaps, and completeness

Use disjoint namespaces for physical rows, hosts, AST nodes, bindings, programs, definitions, call contexts, instances, consumers, products, assertions, and dependencies. Use full collision-checked hashes over canonical identities: source pin/host identity and AST structural identity for source nodes; bytes for programs; callee binding and ordered formal-to-actual values for contexts. Virtual identities include the parent definition/recipe and payload hash. Never include absolute temporary paths, clocks, iteration order, or mutable counters. consumer_id must not equal instance_id by construction.

Stable means deterministic for identical pinned input/tool schema, and traceable through a semantic transformation. Do not demand identical occurrence IDs after editing source; compare semantic graphs modulo changed administrative binding/call nodes.

An allowed open dependency needs an existing source occurrence, exact unavailable value or external decision, evidence that it is outside the finite pinned input closure, named owner/work order, affected consumers, and closure condition. Examples are an actual public API source parameter or an unsupplied external CLI/file input, after all pinned callers and Dune inputs have been checked. Pending measurements are measurement obligations, not missing source extraction. Do not call ordinary analysis work an external dependency.

Every R8 gap must receive a source-based disposition: resolved into real graph records; proved irrelevant; or a precise allowed external dependency. Finite builders, known aliases, virtual callers, missing purposes/assertions/producers, unsupported evaluator operations, unresolved local scopes, and exhausted budgets remain blocking analysis gaps. Also detect omissions that R8 never put in its gaps list. A complete candidate has zero blocking analysis gaps and zero unexplained scope discrepancies, not merely a zero in a counts object.

## 4. Red tests before implementation

Milestone 1 must land executable, failing characterization tests before replacement semantics. Tests use pinned source and independent byte/AST/control-flow expectations, not the dirty ledger or R8 labels. Retain the failed logs. In a test-only adapter, demonstrate the same tests detect R8's defects; a missing R8 record is a failure, not N/A.

Required source regressions:

- Locked FC01 fixture and FC01 claim/port purpose; refund metadata. Resolve from actual sources/routes, not R8.
- Paired direct-call hosts differing only by the preceding comment "(* r a s *)": exact same source, purpose, and expected outcome. Diagnostic/comment changes cannot create a program/assertion.
- test/karda/test_karda.ml calls at 5330, 5341, 5351, and 5370: exact MODE concatenations and local source.
- test_gen3_aliases_control.ml: finite well_typed_unsupported and unknown_paid_rhs flows.
- test_gen5_nested_mint.ml: compile_mint_and_eval callers at 183/190/197, source call at 172, and assertions at 174–178.
- test_gen7_purposes.ml: String.make 64 '1' and actual finite purpose builders.
- test_gen10_context_purpose.ml: tautology/prefixed tautology at 413/421–422 and assert_unknown_purpose callers at 439/441/443, including "purpose: wat\n", fc00, and fc05.
- test_gen11_bounded_horn.ml: named_locked_source definition near 101, concrete call near 339, Family_policy.recognise near 257, compilation near 289, actual secret digest, products, and assertions.
- test/karda/clients/ox_fl_w2_compile_located_client.ml: exact empty string, TABLE t newline, direct split inputs, and finite ok_src/indented_sa/mode_src bindings.
- Installed client extraction, 93 applications/nine relevant calls, exact 103/99 bytes, successful splits and compile exceptions.
- Dune ownership/private/reexport/copy/generated-rule cases; local compile_auto identity and Cabol_cardalog.Surface must not resolve to Karda.
- Same-basename path comments create no dependency; actual write/read/argv paths do.
- A gap-free deletion of required definitions/applications/consumers/assertions/dependencies must fail.

Use actual pinned AST spans in executable assertions; the line references above are navigation aids only.

Positive transformations must run transformed source through the analyzer and checker. Compare exact bytes, resolved sink/configuration, purpose, expected assertion/control-flow relation, product types/projections, and multiplicity/context, modulo transparent wrapper/alias nodes. A command exit or a printed canary is insufficient.

Include direct/module alias/value alias/local binding/partial/pipeline/@@/wrapper/ordered labels/reordered labels/literal concat/String.concat/Printf/parameterized builder/optional default/no preceding text/preceding comment. Include String.make as its own exact-byte case. Add alpha-renaming, local opens/includes, nested shadowing, optional forwarding supplied/omitted, finite table iteration, two callers with different bytes, and result/option projection equivalents. Pair transformations with semantic negatives: change one builder input, select the other module, supply a different optional value, reverse an assertion branch, remove the observed-result dependency, or change a virtual write target. Negative transformations must change the corresponding semantic graph or be rejected as invalid.

All 22 previously accepted coherent attacks are mandatory R9 rejection tests:

1. r7-fabricated-file-bytes
2. r7-fabricated-definition-and-linked-bytes
3. r7-invented-line1-assertion
4. r7-remove-definitions-fabricated-literal-proofs
5. r7-false-positive-to-refusal
6. r7-remove-consumers-and-assertion-links
7. r7-remove-open-dependencies (R8 variant deletes all blocking gaps)
8. r7-copy-one-row-206-times
9. new-remove-all-ast-applications
10. new-remove-dependencies-support-file-edges
11. new-invent-support-file
12. new-scope-product-types-and-projection
13. new-optional-default-wrapper-argument
14. new-assertion-failure-branch-reversed
15. new-duplicate-physical-host
16. new-invented-virtual-bytes
17. new-false-program-purpose
18. new-dependency-wrong-owner-known-sink
19. r7-invented-nested-callee-canonical-route-retained
20. r7-false-gen11-purpose-filled-missing-instance
21. coherent-byte-mutation
22. coherent-application-deletion

Port each attack to R9's schema and update all corresponding hashes, content IDs, counts, references, and links. Mutations must remain well-formed so rejection is for the relevant source/proof violation, not an obsolete R8 field or a broken internal checksum. Retain the unrefined nested-callee and complete-instance-deletion variants that R8 already rejected, for 24 historical executed variants total. Do not mark GEN11 N/A because a baseline instance is missing.

Add independent attacks: registry-entry deletion with all downstream records removed; duplicate-byte callers collapsed to one; alias changed to another Dune library while retaining canonical sink text; optional forwarding changed in the proof; Ok/Error or Some/None projection swapped; virtual compile argv redirected; source-dependent assertion replaced with an unrelated passing assertion; public formal parameter mislabeled as a finite source; real finite source mislabeled external; whole independent host subtree deleted; and report verification that rewrites its input. Each must be rejected against unchanged trusted source, with a source-specific reason. Include well-formed positive certificates to show the checker is not rejecting everything.

## 5. Independent checker and exact shared projection

The R9 checker reads the immutable supplied artifact and trusted source pin. It independently verifies source manifest equality, AST coverage, Dune/scope resolution certificates, source recipes, virtual host derivation, product/assertion proofs, exact dependencies/owners, IDs, and complete root/call obligation coverage. Rehashing fabricated bytes is not proof. Checking only supplied nodes is not completeness. Omission must be detected from source obligations and the trusted sink contracts.

The verify target must have no generate dependency and must not regenerate, repair, or rewrite any report it validates. Hash its inputs before/after and fail on changes. Tests may generate separate fixtures in a distinct test-output directory. The acceptance report must name the exact supplied artifact hashes.

Pin the accepted shared checker:

    scripts/test/family/check_locked_surface_migration_ledger.py
    SHA-256 5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d

Its 47 tests are a compatibility gate. A later controller-approved checker pin requires explicit recording and re-running the gate.

Implement an adapter, a documented field mapping, and semantic round-trip tests. For representable records, map Karda physical row IDs unchanged; source content/instances to local embedded-program IDs and exact bidirectional consumer links; source consumers to program/assembly resolutions; exact external boundaries to external or declared open resolutions; classifications only to component/diagnostic/output/path/API; and outcomes only with proven meanings. Preserve route, source evidence, compatibility, exact bytes, and assertion/phase links.

Construct the sink-registry hash over the exact canonical reconciliation manifest expected by the shared checker. Do not substitute application IDs for physical manifest row IDs. Preserve typed-product producer occurrence IDs independently from those row IDs. Keep each product's container/payload distinction and R9 projection proofs.

Shared assemblies accept only their actual replay operations and semantics. In particular, Python-style sprintf replay is not a general OCaml Printf oracle. Project a recipe only when its bytes and semantics match; otherwise link the independently proven exact program and retain its richer R9 recipe through a checked source-evidence mapping. Do not relabel a source or product as external to bypass an unsupported projection.

Known compatibility limits must be exercised as red fixtures in milestone 1:

- The shared reconciliation outcome enum has no unobserved status.
- source-negative reconciliation requires diagnostic/no-artifact replacement_evidence even in generic Stage 0 reconciliation. Static expected refusal is not a replacement receipt.
- Full embedded-program audit rejects bytes <= 0, although the located client intentionally passes an empty source. Shared assembly components/results also require positive lengths.
- CardaLog authority validation uses a CardaLog-specific manifest/row contract. Renaming Karda rows to CardaLog, monkeypatching authority pins, or feeding a lossy schema to that path is not Karda qualification.
- Generic row reconciliation alone does not enforce the full producer/type/cycle authority graph. Do not claim its successful call proves that graph.

Produce a small controller-owned compatibility request containing these source-backed fixtures, exact current diagnostics, and the smallest required schema/API adjustments. Luna must not edit the shared checker. Continue independent Karda semantic work while this request is pending. An exact projection is a hard final prerequisite: either all fields are represented honestly and checked through the accepted applicable APIs, or the package remains PARTIAL with projection blocked. Do not fabricate positive status, replacement evidence, nonempty bytes, or producer applications to make it pass.

Run the existing 47 tests and paired probes for null embedded-program registries in Stage 0/final, allowed Stage 0 open dependencies versus final rejection, valid produced/acyclic product chains, missing producer, mismatched producer result type, cycle, and malformed fields. The shared final check must reject incomplete Stage 0 obligations; a passing final migration audit is not required or claimed for this census.

## 6. Staged deliverables and commands

All paths below are inside the new package. Set R9 to its actual absolute path, REPO to the controller repo, and PIN to the immutable source pin. Supply a self-documenting Makefile with these exact public targets. Variables must not change the pinned authority silently.

Milestone 1 — red suite and compatibility boundary.

- Deliver source-linked fixtures, historical attack adapters, semantic comparison rules, source-only authority manifest, and shared compatibility request.
- Run the tests against preserved R8 without changing it; retain actual red assertions. Implement the R9 harness so failures exit nonzero.
- Deliver test list/status and intended proof fields before semantic implementation.

    timeout 120 make -C "$R9" characterize-r8 R8=/tmp/cabol-karda-stage0-r8.YO3Jzf REVIEW=/tmp/karda-r8-astra-review.evDf6S
    timeout 60 make -C "$R9" test-shared-boundary REPO="$REPO"

These are characterization commands; expected failures are retained as red evidence, never counted as R9 acceptance.

Milestone 2 — independent physical inventory and real scope/binding resolver.

- Deliver the two newly frozen physical files, Dune/module graph, source index, scope certificates, and independent coverage/resolution checker.
- Pass module-collision/shadowing/alias/copy/generated-context positives and negatives.
- Independent Astra checkpoint before broad value evaluation.

    timeout 120 make -C "$R9" build
    timeout 90 make -C "$R9" prepare-source REPO="$REPO" PIN="$PIN"
    timeout 90 make -C "$R9" freeze-physical SOURCE_ROOT="$R9/source"
    timeout 120 make -C "$R9" test-physical test-scope

Milestone 3 — exact finite source and call-context flow.

- Deliver active evaluator/call graph, definitions/instances/recipes, finite GEN/MODE/located fixtures, and their proofs.
- Pass all source-preserving transformations and distinguish all changed-input negatives.
- Enumerate remaining relevant analysis constructs and gaps before proceeding.

    timeout 180 make -C "$R9" test-value-flow test-builders test-transformations
    timeout 240 make -C "$R9" generate-sources SOURCE_ROOT="$R9/source"

Milestone 4 — products, assertions, virtual hosts, and dependency closure.

- Deliver exact installed-client graph, product/projection graph, assertion/control-flow graph, true support closure, and source-based gap dispositions.
- All previously known finite omissions must now be resolved. No arbitrary count target such as R8's 55 instances.
- Independent Astra checkpoint before declaring the full census semantic graph sound.

    timeout 180 make -C "$R9" test-products test-assertions test-virtual-hosts test-dependencies
    timeout 240 make -C "$R9" generate SOURCE_ROOT="$R9/source" OUT="$R9/out"

Milestone 5 — proof checker, attack suite, and applicable shared adapter.

- Deliver immutable verify path and no-omission checker; all 24 historical variants and new attacks.
- Supply exact projection and semantic round-trip tests against the accepted shared checker. If controller compatibility work is pending, retain this as a blocked prerequisite.

    timeout 240 make -C "$R9" test-regressions test-mutations
    timeout 120 make -C "$R9" project-shared REPO="$REPO" REPORT="$R9/out/census.json"
    timeout 120 make -C "$R9" test-shared REPO="$REPO"
    timeout 180 make -C "$R9" verify SOURCE_ROOT="$R9/source" REPORT="$R9/out/census.json"

Milestone 6 — deterministic sealed candidate.

- Extract two fresh archives with different absolute paths. Delete the ledger in one and replace it with invalid content in the other. Neither generation nor verification may read it. For stronger proof, let production tools access only the pinned manifest/dependency closure; report every file they actually open.
- Generate both artifacts with a clean build/cache and compare canonical bytes and hashes. Verify each supplied report independently. Reject unexplained file access, output drift, parse failures, and unsupported scope/configuration.
- Run all gates once sequentially, without heavyweight frontend builds. Publish a immutable candidate manifest binding source pin, tool sources, physical artifacts, census, shared projection, toolchain, exact commands, exit statuses, and test evidence. Candidate hashes are verified again after review snapshot creation.
- Fresh Astra accepts or rejects the exact sealed package; Luna cannot self-accept it.

    timeout 600 make -C "$R9" test-reproducibility REPO="$REPO" PIN="$PIN"
    timeout 600 make -C "$R9" acceptance REPORT="$R9/out/census.json"
    timeout 60 make -C "$R9" seal REPORT="$R9/out/census.json"

Every target must bound its subprocesses too: parsing normally 10 seconds per host, small OCaml fixture execution 10 seconds, validator/mutant calls 60 seconds. Use installed Nix tools; if missing, record the exact dependency and use the project Nix shell rather than ad-hoc pip/npm installation. Do not download a different parser or run a full Dune/Lean/frontend test build. Targets may be run within the existing Nix shell or with nix develop -c when needed. Keep every log; no tail-only sink.

## 7. Acceptance and hard stops

The complete package requires all of:

- Exact 206-row scope and all 38,208 physical applications independently checked; complete additional virtual-host inventory.
- No heuristic semantic resolution, fabricated applications, missing finite sources, or false purpose/outcome records.
- Closed source/call/product/assertion/dependency graph with every relevant symbolic/concrete context represented; zero blocking analysis gaps and zero unexplained scope changes.
- All required real-source regressions and semantic positive/negative transformations pass.
- Every historical and independent coherent false-evidence/deletion mutation is rejected against trusted source, even after hashes/links/counts are made consistent.
- Honest exact shared projection and all applicable shared gates pass; valid producer graphs pass and invalid producer/type/cycle graphs fail.
- Independent fresh archives produce identical portable artifacts, and verification leaves all supplied artifacts unchanged.
- Candidate manifest and evidence are sealed; fresh independent Astra review accepts the exact hashes.

Stop the current milestone and report PARTIAL if source/tool pins drift; required input is absent; a source parse/scope construct cannot be supported within the tranche; a known finite flow remains unresolved; a required record is missing; any coherent mutation is accepted; a semantic positive is lost or mislabeled; validation rewrites the report; the projection needs a forbidden lie or unapproved checker change; a required test is skipped; a command exceeds its bound; or an independent checkpoint rejects.

On stop, retain the package and provide: last passing milestone, exact failed command and diagnostic, minimal source/AST reproduction, unresolved obligations with owners, artifact hashes, and the next bounded action. Do not print "complete", "accepted", "all gates passed", or a global ok:true. A report may truthfully say "physical inventory verified; semantic census partial". A smaller passing milestone is progress, not Stage 0 completion.

Non-goals: frontend migration or API changes; ledger integration/rewrites; source retirement or reclassification; backend/runtime semantic changes; full OCaml typechecking/interpreting arbitrary effects; deriving all possible values of public parameters; accepting R8's gap count; obtaining final replacement receipts by assertion; proving runtime outcomes without execution evidence; broad compiler/test builds; and changing the immutable 206-row denominator without controller review.
