**REJECT — the complete Stage 0 reconciliation schema-v2 candidate is not ready for integration.** Three input-validation boundaries remain incomplete despite the passing official gate: malformed occurrence registries can raise exceptions during later checker traversal; non-finite JSON constants are accepted; and malformed reason registries can receive successful validation and publication results.

Reviewed on 2026-09-16 against exact base `6a7a180681c753c20078cd24215f36893d1d6674`, through exact candidate `ed6c1446854de63cb320d028fa5c68ad66e6da72`, tree `0dc5d2151eadb5447fdeaa3ccc0909a20a46f6dc`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. This is a whole-package rejection, not a rejection limited to the last outcome-status or Makefile correction. No candidate file or real ledger was edited. The controller subsequently directed documentation-only completion from the recorded results; no further product probes ran after that direction.

1. **P2 — later checker traversal does not preserve structured rejection of malformed occurrence registries.**

   `check_locked_surface_migration_ledger.py:981` iterates `authority.get("occurrences", [])` in `_audit_catalog_mappings`. The same assumption appears at line 2028 in `validate_document`. An explicit null, Boolean, or integer is not replaced by the missing-field default. These traversals run after authority validation has already reported that occurrences must be a list.

   Starting from the retained `runtime_authority_fixture`, independently set the enrolled authority's `occurrences` to `null`, `true`, or `1`. Recompute the semantic registry digest, exact authority bytes, and temporary catalog pins. The unchanged control passes all seven public routes. Each malformed case has these results:

   | Route | Result |
   |---|---|
   | `schema.validate_authority`, real catalog loader | Lists of structured errors, including `authority occurrences must be a list` |
   | `schema.audit_document`, Stage 0 and final | Structured errors |
   | `checker.validate_document` | `TypeError` |
   | `checker.audit_document`, Stage 0 and final | `TypeError` |
   | `checker.main`, both audit flags | `TypeError` escapes instead of an ordinary returned status |
   | `checker.expected_document`, `checker.main --write` | Structured refusal; no replacement; bytes and inode preserved |

   Thus five checker/audit paths fail for each of the three malformed cases. Three of those are among the seven named public routes; the two checker audit APIs are additional paths. Empty-object and `[null]` occurrence-registry controls return structured errors without an exception. They do not establish successful authority admission.

   The independent subprocess reproduction confirms six audit tracebacks: three values times two flags. The subprocess exit is 1 because an exception escaped; exit 1 alone is insufficient evidence of a controlled refusal. Each traceback passes through the `ExpectedDocumentError` continuation at line 2196, then `_audit_catalog_mappings` at line 981. The exception interrupts ordinary diagnostic aggregation. All six audit executions preserve their scratch ledger's bytes and inode. The three corresponding write executions return 1 without a traceback and preserve both.

   **Required correction:** validate the occurrence registry before every dependent checker iteration. Retain the original schema diagnostic and continue later independent row/outcome diagnostics where safe. Add paired malformed-registry and valid-list controls for document validation, both checker audit APIs, both CLI flags, and protected writes. Require lists of strings or ordinary integer CLI results, absence of tracebacks, the intended diagnostic, and file preservation. Do not suppress the exception with a broad handler or skip all remaining validation.

2. **P2 — the shared JSON reader accepts non-finite numeric constants.**

   `locked_surface_occurrence_schema.py:142` implements `loads_json` with `json.loads(value, object_pairs_hook=_json_object)`. The object hook rejects repeated members, but the default JSON decoder still admits `NaN`, `Infinity`, and `-Infinity`. The canonical serializer also retains Python's default non-finite-number behavior.

   For each constant, prepend a distinct extra member to the raw bytes of an otherwise valid submitted ledger. Both audit CLI modes return 0 with empty stderr. `--write` also returns 0 and replaces the existing ledger. The fixture collector records a real `os.replace`, changed inode, and changed bytes. The independent subprocess collector confirms all nine command results: three constants times Stage 0 audit, final audit, and write. The unchanged valid JSON control passes both audit modes.

   This is an input-decoding finding. The dictionary API results in `nonfinite-results.json` operate on the unchanged pre-serialization document and do not constitute separate raw-JSON tests. No authority or semantic observation was changed for this reproduction. It establishes that invalid JSON bytes can be accepted at the public ledger boundary; it does not establish a change to an enrolled execution verdict.

   **Required correction:** make the scoped external JSON reader reject these constants with a structured parse diagnostic, and ensure serialization cannot publish them as canonical JSON. Retain duplicate-member rejection. Add finite-number controls and raw-byte non-finite cases at the shared read boundaries, including receipt content, catalog/authority/preflight input, ledger audit/write, and migration input. Check absent and existing outputs, status, bytes, inode, and replacement calls where applicable. The migration input reader calls this same helper, but a separate non-finite migration subprocess was not run in this review.

   The prior `aa325a6f4` review explicitly limited its JSON conclusion to duplicate members and did not establish a complete non-finite-number policy. This finding is a newly verified cumulative acceptance gap, not a claim that the duplicate-member correction failed its stated test.

