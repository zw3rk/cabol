**Use one controller-owned host-evidence foundation. Both preserved resolver implementations must be replaced.** This is allowed by the active goal’s controller ownership of the migration registry and common infrastructure. The existing [Stage 0 controller work order](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md) also grants controller-owned scripts and `test/family/**`. This does not transfer frontend implementation or language-specific sink semantics to the controller.

The shared tool should prove physical provenance, syntax coverage, declarations, lexical visibility, module exports and compilation contexts. CardaLog and Karda should retain their own source extraction, sink registries, call/value analysis, products, assertions and migration-ledger adapters.

I inspected the four requested partials and the preserved reviews. I made no files, edits or commits and ran no frontend builds. The controller was at `ceabf9fcfbab03600b416eb93fd4258d3bd49a53`, on `integration/four-language-completion-20260908`, with existing migration-ledger dirt.

1. **The failures that the replacement must prevent**

   The previous reviews already establish real physical/application coverage. They do not establish declaration or resolution correctness.

   - R7a1 used leaking environments and guessed opened-module members. Its checker repeated the producer and accepted coherent ownership, scope and Git-provenance forgeries.
   - R7a2 omitted polymorphic-variant and loop binders, nested signature declarations and functor-bound modules. It accepted wrong declaration links, invented binders/scopes, deleted interfaces, modified arguments and resolved-to-unresolved changes. Its Make verifier regenerated submitted evidence.
   - R7a3 regresses further. [foundation_analyzer.py](/tmp/cardalog-stage0-r7a3.rPMZ2o/foundation_analyzer.py:15) assigns `binds=22911` and `mods=315`, then fabricates 20 module rows under nonexistent `src/cardalog/functor-results`. Its checker independently repeats those arithmetic adjustments and fabricated rows. Its OCaml walker emits counts where declaration records are required.
   - Karda R9 [scope_graph.py](/tmp/cabol-karda-stage0-r9.L9dwJB/scope_graph.py:1) marks every application unresolved. [test_scope.py](/tmp/cabol-karda-stage0-r9.L9dwJB/test_scope.py:1) asserts that blanket state. This is a physical index, not Milestone 2’s resolver.

   Preserve these as immutable failure specimens. Reuse their verified physical selectors and independent review cases as regression inputs, after source verification. Do not reuse their semantic reports, “derived” totals, ownership maps or resolver implementations.

2. **The exact shared boundary**

   A static application has an expression as its callee. It does not necessarily name a statically identifiable function.

   For example, `direct.evaluate x` has a `Pexp_field` callee. The foundation must resolve references in `direct`, retain the field projection and create a precise value-flow obligation. It must not invent `Cabol_cardalog.evaluate`, infer a module from the dotted printed text, or classify the site as an external lexical gap.

   Likewise:

   - A parameter used as a callee has a resolved parameter declaration. Its runtime function value is a later obligation.
   - An anonymous function used as a callee has a known function-expression node.
   - A functor application has a real source module declaration and a derived result export view.
   - An unpacked module can have a known signature but an unknown implementation identity.
   - A genuinely absent name in a closed environment is a proved lookup failure.
   - An unavailable compilation context is an explicit context obligation.
   - An unsupported analyzer construct is a blocking analyzer failure.

   These cases must have different constructors. An undifferentiated `"unresolved"` string is insufficient.

   Accepting the shared engine is separate from accepting either lane’s census. Every required context must be supplied and checked before the affected lane checkpoint passes. Dynamic targets do not excuse missing local lexical resolution; finite source computations do not become external dependencies.

