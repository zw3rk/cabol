**REJECT — the complete Stage 0 reconciliation schema-v2 candidate is not ready for integration.** The retained corrections and exact-candidate gate pass, but three current input boundaries remain incomplete: malformed ledger rows can be discarded and published by `--write`, an explicit null reconciliation-list member is ignored by both audits, and non-string preflight `controller.head` values are converted into accepted ledger metadata.

Reviewed on 2026-09-16 from exact base `6a7a180681c753c20078cd24215f36893d1d6674` through candidate `e69a2e01eb14587fe5b8e7e56e161277f9ea69fd`, tree `6b261dbd3c074472a5f49000935937bdef751290`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. This is a whole-package rejection. It does not reverse the bounded acceptance of the recent fixture corrections or assert that the three failures were introduced by the last commit. No paired execution against the cumulative base was performed for these new findings.

1. **P2 — validate the submitted row inventory before merging or publishing it.**

   `scripts/test/family/check_locked_surface_migration_ledger.py:2215` iterates `actual.get("rows", [])` before checking the container. Its write precheck only tests simultaneous singular/plural reconciliation fields on dictionary rows. `merge_evidence` at line 1950 then builds `old_by_id` with a filtered dictionary comprehension. Malformed members disappear; duplicate string identities select the last record. The write route does not use the row-shape and identity checks in `validate_document` before these operations.

   A clean, fully enrolled runtime fixture passes actual `--stage0-audit`, `--audit`, and `--write` subprocesses. Changing only the submitted rows produces:

   | Submitted input | Both audit subprocesses | Actual `--write` subprocess |
   |---|---|---|
   | `rows: null`, `true`, or `1` | Exit 1, structured refusal | Exit 1 with an escaping `TypeError` during iteration |
   | `rows: {}`, `"bad"`, `[null]`, or `[{}]` | Exit 1, structured refusal | Exit 0; malformed inventory is discarded and the regenerated ledger replaces it |
   | One row with ID `[]`, `{}`, `null`, `true`, `1`, or `""` | Exit 1, structured refusal | Exit 0; submitted row evidence is dropped and a regenerated row replaces it |
   | Equal duplicate row IDs | Exit 1, duplicate-ID refusal | Exit 0; duplicates collapse and the ledger is replaced |
   | Conflicting duplicate row IDs, later record has `review: []` | Exit 1, duplicate-ID refusal | Exit 0; the later record clears the retained review evidence |

   All audit refusals preserve the scratch ledger's exact bytes and inode. The three write exceptions also preserve both, but do not return a controlled diagnostic. Every successful malformed/duplicate write above changes both bytes and inode. Thus this is not merely a permissive diagnostic helper: the public publication route consumes ambiguous or malformed evidence and replaces the input.

   **Required correction:** check the complete rows container, each row object, and every unique nonempty string ID before iteration, filtering, dictionary construction, or publication. Reject equal as well as conflicting duplicates. Preserve the existing input bytes and inode on every refusal and return ordinary diagnostics without tracebacks. Keep the intended census-refresh behavior; this requirement does not mean that a write must satisfy final outcome closure. Add positive refresh controls and negative container/member/identity/duplicate cases, including both duplicate orders. Silently filtering invalid records or catching the resulting exception after partial processing is insufficient.

