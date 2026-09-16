**REJECT — the six-file cumulative candidate still has a public write error-boundary defect.** A list or object in a submitted row's `embedded_inventory_status` raises an uncaught `TypeError` during evidence merge when the independently derived census requires an embedded inventory. Both audits refuse the same inputs normally. Rejected writes preserve the existing output. The nesting correction and exact-candidate full-gate result remain valid; neither covers this merge branch.

Reviewed on 2026-09-16 from base `6a7a180681c753c20078cd24215f36893d1d6674` through exact candidate `2bb047e54ea4d3ca6a9b718ec43e0885d2e9c308`, tree `389d6cd56eeaeeb6d94b9139c053b2c73235cabb`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`. Candidate files were not edited. Applicable `CLAUDE.md`, the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, the original schema design and frozen next-tranches work order, preserved cumulative findings and correction reviews, [a3ad cumulative rejection](../stage0-reconciliation-schema-v2-a3adf1ccf-cumulative-astra-2026-09-16/REVIEW.md), [2bb focused acceptance](../stage0-reconciliation-schema-v2-2bb047e54-astra-2026-09-16/REVIEW.md), and [2bb full-gate receipt](../stage0-reconciliation-schema-v2-2bb047e54-full-gate-2026-09-16/GATE-RESULT.md) establish the boundary. Candidate and controller instruction bytes agree. No applicable `CONTEXT.md` exists along the reviewed paths or their ancestors. The goal tool returns no separate active goal object.

1. **P2 — validate the prior embedded-inventory status before the merge's set-membership operation.**

   At `scripts/test/family/check_locked_surface_migration_ledger.py:1975`, `merge_evidence` computes:

   ```python
   require_new_embedded_review = (
       row.get("embedded_inventory_status") == "open"
       and previous.get("embedded_inventory_status")
       not in {"open", "reviewed"}
   )
   ```

   The first operand concerns the independently derived expected row. If that row requires an embedded inventory, the second operand hashes a submitted JSON value without checking its type. `[]` and `{}` raise `TypeError`. Row-inventory validation checks the row object and stable ID, not this member. The public write branch catches `ValueError` from `merge_evidence` at lines 2235–2238, so this `TypeError` escapes as a traceback.

   The reproducer starts from `runtime_authority_fixture` and the real public enrollment helper. Its host is committed at `src/cabol.ml`. Appending this valid OCaml comment supplies two distinct census markers without changing the existing applications or their spans:

   ```ocaml
   (* IDENTIFICATION DIVISION. PROCEDURE DIVISION. *)
   ```

   The host, exact host-source content, constructor/proof source hashes, predicate source hash, row hash/count and semantic digest are refreshed. The census correctly derives `embedded_inventory_status: "open"`. The submitted positive control has `"reviewed"`, an empty program inventory and a CABOL review explaining that the markers occur only in the comment. It passes all seven public validations before export.

   The collector exports the scratch Git repository and copies the shared schema byte-for-byte. Its checker differs only in the two fixture path constants and their two SHA-256 constants. No validator, expected-document builder, census reader, audit, merge, admission result or publication function is replaced. Each malformed case changes only the submitted row's status to a JSON list or object. The same authority, catalog, preflight, committed source and pins serve every case; the malformed submitted-ledger cases require no repinning.

   | Submitted status | `--stage0-audit` | `--audit` | `--write` |
   |---|---|---|---|
   | `"reviewed"` | Exit 0 | Exit 0 | Exit 0; output replaced |
   | `[]` | Exit 1; ordinary status diagnostic | Exit 1; ordinary status diagnostic | Exit 1; uncaught `TypeError: unhashable type: 'list'` |
   | `{}` | Exit 1; ordinary status diagnostic | Exit 1; ordinary status diagnostic | Exit 1; uncaught `TypeError: unhashable type: 'dict'` |

   These are **nine primary subprocess observations and six repeated refusals: 15 completed command invocations**. Every malformed result repeats with identical status, stdout and stderr. All six rejected primary commands and their repeats preserve the ledger's SHA-256, byte count, inode and nanosecond mtime. Valid audits also preserve it. The write tracebacks occur before encoding or `os.replace`; they do not establish false semantic acceptance or publication of malformed data. There is no absent-output variant for a malformed member of the submitted ledger itself.

   The census condition is material. An initial probe using the same runtime host without the appended markers derived `"not-applicable"` and did not reach the unsafe operand. Its audits correctly refused the malformed statuses, while census-refresh writes copied those evidence fields. That observation is retained separately and is not claimed as a publication defect: `--write` is a census refresh, not a semantic-closure audit.

   Static exact-base comparison and `git blame` confirm that the unsafe expression predates `6a7a18068`. No exact-base execution was performed. This is a current cumulative boundary finding, not a regression attributed to the nesting correction.

   **Required correction:** type-check this submitted status before the dependent membership operation and return the established structured refusal for malformed containers. Preserve ordinary census-refresh behavior for valid prior states and the existing treatment of omitted states. Do not use string coercion or a broad catch-and-continue handler. Add paired regression cases whose real committed source causes the census to derive `"open"`; an expected `"not-applicable"` row does not exercise the failing branch. Cover direct merge and actual `--write`, require the intended diagnostic and ordinary nonzero result without `Traceback`/`EXCEPTION`, and require unchanged existing bytes/inode/mtime and no publication. Retain normal audit diagnostics and successful reviewed-inventory controls.

The cumulative inspection covers all six package files: shared structural/trust validation; checker catalog, derivation, reconciliation, row, audit, merge and publication paths; migration reading/serialization; Makefile bounds; and both retained test inventories and their source, constructor, graph and receipt controls. **64 preserved schema-v2 review reports and 14 gate receipts** were inventoried and hashed; complete report text is retained with the evidence. Historical findings, corrections, acceptance limits and deferred obligations were consulted across that history. This does not claim a replay of every historical mutation collector, test method or archived transcript. The rejection grants no acceptance to an unverified remainder.

Retained obligations remain present in the inspected implementation and tests:

- Direct products require canonical exclusive provenance and exact producer/proof/source/host/output identities, hashes, types and expression bytes. Constructor arguments are explicit; literal source bytes bind to the selected host token. Unproved nullary construction remains open, and arbitrary classification evidence cannot establish its arity.
- Product provenance includes ordinary inputs, constructor inputs and declared dependencies, preserves multiple outputs, and resolves full enrolled identities. Omitted and null local qualifiers use the same authority. Removed registry, argument, field and row spellings are rejected by presence. Trusted occurrence and stage inventories are validated before selection.
- Retained source controls consume enrolled module/host content, expression and argument spans, and typed claims. Source-changing DAG controls, tuple/projection bindings, recursive applications, exact mixed applications and source/product multi-argument distinctions remain. Fixture compilation or structural agreement does not independently accept source-language semantics or establish execution of cyclic modules.
- Receipt checks retain payload/content agreement, subject, namespace, ordered input, artifact, producer, runtime-vector index and result bindings. Analysis/provenance evidence remains distinct from execution receipts. Open or unobserved obligations block final closure. The production catalog is fixed; candidate hashes and `trusted:true` do not enroll a new authority.
- Complete row inventories precede indexing and merge. Explicit malformed plural members and simultaneous singular/plural reconciliation fields refuse. Trusted-loader errors block derivation and publication. Both preflight metadata values require nonempty strings, including the v1-only catalog path. The common decoder retains duplicate-member, non-finite, overflowing-float, oversized-integer and excessive-nesting refusal; serializers retain `allow_nan=False`.
- Ledger encoding precedes temporary-file publication and replacement. This protects existing output from the demonstrated merge failure. It does not turn census refresh into semantic acceptance. The standalone migration tool preserves unverified legacy evidence conservatively; its complete conflict qualification remains deferred M.

Independent AST inventory confirms **61 migration-ledger and 143 occurrence-schema test methods**, with no duplicate method definitions, against 48 and 74 at the cumulative base. The two absent historical names are deliberately replaced alias-admission methods; their canonical rejection replacements remain. The constructor matrix retains C01–C10 and A01–A15. No assertion, timeout, fixture or test was edited during review.

The independent collector ran with the existing Nix-store Python 3.12.10:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 \
  python3 -B /tmp/schema-2bb-merge-status-probe.py
```

