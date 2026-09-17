**ACCEPT the R19 code/test pair independently. HOLD cumulative dependency integration for the user-approved fixture repair below and controller-scheduled qualification.** R19 closes the expression-span weakening identified in R18. The inherited two-empty-input fixture remains invalid under the correct exact physical-boundary contract. No candidate code or test was changed during this review.

Reviewed immutable candidate `51907d7782e74b1e1fc346c3d26fa30f7d70faea`, tree `a04af9ec06edba6820b8169908063b7430954376`, in `/Users/angerman/Projects/zw3rk/cabol-shared-schema-r19-luna`, branch `fix/cabol-shared-schema-r19-luna`. R19 red commit: `52131bb157fc39867e6ee07a2bd17d941388a852`. Immediate base: R18 green `da7f498e640399fce91f3c6f96d6772a46f6ad89`. The worktree remained clean at the exact candidate throughout review.

Authority: applicable agent instructions; the locked five-language migration goal, Phase 8 authority and Stage 0 work orders; [shared schema design, section 5](../stage0-reconciliation-schema-v2-design-astra-2026-09-15/REVIEW.md); and the [R17](../cabol-shared-schema-r17-astra-2026-09-17/REVIEW.md) and [R18](../cabol-shared-schema-r18-astra-2026-09-17/REVIEW.md) dependency reviews. No applicable `CONTEXT.md` was found. The locked design permits an empty physical file extent `[0,0]` while retaining nonempty application and argument syntax. This review does not accept a CABOL census, enroll an authority, or close Stage 0.

The R19 production change adds only `name == "span"` to the existing empty-extent exception at `locked_surface_occurrence_schema.py:1203`. The host call enables that exception only for `kind == "physical"`; the occurrence and argument calls retain the default false flag. Thus the physical extent, called `physical_span` in the review contract and stored as `span` in this schema, may be `[0,0]` only when decoded physical host bytes are empty. Host `expression_span`, ordinary occurrence `span`/`expression_span`, and argument `span`/`expression_span` remain nonempty. The subsequent physical-host equality check still requires exactly `[0,len(raw)]` and rejects extra members. Integer validation still excludes Booleans and floats. No validation was weakened by R19.

Independent bounded probes passed all 164 controls. The integrated path was the candidate's real `_load_catalog_authority`, with actual committed empty, ASCII and UTF-8 files, exact authority/catalog SHA-256 pins, and a matching preflight census. Only fixture catalog location and its trusted hash were supplied through the existing test seam. The loader and source-tree readers were not bypassed.

- Exact physical extents accept for empty, ASCII and UTF-8 content, both inline and through a valid content reference. `λ🙂\n` has seven bytes: end 7 accepts, character-count end 3 rejects.
- Empty-host `expression_span: [0,0]` rejects through both schema and catalog. Nonempty hosts reject `[0,0]`, shortened ends and nonzero starts. Boolean, float, string, null, negative and out-of-range offsets reject. Missing spans, missing members, extra physical-span members and null spans reject.
- Duplicate host identities and duplicate JSON `span`, `byte_start` and `byte_end` members reject; raw duplicate members were exercised through the catalog loader with matching raw-byte hashes. Authenticated authority content that differs from the pinned physical file rejects.
- Ordinary occurrence and argument spans reject zero width, Boolean endpoints, negative starts and oversized ends through both schema and catalog. Direct empty-host controls also produce the specific occurrence and argument diagnostics. Empty virtual/generated copy hosts may omit their own spans; explicit zero-width spans still reject.

The red test is valid. The test-module bytes at `52131bb157fc39867e6ee07a2bd17d941388a852` exactly match the green candidate's test module. Running its empty-host test against the immutable red schema produces exactly one assertion failure, with no test error, at the newly added `assertTrue(schema.validate_authority(malformed_expression))`: the old schema returns `[]`. The authority has a valid registry digest, and the paired exact-empty positive precedes that assertion. At green, the complete test passes, including its catalog positive and exact catalog diagnostic for the malformed expression. The R19 test commit adds 28 lines and removes no assertion.

**The inherited fixture failure is confirmed and separate from R19's code acceptance.** At `test_locked_surface_occurrence_schema.py:7187`, `test_two_occurrences_use_distinct_outcome_records_and_empty_inputs` replaces host content with the 38-byte source `let a = compile ""\nlet b = compile ""\n`. The `authority()` fixture supplied an extent `[0,10]`; `update(content(host_bytes))` preserves that stale extent. The positive assertion at line 7231 fails with exactly `host physical-host physical span is not the exact host boundary`.

The identical unmodified test passes against controller-base schema `bd158d90036cb8e8e69038d977847ac563addba1` and fails once against each of R17, R18 and R19, with no test errors. Capturing the authority and reconciliation row at the failing call confirms that changing only the physical extent to `[0,38]`, then applying the test's existing digest refresh, makes both `validate_authority(auth)` and `audit_reconciliation(row, auth)` return `[]`. This is an in-memory data probe; no test source was rewritten or patched.

