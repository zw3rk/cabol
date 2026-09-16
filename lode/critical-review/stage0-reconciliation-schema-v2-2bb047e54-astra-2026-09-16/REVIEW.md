**ACCEPT — the bounded nesting correction is ready for the controller-scheduled full-gate rerun.** No blocking finding remains in the reviewed delta or retained decoder corrections. This accepts the correction for gate scheduling; it does not accept the complete schema-v2 package or authorize integration.

Reviewed on 2026-09-16 at exact commit `2bb047e54ea4d3ca6a9b718ec43e0885d2e9c308`, tree `389d6cd56eeaeeb6d94b9139c053b2c73235cabb`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`. Candidate files were not edited. The review covers `a3adf1ccfdca5eac54f12b52c73ba066a9d3597a..2bb047e54`, retained integer/nonfinite/duplicate-member decoding, affected public readers and publication protection. Applicable `CLAUDE.md` (`AGENTS.md` is its symlink), the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, and the [cumulative rejection](../stage0-reconciliation-schema-v2-a3adf1ccf-cumulative-astra-2026-09-16/REVIEW.md) establish the scope. Controller and candidate instruction bytes agree. No applicable `CONTEXT.md` was found along the reviewed paths or their ancestors.

The delta changes two files: 10 insertions and 7 deletions in the shared schema, plus 70 test insertions. `loads_json` wraps the existing `json.loads` call and catches **only `RecursionError`**, raising `json.JSONDecodeError` with the original input, position zero, the `invalid JSON nesting:` prefix and the original exception as cause. All four decoding hooks remain. There is no recursion-limit change, truncation, coercion, ignored nested input, fallback, compatibility path or broad catch in the correction. Existing broad handling elsewhere was not introduced by this delta. The earlier `_parse_integer` conversion remains narrowly limited to `ValueError`. The duplicate catalog fixture repair remains test-only; it does not admit duplicate members in product input. Strict serializers still use `allow_nan=False`.

Independent shared-reader probes used both arrays and objects at depths 64 and 10,000. Both supported forms decoded completely to the expected terminal value. Both excessive forms raised repeatable `JSONDecodeError`, retained the exact original input and cause, and left recursion and integer resource limits unchanged. Injected `ValueError`, `TypeError` and `RuntimeError` from the outer decoder propagated unchanged, confirming that the new catch does not absorb other failures. The probe confirmed 4,000-digit acceptance, 5,000-digit refusal, finite controls, refusal of `NaN`, `Infinity`, `-Infinity`, `1e400` and `-1e400`, duplicate-member refusal and strict serialization.

The independent public-route collector adapts the prior rejection reproducer. It first accepts `runtime_authority_fixture` through all seven public validations, exports its scratch Git repository with committed source at `src/cabol.ml`, and copies the shared schema byte-for-byte. The exported checker changes only two fixture path constants and their two SHA-256 constants. Each case changes one raw input by adding a top-level extension containing 64 or 10,000 nested arrays. Authority/catalog hashes and expected ledger metadata are updated as needed. Validators, derivation, Git census reads, audit and publication functions are not replaced. These controlled trusted-input fixtures do not establish a production pin bypass; the ledger-input case needs no trusted-input repinning.

| Input | Depth 64, existing output | Depth 10,000, existing output | Depth 10,000, absent output |
|---|---|---|---|
| Ledger | All three commands exit 0 | All three exit 1, repeated identically | Not applicable to submitted-ledger input |
| Catalog | All three commands exit 0 | All three exit 1, repeated identically | All three exit 1; output stays absent |
| Authority | All three commands exit 0 | All three exit 1, repeated identically | All three exit 1; output stays absent |
| Preflight | All three commands exit 0 | All three exit 1, repeated identically | All three exit 1; output stays absent |

The commands are actual subprocesses for `--stage0-audit`, `--audit` and `--write`: **33 primary observations and 21 repeated refusals, 54 invocations total** in the completed collector. Every rejection has empty stdout, no `Traceback` or `EXCEPTION`, and identical repeat status/stdout/stderr. Existing rejected outputs retain their SHA-256, byte count, inode and nanosecond mtime; absent outputs remain absent. Supported audits preserve output identity, while supported writes replace it. The retained focused tests additionally assert unchanged output bytes and no in-process `os.replace` call on rejection.

Ledger and authority diagnostics include `invalid JSON nesting:`. Catalog retains `trusted occurrence authority catalog is not valid JSON`; preflight retains `census source bytes are unavailable`. These are the established public error boundaries: the catalog catches `JSONDecodeError`, and the trusted authority source loader catches the resulting `ValueError` subtype from the preflight reader. The initial independent collector incorrectly expected the nesting prefix on every route. Its two stopped versions and observations are preserved; after inspecting these unchanged handlers, the collector asserts the existing route-specific diagnostics. No product file or retained test was changed to satisfy the collector.

Separate receipt probing confirms that a 10,000-level receipt returns `receipt bytes are not canonical JSON` through all seven public validations and blocks publication. Independent migration CLI probes accept the 64-level v2 control and reject 10,000-level input with exit 2 and the nesting diagnostic. Existing and absent outputs are preserved through repeated refusals. The 64-level and over-limit checks are deliberate supported/unsupported pairs; this review does not claim support for arbitrary nesting or every depth close to the interpreter limit.

The following bounded commands ran on the exact candidate, using the existing Nix-store Python 3.12.10 environment. Logs were retained with live output. No compiler or full occurrence gate ran.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_deep_json_is_structured_at_shared_public_boundaries \
  OccurrenceSchemaV2Test.test_oversized_json_integers_are_structured_on_public_readers \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries \
  OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes \
  OccurrenceSchemaV2Test.test_duplicate_json_receipts_return_structured_errors \
  OccurrenceSchemaV2Test.test_duplicate_json_migration_input_never_publishes
```

