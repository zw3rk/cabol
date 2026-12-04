# PasCard B05/RB independent Astra source review

**Decision: APPROVE the reviewed B05/RB source changes at `05aa1b31bec1cf5a68ea35779aa20b30a7efccf8`.** No blocking source defect was found in this bounded review. This is not approval of new CMI pins, installed inventory, frozen artifacts, a full lane gate, or whole-tree integration.

Review performed read-only by the existing Astra agent in `/Users/angerman/Projects/zw3rk/cabol-pascard-astra-completion-20260908`. HEAD and clean status were checked. No repository files were edited, no Dune build or heavyweight test was started, and no provider offload or nested agent was used. Root `CLAUDE.md` and the lane handoff were read. No applicable `CONTEXT.md` was found at the root/working ancestors or in the reviewed PasCard paths.

**Exact scope**

- `9430fa8cde56e0c51b45e50e09622ddc13c11e8c`: strict enrolled bounds and associated route/private controls.
- `82beb66c8c6c24c642332501880fd295a7515b9c`: canonical/teaching/datum context occurrence origins.
- `05aa1b31bec1cf5a68ea35779aa20b30a7efccf8`: record/narrowing owner metadata, configuration forwarding, and raw-origin behavior; preceding record RED `a73b0169a` and the current tests were inspected.
- Read the installed/publication identity seam and existing purpose/FC07 controls on which the RB evidence depends.
- The filesystem alias/umask repair is explicitly excluded. The reviewed shared paid-phase composition is accepted as a supplied dependency; this review does not repeat its backend review.

**B05 source tracing**

1. `parse_type_meta.ml:24–44,81–96` keeps token locations and an expression/statement owner in the existing private parse metadata. Owners use physical AST identity. This adds no field to the public host AST. Metadata is populated during parsing; `Parse_checked` takes and clears it under its existing mutex. The error paths reset it before returning or rethrowing, and the lock is released through `Fun.protect` (`parse_checked.ml:236–243,285–362`). The later compiler receives immutable metadata from its own detailed parse rather than consulting an ambient table.

2. `parser.mly:1167–1191` records outer context, operand, and optional datum-context token positions. The record-field, identifier, narrowing, and expression productions assign the actual owner. Narrowing transfers ownership from the old node to its replacement (`parser.mly:707–708,767–768`). The source locations are not recovered by scanning identifier strings in source text.

3. `parse_checked.ml:152–233` retains origin metadata only for Cardano expressions/statements consumed by boolean desugaring. Let substitution preserves the underlying Cardano expression object; `Not` is peeled only to identify that owner. Unused/shadowed expressions therefore cannot supply the chosen origin. Existing schema/tag rewrites preserve Cardano leaf/require identity. The local accumulator is per parse; it is not an occurrence FIFO indexed by a variable name.

4. `datum_bound_core.ml:16–74` reparses the canonical source with the existing surface parser, associates a checked requirement's owning span with its actual context identifier, and mechanically walks the CPS tree with the nearest enclosing location. A context leaf is retagged only when both the runtime variable and containing source-owner span agree. Nested location wrappers are preserved. No variable is renamed and no traversal-order queue is consumed. Canonical, teaching, and datum-shortcut final emitters call this before `compile_from_cps`; the teaching/datum runtime spelling `ctx` is supplied explicitly rather than inferred from binding order.

5. `script_record.ml:388–454` uses active parsed owners and, for datum-record legs, checks the actual field occurrence against the active located predicate. At most one signer and one validity operand can reach this backend (`lower.ml:1213–1239`). That invariant makes the phase association unambiguous: the existing signer/validity/field construction sites identify the admitted role, and the new wrapper identifies the actual source context token. This is a pre-optimization node annotation, not a FIFO or name-only reassignment after optimization. Every CPS constructor, including `TLocated`, is traversed mechanically.

6. `product_compile.ml:500–581,663` forwards the existing optional backend configuration to a sealed `Script_record_core.compile_with_source_config`. The shared implementation is injected into the already-private product unit by Dune; the public `Script_record` facade uses the same implementation and preserves its existing signatures. O0–O3 forwarding is independently exercised. Frontend-owned language/target/pretty/map policy still overrides corresponding generic configuration fields; the tests do not establish unrestricted forwarding of every config field.

7. Source-free record compilation strips location wrappers and supplies no source files, explicit map locations, or source-map output (`script_record.ml:454–489`). Source-free teaching/datum origin annotation also strips wrappers. Its older synthetic map policy is not the same as the record no-map policy, so the source-free teaching check establishes absence of invented UPLC occurrence wrappers, not universal absence of every synthetic map entry.

