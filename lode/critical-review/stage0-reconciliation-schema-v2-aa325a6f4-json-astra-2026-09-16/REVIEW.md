**REJECT `aa325a6f46d14539dd7cd93554e51e44ec1525d5`.** Duplicate JSON inside an embedded receipt is rejected by both audits, but `--write` still publishes or replaces the ledger. This violates the requested no-publication boundary for corrupt trusted input. A changed test helper also raises a new `NameError`. All 37 selected tests pass, and the corrected red and mutation counts reproduce; those checks omit the blocking write case.

Reviewed the immutable worktree `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against base `5c8879b3b147e7b3f1f7e0af93e0d196c27df756`, with corrected test-only red `c24635f5dcbe510dfefe300cf1180db1451e73f3`. Authority is the [previous bounded review](../stage0-reconciliation-schema-v2-5c8879b3b-checker-astra-2026-09-16/REVIEW.md), the no-compatibility direction, and this review's explicit no-create/no-overwrite requirement. The controller confirmed that this requirement includes duplicate-key receipt bytes. The five-file ACL contains only the schema, schema tests, checker, checker tests, and migration tool under `scripts/test/family/`. No candidate file was edited.

1. **High, blocking: receipt corruption does not stop ledger publication.** In [expected_document at line 1889](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/check_locked_surface_migration_ledger.py:1889), the new prepublication loop parses only the outer authority JSON. A receipt's JSON bytes remain encoded in its content record. The strict receipt reader in [_evidence_map at line 305](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:305) is reached by authority/audit validation. The [write branch at line 2181](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/check_locked_surface_migration_ledger.py:2181) returns before those validations.

   The independent reproducer starts from `runtime_authority_fixture()`. It prepends an earlier invalid `subject` or `actual_verdict` member to the real compile receipt's JSON. It asserts changed bytes and that ordinary `json.loads` would retain the original valid dictionary. It updates the receipt content metadata, authority digest, and exact scratch enrollment pins using the existing public fixture. No receipt, authority, catalog, audit, or admission decision is mocked. A wrapper records the real `os.replace` call and forwards it unchanged.

   For each of the two corrupt receipts, both audit CLIs return **1** with the exact duplicate-member diagnostic. `checker.main(["--repo", root, "--write"])` returns **0**, prints `migration ledger rows=1 (cabol=1)`, and has empty stderr in all three output states:

   | Scratch ledger before `--write` | Observed result, for each receipt |
   |---|---|
   | Existing canonical ledger | One real `os.replace`; inode changes. Bytes happen to remain equal. |
   | Absent ledger | A ledger is created. |
   | Existing valid JSON with a leading whitespace sentinel | The sentinel is removed; existing bytes are overwritten. |

   Thus an unchanged-byte assertion alone cannot prove that no replacement occurred. The six final reproductions and embedded raw authority/catalog/ledger bytes are preserved in `adjacent.json`; `adjacent.py` is the exact reproducer. The two audit statuses, write status, byte comparison, inode comparison, and replacement arguments are retained separately for each case.

   The permanent receipt test at [line 2067](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:2067) calls `public(candidate)` without `include_write=True`. The global duplicate-hook mutant therefore checks the audits for receipt corruption but cannot detect this write bypass. This is an incomplete requested publication boundary, not a successful audit admission on the candidate. The base used a permissive receipt parser; its lack of duplicate rejection does not excuse the missing new write boundary.

   Required correction: reject duplicate members in every trusted receipt consumed by this schema before publication. Propagate a structured failure and perform no create or replacement. Add paired valid/corrupt receipt tests for `--write`, including absent and existing output, and verify both status and output preservation. This need not require final semantic closure of otherwise valid Stage 0 records.

2. **Low: a retained graph helper now raises `NameError` before its public routes.** [Test lines 938–939](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:938) add:

   ```python
   if raw_target == "ledger":
       ledger_path.write_bytes(raw_edit(ledger_path.read_bytes()))
   ```

   Neither name is defined in `_public_constructor_graph_enrollment` or its nested `run(candidate)` function. They belong to the separate runtime enrollment helper. Directly calling the graph helper with `qualified_constructor_graph_fixture()` raises `NameError: name 'raw_target' is not defined` on the candidate.

   The identical call using all five exact-base files completes all seven routes: five empty error lists, both CLIs exit 0 with empty stderr, and an unchanged ledger. The stray insertion first appears in initial red `c282bfa1d135915ef908a8192321d4ed337868a9`, survives corrected red, and remains at the candidate. This is a new test-helper regression, not a pre-existing setup error. A complete source search finds no current test caller of this particular helper; the retained graph tests use other helpers, which explains why the 37-test selection stays green. Remove the accidental branch and exercise the restored helper's valid path. Evidence is `graph-base.py`, `graph-base.json`, and `adjacent.json`.

The remainder of the bounded implementation has the following verified behavior:

- **Singular/plural selection is unambiguous.** `check_reconciliation_fields` rejects simultaneous field presence regardless of values. `reconciliation_records` stops before selection, and `reconciliation_row` scopes an already-checked plural record without retaining the plural container. The enrolled matrix rejects both-valid, empty, null, list/object/scalar, and foreign-authority competitors. Singular and plural positives pass. Retained tests also pass with multiple authorities and mixed shared/owned rows. The final unresolved-dependency diagnostic survives competing fields. No alternate row alias fallback was added.
- **Standalone outcomes check the occurrence identity inventory before obligation selection.** The current `_ids` guard rejects equal and conflicting duplicates in either order, missing/empty/non-string IDs, and malformed records. The valid standalone control and enrolled controls pass. Invalid inventory returns structured strings instead of selecting an occurrence through `_records`.
- **All nine scoped external JSON read sites use the duplicate-member hook.** Independently enumerated sites are receipt content, catalog content, both authority loaders, both preflight readers, the new authority syntax read in `expected_document`, the shared ledger read used by audit/write, and migration input. The hook checks decoded object member names before constructing that object's dictionary. Equal, conflicting, nested, and escaped-equivalent member names are rejected. There are five unchanged internal `json.loads(json.dumps(...))` copies. Nine read sites do not imply that every publication path reaches all nine; finding 1 is that distinction.
- **The tested catalog and outer JSON publication guards work.** Raw ledger `rows` and nested `reconciliation` duplicates; authority `schema`/`occurrences`; catalog `schema`/`entries`; and preflight census/controller duplicates produce structured CLI failures and preserve the tested existing ledger. Malformed catalog schema requirements stop derivation. Four additional direct probes confirm `ExpectedDocumentError` with a nonempty list of string diagnostics for null, unsupported, list, and object `required_reconciliation_schema` values. This does not extend that typed-error claim to every unrelated preflight or filesystem failure.
- **Migration rejects corrupt input before output writes.** Its valid input control succeeds. Duplicate `schema` and `authority_id` cases return the duplicate-member diagnostic without a traceback, preserving either absent output or an existing sentinel in all four cases. This verifies input-rejection atomicity, not crash or filesystem-failure atomicity of a successful migration write.

Independent verification used focused subprocesses with **65-second wall-clock limits**; individual fixture Git and migration subprocesses also retain their existing 30-second limits. No full gate ran.

| Check | Independent outcome |
|---|---|
| Copied, inspected `capture-public.py` | 7 tests pass; 19 enrollments, 33 calls, 231 seven-route results, 24 write calls, 52 expected-document derivations, 33 byte-unchanged ledgers |
| Exact retained checker selection | 6 tests pass |
| Exact retained fixture/derivation selection | 9 tests pass |
| Exact retained shape/canonical selection | 10 tests pass |
| Exact retained constructor/source selection | 5 tests pass |
| Corrected-red tests against exact-base production | 142 schema failures + 22 checker failures; zero errors; no missing-catalog setup failure |
| Independently regenerated 24 mutants | 170 intended failures; zero errors; every count matches the owner |
| `adjacent.py`, final expanded run | Six receipt write bypasses reproduced; candidate graph helper raises `NameError` |
| `graph-base.py` | All seven exact-base graph routes pass; ledger unchanged |
| `typed.py` | All four direct catalog-error probes raise structured `ExpectedDocumentError` |

The five green selections contain **37 distinct test methods**. The public count includes dictionary routes that cannot observe raw duplicate members introduced only in files; its negative assertions correctly select the applicable file readers. It is not 231 independent raw-ingestion tests. The receipt tests exercise all seven audit routes but omit the write route, as above.

The red files were reconstructed with `git show` from corrected red and exact base, then compared byte-for-byte with the owner's `corrected-red-final/` files. The original initial-red evidence is not used as complete proof: its five no-op substitutions were disclosed by the owner. Corrected raw-byte constructors assert changed bytes before production, and nested/escaped controls preserve the intended ordinary last-member-wins dictionary. The independent corrected-red run has the advertised 164 failures and zero errors. Failure indexes are preserved for inspection.

All 72 production files in the 24 independently generated mutation directories match the owner's corresponding files. The owner's copied test files predate two final test changes: the approved stale trusted-stage diagnostic update and an added `assertIn(caller, functions)` guard. The independent run uses the exact candidate tests; the same 170 failures and zero errors result. Nine individual reader restorations and ten selector/context restorations use source invariants, not nineteen demonstrated runtime admissions. The broader guard removals produce the recorded behavioral failures; both audit CLI assertions are sensitive to duplicate/container guard removal. These counts establish the tested assertions' sensitivity and do not establish complete publication coverage.

No test method was removed: schema methods increase from 117 to 124 and checker methods from 51 to 55. Twelve principal fixture builders are AST-identical to base. Existing schema test method edits are the exact-catalog derivation substitution and the approved stale stage diagnostic correction. The unrelated helper regression is separately identified above. The old malformed-stage expectation has not been weakened to arbitrary failure.

The external-reader audit also confirms unchanged readers outside this ACL: `check_phase8_action_ledger.py` reads its action ledger and preflight; `check_locked_surface_write_acl.py` reads its policy; `generate_cardalog_consumer_occurrences.py` reads a report. Existing coverage/sample-parity readers have their own strict hooks. This is not whole-repository JSON acceptance. The new helper's verified property is duplicate-member rejection; it does not establish a complete RFC 8259/nonfinite-number policy. No compatibility exception or cumulative schema-v2 approval is granted.

Exact evidence locations:

```text
Owner evidence, read without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-json-ambiguity-sm8mmn8r

