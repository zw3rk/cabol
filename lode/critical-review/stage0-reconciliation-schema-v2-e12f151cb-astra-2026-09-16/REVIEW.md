**ACCEPT — the bounded JSON-encoding refusal correction closes the confirmed defect in the da9b6b948 cumulative review.** Both public write routes now return structured refusals for encoder recursion before changing an output. Independent probes confirm exact preservation of existing outputs and supported nested data. No blocking finding remains in this correction.

Reviewed on 2026-09-16 at candidate `e12f151cb145f13ba885ab309618a58091c6c086`, tree `9675ff34daadc4d4a74777286ee234c432ab4e9c`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The candidate remained clean and immutable. The correction against `da9b6b948653cfb3aedeb335a14cd59994db34d8` changes three files: 115 insertions and three deletions. The cumulative scope from `6a7a180681c753c20078cd24215f36893d1d6674` remains exactly the frozen six files. Its whitespace check passes.

This verdict addresses the required serializer correction in the [cumulative rejection](../stage0-reconciliation-schema-v2-da9b6b948-cumulative-astra-2026-09-16/REVIEW.md). It is not a new cumulative acceptance or an exact-candidate full-gate receipt. Applicable project instructions and the rejection were read; no applicable `CONTEXT.md` was found on the reviewed paths.

The production encoder inventory supports the correction:

- `check_locked_surface_migration_ledger.py:2262` calls `_encoded` inside a new `RecursionError` handler. It prints `invalid migration ledger output:` and returns 1 before parent-directory creation, temporary-file creation, writing or replacement. `_encoded` at line 1894 still performs complete indented, sorted, finite-only JSON serialization and UTF-8 encoding before returning bytes.
- The checker's earlier `merge_evidence` call now catches `RecursionError` alongside its existing `ValueError` refusal. This protects the JSON clone of the expected document at line 1966. Existing semantic `ValueError` diagnostics remain failures; there is no fallback document or continued publication.
- `migrate_locked_surface_reconciliation.py:48` adds only `RecursionError` to the existing explicit CLI exception tuple. That boundary covers the immutable-v2 clone at line 25; the v1 record, legacy-envelope and evidence clones in `locked_surface_occurrence_schema.py:2187`, `:2198` and `:2223`; and final serialization at migrator line 45. All run before destination-directory creation or `write_bytes`. The refusal remains `migration failed:` with exit 2.
- The remaining production `json.dumps` sites are canonical registry/receipt serialization in the shared schema and checker, not additional output-publication routes. The shared module has no file publisher. The test-module encoders create fixtures, and the Makefile invokes the two inspected production routes. This review does not claim that arbitrary canonicalization, payload comparison or graph traversal is depth-qualified.

The correction adds no broad `Exception` handler, recursion-limit change, truncation, coercion, dropped member or success fallback. The existing shared reader checks and `allow_nan=False` serializers remain unchanged. Moving legacy facts into the migration envelope remains the existing migration behavior; the probes verify that the original record and nested evidence survive there exactly.

The independent collector completed **48 real subprocess observations** under a 60-second outer bound and 15-second child bounds. All assertions passed; no child timed out or emitted a traceback. The interpreter was the existing Nix-store Python 3.12.10. Depths below are observations for this interpreter and stack, not schema limits.

| Probe | Depth 64 | Depth 1,000 / 1,500 | Depth 10,000 |
|---|---|---|---|
| Standalone v1 migration, v2 copy, and nested v1 evidence | Exit 0; exact nested-data preservation | Shared decoding succeeds; structured exit 2 | Structured decoder refusal, exit 2 |
| Checker Stage 0 audit | Exit 0 | Exit 0 | Structured exit 1 |
| Checker final audit | Exit 0 | Exit 0 | Structured exit 1 |
| Checker `--write` | Exit 0; entire row values preserved | `invalid migration ledger output:`, exit 1 | `invalid migration ledger input:`, exit 1 |

Each migrator shape/depth ran with both an existing destination and an absent destination: 24 calls. All 18 refusals preserved exact prior bytes, SHA-256, size, inode and nanosecond mtime where present. Absent destinations and their absent parent directories remained absent. The six shallow successes retained a nested mixed-value payload, including null, Booleans, numbers, Unicode, a NUL character and empty containers. The v2 result equaled the entire input value. Each v1 legacy record equaled the entire input value, its receipt hash matched the original input bytes, and auxiliary data or nested evidence matched exactly in its retained location.