**Exit 0 as a collector; nine primary and six repeated observations completed**, with 20-second child bounds. Collector success verifies the recorded paired behavior and output preservation; the product write tracebacks remain failures. No collector child timed out.

An additional retained-test selection ran with live `tee` output and a 180-second outer bound:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_deep_json_is_structured_at_shared_public_boundaries \
  OccurrenceSchemaV2Test.test_constructor_proof_public_matrix \
  OccurrenceSchemaV2Test.test_graph_keeps_every_product_produced_by_one_occurrence \
  OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

**Inconclusive: no unittest completion summary was captured.** The retained log contains one progress dot. The shell pipeline reported exit 0 from `tee`, without `pipefail`; that status is not the test process's status and is not used as passing evidence. This selection was not repeated. The smaller three-method command below uses `pipefail` and its own bound. The complete exact-candidate gate remains independently recorded in the controller receipt.

```sh
set -o pipefail
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_graph_keeps_every_product_produced_by_one_occurrence \
  OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash \
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

**Exit 0; three tests passed in 1.529 seconds, `OK`.** No child in this smaller selection timed out.

The full gate was deliberately **not rerun**. Independent binding checks confirm that the preserved receipt names this exact commit/tree, all six current file hashes and both real ledger hashes. Receipt SHA-256: `4bc2291567b4782a5e7d7dff8403bb07e644cadb083dcf5826d5646976b34d25`. It records exit 0 for:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 1900 \
  make -j1 test-locked-surface-reconciliation-schema
```

