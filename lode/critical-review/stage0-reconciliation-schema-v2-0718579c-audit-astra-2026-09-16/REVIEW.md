**REJECT `0718579c0579847752244d561e934ce9fc1dc624` for bounded acceptance.** The two added guards repair the six reported audit failures. An independent check found another reachable unguarded membership operation: a non-string reconciliation outcome status can raise `TypeError` in final audit and prevent later diagnostics from being reported.

Reviewed on 2026-09-16 against rejected base `d04eb333ae94d674621c599c9d224dc0492f2100`, with cumulative scope base `6a7a180681c753c20078cd24215f36893d1d6674`. Candidate tree: `7d4989f14f1e2c5f29d85c8d7de69b7235107c26`. Candidate worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Project instructions and the [prior rejection](../stage0-reconciliation-schema-v2-d04eb333a-fullgate-fix-astra-2026-09-16/REVIEW.md) were read. No candidate file or Makefile was edited. The controller reserved the full gate; no full occurrence-schema suite or heavyweight build ran.

**Blocking finding — final audit still permits an unhandled outcome-status type error.** In `scripts/test/family/check_locked_surface_migration_ledger.py:629`, `_audit_reconciliation` evaluates:

```python
if final and isinstance(outcome, dict) and outcome.get("status") in RECONCILIATION_OUTCOME_STATUSES:
```

The earlier check at line 620 records an invalid status, but does not guard this later set membership. A list or object therefore raises `TypeError: unhashable type`. The public `--audit` route reaches this operation from the `ExpectedDocumentError` handler at line 2196. The exception occurs before the handler prints its accumulated diagnostics or returns normally. The canonical `reconciliation` field with an explicit v1 schema is sufficient to reach the existing v1 validation branch; no alternate field or newly introduced compatibility path is needed.

A minimal real CLI reproduction uses the following ledger below a temporary `--repo` with no trusted catalog:

```json
{
  "rows": [
    {
      "id": "probe",
      "reconciliation": {
        "schema": "cabol.family.reconciliation/v1",
        "consumers": [{"id": "consumer", "outcome": {"status": []}}]
      }
    },
    {"id": "later-sentinel"}
  ]
}
```

Run the exact candidate script with `--repo <temporary-repo> --audit`. Replacing the list with an object gives the same result. With status `"positive"`, final audit returns an ordinary failure and includes the later row diagnostic. Both malformed values also return ordinary failures under `--stage0-audit`, including `has unknown or omitted outcome` and the later row diagnostic. Missing fields in this small reproduction are deliberate diagnostic inputs; they must not turn validation into an exception.

The independent six-case subprocess regression exits `1` with **two assertion failures**, for list/object statuses under `--audit`. The two correctly typed status controls and the two Stage 0 malformed-status cases pass. Each case checks return code `1`, unchanged ledger bytes and inode, absence of a traceback, the original catalog diagnostic, and the later row diagnostic. The two failures occur at the no-traceback assertion, after preservation checks. Captured output confirms that the later row diagnostic is absent in both failing cases. Exit status alone would miss this defect.

A separate real CLI comparison with a larger row fixture reproduces the same two exceptions on both `d04` and `071`; this operation is not newly added by `071`. It remains an unresolved instance of the unsafe audit continuation identified in the prior rejection. This review does not claim an independently executed comparison with a pre-`d04` revision for this new finding. No false acceptance or ledger write was observed.

Required correction: guard the final outcome-status membership operation with a stable-string check, retain the existing invalid-status diagnostic, and preserve later independent diagnostics. Add paired public CLI tests for list/object values and a valid status such as `"positive"`, covering both audit flags. Assert the trusted-input diagnostic, no traceback, later diagnostics, and unchanged ledger bytes/inode. Preserve the retained continuation tests and canonical v2 fields. Do not replace validation with a broad exception handler that drops diagnostics, introduce coercion, or expand compatibility behavior.