3. **Concrete representation and source identity**

   The following is the required shape. Names can change, but none of these distinctions may disappear:

   ```ocaml
   type digest = string                    (* Full SHA-256. *)

   type edge =
     | Field of string
     | Element of string * int             (* Actual AST list position. *)

   type node_path = edge list

   type source_ref = {
     repo_path : string;
     git_mode : string;
     git_oid : string;
     sha256 : digest;
     bytes : int;
   }

   type host_origin =
     | Physical of source_ref
     | Virtual of {
         derivation : digest;
         payload_sha256 : digest;
         context : digest;
       }

   type span = {
     start_byte : int;
     end_byte : int;
     ghost : bool;
   }

   type node_ref = {
     host : digest;
     path : node_path;
     constructor : string;
     span : span;
   }

   type namespace =
     | Value | Module | Module_type | Type
     | Constructor | Record_label
     | Class | Class_type | Instance_variable | Method

   type decl_origin =
     | Source of {
         owner_node : node_ref;
         name_occurrences : node_ref list;
       }
     | Imported_signature of {
         package : digest;
         signature_digest : digest;
         signature_path : node_path;
       }

   type declaration = {
     id : digest;
     namespace : namespace;
     name : string;
     origin : decl_origin;
     binding_group : digest;
     declared_type : node_ref option;
   }

   type exposure =
     | Direct of digest
     | Alias of { alias_decl : digest; target : digest }
     | Included of { include_node : node_ref; target : digest }
     | Wrapped_export of { unit_id : digest; target : digest }
     | Constrained_export of {
         constraint_node : node_ref;
         signature_decl : digest;
         implementation_target : digest option;
       }
     | Functor_export of {
         application : node_ref;
         result_signature_decl : digest;
         substitution : digest;
       }

   type scope_kind =
     | Compilation_unit | Structure | Signature
     | Let_body | Recursive_group | Function_parameter
     | Case | For_body | Local_module | Local_open
     | Functor_parameter | Object_body | Class_body | Type_binder

   type scope = {
     id : digest;
     parent : digest option;
     introducer : node_ref;
     kind : scope_kind;
   }

   type event =
     | Enter of scope
     | Bind_group of digest * declaration list
     | Open_view of node_ref * digest
     | Include_view of node_ref * digest
     | Reference of node_ref * namespace * Longident.t
     | Exit of digest

   type lookup_step =
     | Lexical_binding of digest
     | Open_member of node_ref * digest
     | Module_member of digest * digest
     | Follow_exposure of digest
     | Compilation_import of digest
     | Restrict_signature of digest

   type resolution =
     | Bound of { target : digest; proof : lookup_step list }
     | Absent of { namespace : namespace; searched_environment : digest }
     | Needs_value of { expression : node_ref; references : digest list }
     | Needs_context of { context_obligation : digest }
     | Analysis_blocker of { occurrence : node_ref; feature : string }

   type argument = {
     position : int;
     label : Asttypes.arg_label;
     expression : node_ref;
   }

   type application = {
     node : node_ref;
     callee : node_ref;
     arguments : argument list;
     environment : digest;
     callee_resolution : resolution;
   }
   ```

   Add explicit records for **every** expression/form, pattern, parameter, guard, binding operator, structure/signature item, module expression/type, declaration, open and include. Record children with their actual field roles. Preserve type ASTs, qualified type references, labels, optionality, defaults and result types. Preserve constants using compiler-decoded values; source spans still identify their original bytes.

   Source declaration IDs are domain-separated hashes over:

   ```text
   schema version
   host identity
   namespace
   declaration owner AST path
   binding role
   exact name occurrence paths
   ```

   Host identity includes source content identity and repository-relative origin. Compilation-unit IDs additionally include build-context identity.

   Structural list positions are legitimate identity components. Global traversal counters, temporary paths, timestamps and name-based synthetic locations are not. Byte spans alone are insufficient because ghost nodes and distinct AST nodes can share spans.

   Keep source binder occurrences separate from logical bindings:

   - `p as x` retains the binders inside `p` and the alias binder.
   - Both arms of an or-pattern retain their occurrences. Matching names become one branch binding with two occurrence proofs; incompatible binder sets are rejected.
   - A loop binder is collected once through its pattern owner.
   - `module M = Map.Make(String)` creates one source declaration for `M`. Its result members are `Functor_export` records tied to actual signature declarations. They are never additional source declarations.

   Counts are computed from checked records for display. The generator and verifier must contain no CardaLog/Karda totals or corrective arithmetic.