The exact minimal semantically correct fixture repair is the following **unapplied** one-line addition, immediately after the content update in that method:

```diff
         host_bytes = b'let a = compile ""\nlet b = compile ""\n'
         auth["hosts"][0].update(content(host_bytes))
+        auth["hosts"][0]["span"] = {"byte_start": 0, "byte_end": len(host_bytes)}
         auth["sources"].extend([
```

It preserves the two distinct empty source identities, the nonempty expression/argument spans, and both positive semantic assertions. The existing later `refresh_digest(auth)` already covers the repaired metadata. Weakening the checker, deleting the positive assertions, or expecting rejection would be wrong. The review task explicitly reserves this existing-test change for user approval, and project instructions require approval when correcting an existing test judged wrong. Do not apply it under the R19 code-pair acceptance alone. This review establishes the repair for this named test; it does not establish that the full inherited suite needs no other metadata migration.

After approval of that fixture repair, preserve the complete dependency order below. R19 is not a standalone substitute for the R17/R18 prerequisites. None of these implementation commits was integrated by this review.

```text
211945a08b5b3c9dffecc2553490d9e1f74d13e5  R17 red
bf8f6bfa24ac0d6667decb3e15b1b6d6273ce9c4  R17 green
c316fe503b1bfb28b6f2961d593f2e0edd0331f4  R18 red
da7f498e640399fce91f3c6f96d6772a46f6ad89  R18 green
52131bb157fc39867e6ee07a2bd17d941388a852  R19 red
51907d7782e74b1e1fc346c3d26fa30f7d70faea  R19 green
then the separately approved one-line fixture repair
```

If the exact R18 chain is already present, the R19 cherry-pick order is `52131bb157fc39867e6ee07a2bd17d941388a852` followed by `51907d7782e74b1e1fc346c3d26fa30f7d70faea`. This acceptance supersedes the R18 expression-span objection; it does not turn the still-failing cumulative tree into an integration pass.

Evidence is retained in `/tmp/cabol-shared-schema-r19-review-20260917/`: `probe.py`, `probe-results.json`, `red-and-fixture.py`, `red-test.log`, `fixture-compatibility.json`, `focused-tests.log`, `empty-input-test.log`, and the before/after file fingerprints. Exact commands and outcomes, from the candidate worktree:

```text
timeout 30 python3 -B /tmp/cabol-shared-schema-r19-review-20260917/probe.py
  exit 0; 164 controls pass.

timeout 10 python3 -B /tmp/cabol-shared-schema-r19-review-20260917/red-and-fixture.py
  exit 0; wrapper verifies the expected red failure, the four-version
  existing-test comparison, and the in-memory minimal fixture repair.

timeout 30 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_empty_content_is_exact_and_distinct_from_missing \
  OccurrenceSchemaV2Test.test_expression_and_argument_spans_are_required_and_nonzero \
  OccurrenceSchemaV2Test.test_physical_host_spans_are_typed_and_exact \
  OccurrenceSchemaV2Test.test_zero_byte_physical_host_span_is_valid_through_schema_and_catalog_loader \
  OccurrenceSchemaV2Test.test_multirow_closures_are_row_local \
  OccurrenceSchemaV2Test.test_checker_stage0_and_final_use_catalog_loaded_authority \
  OccurrenceSchemaV2Test.test_checker_validate_document_uses_expected_row_and_catalog \
  OccurrenceSchemaV2Test.test_virtual_host_requires_content_and_acyclic_origin \
  OccurrenceSchemaV2Test.test_mandatory_expression_and_argument_spans_reject_null_and_bad_shapes
  exit 0; 9 tests pass in 4.335 s. Output retained with tee and pipefail.

timeout 10 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_two_occurrences_use_distinct_outcome_records_and_empty_inputs
  exit 1; one expected inherited failure in 0.004 s; no test error.
  Output retained with tee and pipefail.

git diff --check bd158d90036cb8e8e69038d977847ac563addba1..51907d7782e74b1e1fc346c3d26fa30f7d70faea
  exit 0.
```

No full schema gate, frontend, Dune, compiler, runtime, corpus or integration build ran. The task authorized tiny bounded review controls only; `make test-locked-surface-reconciliation-schema` runs the full schema suites. After approval and application of the fixture repair, the smallest next check is the named two-empty-input test plus the nine focused tests above. Broader qualification remains controller-scheduled.

Candidate SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `locked_surface_occurrence_schema.py` | `635109938dab02a34d925acc8853232fa0744bb6d3b5866479dcc129f27d04ba` |
| `test_locked_surface_occurrence_schema.py` | `3c0420c8b17947e65e92523d1e9cfd92db1bf1783e444ed1f750bdbd94a62ea3` |

The controller began at `4330b838c5e3f540de2513bf82b4b7de6936d959` on `integration/four-language-completion-20260908`, with its existing dirty migration ledger. The protected ledger remains 11,628,007 bytes with SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its inode and mtime are unchanged. Candidate file hashes, sizes, inodes and mtimes are also unchanged. Only this review report is committed. No protected ledger staging, candidate edit, test edit, cherry-pick or push was performed.
