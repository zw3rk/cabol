**REJECT for rerunning the full gate.** The production integer correction works in the bounded probes, but the changed test helper breaks an existing duplicate-member regression test. Correct that helper without weakening the test, then obtain fresh bounded review before scheduling the complete gate.

Reviewed on 2026-09-16: exact candidate `ec1079daca2278ef838d25bcd92506ada5f05747`, tree `4decfd20a565cc18a08cd3146d55e01477105f12`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The review covers the narrow `0229f03b0..ec1079daca` delta and retained six-file package binding. Applicable project instructions, the active locked five-language migration goal, the [prior cumulative rejection](../stage0-reconciliation-schema-v2-0229f03b0-cumulative-astra-2026-09-16/REVIEW.md), and its [full-gate receipt](../stage0-reconciliation-schema-v2-0229f03b0-full-gate-2026-09-16/GATE-RESULT.md) establish the boundary. The candidate and controller `CLAUDE.md` bytes agree. No applicable `CONTEXT.md` was found on these working paths. Candidate files were not edited.

1. **P2 — catch the strict reader's duplicate-member exception in the fixture setup without hiding the actual public refusal.** At `scripts/test/family/test_locked_surface_occurrence_schema.py:8758`, `_public_runtime_enrollment.run` now uses `schema.loads_json` to obtain catalog metadata. Its handler catches `UnicodeDecodeError` and `json.JSONDecodeError`, but `schema.DuplicateJsonMember` derives directly from `ValueError`. The retained `test_duplicate_json_public_load_boundaries_refuse_exact_bytes` reaches its `catalog-entries` case and raises `DuplicateJsonMember: duplicate JSON object member 'entries'` before it can check the public reader results. The remaining catalog/preflight cases in that loop do not execute.

   This is a new, reproduced regression in the submitted delta, not an inference from the old receipt. The same test passes against a byte-for-byte four-file export of `0229f03b0` and fails against a byte-for-byte export of `ec1079daca`. Each export contains the test module, shared schema, checker and migration CLI, all obtained with `git show`; no exported code was patched. The base runs one test in **3.355 seconds**, exit **0**, `OK`. The candidate runs one test in **3.161 seconds**, exit **1**, `FAILED (errors=1)`. The exact candidate worktree also fails this test within the six-test focused run below.

   Required correction: handle the known strict-reader duplicate-member failure in this fixture metadata preparation, while preserving the malformed raw catalog for the production readers. Do not remove the catalog cases, relax their diagnostic/ordinary-return assertions, restore permissive production parsing, or broadly catch arbitrary fixture errors. This finding concerns test setup; the review does not claim production duplicate-member admission.

The production change is narrowly scoped: `_parse_integer` calls `int(value)` and converts only its `ValueError` into `json.JSONDecodeError`; `loads_json` registers it as `parse_int`. Python 3.12.10 retains its 4,300-digit conversion limit. No limit is disabled, integer is coerced to string/float, digit is truncated, or fallback/compatibility/legacy route is added. The other production package files are byte-identical to the prior gate candidate. The new `{}` value exists only in fixture metadata preparation after a recognized parse failure; raw invalid input is still passed to the public readers. Its incomplete exception tuple is the finding above.

Independent raw-byte probes adapt the prior review's reproducer and use a committed scratch source enrollment at `src/cabol.ml`. The checker copy changes only the two fixture paths and their two SHA-256 constants. The shared schema is copied byte-for-byte. No validator, authority admission, expected-document builder, Git operation or publication function is replaced. Exactly one top-level `review_integer` member is added to ledger, catalog, authority or preflight bytes. Trusted fixture hashes and ledger metadata are updated where required.

| Input | 4,000 digits, all three commands | 5,000 digits, all three commands |
|---|---|---|
| Ledger | Exit 0 | Exit 1; structured invalid migration ledger input / invalid JSON integer |
| Catalog | Exit 0 | Exit 1; trusted occurrence authority catalog is not valid JSON |
| Authority | Exit 0 | Exit 1; trusted catalog authority / invalid JSON integer |
| Preflight | Exit 0 | Exit 1; census source bytes are unavailable |

The commands are actual `--stage0-audit`, `--audit`, and `--write` subprocesses. Every rejected command has empty stdout, ordinary exit status 1, and no product `Traceback` or `EXCEPTION`. Each refusal is repeated with identical inputs and gives byte-identical stdout/stderr and the same status. All rejected existing outputs retain exact SHA-256, byte count, inode and nanosecond mtime. For catalog, authority and preflight failures, all three commands are also checked with an absent output, which remains absent. Valid audits preserve the ledger; valid writes replace it as expected. The complete collector records **33 primary observations: 12 valid controls and 21 refusals**, plus **21 identical refusal repeats**. The ledger/catalog/authority subset requested for this correction accounts for 24 primary observations. No subprocess times out.

