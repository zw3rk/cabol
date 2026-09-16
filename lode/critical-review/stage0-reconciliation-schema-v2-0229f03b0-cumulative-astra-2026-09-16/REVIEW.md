**REJECT — the complete six-file cumulative candidate still has a public JSON error-boundary defect.** A JSON integer above Python's configured decimal-conversion limit escapes as an uncaught `ValueError` from ledger, catalog and authority reads. Both audits and `--write` print tracebacks. The latest row, plural-reconciliation and preflight corrections remain intact; the exact-candidate full gate passed. This rejection does not undo those bounded findings or claim the integer failure was introduced by the last commit.

Reviewed on 2026-09-16 from base `6a7a180681c753c20078cd24215f36893d1d6674` through exact candidate `0229f03b0e3c4ec8e11ad5a59c61a002a4827b86`, tree `e0fd39b71cc724e4153976885c260a7739f0a20d`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Candidate files were not edited. The applicable project instructions, active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, original schema design, frozen next-tranches work order, preserved cumulative findings and correction chain, [0229 bounded acceptance](../stage0-reconciliation-schema-v2-0229f03b0-astra-2026-09-16/REVIEW.md), and [0229 full-gate receipt](../stage0-reconciliation-schema-v2-0229f03b0-full-gate-2026-09-16/GATE-RESULT.md) establish the review boundary. No applicable `CONTEXT.md` was found along the working paths. The goal tool returns no separate active goal object.

1. **P2 — unsupported JSON integer conversion must return a structured refusal at the common reader boundary.**

   `scripts/test/family/locked_surface_occurrence_schema.py:154` supplies strict duplicate-member, constant and finite-float handling to `json.loads`, but leaves decimal integer conversion to the default parser. In the Nix-store Python 3.12.10 used by the gate and this review, `sys.get_int_max_str_digits()` is `4300`. A JSON integer consisting of 5,000 decimal digits raises ordinary `ValueError`, not `json.JSONDecodeError`.

   The shared catalog reader at schema line 2168, authority readers at checker lines 873 and 1327, trusted-input pre-read at checker line 1916, and main input handler at checker line 2215 do not convert that ordinary exception. The submitted-ledger read at checker line 2198 therefore raises through `main`; catalog and authority reads raise before an expected document can be derived. This is not a malformed Python-only object: the reproductions pass raw JSON bytes to actual checker subprocesses.

   An independent scratch enrollment starts from the retained `runtime_authority_fixture` and real enrollment helper. Its unchanged control passes all seven named routes. The exported checker changes only the two fixture path constants and their two SHA-256 constants; the schema module is copied byte-for-byte. No validator, expected-document builder, admission result, Git operation, audit or publication function is replaced. The source is committed at the fixture's census revision and remains at `src/cabol.ml`.

   Each case adds one top-level `review_integer` member to exactly one of the raw ledger, catalog, authority or preflight files. The paired values contain 4,000 and 5,000 digits. Catalog/authority hashes and expected ledger metadata are updated where needed; no unrelated semantic record changes. Each case runs separately through `--stage0-audit`, `--audit`, and `--write` with the existing scratch ledger restored before the command.

   | Raw JSON input | 4,000-digit control, all three commands | 5,000-digit input, all three commands |
   |---|---|---|
   | Submitted ledger | Exit 0, no traceback | Exit 1 with uncaught `ValueError` traceback |
   | Pinned fixture catalog | Exit 0, no traceback | Exit 1 with uncaught `ValueError` traceback |
   | Pinned fixture authority | Exit 0, no traceback | Exit 1 with uncaught `ValueError` traceback |
   | Preflight | Exit 0, no traceback | Exit 1 with an ordinary structured refusal |

   These are **24 completed subprocess observations: 12 successful controls, nine exception failures, and three correctly structured preflight refusals**. The preflight result demonstrates the distinction: that path already converts `ValueError` at a common metadata boundary. All 12 rejected commands preserve the scratch ledger's exact SHA-256, byte count, inode and nanosecond mtime. Valid audits also preserve the file; valid writes replace it as expected. No malformed input was published, and there is no claim of catalog-pin bypass. The ledger case does not require controlled authority repinning at all.

   The terminal diagnostic from the actual ledger subprocess is:

   ```text
   ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 5000 digits; use sys.set_int_max_str_digits() to increase the limit
   ```

   **Required correction:** convert integer-decoding range/conversion failures into the established structured JSON refusal at the shared read boundary. A narrowly scoped integer parser or equivalent conversion around that operation is sufficient. Preserve the interpreter's resource limit, duplicate-member detection, finite-float checks and strict serializers. Do not disable the digit limit, coerce the value to a string/float, ignore the member, or add broad catch-and-continue behavior. Add paired supported-integer/over-limit tests through the affected public readers and all three checker commands, with exact diagnostics, ordinary return types, no `Traceback`/`EXCEPTION`, and unchanged existing outputs. Cover absent outputs for trusted-input failures as part of the correction. Existing receipt and migration reader tests should retain their structured-refusal contract through the same shared decoder.

   No exact-base execution was performed for this new finding. It is a current cumulative input-boundary defect, not an attribution to the latest correction. After the confirmed finding, the controller requested finalization without further adjacent probes.