**Exit 0: six tests in 70.079 seconds, `OK`.**

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_migration_ledger.py
```

**Exit 0: 61 tests in 25.932 seconds, `OK`.** The scripts were invoked directly to run the assigned bounded subset; the root Make target would also run the deliberately deferred full occurrence suite. Independent AST inventory finds 61 migration and 143 occurrence tests, with no duplicate test names. The new nesting method accounts for the increase from 142. Existing assertions were not removed or weakened. The independent `deep-nesting.py` ran with a 180-second outer bound and 20-second child bounds; `reader-probes.py` ran with a 60-second outer bound and 20-second child bounds. Both completed successfully. No test or child command timed out. Durations are observations, not performance comparisons.

The [prior full-gate receipt](../stage0-reconciliation-schema-v2-a3adf1ccf-full-gate-2026-09-16/GATE-RESULT.md), SHA-256 `0842e4200bc9e6f542a0875a9f014fd0ae992c8b83a1a3de89c60012997b0903`, binds **a3adf1ccf**, tree `e57059f6729d721670bcd8b8029aae3c39439c4c`. Its six hashes match that historical commit, and both ledger hashes still match. Four package files are unchanged; the shared schema and occurrence test file have new hashes. The receipt's successful 61/142 suites therefore do **not** qualify the new 2bb047e candidate. The next useful gate is the controller-scheduled exact-candidate command:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 \
  make -j1 test-locked-surface-reconciliation-schema
```

The pure target retains a 60-second migration bound and a 1,800-second occurrence bound. It does not regenerate either real ledger. Run all 61 migration and 143 occurrence tests, bind the receipt to this exact commit/tree and six hashes, then obtain the required cumulative acceptance review.

Identity and immutability checks pass. `6a7a180681c753c20078cd24215f36893d1d6674`, `e69a2e01`, `185808340`, `0229f03b0`, `ec1079daca` and `a3adf1ccf` are ancestors. Narrow and cumulative `git diff --check` pass. Every package working file matches its Git blob. Candidate status is clean before and after; all six files and both real ledgers retain hash, size, inode and nanosecond mtime.

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
ecd694d9c6fb306ad5159c04c6687255cdb16536468b163cef6f169f4ae408aa  scripts/test/family/test_locked_surface_occurrence_schema.py
```

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2bb047-review-gkmfqzte
```

It includes the independent collectors, raw inputs, exact argv, stdout/stderr, return codes, repeated results, file snapshots, scratch Git fixtures, test logs and prior-gate binding. Key SHA-256 values:

```text
3bfb109649996f96b13f1607ccb39c0836a4a23bc1d682a1f8cb0cf5117bff22  deep-nesting.py
60fa460ae4acf35b3cf527401cb469c725320e59a616bf16c4d462eefdaf9f30  nesting-results.json
831d117bc651a7a5aee5085bf84aed0a85a46b79f4c6eb8103d06395ba714880  reader-probes.py
ff08e979652b58d09c77f9adb31661608c327d40f449a32b883556f58787f48d  reader-results.json
fe3271c84c0166fd043da4f160d594f88e99e63ab714d93ea7984d2678f9246b  identity-before.json
fe3271c84c0166fd043da4f160d594f88e99e63ab714d93ea7984d2678f9246b  identity-after.json
73b5724cd73c5c2d600d7a77a2a33c9476d4ab6c428ff3327a41849cefaad77a  gate-binding.json
505db42ee602b22f9e4ecad7191bd1120d9523390143ddd31002642b6bc35e74  focused.log
6a5fc05af3e673cdf18afb1cf99611041a93c55eace229fc11d0a429bee08501  migration.log
```

This bounded acceptance leaves deferred P (pinned real-source semantics/full census), M (complete one-shot migration-conflict qualification), R (permanent original 92-case matrix), and A (independent acceptance of the original full package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`) open. It neither accepts a language census nor exits Stage 0, authorizes Stage 1 or replaces final whole-package review. Structural validation and fixture evidence do not independently prove source-language semantics.

Only this report is written and committed in the controller repository, inspected at `ccb44f4fa0c86a1daade0e3b93406f0e8b324c45`. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are preserved. No candidate edit, real-ledger publication, integration, dependency installation, Dune/Lean build, push or deployment occurred.
