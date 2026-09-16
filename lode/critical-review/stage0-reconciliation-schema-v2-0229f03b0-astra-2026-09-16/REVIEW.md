**ACCEPT — schedule the serialized full schema gate for this exact candidate.** The preflight error-boundary blocker in the preceding review is corrected. The retained row-inventory and plural-member corrections pass focused tests and independent public-command probes. This decision does not establish full-gate success, authorize integration or real-ledger publication, or close Stage 0.

Reviewed on 2026-09-16 in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915` at commit `0229f03b0e3c4ec8e11ad5a59c61a002a4827b86`, tree `e0fd39b71cc724e4153976885c260a7739f0a20d`. Scope is the complete narrow `185808340bde791e6e0f6cc8a5fadf84e1fa5fff..0229f03b0e3c4ec8e11ad5a59c61a002a4827b86` correction, its common derivation/public error paths, and retention of the previously accepted row/plural fixes. This is not a new exhaustive review of every historical schema-v2 change.

The applicable `CLAUDE.md`/`AGENTS.md`, the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, and the [prior rejection](../stage0-reconciliation-schema-v2-185808340-astra-2026-09-16/REVIEW.md) were read. Both root `AGENTS.md` files are links to `CLAUDE.md`; controller and candidate instructions have identical bytes. No additional applicable `CONTEXT.md` exists along the working paths.

The production correction at `scripts/test/family/check_locked_surface_migration_ledger.py:1924` obtains both census and reviewed-base metadata inside a common `try` block and converts `ValueError` into `ExpectedDocumentError([str(error)])`. Both values are validated before `_tracked_files_at` runs. The existing `main` handler prints the diagnostic and returns 1. The conversion applies whether the trusted catalog contains v2 authorities or only the existing v1 authority. No head/census coercion, substituted value, fallback lookup, compatibility branch, or new reader is introduced. The field diagnostics remain exact. The audit handler may add independent ledger diagnostics; it does not suppress the preflight refusal or publish an output.

Independent actual subprocess probes reproduce the formerly failing catalog composition. A scratch Git repository contains one pinned CardaLog source consumer, an enrolled `cabol.cardalog-consumer-occurrences.v1` authority, and a catalog whose sole entry requires `cabol.family.reconciliation/v1`. The authority loader accepts the authority, and valid preflight derives the expected ledger. The exported checker differs from the exact candidate source only in two fixture path constants, their two pinned SHA-256 constants, and the census constant. The schema module is copied byte-for-byte. There are no mocked validators, derivation functions, audit results, Git operations, or publication operations in these subprocesses. The fixture's baseline and v1 reconciliation evidence are completed sufficiently for Stage 0 audit to pass.

The independent preflight matrix covers **51 distinct cases**, each with an existing ledger and with an absent ledger, through each of `--stage0-audit`, `--audit`, and `--write`, twice: **612 validated subprocess observations**. The runner asserts exit 1, the applicable diagnostic, absence of both `Traceback` and `EXCEPTION`, byte-for-byte output preservation, unchanged inode/size/nanosecond mtime, and identical return code/stdout/stderr between repetitions. Absent outputs remain absent.

| Mutation | Checked values or condition | Result on all three commands and both output states |
|---|---|---|
| `controller.head` | Missing; null; false; true; 0; 1; 1.5; empty string; empty/nonempty list; empty/nonempty mapping | Structured refusal with `preflight controller.head must be a non-empty string` |
| `migration_census_commit` | Same twelve cases | Structured refusal with `preflight migration_census_commit must be a non-empty string` |
| `controller` | Same twelve cases | Structured object refusal, or the head diagnostic for mappings without a head |
| Preflight root | The eleven value cases above | Structured object refusal, or census diagnostic for mappings without a census |
| Preflight file | Missing, empty, broken JSON, invalid UTF-8 | Structured input/read/parse refusal; no traceback or output mutation |

For example, the null-head `--write` stderr is now exactly:

```text
preflight controller.head must be a non-empty string
```

Valid controls retain the established semantics. Under the existing-v1-only catalog, an existing complete Stage 0 ledger passes `--stage0-audit`; valid `--write` succeeds for existing and absent outputs. `--audit` deliberately refuses the retained v1 positive outcome with the following diagnostic; this is the required final-migration restriction, not a metadata failure:

```text
cardalog:test/cardalog/test.ml: reconciliation consumer c1 positive v1 outcome requires trusted v2 migration
```

Both audit commands correctly refuse an absent output with `missing migration ledger: ...`. These six control observations are preserved separately. A genuinely final-valid v2 fixture passes all three commands, for both singular and single-record plural reconciliation forms. Thus the review does not manufacture a successful v1 final audit by weakening the v2 migration requirement.

The retained row/plural corrections were checked through another **114 actual v2 subprocess observations**: two positive controls and 36 negative inputs, each through all three commands. Negative inputs include missing/null/Boolean/integer/string/mapping rows containers; null/integer/mapping row members on both sides of a valid row; null/Boolean/integer/empty-string/list/mapping IDs; equal and conflicting duplicate row IDs in both orders; and null/Boolean/integer/string/list/empty-mapping/wrong-schema plural reconciliation members before and after a valid record. Every negative returns 1 with no traceback and leaves output bytes/inode unchanged. All six positive command observations return 0. The v2 fixture is obtained from the retained `runtime_authority_fixture` and enrollment helper, then copied to an independent scratch repository and exercised through an exported checker subprocess with only four fixture path/hash constant substitutions. No product validator or publication path is mocked.

Code inspection confirms that `validate_row_inventory` remains before row-map construction, and malformed plural members remain errors rather than silently dropped records. The schema module and occurrence-test file have exactly the same hashes as the prior accepted corrections. Whole-registry catalog/authority checks and pinned census source reads remain in place. The retained canonical-only test passes. This narrow change grants no new approval to the pre-existing explicit v1 reader or one-shot migration tool.

The adjacent limits documented by the prior review remain limits: a census refresh/write is not final semantic closure; direct `merge_evidence` is an evidence-copying helper, while public write performs the malformed-reconciliation precheck; duplicate reconciliation records are not silently collapsed into a selected winner. This correction does not add a commit-format or revision-existence policy for nonempty metadata strings. The previously reported nonexistent nonempty census revision `"bad"` and its Git lookup exception are outside this typed-shape error-boundary correction; no claim that this change fixes all possible Git/revision failures is made.

Focused verification ran serially from the exact candidate cwd using the available Nix-store Python. Exact commands and outcomes:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
# Exit 0: Ran 61 tests in 24.905s; OK.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_plural_reconciliation_inventory_rejects_malformed_member_on_public_routes OccurrenceSchemaV2Test.test_row_inventory_and_preflight_head_refuse_before_subprocess_write OccurrenceSchemaV2Test.test_multiple_namespaced_authorities_can_share_one_row OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks OccurrenceSchemaV2Test.test_singular_plural_reconciliations_are_exclusive_on_all_routes
# Exit 0: Ran 5 tests in 22.177s; OK.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0229f03-review-mvoif3h6/independent-setup.py
# Exit 0: setup and exploratory valid-v1 controls completed.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B /tmp/schema-0229f03-preflight.py
# Exit 1 in the independent collector: 600 matrix observations had passed;
# its next observation safely refused invalid UTF-8 but did not carry the
# collector's assumed "invalid migration ledger input:" prefix.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0229f03-review-mvoif3h6/preflight-continuation.py
# Exit 0: all 12 invalid-UTF-8 observations and all 6 valid-v1 controls pass.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0229f03-review-mvoif3h6/v2.py
# Exit 0: 114 v2 subprocess observations pass.
```

