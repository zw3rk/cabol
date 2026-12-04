**ACCEPT for the controller to rerun the complete schema-v2 gate.** The exact one-line correction closes the prior duplicate-member test-helper finding. All bounded checks passed. This is scheduling acceptance of this correction, not final acceptance of the original schema package or Stage 0.

Reviewed on 2026-09-16: commit `a3adf1ccfdca5eac54f12b52c73ba066a9d3597a`, tree `e57059f6729d721670bcd8b8029aae3c39439c4c`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`. The exact parent is `ec1079daca2278ef838d25bcd92506ada5f05747`. Applicable project instructions, the active locked five-language migration goal, the [prior rejection](../stage0-reconciliation-schema-v2-ec1079daca-astra-2026-09-16/REVIEW.md), and the [prior full-gate receipt](../stage0-reconciliation-schema-v2-0229f03b0-full-gate-2026-09-16/GATE-RESULT.md) establish the review boundary. Candidate and controller `CLAUDE.md` bytes agree. No applicable `CONTEXT.md` exists on the working paths. The candidate was not edited.

The complete `ec1079d..a3adf1c` diff contains exactly one insertion and one deletion in `scripts/test/family/test_locked_surface_occurrence_schema.py:8759`:

```diff
-            except (UnicodeDecodeError, json.JSONDecodeError):
+            except (UnicodeDecodeError, json.JSONDecodeError, schema.DuplicateJsonMember):
```

A direct byte comparison confirms this substitution accounts for the entire file change. No production file changes. No broad `ValueError` or `Exception` catch is added. The existing broad safety recorder elsewhere in the helper remains unchanged and exposes exceptions as failed test results. The new catch handles only the strict decoder's known duplicate-member exception while preparing catalog metadata. It neither changes the raw malformed catalog nor replaces its public reader result. The eight retained duplicate-member cases, their public-route assertions, exact diagnostic checks, ordinary-return checks and unchanged-ledger checks remain byte-identical. No test expectation is weakened.

The prior failure attribution was independently reproduced from unchanged four-file Git exports (occurrence tests, shared schema, checker and migration CLI):

| Export | Duplicate public-boundary test | Time | Exit |
|---|---|---|---|
| `0229f03b0` | PASS | 4.346s | 0 |
| `ec1079d` | ERROR: `DuplicateJsonMember`, duplicate catalog `entries` during fixture setup | 3.373s | 1 |
| `a3adf1c` | PASS | 4.951s | 0 |

Each command was `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B <export>/scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes`. No export was patched.

The exact candidate also passed these serialized checks:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_oversized_json_integers_are_structured_on_public_readers \
  OccurrenceSchemaV2Test.test_nonfinite_json_is_rejected_at_shared_public_read_boundaries \
  OccurrenceSchemaV2Test.test_duplicate_json_public_load_boundaries_refuse_exact_bytes \
  OccurrenceSchemaV2Test.test_duplicate_json_receipts_return_structured_errors \
  OccurrenceSchemaV2Test.test_duplicate_json_migration_input_never_publishes \
  OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_migration_ledger.py
```

Results: **six focused tests PASS in 53.815s; all 61 migration tests PASS in 50.472s; both exit 0**. The Makefile's migration bound remains 60 seconds; the separate reviewer command used 180 seconds. No candidate timeout or assertion was changed. These durations are observations, not performance measurements. The complete occurrence suite was deliberately not run; its current AST inventory is **142**, not the prior receipt's 141.

Independent subprocess probes reconfirm the production integer boundary. The collector adapts the prior review's retained reproducer and uses a committed scratch source enrollment at `src/cabol.ml`. The checker copy changes only the two fixture paths and their SHA-256 constants; the shared schema is copied byte-for-byte. No validator, authority admission, expected-document builder, Git operation or publication implementation is replaced. Exactly one `review_integer` member is added to raw ledger, catalog, authority or preflight bytes, updating trusted fixture hashes and ledger pins where required.