The cumulative inspection covers all six package paths, the current schema validator, checker catalog/derivation/row/reconciliation/audit/write consumers, the migration change, Makefile bounds, test inventories and relevant constructor, graph, source, receipt, canonical-field and input-boundary fixtures. All **59** preserved schema-v2 review reports and their gate receipts were inventoried and hashed; the complete text is retained with the evidence. Historical findings, required corrections, acceptance limits and retained obligations were consulted across that history. This is not a claim to have rerun every historical mutation collector or reread every archived command transcript and every unchanged test line. The rejection grants no acceptance to an unverified remainder.

The following retained obligations remain visible in the candidate:

- Constructor proofs require canonical exclusive provenance, exact producer/source/host/output identities and hashes, typed mandatory fields, real nonempty spans, exact expression bytes, explicit input inventories and declared output-type agreement. Literal input bytes bind to the host token. Unproved nullary direct construction remains rejected; an arbitrary classification receipt does not close it.
- The combined graph includes ordinary inputs, direct-constructor inputs and declared dependencies, preserves multiple outputs, resolves foreign identities through the enrolled context, and treats omitted/null local qualifiers consistently. The canonical-only checks reject the prior `typed_products`, `argument_roles`, live field/layout and checker row aliases. Trusted stage and occurrence inventories are checked before selection.
- Retained graph and sidecar compiler checks consume enrolled source bytes and types. Source-changing DAG controls, tuple/projection bindings, recursive argument spans, exact mixed-application bindings and the retained multi-argument source controls remain present. These fixture checks do not establish execution of cyclic modules or independently accepted source-language semantics.
- Receipt checks retain exact payload/content, subject, namespace, ordered input, artifact, producer, runtime vector/index and result bindings. Analysis/provenance evidence remains distinct from execution receipts. Open or unobserved obligations still block final closure. Production enrollment remains rooted in fixed catalog bytes; candidate hashes or `trusted:true` do not create a new trust root.
- Row inventories are checked before merge/index construction; malformed plural members and simultaneous singular/plural fields refuse. Trusted loader failures block derivation and publication. Both preflight metadata values are typed before census use, and the latest common error conversion covers the existing v1-only catalog composition. Write remains a census refresh, not final semantic closure. Direct `merge_evidence` is an evidence-copying helper; duplicate reconciliation records are not silently collapsed into a winner. These previously documented scope limits are unchanged.

Independent AST inventory confirms **61 migration-ledger and 141 occurrence-schema test methods**, without duplicate method definitions, against 48 and 74 at the cumulative base. The two absent historical names are the deliberately replaced alias-admission methods; their canonical-presence rejection replacements remain. The constructor public matrix retains C01–C10 and A01–A15. No test, assertion, timeout or fixture was edited in this review.

