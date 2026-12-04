**ACCEPT the bounded duplicate-stage/checker canonicalization package `5c8879b3b147e7b3f1f7e0af93e0d196c27df756`. The cumulative schema-v2 tranche remains unapproved.** The two corrections required by the [85bb83da2 review](../stage0-reconciliation-schema-v2-85bb83da2-canonical-astra-2026-09-16/REVIEW.md) are implemented. Independent adjacent probes identify pre-existing input ambiguities that still need cumulative follow-up. One owner's mutation count includes a setup failure; the corrected independent count is recorded below.

Reviewed immutable worktree `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, bounded by `85bb83da2c41755b664d06735c3826992070782b`, with test-only red commit `6d7c70fa6c0d2c63b9b77c04652dbcf1dccd5419`. The exact ACL is the schema, schema tests, checker, and checker tests under `scripts/test/family/`. The diff contains 261 insertions and 76 deletions across those four files. No compatibility exception is granted.

The bounded implementation is accepted for these reasons:

1. **Trusted stage IDs are checked before stage-map construction.** `_trusted_stage_map` at schema lines 208–228 checks the complete occurrence-local list before constructing its dictionary. Each ID must be a nonempty string. Equal and conflicting duplicates are rejected regardless of order. An invalid inventory produces an empty map, not a first-wins or last-wins selection. `_obligation_map`, `_validate_dependency_bindings`, and the authority stage loop use this helper. The obligation subject filter runs after the inventory check, so a duplicate with a foreign subject cannot evade it.

   Canonical stages, two distinct local stages, and reuse of a stage ID in different occurrences pass all seven public routes. Equal, earlier-conflicting, later-conflicting, empty, null, boolean, integer, float, list, object, missing-ID, and null-record cases receive the required diagnostic. Standalone `validate_outcomes` retains the later invalid-phase diagnostic; enrolled continuation retains the malformed dependency-binding diagnostic on every route. Additional independent probes reject foreign-subject duplicates in both orders and non-list stage containers. The unchanged nullary-constructor code has a linear stage lookup, not a stage-map construction; it remains an open path, and authority validation still checks the occurrence's stage inventory.

2. **Checker row alias reads are removed.** The only remaining `consumer_reconciliation` occurrences in the complete checker source are the presence check and its diagnostic at lines 397–398. This includes removal from the live v2 selector, shared occurrence mapping, manifest handling, ordinary document audit, catalog mapping, and the legacy-authority block's typed-product and assembly selection. The latter removals do not leave a historical row-alias exception.

   Presence is rejected even for equal, null, list, or empty-object values. The checker does not inspect or compare the alternate value. Original row fields are preserved when forwarding to schema audit, including through the plural multi-authority path. Catalog obligations remain derived from trusted authority occurrences. Neither a missing canonical field nor an alias-only row satisfies them. `reconciliations` remains a separate plural container; the pre-existing ambiguity when both singular and plural containers are supplied is described below.

3. **The test migrations preserve their original checks.** Independent AST comparison finds no changed or removed existing schema test method: 112 become 117. Checker methods increase from 48 to 51, without duplicate names. The old alias-admission method becomes a presence-rejection matrix as required by the no-compatibility direction. The unowned-row negative changes only its two outer row field names to canonical `reconciliation`; its authority/link assertions remain. The mapping test retains the inner `occurrence_ids`/`sink_occurrences` disagreement and malformed-list checks. Those inner fields and their record contents have not been globally renamed or conflated with the removed outer alias.

   The four principal fixture-building functions (`authority`, `runtime_authority_fixture`, `virtual_sidecar_authority_fixture`, and `faithful_constructor_sidecar_fixture`) are unchanged. `migrate_v1_record` and the historical authority-specific readers outside this correction are unchanged. This review does not confer new compatibility approval on those historical functions.

Independent verification used only focused, bounded subprocesses. The complete Makefile gate was deliberately not run.

| Check | Independent outcome |
|---|---|
| `python3 -B <review-evidence>/probe.py baseline stages`, timeout 90 seconds | Exit 0; 112 public results, 16 unchanged ledgers, 48 fresh expected documents |
| `python3 -B <review-evidence>/probe.py baseline rows`, timeout 90 seconds | Exit 0; 224 public results, 32 unchanged ledgers, 96 fresh expected documents |
| `python3 -B <review-evidence>/consumer-sensitivity.py`, timeout 30 seconds | Exit 0; all 12 restorations produce their intended single failure, zero errors |
| `python3 -B <review-evidence>/probe.py duplicate`, timeout 65 seconds | Exit 0; 31 intended failures, zero errors; four failures on each CLI |
| `python3 -B <review-evidence>/probe.py stage-id`, timeout 65 seconds | Exit 0; 68 failures, four deliberately induced errors; nine failures on each CLI |
| `python3 -B <review-evidence>/probe.py stage-map`, timeout 65 seconds | Exit 0; eight failures, four deliberately induced errors |
| `python3 -B <review-evidence>/probe.py checker-guard`, timeout 65 seconds | Wrapper exits 1 because its asserted count is wrong: 13 intended failures observed, zero errors, canonical control passes |
| Owner's 20-method retained selection, including the new no-map guard, two commands below, timeout 65 seconds each | Both exit 0; 10 schema tests and 10 checker tests pass |
| Six focused checker methods, exact argv in `checker-units-green-command.json`, timeout 65 seconds | Exit 0; six tests pass |
| `python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_trusted_stage_consumers_do_not_restore_last_wins_maps`, timeout 30 seconds | Exit 0; current source invariant passes |
| `python3 -B <review-evidence>/adjacent.py`, timeout 90 seconds | Final run exits 0; 14 probes, 98 public results, 14 unchanged ledgers |
| `python3 -B <review-evidence>/adjacent-base.py`, timeout 65 seconds | Exit 0; eight exact-base probes, 56 public results, eight unchanged ledgers |

The two baseline collectors produce **336 public results, 48 unchanged scratch ledgers, and 144 fresh `checker.expected_document(repo)` derivations**. I read the collector before running it. Its wrapper independently derives the expected document, verifies equality with the supplied expected argument, and passes the fresh value to production validation. Only normal fixture catalog enrollment pins are substituted. Authority validation, catalog loading, document validation, schema Stage 0/final audit, and `checker.main` with `--stage0-audit`/`--audit` remain active. Canonical controls require exactly empty error lists or exit 0 with empty stderr. Negative assertions require their intended diagnostics and ordinary CLI statuses, not arbitrary failure or exceptions.

The 12 restoration mutants cover the old dual row selector, alternate-value comparison, three nested fallbacks, three conditional fallbacks, alias satisfaction of the required manifest field, discarded original row context, and both old stage-map functions. All independently generated mutant files, plus the four guard mutants, match the owner's emitted files byte for byte. The restored-consumer checks are source invariants, except for the narrowly mocked row-forwarding check. They are not twelve independent successful admission exploits, and they do not prove sensitivity to every possible future reader implementation.

**Mutation evidence correction:** the owner's `checker-guard-sensitivity.json` counts a canonical positive failure with `missing trusted occurrence authority catalog: .../occurrence-authorities.json` as its fourteenth failure. That is a setup failure, not sensitivity to alias rejection. In the candidate cwd, the identical mutant yields **13 intended missing-presence-diagnostic failures, zero errors, and no canonical-control failure**. The copied collector's count assertion therefore exits 1. Its raw failure receipt is preserved; `checker-guard-independent-interpretation.json` records the correct interpretation. No candidate test was changed to obtain that result. The independently run unmodified six-method checker command passes.

The malformed-ID and invalid-inventory-stop mutants intentionally expose four standalone exceptions each: unhashable list/dict IDs, missing `id`, and a null record. Those exceptions originate in the deliberately unguarded production map construction. They are preserved as errors, not relabelled as ordinary diagnostic failures. The unchanged candidate has no such errors in the focused public or standalone checks. The owner's frozen red receipts have no setup-catalog error; the historical red checkout was read but not rerun.

Exact retained commands, run from the candidate worktree:

```sh
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_invalid_trusted_stage_inventories_produce_no_map \
  OccurrenceSchemaV2Test.test_required_stages_and_subjects_are_authority_bound \
  OccurrenceSchemaV2Test.test_outcomes_reject_ignored_extra_and_conflicting_keyed_facts \
  OccurrenceSchemaV2Test.test_multirow_closures_are_row_local \
  OccurrenceSchemaV2Test.test_two_occurrences_use_distinct_outcome_records_and_empty_inputs \
  OccurrenceSchemaV2Test.test_namespaced_graph_includes_declared_and_inferred_edges \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks \
  OccurrenceSchemaV2Test.test_migration_is_deterministic_and_preserves_legacy_record