The checker matrix ran twice: 24 calls. Both audits preserved the ledger. All ten refusals preserved exact bytes, SHA-256, size, inode and nanosecond mtime, with no added sibling files. The two successful writes preserved all row values, including the nested auxiliary payload. This tests the intermediate decode-success/encode-failure state directly; it does not infer encoder handling from decoder-overflow refusal.

Checker probes used an exported runtime fixture with real Git source-census and metadata commits. The unchanged baseline passed all seven retained public validation routes and all three subprocess commands before export. An AST comparison confirms that the scratch checker differs from the candidate only in the four authority/catalog path and SHA-256 assignments needed to enroll that fixture. The shared schema is byte-identical. All subsequent row mutations retain the same authority, catalog, source, receipt and preflight bytes and pins.

Seven additional bounded seam checks passed:

- With only expected-document derivation replaced by a supplied document, an absent checker output publishes exact nested data at depth 64. At depth 1,000 it returns the output diagnostic, calls no replacement, and leaves the output and parent directory absent. This is a producer-result injection, not a claim that the fixed trusted fixture naturally derives that depth.
- A supplied deep expected document with an existing ledger reaches the earlier merge clone and returns `invalid migration ledger:` with no replacement and unchanged bytes, SHA-256, inode and mtime.
- Four narrowly injected `RecursionError` failures cover, separately, the migrator's v1 record clone, legacy-envelope clone, evidence clone and final encoder. Each returns the established migration diagnostic and preserves the existing destination. These supplement the real nesting cases; they are not presented as real-input reproductions.

The permanent encoder regression exercises both actual command routes, existing and absent migrator outputs, a supported shallow control, retained audit successes, and repeated checker write refusals. The existing decoder-overflow regression still passes. The independent shallow controls above additionally compare the complete nested values, beyond the new test's success-status assertions.

Commands and outcomes, run sequentially from the candidate worktree with `PYTHONDONTWRITEBYTECODE=1`:

| Exact test command | Wall-clock bound | Outcome |
|---|---:|---|
| `python3 scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_json_encoder_overflow_is_structured_before_publication` | 60 s | Exit 0; 1 test, 5.349 s |
| `python3 scripts/test/family/test_locked_surface_migration_ledger.py` | 60 s | Exit 0; 61 tests, 14.539 s |
| `python3 scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_deep_json_is_structured_at_shared_public_boundaries` | 60 s | Exit 0; 1 test, 23.580 s |

The two independent collectors ran as `timeout 60 python3 <evidence>/probes.py` and `timeout 30 python3 <evidence>/seam-probes.py`, both exit 0. AST inventory finds 61 migration-ledger tests and 145 occurrence-schema tests, with no duplicate test names. The full occurrence gate was deliberately not run. The smallest next qualification is a controller-scheduled exact-candidate full gate; the previous candidate's receipt cannot qualify this tree.

All six files match their committed candidate blobs and retain their original bytes, size, inode and nanosecond mtime:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `check_locked_surface_migration_ledger.py` | `939aa4cf813fc1dbcb4f5d055bdd6ebe26cc51cbd4d02936905c974352860afa` |
| `locked_surface_occurrence_schema.py` | `0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458` |
| `migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `test_locked_surface_migration_ledger.py` | `8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961` |
| `test_locked_surface_occurrence_schema.py` | `8d550095c2fa31e07a3e92da1cc42a354cfeba8efc8e64b81b2343dc15bc5cbb` |

Both real ledgers retain their original bytes, inode and nanosecond mtime:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e12-bounded-review-880tzmge`. It contains the collectors, subprocess commands/results, scratch Git enrollment, exact inputs, fixture AST comparison, correction diff and identity snapshots. `probe-results.json` has SHA-256 `e9aa6f35e445fb1d6fccca226f743437d3839d6a5295bd421136cfc7aae5efa3`; `seam-probe-results.json` has `ffdc7c79819532a679d3e6f55e3cec9b736644aac7293d4fcf5656fd8822e010`. Identical `before.json` and `after.json` have `ddaed542d685ac875d147e90d4f84f604dc7291322397027164a6cce5d5e1bd0`.

Deferred **P**, **M**, **R** and **A** remain unchanged: pinned real-source semantics/census, full one-shot migration-conflict qualification, the permanent original acceptance matrix, and final independent acceptance of the original full package. No full migration-publication I/O-failure matrix, graph-depth qualification, language-census acceptance, real-ledger publication, Stage 0 exit or Stage 1 authorization is granted here.

Only this report is written and committed on the controller, whose inspected pre-report HEAD was `4a1a469ad507bbd5fb6905dbcdd09b6c47e79ada`. Its pre-existing modified ledger remains untouched and unstaged. No candidate edit, integration, push or deployment occurred.