4. **Traversal, events and scope rules**

   Pin OCaml **5.3.0**, which is the installed compiler I verified. Use `Parse.implementation` and `Parse.interface`; initialize the lexbuf location with the repository-relative path.

   Use a producer traversal with explicit exhaustive matches over the installed `Parsetree` constructors. Build with fatal non-exhaustive and redundant-match warnings. Every child is visited once under a declared structural edge. Do not manually collect a child and then let `Ast_iterator.default_iterator` collect it again.

   Maintain persistent environments. Entering a child scope receives an immutable parent snapshot. Returning a child result cannot mutate the parent.

   An environment is an ordered sequence of namespace deltas. **Bindings and opens participate in the same source-order lookup.** A later open can hide an earlier value when that module exports the value. If the latest open lacks the member, lookup continues through earlier deltas. Separate “locals always win” and “last open wins” tables are both wrong.

   Required rules:

   | Construct | Required visibility |
   |---|---|
   | Nonrecursive `let … and …` | Every RHS sees the same incoming environment. No sibling/new binding is visible in an RHS. Introduce the entire group for the body or following structure items. |
   | Recursive value group | Introduce the complete group before visiting every RHS and the body. Record the actual recursive flag. |
   | Function parameters | Process parameters in source order. A default sees preceding parameters, not its own binder or later parameters. Introduce each pattern after its default. Record newtype parameters in the type namespace. |
   | `Pfunction_cases` | Every case gets a fresh child of the parameter environment. |
   | `match` / `try` | Scrutinee/protected expression uses the incoming environment. Each case gets its own pattern binders for guard and RHS. Nothing escapes to sibling cases. |
   | `let*` / `and*` | Resolve each operator at its source occurrence. Visit all RHSs in the incoming environment; introduce all patterns only in the body. Do not fabricate `Pexp_apply` nodes for desugaring. |
   | `for` | Both bounds see the incoming environment. The loop pattern is visible only in the body. |
   | Tuple, record, array, constructor and polymorphic-variant patterns | Recursively collect every child binder. Constructor existential names enter the appropriate local type scope. |
   | Alias, constraint, lazy, exception and effect patterns | Traverse all children. Effect operation and continuation patterns both contribute binders. |
   | `Ppat_unpack` | Introduces a module binding, not a value. Package annotations define a signature view when available. |
   | `Ppat_open` | Its module view affects pattern interpretation only. Its binders have the enclosing binding construct’s visibility. |
   | Ordinary structure module | Analyze its RHS against the incoming environment. Introduce the module afterward. Body values never leak outward. |
   | `let module` | Same RHS rule; introduce the module only in the expression body. |
   | Recursive modules | Predeclare the group’s explicit signature views; check each body against the group environment. Preserve SCC edges and reject unsupported/invalid cycles. |
   | Module aliases | Capture the resolved module identity at the alias declaration. Later shadowing of its original spelling cannot retarget the alias. |
   | Module constraints | Analyze the implementation internally, then expose only the constrained signature. Hidden members cannot fall through to an older same-named module. |
   | Module/local opens | Resolve the complete module expression, including nested paths and `open struct`. Open exports become a lexical delta; they do not become enclosing public exports. |
   | Includes | Resolve the expression/signature and introduce explicit reexport edges in source order. Preserve the original declaration identities and include provenance. |
   | Functors | Parameter signature is resolved in the outer environment. Named parameter is visible only in the result body/signature. Application substitutes the formal signature view; the result remains tied to the actual application and template declarations. Handle `Pmod_apply_unit` separately. |
   | Module unpack/pack | Traverse the value/module expression. A known package signature proves member availability, not the concrete implementation or sink identity. |
   | Interfaces | Recurse through nested signatures, module types, functor results, recursive groups, includes and `module type of`. Process opens and substitutions in order. Distinguish value, type, module and module-type namespaces. |
   | Externals | `Pstr_primitive` and `Psig_value` create value declarations with their real types and primitive lists. |
   | Types/extensions/exceptions | Record type, constructor and label declarations and namespace references. Local exceptions are confined to their body. |
   | Classes/objects | Handle `Pcl_fun`, `Pcl_let` and local opens with their analogous lexical rules. Record self, instance variables, methods and inheritance aliases separately. Use separate initializer and method environments; methods see the completed instance-variable environment, while initializer expressions cannot use self/instance variables as ordinary outer values. |
   | Attributes and extensions | Inventory metadata separately. Attribute payload syntax is not executable application evidence. Unexpanded executable extensions or preprocessing that can change bindings create exact blockers until their transformation is authenticated. |
   | Remaining expressions | Traverse every child, preserving lexical snapshots. Sequence/branches do not make nested declarations escape. Record field projections, sends, applications, constraints and coercions explicitly. |

   The object/class rules must have compiler controls. OCaml itself maintains distinct value and method environments; treating an object as an ordinary structure is incorrect. See the pinned [OCaml 5.3 class checker](https://raw.githubusercontent.com/ocaml/ocaml/5.3.0/typing/typeclass.ml).

   This pseudocode fixes the central implementation seam:

   ```ocaml
   let visit_group env owner recursive bindings visit_body =
     let declarations =
       List.concat_mapi
         (fun i vb ->
           pattern_bindings
             ~owner:(child owner (Element ("binding", i)))
             vb.pvb_pat)
         bindings
     in
     let body_env = introduce_group env owner declarations in
     let rhs_env =
       match recursive with
       | Recursive -> body_env
       | Nonrecursive -> env
     in
     List.iteri
       (fun i vb ->
         visit_binding_constraint rhs_env vb.pvb_constraint;
         visit_expr rhs_env
           (child owner (Element ("rhs", i))) vb.pvb_expr)
       bindings;
     visit_body body_env

   let visit_parameters env owner parameters body =
     let body_env =
       List.fold_left
         (fun env (i, parameter) ->
           let here = child owner (Element ("parameter", i)) in
           match parameter.pparam_desc with
           | Pparam_newtype name ->
               introduce_type_parameter env here name
           | Pparam_val (label, default, pattern) ->
               record_parameter here label default pattern;
               Option.iter (visit_expr env (child here (Field "default")))
                 default;
               introduce_group env here (pattern_bindings ~owner:here pattern))
         env (List.mapi (fun i p -> i, p) parameters)
     in
     visit_function_body body_env body

   let visit_case env owner case =
     let case_env =
       enter_scope env owner Case
       |> fun env ->
          introduce_group env owner
            (pattern_bindings ~owner case.pc_lhs)
     in
     Option.iter (visit_expr case_env (child owner (Field "guard")))
       case.pc_guard;
     visit_expr case_env (child owner (Field "rhs")) case.pc_rhs
     (* Return no environment delta to the caller. *)

   let visit_letop env owner binding =
     let operators = binding.let_ :: binding.ands in
     List.iteri
       (fun i op ->
         let here = child owner (Element ("operator", i)) in
         record_operator_reference env here op.pbop_op;
         visit_expr env (child here (Field "rhs")) op.pbop_exp)
       operators;
     let declarations =
       List.concat_mapi
         (fun i op ->
           pattern_bindings
             ~owner:(child owner (Element ("operator", i)))
             op.pbop_pat)
         operators
     in
     visit_expr (introduce_group env owner declarations)
       (child owner (Field "body")) binding.body
   ```

   `pattern_bindings` must exhaustively match every `pattern_desc`; it must return records and occurrence paths, never a count.

5. **Dune, imports and compilation contexts**

   A physical file, a compilation unit and a library export are different objects.

   Define a unit key from workspace/context, Dune source/stanza identity, compilation group and OCaml unit name. Resolve ownership from this key and the source/rule edges. Never use a repository-wide lowercase-basename table.

   Implement this algorithm:

   1. Read the trusted pinned Git tree. Select the lane’s physical rows using a reviewed profile supplied independently of the report.
   2. Build a **separate support closure** containing governing `dune-project`, workspace settings, ancestor Dune files, included stanza files, library dependencies, module/interface sources, copy sources and generated-rule inputs.
   3. Parse source-located S-expressions with the installed parser library. Support the actual pinned syntax and reject unsupported syntax explicitly. Dune has lexical features beyond generic S-expressions; do not silently call Parsexp a complete Dune parser. Test the admitted lexical subset against the installed Dune parser. See [Dune lexical conventions](https://dune.readthedocs.io/en/stable/reference/lexical-conventions.html).
   4. Evaluate actual stanza fields: library/public names; wrapped/private modules; explicit/default module sets and ordered-set subtraction; executables/tests and entry modules; library dependencies; `include`, relevant directory rules, flags and environment; `copy_files`/`copy_files#`; rules, targets and dependencies.
   5. Resolve paths relative to the stanza’s directory. Expand globs against the pinned tree. Authenticate every included file and stanza span. Detect missing inputs, include cycles, ownership conflicts and unsupported variables.
   6. Pair `.ml` and `.mli` within the same unit context. The interface controls external exports. Without an interface, derive syntactic structure exports, retaining any type/member obligations that require more information.
   7. Build library export views. A generated wrapper is a **derived Dune export view**, tied to its stanza and actual members. Private members remain internally available where build visibility permits; they are not automatically public imports.
   8. Apply actual compiler flags, including implicit Stdlib, `-nopervasives`, `-open` and explicit include paths. The Karda internal test’s explicit `.cabol_karda.objs/byte` access must be recorded as internal build visibility, not public API evidence.
   9. Resolve imported standard/package signatures from pinned, authenticated Nix interfaces or CMIs using compiler-libs. Give them `Imported_signature` origins. Do not invent source offsets or trust ambient `_build` CMTs.
   10. Resolve nested module paths component by component. A member must exist in the selected namespace and exported signature view. Type `List.t` cannot satisfy a value lookup.

   Specifically preserve the distinction between `cabol_karda`/`cabol.karda`, `karda_main`, copied `family_frozen_data`/`family_strict_json`, generated CLI-path modules, and `Cabol_cardalog.Surface`.

   Build-context evidence needs explicit constructors:

   ```ocaml
   type compilation_context =
     | Dune_context of {
         stanza : node_ref;
         unit_id : digest;
         imports : digest list;
         flags : digest;
       }
     | Command_context of {
         command_occurrence : node_ref;
         input_derivation : digest;
         argv_derivation : digest;
         imports : digest list;
       }

   type generated_origin =
     | Copy of { rule : node_ref; source : source_ref }
     | Action of {
         rule : node_ref;
         inputs : digest list;
         recipe : digest;
       }
   ```

   The two CardaLog installed-client fixture files and Karda’s `clients/*.ml` do not acquire Dune ownership merely because an ancestor contains `dune`. Their compile commands in the test harness supply their contexts.

   Start with a bounded, independently replayed build-context slice: literal arguments, formal/actual substitution, path joining/copying, quoting, and the exact finite formatting operations used by those compile harnesses. Generated modules require authenticated action recipes or generated bytes. An opaque shell action cannot justify invented exports.

   This is an explicit dependency within the foundation package. If a generated/installed context cannot yet be reconstructed, retain the complete physical/local declaration evidence and report the exact context obligation. **Do not pass CardaLog R7a4 or Karda R9 M2 while a required context remains unproved.**

6. **Independent checker and certificate**

   The checker may share:

   - compiler-libs parsing;
   - wire types and JSON decoding;
   - SHA-256 implementation;
   - low-level byte-reading utilities.

   It must not import producer traversal, binder collection, environment construction, resolution, Dune ownership or export-building modules.

   Use different reconstruction strategies:

   - **Producer:** explicit AST traversal → scope/event graph → resolution certificates.
   - **Checker:** independently parse original source; recursively reconstruct declarations, namespace environments and Dune views; check every supplied resolution against that independently constructed environment. Use a separate `Ast_iterator` coverage walk to cross-check raw node categories and occurrence multiplicity.

   The checker enumerates expected obligations **before** reading supplied tables. It compares exact identities and facts, not only their counts. It must detect deletion of an unreferenced declaration, a whole host subtree, a module export, an argument or an entire unresolved obligation.

   The certificate contains:

   ```text
   trusted-input references
   physical rows
   support inputs and derivation edges
   host records
   syntax nodes and child edges
   pattern occurrences and logical declarations
   scope records and event order
   compilation units and contexts
   interface/module export views
   applications and exact argument vectors
   identifier references and resolution proofs
   precisely typed remaining obligations
   ```

   Use strict schema decoding: reject unknown fields, duplicate keys/IDs, invalid enum values, orphan references and unproved semantic fields. Names such as `"complete"` or `"purpose"` cannot hide in unchecked nested objects.

   Canonical JSON uses sorted object keys and deterministic table ordering; ordered language constructs retain source order. Empty source strings remain legal data. Separate canonical semantic artifacts from operational logs.

   The verifier receives its authority independently:

   ```text
   verify --authority trusted-profile.json
          --source-root pinned-source
          --report supplied-certificate.json
   ```

   It must not take its trusted pin, selectors or accepted imports from the candidate report.

   `verify` has **no generation dependency**. It opens supplied artifacts read-only, hashes them before and after, and fails on changes. Temporary reconstruction output goes to a distinct directory. Reproduction generates into two fresh directories; verification does not repair either.

   Seal artifacts with a separate manifest containing their hashes, source/toolchain pins, tool commit and command evidence. Avoid a report/evidence hash cycle.

7. **Ready work order: `WO-CONTROLLER-STAGE0-HOST-EVIDENCE-R1`**

   **Owner and scope.** Controller dependency, implemented by Luna in one task-qualified isolated worktree. Source census authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`; tool implementation base is the controller commit frozen at dispatch. Use the current goal’s Luna/Astra rules. One milestone per bounded dispatch; independent Astra acceptance at the checkpoints below.

   Suggested exact write ACL:

   ```text
   scripts/host_evidence/**
   test/family/host_evidence/**
   Makefile                         # Only the named driver targets.
   ```

   Controller integration owns work-order/status updates. No language source/test/example edits, dirty-ledger edits, shared-checker changes, previous-package edits or pushes.

   Suggested layout:

   ```text
   scripts/host_evidence/
     Makefile
     wire.ml
     identity.ml
     trusted_inputs.ml
     producer/
       syntax_index.ml
       pattern_bindings.ml
       scope_events.ml
       module_views.ml
       dune_graph.ml
       compilation_contexts.ml
       generate.ml
     checker/
       source_coverage.ml
       source_bindings.ml
       lexical_check.ml
       module_check.ml
       dune_check.ml
       certificate_check.ml
       verify.ml
     driver.py
   test/family/host_evidence/
     syntax/
     scopes/
     modules/
     dune/
     mutations/
     test_host_evidence.py
   ```

   Keep modules below roughly 1,000 lines. The source authority and lane profiles are inputs, not constants embedded in the generic engine.

   **Milestone A — red contract and schema.**

   Commit executable red fixtures and strict schema/ID definitions. Tests must inspect actual emitted records. Preserve failures against the prior implementations through read-only adapters. Missing records fail; they are not N/A.

   Required positive/negative pairs include:

   - scope entry/exit, recursive/nonrecursive simultaneous bindings;
   - parameter shadowing and ordered optional defaults;
   - every pattern constructor, especially polymorphic variants, aliases, or-patterns, unpack/effect patterns and loops;
   - guards, let-operators, nested/local modules and opens;
   - earlier/later opens, fallback to earlier opens, unknown members;
   - constrained modules hiding a formerly available member;
   - alias capture across subsequent rebinding;
   - value/type namespace collision;
   - externals, nested signatures and `For_test`;
   - real `Map.Make`/`Set.Make` declarations;
   - module aliases/includes/functors, signatures/substitution, classes/objects;
   - attributes versus executable syntax;
   - direct/partial/callback applications and exact labelled/optional argument vectors;
   - Dune directory collisions, wrappers, private members, `.mli` hiding, copies, generated modules, flags and installed-client contexts;
   - `direct.evaluate` as a projection, never a module identifier.

   Freeze compiler-controlled expected bindings using tiny source fixtures. Where useful, independently inspect Typedtree identifiers from these tiny fixtures; do not build the repository to obtain CMTs.

   **Milestone B — exhaustive source records.**

   Implement physical inputs, all syntax records, actual declaration occurrences and deterministic IDs. Implement the independent raw coverage/binder checker in the same milestone. Commit only after exact source-record tests pass.

   **Checkpoint:** fresh Astra reviews the immutable B commit. Counts alone cannot pass.

   **Milestone C — lexical environments.**

   Implement all scope rules above with paired exact-declaration tests. The tests must show which declaration each reference selects before, within and after a scope. Implement definitive absent-member evidence and precise callee-expression obligations.

   **Milestone D — Dune, signatures and compilation contexts.**

   Implement ownership/support closure, module export elaboration, imports and the bounded generated/installed context proof slice. Resolve real CardaLog/Karda module identities. No field is accepted merely because it agrees with another supplied view.

   **Checkpoint:** fresh Astra reviews C–D against the complete B base.

   **Milestone E — coherent mutations and immutable verification.**

   Implement independent semantic certificate checking and strict no-omission comparison. Mandatory well-formed attacks recompute all IDs, links, counts and content hashes:

   - wrong Git path/blob or file mode;
   - invented/changed source declaration;
   - wrong declaration selected at a real reference;
   - invented scope or changed source order;
   - deleted unreferenced binder/interface/module/open/include;
   - hidden private/member exposure;
   - alternate library retaining the original sink spelling;
   - argument deletion/label/default alteration;
   - application/form/pattern duplication and deletion;
   - resolved reference replaced by unresolved;
   - real analysis/context obligation deleted or relabelled external;
   - forged Dune path/span/hash, wrong copy source or generated rule;
   - fabricated functor-result declaration;
   - whole host/subtree deletion;
   - invented semantic completion fields;
   - a verifier that rewrites its input.

   Add honest positive certificates for every attack family. Mutation drivers fail if any false certificate is accepted.

   **Milestone F — lane adapters and sealed reproduction.**

   Add source-profile adapters, rebuild both frozen source scopes, verify exact occurrence compatibility, run clean reproduction and seal the candidate. No old semantic report may be read. Prove this by deleting/replacing those reports and the migration ledger in separate reproduction inputs.

   **Final checkpoint:** fresh Astra accepts the exact tool commit, profile hashes and output hashes.

   Each milestone is a meaningful local commit. A rejected or unfinished milestone stays partial; the worker reports its first failing assertion, source reproduction and next bounded action.

   Add these root Make targets, with self-documenting `##` comments:

   ```text
   host-evidence-build
   test-host-evidence-syntax
   test-host-evidence-scope
   test-host-evidence-dune
   test-host-evidence-checker
   test-host-evidence-mutations
   host-evidence-generate
   host-evidence-verify
   test-host-evidence-reproducibility
   host-evidence-seal
   ```

   Exact bounded commands after the driver exists, from the task worktree:

   ```sh
   timeout 180 nix develop -c make -j1 host-evidence-build
   timeout 180 nix develop -c make -j1 test-host-evidence-syntax
   timeout 180 nix develop -c make -j1 test-host-evidence-scope
   timeout 240 nix develop -c make -j1 test-host-evidence-dune
   timeout 240 nix develop -c make -j1 test-host-evidence-checker
   timeout 600 nix develop -c make -j1 test-host-evidence-mutations

   timeout 300 nix develop -c make -j1 host-evidence-generate \
     AUTHORITY="$AUTHORITY" SOURCE_ROOT="$SOURCE_ROOT" OUT="$OUT"

   timeout 300 nix develop -c make -j1 host-evidence-verify \
     AUTHORITY="$AUTHORITY" SOURCE_ROOT="$SOURCE_ROOT" \
     REPORT="$OUT/certificate.json"

   timeout 600 nix develop -c make -j1 test-host-evidence-reproducibility \
     AUTHORITY="$AUTHORITY" REPO="$REPO"

   timeout 60 nix develop -c make -j1 host-evidence-seal \
     REPORT="$OUT/certificate.json"

   git diff --check
   ```

   `$AUTHORITY`, `$SOURCE_ROOT`, `$OUT` and `$REPO` are frozen dispatch inputs. If already in the matching Nix shell, omit `nix develop -c`.

   Every driver also bounds subprocesses: 10 seconds per host parse or tiny compiler control, 60 seconds per individual certificate check, and the declared aggregate bound. Capture full logs. Compile only the standalone host tool and tiny fixtures. Any Dune build uses `-j 1`; no full frontend or Lean build is part of this order.

8. **Exact lane migration**

   **CardaLog R7a4**

   - Create a new package. Preserve R7a1–a3 unchanged.
   - Supply its reviewed physical selection profile at the existing source pin.
   - Consume the accepted shared certificate through a versioned adapter.
   - Remove the local AST inventory, binder arithmetic, Dune basename resolver, synthetic functor rows and blanket lexical gaps from the production path.
   - Reconstruct the known physical path set and application span multiset from source. The previously verified 171 rows and 36,198 application spans are compatibility observations, not algorithm inputs.
   - Check actual source declaration records, including the omitted variant/loop binders, nested `For_test` declarations and functor-bound modules. Do not enforce R7a3’s fabricated row schema.
   - Close the two installed-client compilation contexts from their actual harnesses.
   - Keep R7b source/call value flow and R7c assertion/product analysis as explicit later work. The shared certificate neither generates nor closes those semantics.
   - Obtain an immutable R7a4 Astra review before R7b begins.

   **Karda R9 Milestone 2**

   - Retain R9’s physical evidence only as comparison evidence.
   - Replace `scope_graph.py` and the blanket-unresolved test with the accepted shared engine and exact declaration/context assertions.
   - Independently reconstruct the 206 physical rows and prior 38,208 span multiset.
   - Prove the actual Karda library/executable contexts, wrapped/private boundaries, copied family helpers, generated CLI modules and physical installed-client inputs.
   - A local `compile_auto` must select its local declaration. `Cabol_cardalog.Surface` must remain CardaLog. Neither case may be mapped by spelling.
   - Freeze the shared tool commit, authority profile, certificate and context proofs. Obtain the required M2 Astra checkpoint.
   - R9 M3 then implements finite value/call flow. M4 establishes virtual installed hosts and their actual payloads; each proved virtual payload is fed back through the same host engine with its verified command context.
   - R9 products/assertions, all historical semantic attacks and exact shared-ledger projection remain required. Shared host acceptance does not close them or authorize editing the accepted reconciliation checker.

   This foundation removes duplicated scope implementations while preserving both language lanes’ semantic ownership. Its first acceptance claim must be precise: **source and lexical evidence verified for the supplied contexts**. Full census completion follows only after the language-owned semantic obligations and shared projection also pass.
