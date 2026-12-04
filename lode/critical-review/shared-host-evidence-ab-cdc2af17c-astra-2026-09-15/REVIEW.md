**REJECT A–B** at `cdc2af17c432111a74c1f8992f7698ce3508adaa`.

Reviewed the exact range `fd3924858fe1425819aabd07b690220ad079db85..cdc2af17c`, frozen work order, and full design authority. The candidate remained unchanged. The build/test lease is released.

1. **P1 — The checker accepts incomplete and forged source records.**  
   [source_bindings.ml:63](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:63) reads submitted tables before reconstructing source. It compares constructor totals and binder `(name, start, end)` multisets. It never reconstructs or checks declarations, application vectors, obligations, or logical binding identities. [source_coverage.ml:19](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_coverage.ml:19) does not even count pattern constructors.

   All these independent attacks returned **exit 0, `ok`**:

   - Delete every application or obligation.
   - Delete an application argument.
   - Delete an unreferenced module declaration.
   - Change a declaration ID and consistently update its occurrence links.
   - Duplicate a pattern node or whole host.
   - Fabricate a binder path or logical binding link.
   - Change a source span to byte `999999`, recomputing child hashes.
   - Delete a constant subtree and its incoming edge.
   - Replace an entire application subtree with another subtree, updating paths and child hashes while preserving constructor totals.

   **Correction:** independently reconstruct the exact expected source records before decoding tables. Compare identities, paths, constructors, source facts, children, declarations, occurrences, arguments, and obligations. Enforce uniqueness and referential integrity. Keep the separate iterator count check as an additional check.

2. **P1 — A’s capability contracts are self-fulfilling.**  
   [test_host_evidence.py:107](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/test_host_evidence.py:107) and lines 111–114 make all 15 generated capability tests pass when the executable exists. They never invoke it or inspect records. The negative matrix and prior-failure specimens contain descriptive strings, not executable attacks or adapters.

   Compiler controls stop after parsing at line 35. Independent typing controls found five supposed positive `.ml` fixtures invalid:

   - `applications_and_metadata.ml`: `List.map` rejects `~f`.
   - `bindings_and_scopes.ml`: unbound simultaneous-binding `x`.
   - `classes_objects.ml`: unbound class type variable.
   - `complete_surface.ml`: incompatible or-pattern binders.
   - `pattern_matrix.ml`: incompatible or-pattern binders.

   The designated `negative_patterns.ml` is explicitly skipped. Interfaces and Dune controls are not exercised by A. The Dune fixtures do not establish the promised collision, private-module, flags, or installed-client cases. The projection fixture does not contain a projection **application**.

   **Correction:** replace executable-existence assertions with actual positive/negative record assertions. Use valid tiny compiler controls and separately identified negative controls. Freeze executable future C–D contracts as explicit red work; do not report them passing merely because B exists.

3. **P1 — B omits structural children and fails valid interface/class forms.**  
   [syntax_index.ml:102](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:102) ignores `Psig_include`. Recursive signature traversal emits a module type at `module[i]`, but [line 238](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:238) looks for `module[i]/module_type`.

   Verified compiler-valid reproductions:

   ```ocaml
   include sig val included : int end
   ```

   Generation succeeds; checking fails with missing signature/type records.

   ```ocaml
   module rec A : sig val x : int end
   and B : sig val y : int end
   ```

   Generation exits 2 with `Fatal error: exception Not_found`.

   ```ocaml
   class c = let x = 1 in object method get = x end
   ```

   Checking fails because the producer omitted its `value_binding`.

   Existing positive reports contain **13 nodes whose immediate structural parent is absent**, across five fixtures. Missing parents include attribute payloads, constructor arguments, variant rows, constraints, and function-case bodies. [add_edges:269](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:269) silently drops these connections.

   **Correction:** represent every required structural wrapper and child edge explicitly. Add exact positive fixtures for signature includes, recursive signatures, class bindings, and each missing-parent family.

4. **P1 — Logical declaration coverage remains incomplete; invalid or-patterns are accepted.**  
   [syntax_index.ml:66](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:66), lines 70, 75, 83, 98, and 139–255 omit required declaration families.

   A compiler-valid independent fixture generated and checked successfully while omitting:

   - The function newtype `a`.
   - Functor parameter module `X`.
   - Local module `L`.
   - Type-extension constructor `E`.
   - Class instance variable `v` and methods `m`/`n`.
   - Nested declarations within the structure’s module-type declaration.

   Every emitted declaration has `declared_type=None`. Binding-group hashes also omit host identity and do not represent simultaneous groups.

   [add_pattern_decls:116](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:116) groups names without checking compatible or-pattern arms. Both generation and checking accept:

   ```ocaml
   let bad (`A x | `B) = x
   ```

   OCaml typing rejects it. The valid paired form ``(`A x | `B x)`` passes, retaining two occurrences.

   **Correction:** enumerate every source declaration family through its actual owner and name paths. Preserve declared types and real group identity. Check or-pattern binder compatibility before forming logical declarations. Keep correct unpack, effect, loop, alias, and or-pattern occurrence behavior under exact paired tests.

