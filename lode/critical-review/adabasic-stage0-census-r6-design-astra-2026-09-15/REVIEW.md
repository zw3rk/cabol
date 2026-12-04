**WORK ORDER — AdaBasic Stage 0 census R6**

Implement a source-derived census and a separate proof checker for AdaBasic. Replace the R5 extraction and classification approach. Deliver immutable, reproducible tooling, evidence and a ledger projection for independent Astra review.

The worker is Luna. Work only under `/tmp/adabasic-baseline-r6-work/`. Final candidate: `/tmp/adabasic-baseline-r6.json`. Preserve existing R5 inputs and evidence. Do not edit repository files, modify the shared checker, commit, push, or change frontend behavior.

Read the active goal, applicable project instructions, Phase 8 authority, preserved R5 review, and pinned sources. The R5 review supplies regression requirements; neither its report nor any earlier ledger is an analyzer or checker input.

Source pin:

```text
e6827f7ef3aca40b685f08f7de10c36af280540e
```

The user's 2026-09-16 AdaBasic revision supersedes the former locked spelling
stored at this historical source pin. The census must still record those pinned
bytes as an owned supported input, but it must not present them as the current
replacement target. The current normative block is in the Phase 8 HTML
authority: ordinary `VALIDATOR Claim`, `SPENDING CONTEXT Ctx`, and general typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. No compatibility route is required.

Shared-checker pin:

```text
commit: 4165d737020635cc9ba6d8843b897ef8ef87382a
path: scripts/test/family/check_locked_surface_migration_ledger.py
SHA-256: 5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d
```

The active goal is:

```text
lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal
```

Regression evidence is preserved at:

```text
lode/critical-review/adabasic-stage0-census-r5-astra-2026-09-15/REVIEW.md
/tmp/adabasic-r5-acceptance-4t1i527k/
```

**1. Establish the denominator independently.**

Derive paths from `git ls-tree -rz --name-only PIN`. Select precisely:

- `src/adabasic/**`
- `test/adabasic/**`
- `examples/adabasic/**`
- `examples/family/contracts/*/adabasic/**`
- `docs/family-site/adabasic.html`
- `test/family/locked_fc01/family_vesting_claim.abas`

At this pin, the result is **186 paths**: 111 `.ml`, 28 `.mli`, 33 `.abas`, four `.md`, one `.html`, seven `.txt`, and two extensionless Dune files. Recompute these facts; do not read an earlier path manifest.

Read every selected file with `git show PIN:PATH`. Record Git blob identity, SHA-256 and byte length. Reject missing paths, duplicates, extra owned rows, invalid encodings and identity drift.

Keep the 186 owned rows distinct from supplementary evidence dependencies. Resolve referenced backend, kernel, family fixture, build and module files from the same Git pin. Record those dependencies explicitly without silently expanding or shrinking the owned denominator.

Independently enumerate every relevant source expression, application, function declaration, binding pattern, module declaration and file-input edge. Do not constrain embedded-host, program, consumer or assembly counts to R5’s totals. Malformed and unterminated inputs count when passed as source.

**2. Use the installed OCaml parser and a bounded evaluator.**

Verified facilities are OCaml 5.3.0, `compiler-libs.common`, Dune 3.18.2, `ocamlfind`, `yojson` 2.2.2, `digestif` 1.3.0, `str`, `parsexp`, OUnit2 and QCheck. Use this environment through the repository’s Nix setup. Do not install a replacement parser or introduce handwritten hashing.

Use `Parse.implementation` and `Parse.interface`. Preserve exact byte locations and original bytes. `Pprintast` is suitable for diagnostics, not source extraction or identity.

Implement separate modules for:

- Git inputs and independent inventory;
- lexical scopes and module resolution;
- bounded source evaluation;
- calls and typed-product provenance;
- assertion contracts and route evidence;
- report serialization;
- independent checking;
- shared-ledger projection.

The analyzer and checker may share JSON types, hashing and compiler-libs parsing. They must not share source evaluation, binding-resolution results, outcome inference, closure decisions, or cached expected reports.

