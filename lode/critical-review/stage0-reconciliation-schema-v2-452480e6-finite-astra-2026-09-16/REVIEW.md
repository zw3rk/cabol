**REJECT — the finite-number correction closes the prior exponent-overflow failure, but the changed test fixture breaks retained metadata validation tests.**

Reviewed on 2026-09-16 against commit `452480e6ff4ff0b41638dd715e018ce1fc442ff4`, tree `4547566606141426a9ddc1ca31e0fae320e81229`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. The rejected predecessor is `59fe3032be8636e3f5a97a02a3d8ee80acf49b1a`; the cumulative base is `6a7a180681c753c20078cd24215f36893d1d6674`. The [prior report](../stage0-reconciliation-schema-v2-59fe3032-correction-astra-2026-09-16/REVIEW.md) supplies the finite-number correction requirement. This is a bounded correction review, not acceptance of the cumulative package.

1. **P2 — keep the fixture's checker metadata calls inside the temporary enrollment settings.**

   `scripts/test/family/test_locked_surface_occurrence_schema.py:8711` now builds `metadata_results` after leaving the `mock.patch.object` context that supplies the fixture authority/catalog paths and SHA-256 pins. The three checker calls at lines 8713–8715 therefore use the production catalog path. With the default `subprocess_cli=False`, that catalog does not exist in the fixture repository. Valid controls report `missing trusted occurrence authority catalog: lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json`; both audit APIs also report an unenrolled authority. Invalid controls lose the intended metadata and continuation diagnostics.

   The exact candidate's retained `test_language_metadata_valid_multiple_names_and_continuation` fails **24 subtests**, exit 1, in 6.822 seconds. The same test passes with the exact prior fixture and 59fe product files in 6.820 seconds. It also passes with that unchanged prior fixture and 452 product files in 6.592 seconds. These paired results isolate the regression to fixture enrollment scope, rather than the finite-number parser.

   **Required correction:** restore the temporary enrollment settings around the checker metadata calls while keeping the subprocess setup separate. Preserve the valid-control, rejection, and continuation assertions. Rerun this retained test and the affected metadata tests before requesting another bounded review. Do not schedule the full gate with this known failure.

The prior exponent-overflow defect is corrected in the reviewed product code. `_parse_finite_float` at schema line 147 calls `float(value)`, checks `math.isfinite`, and raises `json.JSONDecodeError` before returning a non-finite result. `loads_json` supplies this callback as `parse_float`, retains duplicate-member detection and the `parse_constant` refusal, and does not coerce or discard rejected inputs. The correction adds no fallback reader, compatibility field, or competing-field preference. All ten production `json.dumps` calls retain `allow_nan=False`.

The bounded product evidence is:

