**ACCEPT `a1a2141fccd573affca17491cc453313a234ed35` for the bounded receipt-publication correction. Cumulative approval remains blocked.** The correction propagates returned trusted-loader errors before ledger publication, fixes the graph helper, and passes all 43 selected methods. An adjacent malformed-language case still raises an uncaught exception; it requires a separate structured-error correction before cumulative acceptance.

Reviewed the immutable worktree `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against exact base `aa325a6f46d14539dd7cd93554e51e44ec1525d5`, with test-only red `a8fee2b555669c30137d201425fad72b76ca75d6`. Authority is the [preceding rejection](../stage0-reconciliation-schema-v2-aa325a6f4-json-astra-2026-09-16/REVIEW.md). The controller explicitly limited this verdict to propagation of returned loader errors and required the adjacent exception to remain a cumulative block. No candidate file was edited.

The production change is confined to [expected_document at line 1891](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/check_locked_surface_migration_ledger.py:1891). After catalog validation and strict outer authority parsing, it obtains the complete `_catalog_v2_requirements` error list. When the catalog requires the accepted v1 adapter, it appends the existing `_load_occurrence_authority` error list. Any returned errors raise `ExpectedDocumentError` before census construction, evidence merging, temporary output creation, or `os.replace`. There is no diagnostic filtering, broad exception catch, loader replacement, or fallback derivation. Final outcome closure remains separate; valid unobserved graph controls can still write.

The independently captured new matrix has 30 runtime enrollments and one direct graph enrollment. Its 217 results are seven named audit/validation routes per enrollment, not 217 independent ingestion tests. There are 30 runtime derivations and 30 runtime write calls: three valid writes and 27 protected refusals.

- Both duplicate receipt members, `subject` and `actual_verdict`, reject in each of the three output states: absent, existing valid ledger, and existing valid ledger with leading whitespace. All six cases raise typed derivation errors and return ordinary nonzero write status with the duplicate-member diagnostic. No real replacement occurs. Absence, bytes, and inode identity remain unchanged.
- Malformed JSON, a nonobject payload, a wrong payload, receipt hash drift, authority schema/source-report drift, and an unsupported catalog requirement also refuse before publication in all three states. The tests check lists of string diagnostics, integer CLI statuses, and absence of exception placeholders or tracebacks.
- The valid receipt control derives successfully and performs one real replacement per write. The legacy control adds nine writes: three successes and six refusals for registry and source-report drift. These negative writes preserve bytes and inode identity and make no replacement call.

The replacement observer forwards to the real `os.replace`; it does not suppress publication. The independent same-byte mutant inserts a real replacement before the correct typed refusal. It retains correct diagnostics, refusal status, and output bytes. The tests nevertheless produce 30 failures: ten direct-derivation replacement failures, ten write replacement failures, and ten inode-preservation failures. Thus the new protection does not depend on changed bytes alone.

The graph repair removes the undefined `raw_target`/`raw_edit` branch from [_public_constructor_graph_enrollment](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:938). Independent direct calls using the frozen candidate complete all seven routes: five empty error lists, both audit CLIs returning 0 with empty stderr, and unchanged ledger bytes. The same direct call using all five exact aa3 base files reproduces `NameError: name 'raw_target' is not defined`. The preceding pre-regression base `5c8879b3b147e7b3f1f7e0af93e0d196c27df756` completes all seven routes with the same successful results as the candidate. The permanent new test and the restored-branch mutant independently detect the regression.

The fixture changes do not admit corrupt authority bytes through a clean substitute. Runtime tests derive census shape from the valid enrolled authority before writing the corrupt candidate, then update only candidate enrollment pins. The loaders and CLI read the actual candidate files. The graph [_fixture_census_document helper](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:7915) constructs a separate valid authority with no occurrence claims and asserts exact equality with production `expected_document`. It then substitutes the candidate catalog metadata into the expected census shape. There is no catch that could turn a failed production derivation into success.

An additional trace of the namespaced-graph and canonical-argument tests records 18 census-helper calls. In every call, candidate authority and catalog files are absent both before and after the helper; one real production derivation uses the clean baseline, and the returned document contains the candidate pins. The production-equality assertion executes each time. Candidate files are written afterwards and undergo the normal public validations. The added graph write checks require ordinary refusal, no replacement, and byte/inode preservation when the loader reports graph errors. Existing semantic diagnostic and source/span assertions remain intact.

**Required cumulative follow-up: malformed `languages` elements are not structured errors.** At [_load_catalog_authority line 879](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/check_locked_surface_migration_ledger.py:879), the comparison calls `set(catalog_languages)` and `set(authority_languages)` after checking only that the containers are lists. Setting either the authority's `languages` or its catalog entry's `languages` to `[{}]` passes the relevant outer JSON/catalog shape reads but raises `TypeError: unhashable type: 'dict'` in that comparison.

The independent reproducer creates its own temporary Git source census from `runtime_authority_fixture`, enrolls exact authority/catalog bytes and hashes, and first verifies clean production loader, derivation, and write controls. It does not use the modified runtime or graph enrollment helpers and does not mock validation or admission. Each malformed-language case is run with absent, existing, and whitespace output. On the candidate:

- `_catalog_v2_requirements` raises the `TypeError` instead of returning diagnostic strings.
- `expected_document` propagates it instead of raising `ExpectedDocumentError`.
- `main(["--repo", root, "--write"])` propagates it instead of returning an integer. It emits no structured stderr diagnostic.
- All six cases make zero replacement calls and preserve all non-Git files, ledger existence, bytes, and inode identity.

Exact-base provenance is established with all five files reconstructed through `git show`. The aa3 loader raises the same exception; its function is AST-identical to the candidate. Aa3 `expected_document` bypasses the loader and derives successfully, and aa3 `--write` returns 0 and publishes in all six cases. The candidate therefore closes the publication path but exposes the existing loader exception on derivation/write. This is neither a candidate publication bypass nor a missing-catalog setup failure. It is a cumulative structured-error defect: malformed trusted JSON must not raise from public API or CLI routes. Add paired controls for malformed language elements and verify all affected public routes, typed derivation failure, ordinary CLI refusal, and output preservation before cumulative approval. This review does not authorize or implement that separate correction.

The same independent temporary enrollment covers 51 adjacent case/state combinations: three valid writes, 42 typed protected refusals, and the six malformed-language exceptions above. The protected cases include outer authority array/null/malformed/invalid-UTF-8 bytes, noncanonical/invalid-UTF-8/scalar receipt bytes, duplicates in each of the fixture's two receipts, invalid base64, receipt byte-count drift, semantic-registry drift, unsupported catalog requirements, and a catalog authority hash mismatch. Every returned loader error tested reaches a typed derivation failure and ordinary write refusal, with no file change or replacement. Raw authority, catalog, and pre-write ledger bytes are retained with the results.

All checks are bounded focused checks; no full gate ran. Each independent test/probe subprocess has a 65-second wall-clock limit. Fixture Git subprocesses use 30-second limits; the retained migration checks also keep their existing bounds. Exact argv, cwd, timeout, exit, duration, and logs are preserved.

| Check | Independent outcome |
|---|---|
| Eight frozen green selections | 43 distinct test methods pass; zero failures/errors |
| New public capture | 30 runtime calls, one graph call, 217 seven-route results; 27 typed protected write refusals and three successful writes |
| Exact test-only red against aa3 production | 75 receipt failures + 27 other loader failures; zero errors in those tests |
| Exact graph red | One expected `NameError` |
| Final legacy test against aa3 production | One assertion failure |
| Remove returned-loader-error gate | 102 failures, zero errors |
| Discard v2 loader errors | 102 failures, zero errors |
| Discard legacy loader errors | One failure, zero errors |
| Restore accidental graph branch | One expected `NameError` |
| Replace identical output before refusal | 30 failures, zero errors; no byte-change failure |
| Direct graph calls | aa3 reproduces regression; pre-regression base and candidate pass all seven routes |
| Census setup trace | Two retained methods pass; 18 clean production derivations before candidate file publication |
| Adjacent enrollment | 42 typed protected refusals, three valid writes, six preserved-output malformed-language exceptions |

The red files were reconstructed from the exact supplied red commit and exact base production. The later legacy test uses final tests against exact base production; it is not claimed to exist in the earlier red commit. All five independently regenerated sensitivity cases reproduce the owner's counts. All 25 generated mutation-directory files match the owner's files byte-for-byte. The legacy mutant stops at the first failed derivation assertion; its single failure does not represent six independently reached mutant write assertions. The other counts are assertion/subtest failures, not distinct bugs.

The exact delta is three files within the five-file ACL: checker, checker tests, and schema tests. The schema and migration tool are byte-identical to aa3. No test method is removed; schema methods increase from 124 to 127, and checker methods from 55 to 56. The sole edited existing test method changes namespaced-graph setup ordering and census construction. Its existing semantic assertions remain. In production, only `expected_document` changes. Ancestry, test-only red scope, and `git diff --check aa325a6f46d14539dd7cd93554e51e44ec1525d5 HEAD` pass.

Evidence:

```text
Owner evidence, inspected without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-receipt-publication-kvwkx02r

