**REJECT — the schema-v2 correction candidate still has one blocking preflight error-boundary defect.** The row-inventory and malformed plural-member corrections pass independent checks. Non-string metadata is no longer coerced or published. However, the new metadata guards can escape from the public commands as uncaught exceptions when no v2 authority performs the earlier validation. The checked-in trusted catalog has exactly that existing v1-only composition.

Reviewed on 2026-09-16 in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, from `e69a2e01eb14587fe5b8e7e56e161277f9ea69fd` through exact candidate `185808340bde791e6e0f6cc8a5fadf84e1fa5fff`, tree `2dba52d29a3acda92fb74dd36c78578c55442ae9`. This is an independent bounded review of the complete correction delta and its adjacent consumers. It does not claim a new full review of every historical schema-v2 change. Applicable controller `CLAUDE.md`, the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, and the [prior cumulative rejection](../stage0-reconciliation-schema-v2-e69a2e01-cumulative-astra-2026-09-16/REVIEW.md) were read. No additional applicable `CONTEXT.md` was found along the working paths.

1. **P2 — convert typed preflight failures into the established structured public refusal, independently of catalog composition.**

   `scripts/test/family/check_locked_surface_migration_ledger.py:1871–1891` now correctly requires object-shaped preflight/controller values and nonempty string head/census values. The guards raise ordinary `ValueError`. `expected_document` invokes `_census_commit` and `_reviewed_base` at lines 1924–1927 without converting those errors to `ExpectedDocumentError`. The public `main` exception handlers at lines 2195–2213 catch `ExpectedDocumentError`, file/Unicode errors, duplicate-member errors and `JSONDecodeError`; they do not catch the new ordinary `ValueError`.

   A catalog containing a v2 authority happens to validate preflight earlier inside `_catalog_v2_requirements`, which catches `ValueError` and returns an authority diagnostic. A valid catalog containing only the existing v1 authority skips that loop. `_load_occurrence_authority` succeeds, and the direct metadata read then raises through `main`. This is also the composition of the candidate's checked-in `occurrence-authorities.json`; it is not an invented unsupported catalog schema.

   An independently enrolled v1 fixture, built from the retained migration test authority record, confirms this in actual subprocesses. Only the two authority/catalog path constants, their two hash constants, and the fixed census constant are rebound to the scratch fixture. Validator functions, derivation, error handling and publication code remain the candidate's exact code. The enrolled authority loader returns no errors; `expected_document` succeeds with valid preflight; and valid existing/absent `--write` controls return 0. This fixture intentionally retains open census evidence, so its audit controls return ordinary audit diagnostics rather than claiming final closure.

   Changing only preflight produces the following results for **each** of `--stage0-audit`, `--audit`, and `--write`, with an existing ledger and with no ledger:

   | Preflight mutation | Result |
   |---|---|
   | Missing, null, boolean, number, empty string, list or mapping `controller.head` | Exit 1 with uncaught `ValueError` traceback |
   | Missing, null, boolean, number, empty string, list or mapping `migration_census_commit` | Exit 1 with uncaught `ValueError` traceback |
   | Missing/null/boolean/number/string/list controller | Exit 1 with uncaught `ValueError` traceback |
   | Empty controller mapping | Exit 1 with uncaught head `ValueError` traceback |
   | Null/boolean/number/string/list preflight root, or empty preflight mapping | Exit 1 with uncaught `ValueError` traceback |

   These account for 174 typed-shape failure observations. Existing ledger bytes and inode remain unchanged in every case; absent outputs remain absent. There is **no malformed-value publication finding** in this candidate. Six additional observations with the nonempty but nonexistent census revision `"bad"` escape as `CalledProcessError`; that is an adjacent revision-lookup observation, not part of the new non-string acceptance finding. A nonempty head string `"bad"` is retained directly and write succeeds, consistent with the stated nonempty-string requirement. This review does not impose a new head/census equality or commit-format policy.

   The null-head `--write` stderr is reproduced verbatim below. Line numbers here belong to the scratch export, whose shortened path declarations shift subsequent lines; the production locations are those above.

