**REJECT — the three reported ed6 input cases are corrected, but the JSON reader still permits exponent overflow to reach canonical serialization as a non-finite value. The catalog, audit, derivation, and write APIs then raise `ValueError` instead of returning a structured refusal.**

Reviewed on 2026-09-16 against correction `59fe3032be8636e3f5a97a02a3d8ee80acf49b1a`, tree `cc67051ac2ee1c66a42619283b14c8f03d6e0fc9`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The rejected predecessor is `ed6c1446854de63cb320d028fa5c68ad66e6da72`; the cumulative base is `6a7a180681c753c20078cd24215f36893d1d6674`. The [cumulative rejection](../stage0-reconciliation-schema-v2-ed6c14468-cumulative-astra-2026-09-16/REVIEW.md) supplies the three correction requirements. This is a bounded correction review, not acceptance of the complete cumulative package. The controller directed documentation-only completion after the result below; no new product probes were started after that direction.

1. **P2 — standard JSON numeric syntax can still produce non-finite values and interrupt public validation.**

   `locked_surface_occurrence_schema.py:147` supplies `parse_constant` to `json.loads`. This rejects the literal extensions `NaN`, `Infinity`, and `-Infinity`, but does not intercept ordinary exponent syntax. The recorded call `loads_json('{"x":1e400}')` returns a dictionary containing positive infinity. The new `allow_nan=False` at schema line 41 subsequently raises `ValueError` when that value reaches canonical serialization. `validate_authority` calls that serializer for the semantic registry digest at line 1771. The checker does not convert this exception to a structured validation result.

   The retained runtime fixture is valid before mutation and passes the seven public routes and both checker audit APIs. The raw-byte counterexample adds `{"review_value":1e400}` or `{"review_value":-1e400}` to the authority's occurrence list. The fixture refreshes the exact authority and catalog enrollment pins. It does **not** refresh the semantic registry digest after this raw edit. The resulting authority also has an occurrence record without a `local_id`; these are intentional malformed-input cases, not claims of otherwise valid authority admission.

   | Route | Recorded overflow result |
   |---|---|
   | Real catalog loader, `checker.validate_document`, both `checker.audit_document` modes | `ValueError: Out of range float values are not JSON compliant: inf` or `-inf` |
   | `checker.main --stage0-audit`, `--audit`, `--write` | Exception escapes the function; no integer status is returned |
   | `checker.expected_document` | Plain `ValueError`, not `ExpectedDocumentError` |
   | Existing scratch ledger | Bytes and inode preserved; zero `os.replace` calls |

   The otherwise identical `1.25` edit returns the expected structured missing-ID and semantic-digest diagnostics. Both audit calls and write return 1, and derivation raises the intended typed refusal. Thus the additional structural defects do not explain or excuse the exception: the finite counterpart is handled normally, while numeric overflow prevents diagnostic completion. The unchanged valid fixture, finite top-level JSON controls, and an inner/outer-consistent finite receipt all pass their applicable routes.

   Evidence limits matter. These checker results are in-process calls to the real functions, captured by the fixture's exception recorder. They are not separate checker subprocess tracebacks. A tighter counterexample with an otherwise valid modified occurrence and a separate checker subprocess was **not run** before the controller's documentation-only direction. The raw-input cases do not establish an independent failure of the unchanged dictionary passed to the schema-only fixture routes.

   Actual migration subprocesses were run. For `1e400`, both v1 and v2 migration inputs return 2 with `migration failed: Out of range float values are not JSON compliant: inf`, without a traceback. Existing outputs keep bytes and inode; absent outputs remain absent; input bytes and inode also remain unchanged. Migration therefore already contains this serialization failure. That successful containment does not establish finite-number validation by the shared reader.

   **Required correction:** validate the finiteness of all decoded numeric values before returning external JSON, including values in nested arrays and objects. Preserve rejection of duplicate members and literal non-finite constants. Convert unsupported numeric ranges into the existing structured parse/refusal paths; do not coerce them or rely on a later serializer exception. Retain `allow_nan=False`. Add paired finite/exponent-overflow controls at receipt, catalog, authority, preflight, ledger, and migration boundaries, with normal return types, intended diagnostics, continuation where safe, and protected existing/absent writes. Then obtain fresh bounded review before scheduling the full gate.

The three predecessor findings reproduce red against exported exact ed6 product files and green against exported exact 59fe product files. Both use the retained 59fe runtime fixture and enrollment helper; production validation functions are not replaced. Only temporary enrollment paths/hashes and instrumentation of real `os.replace` are supplied by the fixture.

- **Occurrence registries:** ed6 throws `TypeError` for `null`, `true`, and `1` in the document checker, both checker audit APIs, and both audit main calls. 59fe returns string diagnostics, including `authority occurrences must be a list`, on all those routes and the seven named public routes. Empty-object and malformed-record variants also return structured diagnostics. Derivation and writes refuse without creating or replacing outputs, for both existing and absent states. The unchanged valid-list control passes. A paired malformed-row disposition remains visible after the authority error.
- **Literal non-finite JSON:** ed6 accepts each of `NaN`, `Infinity`, and `-Infinity` in raw ledger, catalog, authority, and preflight extra members, with successful audit/write results. 59fe refuses them with ordinary statuses and diagnostics, preserves existing ledger bytes/inodes, and avoids publication for invalid trusted inputs when the output is absent. Receipt bytes with these constants now produce the canonical-JSON diagnostic on all seven routes. The old receipt variants also had inner/outer identity disagreement, so they are not claimed as successful ed6 receipt admission. A separate receipt control with matching inner and outer `1.25` metadata passes. Direct canonical, ledger-encoding, and legacy-migration serialization checks reject all three non-finite Python floats. Duplicate-member rejection remains present.
- **Reason registries:** ed6 admits `null`, `true`, `1`, `{}`, `[null]`, `[{}]`, malformed/empty IDs, equal duplicates, and conflicting duplicates in both orders. The independently conflicting records refer to distinct existing dependencies. 59fe reports `authority reasons` diagnostics on all seven routes plus both checker audit APIs. Derivation refuses, write returns 1, replacement calls remain empty, and existing/absent file state is preserved. Valid empty and nonempty inventories pass in the new retained test. An additional used-reason control passes Stage 0; missing and mismatched reason bindings produce their intended Stage 0 diagnostics. The used unknown expectation remains unresolved at final audit, as expected.

