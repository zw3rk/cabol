**ACCEPT the bounded canonical-field/layout package `85bb83da2c41755b664d06735c3826992070782b`. The cumulative schema-v2 tranche remains unapproved. Duplicate trusted stage IDs and live checker fallback readers require separate corrections before cumulative acceptance.**

Reviewed immutable candidate `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, bounded by `17dd3bf6413a8a84aab35d9c6137ecd6e2087253`; test-only red commit `5f21dbc42c4af03b5636f44b2ff3fdf3a7d22d1a`. Authority is the preserved [17dd3bf64 correction review](../stage0-reconciliation-schema-v2-17dd3bf64-correction-astra-2026-09-16/REVIEW.md) and the user's direction that nothing has been released and compatibility must not be retained. This acceptance covers the changes in the exact two-file ACL, not the complete 65-commit tranche or unchanged checker compatibility code.

The package changes only `scripts/test/family/locked_surface_occurrence_schema.py` and `scripts/test/family/test_locked_surface_occurrence_schema.py`: 482 insertions and 249 deletions. The red commit changes tests only. The green commit changes production plus final invariant and fixture adjustments. The distinct test-method count increases from 104 to 112, without duplicate method names. One existing dependency-alias method is renamed from `normalized` to `rejected`, as required by the no-compatibility direction; no other existing method is removed or renamed.

The bounded implementation is accepted for these reasons:

1. **Record-specific canonical fields.** `_validate_canonical_authority` at schema lines 154–199 rejects alternate fields by presence. It does not compare, coerce, normalize, or read their values. `_ids`, `_records`, registry readers, type and producer checks, runtime receipt checks, ordinary and constructor graph traversals, and qualified selectors consume canonical fields only. I audited the old nested fallback sites, indirect registry selectors, and the complete changed production code. No live alternate-field consumer remains in this schema module for the enumerated pairs/layouts.

   All fourteen required pairs are covered: `local_id/id`, `sinks/sink_registry`, `evidence/evidence_registry`, `reasons/reason_registry`, `semantic_registry_sha256/registry_sha256`, `reconciliation/consumer_reconciliation`, sink `resolved/resolved_callee`, virtual-host `origin/origin_host`, product `type/result_type`, product `producer/producer_occurrence_id`, and the four `host_ref/host_id`, `sink_ref/sink_id`, `product_ref/product_id`, `source_ref/source_id` pairs. The previously indirect `dependencies/obligations` alias is also rejected and removed from consumption.

   Independently compared the saved path inventory with the permanent `LIVE_V2_ALIAS_CASES`: exactly 52 paths. They include eighteen registry `local_id` boundaries, six receipt identity `local_id` boundaries, five authority-level aliases, nine source-reference paths, five host-reference paths, four product-reference paths, the occurrence sink reference, and the four sink/origin/product field paths. The qualified-host selector and row reconciliation receive separate matrices. Every applicable path has alternate-only, equal duplicate, conflicting duplicate, null, list, and object cases, with exact canonical controls.

2. **One authority-obligation layout.** `_obligation_map` at lines 207–215 reads only the selected occurrence's `stages`. Trusted `predicate_ref` and `guard_ref` are flat fields. Authority-wide `outcome_obligations` and any authority-stage `expectation` field are explicitly rejected, including equal/conflicting duplicates and malformed values. The semantic registry digest drops the unsupported authority-wide list. Neither layout is retained as a fallback.

   This does not delete semantically distinct fields: row and stage `id`, submitted outcome `expectation.predicate_ref` and `expectation.guard_ref`, sink `result_type`, derivation-proof `origin_host`, and evidence references for different input kinds remain. Explicit occurrence coverage and keyed submitted outcomes also remain. The unchanged `migrate_v1_record` is a historical conversion function, not a newly introduced live-v2 admission adapter; this review grants no additional historical compatibility exception.

3. **Diagnostics and continued validation.** Row aliases are rejected in both schema document and row validation. The former early return for conflicting reconciliation aliases is gone. The permanent continuation cases require the later runtime-result-identity diagnostic after row, registry, product-type, and occurrence-host alias diagnostics. API results must be lists of strings. CLI results must have ordinary integer statuses, expected stderr, and no captured exception. Exact successful controls prevent unrelated digest, receipt, or fixture setup failures from satisfying negative assertions.

4. **Fixture and semantic preservation.** Independently loaded the immutable base test definitions and compared `authority`, `runtime_authority_fixture`, and `virtual_sidecar_authority_fixture` with the candidate. They are exactly equal after removing only authority-wide `outcome_obligations` and recalculating the canonical digest. Extracting the old constructor test's fixture-building statements gives exactly the new `faithful_constructor_sidecar_fixture` after the same migration. Thirteen enrolled host/source records retain their exact data, lengths, and hashes.

   The Karda hidden-symbol negative now keeps the sole trusted host-language obligation fixed and changes only the submitted domain. It requires the exact trusted-domain diagnostic. The old negative had changed the occurrence-local domain while relying on the separate authority-wide obligation to retain the original domain; removing that layout requires this fixture adjustment. Source/compiler/host distinctions are not globally renamed. The constructor's enrolled-module compilation and type-substitution negatives remain active. The dependency-alias test now rejects unsupported `obligations` explicitly, while a separate canonical dependency control still requires the unresolved `unused-analysis` error.

Independent verification:

- Copied and read the owner's collector, then independently ran `python3 -B <evidence>/probe.py baseline <group>` sequentially for `registries`, `references`, `constructor`, `materialized`, `host`, `layouts`, and `rows`, each under `subprocess.run(..., timeout=90)`. All seven commands exited 0. These runs produced **2,471 public-route results, 353 unchanged scratch ledgers, and 1,059 fresh `checker.expected_document(repo)` derivations**. The collector replaces the expected argument to document validation with the freshly derived document; fixture catalog pins are the only enrollment substitutions. Production admission and audit decisions remain active.
- All seven public routes were exercised: `schema.validate_authority`, `checker._load_catalog_authority`, `checker.validate_document`, schema Stage 0 and final `audit_document`, and `checker.main` with `--stage0-audit` and `--audit`. The qualified-host positive is honestly unobserved: Stage 0 succeeds exactly, and final routes require the unobserved diagnostic. Other canonical controls succeed exactly through all seven routes. Row-only aliases leave authority and loader validation exactly successful, as they should.
- Independently reran **all 56 scratch presence-guard mutants**, each with a 30- or 35-second subprocess timeout. All mutant source files match the owner's emitted mutants byte for byte and change only the intended `_reject_fields` condition. The 52 path mutants, qualified-host mutant, and authority-wide-layout mutant each produce 42 intended assertion failures; the nested-expectation mutant produces 84; the row mutant produces 35. Total: **2,387 intended failures, 343 failures on each CLI, zero unittest harness errors**. The failures are missing required alias diagnostics or zero CLI statuses for negative cases. Canonical controls remain successful. This is diagnostic/removal sensitivity; it does not claim that every mutant's alternate-only form otherwise becomes admissible.
- Independently regenerated and tested **all 73 restored-consumer mutants** using `python3 -B <evidence>/consumer-sensitivity.py` with a 30-second timeout: exit 0, 73 intended AST-invariant failures, zero errors. All 73 generated source files match the owner's files byte for byte. Coverage includes 68 old nested reads, the indirect reason-registry argument, qualified reference selector, and whole `_items`, `_dependency_registry`, and `_obligation_map` restorations. The unchanged candidate passes the invariant. This is a regression guard for these concrete readers, not a proof against every possible future coding pattern.
- Ran the following retained methods in one argument vector under a 65-second subprocess timeout: **exit 0; 9 tests passed in 17.426 seconds**. The compiler calls inside these tests also have their own timeouts.

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks
  OccurrenceSchemaV2Test.test_dependency_aliases_are_rejected_without_losing_open_obligations
  OccurrenceSchemaV2Test.test_karda_hidden_symbol_refusal_is_host_language_and_source_bound
  OccurrenceSchemaV2Test.test_karda_split_success_compile_refusal_are_source_bound_unobserved
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product
  OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct
  OccurrenceSchemaV2Test.test_authority_backed_non_invocation_is_a_real_positive
```

