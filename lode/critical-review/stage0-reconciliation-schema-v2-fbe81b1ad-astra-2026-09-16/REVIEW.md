**ACCEPT — the bounded constructor-qualifier correction closes the reviewed runtime regression.** Malformed constructor qualifiers and product references now return structured errors through the checked routes. The retained failing test passes. The accepted iterative traversal and structural tuple identities remain intact. This verdict does not close the prior report's permanent-test matrix request or grant full-package acceptance.

Reviewed on 2026-09-16: candidate `fbe81b1ad4e732bc57be9ee500f27bbff84b05c9`, tree `61ec2a44b4f5b5df341c1e806e1e2de3713563d0`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The exact correction against `6dbddebc4b6659d6190c6efd1b2df983b4ccac1d` changes one file, with three insertions and one deletion. Review scope is the finding in the [6db rejection](../stage0-reconciliation-schema-v2-6dbddebc4-astra-2026-09-16/REVIEW.md), adjacent tuple lookups, and focused graph regression checks. No applicable `CONTEXT.md` exists along the reviewed paths.

At `scripts/test/family/locked_surface_occurrence_schema.py:1911`, `_validate_context_graph` now requires both the resolved authority qualifier and `product_ref` to be nonempty strings before constructing a lookup key. An omitted or null qualifier still resolves to the local authority. Invalid components append `producer <id> names an unknown qualified product input`. The successful path continues to use `(authority_id, "product", product_ref)` tuples for records and edges. No delimiter joining or string conversion was restored in the graph path.

The adjacent ordinary occurrence lookup already checks both components. Declared dependency edges check the dependency string before insertion. Producer and proof lookup keys are checked before use; graph authority and local IDs come from the checked enrollment and record maps. The neighboring constructor validation and runtime tuple lookups were inspected for the same raw-container hashing problem. No second instance was found in those paths. The correction changes neither reference trust rules nor publication behavior.

The fresh independent matrix contains 27 direct-constructor DAG cases. It holds source bytes, proofs, product targets, receipts and stage obligations fixed while changing the qualifier or product reference. Each case is enrolled through a real scratch Git census and pinned authority catalog.

| Input family | Cases | Result |
|---|---:|---|
| Qualifier omitted, null, or explicit local string | 3 | Valid; zero errors, successful derivation and writes |
| Unknown nonempty qualifier string | 1 | Structured rejection |
| Empty-string qualifier, both booleans, zero, integer, float, empty/nonempty/nested arrays, empty/nonempty objects | 11 | Structured rejection |
| Null product reference plus the same 11 malformed shapes | 12 | Structured rejection |

Every case checks direct authority validation, enrolled authority validation, the real checker authority loader, document validation, both schema audits, both checker audits, in-process Stage 0/final audit commands, `expected_document`, and write. The seven retained public routes all produce the expected ordinary lists or integer statuses. Rejected derivations return `ExpectedDocumentError` diagnostics. Actual Stage 0 audit, final audit and write subprocesses return status 1 without traceback for every rejected case; valid controls return status 0. A checked records mapping independently asserts that no malformed component reaches its tuple lookup.

Every rejected case also runs existing-output and absent-output writes. In-process rejected writes call no replacement, preserve existing bytes, SHA-256, inode and nanosecond mtime, and leave absent outputs absent. Actual rejected writes additionally preserve size and the directory's sibling inventory. The checks inspect both states after the attempted write. These are normal refusals, not caught product exceptions.

The internal graph helper rejects all malformed components. Its treatment of a well-typed but unknown target is unchanged: the enclosing authority validator supplies that rejection. Restoring the exact rejected predecessor's graph helper in memory reproduces `TypeError` for array and object qualifiers on the same fixture. The current helper instead returns the expected error list. Neither candidate file is changed by this sensitivity check.

Three additional public qualified-constructor DAG controls pass all seven routes and actual audit/write commands: ordinary names, formerly colliding delimiter names, and distinct delimiter names. The collision fixture contains six distinct tuple nodes but only five legacy joined keys. All three graph builders—ordinary inputs, constructor inputs and declared dependencies—retain actual tuple nodes and edges. Their paired reverse edges still report real cycles.