Resolve bindings through lexical environments. Cover tuple, record, constructor, alias, constrained and nested patterns; function cases and guards; simultaneous bindings; recursive bindings; local modules; module aliases; qualified names; opens and includes. Resolve names to declarations before recognizing primitives. A local `String`, `parse_error` or `compile_source` must not acquire standard behavior from its spelling.

Read Dune module ownership and `.mli` visibility. Distinguish installed `cabol.adabasic`, private implementation units, test-only `Basic_eval`, executable-only modules and external package interfaces. Do not identify every qualified alias as the canonical compiler.

Inventory all AST application nodes independently of source reachability. Then derive saturated calls, partial applications and callback invocations. Keep declarations, references, partial applications and executed/test-registered invocations separate. Preserve each occurrence even when the same qualified name appears repeatedly.

Support ordinary, curried, labelled and optional application; `|>` and `@@`; local wrapper functions; finite `List.iter`, `List.map` and fold callbacks; and registered OUnit test functions. A callback argument is not itself evidence that its body consumes every host source.

**3. Replay source construction exactly.**

Build a small, explicit abstract evaluator over the actual source-construction slice. It must support the forms present in the pinned corpus, including:

- OCaml ordinary and raw strings, escapes and continued lines;
- concatenation, lists, tuples and projections;
- `String.concat`, including empty separators and empty elements;
- string and integer parameters, labelled arguments and closed branches;
- `Printf.sprintf` formats actually present, with OCaml formatting semantics;
- required character/string operations and numeric conversion;
- finite collection operations;
- local source-builder functions and nested substitutions;
- `Str.global_replace` and its actual pattern construction.

Every operation records its originating AST node, ordered inputs, resolved primitive or function, argument bindings, result bytes and hashes. Retain intermediate values and distinct call instances. Equal output bytes may share a blob, but never erase different occurrences or provenance.

Do not implement `replace_once` from its name. The A4G helper calls `Str.global_replace`; its semantics replace every match. Do not evaluate arbitrary regexes as literal replacement unless their construction proves that interpretation.

The independent AST audit found **51 source `String.concat` expressions containing nonliteral elements**. Replay every actual concrete invocation represented by these expressions. The count is a regression check, not an allowlist. Cover additional source builders discovered by the AST inventory.

Required concrete regressions include:

| Pinned source | Required result |
|---|---|
| GEN1 `test_gen1_source_validator_names.ml:46–55` | Preserve `signer_hex`; 223 bytes, SHA-256 `1a59db7c1178dff8c990cf3fb7a11626b4bc1c62f27404b7bc69383059ba9039` |
| GEN7 `test_gen7_purposes.ml:39–46` | Instantiate both `~name` and `~purpose` for every actual call |
| `test_adabasic.ml:460–467` | Include `ForNoTerminal`; 65 bytes, SHA-256 `5e6e7b38a215b88eccc0da683c8a01212ae1d55a37c8b1436780142aee6f6d8d` |
| `test_adabasic.ml:433/435` | Source strings exclude following assertion labels |
| Parameterized enum, comparison, numeric-loop and signer builders | Apply actual arguments and formatting; no placeholders or dropped expressions |

Independently compile and execute isolated, pure OCaml construction slices for representative primitives and all distinct builder forms. Compare their emitted bytes with both implementations. Do not execute arbitrary test modules merely to discover their sources.

Parse Markdown fences and HTML code elements using their enclosing syntax. Preserve decoded program bytes and mappings to the original document. Labels, diagnostics, paths and output messages remain distinct values; substring matching must not promote them to programs.

**4. Treat installed clients as virtual OCaml hosts.**

Trace generated `.ml` content through its actual construction and write/build consumers. Parse the resulting bytes as a virtual OCaml file with their own digest, AST and scope.

For `test_installed_source_truth_client.ml`, retain the outer `{client|…|client}` source and both inner source literals. Record virtual byte spans and a validated mapping back to the tracked host. Do not assign both programs the whole outer string as their only location.

Resolve these actual flows independently:

- `accept_source` → canonical compilation;
- `accept_source` → `Surface.parse_and_compile`;
- `hostile_shared_paid_to` → canonical compilation and its refusal assertions.

The hostile program must not inherit the honest program’s Surface call. Comments at lines 115/127 and printed markers at 183/245 are not calls or source programs.

