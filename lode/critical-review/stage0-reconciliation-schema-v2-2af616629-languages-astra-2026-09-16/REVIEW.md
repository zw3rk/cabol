**ACCEPT `2af6166296348293c6d2d18537cadc109bd32dee` for the bounded languages/metadata correction.** The malformed-language exception identified in the [preceding review](../stage0-reconciliation-schema-v2-a1a2141fc-receipt-astra-2026-09-16/REVIEW.md) is resolved. All 52 focused methods pass. Independent red, mutation, public-route, and exact-base checks reproduce the stated results. This closes that specific cumulative blocker; it does not grant cumulative schema-v2 approval.

Reviewed the immutable worktree `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against exact base `a1a2141fccd573affca17491cc453313a234ed35`, with test-only red `c467ab17b196d9d2aae4c7a95e11c006fd3e198d`. Scope is the requested metadata correction and its retained boundaries. No candidate file was edited, and no full gate ran.

The shared [validate_languages helper](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:170) checks the list container, nonempty list, and every nonempty string element before constructing a set. It rejects duplicate strings after safe set construction. It does not stringify, trim, deduplicate, or otherwise rewrite submitted language values. Both `validate_authority` and `validate_catalog` use it. Authority validation substitutes an empty local working list after recording an error so later sink and occurrence diagnostics remain reachable. Invalid authority languages never become an accepted record.

The checker validates both language lists before comparing their sets. Valid lists with reversed order are accepted; unequal sets reject with `metadata languages differ`. [_load_trusted_authority_catalog](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/check_locked_surface_migration_ledger.py:841) now returns no usable catalog on any returned catalog error and preserves the complete error list. This protects all five checker call sites from iterating malformed catalog entries. `expected_document` raises `ExpectedDocumentError` before following catalog paths or preparing output. The public CLIs retain ordinary integer failure status and string diagnostics.

The catalog ID set receives only validated nonempty strings. The public authority lookup rejects null, boolean, integer, float, empty-string, list, and object lookup keys before lookup. Admitted IDs are used directly for the final trusted lookup and the authority/entry maps. No coercion remains in these corrected ID operations. Catalog path, hash, schema, census, source-report, and reconciliation-schema fields retain their string guards; reconciliation-schema membership uses the existing `_member` type guard. The catalog rejection gate prevents invalid values reaching path operations, entry iteration, and metadata collection. Malformed authority metadata produces record-specific mismatch diagnostics against the admitted catalog entry.

Independent public capture contains **168 temporary enrollments and 2,016 named results**: the existing seven routes plus five metadata routes per enrollment. These are repeated API/CLI observations of 168 inputs, not 2,016 independent loaders. The routes are direct authority/catalog validation, catalog loading, authority loading, catalog requirements, schema document audits in both modes, checker validation, checker document audits in both modes, and both audit CLI modes. Each enrollment also invokes `expected_document` and `--write`.

- The language matrix covers null, both booleans, integer, float, string, object, and empty-list containers; object, list, null, both booleans, integer, float, and empty-string elements; duplicates; and mixed valid/malformed elements. Authority and catalog cases each use absent, existing canonical, and leading-whitespace output states.
- Catalog adjacency covers malformed entries containers and list/object values for `authority_id`, `path`, `sha256`, `schema`, `census_commit`, `source_report_sha256`, and `required_reconciliation_schema`. Authority adjacency covers list/object identity, schema, census, and source-report metadata. The later sink-identity and duplicate-authority diagnostics survive the malformed-language continuation cases.
- All 168 audit observations preserve ledger bytes and inode identity. There are **five valid writes and 163 typed derivation failures with ordinary nonzero write refusals**. Every refusal preserves absence or prior bytes and inode and makes zero replacement calls. Successful writes each make one real replacement. The observer wraps and forwards to real `os.replace`.
- The five write controls include one and multiple valid names and reversed catalog order. A well-typed unequal set rejects. The separate lookup test uses a real, valid, pinned catalog, verifies the clean loader first, and checks the ordinary unknown-string diagnostic as well as malformed keys.

The capture retains actual authority/catalog bytes and pre-write ledger bytes. Independently recomputed registry fingerprints confirm that hosts, sources, occurrences, products, producers, product proofs, and receipt evidence each have exactly one unchanged value across all 168 metadata enrollments. The fingerprint sets also match the owner's capture using its sorted-JSON encoding. No source or consumer claim changes are hidden in these metadata probes.

The fixture setup does not use corrupt metadata to derive its own expected shape. It derives from the clean enrolled authority before publishing the candidate, then updates candidate enrollment pins and catalog-language metadata in the expected document. Actual loaders and CLIs read the candidate bytes. An additional independent trace of the two element-matrix methods records **62 clean production derivations**: initial setup plus 30 candidates for each method. Every traced catalog and authority validates, every catalog authority hash matches the actual bytes, and derivation changes neither file. All 60 malformed candidates then reach their public checks. The trace passes both methods. No validation or admission result is replaced by a mock; the exception observer preserves unstructured failures as failing assertions rather than converting them to successful diagnostics.

Exact-base reproduction uses the preceding review's independent `adjacent.py`, copied byte-for-byte and run against five files reconstructed with `git show` from each exact commit. It does not use the changed enrollment helper. With `languages=[{}]` in either authority or catalog and all three output states, the base has **six `TypeError` failures** in the catalog requirements, derivation, and write paths. The candidate has **six typed protected refusals**. Both versions pass three valid write controls. The candidate preserves every non-Git fixture file on all six refusals. These observation collectors exit 0 even when they record an exception, so the report relies on their saved results, not their process status alone.

The exact test-only red yields **1,280 assertion/subtest failures and zero unittest errors**. Its production files are byte-identical to the exact base. Counts are 288 authority-container, 264 catalog-container, 360 authority-element, 330 catalog-element, one continuation, 30 adjacent-catalog, and seven lookup failures. The adjacent-authority controls already pass at the base and are not claimed as new defects. The preliminary mocked lookup run is excluded; the independent run uses the real-catalog test from the supplied red commit. Initial valid fixture derivation succeeds, so these failures are not missing-catalog or setup failures.

All 13 sensitivity mutants were independently regenerated from final candidate files in isolated temporary directories. Every mutation's production files match the owner's bytes. Eleven owner mutant test copies predate only the final two-line valid-set mismatch control; the independent run uses the final candidate tests throughout. Counts still match exactly:

| Mutant | Assertion failures | Test errors |
|---|---:|---:|
| Remove language shape guard | 585 | 0 |
| Remove language uniqueness guard | 69 | 0 |
| Remove authority language validation | 90 | 0 |
| Remove catalog language validation | 60 | 0 |
| Remove loader set-comparison preconditions | 81 | 0 |
| Continue consuming invalid catalogs | 30 | 0 |
| Remove lookup-key guard | 7 | 0 |
| Restore catalog ID coercion | 1 | 0 |
| Restore trusted lookup coercion | 1 | 0 |
| Restore authority-map coercion | 1 | 0 |
| Restore entry-map coercion | 1 | 0 |
| Remove valid language-set comparison | 9 | 0 |
| Replace identical output before refusal | 24 | 0 |
| **Total** | **959** | **0** |

These are assertion counts, not distinct bugs. The four coercion-restoration mutants exercise the explicit AST invariant; they do not demonstrate four runtime admissions, since their inputs have already passed string guards. Shape, uniqueness, and unchecked comparison mutants also fail audit CLI and write assertions. The identical-output mutant performs a real replacement before the correct refusal. Its 24 reported failures are the first audit-inode assertion for each container/state enrollment, so they are not separately reached write assertions. The helper executes and captures the routes before asserting; the green matrix independently checks zero replacements and byte/inode preservation for derivation and write.

Residual conversion audit: `validate_authority` and standalone reconciliation auditing retain their pre-existing local namespace stringification. Submitted reconciliation mappings also retain string conversions; `audit_reconciliation` checks the submitted authority ID against the trusted ID. These are unchanged by this correction. The malformed authority-ID controls return structured errors, and the corrected catalog/lookup paths do not admit malformed IDs. Generated census row IDs retain a conversion after `_stable_string`; census set insertion is guarded by a nonempty string check. Preflight extraction, legacy v1 record handling, and separate product authority formats are unchanged. This review does not claim removal of all coercions or a whole-repository malformed-JSON audit.

The bounded delta is four files within the five-file ACL. The migration tool is byte-identical to base. The cumulative delta from `6a7a180681c753c20078cd24215f36893d1d6674` remains exactly the five allowed files. No test method is removed or edited: schema methods increase from 127 to 134, and checker methods from 56 to 58. The changed existing fixture helper is `_public_runtime_enrollment`; retained constructor helpers are unchanged. Both ancestry checks and bounded, red, and cumulative `git diff --check` pass.

Independent verification ran sequentially with a **65-second wall-clock limit per focused subprocess**. Fixture Git calls retain their 30-second bounds. All nine new methods and 43 retained methods pass, 52 distinct methods total. Retained checks include receipt publication, graph enrollment, strict JSON reads, exclusive reconciliation selection, stage inventories, canonical fields, source/product resolution, and the legacy loader boundary. The separate setup trace reruns two of those methods solely to inspect clean derivation; it does not inflate the distinct-method count. The full Make targets were excluded by the review's explicit focused-only scope.

Evidence locations:

```text
Owner evidence, inspected without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-languages-metadata-dybvrini

