**REJECT — the cumulative six-file candidate still has two graph-boundary defects.** A flat, acyclic host-copy chain raises an uncaught `RecursionError` through the public validators and checker commands. Separately, two distinct qualified product identities can collapse to the same graph key and make a valid two-node DAG fail as a cycle. Neither observation is a catalog-pin bypass or an observed publication of corrupt output. The latest JSON-encoder correction remains intact.

Reviewed on 2026-09-16 from original cumulative base `6a7a180681c753c20078cd24215f36893d1d6674` through candidate `e12f151cb145f13ba885ab309618a58091c6c086`, tree `9675ff34daadc4d4a74777286ee234c432ab4e9c`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The candidate remained clean and immutable. The cumulative diff contains exactly six files, with 6,468 insertions and 453 deletions. The cumulative whitespace check passes.

The review covers the cumulative package, including the shared validator, checker consumers and publication path, migrator, Makefile, test inventories and affected constructor, graph, source, receipt and boundary fixtures. The original design, frozen constructor/next-tranches work order, all prior finding/correction conclusions and acceptance limits were consulted. Complete text and hashes of 85 schema-v2 Markdown reports, work orders and gate receipts are retained in the evidence inventory. In particular, the [da9 cumulative rejection](../stage0-reconciliation-schema-v2-da9b6b948-cumulative-astra-2026-09-16/REVIEW.md), [e12 bounded acceptance](../stage0-reconciliation-schema-v2-e12f151cb-astra-2026-09-16/REVIEW.md) and [exact e12 full-gate receipt](../stage0-reconciliation-schema-v2-e12f151cb-full-gate-2026-09-16/GATE-RESULT.md) were read. No applicable `CONTEXT.md` was found. This does not claim replay of every historical collector or a fresh line-by-line rereading of every archived transcript and unchanged test body. No acceptance is granted to an unverified remainder.

1. **P2 — graph traversal must not depend on Python call-stack depth.**

   `locked_surface_occurrence_schema.py:1184` implements `_check_cycles` with recursive `visit` calls. Both the host-origin and product-provenance validators call this helper. The new decoder and encoder boundaries do not protect this operation: the failing document is a shallow JSON object with a flat registry of host records.

   Starting from the retained valid runtime enrollment, the probe adds an acyclic chain of exact virtual copies. Every copied byte string equals its immediate origin; each copy has the required origin, operation, host reference and input hash. The physical source, its pinned Git census, occurrence, constructor proof, outcomes and receipts remain unchanged. An independent iterative topological check confirms all 1,101 host nodes and 1,100 edges form a DAG and verifies every copy byte-for-byte. The same fixture with 64 copy edges succeeds.

   | Exact-copy chain | Direct authority, loader, document and both schema audits | Actual Stage 0 audit | Actual final audit | Actual write |
   |---|---|---|---|---|
   | 64 edges | Exactly zero errors | Exit 0 | Exit 0 | Exit 0 |
   | 1,100 edges | Escaped `RecursionError` | Exit 1 with traceback | Exit 1 with traceback | Exit 1 with traceback |

   The in-process checker commands likewise fail to return an ordinary status. `expected_document` raises `RecursionError` instead of `ExpectedDocumentError`. Existing output bytes, SHA-256, size, inode and nanosecond mtime remain unchanged, and no sibling temporary file appears. An absent-output write also fails with a traceback and leaves the output absent. A separate direct probe reproduces the same exception with 1,100 flat declared product dependencies; its 64-edge control returns `[]`. The host-copy case is the independently confirmed public reproduction; the product case was not separately enrolled through the commands.

   **Required correction:** replace recursive graph traversal with an iterative traversal that preserves cycle detection, unknown-dependency diagnostics and every node and edge. Apply the correction to the common helper used by host, local product and namespaced product graphs. Do not increase the interpreter recursion limit, silently skip remaining nodes, remove edges, or convert a failed traversal into success. If a separately approved graph-size limit is introduced, enforce it explicitly with a structured diagnostic before traversal; JSON nesting limits cannot stand in for graph limits.

   Add paired permanent acyclic-chain, actual-cycle and unknown-target cases, including a chain beyond the former recursion threshold, through the affected APIs, real catalog loader and all three checker commands. Preserve existing/absent outputs on refusals, require ordinary result types and no traceback, and retain short valid controls. The source and copy bindings must be correct so a content error cannot satisfy the negative. A guard-sensitivity check must show that restoring the recursive traversal breaks the intended long-chain assertion.