Apply the same virtual-host rule to any additional generated client found through the source/build inventory. Cycles, unavailable generated bytes and unsupported construction must produce located dependencies rather than silent omissions.

**5. Build explicit source, call and product graphs.**

Use separate identity namespaces:

| Entity | Identity basis |
|---|---|
| Owned row | `adabasic:<tracked-path>` |
| Physical host | Pin, path and blob identity |
| Virtual host | Parent host, generating expression and generation instance |
| AST occurrence | Host identity, byte span, node kind and structural child path |
| Binding | Declaration occurrence, scope and pattern projection |
| Call instance | Application occurrence, resolved callee and argument-instance identities |
| Program instance | Source-producing occurrence and invocation instance |
| Assembly | Construction occurrence and ordered evaluation proof |
| Typed product | Producer call, result constructor/projection and branch |
| Dependency | Affected occurrence, unresolved obligation and owner |

Use SHA-256 of versioned canonical identity tuples where compact identifiers are needed. Keep source hashes separate from occurrence IDs. Identical strings at different calls remain separate instances. All indexes must reference the exact declared IDs.

A typed product has one exact producer occurrence or explicit direct-construction proof. Record its type through pinned signatures and declarations, input products, success branch and result projection. Reject invented producer links, incompatible types, cycles, self-consumption and missing producers.

The A4G graph must distinguish:

```text
original source
  → parse at line 34
  → get_program() result
  → local program at line 39
  → Basic_check.check at line 47

local program
  → formatter at line 40
  → formatted source
  → parse at line 42
  → reparsed product
  → formatter at line 46
```

The checker consumes the original product. A nearby parse is not a substitute producer.

Inventory the formatter-produced source even if its bytes require replay through the pinned formatter. Either obtain exact bytes from that producer or retain an exact, owned replay dependency. Do not substitute the original source or claim formatter identity without proof.

Materialize A4G’s eight `live_source` inputs and its closed-body, other-parameter, alias and non-parameter transformations. Keep intermediate and final values separate. Link every final source to its actual parser/checker argument.

**6. Derive outcome contracts from control flow.**

Separate three kinds of evidence:

1. behavior required by a pinned test;
2. behavior proved by a specific source/implementation trace;
3. behavior observed by a retained command execution.

A static assertion is not an observed successful test run. An unexecuted stage is not accepted.

For each source-consuming call, track parser result, checker result, lowering result, diagnostics, artifacts, publication and runtime vectors separately. Resolve wrappers and formal arguments before interpreting branches, guards, boolean predicates, assertions, exception handlers or exit checks.

Preserve the actual logical condition. In particular, GEN2’s assertion that artifacts are absent **or** error diagnostics exist does not independently prove both facts. Source-word `ACCEPT`, `REJECT`, “failure”, filenames and helper names do not determine outcomes.

Required cases:

- parser refusals at `test_adabasic.ml:415/433/435/437`;
- `assert_for_error` inputs at `:460/470/482`;
- all mandatory-END-IF refusal cases and adjacent positive controls;
- installed hostile compilation: artifact absence and expected lowering diagnostics;
- both GEN2 canonical calls, including line 227;
- A4G’s eight parser refusals;
- A4G checker-positive `ordinary` and parser-positive UP TO 9;
- A4G parse-refusal versus checker-refusal transformations;
- GEN7 purpose-specific accepted compilation and unsupported-lowering diagnostics;
- runtime-rejecting vectors of successfully compiled programs.

Keep corpus disposition separate from current route outcome. A supported program requiring missing lowering remains a migration obligation. A runtime-negative vector does not convert its source into a retirement diagnostic. The former FC01 spelling at the pin remains a supported migration input even where the old parser refuses it; the revised HTML block is the replacement target.

For ambiguous intent or unobserved behavior, record an exact dependency. Do not invent a successful baseline, demote a supported positive, or claim replacement evidence from a baseline assertion.

**7. Prove purpose, ABI, routes and file inputs.**

Represent each validator independently. Record source-declared purpose, checked purpose, selected validator, actual entry ABI, parameter order, raw-context handling and result convention, with separate evidence for each.

