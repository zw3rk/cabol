**REJECT — shared physical-host span integration R18.** The candidate correctly accepts an exact empty physical file through the shared schema and the real pinned catalog loader. Its empty-extent exception also accepts a zero-width `expression_span` on that host. An existing positive empty-input test additionally fails because the inherited R17 fixture changes leave a stale physical extent. Correct both issues before integrating this dependency or reviewing CABOL R17 against it.

Reviewed immutable candidate `da7f498e640399fce91f3c6f96d6772a46f6ad89`, tree `46ed07ef346ad92cc9f189998ba61382d081c843`, in `/tmp/cabol-stage0-shared-schema-r18`, branch `fix/stage0-shared-host-spans-r18`. R18 red commit: `c316fe503b1bfb28b6f2961d593f2e0edd0331f4`. The immediate base is rejected R17 candidate `bf8f6bfa24ac0d6667decb3e15b1b6d6273ce9c4`; its prerequisite red commit is `211945a08b5b3c9dffecc2553490d9e1f74d13e5`, on controller base `bd158d90036cb8e8e69038d977847ac563addba1`. The cumulative range changes only the shared schema and its test module. The candidate remained clean and unchanged throughout this review.

Authority: applicable agent instructions; the locked five-language migration goal and Stage 0 work orders; [shared schema design, section 5](../stage0-reconciliation-schema-v2-design-astra-2026-09-15/REVIEW.md); [R17 dependency rejection](../cabol-shared-schema-r17-astra-2026-09-17/REVIEW.md); and the CABOL R15/R16 host-span findings. No applicable `CONTEXT.md` was found. The review task explicitly requires that only an empty physical file extent may be `[0,0]`; other expression and argument spans remain nonempty. This review does not accept a CABOL census, enroll an authority, or close Stage 0.

1. **P2 — The physical file exception also weakens expression-span validation.**

   In `locked_surface_occurrence_schema.py:1203`, `empty_extent` checks the caller flag, empty host bytes and zero boundaries, but not the field name. The loop at line 1195 processes both `expression_span` and `span`. Line 1349 enables the exception for every physical host.

   Starting with a digest-correct empty physical host whose exact file extent is `{"byte_start":0,"byte_end":0}`, add `"expression_span":{"byte_start":0,"byte_end":0}` and recompute the semantic registry digest. R18 returns no errors. The same authority also passes `_load_catalog_authority` against a real committed empty file, with exact authority/catalog hashes and a matching preflight census pin. R17 rejected the `expression_span` separately from its known rejection of the empty file extent. The R18 change therefore removes an expression-span diagnostic as well as the intended file-extent diagnostic.

   The verified scope is an optional expression span on the physical host record. No ordinary occurrence or argument bypass was demonstrated: those callers retain the default false flag, and their zero-width controls reject. Nevertheless, this is an explicit validation weakening outside the authorized file-extent exception. Restrict the exception to the physical host's `span` field. Add a paired negative for the extra zero-width `expression_span` through both schema and catalog loader, alongside the existing empty-file positive.

2. **P2 — An inherited fixture still violates the new exact host contract and breaks an existing positive test.**

   `test_two_occurrences_use_distinct_outcome_records_and_empty_inputs` replaces the physical host content at `test_locked_surface_occurrence_schema.py:7159` with the 38-byte source `let a = compile ""\nlet b = compile ""\n`. The R17-modified `authority()` fixture supplies extent `[0,10]`, which the content update preserves. The positive assertion at line 7203 now fails with `host physical-host physical span is not the exact host boundary`.

   The exact test exits 1 on R18. A bounded in-memory comparison runs that same test with each immutable schema: controller base `bd158d900` passes; R17 `bf8f6bfa2` and R18 `da7f498e6` each fail once with no test error. This is inherited from R17's intentional exact-boundary tightening, rather than introduced by R18's empty exception. It still blocks acceptance of the cumulative dependency. The checker is correct to reject the stale extent. Complete the fixture metadata migration while preserving the positive semantic assertion and the negative span assertions. Do not weaken the checker or convert the positive to an expected rejection. No candidate tests were changed during review.

The intended empty-file repair and these controls are verified:

- Exact physical extents accept for empty, ASCII and UTF-8 content. `λ🙂\n` has seven bytes; byte end 7 accepts, character-count end 3 rejects. Nonempty `[0,0]`, short ends, nonzero starts, negative and oversized offsets reject.
- Span fields still require integers excluding Booleans. Floats, nulls, strings, lists, missing fields, missing spans and extra physical-span members reject. Empty-content references resolve correctly; absent content metadata remains invalid.
- Duplicate host identities and duplicate JSON `span`, `byte_start` and `byte_end` members reject, including through the integrated loader. Physical bytes that differ from the real pinned source reject.
- Ordinary occurrence/argument `span` and `expression_span` controls retain zero-width, Boolean, float, negative and out-of-range rejection. Virtual copy hosts may omit their span, including when content is empty; an explicit zero-width virtual-host span rejects.
- The red test is valid. The exact R18 test bytes run against the schema at `c316fe503` fail once at the first empty-host positive assertion, with the expected host-span diagnostic and no test error. The same test passes at the green candidate. Its catalog positive uses a real Git file and catalog hash pins. Its malformed-empty negatives exercise the schema; the independent probes additionally exercise malformed extents through the catalog loader.
- The private helper gains an optional keyword argument; occurrence and argument call sites retain their prior contract. Shared catalog loading still authenticates content against the pinned source tree. The existing basic/runtime fixtures and nine selected schema/catalog/document tests pass. The two-empty-input fixture failure prevents a broader producer/consumer compatibility claim.

Evidence is retained in `/tmp/cabol-shared-schema-r18-review-20260917/`: `probe.py`, `probe-results.json`, `red.py`, `red-test.log`, `fixture-compatibility.py`, `fixture-compatibility.json`, `focused-tests.log`, and `empty-input-test.log`. Exact commands and outcomes, from the candidate worktree:

```text
timeout 30 python3 -B /tmp/cabol-shared-schema-r18-review-20260917/probe.py
  exit 0, 5.47 s; 182 controls. Reproduces the expression-span acceptance
  through schema and catalog; all other recorded controls behave as required.

timeout 10 python3 -B /tmp/cabol-shared-schema-r18-review-20260917/red.py
  exit 0; wrapper confirms exactly one expected unittest failure at c316fe503.

timeout 10 python3 -B /tmp/cabol-shared-schema-r18-review-20260917/fixture-compatibility.py
  exit 0; same existing test passes with bd158d900 schema and fails once
  with each of bf8f6bfa2 and da7f498e6; no test errors.

timeout 30 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_empty_content_is_exact_and_distinct_from_missing \
  OccurrenceSchemaV2Test.test_expression_and_argument_spans_are_required_and_nonzero \
  OccurrenceSchemaV2Test.test_physical_host_spans_are_typed_and_exact \
  OccurrenceSchemaV2Test.test_zero_byte_physical_host_span_is_valid_through_schema_and_catalog_loader \
  OccurrenceSchemaV2Test.test_multirow_closures_are_row_local \
  OccurrenceSchemaV2Test.test_checker_stage0_and_final_use_catalog_loaded_authority \
  OccurrenceSchemaV2Test.test_checker_validate_document_uses_expected_row_and_catalog \
  OccurrenceSchemaV2Test.test_virtual_host_requires_content_and_acyclic_origin \
  OccurrenceSchemaV2Test.test_mandatory_expression_and_argument_spans_reject_null_and_bad_shapes \
  OccurrenceSchemaV2Test.test_two_occurrences_use_distinct_outcome_records_and_empty_inputs
  10 tests in 2.368 s: 9 pass, final test fails. The enclosing shell continued
  to diff --check and returned 0; that shell status is not test success.

timeout 10 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_two_occurrences_use_distinct_outcome_records_and_empty_inputs
  exit 1, one failure in 0.004 s; isolated confirmation with pipefail and tee.

git diff --check bd158d90036cb8e8e69038d977847ac563addba1..da7f498e640399fce91f3c6f96d6772a46f6ad89
  exit 0.
```

Candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `locked_surface_occurrence_schema.py` | `6f17eb45d845bd18685cc257e707d8dc66476a4ec5db437d01cb50ca7d6a17cb` |
| `test_locked_surface_occurrence_schema.py` | `affcb72ff1f4c04cfe0754565afd89c9aad49007d371698a39c605f05476f526` |

No full schema gate, public-verifier mutation campaign, corpus run, frontend, Dune, compiler, runtime or integration build ran. The task authorized tiny bounded review checks only; the Make target runs both full schema suites. The smallest next check is the paired empty-file/host-expression-span regression and the existing two-empty-input positive, followed by the same focused tests. Complete qualification remains controller-scheduled.

The controller began at `47428ddea6ff23bd107c7f9ba2ecb1ca21e7d703` with its existing dirty migration ledger. The protected ledger remains 11,628,007 bytes, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its mtime and inode are unchanged. Only this report is committed. Nothing is pushed.

Do **not** cherry-pick `c316fe503b1bfb28b6f2961d593f2e0edd0331f4` and `da7f498e640399fce91f3c6f96d6772a46f6ad89` as an accepted repair pair. They also depend on the still-unaccepted R17 pair. Freeze a corrected cumulative candidate and obtain a fresh immutable review before dependency integration and the CABOL R17 review.