- **Prior failure reproduced, including actual subprocesses.** Both `1e400` and `-1e400` reproduce 59fe's `ValueError: Out of range float values are not JSON compliant` in the real authority loader, checker validation, catalog requirements, both checker audit APIs, and derivation. The in-process audit/write main calls do not return integer statuses. Separate `--stage0-audit`, `--audit`, and `--write` processes emit tracebacks. This reproduces both the prior missing-ID occurrence insertion and a tighter edit inside an existing valid occurrence record. The latter retains the record's identity. Both raw edits refresh the byte enrollment pins but deliberately leave the semantic registry digest stale. Corresponding `±1e308` edits reach ordinary semantic-digest diagnostics; only the inserted-record control also has a missing-ID diagnostic.
- **452 returns structured refusals for those same bytes.** The reader refuses exponent overflow before registry serialization. Loader/validation/audit APIs return string diagnostics; derivation raises the intended `ExpectedDocumentError`; all three in-process and subprocess commands return 1 without a traceback. Existing output bytes and inodes remain unchanged. The unchanged valid fixture passes every applicable route, including all three subprocess commands.
- **Nested boundary matrix.** A 59-case collector covers nested object/array extra members in raw authority, catalog, preflight, and ledger JSON, plus encoded receipt payloads. It includes `NaN`, `Infinity`, `-Infinity`, `1e400`, and `-1e400`; existing and absent output states are covered for invalid authority/catalog/preflight/receipt inputs. The ledger is itself the invalid input, so its rejection cases use an existing file. All 46 invalid cases refuse on the applicable audit/write routes. The count includes a separate authority-overflow case whose later malformed-disposition diagnostic remains visible in audit output. Existing bytes/inodes remain unchanged, invalid trusted inputs leave absent outputs absent, derivation publishes nothing, and recorded in-process `os.replace` calls remain empty.
- **Finite controls.** All 13 boundary controls pass: the unchanged fixture; `±1e308` at each of authority, catalog, preflight, ledger, and receipt boundaries; and `±1e308` inside an existing occurrence with a freshly computed registry digest. Receipt controls have matching inner and outer metadata and canonical bytes. These controls reach normal semantic validation and successful audit/write return types. Separate stale-digest finite controls produce ordinary semantic refusals, as described above.
- **Reader and serialization checks.** Root and nested forms reject all five requested non-finite spellings. Additional `1E+9999`, `-9.99e9999`, and `1.7976931348623159e308` cases are also rejected. `±1e308`, the finite maximum control `1.7976931348623157e308`, `±1e-400`, and `0e9999` return finite floats. Duplicate nested members still raise `DuplicateJsonMember`. Direct canonical, ledger encoding, legacy migration, and registry-digest serialization checks refuse Python `nan`, `inf`, and `-inf` with `ValueError`; they do not emit non-standard JSON.
- **Migration subprocesses.** 36 runs cover both v1 and v2 inputs. The eight 59fe overflow cases already return 2 through the migration tool's serializer-error handler. On 452, all 20 non-finite cases return 2 with a `non-finite JSON` parse diagnostic and no traceback; existing outputs retain bytes/inodes and absent outputs remain absent. All eight finite `±1e308` cases return 0 and preserve the numeric value in the output. Every input file retains bytes and inode.

The paired collectors load exported, exact product files. They use the exact **59fe test fixture for both versions** because its enrollment scope is intact. The independent subprocess runner copies the exact checker and schema into each temporary fixture and changes only the two authority/catalog path constants and their two enrollment hash constants. No validation function is replaced. Every subprocess records its argv, stdout, stderr, return status, and before/after output identity. The latest candidate tests are run separately without modification and retain the failure above.

Raw authority/catalog/preflight/ledger edits are tested through the readers that consume those files. Schema-only routes receiving the unchanged pre-edit dictionary are controls, not claims that those routes examined the mutated raw bytes. Encoded receipt mutations do reach the schema validators and both schema audit modes; all report `receipt bytes are not canonical JSON`. This distinction also applies to the ledger dictionary supplied directly to checker APIs.

The JSON boundary inventory covers all five Python files. The three production files contain 16 direct JSON calls: ten strict serializers, the shared strict decoder, and five `json.loads(json.dumps(..., allow_nan=False))` copies. The latter read only the immediately produced strict JSON. All ten external decode sites route through `loads_json`: receipt and catalog, both authority loaders, both preflight helpers, the expected-document authority precheck, both ledger reads in checker `main`, and the migration input. No direct `json.load` or `json.dump` call exists. The 95 JSON calls in the two test modules construct, copy, inspect, or deliberately corrupt fixture data; their plain encoders/decoders are not production input paths. `json-boundaries.json` retains each call and its source location. No additional product bypass was found in this inspection.

Evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-452-finite-review-ttu6lnzx
```

`59fe/` and `452/` preserve product exports and fixtures. `probe.py`, `run-probes.py`, the five `*-results.json` files, and matching logs preserve reader, paired overflow, and boundary observations, including raw input bytes. `check-results.py` checks those observations: **1,391 assertions pass**. `migration-probes.py`, its log/results, and `migration-result-checks.json` preserve the 36 migration observations: **172 assertions pass**. `probe-runs.json` and `check-runs.json` record command arrays, exits, and durations. Collector exit 0 means collection completed; the assertions distinguish expected refusals from failures.

With `E` denoting that evidence directory, the collector commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 370 python3 -B "$E/run-probes.py"
PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/check-results.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B "$E/migration-probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 230 python3 -B "$E/run-checks.py"
```