3. **P2 — the reasons registry is filtered before its shape and identities are validated.**

   `_reason_ids` at schema line 571 and `_records` at line 580 retain only records with suitable string identities. `_validate_dependency_bindings` reads reasons through `_records` at line 701. Unlike the other guarded registries, `validate_authority` does not pass the reasons inventory through `_ids`. Its raw value still participates in the semantic registry digest at line 1752. A coherent hash therefore does not establish that this registry has a valid shape or unique identities.

   Independently replace only `reasons` in the valid runtime authority with each of `null`, `true`, `1`, `{}`, `[null]`, and `[{}]`, refreshing the semantic digest and temporary enrollment pins. **All six malformed values pass all seven public routes**, including final audit, with exactly empty API error lists or status 0 and empty CLI stderr. The additional checker audit APIs and catalog-requirements path also report no errors. `expected_document` succeeds, and each write returns 0 with one real replacement and a changed inode. In this fixture, some writes happen to preserve identical bytes; that does not establish absence of publication.

   A separate actual-subprocess check confirms successful Stage 0 audit, final audit, and write for a null registry, a list containing malformed records, and two reason records with the same `local_id`. The duplicate records refer to distinct existing dependencies, so neither an unknown dependency nor a stale hash explains the result. These cases are structural admission checks on separately enrolled fixture authorities; they do not show that a submitted production ledger can replace the fixed production catalog.

   **Required correction:** validate the entire reason registry's container, records, and unique nonempty string IDs before constructing or consuming its maps. Preserve reason-to-dependency bindings. Add equal and conflicting duplicate-ID cases in both orders, malformed records and containers, valid empty/nonempty inventories, and controls that actually use a reason in an unknown expectation. Require specific structured diagnostics on all seven routes and typed `ExpectedDocumentError`/write refusal with no create or replacement. Filtering malformed entries out of the inventory is insufficient.

The existing evidence is preserved outside both working trees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ed6-cumulative-review-h2rxk9iz
```

`probe.py` contains the fixture collector. `occurrences-results.json`, `nonfinite-results.json`, and `reasons-results.json` retain complete route results, raw authority/catalog/ledger bytes, write calls, and file-preservation results. `cli-probes.py`, `cli.py`, `cli-results.json`, and `cli-probes.log` retain the separate actual-subprocess reproductions, exact argv, elapsed times, stderr, exit codes, and ledger byte/inode comparisons. `fixture-repo/` preserves the small Git census used by that collector. Each collector starts from the retained runtime fixture. Only temporary trust-root paths and hashes are supplied to the real checker; production loaders, validation decisions, and `expected_document` are not replaced. The subprocess collector has 45 command observations, including adjacent ledger-row/write observations that are not a separately qualified acceptance claim here. Its exit 0 means collection completed, not that all recorded behavior passed.

The commands were run from the candidate worktree with the following bounds:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B <evidence>/probe.py occurrences
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B <evidence>/probe.py nonfinite
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B <evidence>/probe.py reasons
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B <evidence>/cli-probes.py
```

All four collectors completed with exit 0. Each actual checker subprocess in the final collector has an individual 15-second timeout. Fixture Git operations retain 30-second bounds. No package installation, Dune build, Lean job, full occurrence suite, or official Make gate was run by this reviewer.

