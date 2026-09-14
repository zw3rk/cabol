**WORK ORDER: CARDALOG-STAGE0-CENSUS-R7**

Produce a source-derived CardaLog census with explicit binding, call, assembly, assertion and typed-product provenance. Supply an independently implemented checker that rejects invented evidence. Unresolved analysis must remain visible as an owned dependency.

**Owner:** persistent CardaLog Luna lane, `gpt-5.6-luna`.  
**Review:** fresh `gpt-6-astra`, high or xhigh.  
**Census commit:** `e6827f7ef3aca40b685f08f7de10c36af280540e`.  
**Controller checkout observed:** `integration/four-language-completion-20260908`, HEAD `26b47ab0867e1fd3a09dcbc83dd5f6abbc693501`.

1. **Authority, isolation and deliverables**

   Read the active goal, Phase 8 authority, applicable agent instructions, and these preserved findings:

   - `lode/critical-review/cardalog-stage0-census-r5-astra-2026-09-15/REVIEW.md`
   - `lode/critical-review/cardalog-stage0-census-r6-astra-2026-09-15/REVIEW.md`

   R6’s manifest SHA-256 is `fc9c91311f531fee5e5d6a2e13c8ba8c9d8556fbacf1980e771d7c850977c869`. R5/R6 are regression evidence only. Their reports, seeds, classifications, assemblies, occurrence lists and transformation scripts must not be generator or checker inputs.

   Work from the existing task-qualified CardaLog worktree. Write only to a newly created scratch package directory. Preserve earlier packages. Do not edit repository files, run frontend builds, modify the ledger, or push.

   Deliver a self-documenting Makefile, analyzer, independent checker, adversarial tests, source/API manifests, generated report, explicit dependencies, reproducibility logs and a package hash manifest. Split implementation files before they become difficult to review; target fewer than 1,000 lines each. The controller owns later harness and Makefile integration.

2. **Build the denominator directly from Git**

   Read `git ls-tree -rz --full-tree` at the census commit. Select blobs under:

   ```text
   src/cardalog/
   test/cardalog/
   examples/cardalog/
   examples/family/contracts/*/cardalog/
   docs/family-site/cardalog.html
   test/family/locked_fc01/family_vesting_claim.clog
   ```

   Match path components exactly. Do not obtain paths from a candidate report or migration ledger.

   This selector independently yields:

   | Group | Files |
   |---|---:|
   | `src/cardalog/` | 72 |
   | `test/cardalog/` | 63 |
   | `examples/cardalog/` | 19 |
   | Family CardaLog directories | 15 |
   | Two explicit paths | 2 |
   | **Total** | **171** |

   The total contains 97 `.ml`, 27 `.mli`, 40 `.clog`, four Markdown files, one HTML file and two Dune files.

   SHA-256 of sorted UTF-8 paths, separated by newlines with a final newline:

   ```text
   1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e
   ```

   Retain mode, Git blob ID, byte count and SHA-256 for every file. Read bytes through Git objects. The checker must reconstruct and compare this denominator independently.

   Keep the shared README review separate from these 171 rows. Record additional referenced Git dependencies in a distinct dependency manifest; do not silently change the denominator or claim closure of controller-owned shared consumers.

3. **Use the installed OCaml parser and inventory actual forms**

   The current Nix shell provides OCaml **5.3.0**, findlib, `compiler-libs.common`, Yojson **2.2.2**, Zarith **1.14**, Str and ppxlib **0.33.0**. Use compiler-libs `Parse.implementation`, `Parse.interface` and `Ast_iterator`. No new package installation or flake change is needed.

   All 124 selected OCaml files parsed successfully with:

   ```sh
   ocamlc -dparsetree -stop-after parsing FILE
   ```

   Use OCaml 5.3’s actual `Pexp_function` representation, including parameter lists and `Pfunction_cases`. Do not assume the older unary-function AST.

   The pinned corpus contains:

   - Top-level aliases and opens; local modules and local opens; includes and functor applications.
   - Curried functions, returned functions, optional and labelled parameters, function cases, guards, pipelines, let-operators and exception handlers.
   - Tuple, record, constructor, constrained, alias, wildcard, or-pattern and exception patterns.
   - OUnit callbacks, partially applied callbacks, list traversal, source builders, mutable operations and loops.

   Produce a machine-readable form inventory with source spans. Every unsupported form affecting a consumer must create a dependency. An exhaustive AST walk must still visit its descendants.

   Existing `_build` or `.cmt` files are not pinned evidence. Typedtree data may supplement the report only after its source and build provenance are verified.