The origin adapter leaves term semantics unchanged. The private CPS test compares the raw fragment with the annotated fragment using `Cps_ast.semantic_equal` before code generation. Public tests compare compact serialization before/after stripping UPLC wrappers, and independently assert exact occurrence coordinates, reordered use order, filenames, output paths, derived maps, and explicit-map override behavior. These prove annotation transparency; they are not a blanket pre-change byte-baseline approval for RB semantics, which intentionally add/change bounds.

**RB source tracing**

- `Canonical_v2` sends `Enrolled_sc_fragment.bounds` into both teaching check and compile (`canonical_v2.ml:1209,1228`). Its own FC03/FC01/FC05 constructors use the strict enrolled entrypoints. The FC03 parsed cap must equal shared S8; an alternative source runtime profile is refused before fragment emission.
- `v2_teaching_core.ml:257–307` selects strict S/O/I/P constructors when called with that profile. The optional unbounded branch remains in the source-free compatibility seam. The datum shortcut forwards the same private bound value into `Datum_bound_core.compile`; it does not silently drop S8.
- `family_fc_residual.ml:90,110,124,213,241` applies O8/S8 on Claim/Cancel and Claim/Refund legs. The Cancel branch does not gain an output traversal.
- `script_record.ml:228–235` uses the shared strict signer entrypoint. No new installed helper module or public optional-bound label was introduced.
- The private FC00 test compares configured and compatibility CPS semantically and proves that selecting the profile adds no dummy ledger walk. Its public route also has over-bound unread-output/signatory success controls.

The current 12-case RB suite lazily compiles one installed artifact per route and compares exact published pretty/compact/map/fingerprint bytes with its direct lowerer, including the existing final-newline rule. All groups share the same in-memory artifact for a route. The installed files are read into that retained value and then their temporary directory is deleted. `Eval_reference.evaluate_validator_with_data` executes the artifact's direct UPLC AST after the serialization equality checks; it is an actual UPLC interpreter, not a host business-condition precheck. It is also **not** execution of the retained text through an external `pluc` process, and no durable installed-file replay directory is produced by this suite.

The suite contains 44 runtime accept/reject calls after expanding route loops: 39 principal S/O/I/P boundary/missing-item controls, two current-policy inner-token controls, and three unread-collection controls (FC00 twice and Cancel once). The separate FC07 suite retains the first-at-eight and both nine-item orders; the RB suite adds the missing last-at-eight control. Do not describe all 44 calls as 44 distinct N/N+1 boundary pairs. Ten source-purpose mutations and all ten installed/direct identities are present.

The existing 50 wrong-purpose executions are in a separate consolidation test. They compile through the public route separately and use reference UPLC evaluation. Their helper verifies the outer ScriptInfo tags/arities, but its dummy nested payloads are not a full canonical-ledger fixture set: for example `dummy_proposal_procedure` has only deposit/credential and omits the governance action. This evidence must not be described as independent canonical nested-payload qualification. This pre-existing fixture limitation does not identify a defect in the newly reviewed strict-bound constructors or owner propagation.

**Independent bounded checks**

Two existing executables were copied to `/private/tmp/cabol-completion-20260908/pascard-independent-b05-rb/` and run there, so OUnit scratch files did not write into the lane repository. Their corresponding checked-in test source matched the current `_build/default` source copies. No build was run.

| Command in the scratch directory | Exit | Result |
|---|---:|---|
| `timeout 120 ./b05.exe -runner sequential` | 0 | 8/8 |
| `timeout 120 ./private.exe -runner sequential` | 0 | 2/2 |

The public eight cover canonical O0–O3 origins, map/serialization transparency, record O0–O3/config forwarding, four context occurrences, moved source, source-free behavior, an unused earlier membership, and selecting either of two redeemer-expression owners while excluding the discarded owner. The private two cover FC00 profile selection and exact pre-codegen CPS origins.

Exact copied-binary SHA-256 values, commands, exits, and separate stdout/stderr paths are preserved in `pascard-independent-b05-rb/review-evidence.json`. The recorded implementation logs for the 12-case installed RB suite and six parse-ownership cases were inspected; those are lane evidence, not fresh independent executions in this review.

**Interface and qualification boundary**

A direct diff against the approved D04 source boundary `c7a82976c` shows no changes to the 16 public source MLIs. Only `parse_type_meta.mli` and `parse_checked.mli`, both in Dune's private-module set, gained metadata access. Public `ast.ml`, `ast.mli`, and the copied `Pascard` facade signature remain unchanged. Dune still names 31 modules and 11 private modules; the new record core is nested in a private existing unit rather than becoming another installed compilation unit.

These are source-level observations. The preliminary Lower/Pascard/bridge CRCs in the handoff remain **unapproved**. This review did not perform the pending final installed inventory, byte/native client/import checks, full `make test-pascard`, example/artifact gates, or any frozen-map refresh. A source APPROVE does not close those gates or authorize changing protected pins/artifacts. The controller must keep the separately reviewed alias repair and any later test reconciliation as distinct evidence/addenda.