5. **P1 — Physical Git provenance is not authenticated.**  
   [trusted_inputs.ml:4](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/trusted_inputs.ml:4) hashes CLI-selected working files with `git hash-object`, hardcodes `git_mode="100644"`, and accepts an `untracked:` fallback. There is no independently supplied pinned tree or tree-membership check.

   In the independent fixture repository, `git ls-files --stage good_or.ml` reports **100755**. Generation reports **100644**, and checking accepts it. Untracked fixture files also receive accepted physical Git identities.

   **Correction:** authenticate repository-relative path, blob, mode, and bytes against independently supplied Git authority. Reject mismatches and unsupported physical origins. Use explicit temporary Git fixture authority for tests.

6. **P1 — The source schema discards required facts and misclassifies metadata.**  
   [wire.ml:12](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/wire.ml:12) gives syntax records only a node and children. The producer collapses actual structure/signature/module/class constructors into generic category strings. It discards identifier paths, decoded constant values, recursive flags, parameter labels, primitive names, field selectors, and other required source properties.

   [syntax_index.ml:18](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/producer/syntax_index.ml:18) traverses metadata using executable traversal. This compiler-valid control has no executable application:

   ```ocaml
   let id x = x
   [@@@meta let metadata_only = id 1]
   let f x = x
   ```

   Its accepted report contains one executable application. Conversely, structure-extension payloads are skipped without the required exact blocker.

   All applications also receive invented environment hashes and blanket `Needs_context` values, asserted by [test_host_evidence_b.py:109](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/test_host_evidence_b.py:109).

   **Correction:** retain complete typed source facts and distinguish metadata from executable syntax. Represent B’s pending lexical analysis honestly without claiming reconstructed environments or treating every callee as a missing compilation context. This does not require implementing C resolution.

7. **P1 — Strict schema enforcement is incomplete and inconsistent.**  
   [source_bindings.ml:10](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:10) ignores bundle schema and unknown root fields. The checker accepts `complete: true`, an invented host schema, duplicate hosts, and an invented obligation kind.

   Independently calling Python `strict_bundle` accepts an unknown resolution constructor, invalid declaration namespace, duplicate declaration, and orphan child digest. [contract.py:178](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:178) derives paths from dictionary insertion order: sorting an otherwise valid report’s JSON keys causes a false “duplicate node” rejection.

   **Correction:** enforce closed variants, required fields, all duplicate IDs/keys, supported schemas, reference integrity, and source-bounded spans throughout. Decode edges by named fields. Test canonical JSON round trips. Preserve valid zero-width and ghost spans; those positive controls currently pass.

8. **P2 — The Makefile change exceeds its ACL and changes default behavior.**  
   [Makefile:1](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/Makefile:1) removes unrelated `update-golden-sourcemap-candidates` and `audit-golden-sourcemap-candidates` entries from `.PHONY`. Placing `host-evidence-build` at line 3 makes bare `make` build the tool instead of showing `help`.

   **Correction:** restore unrelated declarations and retain `help` as the first default target. All other changed paths are within the named directories.

Verification used the existing matching shell: OCaml **5.3.0**, Dune **3.18.2**.

| Command | Outcome |
|---|---|
| `timeout 180 make -j1 host-evidence-build` | Exit 0 |
| `timeout 180 make -j1 test-host-evidence-syntax` | Exit 0; 22 A tests and 4 B tests |
| `timeout 240 make -j1 test-host-evidence-checker` | Exit 0; 1 test |
| Independent probe script, 10-second subprocess bounds | Reproduced findings above |
| `git diff --check fd3924858fe1425819aabd07b690220ad079db85..cdc2af17c` | Exit 0 |
| Final HEAD/status | Exact candidate; clean |

The configured Dune flags make warnings 8 and 11 fatal. No producer traversal is imported by the checker, and no corrective census totals were found. These useful properties do not compensate for the missing independent reconstruction.

Reproduction script, commands, compiler diagnostics, submitted mutations, original reports, and results are retained in [the evidence directory](/tmp/host-evidence-ab-astra-cdc2af17c.DAln4T), especially [probe.py](/tmp/host-evidence-ab-astra-cdc2af17c.DAln4T/probe.py), [results.json](/tmp/host-evidence-ab-astra-cdc2af17c.DAln4T/results.json), and [probe-output.log](/tmp/host-evidence-ab-astra-cdc2af17c.DAln4T/probe-output.log).

Use bounded Luna correction commits for the contracts/schema, authenticated inputs, exhaustive source records, and independent checker. Expand the compressed traversal code into readable matches during those corrections. Freeze the corrected A–B tip for fresh review. No C–F, integration, or census acceptance follows from this review.