4. **Separate static coverage from consuming calls**

   Implement two distinct records:

   - **Static sites:** an unconditional inventory of application nodes, argument expressions, lexical scope and resolved or unresolved callees. Include definitions, guards, callbacks and branches regardless of whether execution is established.
   - **Call instances:** saturated applications or scheduled callbacks with explicit argument bindings and call-chain evidence.

   An unapplied closure has a static site but no invented invocation. A registered OUnit callback has a scheduling edge from its registration node; the remaining test-context parameter is symbolic.

   Derive module and API identities from pinned Dune ownership, `.mli` declarations and implementation bindings. Resolve aliases, local modules, opens and wrappers by lexical identity. An unqualified local `compile_surface` must retain its local binding.

   Include at least these distinct contracts:

   | Consumer | Input kind |
   |---|---|
   | `Syntax.parse`, `Syntax.parse_string` | Source bytes |
   | `Surface.parse`, `Surface.compile`, `Surface.compile_with_context` | Source bytes |
   | `Surface.resolve` and related resolvers | Parsed Surface product |
   | `Checked.check_program`, `check_declarative_program` | `Syntax.program` |
   | `Planner.plan_source` | Source bytes |
   | `Planner.plan`, `Planner.analyze` | `Checked.program` |
   | `Cardano_relations.analyze_source` | Source bytes |
   | `Bounded_auth_plan.build`, `build_structured` | Source bytes |
   | Tooling file-compilation routes | File argument with source provenance |
   | CPS compilers and reference evaluators | Their declared plan/artifact products |

   Determine source arguments by **formal parameter identity**, including labels and optional forwarding. Do not use an index in the supplied argument list that shifts when optional arguments appear.

   Reconcile all relevant static sites with call instances, parametric API contracts, proved non-source uses, or explicit gaps. Do not silently suppress unresolved sites.

5. **Implement a conservative binding and value model**

   Use immutable lexical environments keyed by declaration identity. Support closures, argument application, constants, tuples, records, lists, constructors, symbolic results, typed products and unknown values carrying reasons.

   Required rules:

   - Every new binder shadows the outer binder, including when its value is unknown.
   - Bind all variables in nested patterns. If destructuring is unresolved, bind those variables to unknown values.
   - Wildcards consume arguments without creating bindings.
   - Preserve scope through constraints, aliases, match cases and exception cases.
   - Respect simultaneous nonrecursive `let … and …` bindings.
   - Unknown guards must not become false. Retain feasible alternatives or an explicit gap.
   - Traverse and account for consumers inside guards.
   - Apply curried and returned closures correctly. Track optional defaults and forwarded optional arguments.
   - Resolve `|>` and `@@` through their bindings. Respect operator shadowing.
   - Treat local `String`, `Printf`, `read_file` and similarly named functions according to their definitions.

   Model standard primitives only after binding resolution establishes their identity. Parse integers semantically with Zarith; `%d` applied to `0x10` must yield `16`.

   Do not execute arbitrary analyzed OCaml code. Recursion, effects or unresolved modules beyond the supported subset must produce explicit dependencies. Make analysis limits deterministic and recorded; exceeding a limit must never yield an exact value.

