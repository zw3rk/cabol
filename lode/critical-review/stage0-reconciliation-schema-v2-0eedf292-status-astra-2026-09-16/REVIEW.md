**ACCEPT `0eedf2929622a917de4aa4805f23cb517c083a1f` for bounded outcome-status review.** The final-audit guard repairs both reproduced exceptions and preserves the invalid-status and later-row diagnostics. No additional unchecked operation was found in the adjacent outcome fields examined below. The complete occurrence-schema suite and Make gate remain outstanding; this report does not grant integration approval.

Reviewed on 2026-09-16 against rejected base `0718579c0579847752244d561e934ce9fc1dc624`, with cumulative scope base `6a7a180681c753c20078cd24215f36893d1d6674`. Candidate tree: `87be5fac12e96b12b55b9cf6de01801373a59399`. Candidate worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Project instructions and the [071 rejection report](../stage0-reconciliation-schema-v2-0718579c-audit-astra-2026-09-16/REVIEW.md) were read. No candidate file, ledger, or Makefile was edited.

The production delta is one condition at `scripts/test/family/check_locked_surface_migration_ledger.py:629`: `_stable_string(outcome.get("status"))` now precedes membership in `RECONCILIATION_OUTCOME_STATUSES`. `_stable_string` accepts only non-empty strings. The earlier unknown-status diagnostic remains in place. This prevents unhashable JSON values from reaching the final membership operation without coercing them or accepting them as valid statuses.

The independent subprocess regression replays the prior review's six cases against fresh exact-commit snapshots. It uses canonical `reconciliation` with an explicit v1 schema, an outcome status of `"positive"`, `[]`, or `{}`, a later sentinel row, and both `--stage0-audit` and `--audit`. There is no trusted catalog in the temporary repository. It checks exit `1`, unchanged ledger bytes and inode, absence of a traceback, the trusted-catalog diagnostic, the later-row diagnostic, and the invalid-status diagnostic for non-string values.

On `071`, the two final-audit cases with `[]` and `{}` fail the no-traceback assertion. Captured output shows `TypeError: unhashable type` at line 629 and no later-row diagnostic. Both Stage 0 malformed-status cases and both correctly typed controls pass. On `0eed`, all six pass. All twelve executions preserve their ledger bytes and inode. This is an independent execution of the prior regression, not a new claim inferred from its report.

The candidate's new six-case method was also run unchanged against both revisions' production files. It has the same two failing cases on `071` and passes all six on `0eed`. In addition to the common diagnostics and preservation checks, its final-audit string control requires `positive v1 outcome requires trusted v2 migration`; the Stage 0 string control requires the missing-registry diagnostic. These controls demonstrate ordinary diagnostic behavior for a correctly typed status. Their intentionally incomplete ledgers do not demonstrate successful ledger acceptance.

The new test exercises the already existing explicit-v1 diagnostic branch through the canonical field. The bounded delta adds no alias, fallback reader, adapter, schema field, compatibility path, or coercion. No existing test method changed: AST comparison preserves all 135 prior occurrence-schema methods and all 58 migration methods. There are now 136 occurrence-schema methods. The schema, migration tool, and migration tests are byte-identical to `071`.

The original ten CLI cases also pass, both in the prior independent subprocess probe and in the unchanged candidate method `test_public_audits_reject_malformed_embedded_hash_and_disposition`. These cover list/object embedded hashes under both flags, list/object row dispositions under both flags, and correctly typed controls. The existing fixture's completeness value remains `"complete"`, so these controls continue to establish structured diagnostic behavior rather than successful embedded-program acceptance.

The three retained repairs and seven adjacent methods pass together, **10/10**:

- `test_dependent_closure_subjects_return_structured_errors_on_all_routes`
- `test_runtime_proof_references_preserve_later_result_diagnostic`
- `test_live_v2_row_aliases_and_later_diagnostics`
- `test_dependency_binding_rejects_empty_null_and_wrong_types`
- `test_closed_analysis_dependency_needs_its_own_evidence_and_domain`
- `test_product_and_sidecar_shapes_keep_later_diagnostics`
- `test_runtime_proof_references_guard_qualified_and_local_outcomes`
- `test_malformed_candidate_shapes_return_errors_without_exceptions`
- `test_malformed_authority_identifiers_return_structured_errors_without_exceptions`
- `test_live_v2_consumers_do_not_restore_removed_fallbacks`

These retain the dependent-closure fixture repair, runtime-proof-reference fixture repair, live-v2 row-alias diagnostic aggregation, and canonical-only/no-fallback control. This bounded review does not repeat a line-by-line audit of the whole cumulative patch.

Adjacent outcome fields were inspected and independently exercised. All status set memberships now have stable-string guards. Negative-outcome phase membership is similarly guarded; phase/assertion truth checks follow string checks. The runtime-negative disposition comparison uses JSON-safe equality, and its resolution access is conditional on an object. There is no adjacent unguarded set lookup in these operations.

The new private field matrix covers eight paths: consumer `outcome`, `outcome.status`, `outcome.phase`, `outcome.assertion`, consumer `disposition`, consumer `resolution`, `resolution.disposition`, and `resolution.kind`. It substitutes `null`, `false`, `0`, `""`, `[]`, `{}`, `[[]]`, and `[{}]` under each of the four recognized statuses and both audit modes. All **512 direct cases** return string diagnostic lists and retain the sentinel-row diagnostic. A separate **32-case real CLI matrix** substitutes list/object values at each path under both flags, starting with a runtime-negative outcome. Every case returns `1`, preserves the catalog and later-row diagnostics, has no traceback or TypeError, and preserves ledger bytes and inode. It also checks status, phase, and assertion diagnostics where applicable. This is bounded malformed-field coverage, not exhaustive validator coverage.