python3 -B scripts/test/family/test_locked_surface_migration_ledger.py \
  LockedSurfaceMigrationLedgerTest.test_authority_loader_uses_repo_and_checks_canonical_registry \
  LockedSurfaceMigrationLedgerTest.test_reconciliation_accepts_literal_concat_replace_and_closed_assembly \
  LockedSurfaceMigrationLedgerTest.test_reconciliation_accepts_closed_program_consumer_link \
  LockedSurfaceMigrationLedgerTest.test_reconciliation_rejects_dropped_template_invocation \
  LockedSurfaceMigrationLedgerTest.test_manifest_open_consumer_is_rejected_at_final_closure \
  LockedSurfaceMigrationLedgerTest.test_authority_open_mapping_is_rejected_at_final_closure \
  LockedSurfaceMigrationLedgerTest.test_null_reconciliation_manifest_never_crashes \
  LockedSurfaceMigrationLedgerTest.test_row_typed_product_must_equal_authority_product \
  LockedSurfaceMigrationLedgerTest.test_source_manifest_does_not_validate_authority_producer_ids \
  LockedSurfaceMigrationLedgerTest.test_final_audit_rejects_unused_open_dependency
```

The schema command passes 10 tests in 2.615 seconds; the checker command passes 10 in 0.018 seconds. Each command ran through the saved `run.py` subprocess wrapper, which records its exact argv, cwd, timeout, exit, and elapsed time.

Adjacent findings do not regress this bounded package, but limit cumulative acceptance:

1. **Competing singular and plural reconciliation containers can hide a submitted record.** Starting from the exact successful runtime fixture, put its valid reconciliation in `reconciliations: [valid]` and also submit singular `reconciliation: {}` or `reconciliation: {schema: "cabol.family.reconciliation/v2", authority_id: "absent"}`. All five dictionary-based public routes return `[]`, and both CLIs exit 0 with empty stderr. The plural selector takes precedence and the conflicting singular record is ignored. A singular null is rejected by both CLIs through the generic object check, while the five dictionary routes still return `[]`.

   The exact base and candidate give identical results. This is separate from `consumer_reconciliation` removal. A subsequent bounded correction should reject simultaneous singular/plural containers by presence, or enforce another explicitly approved unambiguous representation. Keep valid singular and valid multi-authority plural controls. Do not silently pick a winner.

2. **Duplicate JSON object keys disappear before validation.** The actual scratch ledger can contain an earlier invalid `reconciliation` key followed by the canonical valid one. It can also contain an earlier `rows` key holding a malformed row with `consumer_reconciliation: null`, followed by the valid `rows`. Both audit CLIs accept these exact bytes. The Python JSON reader keeps the final key before schema or checker validation sees the document. The probes preserve the raw duplicate-key ledger files and check that parsing them yields the same canonical dictionary; no authority, digest, receipt, or admission decision is mocked for this test.

   Both cases reproduce on the exact base. This finding is at the JSON ingestion boundary; dictionary APIs cannot observe object members already discarded by parsing. Plan strict duplicate-member rejection at relevant JSON load boundaries before cumulative canonical-input acceptance. The independently executed cases cover ledger loading; they do not claim executed authority/catalog duplicate-member coverage.

3. **Standalone outcome validation still assumes occurrence identity uniqueness.** Insert an earlier occurrence record with the same `local_id` and a conflicting compile-stage domain. `validate_outcomes` selects the later occurrence through `_records` and returns `[]`; inserting the conflict last produces the trusted-domain diagnostic. All seven enrolled public routes reject either duplicate through `authority occurrences contains a duplicate or missing local_id`. Base and candidate results are identical. This is not a successful enrolled checker bypass. A future API correction should either validate the occurrence inventory in standalone validation or make the already-validated-authority requirement explicit and enforce it at public entry points.

The final adjacent collector and its exact-base counterpart record all eight overlapping cases with identical complete results, including the negative null control. The first exploratory run incorrectly expected that null control to pass; its source and failed log remain as `initial-adjacent*`. The corrected collector observes that case's actual structured rejection and retains it. Candidate code and tests were never edited.

Evidence and integrity:

```text
Owner evidence, read without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-stage-ids-checker-canonical-gkbxjc6e

