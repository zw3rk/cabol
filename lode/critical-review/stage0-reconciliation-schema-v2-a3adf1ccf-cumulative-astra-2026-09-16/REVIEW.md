**REJECT — the complete six-file cumulative candidate still has a public JSON error-boundary defect.** Deeply nested JSON raises an uncaught `RecursionError` from the common reader. Actual `--stage0-audit`, `--audit`, and `--write` subprocesses print tracebacks at the ledger, catalog, authority, and preflight boundaries. The oversized-integer correction and its duplicate-member fixture repair remain intact. The exact-candidate full gate and eight independently rerun semantic tests pass.

Reviewed on 2026-09-16 from base `6a7a180681c753c20078cd24215f36893d1d6674` through exact candidate `a3adf1ccfdca5eac54f12b52c73ba066a9d3597a`, tree `e57059f6729d721670bcd8b8029aae3c39439c4c`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`. Candidate files were not edited. Applicable project instructions, the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, original schema design, frozen next-tranches work order, preserved review findings and correction history, [0229 cumulative rejection](../stage0-reconciliation-schema-v2-0229f03b0-cumulative-astra-2026-09-16/REVIEW.md), [a3ad bounded acceptance](../stage0-reconciliation-schema-v2-a3adf1ccf-astra-2026-09-16/REVIEW.md), and [a3ad repeated full-gate receipt](../stage0-reconciliation-schema-v2-a3adf1ccf-full-gate-2026-09-16/GATE-RESULT.md) establish the boundary. Candidate and controller `CLAUDE.md` bytes agree. No applicable `CONTEXT.md` was found along the working paths. The goal tool returns no separate active goal object.

1. **P2 — unsupported JSON nesting must produce a structured refusal at the common reader boundary.**

   `scripts/test/family/locked_surface_occurrence_schema.py:161` delegates the complete decode to `json.loads`. Its integer parser correctly converts the previously reported numeric conversion failure, but recursion-limit failures from the outer decoder still escape. The Nix-store Python 3.12.10 used here accepts the paired 64-array nesting control and raises `RecursionError` for 10,000 nested arrays.

   This is raw, syntactically valid JSON, not a malformed Python-only object. Each test adds one top-level extension member to an otherwise valid fixture:

   ```python
   raw = original.rstrip()
   raw = raw[:-1] + b',"review_nesting":' + b'[' * depth + b'0' + b']' * depth + b'}\n'
   ```

   At depth 10,000, complete fixture inputs are only 24,841 bytes for the ledger, 20,554 for the catalog, 32,967 for the authority, and 20,159 for preflight. It is reasonable to refuse this depth; the defect is the uncaught exception instead of the established refusal result.

   The actual submitted-ledger read at checker line 2198, trusted authority pre-read at line 1915, preflight read at line 1885, and catalog reader at schema line 2173 all reach the same unconverted exception. Existing reader handlers catch the expected JSON/value errors, not `RecursionError`. The preflight path therefore also fails here, unlike the prior oversized-integer reproduction.

   An independent collector adapts the retained integer reproducer. It starts from `runtime_authority_fixture` and the real public enrollment helper. The unchanged fixture passes all seven public routes before export. The OCaml source remains committed at the census revision at `src/cabol.ml`. The exported checker changes only the two fixture path constants and their two SHA-256 constants. The shared schema is copied byte-for-byte. No validator, expected-document builder, admission result, Git operation, audit, or publication function is replaced.

   Each case changes exactly one input file. Authority/catalog hashes and expected ledger metadata are updated where required. The scratch ledger is restored before each command. These controlled trusted-input enrollments do not demonstrate a production catalog-pin bypass. The submitted-ledger reproduction needs no trusted-input repinning.

   | Raw JSON input | Depth 64, all three commands | Depth 10,000, all three commands |
   |---|---|---|
   | Submitted ledger | Exit 0; no traceback | Exit 1; uncaught `RecursionError` traceback |
   | Pinned fixture catalog | Exit 0; no traceback | Exit 1; uncaught `RecursionError` traceback |
   | Pinned fixture authority | Exit 0; no traceback | Exit 1; uncaught `RecursionError` traceback |
   | Preflight | Exit 0; no traceback | Exit 1; uncaught `RecursionError` traceback |

   This is **24 primary subprocess observations: 12 successful controls and 12 exception failures**. Every failing command is repeated, with identical status, stdout and stderr: **36 completed command invocations in total**. All failures have empty stdout. Every rejected command preserves the scratch ledger's exact SHA-256, byte count, inode and nanosecond mtime. Valid audits also preserve it; valid writes replace it. No malformed input is published. Absent-output behavior was not separately probed for this new finding.

   The terminal diagnostic is:

   ```text
   RecursionError: maximum recursion depth exceeded while decoding a JSON array from a unicode string
   ```

   **Required correction:** narrowly convert unsupported decoder nesting into the common structured JSON refusal. Preserve the interpreter's resource bounds, integer limit, duplicate-member detection, finite-number checks, and strict serializers. Do not raise the recursion limit, truncate or ignore nested data, or add broad catch-and-continue behavior. Add paired supported-depth/over-limit tests through the common reader and affected public commands, requiring ordinary results, the intended diagnostic, no `Traceback`/`EXCEPTION`, and unchanged existing outputs. Include absent-output trusted-input failures. Retain the receipt and migration readers' structured-refusal contract through the shared decoder. This does not require accepting arbitrary nesting.

   No exact-base execution was performed for this finding. It is a current cumulative boundary defect, not an attribution to the last correction. No further adjacent probes were started after the public failure was confirmed.

The cumulative inspection covers the six package paths: common schema and trust checks; checker catalog, derivation, row, reconciliation, audit and publication consumers; migration reader/serialization; Makefile bounds; and retained test inventories and constructor/source/graph/receipt fixtures. All **62** preserved schema-v2 review reports and **13** gate receipts were inventoried and hashed. Complete report text is retained with the evidence. Historical findings, required corrections, correction conclusions, acceptance limits and deferred obligations were consulted across that history. This is not a claim to have rerun every historical mutation collector, every test method, or every archived command transcript. The rejection grants no acceptance to an unverified remainder.

The retained obligations remain visible in the current implementation and tests:

- Direct construction uses canonical exclusive provenance. Producer, proof, source, host, output identity, hashes, exact type and expression bytes are checked. Mandatory identifiers and spans are typed before dependent lookups. Constructor arguments remain explicit; literal bytes bind to the host token. Unproved nullary construction remains open and rejected as a closed product. An arbitrary classification receipt cannot establish its arity.
- Product provenance combines ordinary inputs, constructor inputs and declared dependencies, preserves multiple outputs, and resolves qualified identities through the enrolled context. Omitted and null local qualifiers use the same authority. Removed registry/argument/field/row aliases are rejected by presence. Trusted occurrence and stage inventories are checked before selection.
- Source-dependent fixture checks consume enrolled module/host bytes, declared expression and argument spans, and typed claims. Source-changing DAG controls, tuple/projection bindings, recursive application spans, exact mixed-application bindings and retained multi-argument controls remain. Their compiler checks do not establish execution of cyclic modules or independent acceptance of source-language semantics.
- Receipt checks retain payload/content, subject, namespace, ordered input, artifact, producer, runtime index/vector and result bindings. Analysis/provenance evidence remains distinct from execution receipts. Open or unobserved obligations still block final closure. The production catalog remains fixed; candidate hashes and `trusted:true` are not new enrollment authorities.
- Complete row inventories are validated before indexing or merge. Malformed plural reconciliation members and simultaneous singular/plural fields refuse. Trusted-loader errors block derivation and publication. Both preflight metadata values require nonempty strings. The prior v1-only preflight correction remains. Write is a census refresh, not semantic closure; `merge_evidence` copies evidence, and does not silently select one duplicate reconciliation as a winner.

Independent AST inventory confirms **61 migration-ledger and 142 occurrence-schema test methods**, without duplicate method definitions, against 48 and 74 at the cumulative base. The two absent historical names are the deliberately replaced alias-admission methods; their canonical-presence rejection replacements remain. The constructor matrix retains C01–C10 and A01–A15. No assertion, timeout, fixture, or test was edited during this review.

The following exact-candidate command ran with a live log and a 300-second outer bound:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 300 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_public_matrix \
  OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules \
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes \
  OccurrenceSchemaV2Test.test_faithful_constructor_sidecar_consumes_source_and_typed_product \
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct \
  OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash \
  OccurrenceSchemaV2Test.test_implicit_dependency_domain_binds_receipt_to_stage \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

**Exit 0; eight tests passed in 261.367 seconds, `OK`.** Individual compiler probes retain their 15-second bounds. The independent nesting collector ran as:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 \
  python3 -B /tmp/schema-a3ad-deep-nesting.py
```