2. **P2 — reject malformed members of an explicitly supplied reconciliation list.**

   `locked_surface_occurrence_schema.py:170` validates that `reconciliations` is a list but returns its members without validating them. Schema `audit_document` at line 2070 skips non-dictionaries. Checker `_v2_reconciliations` at line 896 filters them out, `validate_document` at line 2150 only audits dictionary members, and checker `audit_document` at line 1781 skips `None`.

   Starting from the clean fixture, replace the singular record with:

   ```python
   record = row.pop("reconciliation")
   row["reconciliations"] = [record, None]
   ```

   The valid one-element plural control passes. The two-element malformed list also passes checker document validation, both schema audit modes, both checker audit APIs, and both public audit commands. Independent actual subprocesses confirm exit 0 and empty stderr for both `--stage0-audit` and `--audit`. `--write` returns 0 and replaces the inode while preserving the same malformed bytes in this case. The in-process publication observer records one real `os.replace` call.

   All seven named routes were observed through the retained enrollment helper. The authority validator and authority loader receive an unchanged valid authority in this row-only mutation; their successful results are controls, not evidence that they examined malformed ledger bytes. The false acceptances concern the five row-consuming named routes and the two additional checker audit APIs.

   Adjacent list-member probes distinguish this finding from a general claim about every bad member: booleans, integers and lists are also skipped by the schema audits and checker validation, but later checker audit traversal rejects those shapes. The null member is the case independently confirmed to pass both complete audit subprocesses. Empty/unknown-schema dictionaries and equal duplicate reconciliation records were also observed; their checker refusals do not repair the null-member gap.

   **Required correction:** distinguish an absent optional singular record from malformed elements explicitly present in a plural inventory. Validate every supplied member before filtering by schema or constructing mappings; report its row and index. Preserve valid singular, plural, and multiple-authority controls and the existing refusal when singular and plural fields are both present. Require both audit modes and writes to refuse malformed members without replacement. Do not normalize them away.

3. **P2 — validate preflight `controller.head` instead of stringifying arbitrary JSON.**

   Checker `_reviewed_base` at line 1877 uses the strict JSON reader but then returns `str(preflight["controller"]["head"])`. Consequently, strict JSON syntax does not imply a typed metadata record. `expected_document` uses the converted value as the frozen `reviewed_base`.

   Independent actual-subprocess probes changed only the temporary preflight head to `null`, `true`, `1`, `[]`, or `{}`. The census, source, authority and catalog remained unchanged. With the original valid ledger, both audit commands refuse because `reviewed_base` differs, but `--write` succeeds and publishes respectively `"None"`, `"True"`, `"1"`, `"[]"`, or `"{}"`. With the submitted ledger's `reviewed_base` set to the same converted string, **both complete audits and write return 0 for all five values**. Audits preserve bytes and inode; writes replace the inode. This is an actual malformed-value admission, not only a residual `str` call found by inspection.

   The 42-observation collector includes the unchanged valid control and a missing-head negative control, each with both submitted-document variants and all three command flags. Missing head refuses without traceback or file replacement. Fifteen additional observations cover null/list/empty preflight roots and null/list controllers: these also refuse cleanly and preserve bytes/inodes. The confirmed hole is the present, non-string head value. `_census_commit` has adjacent stringification, but no successful malformed-census admission is claimed here.

   **Required correction:** validate the preflight object, controller object, and head value before deriving trusted metadata. Accept the intended nonempty string representation directly; reject non-string values without coercion or fallback. Retain an independently valid census/head control and specific malformed-shape diagnostics. This finding does not establish that the submitted ledger can replace the fixed authority catalog, or that reviewed head must equal census commit. No new commit-equality policy is proposed.

The reproductions use the retained `runtime_authority_fixture` and `_public_runtime_enrollment`. Fixture setup derives a clean expected document before the mutations. The actual-subprocess collectors copy the exact candidate checker and schema into each temporary repository and change only the two fixture authority/catalog path constants and their two SHA-256 constants. They do not replace validation functions, `expected_document`, admission results, or publication operations. Each actual checker subprocess has a 15-second bound; fixture Git calls retain 30-second bounds. The clean controls pass before malformed inputs are assessed.

Evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e69-cumulative-review-6rbgi9gi
```

`probe-collections.py` and `collections-results.json` contain the 27 actual row-container/duplicate command observations, including all input/output documents, plus six direct preflight observations. `probe-reconciliations.py` and `reconciliations-results.json` preserve eight plural-record variants across the helper's public routes. `probe-preflight.py` and `preflight-results.json` preserve the 42 preflight subprocess observations, exact argv, stderr and output documents. `probe-adjacent.py` and `adjacent-results.json` preserve 39 further subprocess observations: null reconciliation, malformed row IDs, equal duplicate rows, and adjacent preflight shapes. `valid-public-control.json` preserves the clean route/write control. The complete inputs, saved statuses and byte/inode comparisons establish the findings; a collector's successful completion is not an assertion that the product accepted only valid inputs.

The initial collection attempt had an invalid exported path-constant replacement; another preliminary export retained incomplete fixture pins. Those private harness results are retained separately and are excluded from all findings. The final collectors above use all four fixture constants and passing complete-ledger controls. They do not modify the candidate or real ledgers.

Executed collector commands, from the candidate cwd, with `E` denoting the evidence directory:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$E/probe-collections.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B "$E/probe-reconciliations.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$E/probe-preflight.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B "$E/probe-adjacent.py"
```