Its result is **61 tests in 23.585 seconds and 143 tests in 1166.051 seconds**. The pure target retains the 60-second migration bound and measured 1,800-second occurrence bound; it does not regenerate either real ledger. This successful receipt qualifies the exact package gate, not the newly reproduced write failure. Durations are observations, not comparative performance measurements.

Identity checks pass. The cumulative base, `e69a2e01`, `185808340`, `0229f03b0`, `ec1079dac` and `a3adf1ccf` are ancestors of the exact candidate. Cumulative `git diff --check` succeeds. The cumulative diff contains exactly six files, **6,228 insertions and 448 deletions**. Every package working file matches its Git blob. Candidate status is clean before and after; all six package files and both real ledgers preserve their hash, size, inode and nanosecond mtime.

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
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-2bb-cumulative-fv9kb0ww
```

`merge-status-probe.py`, `merge-status-results.json`, the three exact input ledgers and the scratch Git repository retain the reproducer, source, pins, commands, stdout/stderr, statuses, repeated observations and file snapshots. `merge-status-initial.json` retains the initial non-triggering census case. `merge-status-preexisting-code.txt` retains the unchanged exact-base expression. Test logs, AST inventories, cumulative diff, identity snapshots, review inventory/history and `gate-binding.json` retain qualification evidence. Key SHA-256 values:

```text
255058a41b80b7b3da605c1cd1781cfa337701281e77e6a041a9079fd1d95171  merge-status-probe.py
d374587ecb51e6d453d4c9a460024e608b50e3a89ee175f8389afea9cc7a69e1  merge-status-results.json
cd964efa68ff31214b960554ff20bc7d843b525e290754fbd02a6826f83e1954  identity-before.json
cd964efa68ff31214b960554ff20bc7d843b525e290754fbd02a6826f83e1954  identity-after.json
56196b5cc7c405a8ce4c3f94846c17193b447dcb431d82e8e63e33bae6afb2d4  gate-binding.json
4f1a08741e857a73c8cfe2339368d248b395fb3de05c63e2ac43ed4291675087  review-inputs.json
c3917a82ed10b4d93c99588ae5930943a30d7bce6871b20a4080da8ff4cf7d81  review-history.txt
```

Scope remains explicit. Previously accepted bounded corrections and the passing 61/143 gate do not discharge deferred **P** (pinned real-source semantics/full census), **M** (complete one-shot migration-conflict qualification), **R** (permanent original 92-case acceptance matrix), or **A** (final independent acceptance of the original full package from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`). This six-file cumulative review from `6a7a18068` is not deferred A. The current correction package is **rejected for integration**. No language census is accepted, no language Stage 0 exits, and Stage 1 is not authorized. Structural agreement, hashes, receipts and fixture compilation do not independently accept source-language semantics.

Only this report is written and committed in the controller repository, inspected initially at `52093289bbf0e5fc5b217bd038d4fb70d6f7eb8e`. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are preserved. No candidate edit, real-ledger publication, integration, dependency installation, Dune/Lean build, push or deployment occurred. Correct the merge boundary with paired tests, obtain bounded review and the controller-scheduled exact-candidate gate, then repeat cumulative acceptance review.