The first private matrix run had an assertion error in the review harness: it tested whether the diagnostic prefix was an entire list element, although the actual element appends `; corpus role is not one of the accepted roles`. That produced 512 direct-case assertion failures; all 32 CLI cases passed, and the direct calls returned diagnostic lists. The initial script, records, command, and log are preserved with `initial-` prefixes. Only the private harness was corrected to match the intended prefix within a diagnostic; its rerun passes. This harness correction changes no candidate test or product expectation and is excluded from product findings.

| Check | Outcome | Unittest time |
|---|---|---:|
| Independent six-case status regression, exact `071` | Exit 1; two expected assertion failures | 0.808s |
| Independent six-case status regression, exact `0eed` | Exit 0; six cases pass | 0.797s |
| New candidate method with exact `071` production | Exit 1; two expected assertion failures | 0.652s |
| New candidate method with exact `0eed` production | Exit 0; six cases pass | 0.631s |
| Original independent CLI regression, exact `0eed` | Exit 0; 3 methods, ten cases pass | 0.963s |
| Original candidate ten-case method | Exit 0; ten cases pass | 1.045s |
| Retained repairs and adjacent controls | Exit 0; 10/10 methods | 49.940s |
| Migration-ledger suite, candidate cwd | Exit 0; 58/58 methods | 0.774s |
| Corrected adjacent outcome-field matrix | Exit 0; 2 methods, 544 cases pass | 5.537s |

All driver commands used a 65-second process-group wall-clock bound, then TERM and a five-second KILL grace if needed. None timed out. Public subprocess probes had individual 10-second bounds. Existing fixture Git commands retained their 30-second bounds. Test commands ran sequentially using Python from the existing Nix environment; no package installation or heavyweight build was needed. These timings are observations, not a performance comparison.

Evidence directory:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0eed-status-review-bft6duhm
```

`base/` and `candidate/` contain the five reviewed files reconstructed with `git show <exact-commit>:scripts/test/family/<file>`. `base-production-candidate-tests/` pairs exact base production with unchanged candidate tests. The directory preserves the bounded/cumulative diffs, initial/final integrity records, static checks, all executed command JSON files and logs, status/CLI observations, and adjacent-field records. The copied `probe-nearby.py` was not executed and supports no result claim.

Executed test commands follow. `E` denotes the evidence directory; relative commands ran there. Each command JSON records the actual argv, cwd, timeout, exit, and elapsed time.

```sh
python3 -B run.py base-status-regression python3 -B test-nearby-regression.py base -v
python3 -B run.py candidate-status-regression python3 -B test-nearby-regression.py candidate -v
python3 -B run.py candidate-new-test python3 -B candidate/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_public_audits_reject_malformed_v1_outcome_status
python3 -B run.py base-new-test python3 -B base-production-candidate-tests/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_public_audits_reject_malformed_v1_outcome_status
python3 -B run.py candidate-original-cli-regression python3 -B test-cli-regression.py candidate -v
python3 -B run.py candidate-original-test python3 -B candidate/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition
python3 -B run.py candidate-retained python3 -B candidate/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic OccurrenceSchemaV2Test.test_live_v2_row_aliases_and_later_diagnostics OccurrenceSchemaV2Test.test_dependency_binding_rejects_empty_null_and_wrong_types OccurrenceSchemaV2Test.test_closed_analysis_dependency_needs_its_own_evidence_and_domain OccurrenceSchemaV2Test.test_product_and_sidecar_shapes_keep_later_diagnostics OccurrenceSchemaV2Test.test_runtime_proof_references_guard_qualified_and_local_outcomes OccurrenceSchemaV2Test.test_malformed_candidate_shapes_return_errors_without_exceptions OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks
REVIEW_TEST_CWD=/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 python3 -B run.py candidate-migration python3 -B /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_migration_ledger.py
python3 -B run.py candidate-adjacent-outcome-fields python3 -B test-adjacent-outcome-fields.py -v
```

The last command ran once with the initial private-harness assertion and once after correction, as disclosed above. Both executions are retained.

Both base ancestry checks and both `git diff --check` commands return `0`. The cumulative changed-path set remains exactly the five allowed files:

```text
scripts/test/family/check_locked_surface_migration_ledger.py
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/migrate_locked_surface_reconciliation.py
scripts/test/family/test_locked_surface_migration_ledger.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

The candidate remains at the specified head/tree with a clean worktree. All five file hashes and inodes, the candidate Makefile, and both ledgers match their initial integrity records. Verified ledger identities:

```text
Candidate SHA-256: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Candidate inode: 235623338
Controller SHA-256: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
Controller inode: 233350408
```

The controller ledger's existing working-tree modification is preserved. Only this report is written and committed in the controller. No push, merge, language acceptance, Stage 0 advancement, or full-gate approval occurs. The full 136-method occurrence-schema suite and `make test-locked-surface-reconciliation-schema` were deliberately not run because the controller reserved that gate. The previous full-gate timeout is not resolved by this one-line guard; the next required check is the complete serialized gate followed by review of its exact resulting head.