Independent collectors, raw results, exact commands/logs, mutants,
adjacent probes, exact-base comparisons, and integrity receipts:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-5c8-review-31tvkhpq

Candidate tree:
3897ae2d4c4bef301ee16f1f68615033f512d2d3
Checker SHA-256:
a42feb247476eea271c0eaae6486d3668c44b31ab1a1ea36c669775c6392ae4d
Schema SHA-256:
a70028a84dea97654eda0a58cd0b5690a6f376fb9ce443d6bad73e35cc6490c8
Checker tests SHA-256:
3d88b9bef4c0c8d11120002ab4b7f378b1e3e03dfff2ad0cdf4c5e00c2f86a45
Schema tests SHA-256:
445389f016d4416102d924d756600f6931adba795dc39978ac80ae33612799f9
Candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Protected controller ledger SHA-256:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Independent hashes match the owner's frozen receipt. Both ancestry checks, exact four-file ACL, test-only red scope, bounded `git diff --check`, unchanged candidate HEAD/tree, and clean candidate status pass. The protected controller ledger was already modified and remains byte-identical. Only this report is written and committed in the controller. No full gate, candidate edit, integration, push, deployment, language acceptance, Stage 0 advancement, or cumulative approval occurred. After the separate ambiguity corrections, the next broader check remains the controller-scheduled official gate followed by fresh cumulative review.