Handle both the existing name-first validator declarations and the former purpose-first FC01 source present at the pin. Recognizing declared intent does not mean the pinned compiler accepts it. Retain those source bytes, declared Spending purpose, required datum/context contract, and the actual old-route limitation as baseline evidence. Keep the revised `VALIDATOR` / `SPENDING CONTEXT` / typed `DIM` target distinct; do not synthesize it into the pinned baseline or add a compatibility path.

`TARGET PlutusV3` alone is not an ABI proof. Trace relevant canonical, legacy Surface, specialized residual, context and public command paths. Do not select one route for every program in a host.

Parse Dune S-expressions and resolve test actions, `setenv`, `%{dep:…}`, `%{test}`, executable references, working directories and path composition. A1B’s three inputs and A4M’s five inputs are statically bound by pinned Dune and must resolve to their exact tracked files.

Normalize legitimate relative paths against their declared base before checking containment. Reject path escape, unexpected absolute paths and symlink escape. Do not classify every `..` segment as an attack: the pinned Dune actions legitimately reference sibling directories.

Distinguish source reads from diagnostic/output reads, artifact paths and existence checks. Resolve installed package ownership from Dune/public interfaces, not repository basename matches.

**8. Make the checker independent and correction-capable.**

The checker reads pinned Git bytes and the candidate proof graph. It independently reconstructs the relevant AST inventory, scopes, calls, source values and proof obligations. It must not import the analyzer, invoke it to produce an expected report, or compare whole-report equality.

Validate:

- exact path and occurrence coverage;
- every binding and argument substitution;
- complete assembly recipes and byte results;
- virtual-host contents and source mappings;
- source/call/product links and type compatibility;
- assertion polarity and stage separation;
- route, purpose, ABI and dependency evidence;
- uniqueness, reference closure, counts and index membership;
- agreement between proof graph and ledger projection.

Accept a source-supported correction with a valid proof. Also accept harmless serialization reordering and an alternative valid witness where the schema permits one. Reject unsupported extra facts even if their hashes are coherent.

Use reads-denied tests to prove that generator and checker do not require migration ledgers, earlier candidates, reviews or acceptance reports. Regression fixtures may contain independently established expected values; production discovery and classification must not contain filename/line-specific outcome tables.

**9. Define exact gaps and truthful shared integration.**

Every unresolved obligation needs:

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

Distinguish unavailable external input, unresolved call target, unsupported evaluator form, missing product type, unavailable tool execution and pending language support.

Known finite builders, installed-client sources, Dune-selected files and the named R5 failures may not remain analyzer gaps. Unsupported relevant syntax must fail the inventory-closure gate. A genuinely external value or pending product implementation may remain an exact Stage 0 dependency, with no claimed bytes or successful outcome.

The accepted shared checker does not express every rich provenance edge. Its CardaLog occurrence authority also hardcodes CardaLog ownership. Do not relabel AdaBasic occurrences as CardaLog, typed products as external sources, or unobserved outcomes as positive to pass it.

Deliver:

- the full checked provenance sidecar;
- complete 186-row shared-ledger projections;
- an explicit mapping from every projected fact to sidecar IDs;
- a dry-integration driver that first validates the sidecar and projection, then invokes the frozen shared checker.

Preserve stock row IDs and frozen source fields. Populate baseline evidence and exact opens truthfully. Do not manufacture replacement evidence to satisfy an optional reconciliation field.

Use generic reconciliation only where it faithfully represents the facts. For richer constructs, retain the checked sidecar and an explicit projection record. The dry driver must verify that no fact or obligation disappears during projection. The shared checker’s schema acceptance is not evidence that it independently checked the richer graph.

Dry integration must operate on a fresh source-derived shared-schema document, never the dirty migration ledger. Record exact checker revision, digest, invocation and errors.

**10. Implement paired adversarial tests before completion.**

Retain the seven earlier coherent attacks: reconciled program deletion, consumer deletion, invented dependency, empty outcome, invented preview, invented invocation/behavior and unrelated consumer expression.

Add mutations for:

- dropped or reordered assembly elements, separators and trailing newlines;
- changed builder arguments with recomputed bytes, hashes and IDs;
- nested-pattern shadowing and local primitive/module replacement;
- curried, partial, pipeline and callback applications;
- repeated qualified calls and fake calls inside comments/labels;
- swapped installed-client bindings or virtual-host mappings;
- assertion polarity, guards, exception flow and `or` versus `and`;
- original versus reparsed product substitution;
- wrong producer type, missing producer and provenance cycles;
- changed validator purpose, selected route or ABI parameter order;
- altered Dune environment bindings and path traversal;
- duplicate IDs, stale indexes and reconciled graph omissions;
- omitted, invented or misowned dependencies.

For document mutations, recompute every affected checksum and redundant index/count. Rejection must identify a source/proof violation, not stale serialization.

For source mutations, use isolated synthetic Git repositories or explicit fixture inputs. Regenerate valid evidence from the changed source and require acceptance. Keep the production pin immutable.

Include positive correction tests: correct installed refusal, exact GEN1 bytes, correct A4G producer selection and a changed assertion whose new valid evidence the checker accepts.

**11. Deliver reproducible commands and acceptance gates.**

Provide a self-documenting Makefile in the scratch tool directory. Implement this interface:

```bash
export REPO=/Users/angerman/Projects/zw3rk/cabol
export PIN=e6827f7ef3aca40b685f08f7de10c36af280540e
export R6=/tmp/adabasic-baseline-r6-work
export CHECKER_REV=4165d737020635cc9ba6d8843b897ef8ef87382a

make -C "$R6" build
make -C "$R6" inventory REPO="$REPO" PIN="$PIN"
make -C "$R6" test
make -C "$R6" generate REPO="$REPO" PIN="$PIN" OUT="$R6/run-a.json"
make -C "$R6" check REPO="$REPO" PIN="$PIN" CANDIDATE="$R6/run-a.json"
make -C "$R6" mutations
make -C "$R6" dry-integration \
  REPO="$REPO" PIN="$PIN" CHECKER_REV="$CHECKER_REV" \
  CANDIDATE="$R6/run-a.json"
make -C "$R6" determinism REPO="$REPO" PIN="$PIN"
make -C "$R6" no-oracle REPO="$REPO" PIN="$PIN"
make -C "$R6" freeze \
  CANDIDATE="$R6/run-a.json" OUT=/tmp/adabasic-baseline-r6.json
```

Use process-group wall-clock bounds: 120 seconds for tool build/inventory, 300 seconds per analysis/check, 30 seconds per isolated replay, and 1,800 seconds for a complete verification run. Log commands, exits, durations and tool identities. A timeout is an explicit incomplete result, never success.

Run two fresh generator processes with independent caches and output directories. Require byte-identical canonical reports. Keep execution receipts outside the deterministic report where timestamps or temporary paths would otherwise alter it.

Heavy frontend builds require controller scheduling, an isolated pinned source tree and `dune -j 1`. Do not run the full language corpus merely to test this analyzer. Where observations are needed but not run, retain exact measurement dependencies and leave `baseline_status` open.

Acceptance requires:

- independently matching 186-path denominator and bytes;
- no unexplained relevant AST, source, call or virtual-host omission;
- exact replay of all required finite source builders;
- all named R5 regressions resolved;
- complete, type-consistent source/call/product graphs;
- truthful assertion-versus-observation evidence;
- all strict paired mutations passing;
- successful independent checking and shared-ledger dry integration;
- deterministic fresh regeneration;
- no rejected-ledger/report oracle;
- immutable candidate/tool hashes and unchanged repository status;
- fresh Astra acceptance before controller integration.

Deliver the tools, Makefile, fixtures, raw inventory, report, provenance graph, ledger projection, projection map, dependency list, mutation results, deterministic receipts and command logs. Report remaining exact dependencies without claiming overall Stage 0 completion.

The principal risks are untyped-AST resolution across modules, finite callback expansion, OCaml formatting/regex semantics, virtual-source mappings, and shared-schema limitations. Bound these explicitly and test them. Non-goals are a general OCaml interpreter, frontend fixes, source migration, route retirement, shared-checker redesign, artifact regeneration, full corpus qualification and acceptance based on schema validation alone.