2. **P2 — retain qualified graph identities as tuples rather than delimiter-joined strings.**

   `_context_records` correctly indexes records by `(authority, kind, local_id)`. However, `_validate_context_graph` at `locked_surface_occurrence_schema.py:1849` constructs graph nodes and edges by joining those components with a NUL-delimited `product` marker. The admitted identity contract is a nonempty string; it does not exclude that marker from an authority ID or local ID. Consequently, distinct tuples can become one graph node.

   The independent probe consistently renames metadata identities in the retained two-authority `A -> B` product DAG. It preserves the exact source bytes, file paths, types, producer/argument links and stage obligations. Qualified references, receipt identities, canonical receipt bytes, semantic digests and controlled catalog enrollment are refreshed consistently. No identity is used as a filesystem path in this probe.

   An independent tuple-based graph check finds **two distinct product nodes, one edge and no cycle**. The candidate's joined representation has only **one node**, so that edge becomes a self-cycle. Direct authority validation, the real loader, document validation, both schema audits and both actual audit commands report `namespaced product provenance contains a cycle`. `--write` returns the same structured refusal. The ordinary baseline and a second control that still contains delimiters but has distinct joined keys succeed on all these routes, including writes.

   This is a false rejection of an admitted metadata identity and a breach of the frozen exact-qualified-identity rule. It is not evidence that a real cyclic graph was accepted. Existing rejected outputs retain exact bytes/inode/mtime; absent output remains absent. Catalog pins remain enforced. These tests deliberately create coherent controlled enrollments; candidate-selected hashes do not enroll an authority in production.

   **Required correction:** use the actual `(authority_id, kind, local_id)` tuple as every namespaced graph node and edge key. Preserve tuples through ordinary producer edges, direct-constructor inputs and declared dependencies. Do not split, concatenate, stringify or normalize identities into a potentially ambiguous surrogate key. No new identifier spelling, compatibility reader or source-language interpretation is needed.

   Retain a paired permanent two-node DAG whose distinct qualified identities previously collided, the ordinary and non-colliding delimiter controls, and a real qualified cycle. Run them through the complete enrollment and all seven validation routes, plus protected writes. Restoring the joined-key representation must fail the DAG assertion. Removing the graph check must fail the genuine-cycle assertion.

The new findings concern common graph operations that remained unqualified in the preceding reports. They do not reverse the bounded encoder acceptance. The checker still catches encoder recursion before directory creation, temporary output or replacement, and catches the earlier merge clone's recursion failure. The migrator's explicit exception boundary still covers its conversion clones and final serializer before destination mutation. Shared decoding continues to reject duplicate members, non-finite constants, exponent overflow, oversized decimal integers and decoder recursion. Finite-only serializers remain present. None of these facts establishes that later graph traversal, receipt comparison or canonicalization accepts arbitrary depth; no new receipt-depth qualification is claimed here.

The other retained requirements and their practical limits were reassessed against the current code and history:

| Requirement family | Cumulative assessment |
|---|---|
| Constructor provenance | Canonical exclusive direct construction, local producer/proof resolution, mandatory typed fields, exact source/host/output references and hashes, constructor bytes, spans and output-type agreement remain enforced. Literal inputs retain exact source-token bindings and explicit roles. Unproved nullary construction remains open. Candidate-local classification does not establish callable arity. |
| Graph closure | Ordinary inputs, constructor inputs, declared dependencies, qualified references and every output of a producer remain represented. Omitted/null local qualifiers resolve consistently. The two findings above prevent accepting the complete graph contract. |
| Source and virtual ownership | Content errors are retained; empty bytes remain distinct from missing content. Physical source bytes and census row ownership are checked through the catalog, and virtual origins trace to physical ownership. This structural review does not establish the deferred real-source semantics or complete language census. |
| Outcomes and receipts | Expectations remain separate from observations. Trusted stages and subjects determine obligations. Receipt bytes, exact input order, materialized source/host content, artifact/product/producer namespaces, runtime indexes and result identities remain bound. Runtime rejection retains supported-positive treatment. |
| Dependencies and classifications | Complete dependency/reason inventories precede map use. Ownership, row, subject, stage, phase/domain and evidence-kind bindings remain checked. Analysis/provenance evidence does not become execution evidence. Non-invocation uses classification evidence. Open inputs, unobserved stages and unresolved final dependencies remain blockers. |
| Canonical fields and malformed values | Live-v2 aliases remain explicit errors. Singular and plural row forms are exclusive. Row, occurrence, stage, language and reason inventories validate their shapes and identities before map/filter operations. The repaired runtime proof-reference, closure-subject, virtual-origin, evidence-reference and legacy audit membership guards remain present. |
| Catalog and preflight | Fixed production catalog pins, exact authority metadata and complete qualified enrollment remain the trust roots. Loader errors block expected-document derivation and publication. Preflight values require nonempty strings before use. A submitted `trusted` flag or recomputed hash is not a new authority. |
| Census refresh and publication | The census-derived open branch accepts present prior inventory status only as `open` or `reviewed`; omission retains refresh behavior. The checker completely encodes before temporary-file creation and atomic replacement. The confirmed graph refusals preserve outputs. The standalone migrator still uses a direct destination write, so this review does not grant a full migration I/O-failure preservation claim. |
| Fixtures and independent assertions | Retained tests contain source-changing DAG controls, typed recursive applications, correct multiple-output projections, source/product sidecars, coherent renamed identities and content references, unobserved expectations and accepted later observations. Historical source-faithfulness and narrow sensitivity repairs remain obligations, not grounds to weaken tests. The new probes use independent tuple/topological checks and real commands; exception markers are recorded as failures. |