**Exit 0 as a collector; 24 primary observations and 12 repeated refusals completed**, with 20-second child bounds. Collector success means that the paired results, repeated diagnostics and output preservation were verified; the product tracebacks remain failures. No child command or focused test timed out. A 10-second direct decoder probe separately confirmed the depth behavior. These durations are observations, not comparative performance measurements.

The full gate was deliberately **not rerun**. Independent binding checks confirm that the preserved repeated-gate receipt names this exact commit/tree, all six current file hashes, and both real ledger hashes. It records exit 0 for:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 \
  make -j1 test-locked-surface-reconciliation-schema
```

Its result is **61 tests in 35.055 seconds and 142 tests in 1318.460 seconds**. Those successful results qualify this exact candidate; they do not cover the new nesting failure. The pure target retains a 60-second migration bound and measured 1,800-second occurrence bound. It does not regenerate either real ledger. Receipt SHA-256: `0842e4200bc9e6f542a0875a9f014fd0ae992c8b83a1a3de89c60012997b0903`.

Identity and immutability checks pass. The cumulative base, `e69a2e01`, `185808340`, `0229f03b0` and `ec1079daca` are ancestors of the exact candidate. Cumulative `git diff --check` succeeds. The cumulative diff contains exactly six files, **6,155 insertions and 448 deletions**. Every working file matches its exact Git blob. Candidate status is clean before and after; all six files preserve their original bytes, size, inode and nanosecond mtime.

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
8e186a96e4974abe936c5ace79f84527d7495e32a6e3925efe367de9c8601370  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
9bf01f04c9292d5f3a8db41103440e69ff9751d99af73567572d9c07294e49b3  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers preserve their frozen identity:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-a3ad-cumulative-hqs5kwy_
```

