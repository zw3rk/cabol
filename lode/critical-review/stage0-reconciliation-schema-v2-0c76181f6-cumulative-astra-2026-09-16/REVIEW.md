**ACCEPT for controlled integration of the frozen six-file correction package at `0c76181f6292168ea5e0f703e3956a36cdf1350e`.** No active correctness finding remains in this cumulative review. This accepts the correction range from `6a7a180681c753c20078cd24215f36893d1d6674`; it does not discharge the separately deferred original-package acceptance tranche A, accept a language census, authorize publication of the working migration ledger, close Stage 0, or authorize Stage 1.

Reviewed immutable candidate `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915` on 2026-09-16. The cumulative diff contains exactly Makefile and the five Python files listed below: 7,847 insertions and 566 deletions. The final correction from `c272fc6905aaff309eb4fb32d9a8dee96f49e217` changes three of those files, with 120 insertions: one production guard, 39 migration-test lines and 80 occurrence-test lines. No candidate implementation or test file was edited during this review.

The review authority is the current five-language locked-surface migration goal, the original schema-v2 design, the frozen next-tranches work order, the later nullary-construction decision, all preserved schema-v2 findings and correction reports, the c272 cumulative rejection, and the exact-tip gate receipt committed by controller `cc19232e66701c93094c09141aadc6eee7d3b0e7`. The review inventory contains 80 `REVIEW.md` documents, including the work-order and nullary-design reports, with their paths and SHA-256 values. Their recorded defects, required corrections and scope decisions were reassessed against the retained implementation and tests. Historical scratch mutation campaigns were not all rerun. No applicable `CONTEXT.md` was found along the reviewed paths; controller and candidate `CLAUDE.md` hashes agree.

**The c272 P2 publication finding is closed.** `check_locked_surface_migration_ledger.py:2251` now calls `_reject_reconciliation_alias` for each validated submitted row before evidence merge, encoding, temporary-file creation or replacement. Rejection depends on field presence, so equal, null, list, empty-object and conflicting-object values all refuse. The change does not require final outcome closure for a legitimate Stage 0 refresh.

The retained migration regression exercises actual audit and write subprocesses for all five alias shapes and checks the diagnostic and per-command byte/hash/inode/mtime preservation. The new occurrence regression uses a coherently enrolled v2 authority and real Git census. It requires exact write status 1, exact unsupported-field stderr, empty stdout, no traceback, zero in-process `os.replace` calls and unchanged bytes/hash/inode/mtime/existence. Its actual subprocess write has the same refusal and preservation assertions. Its canonical control validates successfully and performs a real replacement. The observer wraps and forwards the real replacement operation; it does not replace admission or publication with a stub.

The independent bounded correction probe against this same immutable tip also removed only the new write guard in scratch. The canonical control remained successful. Each of the five aliases then republished through both in-process and actual subprocess writes. The permanent regression produced exactly five intended `0 != 1` assertion failures and zero errors. The unmodified test passed. This establishes sensitivity to the publication guard itself rather than an unrelated catalog, hash or fixture failure. The scratch sources, complete observations and logs remain in `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-alias-correction-supervisor-abirf66y/`.

The remaining historical blocker families retain their corrections:

| Boundary | Cumulative assessment |
|---|---|
| Trusted enrollment and canonical fields | Catalog pins, authority hashes, census ownership, language membership and row coverage remain enforced. Removed live-v2 aliases cannot select alternate registries or arguments. Stage and occurrence inventories reject duplicate or malformed identities before map construction, including standalone outcome validation. Singular/plural reconciliation selection remains exclusive. |
| Source, host and constructor provenance | Source-content errors remain visible. Virtual origins retain exact content, finite provenance and owning physical-row checks. Direct construction remains exclusive with ordinary production and requires typed proof, producer, source, host, span, input and output bindings. Nullary construction remains open under the later explicit design decision; labels and empty inventories cannot establish admission. |
| Outcomes and dependency closure | Expectations remain distinct from observations. Source/host/artifact domains, guards, predicates and exact occurrence inputs remain bound. Runtime artifact, product, producer, result and ordered input identities remain checked. Classification, analysis and provenance closure require their own matching evidence; row-local closure mappings do not erase unrelated or unused open obligations. |
| JSON identity and graph traversal | `_typed_equal` preserves exact JSON scalar types and uses an explicit work stack. Receipt payloads, materialized identities, runtime vectors and conflicting enrolled roots retain the correction. Graph traversal remains iterative. Qualified nodes remain `(authority, kind, local_id)` tuples; ordinary, direct-constructor and declared edges preserve every producer output. Omitted/null/local qualifiers retain their defined local meaning, with malformed references rejected before lookup. |
| Permanent graph and source controls | Long product and descendant-first host DAGs, unknown tails, delimiter collision/distinct/cycle controls, constructor/declared-edge matrices and output snapshots remain retained. Compiler checks bind enrolled source, exact applications, arguments, types and outputs. DAG controls change source as well as metadata. The structural-identity sensitivity test mutates the production graph builder, and declared-edge assertions inspect actual `products[].dependencies` endpoints. |
| Structured input and publication failures | Duplicate JSON members, non-finite constants and exponent overflow, oversized integers, decoder nesting, encoder recursion, malformed registry/metadata fields, runtime proof references, row inventories, plural records and embedded-inventory status retain structured refusal. Trusted-loader and receipt errors block derivation/publication. Later independent audit diagnostics remain visible. The new alias guard closes the remaining demonstrated publication omission. |
| Test helpers and gate driver | Enrollment settings remain active for metadata checks; candidate hashes and expected-document metadata agree. Negative tests reject exception markers and require their intended diagnostics. Command snapshots compare inode/mtime within each command, while repeated independent fixtures compare stable semantic fields. Fixed fixture Git dates and disabled commit signing preserve deterministic identities. The pure Make target remains bounded and does not regenerate the working ledger. |