Retained verification passes. The complete migration-ledger suite ran with:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
```

Result: **exit 0, 58 tests in 1.115 seconds**. The following focused occurrence-schema command also exits 0: **11 tests in 37.708 seconds**, saved in `focused.log`.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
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

These checks retain standalone occurrence/stage identity refusal, canonical consumer rules, malformed dependent-subject and proof-reference diagnostics, the latest checker status/hash/disposition corrections, compiler-backed graph-source controls, public graph pairs, fixed-catalog refusal, and conservative deterministic migration. They do not include the newly reported reason-registry and non-finite JSON cases. No new guard-removal sensitivity experiment was run.

The [official ed6 full-gate receipt](../stage0-reconciliation-schema-v2-ed6c14468-full-gate-2026-09-16/GATE-RESULT.md), committed in controller commit `2c803c244a9e2ac4358fcbf6c2849129d1859098`, records:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1600 make -j1 test-locked-surface-reconciliation-schema
exit 0
58 migration-ledger tests in 1.767 seconds
136 occurrence-schema tests in 713.888 seconds
```

Independent verification confirms that every frozen file hash in that receipt equals both the exact candidate Git blob and the file on disk. The candidate commit/tree agree, and AST inventory independently confirms 58 and 136 unique test methods. The Makefile uses `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500` directly in its bounded occurrence-suite recipe; the migration suite remains bounded by 60 seconds. The outer recorded command is bounded by 1600 seconds with a five-second kill grace. `gate-verification.json` retains the exact comparisons. The receipt directory contains the result document, not a separate raw full-gate log; this review verifies its binding and reports its recorded result without claiming an independent rerun. The passing gate does not cover the new counterexamples.

Base ancestry, cumulative `git diff --check`, and clean candidate status pass. The cumulative change is exactly **six files, 5,340 insertions and 387 deletions**: the established five schema files plus Makefile. Exact candidate SHA-256 values are:

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
47427fc24ffb6420e3f66506956df2bccb77e28d922b35f56ec0b036e8100c96  scripts/test/family/locked_surface_occurrence_schema.py
49b79f3f665d8756bd6f919fae51e424cfd545a199ec85e332bcbd46f2f826b8  scripts/test/family/test_locked_surface_occurrence_schema.py
fcd8c8cd09fcbe767c3ead33fe81812060983049b5fed74f0393877c4e869924  scripts/test/family/check_locked_surface_migration_ledger.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277  scripts/test/family/migrate_locked_surface_reconciliation.py
```

Both real ledger hashes and inodes remain unchanged from the initial snapshot:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The controller ledger was already modified before this review. `initial-integrity.json`, `final-integrity.json`, and `git-checks.json` preserve the exact state and verification commands. The six candidate files also retain their original bytes and inodes.

Review scope and limits are explicit. The complete 2,196-line schema implementation, complete cumulative checker/migrator/Makefile and migration-test diffs, relevant unchanged checker routes, and the changed public enrollment/graph/stage/JSON/publication fixtures were inspected. The preserved schema-v2 finding history and governing clean-break direction were consulted; `review-inputs.json` inventories all 51 preserved schema-v2 review reports, and `reports.txt` preserves their text. After the decisive results, the controller directed documentation-only completion. A fresh line-by-line reading of every historical report and every remaining changed occurrence-test line was **not completed**. This rejection grants no acceptance to that unreviewed remainder and does not claim every historical finding was independently rerun.

The reviewed live-v2 consumers use canonical record fields and explicit presence refusal for removed spellings, including `consumer_reconciliation`, `argument_roles`, `typed_products`, registry aliases, and the former alternate obligation layout. Singular/plural selection is exclusive, and standalone outcomes validate occurrence identities before selection. Ordinary, constructor, declared and qualified graph edges remain represented, with retained source-changing DAG and multiple-output checks. The shared validator does not execute a candidate-selected compiler or consult a source-name/expected-result table. Its byte/hash and graph checks remain structural evidence, not proof of language semantics. Several graph test helpers pass the same document as both arguments to direct `validate_document`; their CLI routes still derive from the actual census/catalog. This review does not elevate that direct test setup into independent frozen-document verification.

The [frozen next-tranches work order](../stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md) separately defers pinned real-source semantics, full one-shot migration-conflict qualification, and the permanent original-matrix tranche. Those are not silently accepted or converted into newly discovered regressions here. The three findings above concern the current structural input/publication boundary and have no such waiver. The unreleased clean-break direction remains in force: corrections must reject malformed or competing live facts, without new compatibility aliases, fallback readers, coercion, or adapters. Existing historical readers and conservative migration receive no new compatibility approval from this report.

Only this report is written and committed in the controller. No candidate edit, ledger edit, integration, push, deployment, language acceptance, Stage 0 advancement, or whole-package acceptance occurs. Correct the three validation boundaries with paired controls, obtain fresh bounded review and the controller-scheduled gate, then resume cumulative acceptance review of the exact resulting candidate.