Independent exact base/red/candidate files, collectors, mutations,
raw captures, commands, logs, scope, and integrity records:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2af-review-x9l25js_
```

Exact executed driver commands, from the candidate cwd:

```sh
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2af-review-x9l25js_/run-all.py
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2af-review-x9l25js_/run-focused.py setup-probe python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2af-review-x9l25js_/setup-probe.py
```

`planned-commands.json` and each `*-command.json` preserve exact child argv, cwd, timeout, duration, exit, and failure/error counts. `final-public-capture.json` contains all raw public results; `independent-public-summary.json` checks their types and preservation properties. `verification-summary.json` records the exact 52-method selection and red/mutation counts. `adjacent-{base,candidate}.json` and `exact-repro-summary.json` contain exact-base evidence. `setup-probe.json`, `scope.json`, `acl-ancestry.json`, `residual-conversions.json`, `metadata-fixture-source-integrity.json`, and `mutant-test-deltas.json` preserve the remaining audits. `initial-integrity.json` equals `final-integrity.json`.

Verified integrity:

```text
Candidate HEAD: 2af6166296348293c6d2d18537cadc109bd32dee
Candidate tree: 0f7048f6b0ed83af1b3dc7f295f1b1370f4783da
Schema SHA-256: 47427fc24ffb6420e3f66506956df2bccb77e28d922b35f56ec0b036e8100c96
Schema tests: 6bdef4e0015829cb989e048cdde00d1fe307ae3ae2a36b979559eb7df6bebd0d
Checker: d63c5a217b9bab9796285e0f5d9493e329ca040f499533150ba7aee18e73916b
Checker tests: 9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e
Migration tool: 04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277
Candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Candidate ledger inode: 235623338
Controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
Controller ledger inode: 233350408
```

Candidate HEAD/tree/status and both protected ledgers remain unchanged. Only this report is written and committed in the controller. No integration, push, deployment, language acceptance, Stage 0 advancement, or cumulative approval occurred. No further code correction is required by this bounded review; the next useful step is the controller's separate cumulative schema-v2 assessment under its existing approval limits.