**The reported repairs pass.** Independent real subprocess tests reproduce all six reported failures on `d04`: embedded `sha256` list/object under both audit flags, and row disposition list/object under final audit. All ten cases pass on `071`, including both correctly typed hash/disposition controls and the two Stage 0 malformed-disposition cases. The candidate's own new ten-case method also passes; running that exact new method beside exact `d04` production files produces the same six assertion failures.

Both new production guards short-circuit before the unsafe operation. No assertion weakening or existing test-method change occurs in the bounded delta. The new test's controls establish correctly typed hash/disposition behavior when the catalog is missing; they are not complete valid-ledger acceptance controls. Its embedded completeness value is `"complete"`, while the checker accepts `"complete-source"`, `"illustrative-fragment"`, or `"fragment/reference"`. This does not invalidate its exception regression, but successful embedded-program acceptance is not proved by those controls.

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

These tests retain the dependent-closure fixture repair, runtime-proof-reference fixture repair, and live-v2 row-alias diagnostic aggregation. The canonical-only/no-fallback control passes. The bounded production delta adds no fields, aliases, fallback readers, adapters, or coercion. The schema and migration tool are byte-identical to `d04`; this is not a fresh line-by-line review of the entire cumulative patch.

The neighboring-field check exercised **756 direct audit cases**: 54 row, embedded-program, embedded-review, evidence-kind, and legacy reconciliation field paths; seven JSON values (`null`, `true`, `0`, `[]`, `{}`, `[[]]`, `[{}]`); and both audit modes. Four cases raise, all at the identified final outcome-status membership operation. The other 752 return diagnostic lists and retain a later sentinel-row diagnostic. The field paths and every result are preserved in `nearby.json`. Static inspection also checked the nearby string guards before program identity hashing, disposition/completeness membership, affected-language sets, review program-ID sets, and evidence-kind sets. This is bounded malformed-shape coverage, not exhaustive validation. The matrix starts from the new test's row fixture and inherits its completeness limitation noted above.

The existing aggregation uses ordered diagnostic deduplication and preserves later diagnostics in the passing retained tests and sentinel controls. The newly identified exception prevents a general claim that aggregation always preserves them.

| Check | Outcome | Unittest time |
|---|---|---:|
| Independent original CLI regression, exact `d04` | Exit 1; 3 methods, 10 cases, 6 assertion failures | 0.899s |
| Independent original CLI regression, exact `071` | Exit 0; 3 methods, 10 cases pass | 1.377s |
| Candidate new test with exact `d04` production | Exit 1; 1 method, 10 cases, 6 assertion failures | 0.693s |
| Candidate new test with exact `071` production | Exit 0; 1 method, 10 cases pass | 0.682s |
| Candidate retained repairs and adjacent controls | Exit 0; 10/10 methods | 18.864s |
| Candidate migration-ledger suite, candidate cwd | Exit 0; 58/58 methods | 0.538s |
| Neighboring-field matrix and CLI observation collector | Collector exit 0; 4 direct exceptions; 2 CLI exceptions per revision | 1.416s wall time |
| Independent remaining-outcome-status regression, exact `071` | Exit 1; 1 method, 6 cases, 2 assertion failures | 0.261s |

Collectors report observations and may exit zero despite recorded exceptions. The rejection rests on the recorded exception paths and the separate failing subprocess unittest, not collector status.

All driver commands had a 65-second process-group wall-clock bound, followed by TERM and a five-second KILL grace if needed. None timed out. Public subprocess probes had individual 10-second bounds; fixture Git operations retained their existing 30-second bounds. Commands ran sequentially. Python came from the existing Nix environment. No packages were installed.