The saved command JSON contains the exact argv. I read the owner's red receipts and preserved intermediate failures; I did not rerun the historical red checkout. In particular, the owner's fourteen-method fixture run had one Karda-domain failure before the final fixture correction. The subsequent focused owner receipt and this review's retained run verify that correction. The complete Makefile gate was not run, as instructed.

**Required cumulative follow-up 1: reject duplicate trusted stage IDs before map construction.** This is a verified pre-existing defect, not a regression introduced by this package. It remains relevant because occurrence-local `stages` are now the sole trusted obligation representation. The authority stage loop at lines 1662–1670 does not check uniqueness; `_obligation_map` and the dependency stage map at lines 574–577 silently retain the last same-ID entry.

Starting from the exact canonical fixture, insert a copy of the first compile stage before that stage. For a conflicting case, set the inserted copy's `domain` to `host-language`, leaving the original source-language stage and submitted outcomes unchanged. Refresh only the authority digest and normal fixture enrollment. The earlier conflicting trusted obligation disappears from the maps. An independent public probe, using fresh expected documents, gives:

| Submitted authority stages | Authority, loader, document API, schema Stage 0/final | Stage 0 CLI | Final CLI |
|---|---|---:|---:|
| Original canonical control | All exactly `[]` | 0 | 0 |
| Equal duplicate stage ID | All exactly `[]` | 0 | 0 |
| Conflicting duplicate placed first | All exactly `[]` | 0 | 0 |
| Same conflicting duplicate placed last | Structured errors, including trusted-domain mismatch | 1 | 1 |

