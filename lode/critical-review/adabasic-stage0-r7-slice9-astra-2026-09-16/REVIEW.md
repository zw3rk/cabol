# AdaBasic Stage 0 R7 slice 9 Astra review

**REJECT — slice 9 has useful improvements, but its new structural metadata and checker still have blockers.** This verdict does not require completion of deferred evaluator or scope semantics.

Passing evidence:

- Repeated compiler-libs extraction produces identical node IDs and locations.
- Application callee/argument byte locations are correct in small fixtures.
- Full `check()` accepts the pinned `&&` application and rejects the declaration-only `accept_source` forgery.
- A small `report.generate()` probe preserves unsupported conditional helpers in `evaluator_obligations`.
- Seven focused tests passed in 0.025 seconds.

## Blockers

1. `checker.py:56` uses a hardcoded operator whitelist. The pinned valid `"CONTRACT " ^ name` application and small `<`, `>`, `<>`, and `String.length("a")` fixtures fail with `call source callee`. Validate AST application/callee relationships instead of source spellings.

2. Callee and argument IDs such as `callee@64:65` and `argument@62:63` do not identify nodes in the emitted node table. They are synthetic role labels. Reference actual child nodes, or model role edges that point to actual nodes.

3. `binding_group_id` identifies individual bindings rather than the complete simultaneous binding group. Emit one group identity, recursive flag, members, and enclosing construct. Case metadata also needs explicit body links.

4. Checker identity validation reconstructs strings from candidate-supplied coordinates. It rejects malformed ID syntax, but accepts disconnected fabricated call IDs and a coherently forged callee span `[0,1)` containing only `(`. It does not join calls to nodes or validate actual child relationships.

The full-check probe used independently read pinned Git blobs and IDs and completed in 2.685 seconds under a 35-second bound.

## Smallest next architectural work

1. Define a node-and-edge schema with host-scoped node identities, actual child references, application roles, shared binding-group identities, recursive flags, and case pattern/guard/body edges.
2. Enforce reference closure and cross-table identity consistency. Add disconnected-call and forged-callee-location negatives.
3. Replace the operator whitelist with syntax-based application verification. Retain pinned `&&` and declaration-only controls; add pinned `^`.
4. Keep obligation propagation and add a durable report-level test.

Keep **full AST evaluation/source reconstruction, case/group semantics, ownership, legacy replay, reads-denied coverage, mutation matrix/exception policy, and producer source/signature proof** open.