The standalone migrator retains its strict shared JSON reader, conservative conversion, explicit paths and existing alias checks. Its broader conflict grammar, malformed/duplicate-consumer matrix and complete preservation qualification remain M. Its direct output write is not being certified here as generally atomic or safe against every filesystem I/O failure. No compatibility adapter or candidate-selected verifier was introduced by this correction range.

**Exact-tip gate evidence is verified.** The committed receipt matches its working bytes and all six candidate hashes. Its SHA-256 is `8a2ed31d6966699e43272bdb284b77ca755f17b4256eed854ab69e5379479713`. It records:

```sh
timeout 1860 make -j1 test-locked-surface-reconciliation-schema
```

Migration suite: 61 tests in 17.049 seconds, OK. Occurrence suite: 158 tests in 643.723 seconds, OK. Command exit 0. Retained gate-log SHA-256: `8e159761ad8d9a7959e311dacccc529054d53351af5d646bc578405547024996`. The log hash is supplied by the committed receipt; the full gate was not rerun for this review. Independent AST counts are 61 and 158 distinct test methods, without duplicate method names.

Two fresh bounded focused commands ran from the candidate worktree:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_reconciliation_alias_is_rejected_before_publication \
  OccurrenceSchemaV2Test.test_receipt_payload_identity_preserves_json_scalar_types \
  OccurrenceSchemaV2Test.test_graph_contract_mutation_sensitivity_receipt \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_implicit_dependency_domain_binds_receipt_to_stage \
  OccurrenceSchemaV2Test.test_authority_source_content_errors_are_not_discarded

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_deep_json_is_structured_at_shared_public_boundaries \
  OccurrenceSchemaV2Test.test_row_inventory_and_preflight_head_refuse_before_subprocess_write \
  OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic \
  OccurrenceSchemaV2Test.test_zero_arity_flag_and_empty_source_are_not_callable_proof \
  OccurrenceSchemaV2Test.test_virtual_origin_must_belong_to_the_pinned_row \
  OccurrenceSchemaV2Test.test_source_backed_refusal_unknown_and_swallowed_assertion_remain_distinct
```

Both exited 0: six tests in 26.405 seconds and six tests in 27.883 seconds, respectively. Their complete output is retained as `retained-focused.log` and `boundary-focused.log` in `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0c761-cumulative-review-v44icnfv/`, alongside the report inventory and before/after integrity snapshots. A separate 10-second-bounded direct JSON/authority probe added an anonymous product registry member containing arrays of depths 64, 900, 950, 970, 980, 985, 990, 995 and 1000. All nine returned structured authority errors without exceptions; this was a direct boundary probe, not an additional CLI qualification matrix. No full suite, heavyweight build, installation or working-ledger generation ran during this review.

**The four existing deferrals remain open and unchanged.**

- **P:** pinned real-source semantics and complete source census, including the exact original CABOL/Karda applications and their source-faithful controls. Fixture compilation and structural agreement do not discharge language semantics.
- **M:** the complete one-shot migration-conflict grammar and preservation matrix, including malformed/duplicate consumers, competing live facts and input/output path, hard-link and symlink aliases.
- **R:** permanent retention of the original 92-case matrix with exact case identities and expected set. The 158-test suite does not itself prove that mapping.
- **A:** final independent acceptance of the original package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`, including its original seven-file/catalog scope and the deferred acceptance work. This six-file correction review is not A and does not authorize progression that still requires A.

Controller-owned integration must preserve this exact accepted scope. Integration edits need focused re-review and the smallest affected verification. No previously rejected language census is accepted, and no Stage 0 or Stage 1 boundary is lifted.

Verified candidate SHA-256 values:

| File | SHA-256 |
|---|---|
| `Makefile` | `9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `0c396fb1b685f41fbe6421dd6ebdc3a5ab1e431f2f41cb62183a25a604d567ca` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `1553e4b069fffd11a2d43eb0e1347b7ae103a7847ca137ada2240f36daffe608` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `61ed0a79a54b5480b2b795c81d73cdc1228daf60eb9d9e7027b01f91ccde1679` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `b2bd0c25cf498a69768a39f6d0fb559772f8a59fd5add671689b0063a9fdbd63` |

All six candidate files and both real ledgers retained their bytes, hashes, inode and mtime throughout the checks. The candidate remained clean at the exact reviewed SHA; cumulative `git diff --check` passed. The protected controller ledger remains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`. Its pre-existing dirty state was preserved. The candidate ledger remains SHA-256 `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`. Only this requested review report is to be committed on the controller branch; no implementation integration, publication, push or deployment is performed by this review.
