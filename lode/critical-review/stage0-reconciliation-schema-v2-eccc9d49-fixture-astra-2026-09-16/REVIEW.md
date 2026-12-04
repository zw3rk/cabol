**ACCEPT — the local dependency-validator test double now accepts and forwards the canonical reasons registry. The retained validator-sensitivity mutation still works.**

Reviewed on 2026-09-16 against commit `eccc9d49ac6eb7ed05842b317680f066dcc251e7`, tree `1873ab0e5a456e76a09679a973f9563b5f800b37`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The base is `225d6dbfbe03483a9812590b24832f54c177694d`; the cumulative base is `6a7a180681c753c20078cd24215f36893d1d6674`. The [225 full-gate receipt](../stage0-reconciliation-schema-v2-225d6dbf-full-gate-2026-09-16/GATE-RESULT.md) records the retained test's signature error. This review accepts that bounded correction. It does not accept the cumulative package or replace its full gate.

The exact diff changes two lines in `scripts/test/family/test_locked_surface_occurrence_schema.py`. At line 6147, the local `without_implicit_domain_receipt_comparison` function gains `reasons: object = None`; at line 6152, its call to the real dependency validator forwards `reasons` as the sixth positional argument. Removing those two additions from the candidate AST produces an AST identical to 225. Production code, every assertion, the receipt mutation, and the prior fixture enrollment correction are unchanged.

The real validator accepts the sixth registry argument as `reason_records`, and `validate_authority` already passes the canonical registry in that position. The test double still deep-copies the evidence and changes only `compile-receipt`'s compared `domain` to `source-language`. It then calls the real validator with the original authority, occurrence inventory, error list, dependency registry, and reasons registry. It does not filter errors or replace the real validation.

The exact retained test reproduces the prior failure and passes on the candidate:

| Check | Result | Test-reported time |
|---|---|---:|
| 225 `test_implicit_dependency_domain_binds_receipt_to_stage` | Exit 1; one `validator-sensitivity` error | 0.007 s |
| eccc same retained test | Exit 0; 1/1 pass | 0.004 s |
| Eight related dependency/runtime-binding methods | Exit 0; 8/8 pass | 10.194 s |
| Three prior correction methods | Exit 0; 3/3 pass | 27.011 s |
| Retained focused methods | Exit 0; 11/11 pass | 31.201 s |
| Migration suite | Exit 0; 58/58 pass | 0.772 s |

The exact 225 error is:

```text
TypeError: ...without_implicit_domain_receipt_comparison() takes from 4 to 5 positional arguments but 6 were given
```

The red run uses the five exact Python files exported from 225. The green runs use the candidate's unmodified test files. A separate read-only observer wraps the real dependency validator and runs the same test. It records all three intended cases, without changing the validator's return or errors:

| Authority receipt domain | Domain supplied for comparison | Added dependency errors |
|---|---|---|
| `source-language` | `source-language` | None |
| `host-language` | `host-language` | `dependency execution-compile evidence compile-receipt changes subject or phase` |
| `host-language` | `source-language` | None |

All three observed calls receive six arguments, including the canonical reasons dictionary. The final row is the intentional sensitivity mutation: the stored authority remains mismatched, but the test double changes the copied evidence used for this comparison. The unchanged test asserts that the ordinary mismatch is rejected and the intentional mutation removes that rejection. The observer run has one passing test and no errors or failures.

The Makefile, checker, schema, migration tool, and migration tests are byte-identical to 225 and 452. The finite-number reader correction and strict serializers remain unchanged. No new fallback, coercion, compatibility field, or assertion relaxation is introduced.

Evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-eccc-fixture-review-hoin3cus
```

`225/` contains the exact red exports. `correction.diff` and `scope-checks.json` preserve the diff, AST comparison, and unchanged-file checks. `run-checks.py`, `check-runs.json`, and the six logs preserve exact child command arrays, results, and durations. `sensitivity-probe.py`, its log, and `sensitivity-results.json` preserve the pass-through observer and the three events above.

With `E` denoting that directory, the review commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 450 python3 -B "$E/run-checks.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B "$E/sensitivity-probe.py"
```

Both exit 0. The runner checks the expected red exit before running the five green groups sequentially. Its exact retained-test children have 30-second bounds. The red child is:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B \
  "$E/225/test_locked_surface_occurrence_schema.py" \
  OccurrenceSchemaV2Test.test_implicit_dependency_domain_binds_receipt_to_stage
```

The green child substitutes `scripts/test/family/test_locked_surface_occurrence_schema.py` and runs in the candidate worktree. The eight related methods run with:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes \
  OccurrenceSchemaV2Test.test_dependency_records_bind_owner_work_package_and_scope \
  OccurrenceSchemaV2Test.test_dependency_binding_rejects_empty_null_and_wrong_types \
  OccurrenceSchemaV2Test.test_closed_analysis_dependency_needs_its_own_evidence_and_domain \
  OccurrenceSchemaV2Test.test_analysis_open_dependency_cannot_close_with_execution_receipt \
  OccurrenceSchemaV2Test.test_classification_dependency_closure_is_limited_to_non_invocation \
  OccurrenceSchemaV2Test.test_dependency_aliases_are_rejected_without_losing_open_obligations \
  OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash
```

The remaining commands are:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_malformed_authority_occurrence_registries_are_structured_on_all_routes \
  OccurrenceSchemaV2Test.test_malformed_reason_registries_are_structured_and_reason_bindings_remain \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries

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

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
```

No child times out. No full occurrence suite or `make test-locked-surface-reconciliation-schema` gate runs, as directed. The remaining package check is that full gate under controller scheduling. Its Make dry run still specifies 60 seconds for migration and `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500` for occurrences. The AST inventory remains 139 occurrence methods and 58 migration methods.

Exact commit/tree, both base-ancestry checks, and cumulative `git diff --check` pass. Candidate status is clean. The correction changes one file, two insertions and two deletions. Cumulative scope remains the Makefile and the five established Python files, 5,642 insertions and 409 deletions. Exact candidate hashes are:

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
9cf037f1d2f3266b472aa861744c9318ab20d427a152e8c654dd340b04e33ab6  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
391cb0517074425537bad8d289f632256a71229dde587c640670c3b12c20d950  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers retain their initial bytes and inodes:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The controller ledger was already modified, and `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` was already untracked; both are left untouched. `initial-integrity.json` and `final-integrity.json` also confirm unchanged bytes and inodes for all six candidate files during review. `git-checks.json` preserves Git observations and the Make dry run. Only this report is written and committed in the controller. No candidate edit, ledger edit, integration, push, Stage 0 advancement, or cumulative package acceptance occurs.
