**REJECT `d04eb333ae94d674621c599c9d224dc0492f2100` for bounded acceptance.** It repairs the reported three failing methods, but its new CLI diagnostic aggregation exposes unguarded ledger values to `audit_document`. The public audit commands now raise `TypeError` for inputs that returned an ordinary failure on the exact base. This is a verified production regression, separate from the unresolved full-suite timeout.

Reviewed on 2026-09-16 against base `2af6166296348293c6d2d18537cadc109bd32dee`, with cumulative scope base `6a7a180681c753c20078cd24215f36893d1d6674`. Candidate tree: `c750ecca27947e9770a66441ed2735185e1874e2`. Candidate worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The [bounded base acceptance](../stage0-reconciliation-schema-v2-2af616629-languages-astra-2026-09-16/REVIEW.md) and [base full-gate rejection](../stage0-reconciliation-schema-v2-2af616629-full-gate-2026-09-16/GATE-RESULT.md) were read. No candidate file was edited. No whole occurrence-schema suite or heavyweight build ran; the controller explicitly withheld that lease.

**Blocking finding — new audit continuation can replace structured failure with an exception.** The added call at `scripts/test/family/check_locked_surface_migration_ledger.py:2195` runs `audit_document(candidate, final=args.audit, repo=repo)` inside the `ExpectedDocumentError` handler. It has only established that the submitted ledger is a dictionary. The audit then reaches existing unchecked operations:

- At line 1679, `re.fullmatch(..., program["sha256"])` accepts a list or object through the preceding presence check, then raises `TypeError`. Both `--stage0-audit` and `--audit` fail this way.
- At line 1817, `disposition in {...}` raises for a list or object. The earlier stable-string check records a diagnostic but does not make this later membership operation safe. This affects `--audit`; Stage 0 returns a structured disposition error.

These underlying audit defects predate this delta. Their new reachability from the public CLI's trusted-input failure path is the regression. The exception happens before the handler prints its accumulated diagnostics or returns integer `1`. Calling `main` raises; running the script exits `1` with a traceback. Exit status alone would miss the defect. Neither observation indicates a false acceptance or a ledger write.

The independent subprocess regression uses real temporary ledger files and the real script entry point, with no mocked production function or missing dependency. A deliberately missing catalog triggers the existing typed derivation failure. The exact ledger input is:

```json
{
  "rows": [{
    "id": "probe",
    "disposition": "supported-positive",
    "embedded_inventory_status": "reviewed",
    "affected_languages": ["cabol"],
    "embedded_inventory_reviews": {},
    "embedded_programs": [{
      "language": "cabol",
      "local_id": "program",
      "sha256": [],
      "bytes": 1,
      "completeness": "complete",
      "disposition": "supported-positive",
      "required_features": [],
      "host_line_start": 1,
      "host_line_end": 1
    }]
  }]
}
```

Save it at the normal `LEDGER` path below a temporary `--repo`, then run either audit mode. The base prints `missing trusted occurrence authority catalog: ...` and returns normally. The candidate throws `TypeError: expected string or bytes-like object, got 'list'`. Replacing the hash with an object reproduces the same defect. With the hash restored to a 64-character hexadecimal string, setting the row disposition to a list or object reproduces `TypeError: unhashable type` in final audit.

Ten subprocess cases cover the two valid-field controls, four malformed-hash cases, and four malformed-disposition cases. All ten pass the structured-refusal assertions on the base. Six fail on the candidate; the two valid-field controls and the two Stage 0 disposition cases retain normal failure behavior. Every case checks nonzero status, no traceback, the original catalog diagnostic, unchanged ledger bytes, and unchanged inode. The six candidate failures occur at the no-traceback assertion, after preservation checks.

This is also reproduced with a real, valid, pinned fixture catalog. The same candidate test fixture helper is used with exact base production files and exact candidate production files. A clean enrollment first succeeds on both audit modes in each version. The probe then changes authority `languages` to `[]` and independently adds either the malformed embedded hash or malformed row disposition. The base returns ordinary authority-language failures. The candidate raises in both hash audit modes and in final disposition audit. The helper only substitutes fixture paths and their real hashes; it does not replace validation results. Its exception observer records `status: null` and `EXCEPTION TypeError`, which are failures, not passing outcomes. This second probe rules out the regression being limited to a missing catalog.

Required correction: make these newly reachable audit operations safe for malformed JSON, retain the trusted-input diagnostics and later independent diagnostics, and always return an ordinary failure. Add paired public CLI regressions for the malformed and correctly typed hash/disposition cases, including missing/invalid catalog and malformed enrolled authority routes. Keep existing continuation assertions. A blanket exception catch that discards the later diagnostics would not establish the intended correction. Keep canonical fields; do not introduce coercion, aliases, fallback parsing, adapters, or compatibility behavior.

The reported base inventory is independently reproduced:

| Base method | Independent result | Candidate result |
|---|---|---|
| `test_dependent_closure_subjects_return_structured_errors_on_all_routes` | Eight setup errors: null, integer, unknown string, empty string, list, object, list-later, object-later | Pass |
| `test_runtime_proof_references_preserve_later_result_diagnostic` | Two setup errors: list and object proof references | Pass |
| `test_live_v2_row_aliases_and_later_diagnostics` | Six assertion failures: `sink_registry`, `result_type`, and `host_id`, each on both CLI audit routes | Pass |

The exact-base three-method run exits `1`: **3 methods, 10 errors, 6 failures, 13.522 seconds**. The exact-candidate run exits `0`: **3/3, 18.098 seconds**. This fully accounts for the claimed 10-plus-6 inventory in those methods. It does **not** establish that these were the only failures among all 134 methods: both recorded full-gate attempts timed out, no complete owner inventory was supplied, and the controller prohibited a new full run. No exhaustive-inventory or full-gate claim is made here.

Every hunk of the bounded two-file delta was inspected. The fixture corrections derive expected census shape from valid authority bytes before publishing malformed candidates. The dependent-subject correction changes the submitted authority dependency, outcome stage, and closure subject together. The test-only `row_edit` hook changes the submitted row after clean derivation and before writing the actual temporary ledger. Both standalone schema audit modes now see the same submitted row as the checker paths. The runtime proof-reference correction mutates a copied candidate and retains the malformed proof reference plus independent result-identity mutation. Its direct outcomes check also uses that candidate.

No assertion weakening was found in those fixture changes. An AST comparison finds exactly the two fixture methods changed, all their `self.assert*` calls unchanged, and no added or removed test methods. Schema methods remain 134; migration-ledger methods remain 58. The CLI aggregation preserves ordered distinct error strings and a failure return when the downstream audit completes, but the finding above prevents that property from holding for all covered malformed inputs. The bounded delta adds no compatibility fields or fallback readers. The retained `test_live_v2_consumers_do_not_restore_removed_fallbacks` test passes. This is a bounded delta review, not a fresh line-by-line review of the entire cumulative 6,783-line patch.

Independent checks ran sequentially under a 65-second wall-clock bound per driver command. The runner starts a process group and sends TERM, then KILL after five seconds if needed. None of the accepted runs timed out. Subprocess CLI probes have their own 10-second bound; fixture Git operations retain their existing 30-second bounds.

| Check | Result | Unittest time |
|---|---|---:|
| Exact base, reported three failing methods | Exit 1; 10 errors, 6 failures | 13.522s |
| Exact candidate, same three methods | Exit 0; 3/3 | 18.098s |
| Candidate adjacent/canonical controls | Exit 0; 7/7 | 0.229s |
| Candidate migration-ledger suite, from candidate cwd | Exit 0; 58/58 | 0.548s |
| Independent CLI regression on base | Exit 0; 3 methods, 10 cases | 0.727s |
| Independent CLI regression on candidate | Exit 1; 6 assertion failures, no unittest errors | 0.770s |
| Enrolled-authority comparison | Collector exit 0; three candidate CLI exceptions recorded | 9.327s wall time |

The seven adjacent methods are `test_dependency_binding_rejects_empty_null_and_wrong_types`, `test_closed_analysis_dependency_needs_its_own_evidence_and_domain`, `test_product_and_sidecar_shapes_keep_later_diagnostics`, `test_runtime_proof_references_guard_qualified_and_local_outcomes`, `test_malformed_candidate_shapes_return_errors_without_exceptions`, `test_malformed_authority_identifiers_return_structured_errors_without_exceptions`, and `test_live_v2_consumers_do_not_restore_removed_fallbacks`. These are ten distinct retained schema methods total when combined with the repaired three. The owner's unnamed 5/5 and 2/2 groupings and their timings are not claimed as independently matched.

**Full-suite scheduling remains a separate blocker.** `Makefile:70-71` runs the migration suite under 60 seconds and the occurrence-schema suite under a hard-coded 120 seconds. Increasing only an outer driver timeout cannot defeat the inner 120-second kill. The prior Make run exited `2` after inner exit `124`; the direct 240-second run also timed out. The owner's approximately 391.6-second estimate is not a completed independent timing measurement. None of these runs qualifies the candidate.

A concrete controller-owned scheduling correction is to keep the migration bound at 60 seconds, use a configurable 600-second occurrence-suite bound, and add five-second kill grace to both recipes. For example:

```make
LOCKED_SURFACE_SCHEMA_TEST_TIMEOUT_SECONDS ?= 600

test-locked-surface-reconciliation-schema:
	@PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py
	@PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s $(LOCKED_SURFACE_SCHEMA_TEST_TIMEOUT_SECONDS) python3 scripts/test/family/test_locked_surface_occurrence_schema.py
```