The collector-prefix correction is not a product or candidate-test change. `UnicodeDecodeError` is a `ValueError`; the new common boundary legitimately emits its original codec diagnostic through `ExpectedDocumentError`. The first collector's safe refusal is preserved as the 601st partial observation. The continuation asserts the actual codec diagnostic and completes both repeats for all command/output combinations. Aggregate verification checks the 600 completed original observations plus the 12 continuation observations, exactly two matching results for each of 306 case/state/command combinations. The retained result files contain 613 malformed-input observations including that one duplicate, six v1 controls, and 114 v2 observations. No candidate test expectation, timeout, or assertion was changed. No product subprocess timed out.

AST inventory confirms **61 migration-ledger and 141 occurrence-schema test methods**. The full 141-method occurrence gate and the combined Make gate were deliberately not run in this bounded review. The next check is the controller-scheduled, serialized `make -j1 test-locked-surface-reconciliation-schema` with the package's wall-clock limits. This acceptance is permission to schedule that gate, not evidence that it has passed. No Dune/Lean build, dependency installation, candidate edit, real-ledger write, push, or deployment occurred.

Identity and scope checks pass. `git merge-base --is-ancestor` returns 0 for each of `185808340`, `e69a2e01`, and original cumulative base `6a7a180681c753c20078cd24215f36893d1d6674` against candidate HEAD. `git diff --check` returns 0 for both the narrow correction and the cumulative package. Exactly one commit follows `185808340`: `0229f03b0 fix: structure preflight metadata failures`. Its diff changes only two files: six insertions/two deletions in the checker and 160 insertions in its tests, **166 insertions and two deletions total**. The cumulative package still consists of these six files, each verified against its exact candidate Git blob and unchanged throughout review:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
af33c05e89b9ffca98f1055196e019d874f166f45ce3c8bde2715b34ce92d951  scripts/test/family/check_locked_surface_migration_ledger.py
2ebc16e8ee06fc0a506fe8850330011778d5da1a8c097928506d37f2fb807b36  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
9e0cfd13b0c967375f7597ec07a75dc28df9e1df366322ffef82d9b7ecf2014a  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Candidate status is clean before and after; commit, tree, all six file bytes/hashes/sizes/inodes/mtime values and both real ledgers match exactly. Real ledger snapshots:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 | 1789419258054154698 |