```text
Traceback (most recent call last):
  File "/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy/legacy-fixture/checker-cli.py", line 2268, in <module>
    raise SystemExit(main())
                     ^^^^^^
  File "/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy/legacy-fixture/checker-cli.py", line 2188, in main
    document = expected_document(repo)
               ^^^^^^^^^^^^^^^^^^^^^^^
  File "/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy/legacy-fixture/checker-cli.py", line 1922, in expected_document
    _reviewed_base(repo),
    ^^^^^^^^^^^^^^^^^^^^
  File "/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy/legacy-fixture/checker-cli.py", line 1875, in _reviewed_base
    raise ValueError("preflight controller.head must be a non-empty string")
ValueError: preflight controller.head must be a non-empty string
```

   **Required correction:** make metadata validation and error conversion occur at a common derivation boundary before census use, without depending on which authority loop ran. Preserve the exact field diagnostic and the ordinary nonzero CLI result. No coercion, fallback value, new compatibility reader or legacy acceptance path is needed. Add positive and negative public-command tests with the current catalog composition as well as the v2 fixture, existing and absent outputs, and exact bytes/inode protection. Assert that both `Traceback` and the in-process harness's `EXCEPTION` marker are absent. The new occurrence test currently covers only a v2 enrollment and only null head for preflight; its subprocess assertion excludes `EXCEPTION`, which is not Python's actual traceback header. The direct metadata unit test correctly checks rejection but cannot establish the CLI boundary.

The two other prior blockers are corrected within their stated scope.

- `validate_row_inventory` checks the whole rows container, each object, each nonempty string ID, and equal/conflicting duplicate IDs before the row maps used by both audits, `validate_document`, `merge_evidence` and write. Actual command probes cover null, both Boolean values, number, string and mapping containers; missing rows; malformed null/Boolean/number/string/list/mapping members placed both before and after a valid row; missing/null/Boolean/number/empty/list/mapping IDs; and equal plus conflicting duplicate rows in both orders. All malformed/ambiguous inventories return structured nonzero results without replacing bytes or inode. Both direct schema audit modes, both direct checker audit modes and checker validation also refuse. Direct `merge_evidence` raises `ValueError` for malformed row inventories. The empty rows list remains a valid refresh input: audits refuse its missing census rows, while write regenerates the census. That is the intended refresh behavior, not final-outcome acceptance.
- `reconciliation_records` checks every explicitly supplied plural element for object shape and the canonical v2 schema before returning records to consumers. Independent actual subprocesses put null, Boolean, number, string, list, empty mapping and a wrong-schema mapping on either side of a valid record. Both complete audits and write refuse all of them, with unchanged bytes/inode and no tracebacks; all five direct row-consuming validation/audit routes also refuse. Invalid plural containers are refused. A valid single-record plural control passes both direct audit modes, checker validation, both public audit commands and write. The retained multiple-authority and singular/plural-exclusion controls pass. The helper returns no usable records after an invalid member; it does not silently omit that member and accept its valid sibling.

Adjacent boundaries were inspected rather than assumed to have the same contract. `merge_evidence` is still an evidence-copying helper: it validates row identity inventory, but it does not itself validate nested reconciliation semantics. It preserves a malformed plural payload when called directly; the public write precheck rejects that payload before invoking it. Equal/conflicting duplicate reconciliation records remain present after write, and checker validation plus both complete audit commands reject their duplicated authority mapping. The standalone schema audit accepts an equal duplicate record, and refuses the conflicting record used here. Unlike the former duplicate-row map, the writer does not choose a winner or drop either reconciliation record. These observations are retained explicitly; this review does not claim that a census write constitutes final semantic/authority closure, or add a new full-outcome gate to write. The report's blocking finding is the common preflight error boundary above.

Catalog entries, authority occurrences and reason registries retain their prior whole-registry checks before selection. Trusted source bytes still come from the pinned census, and authority/catalog hashes are independently checked. The correction introduces no compatibility alias, adapter, fallback, legacy-acceptance branch, source-name dispatch or source-independent trust. The unchanged explicit v1 reader and one-shot migration tool already existed in the rejected cumulative package; testing the current catalog path grants neither of them new compatibility approval. The canonical-only retained test passes. The old head/census `str(...)` conversions are removed rather than replaced with alternate coercions. Structural closure still does not prove full source-language semantics.

Independent evidence is preserved outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy
```

`independent.py`, `continuation.py`, `legacy-preflight.py`, their complete JSON results, clean input snapshots and scratch repositories preserve the cases. The v2 fixture uses the retained `runtime_authority_fixture` and enrollment setup to obtain source/catalog/authority bytes; the independent runner then copies that repository and calls an actual exported checker subprocess for each case. The only product-source substitutions are the four fixture path/hash constants. No validator, expected-document builder, audit result or publication operation is mocked in the subprocesses. Direct API probes separately rebind only those constants. The existing-v1 fixture additionally binds its census constant. Each result records exact argv, stdout, stderr, return code, before/after bytes or hashes, and inode values. No real ledger is used as a writable probe.

The collectors retain **519 completed subprocess observations**: 132 from 44 first-collector cases, 195 from 65 continuation cases, and 192 from the existing-v1 preflight matrix. Commands ran from the candidate cwd:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 240 python3 -B /tmp/schema-185808340-independent.py
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B /tmp/schema-185808340-preflight-legacy.py
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 240 python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-185808340-review-e_f3pefy/continuation.py
```

