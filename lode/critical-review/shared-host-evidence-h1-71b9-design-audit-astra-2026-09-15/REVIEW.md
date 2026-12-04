# H1 candidate 71b9dee1: read-only design audit and correction work order

**Do not accept H1 completion at `71b9dee1aaf41f14ae1ef404efc4cadb99f0a65c`. The canonical directory contains scaffolding, three useful source fixtures, and five test methods. It does not implement the frozen source/provenance contract. The earlier R3/R4 invalid contracts remain active.**

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915`. `git status --short` was empty and HEAD was the exact candidate above during inspection. Frozen authority: `/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-contract-design-e867bf07d-astra-2026-09-15/REVIEW.md`, SHA-256 `e0eac45eb43b4c5978c3e552b548798474c82802a6a6ac0124e8b18c27e58970`. Design references below use its section numbers.

This is a source-inspection audit. No tests, compiler controls, product generation, builds, lease acquisition, or repository edits were performed. A Python script parsed test source with `ast.parse` to count definitions and read fixture bytes to confirm the cited byte slices. It did not import or execute test modules. All pass/bypass statements below are deductions from the inspected code, not reports of executed attacks. The sole written deliverable is this external review.

## 1. Blocking findings and exact corrections

### A. The source predicate does not check the candidate

`h1_contract/source_oracle.py:4–9`: `check_source(authority, observations, cert, selection)` never reads `cert` or `observations`. It obtains the expected hash/span/text from `selection["fact"]`, reads an unpinned path from `authority[selection["source"]]`, compares that selection with the current bytes, and returns `True`. There is no reference, declaration, namespace, path, constructor, scope, environment, target, lookup proof, application, obligation, or nonselected-fact check. Supplying any candidate, including `None`, cannot affect its result. A caller may change source bytes and the supplied selection together.

Correction: implement the independent authority/control boundaries in section 2 below. Selection identifies an externally requested registered subject; it must not contain trusted expected semantic facts. Resolve that subject through the committed manifest. Check candidate facts against independently loaded pinned sources, reviewed decisions, and fresh compiler observations. Return `Accepted` or an exact `Rejected`, with selected subject and expected fact ID. Enforce the independently enumerated relevant fact inventory, including unselected declarations/views, so deletion and coherent duplicate-table forgery cannot bypass checks. Reject unlisted fixtures with `UNREGISTERED_FIXTURE`.

### B. The Dune certificate repeats the rejected invented identities

`h1_contract/dune_oracle.py:3–14` still hashes `SOURCE.encode()`, `b"host_evidence_fixture"`, and `b"library"`. These are path/name labels, not source bytes, a physical owning stanza, or a unit context. It attaches copy/generated/interface/installed-command assertions to `syntax/applications_and_metadata.ml` without physical derivations. Its envelope is `host-evidence-dune-v1`, incompatible with the required `host-evidence-h1-contract-v1`. It cannot pass the canonical `strict_contract` envelope check.

`check_dune` at lines 15–22 ignores `authority` and `observations`. It compares `cert["source"]` and seven fields to the caller's `selection`. It never checks `source_identity`, `unit`, `unit_identity`, `stanza`, `stanza_identity`, `support_input`, or `support_identity`. A matching caller-supplied selection makes false candidate assertions indistinguishable from true ones. Its `WRONG_UNIT_OWNER` branch compares source labels, not ownership edges. No physical output, support closure, command occurrence, generated input distinction, or compiler/import context is validated.

Correction: remove this invented constructor. Implement `make_honest_certificate(authority, observations, reviewed_witnesses)` over the canonical schema and the real Dune subjects below. `check_dune` must independently validate the candidate graph against pinned physical inputs and separately held fresh outputs. It must not call the certificate constructor or compare against a caller-provided expected certificate. Implement the finite source-addressed derivation replay from design §6, without executing candidate code/actions.

### C. The “strict” schema is an arbitrary-object envelope

`h1_contract/schema.py:26–42` checks the root fields, digest spelling, list shape, and records shaped as `{id, kind, data}`. Any string is accepted as `kind`; any nested dictionary is accepted as `data`. There are no table-specific variants, required physical-source facts, span checks, namespace enums, typed foreign keys, identity recomputation, graph integrity, or derivation-cycle checks. `test_schema.py:13–14` explicitly accepts a physical row containing only `repo_path`, then changes that path without relinking its ID. That is not an honest complete certificate or a valid one-fact identity mutation.

`load_contract_json` does reject duplicate JSON keys, but no canonical test calls it. `identities.py:3–5` provides a domain-prefixed canonical JSON hash helper; no typed identity recipe or caller uses it in this suite. `mutations.py:2–8` changes a top-level field to the string following `=`, compares only old top-level keys, and has no typed mutation specification, dependent-update closure, graph validation, or new-key exclusion. It cannot express the required semantic attacks. Both mutation functions are imported by a test but never called.

Correction: replace the generic `kind/data` escape hatch with the exact record tables and tagged variants in design §3/§6. Separate JSON decoding, structural/ID/reference validation, and semantics. Honest certificates and semantic negatives must both pass the first two stages. Keep malformed-schema/selection attacks in separate suites. Implement the identity and mutation rules in sections 3 and 6 below.

### D. The protocol leaks the answer and never authenticates transport or diagnostic identity

`h1_contract/checker_contract.py:7–12` calls `checker(authority, observations, case)`. The supplied case includes `positive` and the expected `code`. There is no serialized candidate, strict decode, explicit fixed selection, selected-subject existence check, or immutable-candidate check. `transports` is unused. Acceptance checks only the Python class; rejection checks only class/phase/code. `selected_subject`, `fact_id`, and `checked_obligations` are ignored.

A checker can pass by reading `case["positive"]` and `case["code"]` and returning invented subject/fact IDs. This is a direct consequence of the call signature and predicates, without any source or Dune validation. `test_checker_contract.py:6–9` only checks one accept-all and one reject-all adapter over two verdict dictionaries. There is no correct independent oracle adapter or correct rejecting product-shaped adapter.

Correction: keep expectation metadata private to the harness. Invoke the checker on serialized candidate input plus the same externally loaded authority, observations, and selection. Strictly decode and validate selected-subject presence before invocation. Require exact accepted subject/obligation set or exact rejected phase/code/subject/fact ID. Hash candidate bytes before and after every call. Exercise all transports and bad/good adapters in section 7 below.

### E. The five tests do not call either oracle

Static canonical inventory:

| Test file | Methods | What the inspected code actually checks |
|---|---:|---|
| `test_schema.py` | 2 | One permissive row/path mutation; three root-level malformed candidates. |
| `test_source_contract.py` | 2 | Type-check all three globbed `.ml` files; search producer output for four argument-label vector shapes. |
| `test_checker_contract.py` | 1 | Accept-all/reject-all fail the shallow verdict protocol. |
| Total | **5** | Static method count, not an executed test result. |

There are **zero calls** from these tests to `check_source`, `check_dune`, `load_contract_json`, `mutate_fact`, `assert_one_fact_change`, or `read_product_projection`. `dune_certificate` is imported but never called. There are **zero honest complete future certificates, zero source-oracle pairs, zero Dune-oracle pairs, zero registered semantic mutation pairs, zero product-gap test methods, and zero independent oracle adapter tests** in the canonical suite. These counts describe coverage established by source inspection; they are not assertions about the separate older suites.

`test_source_contract.py:7–11` uses `which ocamlc` without verifying the pinned version/binary and runs `-stop-after typing` directly against globbed source paths. It captures no Parsetree/Typedtree facts or environments, has no registered negative controls, and does not emit the required `.cmt/.cmti` observation mapping. Lines 12–22 read the product report as the only application evidence. The four vector membership assertions discard application identity/expression facts and cannot prove full exact vectors or metadata exclusion. The producer invocation at line 16 has no timeout. The useful three new sources may be retained, subject to the prescribed compiler controls; this audit does not certify they compile.

### F. Product gaps and execution modes are placeholders

`product_adapter.py:5–6` always raises one hard-coded future-schema gap without invoking or decoding the product, selecting its source, or checking ordinary H1 facts. `run.py:5–8` parses `--contracts` and `--product-gaps` then ignores both and runs the same five tests. It has no `--require-product`, gap enumeration, aggregate bound, old-suite integration, or exact command/result log. Existing Make gates do not invoke the canonical suite; a new Make target remains subject to the design's explicit Makefile ACL condition.

Correction: implement a read-only real product projection boundary. Only classify a gap after successful invocation, valid current schema, correct source selection, and ordinary source-fact checking. Implement distinct driver modes and integrate retained tests as specified in section 9. An H1 ordinary-fact failure is an H1 source-record gap, not a generic H2 context gap. Future-field schema rejection does not demonstrate provenance checking.

## 2. Required file/API boundary

Keep correction writes under `test/family/host_evidence/**`; no producer/checker/product-schema/lane changes, accepted-artifact rewrites, push, H2/H3 implementation, or new general resolver. Add only the named Make target if the controller grants that ACL. Preserve these candidate commits in history.

Implement these exact public functions, with typed records instead of unstructured expectations:

```python
load_authority(repo, pin, fixture_manifest) -> Authority
prepare_controls(authority, scratch) -> Observations
load_contract_json(raw_bytes) -> object
strict_contract(value) -> Certificate
check_source(authority, observations, cert, selection) -> CheckResult
check_dune(authority, observations, cert, selection) -> CheckResult
make_honest_certificate(authority, observations, reviewed_witnesses) -> Certificate
mutate_fact(cert, mutation_id) -> Certificate
assert_one_fact_change(before, after, mutation_id) -> None
run_checker_contract(checker, authority, observations, cases, transports) -> None
read_product_projection(...) -> ProductProjection | ProductGap
```

`load_authority` and `prepare_controls` run **before** a candidate is supplied. The authority fixes the commit, manifest, toolchain, root mapping, requested subjects and allowed commands. Load physical sources/supports from that Git tree; check mode/blob/length/SHA-256. No candidate chooses its tree/profile/import context. Observe temporary outputs independently before candidate validation, and detect later source/output tampering even if candidate hashes change coherently.

Missing required files: `compiler_probe.ml`, `fixtures.json`, `source_facts.json`, `decisions.json`, standalone `dune_project/dune-project`, `dune_project/dune-workspace` and physical controls, `test_dune_contract.py`, and `test_product_gaps.py`. The existing files named in §1 require implementation, not only renamed helpers.

`compiler_probe.ml` must use independent compiler-libs parsing and selected structural-path navigation, plus `Ast_iterator` coverage/metadata controls. Validate reviewed targets/environments against fresh `.cmt/.cmti` observations with `Tast_iterator` and descriptor locations. Do not import/copy the product walker or binder. Match path + actual constructor + token bytes + enclosing construct uniquely; never select the first matching name/span. Record explicit typed/source associations when desugaring shares locations. Pin imported Stdlib/Map/Set/String/Int/Effect interfaces by actual installed source/CMI identities. Compiler stamps and scratch paths are observations, not stable identities. Normal tests verify frozen facts and never rewrite them; maintenance may create only a temporary proposal for review.

## 3. Schema and identity checklist

Implement all 22 table names already listed in `schema.TABLES`, with exact fields/variants: `physical_sources`, `hosts`, `nodes`, `declarations`, `imports`, `binding_groups`, `scopes`, `events`, `environments`, `views`, `exposures`, `references`, `applications`, `obligations`, `support_inputs`, `stanzas`, `build_contexts`, `units`, `artifacts`, `derivations`, `contexts`, `export_queries`.

- Physical sources: real repo path, Git mode/blob, byte SHA-256 and length; authenticate against the pinned bytes. Hosts link to source and implementation/interface kind. Nodes have exact host/path/constructor/span and typed child edges. Source declaration origins have owner and separate located name occurrences; imported origins use authenticated signature descriptors, never fake source offsets.
- Exact namespaces: value, module, module_type, type, constructor, record_label, class, class_type, instance_variable, method. References use actual occurrence node/field/token span/longident/namespace/scope/environment. A declaration-name occurrence cannot substitute for a use-site. Or-pattern arm occurrences remain separate occurrences of one logical binding.
- Scopes contain parent/introducer and structural entry/child-role/exit regions. Events are `Enter`, `BindGroup`, `OpenView`, `IncludeView`, `Exit`, with source-order ordinal. Environments include ordered deltas and authenticated context. No prose scope labels in place of source structure.
- Exposures: `Direct`, `Alias`, `Included`, `Constrained`, `Wrapped`, `Functor`. Lookup steps: `LexicalBinding`, `OpenMember`, `OpenMiss`, `ModuleMember`, `FollowAlias`, `FollowInclude`, `RestrictSignature`, `FunctorExport`, `CompilationImport`. Implement typed references and exact fields for each design variant.
- Reference outcomes: `Bound`, `Absent`, `NeedsContext`. Expression outcomes remain separate: `KnownExpression`, `NeedsValue`, `NeedsContext`, `AnalysisBlocker`. A locally bound function parameter can still have unknown callable value. Closed absence is not a missing-context obligation. Metadata applications are not executable applications.
- Dune types: support inputs, source-located stanzas, build contexts, units, explicit interface/public-name absence variants, artifacts with logical root/path/bytes/mode/origin, export queries, and `DuneUnit`/`DuneAction`/`Command` contexts. Origin variants are physical/copy/action/wrapper. Derivations are the exact `Literal`, `Input`, `Parameter`, `JoinPath`, `CopyInput`, `OrderedSet`, `ExpandStandard`, `Sequence`, `Argv`, `Run` operation set, with source nodes and ordered inputs.

Identity derivations must be domain-separated under the new schema and canonical typed JSON or length-prefixed fields. Reuse existing `SourceRef`/host/declaration encodings only where meanings match; do not change product definitions. The current generic hash helper is a primitive, not these derivations:

| Identity | Required authenticated derivation |
|---|---|
| Physical source/host | Pinned physical source record and implementation/interface role; byte digest hashes bytes, never the path label. |
| Node/name occurrence/declaration | Correct host/source structural address, actual descriptor/span and occurrence role, according to the frozen type's identity recipe; source declarations remain separate from imported descriptors and exposures. |
| Binding group | Source owner plus recursive/group kind. Do not hash member declaration IDs and create a cycle. |
| Scope | Source introducer/region/parent relationship under an acyclic recipe; do not hash children back into the scope ID. |
| Environment | Context ID, scope ID, **ordered event IDs**. |
| Stanza | Physical Dune input identity plus exact S-expression path/span and source-authenticated stanza facts. |
| Unit | Workspace/build context, owning stanza, compilation group, source unit name; record actual compiled unit name separately. |
| Artifact/derivation | Logical root and mapped relative path, actual observed content/mode/origin, typed source-addressed operation and ordered dependencies; output hashes are checked against independently held bytes. |

Freeze exact typed recipes for every remaining record domain in `identities.py`, then recompute them in structural validation. Hashing an arbitrary candidate `data` object without a type contract does not meet this requirement. Validate canonical full record contents separately when acyclic IDs deliberately omit backreferences.

Schema tests must cover duplicate JSON keys, duplicate IDs, unknown root/nested fields, invalid enums/variant fields, missing fields, wrong scalar/container types, bool-as-int, malformed digests, invalid/in-bounds spans as appropriate, dangling/wrong-category references, derivation cycles, inconsistent recomputed identities, ordered lists, and wrong selection. Namespace compatibility, true target visibility, proof applicability and actual provenance remain semantic checks so intended semantic mutants pass decoding.

## 4. Source matrix and exact anchors

Retain the sixteen historical grouping names. `fixtures.json` must map **each** to its explicit decision IDs, physical sources, unique selectors, independent controls and paired mutations. The following coverage is mandatory, not satisfied by constructor presence or one generic visibility row.

| Group | Required anchors and decisions |
|---|---|
| `scope_entry_exit` | `scope_cases.ml`: before/within/after shadowing; tuple lambda shadow/restore; loop lower bound/upper bound/body/after; each guarded case RHS/guard and no leakage. Before/inside/after environments must be explicit. |
| `binding_groups` | Both simultaneous RHS uses resolve outer x; body x/y resolve new group. Both even/odd cross-calls resolve sibling recursive declarations; every n resolves its own parameter. Retain existing `bindings_and_scopes.ml` source facts. |
| `ordered_defaults` | Existing second-default first use plus new outer/parameter first/second/third chain, body and after uses. Add separate later-parameter-with-no-outer absent fixture. No default sees its own new binder. |
| `patterns` | Existing `pattern_matrix.ml` plus `pattern_additions.ml`: every pinned pattern constructor, every binder occurrence and real body/guard use; zero declarations for no-binder patterns; two or-arm occurrences/one binding; type/existential/module/effect scope cases. |
| `guards_letop_loops` | Add `letop_groups.ml` with both `( let* )` and `( and* )`, actual `pbop_op` occurrences, simultaneous outer RHS/new body targets. Preserve match/try/guard/`Pfunction_cases`; add absent-after-local-module or absent-after-for. No invented desugared `Pexp_apply`. |
| `modules_opens` | Add `open_order.ml`: before, early, local, late, fallback, local-open, after-local-open decisions; OpenMiss(Late) then OpenMember(Early); alias capture across rebinding; nested/local/structure opens; open members are not reexports; precise absent-member/no-leak siblings. |
| `module_views` | Add `module_views.ml`: direct/include/constrained views, hidden-member absent in the selected current view without falling back to older same-name module, local module, and pack/unpack signature versus implementation-value distinction. |
| `namespaces` | Real uses of value t and type t, module and module_type annotations, pattern unpack module, record labels, constructors, classes/class types, instance variables and methods in the corresponding compiler environments. |
| `externals_signatures` | Actual `host_primitive 1` use and primitive list/type; `nested_interface.mli` with implementation/client using `Outer.Inner.run` and `For_test`; add `signature_views.ml/.mli` for signature opens/includes/aliases/recursive groups/module-type-of/destructive substitutions, each with use/export query. |
| `functor_declarations` | Existing `Map.Make(String)`, `Set.Make(Int)`, `Apply()` plus `M.empty`, `S.empty`, a real exported unit-functor result value; authenticated result-signature exposures/substitutions, no fabricated source members; named X scope; signed recursive-module cross-use. |
| `classes_objects` | Add `class_scopes.ml`: parameter, `Pcl_let`, class local open, self, instance variable, method parameter, inheritance alias, `new counter`, class-type annotation; distinguish `Pcf_val` initialization from `Pcf_initializer` method-like clauses with separate positive/negative controls. Existing `initializer ignore self` is a positive. |
| `metadata_extensions` | Attribute payload application inventoried as metadata and excluded from executable records; separate unexpanded executable extension with exact `AnalysisBlocker`; metadata ownership and all relevant spans. |
| `applications` | New `application_cases.ml`: exact full vectors for direct/partial/callback/labelled/nested operator/anonymous applications, callee outcomes and reference targets. Restore omitted `let choose b f g = (if b then f else g) 1` and its value obligation. |
| `dune_contexts` | All independent Dune subjects/matrix below; preserve ordinary current source-record checks separately from future context decisions. |
| `optional_application` | New `?flag`, `~flag:1`, omitted optional calls each has a distinct exact vector. Preserve the old `~flag` source; do not mislabel it as an Optional argument control. |
| `projection_callee` | Actual `Pexp_field` receiver/label/callee/application/argument nodes and spans, receiver value and label references, `NeedsValue` callable result; real-identifier substitution negative. |

The required exact pinned constructor set contains **19** names: `Ppat_any`, `Ppat_var`, `Ppat_alias`, `Ppat_constant`, `Ppat_interval`, `Ppat_tuple`, `Ppat_construct`, `Ppat_variant`, `Ppat_record`, `Ppat_array`, `Ppat_or`, `Ppat_constraint`, `Ppat_type`, `Ppat_lazy`, `Ppat_unpack`, `Ppat_exception`, `Ppat_effect`, `Ppat_extension`, `Ppat_open`. Derive and compare the actual set from pinned `parsetree.mli`; its cardinality alone is insufficient. Add the missing x use in `aliases`, named `#variant` type use, constructor existential annotation, no-binder constant/wildcard pair, and precise blocker/ill-typed negative controls. Invalid whole units are separately compiled for exact diagnostics; do not demand Typedtree output from them.

These existing byte anchors were independently confirmed by reading candidate bytes; structural paths/Typedtree targets still require the specified compiler probe:

- `syntax/bindings_and_scopes.ml` is 431 bytes, SHA-256 `cfcc656ad58b4f5605a4b609c58a5428bcdc8fe863086e101259f18f199f8a03`. The `first` use in `?(second = first)` is bytes **252–257**, path `Element(structure,3)/Element(binding,0)/Field(rhs)/Element(parameter,1)/Field(default)`, actual expected descriptor `Pexp_ident`, namespace value. Its target is parameter 0's first at **230–235**, not outer `ordered`; environment excludes the second/later parameters.
- The same file's loop-body `index` use is **420–425**, structure 6/binding 0/rhs/body/body/argument 0. The reference is `index`, not `loop`.
- `syntax/modules_and_signatures.ml` is 563 bytes, SHA-256 `13a731682454ffefeb57e8a61d6134677ae77edac36c498e6a2630a53f6d6061`. `X.value` is **322–329**, a value reference through the functor parameter signature. `Base.value` is absent from this source. `Base` in `module Alias = Base` is a module use; `Alias` is a declaration name.

Only `scope_cases.ml`, `ordered_defaults.ml`, and `application_cases.ml` exist in the new syntax directory. Compilation alone would not establish any of the matrix's target/environment/proof contracts. Add the missing source/negative/installed-harness files explicitly to the manifest rather than broadening a glob.

## 5. Physical Dune matrix

Implement these **nine design rows**, including their separate positive/negative subcontrols. The collision row contains distinct A/B subjects; nine rows is not a test count.

| Row | Physical fixture and required observation |
|---|---|
| collision A/B | Existing `dune/dir_collision_a/{a.ml,dune}` and `dir_collision_b/{a.ml,b.ml,dune}`. A stanza `(library (name collision_a) (modules a))`; B adds `(wrapped false)` and still only `(modules a)`. Observe separate physical/stanza/unit identities, actual compiled names and wrapper/direct clients; b.ml remains excluded. |
| private module | `dune/private_module/dune` retains `(private_modules private)` in library `private_visibility`; use its real `private.ml/.mli`. Internal `Private.visible` succeeds, external private import fails. Observe actual internal/public import locations. |
| interface hiding | Keep private implementation/interface visible/hidden split, but add a distinct public module with the same split. External visible succeeds and hidden fails independently of private status; internal hidden use binds locally. |
| copy origin | `dune/copy_origin/dune` copies physical `../copy_origin_source/source.ml` to actual `copied.ml`. Authenticate rule/target/action/output bytes. Add separate `copy_files` and `copy_files#` controls with exact expansions/source maps; line-directive output need not equal input bytes. |
| generated origin | `dune/context/dune` declares `generated.ml` and `generated.sha256`, input `generated_input.ml`, `copy` plus `with-stdout-to ... (run sha256sum %{deps})`. Observe both real outputs and sidecar format. Input remains physical; output is action-derived. Add compiling library only for a generated-unit claim. |
| flags | `dune/flags/dune` has `(:standard -w -27)`. Capture full standard/effective ordered sequences and compiler context flags from actual pinned Dune actions/printenv; add `-nopervasives` and explicit `-open` positive/negative source decisions. |
| manual Dune command | `dune/installed_harness/dune` runs `ocamlc -c %{deps}` on physical client.ml and produces client.cmo. Authenticate occurrence, expansion/input and output. Rename its classification accurately: this is not an installed-library client. |
| installed client | Add tiny `(name installed_api) (public_name host_evidence_fixture.api)` with package declaration, public_api.ml/mli and private_impl.ml plus `(private_modules private_impl)`. Build tiny-project `@install`, read actual install manifest/tree, compile external `Installed_api.Public_api.visible` and hidden/private negative clients. Never use private object `-I` as public-install evidence. |
| support closure | Add included stanza file and ordered-set module exclusion, authenticate governing files and selected/excluded units. Unsupported variable/opaque action produces an exact obligation with a supported sibling. |

Add real `syntax/installed_command_harness.ml`: `compile compiler libdir source workdir` copies input to `Filename.concat workdir "client.ml"`, constructs `[| compiler; "-I"; libdir; "-c"; input; "-o"; output |]`, invokes `Unix.create_process`, waits and propagates status. Freeze the actual call occurrence, parameter substitutions, joins/copy, ordered argv expression, compiler binary, installed import provenance, original source identity and observed cmo. Replay only these finite source-authenticated operations. If pinned Dune layout differs from proposed names, freeze its observed layout while preserving visibility semantics.

## 6. Semantic mutation pairs and diagnostics

Each registered mutation has `semantic_fact_path`, permitted dependent-ID/foreign-key/duplicate-representation closure, selected subject, required code and expected fact ID. `assert_one_fact_change` compares normalized semantic inventories, rejects extra changes, and keeps authority/selection fixed. Both positive and mutant pass `load_contract_json` and `strict_contract`, retain the subject, and call the same oracle. No unknown field, wrong container, nonexistent `.forged` source or no-host error may serve as a semantic negative.

Required source mutations, expanded into individually named cases:

- Real wrong same-name/same-namespace in-scope target; shadowed outer target; nonrecursive sibling RHS target; loop-body outer target.
- Environment before/after bind/open with target unchanged; proof-only wrong real event/view with target unchanged; alias retargeted to later rebinding; hidden member changed to bound; known bound changed to NeedsContext.
- Declaration-origin occurrence substituted for use node; independently forged in-bounds actual-node/owner/name/reference spans with coherent relinking; relevant nonselected declaration rename; required unreferenced declaration/view subtree deletion.
- Type use retargeted to real value declaration; unpack module namespace or instance-variable namespace changed; loop/effect/type binder leak; or-arm occurrence dropped or wrong logical-binding association; invented wildcard binder; fabricated functor-result source declaration with real but wrong owner.
- Application argument label/position/expression/vector-member changes separately; callee/application/argument span changes separately; projection replaced by real identifier; metadata made executable; extension/value/context obligation removed or reclassified.

Required source diagnostic examples are `WRONG_REFERENCE_TARGET`, `WRONG_REFERENCE_OCCURRENCE`, `WRONG_SCOPE_ENVIRONMENT`, `WRONG_LOOKUP_PROOF`, `SOURCE_FACT_MISMATCH`, `APPLICATION_VECTOR_MISMATCH`, `METADATA_AS_EXECUTABLE`, `WRONG_OBLIGATION_KIND`. The manifest must assign the intended code/subject/fact ID to each concrete attack; broad assertion catches are not a diagnostic contract.

The design's **12 Dune attack rows require 13 distinct semantic codes** because generated input and recipe are separate attacks:

| Attack | Exact semantic diagnostic |
|---|---|
| Same physical subject coherently linked to real wrong owner/stanza/unit | `WRONG_UNIT_OWNER` |
| Wrapped fact flipped, real ownership unchanged | `WRONG_WRAPPER_VIEW` |
| Private/export fact flipped, interface/wrapper fixed | `WRONG_PRIVATE_VISIBILITY` |
| Existing real hidden implementation member exported through mli | `WRONG_INTERFACE_EXPORT` |
| Real alternate copy source with coherent links | `WRONG_COPY_ORIGIN` |
| Real alternate generated input | `WRONG_GENERATED_INPUT` |
| Real alternative generated action/recipe derivation | `WRONG_GENERATED_RECIPE` |
| Coherent but false output path/hash/identity | `WRONG_OUTPUT_IDENTITY` |
| Valid -27 to -26 change or real standard/-open expansion mutation | `WRONG_EFFECTIVE_FLAGS` |
| Real compatible wrong command call occurrence | `WRONG_COMMAND_OCCURRENCE` |
| Real alternate client input with coherent copy links | `WRONG_COMMAND_INPUT` |
| One argv argument/order/import-directory provenance change | `WRONG_COMMAND_ARGV` |
| Omitted/substituted real support input with structurally complete redirected graph | `WRONG_SUPPORT_CLOSURE` |

Every rejection additionally carries `phase="semantic"`, the exact selected subject and expected fact ID. Split command-argument/order/import and standard/-open alternatives into concrete manifest cases where required; do not collapse them into one field-equality test.

## 7. Adversarial verifier meta-contract

Use exact `Accepted {selected_subject, checked_obligations}` and `Rejected {phase, code, selected_subject, fact_id}` outcomes. Run the same serialized positives/negatives using a reused `candidate.json` path, permuted unrelated filenames, and reversed submission order. No expected verdict or mutation ID reaches the checker. Verify candidate byte hashes before/after. Test wrong-subject, wrong-fact and wrong-obligation outcomes explicitly so the current unchecked fields cannot regress.

The design requires all of these controls:

- Accept-all fails every negative family.
- Reject-all **and** reject-every-context fail honest positives.
- Unknown-field-only and no-host-only fail because semantic candidates already decode and contain the selected subject.
- Blanket NeedsContext fails known lexical and Dune positives.
- Filename/order classifier fails both permutations and reused filename; a checker accepting only `bundle.json` also fails.
- A correct independent fixture adapter invoking `check_source`/`check_dune` passes every pair.
- A correct rejecting product-shaped adapter passes the semantic-negative contract; it must never be required to accept a forgery.
- Unselected-table mutation, coherent span/ID forgery and required-subtree deletion fail against independent inventories.
- Source-root/output tampering fails against authority/observations even with candidate digests changed to match.

A labelled equality adapter may check protocol mechanics only. It cannot serve as the correct oracle. Cover every design §8 bullet, including the multiple adapters within individual bullets, rather than reporting “two meta-tests” as complete coverage.

## 8. Replace or link the old revision contracts

The candidate diff from the frozen base changes only the new canonical files and removes `r9/test_r9_contracts.py`; R3/R4 below are unchanged. Preserve their valid controls and Git history, but remove active contradictory/invalid H1 machinery only after a coverage map names every replacement.

**R4 `r4/test_capabilities_r4.py`:** static CASES has 16 entries, producing **48 methods**: 16 `test_implemented_*`, 16 `test_positive_*` marked broad expectedFailure, 16 `test_negative_*`. The misleading module docstring says fifteen. `VISIBILITY:115–140` retains ten generic public/compilation-unit rows and six special rows with non-use/invented `loop`, `recursive_rhs`, `opened`, `constrained`, `Base.value` claims. `assert_reference_decision:301–306` only checks declaration fields. `assert_node_reference:179–195` compares candidate duplicates to the candidate node table. `check_application_vectors:206–218` is unused. The old optional fixture genuinely uses `~flag`, not `?flag`.

- Keep the sixteen **ordinary source-record** grouping entry points, but delegate to independently source-authenticated canonical facts, preserving valid exact declaration/owner/name/namespace/group/constructor/path/vector assertions.
- Replace `VISIBILITY`, `assert_capability_decision`, `assert_reference_decision`, and broad future `test_positive_*` with the canonical manifest's real use decisions and explicit product-gap classifications. Do not inject future decisions into a current product host.
- Replace `negative:309–344` and its generated methods with canonical schema-valid semantic pairs and separate read-only actual-product observations. It currently renames a declaration and additionally replaces the callee in three application cases, then **requires `with_context.returncode == 0` at line 344**. This inverted assertion makes a correct product rejection fail; deleting R9 did not fix it. Each replacement changes one semantic fact and requires the correct adapter to reject it exactly.

**R3 `r3/test_future_contracts.py`:** static CASES has seven entries, producing **14 broad expected-failure producer/checker methods** plus **one equality/mutation method**. Map each old entry to explicit canonical controls:

| Old case/method | Replacement/link |
|---|---|
| `ownership_collision_a`, `ownership_collision_b` | Separate authentic A/B unit/wrapper positives, ownership/wrapper mutation pairs, ordinary current-source projection and exact Dune product gap. |
| `private_module_visibility` | Split Dune private visibility from interface hiding; each gets internal/public clients and its own mutation code. |
| `copy_origin` | Requested copied artifact with physical source/rule/output observations; link added copy_files variants. |
| `generated_input` | Physical input, generated action, both actual outputs; separate input/recipe/output mutations and optional real compiled-unit case. |
| `nonempty_flags_standard` | Full pinned ordered-set/standard/effective flags and -nopervasives/-open pairs. |
| `installed_client_command` | Preserve existing fixture as **manual Dune command**; add separate actual installed-library client/harness cases. |
| `test_complete_certificates_are_nonblanket_and_mutation_sensitive` | Canonical honest complete certificate, typed decoder, one-fact mutations and bad/good-adapter meta-contract. |

Remove/delegate `complete_context:75–103`, `assert_dune_context:57–72`, `exact_producer_contract:125–140`, `exact_checker_contract:143–184`, and dynamic broad expectedFailure wrapping at 204–216 once replacements exist. Current helper confuses `wrapped` with `wrapper`, gives missing owners nulls, overwrites physical generated-input status, and sets installed command input to boolean. Its checker mutates forged shapes, adds unsupported `dune_context` to current hosts at line 174, and accepts **any nonzero** at line 179. No unknown-field or no-host rejection demonstrates future provenance.

**R9:** its file is deleted at this candidate. Preserve history/reviews and map every valid old schema/mutation/adapter intent to named canonical replacements; deletion alone is not fulfillment. The copied Dune placeholder in `h1_contract/dune_oracle.py` must be replaced as above.

**Retain/link, do not weaken:** existing ordinary `test_host_evidence.py`/`test_host_evidence_b.py`; R2 `test_r2_red.py` and `test_capability_contracts.py`; R3 `test_h1_r3_mutations.py` (39 registered schema mutations); R4 `test_h1_r4_mutations.py` (12 registered schema mutations); R5 `test_h1_r5_bundle_integrity.py` (11 generated second-host mutation tests plus 2 ordinary tests). Their schema-negative assertions serve current-schema coverage, not new semantic-pair evidence. Preserve the independent positive in `r4/test_negative_patterns_future.py` and the incompatible or-pattern/precise-refusal controls. Preserve `r3/test_h3_future.py` as separate H3 probes; do not claim their existing expected failures are H1 oracle acceptance. Run these separate files explicitly because canonical discovery does not recurse into the old revision directories.

## 9. Ordered correction, verification and stop conditions

Follow the four frozen recoverable stages:

1. Implement strict schema/IDs/protocol plus one tiny fully source-authenticated direct-reference positive/negative pair and one **real** Dune ownership pair. Implement bad adapters and correct oracle adapter. Neither current predicate qualifies for this stage.
2. Compile/observe/review/freeze the full source manifest and decisions; implement every source matrix subcase, coherent attacks and precise current product gaps. Replace invented generic visibility records.
3. Build the standalone tiny Dune controls and collect actual outputs/imports/action facts; implement every provenance pair, finite derivations and transport tests. Keep manual command and installed client separate.
4. Link/remove the superseded R3/R4/R9 contracts using the completed coverage map; run the complete driver and named retained gates; freeze clean SHA and request independent Astra review.

**Count stop condition:** design §5 explicitly says counts derive from decision IDs and are not acceptance criteria. There is no `fixtures.json` or `decisions.json` at this candidate. **Do not invent a grand total, call five tests the full matrix, or close a source/Dune capability until every mandatory subsection has explicit registered decision/control/mutation IDs and an executable coverage map.** Report separate totals for registered decisions, positives, semantic negatives, schema negatives, transports, adapters and classified product gaps after the manifest exists. Nineteen pattern constructors, sixteen grouping names, nine Dune rows and twelve attack rows are different inventories, not interchangeable test counts. A missing row or untested registered case is a hard incomplete result. A compiler contradiction stops freezing that exact example; preserve its diagnostic and correct the fixture proposal without weakening the intended semantic distinction.

The corrected driver must distinguish `--contracts`, `--product-gaps`, and `--product-gaps --require-product`. Use explicit narrow gap IDs only after successful invocation/schema/source controls:

```text
H1_PRODUCT_SOURCE_RECORD_MISSING/<exact fact>
H2_REFERENCE_TABLE_MISSING/<case>
H2_DUNE_CONTEXT_MISSING/<subject>
H2_PRODUCT_SCHEMA_UNSUPPORTED/host-evidence-h1-contract-v1
H3_PRODUCT_ACCEPTS_SEMANTIC_FORGERY/<mutation>
```

It must visit all registered cases even when another has a product gap; `--require-product` must return nonzero for gaps. No broad expectedFailure around setup, compiler controls, decode, selection or oracle validation; errors stay errors. Report oracle success and product gaps separately.

No commands below were run by this auditor. The implementation owner must obtain the controller lease before compiler/build/test work, use matching Nix OCaml **5.3.0** / Dune **3.18.2**, serialize `-j1`, bound parse/tiny compiler controls to 10 seconds, tiny Dune/check commands to 60 seconds, and the aggregate driver explicitly. Build only named host-tool and tiny-project targets/`@install`; no CABOL `@all`, lane, frontend or Lean build.

Required acceptance commands from the isolated worktree, under that lease and shell:

```sh
timeout --kill-after=10s 180 make -j1 host-evidence-build
timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax
timeout --kill-after=10s 180 make -j1 test-host-evidence-checker
timeout --kill-after=10s 600 python3 -B test/family/host_evidence/h1_contract/run.py --contracts
timeout --kill-after=10s 180 python3 -B test/family/host_evidence/h1_contract/run.py --product-gaps
timeout --kill-after=10s 180 python3 -B test/family/host_evidence/h1_contract/run.py --product-gaps --require-product
timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_negative_patterns_future.py -v
timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h3_future.py -v
git diff --check
git status --short
git rev-parse HEAD
```

The driver must additionally list and run the affected retained R2/R3/R4/R5 files named in §8 with explicit bounds, exact invocations/results and full per-test diagnostics. `--contracts` must have no expected failures. Product red status is expected only through the explicit classified gap protocol; it must not mask an oracle failure. A corrected product rejecting a forgery must improve the product observation and cannot make an ordinary negative test fail. Review the final clean SHA, release the lease and obtain independent Astra acceptance before asserting H1 complete. H2/H3 remain deferred.