All exit 0. The probe runner invokes reader children with 20-second limits, each paired overflow collector with 45 seconds, and the boundary collector with 180 seconds. The latter completes in 70.554 seconds. All actual checker/migration subprocesses have 15-second limits; fixture Git operations retain 30-second limits. No collector times out.

The known failing command, run in the candidate worktree, is:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_language_metadata_valid_multiple_names_and_continuation
```

It exits 1 with `FAILED (failures=24)`. The paired commands substitute `$E/59fe/prior_fixture.py` and `$E/452/prior_fixture.py` for the test script; both exit 0. Logs are `metadata-452.log`, `metadata-59fe.log`, and `metadata-452-priorfixture.log`.

The previous correction methods were rerun unchanged:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_malformed_authority_occurrence_registries_are_structured_on_all_routes \
  OccurrenceSchemaV2Test.test_malformed_reason_registries_are_structured_and_reason_bindings_remain \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries
```

**3/3 pass in 39.146 seconds, exit 0**, recorded in `new-methods.log`.

The retained focused command was:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_standalone_outcomes_validate_occurrence_identity_inventory \
  OccurrenceSchemaV2Test.test_trusted_stage_ids_standalone_and_continuation \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks \
  OccurrenceSchemaV2Test.test_dependent_closure_subjects_return_structured_errors_on_all_routes \
  OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic \
  OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition \
  OccurrenceSchemaV2Test.test_public_audits_reject_malformed_v1_outcome_status \
  OccurrenceSchemaV2Test.test_constructor_graph_sources_compile_with_enrolled_fixture_modules \
  OccurrenceSchemaV2Test.test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution \
  OccurrenceSchemaV2Test.test_migration_is_deterministic_and_preserves_legacy_record
```

**11/11 pass in 39.678 seconds, exit 0**, recorded in `focused.log`.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
```

**58/58 pass in 1.057 seconds, exit 0**, recorded in `migration.log`. No full occurrence suite or full Make gate ran. The review was explicitly bounded; the newly found regression also makes a full gate premature. The smallest next useful check is the failing metadata test after restoring fixture enrollment scope.

`make -n test-locked-surface-reconciliation-schema` confirms the migration command remains bounded by 60 seconds and the occurrence command uses `LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1500`. AST inventory remains 139 occurrence methods and 58 migration methods. Exact candidate status is clean; both base-ancestry checks and cumulative `git diff --check` pass. The correction changes two files, 55 insertions and 8 deletions. Cumulative scope remains the Makefile plus the five established Python files, 5,640 insertions and 407 deletions. Exact file hashes are:

```text
edf8578d40b676b8cf9ff546907a00d5eb8098ff09537a4730f94f491db313af  Makefile
8fc7a5736a34571f7e0ecf0809ec19e49cc379c91354d97652446bece817f963  scripts/test/family/check_locked_surface_migration_ledger.py
9cf037f1d2f3266b472aa861744c9318ab20d427a152e8c654dd340b04e33ab6  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
9f25969699f0b2f63ea30707bb51a04cc5a6aef13f9d62369b11c9c17180346e  scripts/test/family/test_locked_surface_migration_ledger.py
f6ccaa1d77e61d9e9a46f410aac06f16c83ed75fb83ec58e2a0d7b5ecf78d0c6  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers retain their initial bytes and inodes:

| Ledger | SHA-256 | Bytes | Inode |
|---|---|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 |

Both are on device 16777231. The controller ledger was already modified before review. `initial-integrity.json` and `final-integrity.json` also show unchanged bytes and inodes for all six candidate files; `git-checks.json` records the Git observations and Make dry run. Only this report is written and committed in the controller. No candidate or ledger edit, integration, push, Stage 0 advancement, or cumulative acceptance occurs.