For each input boundary, real `--stage0-audit`, `--audit` and `--write` subprocesses accept 4,000 digits (exit 0) and refuse 5,000 digits (exit 1). Ledger and authority refusals report invalid JSON integer errors; catalog retains its structured invalid-JSON diagnostic; preflight retains its structured source-unavailable diagnostic. Every refusal has empty stdout and no product `Traceback` or `EXCEPTION`. All rejected existing outputs retain exact SHA-256, size, inode and nanosecond mtime. Catalog, authority and preflight refusals also leave absent outputs absent for all three commands. Valid audits preserve the ledger; valid writes replace it. The collector records **33 primary observations (12 controls, 21 refusals)** and repeats every refusal with identical status, stdout and stderr and unchanged output state. It exits 0 with no child timeout.

The collector command was `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B /tmp/schema-a3ad-large-integers.py`, with 20-second child bounds. Adjacent checks used `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 -B /tmp/schema-a3ad-adjacent.py`, with 10-second migration CLI child bounds: **11 direct numeric controls, eight structured refusals, three canonical non-finite serialization refusals, and three migration subprocess cases pass**, exit 0. The latter independently check 4,000-digit success and 5,000-digit exit 2 while preserving an existing output or leaving an absent output absent. Python 3.12.10 retains its 4,300-digit integer conversion limit. No numeric coercion, truncation, disabled limit or permissive parsing route was introduced.

Package identity and receipt binding were checked against Git blobs. The cumulative base `6a7a180681c753c20078cd24215f36893d1d6674`, `e69a2e01`, `185808340`, `0229f03b0` and `ec1079d` are ancestors. Narrow and cumulative `git diff --check` pass. The cumulative package still contains exactly six paths. The prior gate receipt's six SHA-256 values match the `0229f03b0e3c4ec8e11ad5a59c61a002a4827b86` Git blobs, whose tree is `e0fd39b71cc724e4153976885c260a7739f0a20d`. Its successful **61 migration / 141 occurrence** results qualify that older candidate; they do not substitute for a new complete gate on `a3adf1c`.

Current candidate package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
8e186a96e4974abe936c5ace79f84527d7495e32a6e3925efe367de9c8601370  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
9bf01f04c9292d5f3a8db41103440e69ff9751d99af73567572d9c07294e49b3  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledger identities remain unchanged:

- `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`: SHA-256 `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9`, 10,818,856 bytes, inode `235623338`, mtime_ns `1789419258054154698`.
- `/Users/angerman/Projects/zw3rk/cabol/lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`: SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`.

Candidate status is clean before and after; all six package files match the exact candidate blobs and preserve their original bytes, inode and nanosecond mtime. Both ledger hashes match the prior gate receipt. Review evidence is retained outside both worktrees at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-a3ad-review-1mvt2_6d`: exact exports, command/results, raw input bytes, scratch repositories, identity snapshots, gate binding and reproducible collectors. Key evidence SHA-256 values:

```text
9cb54ecbbbfed4722540fc7bfcb3b2c6f045eb29c90cd22c5cb0c57dabc246f9  large-integers.py
2bcbfa85251b7063e3174ac1fc86a2f453a7421c317444f2cc0a5d3132ba8da2  integer-results.json
839858fed52b069791e21e5e2e018c9bf275f40b024de29ef8f68bbaf6d7fa51  focused-six.json
6d63f5546047fd571b116343c29be294bde3ceb8d79d87bd4dbed85debdce5fc  migration-61.json
d8169da9fb7f5acbdc20f71f07c8343b9212eb7ee76568e9c903e454544bbf66  adjacent-boundaries.json
4a3f91fe41438e4f641f70ae53406dcad5845e9cf0019bf78f29c857ebca060c  identity-before.json
4a3f91fe41438e4f641f70ae53406dcad5845e9cf0019bf78f29c857ebca060c  identity-after.json
28f2e885d6e0905cacedcbacc729e8003663c691600cee2e9a35b3167d74dad9  gate-binding.json
```

No blocking finding remains in this narrow correction. The controller may now schedule the complete serialized `test-locked-surface-reconciliation-schema` gate on this exact commit/tree. Deferred P (real-source semantics/census), M (complete migration-conflict qualification), R (permanent original acceptance matrix), and A (final original-package independent acceptance) remain open. This review does not accept a language census or Stage 0 exit, authorize Stage 1, publish a ledger, integrate the candidate, or establish final original-package acceptance.

Only this report is committed in the controller repository. Controller inspection began at `189a68160b3daf59824b9cec22a037a3318be6c3` on `integration/four-language-completion-20260908`. The pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` remain untouched. No full occurrence gate, Dune/Lean build, dependency installation, push or deployment occurred.