Preserve the existing target help comment. Use an outer driver bound of at least 720 seconds for this configuration:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 720 make -j1 test-locked-surface-reconciliation-schema
```

This is a proposed bounded scheduling configuration, not a measured guarantee that 600 seconds suffices. `Makefile` is outside the candidate's five-file ACL, so this review did not edit it. An outer 240-second driver must also be corrected if the suite needs approximately 392 seconds. The alternative is actual, complete, serialized runtime evidence that the unchanged suite finishes within the existing 120-second recipe limit. Do not remove cases, reduce assertions, or optimize test setup without the required instrumentation and measurements merely to fit that limit.

After fixing the production regression, the controller must schedule the complete Make gate alone, preserve full output and elapsed time, verify all discovered methods ran without skips or failures, and obtain fresh cumulative review on the resulting exact head before integration. The required counts must include any new regression methods. There is no reason to spend a full-suite lease on this rejected candidate.

Evidence is preserved at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d04-review-27napx0c
```

The five reviewed files were reconstructed byte-for-byte using `git show <exact-commit>:scripts/test/family/<file>`. `base/` and `candidate/` hold those snapshots. `bounded.diff`, `cumulative.diff`, `static-integrity.json`, the command JSON files, logs, `new-audit-path.json`, both `*-cli-regression.json` captures, and `enrolled-authority.json` preserve raw evidence. The observation collectors exit zero even when they record exceptions; the rejection relies on their recorded values and the separate failing unittest regression, not collector status.

Executed driver commands use the following evidence directory as `E` for readability; each `*-command.json` records the expanded exact argv and cwd:

```sh
E=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-d04-review-27napx0c
python3 -B "$E/run.py" base-failures python3 -B "$E/base/test_locked_surface_occurrence_schema.py" -v OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic OccurrenceSchemaV2Test.test_live_v2_row_aliases_and_later_diagnostics
python3 -B "$E/run.py" candidate-failures python3 -B "$E/candidate/test_locked_surface_occurrence_schema.py" -v OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic OccurrenceSchemaV2Test.test_live_v2_row_aliases_and_later_diagnostics
python3 -B "$E/run.py" candidate-adjacent python3 -B "$E/candidate/test_locked_surface_occurrence_schema.py" -v OccurrenceSchemaV2Test.test_dependency_binding_rejects_empty_null_and_wrong_types OccurrenceSchemaV2Test.test_closed_analysis_dependency_needs_its_own_evidence_and_domain OccurrenceSchemaV2Test.test_product_and_sidecar_shapes_keep_later_diagnostics OccurrenceSchemaV2Test.test_runtime_proof_references_guard_qualified_and_local_outcomes OccurrenceSchemaV2Test.test_malformed_candidate_shapes_return_errors_without_exceptions OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks
REVIEW_TEST_CWD=/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 python3 -B "$E/run.py" candidate-migration python3 -B /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_migration_ledger.py
python3 -B "$E/run.py" new-audit-path python3 -B "$E/probe-new-audit-path.py"
python3 -B "$E/run.py" base-cli-regression python3 -B "$E/test-cli-regression.py" base -v
python3 -B "$E/run.py" candidate-cli-regression python3 -B "$E/test-cli-regression.py" candidate -v
python3 -B "$E/run.py" enrolled-authority python3 -B "$E/probe-enrolled-authority.py"
```

Most commands use the evidence directory as cwd; the migration suite uses the candidate cwd because retained tests read the repository catalog. Three preliminary private-harness mistakes are preserved but excluded from findings: the first subprocess regression used an incorrect catalog-diagnostic substring; the first migration run used the evidence cwd and reported seven missing-catalog failures; and the first enrolled-authority probe used the fixture's pre-normalization row ID. Correcting those harness errors and rerunning did not alter candidate or base files.

The bounded delta changes only `check_locked_surface_migration_ledger.py` and `test_locked_surface_occurrence_schema.py`. The cumulative delta remains exactly these five allowed paths:

```text
scripts/test/family/check_locked_surface_migration_ledger.py
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/migrate_locked_surface_reconciliation.py
scripts/test/family/test_locked_surface_migration_ledger.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both `git diff --check` commands and both base ancestry checks exit `0`. Candidate schema, migration tool, and migration-ledger tests are byte-identical to the bounded base. Verified SHA-256 values:

```text
Candidate checker: f77dbd792838f8f0ebc5fec6487f6fb85ae2c1d0d196a262f7b1c765b627dc6a
Candidate schema tests: 64d0972be3178affe6797df4e5de6422b7191107e17a1bae1d8ae67fc030eb39
Candidate schema: 47427fc24ffb6420e3f66506956df2bccb77e28d922b35f56ec0b036e8100c96
Candidate migration tool: 04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277
Candidate migration tests: 9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e
Candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Candidate ledger inode: 235623338
Controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
Controller ledger inode: 233350408
```

The candidate HEAD/tree/status and both ledger hashes/inodes remain unchanged. The controller ledger had a pre-existing working-tree modification, which was preserved. Only this report is written and committed in the controller. No integration, push, language acceptance, Stage 0 advancement, or cumulative/full-gate approval occurred.
