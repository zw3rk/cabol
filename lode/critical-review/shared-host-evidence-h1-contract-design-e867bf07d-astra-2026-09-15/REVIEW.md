# H1 executable contract design and bounded correction work order

**H1 remains partial at `e867bf07dd5b5dc1c6138eede5019a9a5106a472`. Implement the test contract described below. Do not implement the host producer, public checker, H2, or H3 in this correction.**

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915`. It was clean at the exact SHA above. This design is based on source inspection, the shared foundation design, and the preserved R6, R7, and R8 reviews and correction work orders in the controller repository. No repository file was changed. No build, compiler invocation, product generation, test gate, or lease acquisition was performed for this design. New fixture examples below are specifications to compile and freeze during implementation, not claims of successful compiler runs.

The important boundary is between a **fixture oracle** and the eventual **general analyzer**. H1 needs a strict future certificate format, genuine complete examples, independent source/build observations, and executable positive/negative checker contracts. H1 does not need an analyzer that discovers arbitrary lexical environments or Dune contexts. Finite, reviewed expectation tables for tiny fixtures are appropriate. Dictionaries whose alleged source facts were invented or copied from the candidate report are not.

## 1. Current false claims and retained work

These are source-inspection findings at the exact reviewed SHA, not a claim that the R6–R8 experiments were rerun against R9.

* `r9/test_r9_contracts.py:capability_reference` finds a declaration by its **name**, then inspects `origin.name_occurrences`. These are declaration-origin occurrences. It never identifies a reference expression, reference namespace at that use, enclosing scope, environment, selected target, or proof. Controls for `direct`, `loop`, `Base`, and `Alias` therefore do not cover source-derived use-site decisions. The parameter declaration `first` is useful, but still not its use in the second default.
* `test_semantic_negative_must_not_be_accepted_by_public_checker` does not call the public checker. It renames a declaration and expects the helper's local assertion to fail. Its method name overstates what it tests.
* `dune_certificate()` uses `sha256(source_path_text)`, `sha256("host_evidence_fixture")`, and `sha256("library")` as identities. It does not authenticate source bytes, a real owning stanza, a unit context, or a support closure. It attaches interface/copy/generated/command assertions to `syntax/applications_and_metadata.ml`, without the claimed physical derivations. The fixture is not an honest complete Dune certificate.
* `strict_certificate` checks scalar shapes but has no physical-source records, stanza locations, ownership edges, output objects, command occurrence, derivation graph, or referential integrity. `assert_same_certificate` is unchecked equality against that invented dictionary. The four mutations and accept-all/equality-rejector controls only show dictionary sensitivity.
* `r4/test_capabilities_r4.py:VISIBILITY` still includes invented/non-use reference strings (`recursive_rhs`, `Base.value`, and the outer `loop`/`opened`/`constrained` cases). Ten rows still use the generic public/compilation-unit record. `positive()` still uses a supplied node table to verify supplied duplicate references. The application-vector helper remains unused, and the optional fixture still calls `~flag`, not `?flag`.
* `r4/test_capabilities_r4.py:negative` still requires `with_context.returncode == 0` after a forged declaration, with a second callee mutation in three cases. Adding a new R9 suite did not remove this inverted requirement. A correct product semantic rejection can still break those green tests.
* `r3/test_future_contracts.py` still adds unsupported `dune_context` to candidate hosts. Its negative contract accepts any nonzero public exit. The complete helper still confuses `wrapped` with `wrapper`, uses null owners, overwrites the generated-input distinction, and gives the installed command a boolean input. These tests do not exercise future provenance semantics.

Retain the independently runnable negative-pattern positive control, the restored `(private_modules private)` fixture, the physical copy/generated/action targets, existing source/schema/coverage checks, and the separate H3 probes. Do not weaken existing assertions to obtain a green command. Replace the demonstrably inverted or invalid **H1 contract assertions** under this correction; do not change a correct product test to match broken product behavior.

## 2. Exact scope and file plan

Use the existing isolated task worktree, clean at the reviewed SHA. Write only `test/family/host_evidence/**` for the correction below. If the controller explicitly grants the already suggested Makefile ACL, add only the named contract driver described in section 10. Otherwise invoke the existing Make gates and the test-local driver directly. Do not alter `scripts/host_evidence/**`, existing wire decoders, product checker modules, lane packages, shared migration checker, ledger, or existing accepted artifacts. No push.

Create a durable, revision-neutral directory, not another `r10` patch layer:

```
test/family/host_evidence/h1_contract/
  schema.py                 # strict test-only future certificate decoder
  identities.py             # domain-separated future IDs; no resolver
  source_oracle.py          # trusted-source + compiler-control comparison
  dune_oracle.py            # trusted fixture/build observation comparison
  checker_contract.py       # paired verifier protocol and bad-adapter controls
  mutations.py              # typed single-fact mutations + dependent relinking
  product_adapter.py        # read-only current product boundary and exact gaps
  compiler_probe.ml         # fixture-only Parsetree/Typedtree observations
  fixtures.json             # source mapping, controls, selectors, matrix IDs
  source_facts.json          # frozen, compiler-controlled source facts
  decisions.json            # reviewed fixture-specific environments and decisions
  dune_project/              # standalone tiny project driver inputs
    dune-project
    dune-workspace
    ...                     # only additional fixtures listed below
  test_schema.py
  test_source_contract.py
  test_dune_contract.py
  test_checker_contract.py
  test_product_gaps.py
  run.py                    # bounded test-local driver; no auto-update mode
```

Keep the exact old fixture files unless this work order specifically adds a needed case. New syntax fixtures go under `h1_contract/syntax/`; existing fixtures remain selectable by original repository-relative path. `fixtures.json` explicitly maps original sources into a temporary compiler/build workspace. Do not use repository-wide discovery or basename ownership. Preserve R6–R9 failed contracts in Git history and preserved review evidence; do not leave their inverted tests active.

Replace the invalid machinery in `r4/test_capabilities_r4.py` and `r3/test_future_contracts.py` with imports/delegation to the new canonical suites, or delete their superseded methods after the coverage map proves every valid old assertion has a named replacement. Keep the sixteen ordinary source-record capability entry points, now using source-authenticated facts. Replace the R9 standalone placeholder tests with delegation to the canonical schema/oracle/meta tests. Do not run duplicate, contradictory contracts in different revision directories.

Required function boundaries:

```python
load_authority(repo, pin, fixture_manifest) -> Authority
prepare_controls(authority, scratch) -> Observations
# Both functions run before a candidate is supplied.

load_contract_json(raw_bytes) -> object       # duplicate JSON keys rejected
strict_contract(value) -> Certificate         # shape + IDs + graph validity
check_source(authority, observations, cert, selection) -> CheckResult
check_dune(authority, observations, cert, selection) -> CheckResult

make_honest_certificate(authority, observations, reviewed_witnesses) -> Certificate
mutate_fact(cert, mutation_id) -> Certificate
assert_one_fact_change(before, after, mutation_id) -> None
run_checker_contract(checker, authority, observations, cases, transports) -> None
read_product_projection(...) -> ProductProjection | ProductGap
```

`check_source` and `check_dune` must not call `make_honest_certificate`, read a generated report as authority, import producer modules, or compare against a caller-supplied expected certificate. They compare candidate facts to the independently loaded source facts, reviewed decisions, and fresh observations. A deep comparison is permissible only after the expectation has that independent provenance. Splitting a shared `expected_dict()` into two functions is not independence.

The test oracle is deliberately limited to the fixed manifest. It must refuse an unlisted fixture with `UNREGISTERED_FIXTURE`; it must never become the product verifier or claim repository-wide completeness.

## 3. Future schema: real identities, separate occurrence roles

Use a test-only envelope `host-evidence-h1-contract-v1`. Do not insert unimplemented fields into `host-evidence-v1` and then call its refusal a semantic test. Keep `strict_bundle` for current product-schema checks only. Future schema adoption in the product is deferred.

The new decoder has three visibly separate stages: JSON decoding; structural/ID/reference validation; semantic source/provenance checking. A semantic negative must complete the first two stages. Required tables and record variants must be enumerated; no `dict[str, Any]`, arbitrary nested objects, ignored unknown keys, generic `complete` fields, or free-form proof strings.

Envelope tables:

```
schema, authority_ref, toolchain_ref,
physical_sources, hosts, nodes, declarations, imports,
binding_groups, scopes, events, environments, views, exposures, references, applications, obligations,
support_inputs, stanzas, build_contexts, units, artifacts, derivations,
contexts, export_queries
```

Empty tables are legal where the selected subject does not need them. A complete context uses the appropriate tagged constructor, not null identities. Strict decoding rejects duplicate table IDs, duplicate keys, unknown fields, invalid enums, missing fields, wrong types (including bool in place of int), malformed digests, invalid spans, dangling references, invalid variant fields, cycles in derivation graphs, and inconsistent identity recomputation. Ordered source events, path segments, flag lists, and argv arrays retain order.

Reuse the existing low-level `SourceRef`, `host_identity`, and source declaration identity encoding only where their meanings match. Do not change their product definitions in H1. New IDs use a new schema/domain and canonical length-prefixed fields, or canonical typed JSON with a domain prefix. Never hash a label or path string and call that a source/content identity.

Important source types:

```
PhysicalSource = {id, repo_path, git_mode, git_oid, sha256, bytes}
Host = {id, source_id, kind: implementation|interface}
Node = {id, host, path: Edge[], constructor, span, children: EdgeTarget[]}
Span = {start_byte, end_byte, ghost}
Edge = Field(name) | Element(name, nonnegative_index)
Declaration = {
  id, namespace, name, origin, binding_group, role, declared_type
}
SourceOrigin = {kind: source, owner: NodeId, names: NameOccurrence[]}
NameOccurrence = {owner: NodeId, field_path: Edge[], span, decoded_name}
ImportedOrigin = {kind: imported_signature, import_id, signature_path, descriptor}
Scope = {id, kind, parent: ScopeId|root, introducer: NodeId, region}
Event = Enter | BindGroup | OpenView | IncludeView | Exit
Environment = {id, context_id, scope_id, ordered_delta_ids: EventId[]}
Reference = {
  id, occurrence: NodeId, occurrence_field: Edge[], token_span,
  longident: Lident|Ldot|Lapply, namespace, lexical_scope: ScopeId,
  environment: EnvironmentId, result: ReferenceResult
}
```

Specify the remaining source graph variants explicitly in `schema.py`:

```
BindingGroup = {id, owner: NodeId, recursive: bool, declarations: DeclarationId[]}
Scope.region = {entry_node: NodeId, child_role: Edge[], exit_node: NodeId}
Event = {id, node: NodeId, scope: ScopeId, ordinal, action}
action = Enter {scope_id} | BindGroup {group_id} | OpenView {view_id}
       | IncludeView {view_id} | Exit {scope_id}
View = {id, owner: SourceNode|ImportedDescriptor|UnitId,
        namespace_members: ExposureId[]}
Exposure = Direct {id, declaration}
         | Alias {id, alias_declaration, captured_target}
         | Included {id, include_node, target}
         | Constrained {id, constraint_node, signature_declaration,
                         implementation: KnownDeclaration|UnknownImplementation}
         | Wrapped {id, wrapper_unit, member_unit, target}
         | Functor {id, application_node, result_signature_declaration,
                     substitution: FormalActualPair[]}
LookupStep = LexicalBinding {event_id, declaration_id}
           | OpenMember {event_id, view_id, exposure_id}
           | OpenMiss {event_id, view_id, namespace, name}
           | ModuleMember {module_target, view_id, exposure_id}
           | FollowAlias {exposure_id, captured_target}
           | FollowInclude {exposure_id, target}
           | RestrictSignature {exposure_id, signature_declaration}
           | FunctorExport {exposure_id, application_node}
           | CompilationImport {context_id, import_id, descriptor_path}
```

`ordinal` is the source-order index within the explicit scope trace, not an identity-generating global traversal counter. Type `region` is a structural child selector/entry/exit description; it cannot be replaced by a prose label or byte interval alone. An environment's identity hashes the context, scope, and ordered event IDs. A group's identity hashes its source owner and recursive/group kind; member declarations reference that group. Avoid cyclic ID definitions: a group ID does not hash its members' IDs, and a scope ID does not hash its children's IDs. Canonical content validation separately checks the full records.

Imported signature descriptors, scopes, groups, views, exposure alternatives and obligation kinds have exact enum tags; the decoder does not accept arbitrary strings in their place. Namespace compatibility, proof applicability to the source, actual lexical visibility, private/export semantics, and action correctness are **semantic** checks after decoding. Structural validation verifies that typed references point to records of the right category, but must not reject an intended semantic mutant merely because its actual source claim is false.

`occurrence` is an actual AST node containing the reference. `occurrence_field` selects its real located identifier/name field. An identifier field is not falsely advertised as a Parsetree constructor. A node's full expression span and its identifier token span can differ. Both are checked against the parse. The declaration name occurrence has its own role; it cannot be supplied as `Reference.occurrence`. Or-pattern binder occurrences remain two source occurrences of one logical binding.

Namespaces are value, module, module_type, type, constructor, record_label, class, class_type, instance_variable, and method. Names come from the parser's located identifiers/labels. Do not derive names from dotted pretty-printed expressions.

Define `ReferenceResult` as:

```
Bound {target: DeclarationId|ExposureId, proof: LookupStep[]}
Absent {searched_environment: EnvironmentId, searched_view: ViewId|lexical,
        namespace, missing_component, closed_evidence: Id[]}
NeedsContext {obligation: ObligationId}
```

Use separate `ExpressionResult` constructors for callee/member-value questions:

```
KnownExpression {expression: NodeId}
NeedsValue {expression: NodeId, references: ReferenceId[], reason}
NeedsContext {obligation: ObligationId}
AnalysisBlocker {occurrence: NodeId, feature}
```

A callee identifier can bind to a parameter while its runtime function value still needs value flow. Preserve both facts. Projection `record.apply` has a `Pexp_field` expression; `record` has a value reference and `apply` has a record-label reference when its view is known. The projection's callable value remains `NeedsValue`. An anonymous lambda is `KnownExpression`. An unexpanded executable extension is `AnalysisBlocker`, not absent or external.

Lookup steps are typed `LexicalBinding`, `OpenMember`, `OpenMiss`, `ModuleMember`, `FollowAlias`, `FollowInclude`, `RestrictSignature`, `FunctorExport`, and `CompilationImport`. Every step references actual declaration/view/event identities. A proof must show the captured target for an alias and source order for opens. A closed absent-member proof must select the current module view and stop there; it cannot fall through to an older same-named module.

Views distinguish direct implementation exports, interface-constrained exports, include/alias exposure, wrapped exports, and functor result exports. A constrained/functor signature member can establish member availability without identifying a concrete implementation value. Never make a functor-result member a new source declaration at an invented path.

Applications contain exact application/callee node IDs, ordered `(position, label_kind, label_name, expression_id)` arguments, environment ID, and expression result. Optional labels and labelled arguments use different enums. Metadata syntax has explicit metadata ownership and no executable application entry.

### Worked use-site correction from the existing source

At the reviewed SHA, `bindings_and_scopes.ml` is 431 bytes. The use of `first` in `?(second = first)` is `Pexp_ident`, bytes **252–257**, at the existing structural edge path:

```
Element(structure,3) / Element(binding,0) / Field(rhs) /
Element(parameter,1) / Field(default)
```

Its namespace is value. Its target is the first parameter's declaration; that parameter's name occupies bytes **230–235**, under parameter 0's pattern. It is not the outer `ordered` declaration. Its environment includes prior outer bindings plus parameter 0, and excludes parameter 1 and all later parameters. These paths/spans must be confirmed by the independent compiler probe before the fixture facts are frozen.

At the same SHA, the loop's `index` use is bytes **420–425**. The containing path is structure 6 / binding 0 / rhs / body / body / argument 0. The for-expression is the function body, and its body is `ignore index`. The reference is not `loop`.

`modules_and_signatures.ml` contains the actual value reference `X.value` at bytes **322–329**. It is namespace value, resolved through the functor parameter module's signature view. There is no `Base.value` occurrence to use for this test. The `Base` in `module Alias = Base` is a real module reference; `Alias` is a declaration name.

These examples explain the exact representation. For all fixtures the committed facts must contain full node paths, actual constructors, numeric spans, namespaces, scopes, environments and targets; these three examples are not a substitute for the matrix below.

## 4. How to obtain an independent, bounded source oracle

Do not build a second general resolver during H1. Use two inputs that are independent of the product report:

1. A small compiler-libs probe for **selected fixture facts**. Parse with OCaml 5.3.0. Navigate the selected structural paths and return actual Parsetree constructors, fields, spans, decoded identifiers, child roles, pattern binder occurrences and application vectors. Use a separate `Ast_iterator` control for category/occurrence coverage and metadata ownership. Do not import or copy the product walker/binder implementation.
2. A reviewed expectation manifest that gives each selected use its target and explicit environment deltas. Validate ordinary lexical targets against fresh tiny `.cmt`/`.cmti` controls, using `Tast_iterator` and compiler descriptors/locations. Resolve Typedtree identifiers to their source declarations or authenticated signature descriptors. Compiler stamps and temporary paths are observations, not stable identities. Never freeze `Ident.unique_name` counters.

The probe can implement a path interpreter for the admitted selected-node forms. It does not need to emit the general host certificate, reconstruct arbitrary Dune graphs, or infer value flow. The future Node constructor records the actual descriptor (for example Pmod_ident). For current product source checks, define an explicit fixture projection from that descriptor to the existing container name (for example module_expr); do not claim the product emits the descriptor. A missing descriptor record remains an exact source-record product gap. Every path selector must be unique; no `next(name == ...)`, first matching span, regex occurrence count, or fallback selection. Use full path + constructor + expected token bytes + enclosing construct. If OCaml's desugaring yields several typed nodes at one span, match the typed constructor and declared source target; explicitly record the association instead of selecting the first match.

`source_facts.json` contains **every source fact relevant to each capability**, not just the selected declaration. It includes all shadowed alternatives, owner/name spans, binding groups, recursively collected pattern binders, argument expressions and labels, and relevant opens/includes/signatures. Ordinary H1 assertions compare product source records to these facts. Future decision assertions compare the future certificate to the reviewed, compiler-controlled decisions. Do not inject `decisions.json` into an actual product report and describe that as emitted product evidence.

The probe's selected Typedtree observations include descriptor origin and the compiler environment at that selected occurrence. For ordinary values use the expression environment; inspect the corresponding typed module/type/class environment for other namespaces. Normalize compiler-generated bindings as explicit compiler-origin observations, not invented source declarations. Validate each reviewed scope/event trace against the parsed introducer/child relationships and relevant compiler environment entries. A correct target alone does not validate an environment or proof: add proof-only and environment-only mutants whose selected target is unchanged. The fixture trace lists every relevant source binding/open/include in source order, and its closed tail is the authenticated compilation/import context.

Hand-entered expectations are allowed only after the compiler controls agree. Fixture update is an explicit maintenance command that writes a temporary proposal, never something a test/generate/check command runs. Freeze the reviewed proposal in Git. Normal tests verify the source digest and probe output against the committed facts without rewriting them.

For honest `Absent` examples, use separate parse-valid, intentionally ill-typed source files. Compile each separately and require the exact unbound/hidden-member diagnostic at the selected token. Include a positive sibling selecting an existing binding under the same context. Do not require an invalid whole compilation unit to yield a Typedtree. For an unavailable import, use an independently supplied authority lacking that context and expect `NeedsContext`; its paired complete authority supplies the authenticated interface. A missing local binding in a closed scope is never a context gap.

Pin imports used by controls (Stdlib, Map, Set, String, Int, Effect) by the actual installed compiler/Nix interface or CMI hashes. Record source signature nodes where the installed `.mli` is available; otherwise use an authenticated signature descriptor path with an imported origin. No fake source offsets for imported names.

## 5. Required OCaml matrix and exact fixture obligations

Keep the sixteen historical capability names as public test grouping names, but give each a list of actual decision IDs. Test counts must be derived from this list and are not acceptance criteria. The following subcases are mandatory.

### 5.1 Scope, groups, parameters, cases and operators

Add `h1_contract/syntax/scope_cases.ml` with this small valid core:

```ocaml
let x = 10
let before = x
let within = let x = 20 in x
let after = x
let simultaneous = let x = x and y = x in (x, y)
let recursive n =
  let rec even n = if n = 0 then true else odd (n - 1)
  and odd n = if n = 0 then false else even (n - 1) in
  even n
let shadow x = (x, (fun x -> x), x)
let index = 7
let bounded n = for index = index to n do ignore index done
let after_loop = index
let case_scope x = match x with x when x > 0 -> x | x -> x
let after_cases = x
```

Freeze: before/after -> outer x; within -> inner x; both simultaneous RHS x -> outer x, body x/y -> new group; both cross-recursive calls -> sibling declaration; each function's n -> its own parameter; each shadow tuple use -> the correct parameter; loop lower bound and after_loop -> outer index, body -> loop pattern index, upper bound n -> function parameter; guard/RHS in each case -> that case's x; no case binding enters siblings or after_cases. Include before/inside/after environment records, not a scope-name string alone.

Use the existing ordered-default fixture for its actual second-default use. Add `ordered_defaults.ml`:

```ocaml
let first = 10
let second = 20
let ordered ?(first = first) ?(second = first) ?(third = second) () =
  first, second, third
let after = first, second
```

The first default's first -> outer first; second default's first -> parameter first; third default's second -> parameter second; body -> parameters; after -> outer declarations. Add a separate negative file whose first default references a later parameter without an outer binding; its use is Absent. No default sees its own new binding.

Add `letop_groups.ml` defining both `( let* )` and `( and* )`, outer x/y, and `let* x = x and* y = y in (x,y)`. The operator fields are actual reference occurrences in `binding_op.pbop_op`; all RHSs select outer values and the body selects new binders. Require no fabricated `Pexp_apply` for desugaring. Retain ordinary `match`, `try`, guarded and `Pfunction_cases` sibling controls with actual RHS/guard references. Add a separate absent-after-local-module or absent-after-for fixture to prove no leak when no outer binding exists.

### 5.2 Every pattern constructor

Use `syntax/pattern_matrix.ml` and supplement it with the missing valid forms in `h1_contract/syntax/pattern_additions.ml`. The manifest enumerates the installed compiler's `pattern_desc` constructors explicitly:

```
Ppat_any, Ppat_var, Ppat_alias, Ppat_constant, Ppat_interval,
Ppat_tuple, Ppat_construct, Ppat_variant, Ppat_record, Ppat_array,
Ppat_or, Ppat_constraint, Ppat_type, Ppat_lazy, Ppat_unpack,
Ppat_exception, Ppat_effect, Ppat_extension, Ppat_open
```

Also require a named type reference inside Ppat_type and constructor existential binding as semantic subcases. Derive the checked constructor set from pinned `parsetree.mli`; compare the exact set, not its cardinality.

For binder-bearing patterns, freeze each binder occurrence and at least one real body/guard use for each logical binding. `aliases` needs x, first, second, whole; add an x use because the existing body only uses first/second/whole. Or-pattern n has two occurrences and one selected declaration. The `unpack` module M is namespace module, and M.value resolves through PACKED's signature, with a value-identity obligation where appropriate. The effect continuation is a source binder used in the handler RHS. Constructor existential names enter the type scope; use one in a local type annotation. Add a named polymorphic-variant type abbreviation used by `#variant` (`Ppat_type`) and a no-binder constant/wildcard pair.

For patterns that introduce no binder, the correct decision is **zero source declarations from that pattern**, plus real constructor/type/module references where present. Do not invent a reference or binder to fill a row. A `Ppat_extension` is a parse-valid blocker fixture unless authenticated expansion exists. Keep the incompatible or-pattern negative and independent positive compiler controls. Mutations include dropped or-arm occurrence, changed logical-binding association, invented wildcard binder, value-vs-module unpack namespace, and leaked loop/effect/type binder.

### 5.3 Modules, source-order opens, aliases, signatures, namespaces and functors

Add `open_order.ml`:

```ocaml
let x = 0
module Early = struct let x = 1 let fallback = 11 end
module Late = struct let x = 2 end
let before = x
open Early
let early = x
let x = 3
let local = x
open Late
let late = x
let fallback_use = fallback
let local_open = let open Early in x
let after_local_open = x
module Captured = Early
module Early = struct let x = 4 end
let captured = Captured.x
let rebound = Early.x
let nested = let module M = struct let x = 5 end in M.x
```

Selections: 0/1/3/2/11/1/2 respectively for before, early, local, late, fallback_use, local_open, after_local_open; captured -> first Early.x through the Alias exposure; rebound -> second Early.x; nested -> local M.x. Values above are explanatory source facts; IDs/paths, not numeric outcomes, are the expected resolution. `fallback_use` needs an OpenMiss for Late then OpenMember for Early. Use separate absent-member and absent-local-module files; no fallback to an unrelated module or old same-name module. Include a nested module open and `open struct ... end` with source-authenticated members. Verify a member introduced only by `open` is not reexported by the enclosing structure.

Add `module_views.ml` containing Base with `visible` and `hidden`, a restricted alias exposing only visible, an include, a local module, a value named t and type named t, and a functor with a named parameter signature. The valid visible use selects a constrained signature exposure; the negative `Restricted.hidden` selects that same view and is Absent, even if an older `Restricted` had hidden. `Include.visible` follows an include edge to the original declaration. `let value_use = t` and `let type_use : t = ...` select distinct namespaces at actual occurrences. Cover module_type identifiers in annotations separately from module identifiers in expressions.

Use the existing `host_primitive` declaration and add `host_primitive 1` to a new client fixture so there is an actual external value use. Freeze its primitive list/type as declaration facts. Existing `nested_interface.mli` gives nested signatures/For_test declarations; add a small implementation/client pair containing a real use of `Outer.Inner.run` and an annotation referencing `For_test`. Include signature opens, includes, module aliases, recursive signature groups, `module type of`, and destructive type/module substitutions in a small `signature_views.ml/.mli` pair. Each view change needs a member use or export query demonstrating its effect; declaration presence is insufficient. Add one valid recursive module group with explicit signatures and a cross-member reference; preserve group identity/SCC/signature view and no outer leakage.

For `Map.Make(String)`, `Set.Make(Int)` and `Apply()`, retain `functor_applications.ml` and add client uses `M.empty`, `S.empty`, and a value exported by an explicitly declared unit functor result. Freeze exactly the source declarations M/S/Apply/Result and actual functor/argument references. Result members are FunctorExport exposures rooted in the authenticated imported or source result signature and application substitution. They are never fabricated source declarations. Named functor X is visible in its result body only. First-class pack/unpack retains the signature-view member decision and separates it from unknown implementation value identity.

### 5.4 Classes, objects, metadata and applications

Extend coverage with `class_scopes.ml`: a class parameter, a `Pcl_let`, a class local open, self pattern, instance variable, method parameter, inheritance alias, a `new counter` use, a class-type annotation, field-value initialization and an `initializer` clause. Give each actual reference its namespace and scope. A method may refer to an instance variable declared later in the object body; a field-value initialization cannot simply use the method environment. Use separate compiler-positive and compiler-negative fixtures for this boundary.

**Precision correction to the foundation prose:** distinguish `Pcf_val` initialization expressions from `Pcf_initializer` clauses. The latter are handled as methods and can use self; the existing `initializer ignore self` is not a negative. The pinned compiler uses the value environment for concrete field definitions and wraps initializer clauses with `make_method`. Do not flatten both into one “initializer” rule. [OCaml 5.3 typeclass.ml](https://raw.githubusercontent.com/ocaml/ocaml/5.3.0/typing/typeclass.ml).

Self/method dispatch can prove a method signature or lexical method reference without proving a runtime implementation target. Preserve NeedsValue for an open object receiver. A class reference is not a module/value reference. An instance variable occurrence can use expression identifier syntax while selecting the instance-variable namespace in the class context.

Add `application_cases.ml` with genuine examples:

```ocaml
let direct x y = x + y
let partial = direct 1
let callback f x = f x
let callback_use = callback direct 1
let labelled ~left ~right x = left + right + x
let labelled_use = labelled ~right:2 ~left:1 3
let optional ?flag x = match flag with None -> x | Some y -> y
let flag = Some 1
let optional_use = optional ?flag 2
let labelled_optional_use = optional ~flag:1 2
let omitted_optional_use = optional 2
let anonymous = (fun x -> x) 1
let choose b f g = (if b then f else g) 1
type callable = { evaluate : int -> int }
let projection (direct : callable) = direct.evaluate 1
let metadata = 1 [@host_evidence_payload callback direct 9]
```

Compile-control all snippets before freezing. Assert full exact vectors for every application, including nested operators and callback calls; actual source order right/left is significant. `?flag` is Optional, `~flag:1` is Labelled, and the omitted call has no optional argument node. Partial application is `direct 1`, not the existing fully applied `map ~f:direct [1]`. The callback parameter f binds locally while its callable value remains NeedsValue. The conditional callee references b/f/g and remains a value obligation. The lambda has its own expression identity.

`direct.evaluate` is Pexp_field with receiver direct, not a long module path. Freeze application, callee, receiver, label-token and argument spans independently. Metadata's payload application is inventoried as metadata and excluded from executable applications; its local references must not become executable use decisions. Add a separate `[%host_evidence_unexpanded ...]` expression with an exact AnalysisBlocker. Attribute payloads with applications are necessary; an empty attribute name cannot prove this separation.

The remaining broad source constructors already in the syntax suite retain exact child/record assertions. If any source-record feature is missing from the current product, name that source-record gap explicitly; do not relabel it as a lexical/context gap. None of this requires implementing the missing feature in H1.

## 6. Strict Dune certificate and independent authority

Dune cases cannot all be represented as a context attached to a source host. There are at least four subjects: a physical source, a compilation unit, a generated rule output, and a command compilation input. A copied/generated file is not a compilation unit unless a real rule/stanza compiles it. An arbitrary `.ml` under an ancestor Dune file is not owned by that library.

Use these tagged records:

```
SupportInput = PhysicalSource + {role, workspace_mount_path}
Stanza = {id, input_id, sexp_path, span, constructor, fields_digest}
BuildContext = {id, workspace_inputs, context_name, profile, toolchain_id}
Unit = {
  id, build_context_id, owning_stanza, compilation_group,
  source_unit_name, compiled_unit_name, implementation_artifact, interface,
  library_name, public_library_name, wrapped, private_module,
  internal_visibility, effective_flags_id
}
Interface = NoInterface | SourceInterface {source_id, declared_exports}
Context =
  DuneUnit {unit_id, imports, compiler_action_id}
  | DuneAction {stanza_id, derivation_id}
  | Command {occurrence, input_derivation, argv_derivation, imports,
             toolchain_id, invocation_id}
Artifact = {
  id, logical_root: source|build|install|command_scratch,
  relative_path, bytes, sha256, mode, origin
}
Origin = Physical {source_id}
       | Copy {rule_node, source_artifact}
       | Action {rule_node, input_artifacts, recipe_derivation}
       | DuneWrapper {stanza_id, member_units, action_id}
Derivation = Literal | Input | Parameter | JoinPath | CopyInput |
             OrderedSet | ExpandStandard | Sequence | Argv | Run
ExportQuery = {subject, requesting_context, namespace, name, result, proof}
```

Every variant has exact required fields. Define `public_library_name` and interface absence as explicit variants; do not use null IDs for supposed evidence. Byte digests authenticate bytes. Stanza identity includes the physical Dune input and exact S-expression path/span. Unit identity includes workspace/context, stanza, compilation group and source unit name. Record the separately observed compiled unit name; wrapping can change it. `wrapped` and `private_module` are independent boolean facts; interface exports are a third fact.

`Derivation` is a small, typed, test-only expression language for the **fixed fixture recipes**, not a general Dune/shell interpreter. It needs exact source nodes for operations and ordered dependency IDs. Literal values come from actual source/Dune nodes; parameters come from the independently supplied invocation. Its evaluator accepts no candidate-provided code and executes no candidate action. Authenticate commands/actions from trusted fixtures, then compare their observed results. An unsupported action produces an obligation; it cannot mint a complete output certificate.

### Independent observation procedure

1. Load authority from outside the candidate: reviewed commit, exact fixture manifest, toolchain pins, source/build-root mapping, requested physical subjects and allowed build commands. Read selected sources and support inputs from the pinned Git tree. Check Git mode/blob and byte SHA-256. A candidate cannot select another tree or profile.
2. Copy the explicitly listed tiny fixture project into a fresh temporary workspace. Materialized source paths are a mapping, not new repository origins. Governing `dune-project`, `dune-workspace`, Dune files, include files, source/interfaces, copy inputs and harness source are all recorded support inputs. Do not use the CABOL workspace's ancestor files accidentally.
3. Under the controller lease run bounded Dune 3.18.2 commands with `-j1`. Save full invocation/return status, source-located parsed stanza facts, raw rule/action descriptions, relevant `dune printenv` output and compiler actions. Freeze exact admitted syntax against this Dune version; do not silently accept every S-expression as valid Dune.
4. Read **actual** named output bytes/stat/modes from the temporary build/install roots after the commands succeed. Record logical root + relative path + size + SHA-256. Observe unit names/signatures from fresh fixture CMI/CMT or `ocamlobjinfo`; never guess compiled names by basename. Do not read CABOL's ambient CMTs.
5. Run independent compile-positive/compile-negative clients to establish public/private/interface boundaries. Record exact input source and compiler argv. Verify artifact paths and hashes against a separately held observation map created before candidate validation.
6. Build the honest certificate from this authority, observations and reviewed witness table. `check_dune` separately authenticates all claimed graph facts against those inputs. Corrupting source or an output in the observation workspace must fail verification even if the candidate coherently updates its own hashes.

A receipt containing a self-reported output hash is not an independent observation. Logs/hashes from a prior machine may be historical evidence, not a replacement for fresh controlled outputs. The test decoder may accept an internally consistent fake hash; semantic checking must reject it against the independently held bytes.

### Exact Dune fixture matrix

Use the existing fixtures as inputs where applicable and add the following missing controls in the standalone tiny project. Keep a checked mapping from original repository path to tiny-project path.

| Case | Required physical/context facts and honest controls |
|---|---|
| collision A/B | Existing two different `a.ml` paths and Dune stanzas. A is default wrapped; B is explicitly unwrapped. Freeze separate source/stanza/unit identities, actual compiled unit names, correct source membership, A wrapper member, B direct module access. Client source demonstrates each selected view. Unlisted `dir_collision_b/b.ml` is not silently in `(modules a)`. |
| private module | Existing private_visibility stanza retains `(private_modules private)`. `Private.visible` is available within its library context, while the private module is unavailable to an external public client. Do not equate this with `.mli` hiding. Observe actual internal CMI placement/export view rather than inventing a unit name. |
| interface hiding | Existing private.ml contains visible/hidden; its mli exports visible only. Add a distinct public module with the same visible/hidden split to prove external visible succeeds while external hidden fails independently of Dune private status. Internal implementation's hidden use resolves locally. |
| copy origin | Existing copied.ml rule authenticates source.ml, rule/target occurrence and copy output bytes. The subject is a rule output unless a real library compiles it. Add a `copy_files` and a `copy_files#` control, with exact glob expansion and source mapping; do not assume copy_files# bytes equal source bytes because line directives can alter them. |
| generated origin | Existing generated.ml/generated.sha256 rule authenticates generated_input.ml, all action nodes and both actual outputs. generated_input.ml remains a physical input; generated.ml is an action-derived artifact. The SHA sidecar's bytes/format come from the actual command, not a guessed recipe string. Add a tiny library stanza compiling generated.ml if a generated **unit** claim is required. |
| flags | Existing `(:standard -w -27)` is parsed as an ordered-set expression. Capture the pinned context's full standard expansion and effective compiler flag sequence from actual Dune actions/printenv, including -I/-open context separately where applicable. Preserve duplicate/order-sensitive flags. Add controls for -nopervasives and explicit -open with positive/negative use decisions. `standard=True` and the two user flag tokens are never sufficient. |
| manual Dune command | Existing installed_harness/client.ml + `(run ocamlc -c %{deps})` is an action-command context. Freeze its command occurrence, physical dependency, expansion and actual cmo. It is not by itself an installed-library client. Retain it under this accurate name. |
| installed client | Add an actual installed-api fixture and external command harness described below. No Dune library owns the copied client just because an ancestor has a Dune file. |
| support closure | Add one included stanza file and one ordered-set module exclusion; authenticate both governing files and actual selected/excluded units. An unsupported variable/opaque action has its own precise obligation with a known supported sibling. |

For the actual installed control add a tiny public library `(name installed_api) (public_name host_evidence_fixture.api)` under a checked package declaration, with public_api.ml/mli and private_impl.ml, `(private_modules private_impl)`. Public_api exposes `visible`; private_impl is usable by the library internally. Build `@install` **only in this tiny project**. Resolve the actual installed CMI/import paths from the generated install manifest and physical install tree. An external client references `Installed_api.Public_api.visible`; paired clients request the hidden interface value and private module and must fail for the intended visibility reason. Do not treat an explicit private object directory `-I` as public import evidence.

Add `h1_contract/syntax/installed_command_harness.ml`, a small real OCaml harness. Its `compile` function takes compiler, libdir, source and workdir; copies the source to `Filename.concat workdir "client.ml"`; builds an argv array equivalent to `[| compiler; "-I"; libdir; "-c"; input; "-o"; output |]`; invokes `Unix.create_process`; waits for and propagates status. Invocation parameters are passed by the controlled runner and recorded independently. The harness source is compiled separately as a tiny fixture, never as CABOL.

Freeze the actual AST occurrence of `Unix.create_process`, the formal-to-actual argument substitutions, path-join and copy operations, source input identity, argv expression/order, import directory derived from the install mapping, compiler binary identity and observed cmo output. The finite derivation checker replays these operations from the trusted source nodes and invocation arguments. Preserve the original client source identity through the copy. Add a literal formatting/quoting variant only if needed to exercise the admitted operation subset; do not invent derivations for arbitrary shell.

These commands and paths are proposals to validate under the pinned toolchain. If Dune's actual wrapper/install layout differs, freeze the observed source-controlled layout and make the clients name that real layout. Do not alter the expected visibility semantics or substitute a non-installed client just to make it compile.

## 7. Schema-valid one-fact attacks

Each negative is derived from an honest positive and changes one **semantic fact**. Recompute only deterministic dependent IDs, foreign keys and duplicated representations required to retain structural validity. Record a mutation specification with `semantic_fact_path`, permitted derived-update closure, and required diagnostic. `assert_one_fact_change` checks that all other normalized semantic facts and authority/selection are unchanged. “One fact” does not mean one byte or one JSON field when identities depend on the fact.

Required source attacks, each paired with the same honest selected subject:

* choose a real wrong in-scope declaration of the same name/namespace; choose the shadowed outer binder instead of the inner binder; use a sibling binder in a nonrecursive RHS;
* move the environment to before/after a bind or open; change one proof edge to a real wrong event/view; retarget an alias to the later rebinding; make a hidden member bound; change a known bound reference to NeedsContext;
* substitute the declaration-origin occurrence for the use-site occurrence, retaining a valid node ID; independently change actual node/owner/name/reference spans and all dependent links to other in-bounds spans;
* rename a relevant nonselected declaration while preserving graph validity; move a type use to a real value declaration; change unpack or instance-variable namespace; delete an unreferenced but required declaration/view;
* replace the loop/body binder with its outer counterpart; remove one or-pattern occurrence; fabricate a source functor-result declaration using a real but wrong owner;
* change one application argument label, position, expression, or vector member; change callee/application/argument span; replace projection by a real identifier expression; classify metadata application as executable; remove/reclassify an exact extension/value/context obligation.

Each negative must call the same `check_source` used for its positive. Required result examples: `WRONG_REFERENCE_TARGET`, `WRONG_REFERENCE_OCCURRENCE`, `WRONG_SCOPE_ENVIRONMENT`, `WRONG_LOOKUP_PROOF`, `SOURCE_FACT_MISMATCH`, `APPLICATION_VECTOR_MISMATCH`, `METADATA_AS_EXECUTABLE`, `WRONG_OBLIGATION_KIND`. Include selected node/subject ID and expected fact ID in the diagnostic; this prevents rejection of a different host from satisfying the case.

Required Dune attacks:

| Mutation | Keep valid and unchanged | Required semantic failure |
|---|---|---|
| wrong owner/stanza | same physical host, alternate real stanza/unit graph, all dependent IDs relinked | WRONG_UNIT_OWNER |
| wrapped flip | real owning stanza/source/supports | WRONG_WRAPPER_VIEW |
| private flip/export | same mli exports and unit | WRONG_PRIVATE_VISIBILITY |
| mli export | same private/wrapper status; substitute/add existing real implementation declaration | WRONG_INTERFACE_EXPORT |
| copy source | same requested output, another existing physical source and valid derivation links | WRONG_COPY_ORIGIN |
| generated input/recipe | valid alternative input/action derivation node and existing graph edges | WRONG_GENERATED_INPUT or WRONG_GENERATED_RECIPE |
| generated output | valid-shaped physical output identity/path/hash with relinked references | WRONG_OUTPUT_IDENTITY |
| effective flags | replace -27 with valid -26 or alter real -open/standard expansion | WRONG_EFFECTIVE_FLAGS |
| command occurrence | another real call node of compatible shape | WRONG_COMMAND_OCCURRENCE |
| command input | another existing physical client and coherent copy links | WRONG_COMMAND_INPUT |
| command argv/import | change one derivation argument/order/import-directory provenance; preserve argv shape | WRONG_COMMAND_ARGV |
| support omission/substitution | complete graph with claim coherently redirected to an alternate real input | WRONG_SUPPORT_CLOSURE |

Do not add an unknown `forged` key, replace an object with a list, change source.repo_path to `.forged`, or omit the selected physical host as a semantic mutation. Those belong in separate schema/selection tests. Deletion can be structurally valid when the candidate consistently removes a required table subtree; completeness must then be checked against independently enumerated expected subjects.

## 8. Verifier protocol and adversarial meta-contracts

Boolean return values are insufficient. Use:

```
Accepted {selected_subject, checked_obligations}
Rejected {phase: schema|selection|semantic, code, selected_subject, fact_id}
```

The harness serializes each certificate, strictly decodes it itself, verifies subject presence, and invokes the supplied checker with **the same authority and selection**. For each positive require Accepted for that subject and the expected obligation set. For each negative require semantic rejection with the exact specified code/subject/fact. Catching any AssertionError or accepting any nonzero process exit is forbidden.

Run positives and negatives through the same checker under at least these transports: identical `candidate.json` path reused for all cases, permuted unrelated filenames, and reversed submission order. Do not expose mutation IDs or expected verdicts to the checker. Hash candidate bytes before/after every invocation; a verifier must not rewrite them.

Required ordinary meta-tests:

* accept-all checker fails every negative family;
* reject-all and reject-every-context checker fail honest positives;
* unknown-field-only checker fails (all semantic candidates already decode);
* no-host-only checker fails (all selected hosts/subjects exist);
* blanket NeedsContext checker fails known lexical/Dune positives;
* filename/order classifier fails both transport permutations and reused filename;
* checker accepting `bundle.json` but rejecting other filenames fails;
* oracle-independent correct fixture checker, calling `check_source`/`check_dune`, passes every pair;
* a correct rejecting product-shaped adapter passes the semantic-negative contract; it is never required to accept a forged report;
* mutation of an unselected report table, coherent IDs/spans, and deletion of a required subtree cannot bypass the independent expected-fact inventory;
* source-root/output tampering is rejected against authority/observations, even when candidate digests match the tampered bytes.

A labelled equality-only adapter may test protocol mechanics but is not the “correct fixture checker.” The latter must execute the independent source/build validation described above. Keep test-oracle adapter observations separate from actual public-product observations.

## 9. Precise H1 vs H2/H3 boundary and product gaps

**H1 implementation in this work order:** future schema and IDs; compiler/build-controlled tiny fixtures; source-addressed expectation tables; finite derivation replay for those fixtures; strict independent fixture oracles; semantic mutation pairs; adversarial verifier meta-tests; exact read-only product-gap probes; ordinary existing source-record comparisons; bounded drivers.

**Deferred product work:** exhaustive general traversal fixes; general scope/event construction and lexical resolution; module/functor/export elaboration; Dune/support closure discovery; arbitrary generated/installed command slicing; integrating the new schema into producer and checker; independent general semantic certificate verification; lane migration, call/value/product semantics and sealed census completion. Nothing in this H1 suite proves those implemented or accepted. The existing H3 probes remain separate.

Do not use broad `@unittest.expectedFailure` around setup, schema validation, source selection, compiler controls or oracle checks. A programming error must be an error. Use an explicit product-gap result raised only after successful invocation, valid current schema, correct source selection, and successful ordinary H1 fact validation. Example gap IDs:

```
H1_PRODUCT_SOURCE_RECORD_MISSING/<exact fact>
H2_REFERENCE_TABLE_MISSING/<case>
H2_DUNE_CONTEXT_MISSING/<subject>
H2_PRODUCT_SCHEMA_UNSUPPORTED/host-evidence-h1-contract-v1
H3_PRODUCT_ACCEPTS_SEMANTIC_FORGERY/<mutation>
```

The explicit product-probe runner records expected gap IDs and exits nonzero in `--require-product` mode. The ordinary contract suite can assert the **classification** of current gaps without claiming the desired product contract passes. Report “contract oracle green; product contract red at X,” not “H1/H2 capability complete.” A missing future field is one exact product gap; unknown-field rejection is not successful provenance checking.

Once product support exists, the adapter must call the real product checker on the complete positive and every negative. It must not strip future fields and call that a successful future check. Rejection of a forger by a corrected product must improve the outcome, never make the ordinary negative test fail as the old R4 assertion does.

## 10. Implementation order, acceptance and exact commands

Use four bounded, recoverable test-contract commits. The controller can dispatch them separately to avoid another broad, partially understood rewrite:

1. Schema/protocol seam: add future tagged schema, ID rules, a tiny fully source-authenticated direct-reference pair, one real Dune ownership pair, and bad-adapter meta-tests. Red first against the old helpers; green for the new fixture oracle. Do not say the whole matrix passes yet.
2. Source matrix: add/compile controls, freeze facts and exact decisions for every subsection in section 5, replace generic/invented visibility expectations, add coherent mutations and current product-gap probes.
3. Dune matrix: add the standalone project, capture controlled actual outputs, freeze source-addressed derivations, add all provenance pairs and transport meta-tests. Keep manual Dune command and real installed client distinct.
4. Integration: remove superseded invalid/inverted contract methods, preserve old valid controls/H3 boundaries, run the complete H1 contract driver and existing named gates, freeze a clean SHA and request independent Astra review.

Before compiler/build/test work, obtain the controller lease. Use the matching Nix shell, OCaml 5.3.0 and Dune 3.18.2. Put subprocess timeouts in the driver: 10 seconds per parse/tiny compiler control, 60 seconds per tiny Dune command/check, and an explicit aggregate bound. Serialize builds with `-j1`. Use only the isolated tiny project's named targets and `@install`; no CABOL `@all`, frontend, lane, or Lean build.

If granted the Makefile ACL, add `test-host-evidence-contract` with `##` help and `.PHONY`, invoking the test-local runner. The scoped Dune fixture runner itself is the durable driver for all physical controls. It prints exact commands/results and records logs in an external directory; it never writes expectation files.

Acceptance commands from the task worktree, in the matching shell:

```sh
timeout --kill-after=10s 180 make -j1 host-evidence-build
timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax
timeout --kill-after=10s 180 make -j1 test-host-evidence-checker
timeout --kill-after=10s 600 python3 -B test/family/host_evidence/h1_contract/run.py --contracts
# Or the equivalent granted Make target.
timeout --kill-after=10s 180 python3 -B test/family/host_evidence/h1_contract/run.py --product-gaps
timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_negative_patterns_future.py -v
timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h3_future.py -v
git diff --check
git status --short
git rev-parse HEAD
```

Run the existing affected R2/R3/R4/R5 schema/mutation suites as well; the driver should list their exact invocations and outcomes. `--contracts` must pass with no expected failures. `--product-gaps` must enumerate precise classified gaps; add `--require-product` to demonstrate their actual nonzero red status without treating that nonzero as an H1 oracle failure. The driver must test every registered case even when another case has a product gap. Retain full per-test diagnostics, not only counts.

Acceptance checklist, all executable:

* Every selected source reference is a real use-site with actual path/constructor/span/name/namespace and a source-controlled target or precise non-bound result.
* Every relevant nonselected declaration, binder occurrence, application vector and metadata boundary is independently anchored; coherent forged duplicate tables fail.
* Every honest complete future certificate and every semantic mutant pass the same strict decoder and graph validator.
* Every honest certificate passes the independent fixture checker; each one-fact mutation fails for its intended semantic code at the intended subject.
* All listed bad adapters fail the meta-contract; the correct fixture checker and correct rejecting adapter pass.
* Dune sources, support closure, stanzas, units, wrapper/private/interface distinctions, action inputs/recipes, flags, installed command derivations and actual physical outputs are authenticated independently of the certificate.
* No acceptance requires the public checker to accept a forgery; no unknown-field/no-host/blanket refusal counts as a semantic rejection.
* Product gaps are explicit and narrow. No broad expectedFailure hides programming errors. H2/H3 remain unimplemented and unaccepted by this work order.
* Final SHA is clean; changed paths respect ACL; commands and failures are reported accurately; controller lease is released; independent Astra review is requested. No push.

The new fixture bodies and Dune installation layout require compiler/build confirmation before their expectations are committed. If a control contradicts a proposed source example, stop on that exact example, preserve the diagnostic, and correct the **fixture specification** while preserving the required semantic distinction. Do not invent a target, import, member, output, or success claim to fill the gap.