Two initial collector attempts stopped on reviewer diagnostic assertions that were too specific: catalog intentionally emits its established generic invalid-JSON diagnostic, and preflight emits its established source-unavailable diagnostic. Those observations were structured product refusals, not product failures. Both partial collectors/results are preserved. The corrected collector checks the actual existing per-reader contracts, reruns the complete matrix, and exits 0. No candidate test or implementation was changed to make these probes pass.

Adjacent numeric boundaries remain consistent. Eleven direct controls include signed 4,000-digit integers, ordinary finite floats, large finite exponents and underflowing decimal/exponent forms. Eight refusals include signed 5,000-digit integers, NaN, positive/negative Infinity, and overflowing exponents. They raise `json.JSONDecodeError`; strict canonical serialization still rejects all three non-finite float values. `_parse_finite_float` retains its finite-value check, `_reject_nonfinite` retains its JSON exception, receipt parsing catches the same JSON error, and migration CLI input uses the shared decoder. Three independent migration CLI cases confirm a 4,000-digit control succeeds and 5,000-digit input returns its normal exit 2 while preserving an existing output's bytes/inode/mtime or leaving an absent output absent. No permissive production route was introduced by the correction. The retained no-fallback regression test passes.

Focused verification from the candidate worktree:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_oversized_json_integers_are_structured_on_public_readers \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries \
  OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes \
  OccurrenceSchemaV2Test.test_duplicate_json_receipts_return_structured_errors \
  OccurrenceSchemaV2Test.test_duplicate_json_migration_input_never_publishes \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks
```

**Exit 1; six tests in 29.568 seconds; five passed and one errored**, as described above. The independent collector command was `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 python3 -B /tmp/schema-ec1079-large-integers.py` (exit 0, 20-second child bounds). The exported base/candidate test commands used `timeout --kill-after=5s 60 python3 -B <export>/scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes`. Adjacent checks used a 45-second outer bound and 10-second migration child bounds. No complete occurrence gate, Dune/Lean build or dependency installation was run.

Package qualification remains separate from this bounded finding. `0229f03b0e3c4ec8e11ad5a59c61a002a4827b86` is the exact parent; its tree is `e0fd39b71cc724e4153976885c260a7739f0a20d`. The prior gate receipt's six hashes match that parent's Git blobs, and both ledger hashes match the retained real files. Its successful **61 migration tests / 141 occurrence tests**, in **9.876 / 448.398 seconds**, qualify the parent, not the new candidate. Current AST inventory is **61 / 142**. The narrow delta contains two files, 78 insertions and one deletion; the cumulative package still contains exactly six paths. The cumulative base `6a7a180681c753c20078cd24215f36893d1d6674`, `e69a2e01`, `185808340` and `0229f03b0` are ancestors. Narrow and cumulative `git diff --check` pass. Each candidate working file matches its exact Git blob. Candidate status is clean before and after; all six package files and both real ledgers preserve bytes, hash, inode and nanosecond mtime.

Current package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
8e186a96e4974abe936c5ace79f84527d7495e32a6e3925efe367de9c8601370  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
c162757e72f6c574d1b8918577cf22ed6e8e8202ee490610a7db6a658fc4bf33  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers remain unchanged:

- `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`: SHA-256 `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`, 10,818,856 bytes, inode `235623338`, mtime_ns `1789419258054154698`.
- `/Users/angerman/Projects/zw3rk/cabol/lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`: SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`.

Evidence is retained outside both worktrees at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ec1079-review-6dnykly3`. It includes exact exported base/candidate tests and their command/results, the independent collector, its raw input bytes and observations, scratch Git repositories, adjacent-boundary observations, before/after identity snapshots, and prior gate binding. Key evidence hashes:

```text
b2ed95275b18553a046fb3dbbbb8e68fcd71355841630a58565b24eef07da653  large-integers.py
165dd58395200a376a8dd772d511c9c489a617940d7202fce363f1f53f67e0ad  integer-results.json
158169bdffb7e24d805f588601d27a73b06668c1ea2d77465d87dd1171e95d16  0229f03-duplicate-test.json
b52a140342af4e0019905d617c2f044fc5dd288ec3df2a301cbd3ea5051ff3c4  ec1079d-duplicate-test.json
5f142b35eea7be25ea1efc23cde16297bf77a705e590dde8c97c8e86f4275966  adjacent-boundaries.json
1b958e7ff6d55b8aaa8a3e76117ae973296adeb71b0f3acb4223b435860a6148  identity-before.json
1b958e7ff6d55b8aaa8a3e76117ae973296adeb71b0f3acb4223b435860a6148  identity-after.json
eeb7178146d2418d1990943c9d7cd4de2702a411ed20b0d6ad9ee579bc945ddc  gate-binding.json
```

This is a bounded correction review, not cumulative acceptance of the original complete schema package. Deferred P (real-source semantics/census), M (complete migration-conflict qualification), R (permanent original acceptance matrix), and A (final original-package independent acceptance) remain. No language census or Stage 0 exit is accepted, Stage 1 is not authorized, and no ledger publication or integration occurs. Only this report is committed in the controller repository. The pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` remain untouched. No push or deployment occurred.