6. **Prove source bytes and assembly edges**

   Start from decoded OCaml string constants and pinned source blobs. Follow actual definitions and applications.

   Cover the builders present in the corpus:

   - Concatenation and `String.concat`.
   - `Printf.sprintf`, including checked integer and string formatting.
   - `List.map`, partial callbacks, append and finite list construction.
   - Local replacement functions and their actual search/replacement semantics.
   - Canonical FC01/FC03/FC05 sources.
   - `Fc03_fixture_plan.source_for`, its encoded signer facts and thresholds.
   - `render_auth_source` and `render_single_allow_hex`.
   - FC05/FC06 mutation and reordering tests.
   - Temporary-source helpers and file-based CLI consumers.

   Every exact assembly must retain a replayable derivation from source-origin nodes. Every consumer link must follow the value actually passed to that application.

   Forbidden shortcuts include nearest preceding parser, nearest consumer, matching result hash, first same-hash record, or replacing an unsupported assembly with its asserted result as a literal.

   A literal recipe is valid only when the source expression itself is that literal. Assembly replay must verify operation, operands, order, bindings, result bytes and consuming argument.

   File reads must use a virtual view of verified Git blobs. Unlisted files, environment-selected files and paths outside that manifest remain unresolved. Normalize paths by components; reject traversal outside the virtual root. A lexical prefix check is insufficient.

   Temporary files written by analyzed helpers may be represented by a virtual write/read provenance edge. Do not read live temporary files to discover their contents.

7. **Derive expectations from assertions and control flow**

   Preserve separate facts for:

   - Source bytes and completeness.
   - Consumer route and stage.
   - Assertions about that consumer’s result.
   - Measured outcomes, when separately supplied.
   - Migration disposition and its authority.

   Do not classify from helper names, test names, diagnostic prose or source hashes.

   Track the consumed result into assertions and branches. For example:

   - `Ok _ -> assert_failure` establishes a required refusal.
   - `None -> assert_failure` on `out.artifacts` establishes required compilation.
   - `assert_not_shape` establishes only the absence of one diagnostic.
   - Runtime failure asserted on a compiled artifact remains runtime coverage for a supported program.
   - A test allowing both compilation and refusal requires a conditional expectation or an unresolved baseline outcome.

   Apply these rules to `parse_err`, resolver refusals, `source_error`, `assert_not_shape`, `assert_arts`, C7 helpers, H11 helpers and local wrappers.

   Do not mark an assertion-derived outcome as measured. Do not turn parser acceptance into compilation support.

   If classification is unresolved, retain the exact source and consumer in the evidence report with an owned gap. The migration export must not invent a permitted disposition merely to satisfy the existing schema.

   `approved-removal` requires a separate explicit approval record. The Phase 8 syntax lock is not a blanket removal approval.

8. **Give typed products real producers**

   Distinguish nominal types such as `Syntax.program`, `Syntax.statement`, `Checked.program`, `Surface.program`, `Planner.t`, `Cardano_relations.t` and individual plan/artifact types.

   Each product must have an actual producer or constructor derivation. Track result unwrapping, bindings, list construction, record construction and product composition.

   Mandatory examples:

   - At `test_checked.ml:253`, `[ declaration; query ]` combines the declaration parsed in that test with explicit constructors at lines 227–252. Preserve both derivations.
   - At `test_ox_h11_prolog_nongoals.ml:485`, `Planner.analyze checked` consumes the `Checked.program` produced by the preceding checked call in that control-flow branch.

   Unknown product provenance is a **product dependency**, not an external source string. Reject the type label `parsed-or-checked-ast`.

9. **Use stable identities and coherent reconciliation**

   Derive origin IDs from the census commit, repository-relative path, byte range, AST node kind and structural child position. Bindings receive declaration IDs. Call-instance IDs additionally identify their root registration/application and binding derivation.

   Do not include scratch directory names, traversal counters or helper spelling as identity substitutes. Same-line calls must remain distinct. Equal source bytes may share a content hash; their origins, consumers and expectations remain separate.

   Generate all nested views from the same validated graph:

   - Row consumer lists.
   - Source and assembly records.
   - Typed products.
   - Call instances.
   - Dependencies and summary counts.

   Separate **inventory coverage** from **provenance closure**. Complete enumeration with owned gaps may be reported as such. `zero-gap` is permitted only when the relevant gap set is empty.

   Reserve `external-input-contract` for a real API input boundary. Unresolved in-repository computation is never “external.”

   Derive owning executables from pinned Dune declarations. Shared helper modules may have multiple owning tests. Never default unrelated dependencies to `test_cardalog.exe`.