The first three completed with observed exit 0. The last collector produced its complete 39-observation result file; its outer process exit was not retained, so no exit-code claim is made for that collector. Every recorded child command has its actual returned status. No collector result used here timed out.

Retained verification is positive. The following commands ran sequentially on the exact candidate, with no test changes:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_malformed_authority_occurrence_registries_are_structured_on_all_routes \
  OccurrenceSchemaV2Test.test_malformed_reason_registries_are_structured_and_reason_bindings_remain \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries \
  OccurrenceSchemaV2Test.test_language_metadata_valid_multiple_names_and_continuation \
  OccurrenceSchemaV2Test.test_implicit_dependency_domain_binds_receipt_to_stage

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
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

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes \
  OccurrenceSchemaV2Test.test_catalog_errors_prevent_expected_document_publication \
  OccurrenceSchemaV2Test.test_trusted_receipt_errors_prevent_derivation_and_publication \
  OccurrenceSchemaV2Test.test_trusted_loader_errors_prevent_derivation_and_publication \
  OccurrenceSchemaV2Test.test_duplicate_json_receipts_return_structured_errors \
  OccurrenceSchemaV2Test.test_duplicate_json_migration_input_never_publishes \
  OccurrenceSchemaV2Test.test_standalone_occurrence_inventory_precedes_selection

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
```

Results: **5 tests in 84.457 seconds, 11 in 74.501 seconds, 7 in 87.604 seconds, and all 58 migration-ledger tests in 1.433 seconds; all exit 0.** Logs are `prior-blockers.log`, `retained.log`, `json-publication.log`, and `migration.log`. These are 23 distinct focused occurrence methods, not an independent rerun of all 139. No Dune/Lean build, package installation, broad historical guard-removal campaign, or full Make gate ran in this review.

The prior blockers were rechecked in current source and the relevant retained tests. Non-list authority occurrences no longer escape through later checker traversals. Reasons pass through whole-registry shape/identity validation before the reason map, and reason-to-dependency bindings remain. Standalone outcomes validate the occurrence inventory and flat trusted stage IDs before selection. Product-proof references, dependency subjects, language metadata, virtual origins, and classification evidence retain their typed guards and later diagnostics. The compiler-backed constructor/ordinary graph controls, complete namespaced edge pairs and fixed-catalog substitution refusal pass.

The production JSON inventory still routes external receipt, catalog, authority, preflight, ledger and migration reads through the shared decoder. Its duplicate-member hook, non-finite-constant refusal, and finite `parse_float` check reject `NaN`, `Infinity`, `-Infinity`, and exponent overflow before downstream serialization. All ten production serializers use `allow_nan=False`; the remaining direct `json.loads` calls consume immediately produced strict JSON copies. Refusal of direct Python non-finite values by serializers is deliberate; this review does not misclassify their `ValueError` as a raw-input decoder failure. The focused JSON tests recheck malformed reads, finite controls, duplicate members, receipt/publication boundaries and migration input preservation. The prior finite-number report supplies the wider boundary matrix; that entire historical matrix was not independently replayed here.

Live-v2 code retains explicit rejection of the removed alias spellings, canonical registry/argument/product fields, flat stage obligations, exclusive singular/plural selection, and standalone identity checks. The reviewed graph includes ordinary, direct-constructor, declared and qualified edges and all generated outputs. Source/host/proof byte links remain separate from compiler-backed fixture controls. No candidate-selected compiler, source-name acceptance table, or source interpreter was added to production validation. Structural byte/hash/graph closure is not proof of complete source-language semantics. Some direct graph tests pass the same document as expected and actual; their actual CLI routes independently derive the census/catalog. Their direct setup alone does not prove frozen-document comparison.

A general canonical-only/no-coercion acceptance claim cannot be made: finding 3 demonstrates an actual untyped preflight conversion, and findings 1–2 demonstrate filtering or skipping explicitly supplied malformed facts. No new compatibility reader or normalization should be used to resolve them. This review grants no additional compatibility approval to existing explicit legacy readers or the one-shot migration tool.

The [exact-candidate full-gate receipt](../stage0-reconciliation-schema-v2-e69a2e01-full-gate-2026-09-16/GATE-RESULT.md) records:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 make -j1 test-locked-surface-reconciliation-schema
exit 0
58 migration-ledger tests in 0.454 seconds
139 occurrence-schema tests in 895.780 seconds
```

