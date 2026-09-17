**REJECT — shared physical-host span integration for CABOL R17.** The candidate closes the missing, shortened and integral-float span gaps identified in the R15/R16 reviews. It also rejects a valid zero-byte physical host. The locked schema design expressly permits that case. Fix this regression before integrating the dependency or qualifying the CABOL R17 candidate against it.

Reviewed immutable candidate `bf8f6bfa24ac0d6667decb3e15b1b6d6273ce9c4`, tree `93779eb9031a5e1ac365b04c7a3cd7df3a256fc8`, in `/tmp/cabol-stage0-shared-schema-r17`. Base: `bd158d90036cb8e8e69038d977847ac563addba1`. Red commit: `211945a08b5b3c9dffecc2553490d9e1f74d13e5`. The range changes only `scripts/test/family/locked_surface_occurrence_schema.py` and its test module. The worktree remained clean at that exact candidate throughout this review.

Authority: applicable agent instructions; the locked five-language migration goal and Stage 0 work orders; [shared schema design, section 5](../stage0-reconciliation-schema-v2-design-astra-2026-09-15/REVIEW.md); and the [CABOL R15](../cabol-stage0-census-r15-astra-2026-09-17/REVIEW.md) and [CABOL R16](../cabol-stage0-census-r16-astra-2026-09-17/REVIEW.md) rejection reports. No applicable `CONTEXT.md` was found. This review covers the shared dependency only. It does not re-review the CABOL census, accept its remaining semantic obligations, or close Stage 0.

1. **P2 — valid empty physical files are rejected.**

   The new `_validate_spans(host, raw, ...)` call at schema line 1345 applies the occurrence-span constraint at line 1200, `end <= start`, to file extents. A physical host with correctly authenticated empty content and exact integer extent `{"byte_start": 0, "byte_end": 0}` therefore gets `host physical span is outside host bytes`. Its exact-boundary check passes, but the earlier diagnostic remains.

   Section 5 of the locked schema design, line 191, explicitly permits a zero-byte physical extent `[0,0]` while keeping AST applications nonempty. The base schema accepts the same digest-correct authority. The candidate rejects it both through `validate_authority` and through the integrated `_load_catalog_authority` with a real empty file in a scratch pinned Git census. The latter returns the diagnostic twice because the enrolled context and local authority are both validated. The fixture has no occurrence in the empty file, so this does not ask the checker to accept a zero-width application or argument.

   Keep strict integer checks, excluding Booleans, and exact physical boundaries, but distinguish physical file extents from occurrence/application ranges. Add the paired empty-file positive and malformed-empty-extent negatives through the schema and catalog loader. Preserve the existing rejection of zero-width expression and argument spans. The current new regression method tests a nonempty positive and missing, shortened and float negatives only; it does not exercise the permitted empty-file case.

The other bounded controls passed:

- Exact nonempty physical extents accept; omitted spans, incomplete/malformed objects, wrong field types, Booleans, floats, negative offsets, nonzero starts, short ends and oversized ends reject with structured errors. All independent authority mutations recomputed the semantic registry digest.
- UTF-8 `λ🙂\n` has seven bytes and three characters. End offset 7 accepts; end offset 3 rejects. Inline content and a trusted resolved content reference both accept.
- Additional members inside the exact physical `span` reject. Unrelated host metadata remains permitted. Duplicate host identities and duplicate JSON `span`, `byte_start` and `byte_end` members reject; the catalog loader also rejects duplicate span members before dictionary construction.
- Missing content metadata rejects. A virtual copy host may still omit its own span. Existing basic and runtime fixtures accept. The eight selected existing tests pass, including row-local reconciliation and both integrated catalog/document tests; they introduce no file-span requirement on logical ledger rows.
- The integrated catalog loader accepts nonempty ASCII and Unicode hosts, and rejects float, Boolean, shortened and extra-member extents. These checks enroll exact authority and catalog bytes against a small real Git census; they do not substitute a private candidate schema for the shared loader.

Evidence is retained in `/tmp/cabol-shared-schema-r17-review-20260917/`: `probe.py`, `probe-results.json`, `red.py`, `red-test.log`, and `focused-tests.log`. Exact commands and outcomes, from the candidate worktree:

```text
timeout 30 python3 -B /tmp/cabol-shared-schema-r17-review-20260917/probe.py
  exit 0, 0.33 s; 59 controls. Confirms the empty-file regression against
  both the base and integrated loader; all other controls behave as required.

timeout 10 python3 -B /tmp/cabol-shared-schema-r17-review-20260917/red.py
  exit 0; wrapper confirms exactly one expected unittest failure against
  the schema at red commit 211945a08 (missing physical span accepted).

timeout 30 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_empty_content_is_exact_and_distinct_from_missing \
  OccurrenceSchemaV2Test.test_expression_and_argument_spans_are_required_and_nonzero \
  OccurrenceSchemaV2Test.test_physical_host_spans_are_typed_and_exact \
  OccurrenceSchemaV2Test.test_multirow_closures_are_row_local \
  OccurrenceSchemaV2Test.test_checker_stage0_and_final_use_catalog_loaded_authority \
  OccurrenceSchemaV2Test.test_checker_validate_document_uses_expected_row_and_catalog \
  OccurrenceSchemaV2Test.test_virtual_host_requires_content_and_acyclic_origin \
  OccurrenceSchemaV2Test.test_mandatory_expression_and_argument_spans_reject_null_and_bad_shapes
  exit 0; eight tests, 0.901 s. Output retained with tee and pipefail.

git diff --check bd158d900..bf8f6bfa
  exit 0.
```

Candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `locked_surface_occurrence_schema.py` | `d01dae1f8f02615ef44c6c6dc781ae0ad44c4d7ad4837f2137453375e5699fb6` |
| `test_locked_surface_occurrence_schema.py` | `99102b7e53ad52cb6ab8bbd9322c1ebed5936b1c2440ca83484b13a1037d8d19` |

No full gate, full schema suite, frontend, Dune, corpus, compiler or runtime build was run; the task authorized only tiny bounded review checks. The smallest next check is the empty-host paired schema/loader regression, followed by these same focused tests. Full qualification remains controller-scheduled.

The controller began this review at `bd158d90036cb8e8e69038d977847ac563addba1` with only its existing dirty migration ledger. The protected ledger remains 11,628,007 bytes, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its mtime and inode are unchanged. The candidate was not modified. Only this report is committed; nothing is pushed.

Do **not** cherry-pick `211945a08b5b3c9dffecc2553490d9e1f74d13e5` and `bf8f6bfa24ac0d6667decb3e15b1b6d6273ce9c4` as an accepted dependency pair. Freeze and independently review the corrected shared-schema candidate before the dependent CABOL R17 review.