`deep-nesting.py`, `nesting-results.json` and the scratch Git repository retain the reproducer, raw inputs, argv, stdout/stderr, status and file snapshots. `focused-semantic.log` retains the eight-test result. `review-inputs.json`, `review-history.txt`, test inventories, identity snapshots and `gate-binding.json` retain the cumulative qualification evidence. Key SHA-256 values:

```text
a36c441b9e7bce80d9e106c2c8c07c0ae0cb51f0ed3fc2452005f0f7da62997f  deep-nesting.py
9a0986ea67ca8b1b6820c3f2cc9935155618277fa7cde6268b8e7e706e2a9a88  nesting-results.json
e8f5d5cf3ebfa468119473381530c786dd686dfbb5cc6191a72345877247e236  identity-before.json
e8f5d5cf3ebfa468119473381530c786dd686dfbb5cc6191a72345877247e236  identity-after.json
f1dc8eb36f2b06ef48f7b1ae13b7cf04dbfadbca1bb5ea70e5ec610c1d9b909e  gate-binding.json
ff2ea47c1c2d9094ccb9ca0be47251d4b545f67fa1fe221eca6e1c9d6869c283  review-inputs.json
d5da067b4199c3bb5d90794702f02756b7cc99796a25b07858ad3fbd45e2f6ee  review-history.txt
```

Scope remains explicit. Previously accepted bounded corrections and this candidate's successful package gate do not discharge deferred **P** (pinned real-source semantics/full source census), **M** (complete one-shot migration-conflict qualification), **R** (permanent original 92-case acceptance matrix), or **A** (final independent acceptance of the original full package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`). This six-file cumulative review from `6a7a18068` is not the deferred A tranche. Structural agreement, hashes, receipts and fixture compilation do not independently accept source-language semantics. No language census is accepted, no language Stage 0 exits, and Stage 1 is not authorized.

Only this report is written and committed in the controller repository. Controller inspection began at `1d2ed31982897db38856f8a46624a028b00a7314`. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are preserved. No candidate edit, real-ledger publication, integration, dependency installation, Dune/Lean build, push or deployment occurred. Correct the common decoder boundary with paired tests, obtain bounded review and the controller-scheduled exact-candidate gate, then repeat cumulative acceptance review.
