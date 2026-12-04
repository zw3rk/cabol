**REJECT — the graph corrections introduce an uncaught constructor-qualifier error.** The reviewed deep DAGs and delimiter identities now work. However, a malformed constructor product qualifier raises `TypeError` through enrolled validation and all three checker commands. An existing permanent test also fails on this regression. No corrupt publication was observed.

Reviewed on 2026-09-16: candidate `6dbddebc4b6659d6190c6efd1b2df983b4ccac1d`, tree `be8f8e4e9fc13da203e8e0435a4c648cc59263e9`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. This is a bounded correction review against the [e12 cumulative rejection](../stage0-reconciliation-schema-v2-e12f151cb-cumulative-astra-2026-09-16/REVIEW.md). The correction changes two files: 138 insertions and 28 deletions. The cumulative package still contains six files. All graph builders in that scope were inspected. No applicable `CONTEXT.md` was found. The candidate and both real ledgers remained unchanged.

1. **P2 — guard the constructor authority qualifier before tuple lookup.**

   At `scripts/test/family/locked_surface_occurrence_schema.py:1911`, `_validate_context_graph` checks that the constructor's product reference is a string but does not check its resolved authority qualifier before using both in a dictionary key. Removing the previous string conversion exposes an unhashable list or object. The ordinary occurrence edge immediately above correctly checks both fields.

   The independent probe starts from the retained valid runtime authority, with a constructor input resolved to an existing local product. Omitted, null and explicit local-string qualifiers pass. An unknown string returns normal diagnostics. A list or object qualifier instead escapes as `TypeError: unhashable type: 'list'` or `'dict'`. Source bytes, constructor proof, product target, receipts and stage obligations remain fixed. The fixture is coherently enrolled through a real scratch Git census and catalog. This is not a catalog-pin bypass.

   | Route | Omitted/null/local-string controls | Unknown string | List or object |
   |---|---|---|---|
   | Direct authority, without supplied context | `[]` | Structured errors | Structured errors |
   | Direct authority, with enrolled context | `[]` | Structured errors | Escaped `TypeError` |
   | Real catalog loader, document validator, both schema audits | `[]` | Structured errors | Escaped `TypeError` |
   | In-process Stage 0 audit, final audit and write | Status 0 | Status 1 | No ordinary status; exception escapes |
   | Actual Stage 0 audit, final audit and write commands | Exit 0 | Exit 1, no traceback | Exit 1 with traceback |
   | `expected_document` | Derives successfully | `ExpectedDocumentError` | Escaped `TypeError` |

   Rejected writes preserve existing bytes, SHA-256, size, inode and nanosecond mtime. No sibling temporary file appears. An absent output stays absent. These preservation checks do not make an unstructured exception acceptable.

   The exact previous e12 schema returns structured diagnostics for the same malformed enrolled inputs. More decisively, the retained `test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes` fails at its array-qualifier case, reaching line 1911 through `_enrolled_context`. This is a regression in an existing acceptance assertion, not merely missing coverage in a new probe.

   **Required correction:** validate both tuple components before lookup, preserve the existing malformed-qualifier diagnostics, and retain actual tuple identities. Do not restore string coercion or delimiter joining. Keep the existing test unchanged and make it pass. Add the direct-constructor malformed DAG controls through all seven routes, derivation and existing/absent writes, requiring ordinary error lists/statuses and no traceback.

The two original graph findings were independently retested:

| Boundary | Focused result |
|---|---|
| Flat traversal | 64-, 1,100- and 2,200-edge DAGs complete without recursion. Each edge is consumed once and each node's adjacency is fetched once. |
| Exact virtual-copy chains | Both 64 and 1,100 copies pass all seven public routes and actual writes. Their real cycles and unknown-origin tails fail with structured diagnostics. Independent checks verify graph shape, exact copy bytes and derivation bindings. |
| Declared product chains | Both 64 and 1,100 product nodes pass all seven public routes and actual writes. Their real cycles and unknown-target tails fail with structured diagnostics. Both local and namespaced graph paths run. |
| Ordinary qualified identities | Ordinary, formerly colliding delimiter and distinct-delimiter DAGs pass all seven routes and writes. Qualified cycles, including delimiter identities, and an unknown target reject normally. |
| Constructor qualified identities | Ordinary, formerly colliding delimiter and distinct-delimiter constructor DAGs pass all seven routes and writes. The collision control has six distinct tuple nodes but only five legacy joined keys. |
| Every qualified edge builder | Ordinary inputs, constructor inputs and declared dependencies retain tuple nodes/edges. Direct paired DAG/cycle probes retain the genuine cycles. No delimiter-joined qualified graph keys remain in the six-file scope. |

The iterative traversal uses a stack of adjacency iterators with visiting and visited sets. It performs O(V + E) graph operations and uses O(V) traversal storage. The operation-count probe records exactly E child visits, V adjacency fetches and E graph-membership checks for its chains. The correction does not add repeated graph scans or increase Python's recursion limit. This is a qualification of the changed traversal, not a claim that every enclosing validator is linear or a compiler performance benchmark.