The following focused command ran from the exact candidate worktree:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_public_matrix \
  OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules \
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks \
  OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash \
  OccurrenceSchemaV2Test.test_implicit_dependency_domain_binds_receipt_to_stage
```

**Exit 0; eight tests passed in 88.042 seconds, `OK`.** Individual compiler probes retain their 15-second bounds. The independent integer collector ran as:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 \
  python3 -B /tmp/schema-0229-large-integers.py
```

**Exit 0 as a collector; 24 observations completed**, with 20-second child-command bounds. Its success means the results were collected and paired controls/output preservation checked; the nine product tracebacks remain failures. The direct shared-reader control used a 10-second outer bound and confirmed the 4,300-digit interpreter limit. No product subprocess timed out.

The full gate was deliberately **not rerun**. Its preserved receipt is bound to this exact commit/tree, all six package hashes and both real ledger hashes. It records exit 0 for `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 make -j1 test-locked-surface-reconciliation-schema`, with **61 tests in 9.876 seconds and 141 tests in 448.398 seconds**. Those command results remain valid; they do not cover the newly reproduced integer boundary. The Makefile retains the measured 1,800-second occurrence-suite bound and 60-second migration-suite bound.

Identity and immutability checks pass. The cumulative base, `e69a2e01` and `185808340` are ancestors of the exact candidate. The cumulative `git diff --check` succeeds. The diff contains exactly six files, 6,078 insertions and 448 deletions. Each working file matches its exact Git blob. Candidate status is clean before and after, and all file bytes, hashes, sizes, inodes and nanosecond mtimes remain unchanged.

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
2ebc16e8ee06fc0a506fe8850330011778d5da1a8c097928506d37f2fb807b36  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
9e0cfd13b0c967375f7597ec07a75dc28df9e1df366322ffef82d9b7ecf2014a  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers preserve their exact initial hash, size, inode and mtime:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0229-cumulative-d1kgqulg
```

`large-integers.py`, `integer-results.json` and the scratch Git repository retain exact input bytes, argv, stdout, stderr, status and file snapshots. `review-inputs.json` and `review-history.txt` preserve historical report provenance. `identity-before.json`, `identity-after.json`, the test inventories and `gate-binding.json` preserve qualification checks. Key SHA-256 values:

```text
355e8808b4d95eadd20020de2b2f1ed3cfe6ef11673243595c35408db14a2ff7  large-integers.py
d64b3e5b8b4bc75c5b2edd5adeee5b0428a2fc8f117da30d7b5a76c65d2a133d  integer-results.json
791a6c44798da867f255563d5e9988015ef21da2665360552ae6920e9042e35b  identity-before.json
791a6c44798da867f255563d5e9988015ef21da2665360552ae6920e9042e35b  identity-after.json
c6f5a910e1306214a59fbf1f1d859604887927bd9ed4b8fab2ea4a6b2b0d3b6c  gate-binding.json
527c046bb0d45452ddf0094cb5874fa8e7a698c1d786f95cb12a35367ca177f8  review-inputs.json
```

Scope remains explicit. The accepted bounded corrections and successful package gate do not discharge deferred **P** (pinned real-source semantics/full source census), **M** (complete one-shot migration-conflict qualification), **R** (permanent original 92-case acceptance matrix), or **A** (final independent acceptance of the original complete schema package from its earlier design base). This six-file cumulative review is not that deferred A tranche. Neither structural agreement nor fixture compilation substitutes for independently accepted language/source semantics. No language census is accepted, no language Stage 0 exits, and Stage 1 is not authorized.

Only this report is written and committed in the controller repository. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are preserved. No candidate change, real-ledger publication, integration, dependency installation, Dune/Lean build, push or deployment occurred. Correct the common integer-decoding boundary with paired tests, obtain fresh bounded review and the controller-scheduled exact-candidate gate, then repeat cumulative acceptance review.