Independent frozen base/red/candidate files, collectors, logs, raw captures,
mutation directories, commands, and integrity records:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-a1a-review-yk8ulxk4
```

Green commands are `green-{0,1,2,3,4,5,6,7}-command.json`; selection and ACL evidence is `scope.json`. Public results are `final-public-capture.json` and `final-public-summary.json`. Red commands/logs are `red-*-command.json` and `red-*.log`. Sensitivities are `sensitivity.json` and each mutation directory's `command.json`/`result.log`. Direct graph evidence is `graph-{base,prior-base,candidate}.json`; census traces are `setup-capture.json`; adjacent results are `adjacent-family.json` and `adjacent-base.json`. The collectors are `capture-public.py`, `capture-setup.py`, `graph-direct.py`, and `adjacent.py`; `run.py` supplies the 65-second wrapper. The observation collectors can exit 0 while reporting a caught defect, so their process status alone is not acceptance.

Integrity is unchanged from the start and matches the owner's frozen receipt:

```text
Candidate HEAD: a1a2141fccd573affca17491cc453313a234ed35
Candidate tree: 0a9ff387a0dfc1a40391e674128a780c662c00c4
Schema SHA-256: 5d87fd6fa8a3b9cf40b9d746b142a84e329eaf66ee6b92a4ea9dc32904701012
Schema tests: 68f812375eb72bd9195d910e86670521c1a4b9f2dc538f25cd337a0ff2411a19
Checker: f666fb92887654156c6c7db3b9be780752b349ead43a6477d6c29b7df3eae59b
Checker tests: 0603e61806477682d41608fab133873ec380a925e0a357cf0453eacab31261d3
Migration tool: 04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277
Candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Protected controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Candidate HEAD/tree/status and both protected ledger hashes/inodes remain unchanged. Only this report is written and committed in the controller. No full gate, integration, push, deployment, language acceptance, Stage 0 advancement, or cumulative approval occurred. The smallest next useful check is the separate malformed-language structured-error correction and its paired public-route controls, followed by review; the receipt correction itself is accepted within the stated boundary.