One thousand deterministic small graphs produce the exact same diagnostic sequence under the old and new traversals. Cycle diagnostic text and unknown-dependency prefixes remain stable. Qualified unknown targets now display tuple representations; two targets that previously shared a joined spelling retain distinct diagnostic details. Rendering is not used as a graph identity. Local host/product graphs and the unchanged legacy checker graph use local string IDs; they do not serialize qualified identities.

Sensitivity probes restore each previous graph implementation in memory. Restoring recursive traversal makes the new permanent assertion fail with `RecursionError`; restoring delimiter joining makes its valid-DAG assertion fail with the false-cycle diagnostic. No candidate file is modified by these probes.

The permanent addition does not yet contain the complete matrix requested by the prior rejection. It has direct 64/1,100-node helper checks, a synthetic delimiter DAG, a 1,100-copy public success case, and additional self-cycle write checks. Its public long-copy fixture inserts origins before descendants, so that fixture alone would not exercise the former deep recursive path. The independent review uses the opposite insertion order. The paired public long-product, unknown-target, delimiter/control and qualified-cycle cases still need permanent coverage; passing scratch probes do not replace that obligation.

Verification ran sequentially with explicit bounds. No full occurrence gate ran.

- `PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py` — **exit 0; 61 tests passed in 22.337 seconds**.
- `PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_graph_traversal_is_iterative_and_qualified_ids_are_structural OccurrenceSchemaV2Test.test_virtual_copy_origins_return_structured_errors_on_all_routes OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes` — **exit 1; two passed, one error, 26.978 seconds**. The error is the constructor qualifier finding above.
- `git diff --check 6a7a180681c753c20078cd24215f36893d1d6674 HEAD` — **exit 0**.
- Independent runtime, ordinary identity, constructor identity and internal collectors ran under 240-, 180-, 60- and 30-second bounds, respectively, and exited 0. They record **95 actual checker subprocess calls across 27 public cases**, with 20-second child bounds. Collector success means the asserted observations were recorded; the qualifier tracebacks remain product failures. No child timed out.

An initial focused command misspelled one test name and reported a loader error alongside the same real qualifier regression. The corrected command above replaces that setup result. AST inventory finds 61 distinct migration tests and 146 distinct occurrence tests, without duplicate test method names.

Evidence is retained outside both worktrees at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-6db-review-k0xhv3j0`. It contains the correction diff, probe sources, exact scratch enrollments, result matrices, sensitivity output, test logs and before/after snapshots. Scratch checker AST comparisons permit only the authority/catalog path and pin assignments needed for controlled enrollment. Scratch schema copies are byte-identical to the candidate. The identity fixture helper changes only scratch filename allocation and retention; IDs containing NUL remain metadata and are never used as paths.

| Evidence | SHA-256 |
|---|---|
| `runtime-results.json` | `f8ec281f846d7cec099595a0c34b782004f35c770669f312ed949dabf78157b3` |
| `identity-results.json` | `938b038513ed726e96f1b101d78e3e37a116c1e9f6ac35d692ec92859ded3748` |
| `constructor-identity-results.json` | `7323d53cc9def85b82b7daf32e7ef6896644dc636664a206d83a9e1130152acf` |
| `internal-results.json` | `83c72bd2f02ec0c774788354bbebf1f7d15dc8cadda46de6b2c85e480c640014` |
| `focused-corrected.log` | `622d3461c949d62e3bd94eb49de2d0b1d293bab34d1d7c37b6d6cb03e7d1cfc0` |
| `migration.log` | `16153ae0fc8b5fc499276275bbcbf7c8855f0ac67efa4961717aee91e15cf3fa` |
| Identical `before.json` / `after.json` | `1f9b29b36f8cbc896b6dd7ece2fd51e36a30f362046ae4995b955903302d9af7` |

All six package files match their committed blobs and preserve size, inode and nanosecond mtime. The candidate worktree remains clean. The changed schema's SHA-256 is `402db09c3072b3c5244bf001faf42f9218e64f187cd0959048d0f36e66436b84`; its test file is `b4d0ce2cea6efa72cf8a0703726bda5e2ef38ac19161bc8f07d0aaaedb3f1585`. The other four package hashes are unchanged from the prior review.

| Real ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Deferred P (real-source semantics and complete census), M (complete migration-conflict/preservation matrix), R (original 92-case acceptance matrix) and A (final independent full-package acceptance from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`) remain unchanged. This bounded review grants no full-package acceptance, real-ledger publication, language census, Stage 0 exit or Stage 1 authority.

Only this report is written and committed on the controller. Its starting HEAD was `e56f9bc3e8da13d63a12061d56da8a36e82af4ed`. The controller's pre-existing modified ledger remains untouched and unstaged. No candidate edit, integration, push or deployment occurred.
