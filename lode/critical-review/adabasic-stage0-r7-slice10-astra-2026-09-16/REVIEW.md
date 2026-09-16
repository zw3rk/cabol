# AdaBasic Stage 0 R7 slice 10 Astra review

**REJECT — slice 10 fixes the main node-reference defects, but valid calls still fail and cross-table consistency remains incomplete.** No edits or full gates were run.

Passing evidence:

- Emitted callee and argument references identify actual AST nodes.
- Tested case body and guard references resolve.
- Simultaneous bindings share a group ID; nested groups and recursive flags are correct.
- Full `check()` accepts pinned GEN7 `&&` and `^` applications.
- Computed and labelled applications pass the structural edge check.
- Malformed IDs, disconnected call IDs, and forged callee span `[0,1)` are rejected.
- Report-level obligation preservation passes.
- Seven focused tests passed in 0.027 seconds.

## Blockers

1. Valid parenthesized callees `(+) 1 2` and `(f) 1`, and no-whitespace calls `String.length("a")` and `f(1)`, fail due to source-format restrictions. Validate referenced AST structure without constraining source spelling.

2. A call can retain one real application node ID and child references while copying the span and expression from another real call. Full `check()` accepts the inconsistent record. Enforce host, node identity, source span, expression, callee, and argument consistency.

3. Changing an argument label, role, index, kind, or location while retaining its node ID is accepted. Compare complete ordered argument metadata across tables.

4. Replacing real case `body_node_id` and `guard_node_id` values with nonexistent IDs is accepted. Enforce closure and locations for every emitted case edge.

The bounded full-check probe used independently read pinned blobs and completed in 3.083 seconds under a 35-second limit.

## Smallest next work

1. Add the four valid application spellings and remove false lexical restrictions.
2. Enforce complete call-to-application consistency.
3. Validate complete ordered argument metadata.
4. Validate case body/guard closure and locations.
5. Add the three accepted corruptions to full-check regressions while retaining existing negatives.

Keep **independent compiler-libs rerun, full AST evaluation/source reconstruction, case/group semantics, ownership, legacy replay, reads-denied coverage, mutation matrix/exception policy, and producer source/signature proof** open.