The first collector returned 1 after its valid plural `--audit` child exceeded the 15-second subprocess bound; it had already saved 44 complete cases. That timing result is inconclusive and is excluded from product findings. The continuation reran the entire positive plural control with a 30-second per-child bound, then completed the remaining matrix; all three positive plural subprocesses returned 0. The legacy collector and continuation each returned 0. Their successful collector statuses indicate completion of observation, not acceptance of malformed product inputs. The original and legacy collectors used 15-second child bounds and fixture Git commands used 30-second bounds. No timeout or semantic assertion in the candidate tests was changed.

Focused test commands and observed results:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py   OccurrenceSchemaV2Test.test_plural_reconciliation_inventory_rejects_malformed_member_on_public_routes   OccurrenceSchemaV2Test.test_row_inventory_and_preflight_head_refuse_before_subprocess_write
# Exit 0: 2 tests in 66.424 seconds, OK.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B scripts/test/family/test_locked_surface_migration_ledger.py
# Exit 0: 60 tests in 5.444 seconds, OK.

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 120 python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py   OccurrenceSchemaV2Test.test_multiple_namespaced_authorities_can_share_one_row   OccurrenceSchemaV2Test.test_live_v2_consumers_do_not_restore_removed_fallbacks   OccurrenceSchemaV2Test.test_singular_plural_reconciliations_are_exclusive_on_all_routes
# Exit 0: 3 tests in 81.009 seconds, OK.
```

These are five focused occurrence methods, not a full occurrence gate. AST inventory confirms that this candidate contains **60 migration-ledger and 141 occurrence-schema test methods**, up from 58 and 139 in the prior candidate. The full occurrence/Make gate was deliberately not run: the controller schedules it only after bounded acceptance, which this review does not grant. No Dune/Lean build, package installation, candidate edit, push or deployment occurred. The smallest useful next check is the corrected preflight matrix through both catalog compositions, then the affected focused tests and fresh bounded review.

Identity, scope and immutability checks pass. `git merge-base --is-ancestor e69a2e01 HEAD` and the ancestry check from original cumulative base `6a7a180681c753c20078cd24215f36893d1d6674` both return 0. `git diff --check e69a2e01..HEAD` returns 0. The candidate has one correction commit after the rejected tip and exactly **four changed files, 286 insertions and 53 deletions**. Candidate status is clean before and after. Each file below matches both its frozen SHA-256 and its exact candidate Git blob:

```text
019ce10e374375a10635a4ac0fad8637e117209d20441c314d06cccee92d14bb  scripts/test/family/check_locked_surface_migration_ledger.py
2ebc16e8ee06fc0a506fe8850330011778d5da1a8c097928506d37f2fb807b36  scripts/test/family/locked_surface_occurrence_schema.py
efe5b1e8ed6e4738f2de903d356091e527f484ff97ca68499ed61b580bb2a816  scripts/test/family/test_locked_surface_migration_ledger.py
9e0cfd13b0c967375f7597ec07a75dc28df9e1df366322ffef82d9b7ecf2014a  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real ledgers retain their exact initial bytes/hash, size, inode and nanosecond mtime:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11,628,007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10,818,856 | 235623338 | 1789419258054154698 |

Evidence hashes:

```text
b3298d2d641a17c16802d76692420b289288cb94b16a53343bcc1391440ea8e1  independent-results.json
35c338aff1a6935dc67d552d80ef324aa698f371533569ff34e8a38e8d4b6765  continuation-results.json
4c3e1d77ac4b1e32aafece63de7e9d327563bbff4189dfce418acae0840341a0  legacy-preflight-results.json
8ffaa9adf78ea60c68be927f07c004ee4ad811ac8fdb8ef2b5f5733848cf73c7  identity-before.json
787c7c8d599c761286c6ead8e2c8f8bcce6c5b79a5b3ab0606c946c3b6a7e710  identity-after.json
```

The controller branch at report preparation is `integration/four-language-completion-20260908`, HEAD `c6545e50ac8000b7b1b73be572510ae2cc0cf151`. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` remain untouched. Only this review report is authorized for the review commit. Nothing in this review authorizes integration, publication of a real ledger, frontend progress, a Stage 0 exit or an upstream push.
