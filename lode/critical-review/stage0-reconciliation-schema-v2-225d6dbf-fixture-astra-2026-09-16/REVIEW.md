**ACCEPT — the minimal fixture correction closes the reported enrollment-scope regression. The previously verified finite-number production change remains unchanged.**

Reviewed on 2026-09-16 against commit `225d6dbfbe03483a9812590b24832f54c177694d`, tree `a3ebdae096203eacdd8efed3e074e585981b50ea`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The rejected base is `452480e6ff4ff0b41638dd715e018ce1fc442ff4`; the cumulative base is `6a7a180681c753c20078cd24215f36893d1d6674`. The [452 review](../stage0-reconciliation-schema-v2-452480e6-finite-astra-2026-09-16/REVIEW.md) records the fixture finding and the finite-number product evidence. This verdict accepts the bounded follow-up correction. It does not accept the complete cumulative package or replace its full gate.

The exact diff changes only `scripts/test/family/test_locked_surface_occurrence_schema.py`: six lines inserted and six removed. It moves the existing `metadata_results` assignment to line 8686, inside the four temporary authority/catalog path and hash patches opened at line 8622. The assignment remains outside the `include_write` conditional, so it runs for both fixture modes. The catalog loader and subprocess setup remain outside that patch block.

The moved assignment is identical at the AST level. Removing that one assignment from each version leaves identical module ASTs. Thus no test assertion, test case, production function, or other fixture operation changes. The three checker metadata calls now use the same temporary enrollment as the fixture's other checker calls. This restores valid controls and the intended rejection/continuation diagnostics without changing their expectations. No compatibility path, fallback, input coercion, or assertion relaxation is introduced.

The retained test reproduces the reported failure on exact exported 452 files and passes on the exact candidate:

| Check | Result | Test-reported time |
|---|---|---:|
| 452 `test_language_metadata_valid_multiple_names_and_continuation` | Exit 1; 24 subtest failures | 4.331 s |
| 225 same retained test | Exit 0; 1/1 pass | 5.863 s |
| 225 three previous correction methods | Exit 0; 3/3 pass | 30.810 s |
| 225 retained focused methods | Exit 0; 11/11 pass | 33.006 s |
| 225 migration suite | Exit 0; 58/58 pass | 0.965 s |

The 452 failure still reports the production catalog as missing on valid controls, and loses the expected metadata diagnostics on malformed controls. The 225 test retains all 24 affected assertions and passes them. The candidate test module is not edited or substituted during these runs. The red run uses the five exact Python files exported from 452, including its own unmodified test fixture.

The Makefile, checker, schema, migration tool, and migration tests are byte-identical to 452. In particular, the shared `parse_float` finite check, `parse_constant` refusal, duplicate-member check, and all production `allow_nan=False` serializers remain intact. The prior review's paired overflow reproduction, 59-case boundary matrix, and output-preservation observations therefore cover the same production bytes. Those broad collectors were not repeated for this fixture-only move. The current three-method rerun includes the finite/exponent-overflow regression and its actual ledger CLI checks.

Evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-225-fixture-review-jmgc6uuv
```

`452/` contains exact exports for the red test. `correction.diff` records the reviewed change. `scope-checks.json` records the AST comparisons and unchanged-file checks. `run-checks.py`, `check-runs.json`, and the five test logs preserve the commands, results, and elapsed times. With `E` denoting this directory, the sequential review runner was:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 410 python3 -B "$E/run-checks.py"
```

It exits 0 after checking the expected red exit and all four green exits. It invokes the metadata test with a 45-second bound for each version. The red command is:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 -B \
  "$E/452/test_locked_surface_occurrence_schema.py" \
  OccurrenceSchemaV2Test.test_language_metadata_valid_multiple_names_and_continuation
```

The green command substitutes `scripts/test/family/test_locked_surface_occurrence_schema.py` and runs in the candidate worktree. The other child commands are:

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

No child times out. No full occurrence suite or `make test-locked-surface-reconciliation-schema` gate runs, as directed. The remaining package check is that full gate under controller scheduling. `make -n test-locked-surface-reconciliation-schema` confirms the migration recipe remains bounded by 60 seconds and the occurrence recipe uses `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500`. The AST inventory remains 139 occurrence methods and 58 migration methods.

Exact commit/tree, both base-ancestry checks, and cumulative `git diff --check` pass. Candidate status is clean. Cumulative scope remains six files: Makefile and the five established Python files, 5,640 insertions and 407 deletions. Exact candidate hashes are:

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
9cf037f1d2f3266b472aa861744c9318ab20d427a152e8c654dd340b04e33ab6  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
241d3cb295d6469ee0d621cfc4b15ef9dac86446d642ee540f5e08fe76a0c39a  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers retain their initial bytes and inodes:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The controller ledger was already modified before review. `initial-integrity.json` and `final-integrity.json` also confirm unchanged bytes and inodes for all six candidate files during this review. `git-checks.json` preserves the Git observations and Make dry run. Only this report is written and committed in the controller. No candidate edit, ledger edit, integration, push, Stage 0 advancement, or cumulative package acceptance occurs.