AST inventory finds **61 distinct migration-ledger tests and 145 distinct occurrence-schema tests**, with no duplicate test method names. The inspected graph fixtures cover semantic edge families and small cycles, but the exact passing gate did not cover either graph boundary reproduced here. No new production guard-removal experiment was run in this review. The correction must add the focused sensitivity checks specified above while retaining the prior permanent matrices and their valid controls.

The full gate was **not rerun**, as instructed. The exact-candidate receipt records exit 0: 61 tests in 18.733 seconds, 145 tests in 689.200 seconds, and 708.40 seconds total wall time. It matches this commit, tree and all six package hashes. Its SHA-256 is `db5a20bd7b2226469e54c44b59d85a6b30f5ca994991719102b667b6d81aa187`. The Make target retains a 60-second migration-suite bound and a default 1,800-second occurrence-suite bound. That receipt establishes the retained suite result; it does not discharge these new graph findings.

The decisive independent replay command was:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 \
  /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e12-cumulative-e5nqx827/public-replay.py
```

It exited **0**, recording **17 actual checker subprocess calls** with 20-second child bounds, plus direct API observations. Collector success means that the asserted observations were recorded; the graph tracebacks and false cycle refusals remain product failures. No child timed out. The earlier direct graph collector ran under a 30-second bound and exited 0. The runtime enrollment collector recorded both chain cases and their seven routes under a 60-second bound. The first generic identity-helper preparation stopped at the expected-document cycle refusal before completing its public matrix; it is not counted as a completed validation matrix. The final replay instead starts from a complete successful census-derived document and coherently updates the controlled enrollment before calling unmodified production validators.

The public replay's scratch checker differs from the candidate only in two authority-catalog enrollment assignments for the identity cases, or the four authority/catalog path and pin assignments for the exported runtime cases. AST comparisons verify those exact restrictions. The shared schema copies are byte-identical. Scratch repositories retain real Git census commits and metadata enrollment. No compiler build, full suite, dependency installation, production ledger generation or additional broad exploration ran.

All six package files still match their committed candidate blobs and preserve their original size, inode and nanosecond mtime:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `check_locked_surface_migration_ledger.py` | `939aa4cf813fc1dbcb4f5d055bdd6ebe26cc51cbd4d02936905c974352860afa` |
| `locked_surface_occurrence_schema.py` | `0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458` |
| `migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `test_locked_surface_migration_ledger.py` | `8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961` |
| `test_locked_surface_occurrence_schema.py` | `8d550095c2fa31e07a3e92da1cc42a354cfeba8efc8e64b81b2343dc15bc5cbb` |

Both real ledgers remain byte-identical, with their original inode and nanosecond mtime:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Evidence remains outside both worktrees at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e12-cumulative-e5nqx827`. It includes the complete cumulative diff, history inventory, probe sources, exact scratch enrollments, public results, AST comparisons and independent graph checks. `public-replay-results.json` has SHA-256 `39417c2b9eee84297c2d96795a72accfc070733aebac9112d50fb75167afd869`; `host-depth-results.json` has `12d71acfd9cfa2ecc56ff1364a75ba052209024353c1e838938d811513bdea9d`; `independent-graphs.json` has `de9efba88e51cd515f6bc755b23a104cb782bc802c2e893f29d04e8bea7b679c`. Identical `before.json` and `after.json` snapshots have SHA-256 `568d242c4064fb612ceeac9647a12ddf5bedd406b5e51ba781f80821148373da`.

Deferred **P** remains pinned real-source semantics and complete source census. Deferred **M** remains the complete one-shot migration-conflict grammar and preservation matrix, including malformed/duplicate consumers and input/output aliases. Deferred **R** remains the permanent original 92-case acceptance matrix with exact case identity and expected set. Deferred **A** remains final independent acceptance of the original full package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`. This six-file cumulative review from `6a7a18068` is not deferred A. None of these boundaries is lifted by fixture compilation, coherent hashes or a passing structural gate.

The current package is rejected for integration. The smallest next correction is the shared graph traversal and identity repair with the paired permanent tests above, then fresh independent review and controller-scheduled exact-candidate qualification. No language census is accepted; no real-ledger publication, Stage 0 exit or Stage 1 work is authorized.

Only this report is written and committed on controller branch `integration/four-language-completion-20260908`, inspected before the report at `71ca9aba726da5589092fb579a4dd8d506c17507`. The controller's pre-existing modified migration ledger remains untouched and unstaged. No candidate edit, integration, push or deployment occurred.