The flat traversal passes 64-, 1,100- and 2,200-edge chains. Operation counters observe exactly one edge visit per edge and one adjacency fetch per node. Descendant-first 1,100-copy host graphs and 1,100-added-product graphs also pass enrolled validation; their paired cycles and unknown tails return structured errors. One thousand deterministic small graphs preserve the previous traversal's exact diagnostic sequence. Restoring the old recursive traversal or delimiter serialization makes the retained permanent graph assertion fail. These are focused structural checks, not a compiler performance qualification.

Verification ran sequentially under explicit wall-clock limits. The working directory for the commands below was the candidate worktree. No full occurrence gate ran.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_graph_traversal_is_iterative_and_qualified_ids_are_structural \
  OccurrenceSchemaV2Test.test_virtual_copy_origins_return_structured_errors_on_all_routes \
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes \
  OccurrenceSchemaV2Test.test_malformed_constructor_inputs_return_structured_errors_on_all_routes \
  OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes
```

**Exit 0; five tests passed in 39.750 seconds.** The mixed-constructor qualifier test is unchanged from the rejected candidate and now passes, including its malformed array and object cases and valid DAG control.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py
git diff --check 6dbddebc4b6659d6190c6efd1b2df983b4ccac1d HEAD
git diff --check 6a7a180681c753c20078cd24215f36893d1d6674 HEAD
```

**All exit 0; 61 migration tests passed in 21.273 seconds.** AST inventory still finds 61 distinct migration tests and 146 distinct occurrence tests, with no duplicate method names.

Independent probes are retained at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-fbe-review-yfw8qje2` (`E` below):

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 "$E/qualifier-probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$E/internal-probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 "$E/constructor-identities.py"
```

**All exit 0.** The completed public matrices contain 114 actual checker subprocess calls with 20-second child limits. No child timed out. Scratch checker AST comparisons allow only authority/catalog path and pin assignments; scratch schema copies use the candidate's exact bytes. The identity enrollment helper changes only fixture filenames and retention so delimiter-bearing metadata is not used as a filesystem path. The first collector attempt incorrectly expected the metadata-only `schema.load_catalog` reader to reject an unknown product qualifier. That probe assertion was removed; the real checker authority loader remains required to reject. The initial source/log and corrected successful run are both retained. This was a collector setup error, not a product failure.

| Evidence | SHA-256 |
|---|---|
| `qualifier-results.json` | `c44bc46b647570b08ac4eb6d6a35ed98c96b14ada966e67855a0be458830531b` |
| `constructor-identity-results.json` | `7e59c48b54c96065fef4f3d3a7fecf81436cd4a5cafbecc6ab7b486314348e5f` |
| `internal-results.json` | `d43d59ed4cdb66c517557907b93cfc863eee4bed9ef429f34d3f6c7371ec041d` |
| `focused.log` | `c621b1afd797a25b6634b99273a5a8cf8c1ea4c369def581d07b332630ae44d8` |
| `migration.log` | `3cfbdafefd19b521e00ddf553accc9905a7bb1797ce731d248c78bdf3d2cb321` |
| Identical `before.json` / `after.json` | `91e2bd018632cb56cfe20dcd4044cb1b80c53e0ee6d63fa3cb5bc87583272811` |

The candidate remains clean at the reviewed commit and tree. All six cumulative code/test package files and the catalog file included in the baseline snapshot match committed blobs and preserve size, inode and nanosecond mtime. The schema SHA-256 is `b4ae8a02bd7b33b2f2dae7ddc041b0c90d8fff85774eb8076a66bab8556313d1`; the unchanged occurrence test SHA-256 is `b4d0ce2cea6efa72cf8a0703726bda5e2ef38ac19161bc8f07d0aaaedb3f1585`.

| Real ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

The one-file correction adds no permanent tests. The existing mixed-cycle guard catches the reported regression, but the prior request for permanent direct-constructor malformed-DAG coverage through all routes, derivation and existing/absent writes remains open. The prior long-product, unknown-target, delimiter/control and qualified-cycle permanent matrix gaps also remain open. Successful scratch probes do not close those obligations.

Deferred P (real-source semantics and complete census), M (complete migration-conflict/preservation matrix), R (original 92-case acceptance matrix) and A (final independent full-package acceptance from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`) remain unchanged. This bounded acceptance grants no real-ledger publication, language census, Stage 0 exit or Stage 1 authority.

Only this report is written and committed on the controller. Its starting HEAD was `da6b66a1829a8546b0a9e08306741699aa10eb7e`. The pre-existing modified controller ledger remains untouched and unstaged. No candidate edit, integration, push or deployment occurred.