Independent scripts, input snapshots, scratch Git repositories, complete argv/stdout/stderr/status records, and before/after identity evidence are retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-0229f03-review-mvoif3h6
```

Evidence SHA-256s:

```text
0aeeffa0dc531099c9e2da3ff3b4416de3a106166c444ffcbd1a78714429b87a  preflight-partial-results.json
bf6a549fd00414f2c9102d67b16eb381d6c6c369e07a1b608b9edf96e5743788  preflight-continuation-results.json
31eb7660ebff28d85aaf38b45f79330624a2dee18e5f725191e2e9cac66e5b3d  preflight-controls.json
55b75d370b7797dca459ead67baa1613332472e0a8a46d20d61ed9359cb4c0d9  v2-results.json
f1ea74d5139913ffdd71b6ca2a3862f6f7a3c17d7122f05f262e293f0303eda1  identity-before.json
f1ea74d5139913ffdd71b6ca2a3862f6f7a3c17d7122f05f262e293f0303eda1  identity-after.json
d1f10325315b65a8fc44db871876e3816d59381031aa3e06bb4bc906f469c882  independent-setup.py
a725c98e562134e1805ee6195ae27db82715cbdb3c13c3f1bc3a6ad64c13de28  preflight.py
c098c00d9ae4e181af68c68310e0a34f578729bd26f92dc888d0b7d38a29d82e  preflight-continuation.py
1197600b8c26cbf96ad51badcc9308f17d102fbeaba04d13827d96181349bedd  v2.py
```

At report preparation the controller is on `integration/four-language-completion-20260908`, HEAD `5c1a649469a789894f9a0c6c47ee490ec64b2e8e`. Its existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are untouched. Only this report is included in the review commit. Nothing here changes the locked language authority, authorizes frontend progress, publishes a real ledger, permits an upstream push, or substitutes structural evidence for final source-language semantics.