All four scratch ledgers remain unchanged; twelve fresh expected-document derivations were made. Separate exact-base probes, with its own authority-wide layout and digest restored, also accept equal and earlier-conflicting local duplicates in authority and final row validation. This classification is based on execution, not an assumption about age.

The next schema package must reject repeated nonempty stage IDs within each occurrence, including equal and conflicting records in either order, before any trusted stage can be discarded. Keep valid distinct stages and the reuse of stage IDs in different occurrences valid. Add paired public-route tests, standalone outcome coverage, malformed-ID diagnostics, continuation checks, and sensitivity to restoring last-wins admission. Do not repair this by choosing first-wins or normalizing duplicates.

**Required cumulative follow-up 2: remove the remaining live checker row alias readers.** The schema module's no-fallback invariant is correctly scoped to that module. The unchanged checker still has a live v2 reader at `check_locked_surface_migration_ledger.py:893`: `_v2_reconciliations` selects `consumer_reconciliation` when `reconciliation` is absent. Both catalog mapping audit and document validation call it. An independent direct selector probe returns the submitted v2 reconciliation from an alias-only row. Shared extraction at lines 422, 824, 1770 and 2120 also retains row fallback code reachable in the checker flow. The legacy authority-specific readers listed in the owner's residual inventory are a separate historical scope, not evidence that every listed occurrence is live v2.

The exercised enrolled public routes still reject those row aliases through schema presence guards; no successful public row-alias bypass was found. Nevertheless, retaining a live alternate consumer conflicts with the user's canonical-only direction. A separate checker-and-tests work order must remove those consumers and preserve the original row through validation so field-presence diagnostics cannot be erased by reconstruction. Keep exact canonical controls, alternate-only/equal/conflicting/null/malformed cases, catalog coverage, and later diagnostics. The current two-file ACL does not include that checker file; bounded schema acceptance does not waive this remaining work.

Evidence and integrity:

```text
Owner evidence, read without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-live-v2-canonical-fix-mc_qti3o

Independent collectors, exact commands/logs, 56 guard mutants,
73 restored consumers, fresh public results, base comparisons,
duplicate-stage probes and integrity receipts:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-85b-review-4zo_s279

Candidate tree:
f7c44331c746d1095334cce9676a270ac455f62a
Schema SHA-256:
c6684ecf9e1cdb4bf1ea0c962c1edd0c67a7c7a6974780f3f9125e681a62dfd8
Tests SHA-256:
ec2cc57c71866466b19c45a7177daa8c95063c69d36d74461b162af03b393934
Checker SHA-256:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
Candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Protected controller ledger SHA-256:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Independently recomputed hashes match the owner's frozen receipt. Base ancestry, exact ACL, bounded `git diff --check`, unchanged candidate HEAD/tree and clean candidate status pass. The protected controller ledger was already modified before review and remains byte-identical. Only this report is written and committed in the controller. No candidate edit, full gate, integration, push, deployment, language acceptance, Stage 0 advancement, or cumulative approval occurred. After the two required follow-ups, obtain fresh independent review, the controller-scheduled official full gate, and final cumulative review.