The exact correction diff is four files, 265 insertions and 32 deletions. It adds two checked occurrence-list traversal guards, routes reason inventory construction through `_ids`, installs the JSON constant hook, and makes all product JSON serializers in the three scoped modules use `allow_nan=False`. The remaining plain `json.loads` calls only clone data produced by those strict serializers. No new external JSON loader bypass was found in these modules. The occurrence guards operate after the original authority errors have been collected; they avoid unsafe traversal rather than admitting an empty replacement inventory. The diff introduces no compatibility aliases, fallback readers, competing-field preference, or input coercion. Existing test assertions are not removed or relaxed; helper changes allow malformed registries to reach the product code and expose preflight bytes.

The adjacent-registry inspection covers `_ids` use for sources, predicates, guards, products, dependencies, projections, product proofs, derivation proofs, producers, content registry, external contracts, cross-authority references, artifacts, evidence, and sinks. A 90-case malformed-container/record sweep across these 15 registries completed with no captured exceptions and no successful final audit. Its unchanged control passes. This is a bounded sweep of these shapes, not an exhaustive registry qualification. Its first 90-second attempt timed out and is retained as inconclusive; the already-started 180-second rerun completed with exit 0. It was not restarted after the documentation-only direction.

Evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-59fe-correction-review-f4ot3jby
```

`probe.py` and the `ed6/` and `59fe/` source exports preserve the paired collectors. `ed6-occurrences-results.json`, `59fe-occurrences-results.json`, the corresponding `reasons` and `nonfinite` result files, and `59fe-adjacent-results.json` retain raw authority/catalog/preflight/ledger bytes and full route results. `extra-probes.py`, `59fe-extra.log`, and `59fe-extra-results.json` retain the overflow reproduction, finite controls, serializer checks, and continuation/binding results. `migration-probes.py`, its log, and `migration-probes-results.json` retain 40 actual migration subprocess observations, including exact argv, stderr, status, and input/output preservation. `collector-runs.json` records completed sequential collector commands and durations. Exit 0 for these collectors means collection completed; their result files contain both intended refusals and the findings above.

The commands used these bounds, with `E` denoting the evidence directory above:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$E/probe.py" ed6 occurrences
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 640 python3 -B "$E/run-collectors.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B "$E/probe.py" 59fe adjacent
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B "$E/extra-probes.py" 59fe
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B "$E/migration-probes.py"
```

The first command exits 0. The sequential runner completes candidate occurrences, both reason runs, and both literal-constant runs with exit 0 per child, then exits 1 when its first adjacent sweep exceeds the 90-second child bound; its queued general overflow sweep never starts. The separate adjacent rerun, extra collector, and migration collector each exit 0. Migration subprocesses have individual 15-second bounds, and fixture Git operations retain 30-second bounds.

Retained verification results are:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
```

**58/58 tests pass in 1.428 seconds**, recorded in `migration.log`.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_standalone_outcomes_validate_occurrence_identity_inventory \
  OccurrenceSchemaV2Test.test_trusted_stage_ids_standalone_and_continuation \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks \
  OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes \
  OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic \
  OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition \
  OccurrenceSchemaV2Test.test_public_audits_reject_malformed_v1_outcome_status \
  OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules \
  OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution \
  OccurrenceSchemaV2Test.test_migration_is_deterministic_and_preserves_legacy_record
```

**11/11 tests report `OK` in 34.414 seconds**, recorded in `focused.log`. The surrounding shell command subsequently exits 1 because its status-capture trailer attempted to assign zsh's read-only variable `status`. This is a collection-wrapper error after the test result, not a failed test. No successful wrapper exit is claimed and no redundant rerun was performed.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_malformed_authority_occurrence_registries_are_structured_on_all_routes \
  OccurrenceSchemaV2Test.test_malformed_reason_registries_are_structured_and_reason_bindings_remain \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries
```

**3/3 tests pass in 56.792 seconds, exit 0**, recorded in `new-methods.log`. No full occurrence suite or `make test-locked-surface-reconciliation-schema` gate ran in this review. The smallest next useful check is a paired exponent-overflow regression across the shared reader and affected public routes, after correction. The existing Makefile timeout remains `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500`, used by the occurrence recipe; the migration recipe remains bounded by 60 seconds. AST inventory counts 139 occurrence methods and 58 migration methods.

Candidate status is clean; exact commit/tree, base ancestry, and cumulative `git diff --check` pass. Cumulative scope remains six files, 5,593 insertions and 407 deletions: Makefile plus the five established schema/checker/migration/test files. Exact candidate file hashes are:

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
6f5b1412cea46d93e1f500c52e1305321f2798652bf5090c4e50ff281179d6f8  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
e1abae7fb01bbcd38216504a1c2829282a49c1749f770eefd3061ca192478fe6  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers retain their initial bytes and inodes:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The controller ledger was already modified before review. `initial-integrity.json` and `final-integrity.json` also show unchanged bytes and inodes for all six candidate files; `git-checks.json` preserves the Git observations. Only this report is written and committed in the controller. No candidate or ledger edit, integration, push, Stage 0 advancement, or package acceptance occurs.