Its SHA-256 is `856e2e536403804845de6e487e6a348703028e5527012cda3680ecf857901a3b`. Every recorded file hash equals both the exact candidate Git blob and the file on disk. AST inventory independently confirms 58 and 139 unique test methods. `make -n test-locked-surface-reconciliation-schema` confirms a 60-second migration bound and the visible `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1800` occurrence bound. The recorded outer command has a 1900-second limit and five-second kill grace. The receipt directory contains `GATE-RESULT.md` only, without a separate raw gate log. This review verifies the receipt's binding and reports its recorded result; it does not claim an independent full-gate run. The new counterexamples prevent package acceptance despite that recorded pass.

Base ancestry, cumulative `git diff --check`, exact head/tree, and clean candidate status pass. The cumulative delta is exactly **six files, 5,642 insertions and 409 deletions**: the established five Python files plus Makefile. Frozen SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
9cf037f1d2f3266b472aa861744c9318ab20d427a152e8c654dd340b04e33ab6  scripts/test/family/locked_surface_occurrence_schema.py
391cb0517074425537bad8d289f632256a71229dde587c640670c3b12c20d950  scripts/test/family/test_locked_surface_occurrence_schema.py
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
```

Both real ledgers retain their initial hashes, byte counts and inodes:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The six candidate files also retain their original bytes and inodes. `initial-integrity.json`, `final-integrity.json`, `gate-verification.json`, and `final-git-checks.json` preserve the comparisons. The controller ledger and an unrelated untracked HTML report were already present as working-tree changes; neither is included in this report commit. An unrelated controller review commit arrived during this review without changing the protected candidate or ledgers.

Review scope is explicit. The complete current production schema, cumulative checker/migrator/Makefile and both test-file changed hunks, removed schema code, and relevant unchanged checker loader/derivation/audit/merge routes were inspected. After the decisive row finding, the controller requested completion of the remaining test and adjacent-boundary inspection; that continuation produced findings 2–3 and the extra subprocess checks. The complete checker file outside those routes was not reread line by line, and arbitrary combinations of malformed nested values were not exhaustively enumerated.

All **56** preserved schema-v2 `REVIEW.md` reports were inventoried and their verdict/finding/required-correction extracts read. `review-inputs.json` records their file hashes and `reports.txt` preserves their full text. Full-text review concentrated on the design/next-tranches documents, the `ef5` and `ed6` cumulative rejections, and the `59fe`, `452`, `225`, and `eccc` correction chain; the other historical corrections were consulted for their relevant findings and limits. A fresh line-by-line reread of every archived report was not completed. This rejection grants no acceptance to that historical remainder and does not imply that every historical mutation or exact-base comparison was rerun.

The [frozen next-tranches report](../stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md) leaves pinned real-source semantics/full source census, full one-shot migration-conflict qualification, and the permanent original-matrix tranche **deferred**. They remain deferred here. Passing conservative migration and input-decoder controls does not accept malformed migration-consumer filtering or every migration conflict. The three current findings instead concern the active ledger structural/publication and preflight boundaries; they have no such deferral. This distinction preserves the existing tranche scope without treating unfinished work as accepted.

Only this report is written and committed in the controller. No candidate edit, real-ledger edit, integration, push, language acceptance, Stage 0 advancement, or whole-package acceptance occurs. Correct the three boundaries with paired controls, obtain fresh bounded review and the controller-scheduled gate, and then repeat cumulative acceptance review of the exact resulting candidate.