Independent collectors, frozen base/red files, raw captures, logs,
exact argv/cwd/timeout/exit receipts, mutants, and integrity records:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-aa3-review-xqx424j9
```

The exact green argv are recorded in `public-command.json`, `focused.json`, and `focused-{0,1,2,3}-command.json`. Red argv/results are in `red-{schema,checker}-command.json`; mutation argv/results are in `sensitivity.json` and each mutation directory's `command.json`. The direct reproducer commands were:

```sh
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-aa3-review-xqx424j9/adjacent.py
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-aa3-review-xqx424j9/graph-base.py
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-aa3-review-xqx424j9/typed.py
```

Each ran through the preserved `run.py` timeout wrapper from the candidate cwd. Collectors that report observed defects exit 0 after saving observations; their exit is not candidate acceptance.

Integrity matches the owner's frozen receipt:

```text
Candidate HEAD: aa325a6f46d14539dd7cd93554e51e44ec1525d5
Candidate tree: 65940c753dbfbb7e7043cd79de8f549de426dd11
Schema SHA-256: 5d87fd6fa8a3b9cf40b9d746b142a84e329eaf66ee6b92a4ea9dc32904701012
Schema tests: 2ccbdaafd6ca9b8f64966c8e50c1a47675099e18ba0f95578424bf9d184bbddb
Checker: 576ca915eabd7955508bb1845b7c2f1e9ed28700b737f9324d24f2d5e74269e0
Checker tests: 3fb1a9365544e9f8c47de2a0ec762c9e0c2ea802fbe419810230587e6db1ee21
Migration tool: 04aa3930cd520f8a46173816ed86fa5b9d07330382acd1e6c9a967b885127277
Candidate ledger: e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Protected controller ledger: 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Both ancestry checks, exact five-file ACL, test-only red scope, and `git diff --check` pass. The candidate HEAD/tree and clean status are unchanged. The already-modified controller ledger remains byte-identical. Only this report is written and committed in the controller. No full gate, integration, push, deployment, language acceptance, Stage 0 advancement, or cumulative approval occurred. The next useful check is the corrected receipt `--write` positive/negative matrix and restored graph-helper control on a new immutable candidate, followed by independent review.