10. **Build an independent checker and strict regression suite**

   The checker must not import the analyzer’s resolver, evaluator, classification code or generated registry as authority. It may share serialization definitions and use the same compiler parser.

   Independently reconstruct the Git denominator and AST origins. Check lexical references, argument bindings, API signatures, producer types, derivation edges, assembly replay, assertion evidence and nested reconciliation. Unknown operations, unresolved references, cycles and incompatible types must fail validation.

   Add paired tests for every R5/R6 defect. Required exact or conservative outcomes include:

   - Nested unknown shadowing never returns an outer constant.
   - Tuple, constrained and constructor patterns use their actual bound values.
   - Local primitive replacements return their local result.
   - Unmanifested and traversal reads remain unresolved.
   - Saturated returned functions, `function` cases, pipelines and guarded consumers are inventoried.
   - An unsaturated closure produces no invented call.
   - B05 partially applied OUnit callbacks retain their consuming sites.
   - `source_error` and resolver failures derive negative expectations.
   - `assert_not_shape` alone does not imply refusal.
   - GEN11’s alternative compilation/refusal test remains conditional.
   - The mixed AST construction and checked-program examples retain correct producers.
   - FC05 cancel mutations link to their actual FC05 test invocation.

   Independently mutated reports must fail when they:

   - Delete a host file, static site or callback instance.
   - Substitute a producer ID or producer type.
   - Cross-link an assembly to an unrelated call.
   - Invent a recipe operation, operand or result-only recipe.
   - Change a source hash or use unmanifested bytes.
   - Change assertion polarity or invent `approved-removal`.
   - Relabel a gap as external or retain `zero-gap` with dependencies.
   - Change an owning test command.
   - Break any nested/top-level correspondence.

   Test reordered inputs, different scratch roots and repeated execution. Deleting or poisoning R5/R6 files must not affect R7 output.

11. **Commands, gates and completion boundary**

   Create Make targets `help`, `build`, `manifest`, `inventory`, `analyze`, `verify`, `test`, `mutate`, `reproduce` and `check`. Each target must document its purpose and enforce subprocess timeouts.

   The analyzer build must include Zarith:

   ```sh
   ocamlfind ocamlc \
     -package compiler-libs.common,yojson,str,zarith \
     -linkpkg -o build/analyzer \
     model.ml provenance.ml analyzer.ml
   ```

   Build the checker separately from its own implementation. Record compiler and package versions. Do not omit a required library from the published reproduction command.

   From the controller checkout, the intended package commands are:

   ```sh
   R7_WORK="$(mktemp -d /tmp/cardalog-stage0-r7.XXXXXX)"
   ```

   After placing the package in that directory:

   ```sh
   timeout 90 nix develop -c make -C "$R7_WORK" build
   timeout 60 nix develop -c make -C "$R7_WORK" manifest
   timeout 120 nix develop -c make -C "$R7_WORK" inventory
   timeout 120 nix develop -c make -C "$R7_WORK" analyze
   timeout 120 nix develop -c make -C "$R7_WORK" verify
   timeout 180 nix develop -c make -C "$R7_WORK" test
   timeout 180 nix develop -c make -C "$R7_WORK" mutate
   timeout 300 nix develop -c make -C "$R7_WORK" reproduce
   ```

   Pass repository and census-pin settings explicitly through the Makefile. Individual adversarial probes receive five-second limits. Reproduction must start from Git in two fresh directories and produce byte-identical semantic reports.

   Acceptance requires:

   - The independent 171-file denominator and all 124 OCaml inputs.
   - Complete static coverage with no silently omitted consumer-bearing forms.
   - No false exact source, call, classification, product or assembly claims.
   - Explicit, correctly owned gaps where proof is unavailable.
   - Passing independent replay and all tamper-rejection tests.
   - No dependency on rejected reports or mutable output seeds.
   - A frozen package manifest and fresh Astra review.

   The controller may then dry-merge the export and run the existing ledger audits in candidate space. Those audits supplement the R7 checker.

   R7 does not implement CardaLog syntax, change compiler behavior, close conditional baseline outcomes without measurement, retire routes, approve removals or complete Stage 0 by declaration. Its principal risk is incomplete static interpretation; address that with visible dependencies and bounded follow-up work, never inferred evidence.