Evidence directory:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-071-review-oe_btmao
```

The five reviewed files were reconstructed with `git show <exact-commit>:scripts/test/family/<file>`. `base/` and `candidate/` hold exact snapshots. `base-production-candidate-tests/` holds candidate test files with exact base production files. `bounded.diff`, `cumulative.diff`, `initial-integrity.json`, all command JSON files and logs, CLI capture JSON files, `nearby.json`, and the probe scripts preserve the evidence. A `preaggregation/` snapshot was prepared but was not executed and supports no outcome claim.

Executed test commands follow. `E` denotes the evidence directory above; command JSON files record actual argv, cwd, bounds, exits, and elapsed time. Relative commands ran from `E`.

```sh
python3 -B "$E/run.py" base-cli-regression python3 -B "$E/test-cli-regression.py" base -v
python3 -B "$E/run.py" candidate-cli-regression python3 -B "$E/test-cli-regression.py" candidate -v
python3 -B "$E/run.py" candidate-retained python3 -B "$E/candidate/test_locked_surface_occurrence_schema.py" -v OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic OccurrenceSchemaV2Test.test_live_v2_row_aliases_and_later_diagnostics OccurrenceSchemaV2Test.test_dependency_binding_rejects_empty_null_and_wrong_types OccurrenceSchemaV2Test.test_closed_analysis_dependency_needs_its_own_evidence_and_domain OccurrenceSchemaV2Test.test_product_and_sidecar_shapes_keep_later_diagnostics OccurrenceSchemaV2Test.test_runtime_proof_references_guard_qualified_and_local_outcomes OccurrenceSchemaV2Test.test_malformed_candidate_shapes_return_errors_without_exceptions OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks
REVIEW_TEST_CWD=/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 python3 -B run.py candidate-migration python3 -B /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_migration_ledger.py
python3 -B run.py nearby python3 -B probe-nearby.py
python3 -B run.py candidate-new-test python3 -B candidate/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition
python3 -B run.py base-new-test python3 -B base-production-candidate-tests/test_locked_surface_occurrence_schema.py -v OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition
python3 -B run.py candidate-nearby-regression python3 -B test-nearby-regression.py candidate -v
```

One preliminary private-harness command used the evidence cwd with a repository-relative migration test path and exited `2` because the script was not found. Its command and log are preserved under `candidate-migration-initial-wrong-cwd-*`. The corrected run above uses the candidate cwd and passes 58/58. This harness error is excluded from product findings.

The bounded delta changes only the checker and occurrence-schema test file. The cumulative delta remains exactly the five allowed paths:

```text
scripts/test/family/check_locked_surface_migration_ledger.py
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/migrate_locked_surface_reconciliation.py
scripts/test/family/test_locked_surface_migration_ledger.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both base ancestry checks and both `git diff --check` commands exit `0`. Static method counts are 135 occurrence-schema tests on `071` versus 134 on `d04`, and 58 migration-ledger tests on both. The complete 135-method occurrence suite and complete Make gate remain unrun. The earlier full-gate timeout remains unresolved by this candidate, whose ACL excludes Makefile. After the guard and paired tests pass bounded review, the controller must schedule the complete serialized gate and review its exact resulting head before integration. No full-gate, cumulative, or integration approval is granted here.

Verified SHA-256 values at review start:

```text
Candidate checker: fcea6082d11f8c5356624bb052b5ca52bb7019be65418f188694177e0ee54b9c
Candidate schema tests: 3ee2f6c78e58d95220fc989bf946b5bbc96fb22dc84401eabdd82c3855506a9b
Candidate schema: 47427fc24ffb6420e3f66506956df2bccb77e28d922b35f56ec0b036e8100c96
Candidate migration tool: 04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277
Candidate migration tests: 9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e
Candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Candidate ledger inode: 235623338
Controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
Controller ledger inode: 233350408
```

The candidate worktree was clean at review start. The controller ledger had a pre-existing working-tree modification. The review does not edit either ledger, the candidate, or Makefile. Only this report is written and committed in the controller; final integrity verification is captured in the evidence directory. No push, integration, language acceptance, Stage 0 advancement, or full-gate approval occurs.
